extends "dene.gd"
## Offline audit of the entire lower sole. Never referenced by the game.
var vertices := {}
var surface_log: FileAccess

func locate_markers() -> void:
	super.locate_markers()
	surface_log = FileAccess.open(dest.path_join("near.csv"),FileAccess.WRITE)
	surface_log.store_line("tick,speed,side,minmm,id")
	var body := rig.get_node("model") as MeshInstance3D
	var arrays := body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for side in SIDES:
		vertices[side] = []
		for i in points.size():
			if (points[i].x>0)!=(side=="Left") or points[i].y>0.012: continue
			var terms := []
			for n in range(i*4,i*4+4):
				var weight: float = arrays[Mesh.ARRAY_WEIGHTS][n]
				if weight<=0: continue
				var bind: int = arrays[Mesh.ARRAY_BONES][n]
				var bone := rig.find_bone(body.skin.get_bind_name(bind))
				assert(bone>=0)
				terms.append([bone,body.skin.get_bind_pose(bind)*points[i],weight])
			markers[str(i)] = terms
			vertices[side].append(i)

func record(track: String, speed: float, t: int) -> void:
	super.record(track,speed,t)
	if t%2: return
	for side in SIDES:
		var low_id := -1
		var lowest := INF
		for id in vertices[side]:
			var point := marker(str(id))
			var hit: Dictionary = d._terrain_surface(Vector2(point.x,point.z))
			assert(not hit.is_empty())
			var gap: float = (point-hit.position).dot(hit.normal)*1000.0
			if gap<lowest:
				lowest = gap
				low_id = id
		surface_log.store_csv_line(PackedStringArray([t,speed,side,lowest,low_id]))
	surface_log.flush()
