extends RefCounted
## Keep the eye inside the head envelope and reduce the walking bounce.
## Use the same skeleton for the hands and the third-person shot.
const VERTICAL_FOV := 68.0
const LOWEST_PITCH := -1.39

static func eye(head: Vector3, blend: float) -> Vector3:
	var stable := Vector3(head.x*0.28,1.635+(head.y-1.59)*0.32,0.01+head.z*0.2)
	return (head+Vector3(0,0.075,0.085)).lerp(stable,blend)

# Translate the eye with the neck while the player looks down.
# Camera rotation stays on the existing pivot so input remains one-to-one.
static func manual_eye(head: Vector3, blend: float, down: float) -> Vector3:
	var forward := Vector3(head.x*0.36,1.645+(head.y-1.57)*0.31,head.z*0.7+0.211)
	return eye(head,blend).lerp(forward,down)

# Only check the extra forward offset when looking down. Keep the rendered
# eye on the player's side of nearby terrain and tree trunks.
static func unobstructed(actor: Node3D, point: Vector3, mask: int) -> Vector3:
	var target := actor.to_global(point)
	if point.z < 0.18:
		return target
	var start := actor.to_global(Vector3(0,point.y,0))
	var ray := PhysicsRayQueryParameters3D.create(start,target,mask)
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return target
	return start+start.direction_to(target)*maxf(0.0,start.distance_to(hit.position)-0.075)
