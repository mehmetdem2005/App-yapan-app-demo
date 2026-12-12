extends SceneTree
## Compare projected wrist locations with upper-body motion. Use --fixed-fps 60.
const DEMO = preload("res://maps/kirilmis_burun/demo.tscn")
var rig: Skeleton3D

func _initialize() -> void:
	run.call_deferred()

func point(bone: String) -> Vector3:
	return rig.get_bone_global_pose(rig.find_bone(bone)).origin

func projected(camera: Camera3D, bone: String) -> Vector2:
	var p := rig.to_global(point(bone))
	if camera.is_position_behind(p):
		return Vector2(-1,-1)
	return camera.unproject_position(p)/root.get_visible_rect().size

func axis_angle(left: String, right: String) -> float:
	var span := point(left)-point(right)
	return rad_to_deg(atan2(-span.z,span.x))

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var manual := "--manual" in args
	var first := "--first" in args
	var output := FileAccess.open(OS.get_environment("ADA_POSE"),FileAccess.WRITE)
	if not output:
		push_error("Select a writable CSV file with ADA_POSE.")
		quit(1)
		return
	output.store_line("tick,x,y,z,phase,hip_y,hip_x,hip_yaw,shoulder_yaw,left_x,left_y,right_x,right_y,left_z,right_z,grip_error,foot_error,knee_left,knee_right")
	root.size = Vector2i(1280,720)
	var demo = DEMO.instantiate()
	demo.recording_seed = 191827
	demo.autonomous = not manual
	root.add_child(demo)
	for tick in (360 if manual else 1368):
		await physics_frame
		if not demo.started: continue
		if tick==12 and first: demo._toggle_view()
		if manual:
			demo.touch_controls.move_vector = Vector2.UP if tick>=60 and tick<144 else Vector2.ZERO
		await process_frame
		rig = demo.actor.rig
		var l := projected(demo.camera,"LeftHand")
		var r := projected(demo.camera,"RightHand")
		var p: Vector3 = demo.player.global_position
		var row := [tick,p.x,p.y,p.z,demo.actor.stride,point("Hips").y,point("Hips").x,
			axis_angle("LeftUpLeg","RightUpLeg"),axis_angle("LeftArm","RightArm"),
			l.x,l.y,r.x,r.y,point("LeftHand").z,point("RightHand").z,
			demo.actor.grip_error,demo.actor.foot_error]
		for side in ["Left","Right"]:
			var knee := point(side+"Leg")
			row.append(rad_to_deg((knee-point(side+"UpLeg")).angle_to(point(side+"Foot")-knee)))
		output.store_csv_line(PackedStringArray(row))
	output.close()
	demo.queue_free()
	await process_frame
	quit()
