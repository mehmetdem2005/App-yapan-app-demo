extends SceneTree
## The optional sample must never leak full downward pitch into the old camera.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var demo = preload("res://maps/kirilmis_burun/demo.tscn").instantiate()
	demo.autonomous = false
	root.add_child(demo)
	for step in 20: await physics_frame
	assert(demo.actor.walk==null)
	demo._toggle_motion_sample()
	assert(demo.actor.runner!=null)
	demo._toggle_view()
	for cycle in 3:
		demo.apply_camera_drag(Vector2(0,500))
		for step in 25: await physics_frame
		assert(demo.camera_pitch < -1.38)
		assert(demo.actor.walk.look_down>0.98)
		assert(demo.camera.near<0.06)
		demo._toggle_motion_sample()
		assert(demo.actor.walk==null and demo.camera_pitch>=-0.68)
		assert(is_equal_approx(demo.camera.near,0.15))
		demo._toggle_motion_sample()
		demo.apply_camera_drag(Vector2(0,-500))
		for step in 25: await physics_frame
		assert(demo.actor.walk.look_down<0.02)
		assert(demo.camera.global_transform.is_finite())
	demo.apply_camera_drag(Vector2(0,500))
	for step in 25: await physics_frame
	var look: float = demo.actor.runner.look_down
	var grip: float = demo.actor.runner.relaxed
	demo._toggle_view()
	assert(demo.actor.runner.look_down == look and demo.actor.runner.relaxed == grip)
	await physics_frame
	await process_frame
	assert(demo.actor.runner.look_down>0.25 and demo.actor.runner.look_down<look)
	assert(not demo.first_person)
	var rig: Skeleton3D = demo.actor.rig
	assert(rig.get_bone_pose_scale(rig.find_bone("Head")).x>0.99)
	demo.queue_free()
	await process_frame
	print("Motion sample and view switches passed.")
	quit()
