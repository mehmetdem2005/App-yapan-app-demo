extends SceneTree
## Run with --fixed-fps 60 from the Godot project. No timing numbers from this pass.
const DEMO = preload("res://maps/kirilmis_burun/demo.tscn")
const STARTS := [36, 750, 912, 1248]
const LENGTH := 120
const SEED_VALUE := 191827

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var out := OS.get_environment("ADA_CAPTURE")
	if out.is_empty() or DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error("Set ADA_CAPTURE to a writable output directory.")
		quit(1)
		return
	var demo = DEMO.instantiate()
	demo.recording_seed = SEED_VALUE
	RenderingServer.render_loop_enabled = false
	root.add_child(demo)
	demo.chop_audio.process_mode = Node.PROCESS_MODE_DISABLED
	var route := FileAccess.open(out.path_join("route.csv"), FileAccess.WRITE)
	route.store_line("frame,tick,mode,x,y,z,yaw,stride")
	var count := 0
	for tick in STARTS.back()+LENGTH:
		await physics_frame
		if tick == 12 and "--first" in OS.get_cmdline_user_args():
			demo._toggle_view()
		if tick % 2 or not STARTS.any(func(start): return tick >= start and tick < start+LENGTH):
			continue
		await process_frame
		RenderingServer.force_draw(false, 1.0/60)
		var image := root.get_texture().get_image()
		var path := out.path_join("%04d.jpg" % count)
		if image.save_jpg(path, 0.96) != OK:
			push_error(path)
			quit(1)
			return
		var point: Vector3 = demo.player.global_position
		route.store_line("%d,%d,%d,%.6f,%.6f,%.6f,%.6f,%.6f" % [
			count,tick,demo.brain.state,point.x,point.y,point.z,demo.yaw,demo.actor.stride])
		if count % 30 == 0:
			print(tick," ",image.get_size()," ",demo.brain.NAMES[demo.brain.state])
		count += 1
	route.close()
	demo.queue_free()
	await process_frame
	quit(0 if count == STARTS.size()*LENGTH/2 else 1)
