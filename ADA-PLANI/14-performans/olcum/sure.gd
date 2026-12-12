extends SceneTree
## Independent timing pass. Do not run capture or mesh sampling at the same time.
const DEMO = preload("res://maps/kirilmis_burun/demo.tscn")

func _initialize() -> void:
	measure.call_deferred()

func measure() -> void:
	var path := OS.get_environment("ADA_TIMING")
	var output := FileAccess.open(path, FileAccess.WRITE)
	if not output or Engine.physics_ticks_per_second != 60:
		push_error("Set ADA_TIMING to a writable file and use 60 Hz physics.")
		quit(1)
		return
	var demo = DEMO.instantiate()
	demo.recording_seed = 191827
	root.add_child(demo)
	var cpu := DisplayServer.get_name() == "headless"
	var warmup := 120 if cpu else 36
	var samples := 6044 if cpu else 120
	var elapsed := PackedInt64Array()
	if not cpu and root.size != Vector2i(1280,720):
		push_error("Run at 1280x720.")
		quit(1)
		return
	print("Driver ",DisplayServer.get_name()," viewport ",root.size," CPU interval only ",cpu)
	var previous := 0
	for index in warmup + samples:
		if cpu:
			await physics_frame
			previous = Time.get_ticks_usec()
			await process_frame
		else:
			await RenderingServer.frame_post_draw
		var current := Time.get_ticks_usec()
		if index >= warmup:
			elapsed.append(current-previous)
		previous = current
	output.store_line("index,us")
	for i in elapsed.size():
		output.store_line("%d,%d" % [i+warmup,elapsed[i]])
	output.close()
	demo.queue_free()
	await process_frame
	quit()
