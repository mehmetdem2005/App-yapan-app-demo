extends RefCounted
## Third-person observation framing. Fade into the shared interaction shot.
const WALK_FOV := 50.0

static func target(point: Vector3, zoom: float) -> Vector3:
	return point-Vector3.UP*(0.376*(1.0-zoom))

static func position(point: Vector3, view: Basis, zoom: float) -> Vector3:
	return point-view*Vector3(0,0.75,0.68)*(1.0-zoom)
