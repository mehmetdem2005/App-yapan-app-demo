extends SceneTree
## Same player inputs drive both views. Optional frame capture only on a graphical display.
const DEMO = preload("res://maps/kirilmis_burun/demo.tscn")
var previous := {}
var rig: Skeleton3D
var trace: FileAccess

func _initialize() -> void:
	run.call_deferred()

func bone(tag: String) -> Transform3D:
	return rig.get_bone_global_pose(rig.find_bone(tag))

func sample(d: Node3D, t: int, side: String) -> void:
	var a = d.actor
	var hand := bone(side+"Hand")
	var arm := bone(side+"ForeArm")
	var axis := arm.origin.direction_to(hand.origin)
	var rest := rig.get_bone_rest(rig.find_bone(side+"Hand")).basis
	var base := arm.basis*rest
	var carry := Basis(Quaternion(base.y.normalized(),hand.basis.y.normalized()))*base
	var roll := rad_to_deg(carry.x.signed_angle_to(hand.basis.x,hand.basis.y))
	var flex := rad_to_deg(axis.angle_to(hand.basis.y))
	var angle := hand.basis.get_rotation_quaternion()
	var delta := rad_to_deg(angle.angle_to(previous.get(side,angle)))
	previous[side] = angle
	var l := side=="Left"
	var handle: Vector3 = a.tool.position+a.tool.basis.y*(-0.081 if l else a.slide)
	var gap := (hand*Vector3(0,0.094,0.049)).distance_to(handle)
	var point := rig.to_global(hand.origin)
	var uv: Vector2 = d.camera.unproject_position(point)/root.get_visible_rect().size
	var inside: bool = not d.camera.is_position_behind(point) and Rect2(0,0,1,1).has_point(uv)
	var knee := bone(side+"Leg").origin
	var foot := bone(side+"Foot").origin
	var hip := bone(side+"UpLeg").origin
	var pos: Vector3 = d.player.global_position
	var row := [t,side,int(d.first_person),pos.x,pos.y,pos.z,d.yaw,a.pace,a.stride,a.walk.low_hold(),
		flex,roll,delta,gap,hand.origin.y,hand.origin.z,int(inside),rad_to_deg((knee-hip).angle_to(foot-knee)),
		foot.y,foot.z,bone("Hips").origin.y,a.grip_error,a.foot_error,rad_to_deg((arm.origin-bone(side+"Arm").origin).angle_to(axis)),
		d.chop_time,a.work,d.brain.state,d.strikes]
	trace.store_csv_line(PackedStringArray(row))

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var camp := "--camp" in args
	var dest := OS.get_environment("ADA_CAPTURE")
	var film := DisplayServer.get_name()!="headless"
	if dest.is_empty() or DirAccess.make_dir_recursive_absolute(dest)!=OK:
		push_error("Set ADA_CAPTURE to an output directory.")
		quit(1)
		return
	trace = FileAccess.open(dest.path_join("run.csv"),FileAccess.WRITE)
	if not trace:
		push_error("Cannot create run.csv")
		quit(1)
		return
	trace.store_line("tick,side,view,x,y,z,yaw,pace,phase,loose,flex,roll,turn,gap,hand_y,hand_z,inside,knee,foot_y,foot_z,hip_y,error,foot_error,elbow,cut,work,state,hits")
	var d = DEMO.instantiate()
	d.recording_seed = 191827
	d.autonomous = camp
	RenderingServer.render_loop_enabled = false
	root.add_child(d)
	var count := 0
	var previous_drag := 0.0
	for t in (830 if camp else 390):
		await physics_frame
		if not d.started: continue
		if camp:
			if t==12 and "--first" in args: d._toggle_view()
		elif t==8:
			d.apply_camera_drag(Vector2(-0.88/0.0048,0))
			if "--first" in args: d._toggle_view()
		if not camp:
			if "--switch" in args and t in [106,128,169,224]: d._toggle_view()
			d.touch_controls.move_vector = Vector2.UP if t>=50 and t<302 else Vector2.ZERO
			d.touch_controls.sprint_pressed = t>=98 and t<265
			var down := smoothstep(175,231,t)*(1.0-smoothstep(254,312,t)) if "--first" in args and "--switch" not in args else 0.0
			d.apply_camera_drag(Vector2(0,1.18*(down-previous_drag)/0.0045))
			previous_drag = down
		await process_frame
		if t<30: continue
		rig = d.actor.rig
		for side in ["Left","Right"]: sample(d,t,side)
		if t%2: continue
		var quick := "--quick" in args
		if quick and t not in [36,82,106,128,134,140,146,152,158,164,174,196,212,228,238,248,258,282,312,362]: continue
		if film:
			RenderingServer.force_draw(false,1.0/60)
			var frame := root.get_texture().get_image()
			if frame.save_jpg(dest.path_join("%04d.jpg"%(t if quick else count)),0.97)!=OK:
				quit(1)
				return
		count+=1
	trace.close()
	d.queue_free()
	await process_frame
	print("Frames ",count)
	quit(0 if count==(400 if camp else 180) or "--quick" in args else 1)
