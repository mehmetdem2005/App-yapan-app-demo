extends Node3D
## Yatay girdi ve tek zemin örneği. Hız yalnız animasyon ve ölçüm içindir.
var velocity := Vector3.ZERO
var ground_normal := Vector3.UP

func is_on_floor() -> bool:
	return ground_normal.y > 0.0

func get_floor_angle() -> float:
	return ground_normal.angle_to(Vector3.UP)

func advance(target: Vector3, delta: float, forest: Node) -> void:
	velocity = Vector3.ZERO
	var step := Vector2(target.x,target.z) * delta
	if step.is_zero_approx():
		return
	var start := Vector2(global_position.x,global_position.z)
	var next := start + step
	for tree in forest._active.values():
		var center := Vector2(tree.global_position.x,tree.global_position.z)
		var radius: float = 0.34 + tree.trunk_radius * tree.global_basis.x.length()
		if next.distance_squared_to(center) < radius*radius:
			next = center + (next-center).normalized()*radius
	var point := Vector3(next.x,global_position.y,next.y)
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP,point-Vector3.UP,2)
	var surface := get_world_3d().direct_space_state.intersect_ray(ray)
	if surface.is_empty() or surface.normal.y < 0.7:
		return
	ground_normal = surface.normal
	velocity = (surface.position-global_position)/delta
	velocity.y = 0.0
	global_position = surface.position
