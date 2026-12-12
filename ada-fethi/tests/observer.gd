extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var d = preload("res://maps/kirilmis_burun/demo.tscn").instantiate()
	d.recording_seed = int(OS.get_environment("ADA_SEED")) if OS.has_environment("ADA_SEED") else 191827
	root.add_child(d)
	var state := -1
	var hits := 0
	var hand := 0.0
	var leg := 0.0
	var takes := {}
	for i in 60*220:
		await physics_frame
		if not d.started: continue
		if d.brain.state!=state:
			state = d.brain.state
			print(i," ",d.brain.NAMES[state]," ",d.player.position," ",d.brain.camp.completed)
		if d.strikes!=hits:
			hits = d.strikes
			takes[d.actor.take] = true
			print(i," Contact ",hits," ",d.actor.contact," ",d.contact_error," grip ",d.actor.grip_error)
			if d.contact_error>0.015: quit(1); return
		if d.chop_time>=0:
			hand = maxf(hand,d.actor.grip_error)
			leg = maxf(leg,d.actor.foot_error)
		if d.brain.camp.completed==4 and state==d.Brain.Mode.ROAM:
			print("max wrist ",hand," max ankle ",leg)
			d._toggle_observer()
			var ok: bool = hits==16 and takes.size()==4 and not d.autonomous and d.brain.wood==0 and hand<0.025 and leg<0.025
			d.queue_free()
			await process_frame
			quit(0 if ok else 1)
			return
	push_error("No completed shelter")
	quit(1)
