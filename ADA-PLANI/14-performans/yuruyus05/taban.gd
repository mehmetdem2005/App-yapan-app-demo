extends "dene.gd"
## Non-shipping checks at the actual foot surface, including weighted toes.
const CHECKS := [[13787,3772,13788,13806,13513,13512,13613,13608],
	[9025,4692,9035,8712,8704,8705,1337,9072,8628,8650]]
var pins := [[],[]]
var bottom: FileAccess

func locate_markers() -> void:
	super.locate_markers()
	var body := rig.get_node("model") as MeshInstance3D
	var data := body.mesh.surface_get_arrays(0)
	for index in 2:
		for id in CHECKS[index]:
			var parts := []
			for j in range(id*4,id*4+4):
				var weight: float = data[Mesh.ARRAY_WEIGHTS][j]
				if weight<=0: continue
				var bind: int = data[Mesh.ARRAY_BONES][j]
				var bone := rig.find_bone(body.skin.get_bind_name(bind))
				assert(bone>=0)
				parts.append([bone,body.skin.get_bind_pose(bind)*data[Mesh.ARRAY_VERTEX][id],weight])
			assert(not parts.is_empty())
			pins[index].append(parts)
	bottom = FileAccess.open(dest.path_join("taban.csv"),FileAccess.WRITE)
	bottom.store_line("track,target,tick,L_min_mm,R_min_mm")

func record(track: String, speed: float, t: int) -> void:
	super.record(track,speed,t)
	if track=="island": return
	var row := [track,speed,t]
	for foot in pins:
		var lowest := INF
		for vertex in foot:
			var pos := Vector3.ZERO
			for term in vertex:
				pos += (rig.get_bone_global_pose(term[0])*term[1])*term[2]
			lowest = minf(lowest,(rig.to_global(pos)-origin).dot(normal))
		row.append(1000*lowest)
	bottom.store_csv_line(PackedStringArray(row))
	if t%60==0 or t==831: bottom.flush()

func course(track: String) -> void:
	if "--brake" not in OS.get_cmdline_user_args():
		await super.course(track)
		return
	if track!="flat": return
	var body := ramp(track)
	for speed in [0.85,1.4,2.2,3.2]:
		for i in 8:
			d.player.global_position = body.to_global(Vector3(0.35,0,32))+Vector3.UP*0.08
			d.player.velocity = Vector3.ZERO
			last = d.player.global_position
			var release := 140+roundi(i*60.0*120.0/(8.0*(86 if speed<1 else (113 if speed<2 else (147 if speed<3 else 169)))))
			for t in release+70:
				await physics_frame
				d.touch_controls.move_vector = Vector2.UP*speed/d.walk_speed if t>=36 and t<release else Vector2.ZERO
				await process_frame
				if t>=release-3: record("stop"+str(i),speed,t-release)
				last = d.player.global_position
	body.queue_free()
	await process_frame
