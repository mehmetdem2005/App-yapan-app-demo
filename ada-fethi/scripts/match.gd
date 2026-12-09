extends RefCounted

const PORT := 24680
const MAX_TEAMS := 4
const FLAG_RANGE := 3.6
const CRAFT_RANGE := 4.5
const WATER_GRACE := 11.0
const FROND_COUNT := 7
const HULLS := ["Kayık", "Yelkenli", "Toplu gemi"]
const COLORS := [Color("#f3ad49"), Color("#fa6d63"), Color("#51dcc9"), Color("#b8a6fb")]
const RECIPES := [
	[["Omurga", {"plank": 2}], ["Kürekler", {"plank": 2, "rope": 1}]],
	[["Bükme gövde", {"plank": 4, "nail": 2}], ["Direk ve yelken", {"plank": 2, "rope": 2}]],
	[["Güçlendirilmiş gövde", {"plank": 4, "nail": 3}], ["Top ve donanım", {"plank": 2, "nail": 3, "rope": 1}]],
]

var seed_value: int
var islands: Array = []
var players: Dictionary = {}
var vessels: Array = []
var pacts: Array = []
var offers: Array = []
var winner := -1
var next_player := 1
var clock := 0.0


func setup(seed_number: int, count: int) -> void:
	seed_value = seed_number
	islands.clear()
	players.clear()
	vessels.clear()
	pacts.clear()
	offers.clear()
	next_player = 1
	clock = 0.0
	winner = -1
	count = clampi(count, 2, MAX_TEAMS)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for team in range(count):
		var angle := TAU * float(team) / count + rng.randf_range(-0.19, 0.19)
		var center := Vector2.from_angle(angle) * rng.randf_range(29.0, 35.0)
		var coast := PackedVector2Array()
		var mines: Array = []
		var palms: Array = []
		for point in range(24):
			coast.append(center + Vector2.from_angle(point * TAU / 24.0) * rng.randf_range(10.7, 14.0))
		for point in range(7):
			var direction := Vector2.from_angle(point * TAU / 7.0 + rng.randf_range(-0.23, 0.23))
			palms.append({"p": center + direction * rng.randf_range(7.1, 9.2), "hp": 3,
				"fronds": (1 << FROND_COUNT) - 1, "fall": Vector2.ZERO, "hit": 0.0})
		mines.append(center + Vector2(-5.5, -1.5))
		mines.append(center + Vector2(5.0, 2.0))
		var shore := (Vector2.ZERO - center).normalized()
		islands.append({"p": center, "coast": coast, "owner": team, "palms": palms,
			"mines": mines, "fill": [], "cuts": [], "dock": center + shore * 9.8,
			"launch": center + shore * 16.0, "stage": [0, 0, 0],
			"workshop": {"plank": 0, "rope": 0, "nail": 0}})
		offers.append(-1)
		pacts.append(-1)


func add_player(team: int, label: String, bot := false) -> int:
	var id := next_player
	next_player += 1
	var members := 0
	for player in players.values():
		if player.team == team and not player.departed:
			members += 1
	players[id] = {"team": team, "label": label, "p": islands[team].p + Vector2(members * 2.0, 0),
		"dir": Vector2.DOWN, "hp": 100.0, "alive": true, "out": false, "respawn": 0.0,
		"input": Vector2.ZERO, "wet": 0.0, "boat": -1, "capture": 0.0, "target": -1,
		"cooldown": 0.0, "message": "", "until": 0.0, "bot": bot, "departed": false,
		"stock": {"log": 0, "fiber": 0, "ore": 0, "soil": 0}}
	return id


func set_motion(id: int, direction: Vector2) -> void:
	if players.has(id) and direction.is_finite():
		players[id].input = direction.limit_length()


func island_at(point: Vector2) -> int:
	for index in range(islands.size()):
		var island: Dictionary = islands[index]
		if point.distance_squared_to(island.p) > 700.0:
			continue
		if Geometry2D.is_point_in_polygon(point, island.coast):
			return index
		for fill in island.fill:
			if point.distance_squared_to(fill) < 6.25:
				return index
	return -1


func notice(player: Dictionary, message: String) -> void:
	player.message = message
	player.until = clock + 3.0


func tick(delta: float) -> void:
	if winner >= 0:
		return
	clock += delta
	for id in players:
		var player: Dictionary = players[id]
		if player.out:
			continue
		if not player.alive:
			if clock >= player.respawn:
				player.p = islands[player.team].p
				player.hp = 100.0
				player.wet = 0.0
				player.alive = true
			continue
		if player.bot:
			_drive_bot(id, player)
		var direction: Vector2 = player.input
		if direction.length_squared() > 0.002:
			player.dir = direction.normalized()
		var on_land := island_at(player.p) >= 0
		if player.boat >= 0:
			var vessel: Dictionary = vessels[player.boat]
			var destination: Vector2 = vessel.p + direction * [12.0, 16.0, 13.5][vessel.tier] * delta
			if vessel.pilot == id and island_at(destination) < 0:
				vessel.p = destination.limit_length(100.0)
				vessel.dir = player.dir
			player.p = vessel.p
			player.wet = 0.0
		elif on_land:
			player.p = (player.p + direction * 8.4 * delta).limit_length(99.0)
			player.wet = 0.0
		else:
			player.p = (player.p + direction * 4.4 * delta).limit_length(99.0)
			player.wet += delta
			if player.wet > WATER_GRACE:
				hurt(id, 24.0 * delta)
		if player.alive:
			_capture(player, delta)
	_check_winner()


func _capture(player: Dictionary, delta: float) -> void:
	if player.target < 0:
		return
	var island: Dictionary = islands[player.target]
	if player.boat >= 0 or player.p.distance_to(island.p) > FLAG_RANGE or player.input.length() > 0.45:
		player.target = -1
		return
	var owner: int = island.owner
	if owner == player.team or pacts[player.team] == owner:
		player.target = -1
		return
	for rival in players.values():
		if rival.alive and rival.team == owner and rival.p.distance_to(island.p) < FLAG_RANGE:
			player.capture = maxf(0.0, player.capture - delta)
			return
	player.capture += delta
	if player.capture >= 2.4:
		island.owner = player.team
		player.target = -1
		notice(player, "Bayrak çekildi · Ada %d" % (islands.find(island) + 1))


func hurt(id: int, damage: float) -> void:
	var player: Dictionary = players[id]
	if not player.alive:
		return
	player.hp = maxf(0.0, player.hp - damage)
	player.target = -1
	if player.hp > 0.0:
		return
	player.alive = false
	if player.boat >= 0:
		_leave_boat(id, player)
	player.input = Vector2.ZERO
	player.out = islands[player.team].owner != player.team
	player.respawn = clock + 3.2


func _check_winner() -> void:
	if players.is_empty():
		return
	var owner: int = islands[0].owner
	for island in islands:
		if island.owner != owner:
			return
	var surviving_owner := false
	for player in players.values():
		if player.out:
			continue
		if player.team != owner:
			return
		surviving_owner = surviving_owner or player.alive
	if surviving_owner:
		winner = owner


func act(id: int, action: String, option := 0) -> void:
	if not players.has(id) or winner >= 0:
		return
	var player: Dictionary = players[id]
	if not player.alive or player.cooldown > clock:
		return
	player.cooldown = clock + 0.18
	match action:
		"work": _work(id, player)
		"use": _use(id, player)
		"craft": _craft(player, option)
		"dig": _dig(player, false)
		"fill": _dig(player, true)
		"pact": _pact(player, option)
		"fronds": _fronds(player)


func _work(id: int, player: Dictionary) -> void:
	var range_limit := 3.2
	var damage := 26.0
	if player.boat >= 0:
		if vessels[player.boat].tier != 2 or vessels[player.boat].pilot != id:
			return
		range_limit = 18.0
		damage = 55.0
		var closest: Dictionary = {}
		var boat_dist := range_limit
		for boat in vessels:
			var pilot: int = boat.pilot
			if pilot == 0 or boat.hp <= 0 or players[pilot].team in [player.team, pacts[player.team]]:
				continue
			var gap: float = player.p.distance_to(boat.p)
			if gap < boat_dist:
				boat_dist = gap
				closest = boat
		if not closest.is_empty():
			closest.hp -= damage
			player.cooldown = clock + 1.1
			if closest.hp <= 0:
				for crew in [closest.pilot, closest.passenger]:
					if crew > 0:
						hurt(crew, 35.0)
						_leave_boat(crew, players[crew])
				notice(player, "Gemi battı")
			else:
				notice(player, "Gövdeye isabet")
			return
	var rival: Dictionary = {}
	var rival_id := 0
	for other_id in players:
		var other: Dictionary = players[other_id]
		if other.alive and other.team != player.team and other.team != pacts[player.team]:
			var distance: float = player.p.distance_to(other.p)
			if distance < range_limit:
				rival = other
				rival_id = other_id
				range_limit = distance
	if not rival.is_empty():
		player.cooldown = clock + (1.1 if player.boat >= 0 else 0.55)
		hurt(rival_id, damage)
		notice(player, "İsabet!")
		return
	if player.boat >= 0:
		return
	var index := island_at(player.p)
	if index < 0:
		return
	for palm in islands[index].palms:
		if palm.hp > 0 and player.p.distance_to(palm.p) < 3.5:
			palm.hp -= 1
			palm.hit = clock + 0.2
			palm.fall = (palm.p - player.p).normalized()
			if palm.hp == 0:
				player.stock.log += 4
				notice(player, "+4 tomruk")
			return
	for ore in islands[index].mines:
		if player.p.distance_to(ore) < 3.1:
			player.cooldown = clock + 0.42
			player.stock.ore += 1
			notice(player, "+1 demir cevheri")
			return
	notice(player, "Balta için ağaca, kazma için cevhere yaklaş")


func _fronds(player: Dictionary) -> void:
	var index := island_at(player.p)
	if index < 0:
		return
	for palm in islands[index].palms:
		if palm.fronds == 0 or player.p.distance_to(palm.p) >= 3.9:
			continue
		var toward: Vector2 = palm.p.direction_to(player.p)
		var best := -1
		var score := -2.0
		for i in range(FROND_COUNT):
			var alignment := toward.dot(Vector2.from_angle(-TAU * i / FROND_COUNT))
			if palm.fronds & (1 << i) and alignment > score:
				score = alignment
				best = i
		palm.fronds &= ~(1 << best)
		player.stock.fiber += 2
		notice(player, "Palmiye dalı toplandı · +2 lif")
		return
	notice(player, "Uzun yeşil dalı olan bir palmiyeye yaklaş")


func _use(id: int, player: Dictionary) -> void:
	if player.boat >= 0:
		var nearest := Vector2.INF
		for index in range(16):
			for distance in [2.0, 3.5, 5.0, 6.5]:
				var destination: Vector2 = player.p + Vector2.from_angle(index * TAU / 16.0) * distance
				if island_at(destination) >= 0 and player.p.distance_to(destination) < player.p.distance_to(nearest):
					nearest = destination
		if nearest.is_finite():
			_leave_boat(id, player)
			player.p = nearest
		else:
			notice(player, "Karaya çıkmak için kıyıya yanaş")
		return
	var nearest_boat := -1
	var boarding_range := 6.5
	for index in range(vessels.size()):
		var boat: Dictionary = vessels[index]
		var distance: float = player.p.distance_to(boat.p)
		if boat.hp > 0 and boat.passenger == 0 and distance < boarding_range \
				and (boat.pilot == 0 or players[boat.pilot].team == player.team):
			nearest_boat = index
			boarding_range = distance
	var index := island_at(player.p)
	if index >= 0 and player.p.distance_to(islands[index].p) <= FLAG_RANGE:
		var owner: int = islands[index].owner
		if owner != player.team and owner != pacts[player.team]:
			player.target = index
			player.capture = 0.0
			notice(player, "Bayrak dikiliyor · alanda kal")
		else:
			notice(player, "Bu bayrak dost")
		return
	if nearest_boat >= 0:
		player.boat = nearest_boat
		if vessels[nearest_boat].pilot == 0:
			vessels[nearest_boat].pilot = id
		else:
			vessels[nearest_boat].passenger = id
		player.p = vessels[nearest_boat].p
		return
	notice(player, "Bir tekneye veya rakip bayrağa yaklaş")



func _leave_boat(id: int, player: Dictionary) -> void:
	if player.boat < 0:
		return
	var boat: Dictionary = vessels[player.boat]
	if boat.pilot == id:
		boat.pilot = boat.passenger
	boat.passenger = 0
	player.boat = -1


func _craft(player: Dictionary, option: int) -> void:
	var index := island_at(player.p)
	if index < 0 or player.p.distance_to(islands[index].dock) > CRAFT_RANGE:
		notice(player, "İşlemek ve tekne yapmak için kıyı tezgâhına git")
		return
	var island: Dictionary = islands[index]
	if island.owner != player.team:
		notice(player, "Bu tezgâhı ada sahibi kullanabilir")
		return
	var workshop: Dictionary = island.workshop
	if option == 3:
		var stock: Dictionary = player.stock
		workshop.plank += stock.log * 2
		@warning_ignore("integer_division")
		var cordage: int = int(stock.fiber) / 2
		workshop.rope += cordage
		workshop.nail += stock.ore * 2
		stock.log = 0
		stock.fiber %= 2
		stock.ore = 0
		notice(player, "Tomruk kesildi · lif örüldü · cevher eritildi")
		return
	if option < 0 or option >= RECIPES.size():
		return
	var stage: int = island.stage[option]
	var recipe: Array = RECIPES[option][stage]
	var costs: Dictionary = recipe[1]
	for item in costs:
		if workshop[item] < costs[item]:
			notice(player, "%s gerekiyor · %s" % [recipe[0], _cost_text(costs)])
			return
	if stage == 1:
		for boat in vessels:
			if boat.hp > 0 and boat.p.distance_to(island.launch) < 4.0:
				notice(player, "Denize indirmek için iskeleyi boşalt")
				return
	for item in costs:
		workshop[item] -= costs[item]
	island.stage[option] = (stage + 1) % 2
	if stage == 1:
		vessels.append({"p": island.launch, "dir": -island.p.normalized(), "tier": option, "pilot": 0, "passenger": 0,
			"hp": [65, 105, 160][option]})
		notice(player, "%s denize indi" % HULLS[option])
	else:
		notice(player, "%s takıldı · sırada %s" % [recipe[0], RECIPES[option][1][0]])


func _cost_text(costs: Dictionary) -> String:
	var labels := {"plank": "kereste", "nail": "çivi", "rope": "ip"}
	var parts := PackedStringArray()
	for key in costs:
		parts.append("%d %s" % [costs[key], labels[key]])
	return ", ".join(parts)


func _dig(player: Dictionary, fill: bool) -> void:
	var index := island_at(player.p)
	if index < 0 or islands[index].owner != player.team:
		notice(player, "Kendi bölgenin kıyısında çalış")
		return
	var island: Dictionary = islands[index]
	var target: Vector2 = (player.p + player.dir * 2.45).snapped(Vector2.ONE)
	if fill:
		if player.stock.soil < 1 or island.fill.size() >= 12 or island_at(target) >= 0 				or target.distance_to(island.p) > 22.0:
			notice(player, "Dolgu için toprak ve önünde sığ su gerek")
			return
		if target.distance_to(island.launch) < 4.0:
			notice(player, "Tekne çıkışı açık kalmalı")
			return
		island.fill.append(target)
		player.stock.soil -= 1
		notice(player, "Kıyı genişledi")
		return
	for patch in island.fill:
		if patch.distance_to(target) < 1.7:
			island.fill.erase(patch)
			player.stock.soil += 1
			notice(player, "Dolgu söküldü · +1 toprak")
			return
	if player.p.distance_to(island.p) >= 7.0 and player.stock.soil < 6:
		var coast: PackedVector2Array = island.coast.duplicate()
		var closest := -1
		var distance := 3.2
		for i in range(coast.size()):
			var gap := coast[i].distance_to(target)
			if gap < distance and i not in island.cuts and coast[i].distance_to(island.dock) > 4.6:
				distance = gap
				closest = i
		if closest >= 0:
			coast[closest] = coast[closest].move_toward(island.p, 1.65)
			island.coast = coast
			island.cuts.append(closest)
			player.stock.soil += 2
			notice(player, "Kıyı kazıldı · +2 dolgu toprağı")
			return
	notice(player, "Kazmak için kıyıya dön")


func _pact(player: Dictionary, target: int) -> void:
	var team: int = player.team
	if target < 0 or target >= islands.size() or target == team:
		return
	if pacts[team] == target:
		pacts[team] = -1
		pacts[target] = -1
		notice(player, "İttifak bozuldu")
	elif pacts[team] == -1 and pacts[target] == -1:
		offers[team] = target
		if offers[target] == team:
			pacts[team] = target
			pacts[target] = team
			offers[team] = -1
			offers[target] = -1
			notice(player, "İttifak kuruldu")
		else:
			notice(player, "İttifak önerisi Ada %d tarafına gitti" % (target + 1))


func departure(id: int) -> void:
	if not players.has(id):
		return
	var player: Dictionary = players[id]
	hurt(id, 100.0)
	player.out = true
	player.departed = true


func _drive_bot(id: int, player: Dictionary) -> void:
	var team: int = player.team
	var target: Vector2 = islands[team].p
	var distance := INF
	var enemies: Array = players.keys()
	for other_id in enemies:
		var other: Dictionary = players[other_id]
		var gap: float = player.p.distance_to(other.p)
		if other.alive and other.team != team and other.team != pacts[team] and gap < distance and gap < 12.0:
			target = other.p
			distance = gap
	if distance < 3.15:
		player.input = Vector2.ZERO
		act(id, "work")
		return
	if distance == INF:
		if islands[team].owner == team and clock > 42.0 + team * 4.0:
			for candidate in islands:
				var gap: float = candidate.p.distance_to(player.p)
				if candidate.owner != team and candidate.owner != pacts[team] and gap < distance:
					target = candidate.p
					distance = gap
		else:
			target += Vector2.from_angle(clock * 0.42 + team * 2.0) * 3.5
	if player.p.distance_to(target) < 2.6 and island_at(target) >= 0:
		player.input = Vector2.ZERO
		if player.target < 0:
			act(id, "use")
	else:
		player.input = player.p.direction_to(target)
