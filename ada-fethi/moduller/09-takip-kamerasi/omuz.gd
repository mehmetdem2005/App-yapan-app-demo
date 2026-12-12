extends RefCounted
## Third-person observation framing. Fade into the shared interaction shot.
const WALK_FOV := 50.0

static func target(point: Vector3, zoom: float) -> Vector3:
	return point-Vector3.UP*(0.376*(1.0-zoom))

static func position(point: Vector3, view: Basis, zoom: float) -> Vector3:
	return point-view*Vector3(0,0.75,0.68)*(1.0-zoom)

# Manual running camera. Pull in at an obstruction and ease out after passing it.
var fraction := 1.0

func follow(pivot: Node3D, camera: Camera3D, mask: int, delta: float, running := true) -> void:
	var arm := Vector3(0.64,0.25,3.6) if running else Vector3(1.05,0.55,4.8)
	# At steep upward angles the terrain shortens the boom. Move beside the shoulder.
	var upward := smoothstep(0.42,1.48,pivot.rotation.x)
	arm = arm.lerp(Vector3(1.12,0.18,1.27),upward)
	var aim := pivot.global_position
	var end := pivot.to_global(arm)
	var ray := PhysicsRayQueryParameters3D.create(aim,end,mask)
	var collision := pivot.get_world_3d().direct_space_state.intersect_ray(ray)
	var available := 1.0
	if not collision.is_empty():
		available = clampf((aim.distance_to(collision.position)-0.16)/arm.length(),0.0,1.0)
	fraction = minf(available,lerpf(fraction,1.0,1.0-exp(-delta*7.5)))
	camera.position = arm*fraction
	camera.rotation = Vector3(-0.178,0,0)
	camera.fov = 52 if running else 66
