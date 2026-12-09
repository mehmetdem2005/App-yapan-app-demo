extends SceneTree

const Match := preload("res://scripts/match.gd")
const Game := preload("res://main.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _expect(result: bool, description: String) -> void:
	if not result:
		failures += 1
		push_error(description)


func _run() -> void:
	_test_rules()
	_test_crafting()
	await _test_lan()
	print("ADA FETHI: %s" % ("PASS" if failures == 0 else "%d failure(s)" % failures))
	quit(0 if failures == 0 else 1)


func _test_rules() -> void:
	var game := Match.new()
	game.setup(53, 2)
	var first_coast: PackedVector2Array = game.islands[0].coast
	game.setup(54, 2)
	_expect(first_coast != game.islands[0].coast, "New seed changes coast")
	game.setup(53, 2)
	_expect(first_coast == game.islands[0].coast, "Same seed reproduces coast")
	var a := game.add_player(0, "Player A")
	var b := game.add_player(1, "Player B")
	game.hurt(b, 150)
	_expect(not game.players[b].out, "Death while owning home allows respawn")
	game.tick(3.3)
	_expect(game.players[b].alive, "Player respawns on their island")
	game.players[b].p += Vector2(7, 0)
	game.players[a].p = game.islands[1].p
	game.act(a, "use")
	game.tick(2.5)
	_expect(game.islands[1].owner == 0 and game.winner == -1, "Claim updates owner and the survivor can still retake")
	game.players[a].p += Vector2(7, 0)
	game.players[b].p = game.islands[1].p
	game.act(b, "use")
	game.tick(2.5)
	_expect(game.islands[1].owner == 1, "Survivor can reclaim spawn")
	game.act(a, "pact", 1)
	game.act(b, "pact", 0)
	_expect(game.pacts == [1, 0], "Mutual alliance")
	game.tick(0.2)
	game.act(a, "pact", 1)
	_expect(game.pacts == [-1, -1], "Unilateral betrayal")
	game.tick(0.2)
	game.players[b].p += Vector2(7, 0)
	game.players[a].p = game.islands[1].p
	game.act(a, "use")
	game.tick(2.5)
	game.hurt(b, 150)
	game.tick(0.1)
	_expect(game.players[b].out and game.winner == 0, "Losing a life after losing home eliminates and decides victory")


func _test_crafting() -> void:
	var game := Match.new()
	game.setup(78, 3)
	var a := game.add_player(0, "Woodcutter")
	var b := game.add_player(0, "Shipwright")
	var home: Dictionary = game.islands[0]
	var palm: Dictionary = home.palms[0]
	game.players[a].p = palm.p
	game.act(a, "fronds")
	game.tick(0.2)
	for i in range(3):
		game.act(a, "work")
		game.tick(0.2)
	_expect(palm.fronds > 0 and palm.fronds < (1 << Match.FROND_COUNT) - 1 and palm.hp == 0 and game.players[a].stock.log == 4, "Harvest frond separately and fell tree")
	game.players[a].p = home.dock
	game.players[b].p = home.dock
	game.act(a, "craft", 3)
	game.act(b, "craft", 0)
	_expect(home.stage[0] == 1 and game.vessels.is_empty(), "Shared workshop accepts first boat component")
	game.tick(0.2)
	game.act(b, "craft", 0)
	_expect(game.vessels.size() == 1 and home.stage[0] == 0, "Final component launches boat")
	if game.vessels.is_empty():
		return
	game.players[a].p = game.vessels[0].p
	game.players[b].p = game.vessels[0].p
	game.tick(0.2)
	game.act(a, "use")
	game.act(b, "use")
	_expect(game.vessels[0].pilot == a and game.vessels[0].passenger == b, "Both teammates board")
	game.set_motion(a, -home.p.normalized())
	game.tick(0.2)
	_expect(game.players[a].p == game.players[b].p, "Passenger moves with pilot")
	var shore: Vector2 = home.coast[5]
	var original_coast: PackedVector2Array = home.coast.duplicate()
	var digger := game.add_player(0, "Digger")
	game.players[digger].p = shore.move_toward(home.p, 1.3)
	game.players[digger].dir = home.p.direction_to(shore)
	game.act(digger, "dig")
	_expect(game.players[digger].stock.soil == 2 and home.coast != original_coast, "Digging changes coastline and grants soil")


func _test_lan() -> void:
	var server_root := Node.new()
	server_root.name = "HostRoot"
	root.add_child(server_root)
	var client_root := Node.new()
	client_root.name = "ClientRoot"
	root.add_child(client_root)
	set_multiplayer(SceneMultiplayer.new(), server_root.get_path())
	set_multiplayer(SceneMultiplayer.new(), client_root.get_path())
	var server: Node = Game.instantiate()
	var client: Node = Game.instantiate()
	server_root.add_child(server)
	client_root.add_child(client)
	server._start_host()
	client.address.text = "127.0.0.1"
	client._start_join()
	for i in range(100):
		await create_timer(0.025).timeout
		if client.local_id > 0 and client.state.players.has(client.local_id):
			break
	_expect(client.local_id > 0 and client.state.players.has(client.local_id), "LAN client receives assigned player")
	_expect(client.state.seed_value == server.state.seed_value, "LAN client shares match seed")
	if client.state.players.has(client.local_id):
		var initial: Vector2 = server.state.players[client.local_id].p
		client.touch_motion["test"] = Vector2.DOWN
		await create_timer(0.36).timeout
		client.touch_motion.clear()
		_expect(server.state.players[client.local_id].p.distance_to(initial) > 1.0, "LAN input reaches authority")
	server._leave()
	client._leave()
	server_root.queue_free()
	client_root.queue_free()
	await process_frame
