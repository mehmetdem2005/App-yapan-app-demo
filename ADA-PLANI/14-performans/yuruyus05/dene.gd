extends "../teshis04/kayit.gd"
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	dest = OS.get_environment("ADA_CAPTURE")
	mode = args[0] if args.size() else ""
	if mode not in ["03","05"] or dest.is_empty() or DirAccess.make_dir_recursive_absolute(dest)!=OK:
		push_error("Set ADA_CAPTURE and select 03 or 05")
		quit(1)
		return
	output = FileAccess.open(dest.path_join("run.csv"),FileAccess.WRITE)
	if output==null:
		quit(1)
		return
	var header := "track,target,tick,x,y,z,horizontal,actual,gap_mm,floor,slope,phase,support,hips,head,eye,step_length"
	for side in ["L","R"]:
		for name in ["knee","elbow","wrist_delta","heel_x","heel_z","heel_mm","fore_x","fore_z","fore_mm"]:
			header += ","+side+"_"+name
	output.store_line(header)
	d = DEMO.instantiate()
	d.actor.tool.free()
	d.actor.bundle.free()
	d.actor.free()
	d.actor = Probe.new()
	d.actor.mode = mode
	d.autonomous = false
	d.recording_seed = 191827
	RenderingServer.render_loop_enabled = false
	root.add_child(d)
	while not d.started: await physics_frame
	rig = d.actor.rig
	locate_markers()
	if mode=="05": d.actor.walk = d.actor.Step05.new()
	else: d.actor.walk = d.actor.Run.new()
	d._toggle_view()
	if "--walk" in args:
		await walking(args)
	elif "--island" in args:
		await island(args)
	else:
		d.yaw = 0
		d.player.rotation.y = 0
		for track in TRACKS:
			await course(track)
	output.close()
	d.queue_free()
	await process_frame
	print(mode," OK ",frame," frames")
	quit()

func walking(args: PackedStringArray) -> void:
	var film := "--film" in args or "--quick" in args
	if "--eye" not in args: d._toggle_view()
	d.get_node("Hud").visible = false
	last = d.player.global_position
	for t in 510:
		await physics_frame
		if t==6: d.apply_camera_drag(Vector2(-0.88/0.0048,0))
		var target := 0.0
		if t>=48 and t<120: target = 0.85
		if t>=120 and t<230: target = 1.4
		if t>=230 and t<334: target = 2.2
		if t>=334 and t<436: target = 3.2
		d.touch_controls.move_vector = Vector2.UP*target/d.walk_speed
		if "--eye" in args:
			var look := 1.14*(smoothstep(55,120,t)-smoothstep(413,487,t))
			d.apply_camera_drag(Vector2(0,(d.camera_pitch+0.20+look)/0.0045))
		await process_frame
		if t>=30:
			record("island",target,t)
			if film and t%2==0:
				if "--quick" not in args or t in [42,68,92,114,130,138,146,154,162,170,178,186,198,208,252,262,272,282,302,354,374,390,420,442,454,464,490]:
					shoot(args,t)
		last = d.player.global_position

func shoot(args: PackedStringArray, t: int) -> void:
	var camera: Camera3D = d.camera
	var orig := camera.global_transform
	var fov := camera.fov
	if "--side" in args or "--front" in args:
		var aim: Vector3 = d.player.global_position+Vector3.UP*0.91
		var offset := Vector3(1.64,0.53,0.28) if "--side" in args else Vector3(0.23,0.41,2.5)
		camera.global_position = aim+d.actor.global_basis*offset
		camera.look_at(aim)
		camera.fov = 64 if "--side" in args else 48
	camera.force_update_transform()
	RenderingServer.force_draw(false,1.0/60)
	var image := root.get_texture().get_image()
	var number := t if "--quick" in args else frame
	if image.save_jpg(dest.path_join("%04d.jpg"%number),0.96)!=OK:
		push_error("Could not save film frame")
		quit(1)
	frame += 1
	camera.global_transform = orig
	camera.fov = fov
