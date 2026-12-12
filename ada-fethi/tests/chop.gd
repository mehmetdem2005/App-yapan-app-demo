extends SceneTree

const Demo := preload("res://maps/kirilmis_burun/demo.tscn")
const PineScene := preload("res://assets/karacam/devrilebilir_cam.tscn")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var demo = Demo.instantiate()
	demo.autonomous = false
	root.add_child(demo)
	for frame in 40:
		await physics_frame
	var pine := PineScene.instantiate()
	demo.add_child(pine)
	pine.global_position = demo.player.global_position - demo.player.global_basis.z*1.9
	demo._toggle_view()
	for frame in 5:
		await physics_frame
	if demo._aimed_tree() != pine:
		push_error("Camera missed pine")
		quit(1)
		return
	demo.request_tree_hit()
	var hits := 0
	for frame in 170:
		await physics_frame
		if demo.chop_time < 0:
			continue
		if demo.chop_time < 0.6:
			demo.request_tree_hit()
		var expected := 100 if demo.chop_time < 0.8 else 75
		if pine.health != expected:
			push_error("Wrong contact timing at %s" % demo.chop_time)
			quit(1)
			return
		if pine.health == 75:
			hits += 1
		for side in [-1,1]:
			var actor = demo.actor
			var hand = actor.rig.get_bone_global_pose(actor.rig.find_bone("LeftHand" if side==1 else "RightHand"))
			var center = hand.origin + hand.basis.y*0.094 + hand.basis.z*0.049
			var target = actor.tool.position+actor.tool.basis.y*(actor.slide if side<0 else -0.081)
			if center.distance_to(target)>0.001:
				push_error("Grip error at %s" % demo.chop_time)
				quit(1)
				return
	demo._toggle_view()
	print("Health ",pine.health," post-contact frames ",hits)
	var ok: bool = hits>0 and pine.health==75 and demo.chop_time<0
	demo.chop_audio.stop()
	demo.queue_free()
	await process_frame
	await process_frame
	quit(0 if ok else 1)
