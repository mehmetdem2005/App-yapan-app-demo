extends RefCounted
## Transport the actual hand bind frame onto the desired palm direction.
## The hand's local X is nearly a quarter turn from the forearm's X, mirrored per side.
static func forearm(current: Basis, bind: Basis, palm: Basis, axis: Vector3) -> Basis:
	var neutral := current*bind
	var ref := Basis(Quaternion(neutral.y.normalized(),axis))*neutral
	var goal := Basis(Quaternion(palm.y.normalized(),axis))*palm
	var roll := ref.x.signed_angle_to(goal.x,axis)
	return (Basis(axis,roll)*current).orthonormalized()
