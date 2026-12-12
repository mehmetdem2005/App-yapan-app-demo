extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var demo = preload("../demo.tscn").instantiate()
	demo.autonomous = false
	root.add_child(demo)
	while not demo.started:
		await physics_frame
	var n = demo.get_node("Doga")
	n.set_process(false)
	n.target = n.nearest()
	assert(n.target == 0 and n.plants.size()==44)
	var hud = demo.touch_controls
	for i in 5:
		var event := InputEventScreenTouch.new()
		event.pressed = true
		event.position = hud.get_global_transform_with_canvas() * hud.harvest_rect().get_center()
		root.push_input(event,true)
		event.pressed = false
		root.push_input(event,true)
		assert(n.stock[0]==4-i and n.inventory==i+1)
		assert(not n.plants[0].get_child(4-i).visible)
		print("Harvest ", n.inventory," remaining ",n.stock[0])
	assert(not n.collect() and n.stock[1]==5)
	n.advance(59.9)
	assert(n.stock[0]==0)
	n.advance(0.2)
	assert(n.stock[0]==1 and n.plants[0].get_child(0).visible)
	n.advance(240)
	assert(n.stock[0]==5 and n.inventory==5)
	demo.player.position += Vector3.UP*10
	assert(not n.collect())
	print("PASS five taps, empty, independent stock, timed regrowth, range")
	quit()
