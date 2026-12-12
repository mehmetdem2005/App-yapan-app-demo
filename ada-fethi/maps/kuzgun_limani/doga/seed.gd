extends RefCounted

# Separate streams by layer and centimetre location. No dependence on creation order.
static func at(world: int, layer: String, p: Vector3) -> int:
	return ("%d/%s/%d/%d" % [world,layer,roundi(p.x*100),roundi(p.z*100)]).hash()
