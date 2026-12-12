extends SceneTree
## Simulate touch movement and drag through the normal input paths.
const DEMO = preload("res://maps/kirilmis_burun/demo.tscn")

# Diagnostics live outside the exported game. Limits describe this route and rig.
var peak_flex := 0.0
var peak_offset := 0.0
var peak_knee := 0.0
var min_side := INF
var grip_error := 0.0

func bone(rig: Skeleton3D, key: String) -> Transform3D:
	return rig.get_bone_global_pose(rig.find_bone(key))

func check_pose(actor: Node3D, rig: Skeleton3D, side: String) -> void:
	var hand := bone(rig,side+"Hand")
	var forearm := hand.origin-bone(rig,side+"ForeArm").origin
	var hip := bone(rig,side+"UpLeg").origin
	var knee := bone(rig,side+"Leg").origin
	var foot := bone(rig,side+"Foot").origin
	var ref_point := hip.lerp(foot,0.515)
	var sign_x := 1.0 if side=="Left" else -1.0
	peak_flex = maxf(peak_flex,rad_to_deg(forearm.angle_to(hand.basis.y)))
	peak_knee = maxf(peak_knee,rad_to_deg((knee-hip).angle_to(foot-knee)))
	peak_offset = maxf(peak_offset,absf(knee.x-ref_point.x))
	min_side = minf(min_side,foot.x*sign_x)
	if side=="Right" or actor.walk.low_hold()<0.001:
		var target: Vector3 = actor.tool.position+actor.tool.basis.y*(actor.slide if side=="Right" else -0.081)
		grip_error = maxf(grip_error,(hand*Vector3(0,0.094,0.049)).distance_to(target))

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var output := OS.get_environment("ADA_CAPTURE")
	var filming := DisplayServer.get_name()!="headless"
	if filming and (output.is_empty() or DirAccess.make_dir_recursive_absolute(output)!=OK):
		push_error("Set ADA_CAPTURE.")
		quit(1)
		return
	if "--adim02" not in OS.get_cmdline_user_args():
		push_error("Use -- --adim02")
		quit(1)
		return
	var d = DEMO.instantiate()
	d.autonomous = false
	d.recording_seed = 191827
	RenderingServer.render_loop_enabled = false
	root.add_child(d)
	var previous := 0.0
	var count := 0
	var last := {}
	var peak := 0.0
	for tick in 450:
		await physics_frame
		if not d.started: continue
		if tick==12: d._toggle_view()
		var drive := Vector2.ZERO
		if tick>=45 and tick<122: drive = Vector2.UP
		if tick>=226 and tick<304: drive = Vector2(0.17,-0.52)
		d.touch_controls.move_vector = drive
		var curve := smoothstep(135,208,tick)*(1.0-smoothstep(312,398,tick))
		d.apply_camera_drag(Vector2(0,1.19*(curve-previous)/0.0045))
		previous = curve
		await process_frame
		if tick<30: continue
		var rig: Skeleton3D = d.actor.rig
		for side in ["Left","Right"]:
			check_pose(d.actor,rig,side)
			var q := bone(rig,side+"Hand").basis.get_rotation_quaternion()
			if last.has(side):
				peak = maxf(peak,rad_to_deg(q.angle_to(last[side])))
			last[side] = q
		if tick in [36,96,174,212,244,254,266,320,355,414]:
			print(tick," pitch ",d.camera_pitch," eye ",d.actor.to_local(d.camera.global_position))
		if tick==212:
			var front: Vector3 = -d.camera.global_basis.z
			var down: bool = d.first_person and d.camera_pitch < -1.38 and is_equal_approx(d.camera.fov,68)
			if not down or front.y > -0.99 or front.dot(-d.player.global_basis.z) <= 0.0:
				push_error("Downward view did not engage.")
				quit(1)
				return
		if tick%2: continue
		if filming:
			RenderingServer.force_draw(false,1.0/60)
			var image := root.get_texture().get_image()
			if image.save_jpg(output.path_join("%04d.jpg"%count),0.97)!=OK:
				quit(1)
				return
		count+=1
	print("Frames ",count," max hand rotation per tick ",peak)
	print("Wrist ° ",peak_flex," knee ° ",peak_knee," offset m ",peak_offset," side m ",min_side," grip m ",grip_error)
	var within_limits := peak_flex<15.0 and peak_offset<0.033 and min_side>0.05 and peak_knee<97.0 and grip_error<0.001
	var level: bool = is_equal_approx(d.camera_pitch,-0.2)
	d.apply_camera_drag(Vector2(0,500))
	d._toggle_view()
	var passed: bool = count==210 and not d.first_person and d.camera_pitch>=-0.68 and peak<10.0 and within_limits and level
	d.queue_free()
	await process_frame
	quit(0 if passed else 1)
