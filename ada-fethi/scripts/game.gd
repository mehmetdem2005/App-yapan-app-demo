extends Node3D

const Match := preload("res://scripts/match.gd")
const WorldView := preload("res://scripts/world_view.gd")
const Minimap := preload("res://scripts/minimap.gd")
const INK := Color("#102832")
const CREAM := Color("#fff1d0")
const MOTION_KEYS := {KEY_A: Vector2.LEFT, KEY_D: Vector2.RIGHT,
	KEY_W: Vector2.UP, KEY_S: Vector2.DOWN, KEY_LEFT: Vector2.LEFT,
	KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}

var state := Match.new()
var view := WorldView.new()
var local_id := 0
var mode := ""
var peer := ENetMultiplayerPeer.new()
var peer_players: Dictionary = {}
var touch_motion: Dictionary = {}
var sent_at := 0.0
var lobby: PanelContainer
var status: Label
var team_selector: OptionButton
var address: LineEdit
var hud: Control
var minimap := Minimap.new()
var inventory: Label
var headline: Label
var message: Label
var team_row: HBoxContainer
var craft_buttons: Array[Button] = []
var pact_buttons: Array[Button] = []
var context_label: Label
var help: Label


func _ready() -> void:
	add_child(view)
	_build_ui()
	state.setup(57, 4)
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_connection_failed)
	var args := OS.get_cmdline_user_args()
	if "--solo" in args:
		_start_solo()


func _physics_process(delta: float) -> void:
	if is_instance_valid(lobby) and lobby.visible:
		return
	var direction := _input_direction()
	if mode == "join":
		if local_id > 0 and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_receive_motion.rpc_id(1, direction)
		return
	if local_id > 0:
		state.set_motion(local_id, direction)
		state.tick(delta)
		if mode == "host":
			sent_at += delta
			if sent_at >= 0.10:
				sent_at = 0.0
				_send_state(0)


func _process(delta: float) -> void:
	if state.islands.is_empty():
		return
	view.present(state, local_id, delta)
	if local_id > 0 and state.players.has(local_id):
		_refresh_ui()


func _input_direction() -> Vector2:
	var direction := Vector2.ZERO
	if not (get_viewport().gui_get_focus_owner() is LineEdit):
		for key in MOTION_KEYS:
			if Input.is_physical_key_pressed(key):
				direction += MOTION_KEYS[key]
	for vector in touch_motion.values():
		direction += vector
	return direction.limit_length()


func _unhandled_key_input(event: InputEvent) -> void:
	if local_id == 0 or not event.is_pressed() or event.is_echo() or not event is InputEventKey:
		return
	match event.physical_keycode:
		KEY_SPACE: _action("work")
		KEY_E: _action("use")
		KEY_F: _action("fronds")
		KEY_Q: _action("dig")
		KEY_R: _action("fill")
		KEY_1: _action("craft", 3)
		KEY_2: _action("craft", 0)
		KEY_3: _action("craft", 1)
		KEY_4: _action("craft", 2)


func _start_solo() -> void:
	mode = "solo"
	state.setup(randi(), 4)
	local_id = state.add_player(0, "Sen")
	for team in range(1, 4):
		state.add_player(team, "Ada %d kaptanı" % (team + 1), true)
	_play()


func _start_host() -> void:
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_server(Match.PORT, 7)
	if error != OK:
		status.text = "Oda açılamadı · UDP %d" % Match.PORT
		return
	mode = "host"
	state.setup(randi(), 4)
	local_id = state.add_player(team_selector.selected, "Kaptan")
	peer_players.clear()
	multiplayer.multiplayer_peer = peer
	_play()
	help.text = "LAN açık · UDP %d · %s" % [Match.PORT, _local_address()]


func _local_address() -> String:
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			return ip
	return "Oda sahibinin yerel IP adresi"


func _start_join() -> void:
	var destination := address.text.strip_edges()
	if destination.is_empty():
		status.text = "Oda sahibinin yerel IP adresini gir."
		return
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(destination, Match.PORT) != OK:
		status.text = "IP adresine ulaşılamadı."
		return
	mode = "join"
	multiplayer.multiplayer_peer = peer
	status.text = "Odaya bağlanılıyor…"


func _connected() -> void:
	_request_team.rpc_id(1, team_selector.selected)


func _connection_failed() -> void:
	_leave()
	status.text = "Oda bağlantısı kesildi veya seçilen takım dolu."


func _leave() -> void:
	local_id = 0
	mode = ""
	touch_motion.clear()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	peer.close()
	lobby.show()
	hud.hide()
	status.text = ""
	state.setup(57, 4)


func _play() -> void:
	lobby.hide()
	hud.show()
	help.text = "WASD / yön tuşları · Space vur · E etkileş"
	minimap.state = state
	minimap.local_id = local_id


func _peer_connected(id: int) -> void:
	if mode == "host":
		peer_players[id] = 0


func _peer_disconnected(id: int) -> void:
	if mode == "host" and peer_players.has(id):
		state.departure(peer_players[id])
		peer_players.erase(id)


@rpc("any_peer", "call_remote", "reliable")
func _request_team(team: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != "host" or not peer_players.has(id) or peer_players[id] != 0:
		return
	var members := 0
	for player in state.players.values():
		if player.team == team and not player.departed:
			members += 1
	if team < 0 or team >= state.islands.size() or members >= 2 or state.winner >= 0 			or state.islands[team].owner != team:
		peer.disconnect_peer(id)
		return
	var player_id := state.add_player(team, "Denizci %d" % (id % 100))
	peer_players[id] = player_id
	_joined.rpc_id(id, player_id, state.seed_value)
	_send_state(id)


@rpc("authority", "call_remote", "reliable")
func _joined(id: int, seed_number: int) -> void:
	if mode != "join":
		return
	local_id = id
	state.setup(seed_number, 4)
	_play()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_motion(direction: Vector2) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == "host" and peer_players.has(id):
		state.set_motion(peer_players[id], direction)


@rpc("any_peer", "call_remote", "reliable")
func _receive_action(action: String, option: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == "host" and peer_players.has(id):
		state.act(peer_players[id], action, option)


func _send_state(id: int) -> void:
	var changes: Array = []
	for island in state.islands:
		var palm_changes: Array = []
		for palm in island.palms:
			palm_changes.append([palm.hp, palm.fronds, palm.fall, palm.hit])
		var cuts: Array = []
		for index in island.cuts:
			cuts.append([index, island.coast[index]])
		changes.append([island.owner, island.stage, island.fill, palm_changes, cuts, island.workshop])
	var visible_players: Dictionary = {}
	for key in state.players:
		var player: Dictionary = state.players[key]
		visible_players[key] = [player.team, player.stock, player.p, player.dir, player.hp,
			player.alive, player.out, player.boat, player.target, player.capture,
			player.wet, player.until, player.message, player.respawn]
	var payload := var_to_bytes([visible_players, state.vessels, changes, state.pacts,
		state.offers, state.winner, state.clock]).compress(FileAccess.COMPRESSION_DEFLATE)
	if id != 0:
		_snapshot.rpc_id(id, payload)
	else:
		_snapshot.rpc(payload)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _snapshot(payload: PackedByteArray) -> void:
	if mode != "join" or local_id == 0:
		return
	var packet: Array = bytes_to_var(payload.decompress_dynamic(32768, FileAccess.COMPRESSION_DEFLATE))
	var packed_players: Dictionary = packet[0]
	var players: Dictionary = {}
	for id in packed_players:
		var p: Array = packed_players[id]
		players[id] = {"team": p[0], "stock": p[1], "p": p[2], "dir": p[3], "hp": p[4],
			"alive": p[5], "out": p[6], "boat": p[7], "target": p[8], "capture": p[9],
			"wet": p[10], "until": p[11], "message": p[12], "respawn": p[13]}
	var vessels: Array = packet[1]
	var changes: Array = packet[2]
	var pacts: Array = packet[3]
	var offers: Array = packet[4]
	var winner: int = packet[5]
	var now: float = packet[6]
	state.players = players
	state.vessels = vessels
	state.pacts = pacts
	state.offers = offers
	state.winner = winner
	state.clock = now
	for index in range(state.islands.size()):
		var island: Dictionary = state.islands[index]
		var update: Array = changes[index]
		island.owner = update[0]
		island.stage = update[1]
		island.fill = update[2]
		var cuts: Array = update[4]
		if island.cuts.size() != cuts.size():
			var coast: PackedVector2Array = island.coast.duplicate()
			for cut in cuts:
				coast[cut[0]] = cut[1]
			island.cuts = cuts
			island.coast = coast
		island.workshop = update[5]
		for p in range(island.palms.size()):
			var palm: Dictionary = island.palms[p]
			var change: Array = update[3][p]
			palm.hp = change[0]
			palm.fronds = change[1]
			palm.fall = change[2]
			palm.hit = change[3]


func _action(action: String, option := 0) -> void:
	if mode == "join":
		if local_id > 0:
			_receive_action.rpc_id(1, action, option)
	elif local_id > 0:
		state.act(local_id, action, option)


func _refresh_ui() -> void:
	var player: Dictionary = state.players[local_id]
	var team: int = player.team
	var stock: Dictionary = player.stock
	var island_index := state.island_at(player.p)
	var zone := "Açık deniz" if island_index < 0 else "Ada %d" % (island_index + 1)
	headline.text = "%s   ·   Ada %d takımı   ·   Can %d" % [zone, team + 1, ceili(player.hp)]
	headline.modulate = Match.COLORS[team].lightened(0.20)
	var workshop: Dictionary = state.islands[team if island_index < 0 else island_index].workshop
	inventory.text = "Tomruk %d  Lif %d  Cevher %d  Toprak %d\nTezgâh · Kereste %d  İp %d  Çivi %d" % [
		stock.log, stock.fiber, stock.ore, stock.soil, workshop.plank, workshop.rope, workshop.nail]
	if state.winner >= 0:
		message.text = "Ada %d bütün takımadayı aldı!" % (state.winner + 1)
	elif player.out:
		message.text = "Elendin · Doğma noktan rakibin elinde"
	elif not player.alive:
		message.text = "Adanda doğacaksın · %d" % ceili(maxf(0.0, player.respawn - state.clock))
	elif player.target >= 0:
		message.text = "Bayrak dikiliyor · %d%%" % int(player.capture / 2.4 * 100.0)
	elif player.boat >= 0 and state.vessels[player.boat].hp < 65 and player.until <= state.clock:
		message.text = "Gövde dayanıklılığı · %d" % state.vessels[player.boat].hp
	elif player.wet > 4.0:
		message.text = "Açık deniz · Yüzme gücü %d%%" % int(clampf(1.0 - player.wet / Match.WATER_GRACE, 0.0, 1.0) * 100.0)
	else:
		message.text = player.message if player.until > state.clock else ""
	var near_dock: bool = island_index >= 0 and player.p.distance_to(state.islands[island_index].dock) < Match.CRAFT_RANGE
	context_label.text = "Kıyı tezgâhı" if near_dock else "Üretim için ahşap iskeleye git"
	for i in range(3):
		var stage: int = state.islands[island_index].stage[i] if near_dock else 0
		craft_buttons[i].text = "%s · %s" % [Match.HULLS[i], Match.RECIPES[i][stage][0]]
	for i in range(pact_buttons.size()):
		var label := "Ada %d" % (i + 1)
		if state.pacts[team] == i:
			label += " · Boz"
		elif state.offers[i] == team:
			label += " · Kabul"
		elif state.offers[team] == i:
			label += " · Bekliyor"
		pact_buttons[i].text = label
		pact_buttons[i].visible = i != team
	minimap.queue_redraw()


func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var root := Control.new()
	canvas.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud = Control.new()
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.hide()

	var info := _panel(hud, Control.PRESET_TOP_LEFT, Vector2(20, 18), Vector2(294, 142))
	var info_box := VBoxContainer.new()
	info.add_child(info_box)
	_label(info_box, "ADA FETHİ", 23)
	headline = _label(info_box, "", 15)
	inventory = _label(info_box, "", 14)
	help = _label(info_box, "", 12)
	help.modulate = Color("#a9c6c9")

	var map_panel := _panel(hud, Control.PRESET_TOP_RIGHT, Vector2(-223, 18), Vector2(204, 250))
	var map_box := VBoxContainer.new()
	map_panel.add_child(map_box)
	_label(map_box, "TAKIMADALAR", 14)
	minimap.custom_minimum_size = Vector2(178, 175)
	map_box.add_child(minimap)
	team_row = HBoxContainer.new()
	map_box.add_child(team_row)
	for i in range(4):
		var button := _button(team_row, str(i + 1), _action.bind("pact", i))
		button.add_theme_font_size_override("font_size", 11)
		button.modulate = Match.COLORS[i].lightened(0.52)
		pact_buttons.append(button)
	_button(map_box, "Odadan çık", _leave)

	var movement := _panel(hud, Control.PRESET_BOTTOM_LEFT, Vector2(20, -157), Vector2(165, 138))
	var pad := GridContainer.new()
	pad.columns = 3
	movement.add_child(pad)
	for direction in [Vector2.ZERO, Vector2.UP, Vector2.ZERO,
			Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]:
		if direction == Vector2.ZERO:
			pad.add_child(Control.new())
			continue
		var arrows := {Vector2.LEFT: "◀", Vector2.UP: "▲", Vector2.RIGHT: "▶", Vector2.DOWN: "▼"}
		var button := _button(pad, arrows[direction], func() -> void: pass)
		button.custom_minimum_size = Vector2(43, 40)
		button.button_down.connect(func() -> void: touch_motion[direction] = direction)
		button.button_up.connect(func() -> void: touch_motion.erase(direction))
	var controls := _panel(hud, Control.PRESET_BOTTOM_RIGHT, Vector2(-290, -222), Vector2(270, 201))
	var stack := VBoxContainer.new()
	controls.add_child(stack)
	context_label = _label(stack, "", 13)
	_button(stack, "Malzemeyi işle  [1]", _action.bind("craft", 3))
	for i in range(3):
		craft_buttons.append(_button(stack, Match.HULLS[i], _action.bind("craft", i)))
	var commands := HBoxContainer.new()
	stack.add_child(commands)
	_button(commands, "Vur", _action.bind("work"))
	_button(commands, "Dal", _action.bind("fronds"))
	_button(commands, "Etkileş", _action.bind("use"))
	_button(commands, "Kaz", _action.bind("dig"))
	_button(commands, "Doldur", _action.bind("fill"))
	message = Label.new()
	hud.add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	message.offset_left = -288
	message.offset_right = 288
	message.offset_top = -94
	message.offset_bottom = -48
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 21)
	message.add_theme_color_override("font_color", CREAM)
	message.add_theme_color_override("font_shadow_color", INK)
	message.add_theme_constant_override("shadow_offset_x", 2)
	message.add_theme_constant_override("shadow_offset_y", 3)
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE

	lobby = _panel(root, Control.PRESET_CENTER, Vector2(-222, -206), Vector2(444, 412))
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	lobby.add_child(menu)
	_label(menu, "ADA FETHİ", 40)
	_label(menu, "Kayığını kur. Kıyıya çık. Bayrağı dik.", 17)
	_button(menu, "Tek başına oyna", _start_solo)
	_label(menu, "Yerel ağ · Aynı takımdan en fazla 2 kişi", 14)
	team_selector = OptionButton.new()
	for i in range(4):
		team_selector.add_item("Ada %d takımı" % (i + 1))
	menu.add_child(team_selector)
	_button(menu, "LAN odası aç", _start_host)
	address = LineEdit.new()
	address.placeholder_text = "Oda sahibinin IP adresi"
	menu.add_child(address)
	_button(menu, "Odaya katıl", _start_join)
	status = _label(menu, "", 14)


func _panel(parent: Control, preset: int, offset: Vector2, dimensions: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	panel.set_anchors_and_offsets_preset(preset)
	panel.offset_left = offset.x
	panel.offset_top = offset.y
	panel.offset_right = offset.x + dimensions.x
	panel.offset_bottom = offset.y + dimensions.y
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0c2933ef")
	style.border_color = Color("#57797a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(13)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _label(parent: Container, value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", CREAM)
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _button(parent: Container, value: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
