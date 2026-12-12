extends SceneTree
## Inspect only at physics boundaries, including when two ticks share one frame.
const INPUTS = preload("giris.gd")
const DEMO = preload("res://maps/kirilmis_burun/demo.tscn")

func _initialize() -> void:
	replay.call_deferred()

func replay() -> void:
	var manual := "--manual" in OS.get_cmdline_user_args()
	var d = DEMO.instantiate()
	d.autonomous = not manual
	d.recording_seed = 191827
	root.add_child(d)
	var path := OS.get_environment("ADA_REPLAY")
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file or Engine.physics_ticks_per_second != 60:
		push_error("Set ADA_REPLAY and run with 60 Hz physics.")
		quit(1)
		return
	file.store_line("tick,x,y,z,yaw,stride,speed,mode,hits,deliveries")
	var last := Vector3.ZERO
	var travel := 0.0
	var frames := Engine.get_process_frames()
	var deliveries := 0
	var count := 361 if manual else 6165
	for tick in count:
		await physics_frame
		if tick >= 2:
			# This is the result of the previous physics tick, before new camera input.
			var point: Vector3 = d.player.global_position
			var displacement := Vector2(point.x-last.x,point.z-last.z).length() if tick > 2 else 0.0
			travel += displacement
			last = point
			if not manual: deliveries = d.brain.camp.completed
			file.store_line("%d,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%d,%d,%d" % [
				tick-1,point.x,point.y,point.z,d.yaw,d.actor.stride,displacement*60,
				-1 if manual else d.brain.state,d.strikes,deliveries])
		if manual and d.started: INPUTS.apply(d,tick)
	file.close()
	print("Process frames ",Engine.get_process_frames()-frames," XZ travel ",travel,
		" hits ",d.strikes," deliveries ",deliveries)
	var passed: bool = travel > 1.0 if manual else d.strikes == 16 and deliveries == 4
	d.queue_free()
	await process_frame
	quit(0 if passed else 1)
