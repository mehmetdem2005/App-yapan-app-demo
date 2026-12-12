extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var d = preload("res://maps/kirilmis_burun/demo.tscn").instantiate()
	d.recording_seed = 191827
	d.autonomous = false
	RenderingServer.render_loop_enabled = false
	root.add_child(d)
	while not d.started:
		await physics_frame
	d.set_physics_process(false)
	d.get_node("Hud").visible = false
	d.visual.visible = false
	var forest = d.get_node("IslandView/PineForest")
	var pos: Vector3 = d.player.global_position
	var trees = forest._positions
	var t: Vector3 = trees[0].origin
	for i in trees.size():
		var p: Vector3 = trees[i].origin
		if p.distance_to(pos) < t.distance_to(pos):
			t = p
	var broad: Vector3 = trees[10].origin
	var hill: Vector3 = trees[5].origin
	var eye := pos + Vector3.UP * 1.55
	var views := [
		[eye, t + Vector3.UP * 3.6, 64],
		[t + Vector3(1.4,1.6,-0.8),t + Vector3.UP * 4, 72],
		[t + Vector3(8,3,0), t + Vector3.UP * 3.7, 58],
		[t + Vector3(1,4,23), t + Vector3.UP * 3.7, 40],
		[t + Vector3(0,10,42), t + Vector3.UP * 3.7, 35],
		[broad + Vector3(-9,2,3), broad + Vector3.UP*4, 54],
		[hill + Vector3(-6,2,7), hill + Vector3.UP*4.4, 57],
		[broad + Vector3(2,1.6,1), broad + Vector3.UP*4.0, 68],
		[broad + Vector3(-8,3,-6), broad + Vector3.UP*4.1, 57],
	]
	var film := "--film" in OS.get_cmdline_user_args()
	if film:
		views.clear()
		for shot in 3:
			for frame in 72:
				var u := smoothstep(-0.18,1.18,float(frame)/71.0)
				if shot == 0:
					views.append([t + Vector3(8,2.4+u,-4+u*8), t + Vector3.UP*3.6,54])
				elif shot == 1:
					views.append([broad + Vector3(2-1.5*u,1.6,1+u),broad + Vector3.UP*(3.0+2.3*u),71])
				else:
					views.append([broad + Vector3(-8.5,2.4+1.3*u,-6+8*u),broad + Vector3.UP*4,56])
	var folder := OS.get_environment("ADA_CAPTURE")
	if folder.is_empty():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	for i in views.size():
		d.player.global_position = views[i][0] - Vector3.UP * 1.55
		d.camera.global_position = views[i][0]
		d.camera.look_at(views[i][1])
		d.camera.fov = views[i][2]
		d.camera.force_update_transform()
		forest._update_buckets()
		await process_frame
		for frame in (1 if film and i%72 != 0 else 2):
			RenderingServer.force_draw(false,1.0/60)
		root.get_texture().get_image().save_jpg(folder.path_join("%03d.jpg" % i),0.97)
	quit()
