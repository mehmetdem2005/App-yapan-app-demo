extends RefCounted

const Camp := preload("res://scripts/camp.gd")
const Pine := preload("res://assets/karacam/devrilebilir_cam.gd")
const CELL := 0.75
const RADIUS := 25
enum Mode { CHOOSE, TRAVEL, HARVEST, PICKUP, RETURN, ASSEMBLE, ROAM, REST }
const NAMES := ["Planlıyor","Karaçama gidiyor","Odun kesiyor","Odun topluyor","Kampa dönüyor","İnşa ediyor","Keşfediyor","Dinleniyor"]
var state := Mode.CHOOSE
var camp: Camp
var grid := AStarGrid2D.new()
var base := Vector3.ZERO
var origin := Vector2.ZERO
var heights: Dictionary = {}
var route: Array[Vector3] = []
var target: Pine
var forest
var demo
var rng := RandomNumberGenerator.new()
var clock := 0.0
var best_distance := INF
var stuck := 0.0
var wood := 0
var failed: Dictionary = {}
var elapsed := 0.0
var visits := 0
var facing := Vector3.ZERO

func start(scene,seed_value: int) -> void:
	demo = scene
	forest = demo.get_node("IslandView/PineForest")
	base = demo.player.global_position
	origin = Vector2(base.x,base.z)
	if seed_value:
		rng.seed = seed_value
	else:
		rng.randomize()
	camp = Camp.new()
	camp.name = "OrmanciKampi"
	demo.add_child(camp)
	_place_camp()
	grid.region = Rect2i(-RADIUS,-RADIUS,2*RADIUS+1,2*RADIUS+1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-RADIUS,RADIUS+1):
		for y in range(-RADIUS,RADIUS+1):
			var key := Vector2i(x,y)
			var point := origin+Vector2(key)*CELL
			var hit: Dictionary = demo._terrain_surface(point)
			if hit.is_empty() or hit.position.y < 1.5 or hit.normal.y < 0.83:
				grid.set_point_solid(key)
				continue
			heights[key] = hit.position
			grid.set_point_weight_scale(key,1+(1-hit.normal.y)*7)
			var site := camp.to_local(hit.position)
			if absf(site.x)<1.77 and absf(site.z)<1.54:
				grid.set_point_solid(key)
	for placement in forest._positions:
		_block(placement.origin,0.76)


func _place_camp() -> void:
	# Score all corners and the centre, including the roof overhang.
	var best := INF
	for i in 24:
		var facing_basis := Basis(Vector3.UP,TAU*i/24.0)
		var center := base-facing_basis.z*2.23
		var high := -INF
		var low := INF
		for x in [-1.45,0.0,1.45]:
			for z in [-1.17,0.0,1.17]:
				var p: Vector3 = center+facing_basis*Vector3(x,0,z)
				var hit: Dictionary = demo._terrain_surface(Vector2(p.x,p.z))
				if hit.is_empty() or hit.position.y<1.0:
					high = INF
					continue
				high = maxf(high,hit.position.y)
				low = minf(low,hit.position.y)
		var cost := high-low+absf(high-base.y)
		if cost<best:
			best = cost
			center.y = high-0.18
			camp.transform = Transform3D(facing_basis,center)


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(((Vector2(p.x,p.z)-origin)/CELL).round())


func _block(p: Vector3,radius: float) -> void:
	for x in range(-1,2):
		for y in range(-1,2):
			var id := _cell(p)+Vector2i(x,y)
			if grid.is_in_boundsv(id) and heights.has(id) and flat(heights[id]-p).length()<radius:
				grid.set_point_solid(id)


func flat(p: Vector3) -> Vector3:
	return Vector3(p.x,0,p.z)


func _path(goal: Vector3) -> bool:
	var source := _cell(demo.player.global_position)
	var dest := _cell(goal)
	if not grid.is_in_boundsv(source) or not heights.has(dest) or grid.is_point_solid(dest):
		return false
	var ids := grid.get_id_path(source,dest)
	if ids.is_empty():
		return false
	route.clear()
	for id in ids.slice(1):
		route.append(heights[id])
	if not route.is_empty() and flat(route.back()-goal).length()<0.48:
		route.pop_back()
	route.append(goal)
	best_distance = INF
	stuck = 0
	return true


func _choose_tree() -> bool:
	var player: Vector3 = demo.player.global_position
	var choices := []
	for pine in forest._active.values():
		if pine.state!=Pine.State.STANDING or failed.get(pine.name,-1)>elapsed:
			continue
		var score: float = player.distance_to(pine.global_position)+rng.randf_range(0,4.4)-pine.health*0.008
		if pine.health<pine.max_health: score -= 8
		choices.append([score,pine])
	choices.sort_custom(func(a,b):return a[0]<b[0])
	for item in choices:
		var pine: Pine = item[1]
		var near := flat(player-pine.global_position).normalized()
		for i in 16:
			var angle := ceilf(i*0.5)*PI/8*(1 if i%2 else -1)
			var pos: Vector3 = pine.global_position+near.rotated(Vector3.UP,angle)*demo.STANDOFF
			var hit: Dictionary = demo._terrain_surface(Vector2(pos.x,pos.z))
			if hit.is_empty() or hit.normal.y<0.94:
				continue
			var cut_y: float = pine.pivot.global_position.y-hit.position.y
			if cut_y<0.20 or cut_y>0.49:
				continue
			if _path(hit.position):
				target = pine
				return true
	return false


func _roam() -> void:
	for i in 24:
		var cell := Vector2i(rng.randi_range(-10,10),rng.randi_range(-10,10))
		if heights.has(cell) and flat(heights[cell]-demo.player.global_position).length()>3 and _path(heights[cell]):
			_enter(Mode.ROAM)
			return
	_enter(Mode.REST)


func _enter(next: Mode) -> void:
	state = next
	clock = 0
	visits += 1


func _travel(delta: float) -> Vector3:
	var offset := flat(route[0]-demo.player.global_position)
	var distance := offset.length()
	if distance < (0.06 if route.size()==1 else 0.20):
		route.pop_front()
		best_distance = INF
		stuck = 0
		if route.is_empty():
			match state:
				Mode.TRAVEL: _enter(Mode.HARVEST)
				Mode.RETURN: _enter(Mode.ASSEMBLE)
				_: _enter(Mode.REST)
		return Vector3.ZERO
	if distance < best_distance - 0.025:
		best_distance = distance
		stuck = 0
	else:
		stuck += delta
	if stuck > 1.2:
		if is_instance_valid(target): failed[target.name] = elapsed+12
		var blocked := _cell(route[0])
		if blocked!=Vector2i.ZERO and blocked!=_cell(demo.player.global_position):
			grid.set_point_solid(blocked)
		_enter(Mode.CHOOSE)
		return Vector3.ZERO
	facing = offset.normalized()
	var speed := 1.62 if wood>0 else 2.17
	return facing*minf(speed,distance*4.8 if route.size()==1 else speed)


func tick(delta: float) -> Vector3:
	elapsed += delta
	clock += delta
	demo.actor.carrying = wood>0
	demo.actor.building = state==Mode.ASSEMBLE
	demo.actor.work = 0.0
	match state:
		Mode.CHOOSE:
			target = null
			if wood>0:
				if _path(base): _enter(Mode.RETURN)
				else: _roam()
			elif camp.completed>=Camp.STAGES or (visits>0 and rng.randf()<0.24):
				_roam()
			elif _choose_tree(): _enter(Mode.TRAVEL)
			else: _roam()
		Mode.TRAVEL,Mode.RETURN,Mode.ROAM:
			return _travel(delta)
		Mode.HARVEST:
			if not is_instance_valid(target) or clock>14:
				_enter(Mode.CHOOSE)
			else:
				facing = flat(target.global_position-demo.player.global_position).normalized()
				if target.state==Pine.State.FELLED:
					for i in 12:
						_block(target.pivot.global_position+target.pivot.global_basis.y*target.landing_reach*i/11.0,0.78)
					_enter(Mode.PICKUP)
				elif target.state==Pine.State.STANDING and demo.chop_tree==null and clock>0.38:
					demo.begin_chop(target)
		Mode.PICKUP:
			demo.actor.work = sin(PI*minf(clock/1.38,1.0))
			if clock>0.58: wood = 1
			if clock>1.38: _enter(Mode.CHOOSE)
		Mode.ASSEMBLE:
			facing = flat(camp.position-demo.player.global_position).normalized()
			demo.actor.work = smoothstep(0.32,0.99,clock)*(1.0-smoothstep(1.19,1.91,clock))
			if clock>=1.03 and wood>0:
				camp.deliver()
				wood -= 1
			demo.actor.building = clock<1.03
			if clock>2.1: _enter(Mode.REST)
		Mode.REST:
			if clock>1.15: _enter(Mode.CHOOSE)
	return Vector3.ZERO
