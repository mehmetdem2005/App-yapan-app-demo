extends SceneTree
## Godot 4.7.2. Sample the animated mesh independently of the IK solver's targets.
const INPUTS = preload("giris.gd")
const DEMO = preload("res://maps/kirilmis_burun/demo.tscn")
const SIDES := ["Left", "Right"]
const FIELDS := ["tick","mode","hits","load","x","y","z","yaw","speed","slope","gait","stride","plant","side","phase","heel_x","heel_y","heel_z","heel_gap","fore_x","fore_y","fore_z","fore_gap","knee","ankle_delta","wrist_delta","wrist_error","ankle_error","head_y","hip_y",
	"hand_world_delta","forearm_world_delta","hand_target_error","rigid_x","rigid_z"]
var rig: Skeleton3D
var markers := {}
var previous_rotation := {}
var previous_position: Vector3

func _initialize() -> void:
	sample.call_deferred()

func locate_markers() -> void:
	var body := rig.get_node("model") as MeshInstance3D
	var arrays := body.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	assert(arrays[Mesh.ARRAY_WEIGHTS].size()==4*vertices.size())
	for side in SIDES:
		var sign_x := 1.0 if side=="Left" else -1.0
		for region in ["heel","fore"]:
			var best := -1
			for i in vertices.size():
				var v := vertices[i]
				if v.x*sign_x < 0.07 or v.y > 0.02:
					continue
				if region=="heel" and v.z > -0.05: continue
				if region=="fore" and (v.z < 0.055 or v.z > 0.11): continue
				if best<0 or v.y<vertices[best].y: best = i
			assert(best >= 0)
			var influences := []
			for j in range(best*4,best*4+4):
				var weight: float = arrays[Mesh.ARRAY_WEIGHTS][j]
				if weight<=0.0: continue
				var bind: int = arrays[Mesh.ARRAY_BONES][j]
				var bone := rig.find_bone(body.skin.get_bind_name(bind))
				assert(bone>=0)
				var local := body.skin.get_bind_pose(bind)*vertices[best]
				influences.append([bone,local,weight])
				if region=="heel" and rig.get_bone_name(bone)==side+"Foot":
					markers[side+"rigid"] = [[bone,local,1.0]]
			assert(not influences.is_empty())
			assert(region!="heel" or markers.has(side+"rigid"))
			markers[side+region] = influences
			print(side," ",region," vertex ",best," ",vertices[best])

func marker(key: String) -> Vector3:
	var point := Vector3.ZERO
	for term in markers[key]:
		point += (rig.get_bone_global_pose(term[0])*term[1])*term[2]
	return rig.to_global(point)

func joint(key: String) -> Vector3:
	return rig.get_bone_global_pose(rig.find_bone(key)).origin

func angle_step(bone: String, world := false) -> float:
	var id := rig.find_bone(bone)
	var key := ("world/" if world else "local/")+bone
	var current := rig.get_bone_pose_rotation(id).normalized()
	if world:
		var basis := rig.global_basis*rig.get_bone_global_pose(id).basis
		current = basis.orthonormalized().get_rotation_quaternion().normalized()
	var prior: Quaternion = previous_rotation.get(key,current)
	previous_rotation[key] = current
	return rad_to_deg(prior.angle_to(current))

## The level control only exists during --manual --flat. Place it above the island
## after scene initialization to leave the forest layout and spawn yaw unchanged.
func flat_control(demo: Node3D) -> void:
	var platform := StaticBody3D.new()
	platform.collision_layer = demo.TERRAIN_LAYER
	platform.collision_mask = 0
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(24,1,24)
	collision.shape = box
	platform.add_child(collision)
	demo.add_child(platform)
	var start: Vector3 = demo.player.global_position
	platform.global_position = Vector3(start.x,39.5,start.z)
	demo.player.global_position = Vector3(start.x,40.08,start.z)

func sample() -> void:
	var out := OS.get_environment("ADA_TRACE")
	var file := FileAccess.open(out,FileAccess.WRITE)
	if not file:
		push_error("Set ADA_TRACE to the output CSV file.")
		quit(1)
		return
	file.store_csv_line(FIELDS)
	var d = DEMO.instantiate()
	var manual := "--manual" in OS.get_cmdline_user_args()
	d.autonomous = not manual
	d.recording_seed = 191827
	root.add_child(d)
	for tick in (360 if manual else 6164):
		await physics_frame
		if not d.started: continue
		if not rig:
			if manual and "--flat" in OS.get_cmdline_user_args():
				flat_control(d)
			rig = d.actor.rig
			locate_markers()
			previous_position = d.player.global_position
		if manual:
			INPUTS.apply(d,tick)
		await process_frame
		var actor = d.actor
		var p: Vector3 = d.player.global_position
		var speed := Vector2(p.x-previous_position.x,p.z-previous_position.z).length()*60.0
		previous_position = p
		var slope := -1.0
		if d.player.is_on_floor(): slope = rad_to_deg(d.player.get_floor_angle())
		for side in SIDES:
			var phase := fposmod(actor.stride+(0.5 if side=="Right" else 0.0),1.0)
			var row := [tick, d.brain.state if not manual else -1, d.strikes, actor.load_weight,
				p.x,p.y,p.z,actor.global_rotation.y,speed,slope,actor.gait,actor.stride,actor.plant,side,phase]
			for region in ["heel","fore"]:
				var point := marker(side+region)
				var ground: Dictionary = d._terrain_surface(Vector2(point.x,point.z))
				if ground.is_empty():
					push_error("Terrain missing at tick "+str(tick))
					quit(1)
					return
				row.append_array([point.x,point.y,point.z,point.y-ground.position.y])
			var rigid := marker(side+"rigid")
			var knee := joint(side+"Leg")
			var thigh := knee-joint(side+"UpLeg")
			var shin := joint(side+"Foot")-knee
			row.append_array([rad_to_deg(thigh.angle_to(shin)),angle_step(side+"Foot"),
				angle_step(side+"Hand"),actor.grip_error,actor.foot_error,joint("Head").y,joint("Hips").y,
				angle_step(side+"Hand",true),angle_step(side+"ForeArm",true),
				joint(side+"Hand").distance_to(actor.hand_targets[side]),rigid.x,rigid.z])
			file.store_csv_line(PackedStringArray(row))
	file.close()
	d.queue_free()
	await process_frame
	quit()
