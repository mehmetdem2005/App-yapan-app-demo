extends Node3D
## Çarpma konumu dünya koordinatındadır. Ağacı dik yerleştir, gerekiyorsa Y ekseninde döndür.

signal damaged(health: float)
signal fell

enum State { STANDING, FALLING, FELLED }

const MODEL := preload("res://assets/karacam/karacam.glb")
const LOD_DISTANCES := [0.0, 20.0, 45.0]
const COLLISION_LAYER := 4
static var _library: Dictionary = {}
static var _broad: Dictionary = {}
@export var broad_crown := false

@export_range(1.0, 1000.0, 1.0) var max_health := 100.0
@export_flags_3d_physics var ground_mask := 2
@export_range(0.1, 2.0, 0.01) var trunk_radius := 0.31
@export_range(0.35, 4.0, 0.01) var fall_duration := 1.4

@onready var pivot: Node3D = $FallPivot
@onready var standing_shape: CollisionShape3D = $FallPivot/TrunkBody/Standing
@onready var fallen_shape: CollisionShape3D = $FallPivot/TrunkBody/Fallen
@onready var stump_shape: CollisionShape3D = $StumpBody/CollisionShape3D

var state := State.STANDING
var health := 0.0
var landing_reach := 0.0
var cut_height := 0.0


static func get_models(broad := false) -> Dictionary:
	if _library.is_empty():
		var asset := MODEL.instantiate()
		for child in asset.get_children():
			if child is MeshInstance3D:
				_library[child.name] = child.mesh
				if child.name == &"TrunkLOD0":
					_library[&"pivot_height"] = child.position.y
		var support_mesh: ArrayMesh = _library[&"TrunkLOD2"]
		_library[&"support_points"] = support_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		_library[&"trunk_length"] = _library[&"TrunkLOD0"].get_aabb().end.y
		_broad = _library.duplicate()
		var modeler := preload("res://moduller/05-agac/karacam.gd").new()
		modeler.build(_library, false)
		modeler.build(_broad, true)
		asset.free()
	return _broad if broad else _library


func _ready() -> void:
	var library := get_models(broad_crown)
	health = max_health
	add_model(self, library[&"Stump"])
	cut_height = library[&"pivot_height"]
	pivot.position.y = cut_height
	var trunk: Mesh = library[&"TrunkLOD0"]
	var crown: Mesh = library[&"CrownLOD0"]
	var bounds := trunk.get_aabb().merge(crown.get_aabb())
	var trunk_length: float = library[&"trunk_length"]
	landing_reach = trunk_length * 0.77
	configure_cylinder(stump_shape, pivot.position.y, trunk_radius)
	configure_cylinder(standing_shape, trunk_length * 0.74, trunk_radius)
	configure_cylinder(fallen_shape, landing_reach, trunk_radius * 0.64)

	for lod in LOD_DISTANCES.size():
		var upper_range: float = LOD_DISTANCES[lod + 1] if lod + 1 < LOD_DISTANCES.size() else 0.0
		var trunk_visual := add_model(pivot, library["TrunkLOD%d" % lod], LOD_DISTANCES[lod], upper_range)
		var crown_visual := add_model(pivot, library["CrownLOD%d" % lod], LOD_DISTANCES[lod], upper_range)
		# All LODs must have the same distance origin.
		trunk_visual.custom_aabb = bounds
		crown_visual.custom_aabb = bounds
		# Only the nearest crown casts shadows on the mobile preset.
		if lod > 0:
			crown_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func configure_cylinder(collision: CollisionShape3D, height: float, radius: float) -> void:
	var cylinder := CylinderShape3D.new()
	cylinder.height = height
	cylinder.radius = radius
	collision.shape = cylinder
	collision.position.y = height * 0.5


func add_model(parent: Node3D, mesh: Mesh, near := 0.0, far := 0.0) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.visibility_range_begin = near
	model.visibility_range_end = far
	model.visibility_range_begin_margin = 0.6 if near > 0.0 else 0.0
	model.visibility_range_end_margin = 0.6 if far > 0.0 else 0.0
	parent.add_child(model)
	return model


## Dönen değer bu vuruşun hasar uygulayıp uygulamadığını bildirir.
func hit(damage: float, source_position: Vector3) -> bool:
	if state != State.STANDING or not is_finite(damage) or damage <= 0.0:
		return false
	health = maxf(0.0, health - damage)
	if health == 0.0:
		state = State.FALLING
		var away := global_position - source_position
		away.y = 0.0
		if away.length_squared() < 0.0001:
			away = global_basis.x
		begin_fall.call_deferred(away.normalized())
	damaged.emit(health)
	return true


func begin_fall(world_direction: Vector3) -> void:
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	var direction := global_basis.inverse() * world_direction
	direction.y = 0.0
	direction = direction.normalized()
	var axis := Vector3.UP.cross(direction)
	var hinge := direction * trunk_radius * 0.80
	var angle := landing_angle(world_direction, direction, axis, hinge)
	standing_shape.set_deferred("disabled", true)

	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var tilt := set_fall_angle.bind(axis, hinge)
	tween.tween_method(tilt, 0.0, angle, fall_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_method(tilt, angle, angle - 0.027, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_method(tilt, angle - 0.027, angle, 0.16)
	await tween.finished
	pivot.force_update_transform()
	fallen_shape.set_deferred("disabled", false)
	state = State.FELLED
	fell.emit()


func landing_angle(world_direction: Vector3, direction: Vector3, axis: Vector3, hinge: Vector3) -> float:
	var pivot_origin := pivot.global_position
	var reach := landing_reach * global_basis.y.length()
	var target := pivot_origin + world_direction * reach
	var query := PhysicsRayQueryParameters3D.create(target + Vector3.UP * 6.0, target - Vector3.UP * 9.0, ground_mask)
	query.exclude = [$StumpBody.get_rid(), $FallPivot/TrunkBody.get_rid()]
	var surface := get_world_3d().direct_space_state.intersect_ray(query)
	var slope := 0.0
	if not surface.is_empty():
		slope = clampf((surface.position.y - global_position.y) / reach, -0.40, 0.50)
	var points: PackedVector3Array = _library[&"support_points"]
	var low := deg_to_rad(45.0)
	var high := deg_to_rad(112.0)
	for iteration in 9:
		var mid := (low + high) * 0.5
		var rotation := Quaternion(axis, mid)
		var offset := Vector3.UP * cut_height + hinge - rotation * hinge
		var grounded := false
		for point in points:
			if point.y < 0.9:
				continue
			var turned := rotation * point + offset
			if turned.y <= slope * turned.dot(direction) + 0.045:
				grounded = true
				break
		if grounded:
			high = mid
		else:
			low = mid
	return low


func set_fall_angle(angle: float, axis: Vector3, hinge: Vector3) -> void:
	var rotation := Quaternion(axis, angle)
	pivot.quaternion = rotation
	pivot.position = Vector3.UP * cut_height + hinge - rotation * hinge


# Use the real bark contour at the break, not the larger gameplay collider.
func bark_point(from: Vector3, angle: float) -> Vector3:
	var ray := to_local(from)
	var radial := Vector2(ray.x,ray.z).normalized().rotated(angle)
	var ring: Array[Vector2] = []
	if not _library.has("seam"):
		var trunk: Mesh = _library[&"TrunkLOD0"]
		var verts: PackedVector3Array = trunk.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in verts:
			if absf(v.y)<0.002:
				var p := Vector2(v.x,v.z)
				if not ring.has(p):
					ring.append(p)
		ring.sort_custom(func(a: Vector2,b: Vector2): return a.angle()<b.angle())
		_library["seam"] = ring
	ring = _library["seam"]
	var radius := 0.266
	for i in ring.size():
		var cross_point = Geometry2D.segment_intersects_segment(Vector2.ZERO,radial,ring[i-1],ring[i])
		if cross_point != null:
			radius = cross_point.length()
			break
	return to_global(Vector3(radial.x*radius,cut_height,radial.y*radius))


func scar(from: Vector3, angle: float) -> void:
	var depth := 1.0 - health/max_health
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 18:
		var section: Array[Vector3] = []
		for k in [i,i+1]:
			var u: float = k / 9.0 - 1.0
			var p := to_local(bark_point(from,angle+u*(0.31+0.55*depth)))
			var normal := Vector3(p.x,0,p.z).normalized()
			var width := (0.023+depth*0.047)*(1.0-u*u)*(1.0+0.12*sin(8.0*k))
			for y in [-width,0.0,width]:
				section.append(p+normal*(0.003+0.004*depth)+Vector3.UP*y)
		for j in [0,1,3,1,4,3,1,2,4,2,5,4]:
			surface.set_color(Color("603419") if j%3==1 else Color("ffc981"))
			surface.add_vertex(section[j])
	surface.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(mat)
	var wound := add_model(self,surface.commit())
	wound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fell.connect(wound.queue_free,CONNECT_ONE_SHOT)
