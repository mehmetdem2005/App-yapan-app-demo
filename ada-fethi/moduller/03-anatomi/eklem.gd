extends RefCounted
## Visual joint constraints. Only the arm solver writes bone poses.
const GRIP := Vector3(0,0.094,0.049)
const FLEX := 0.21

static func elbow(root: Vector3, target: Vector3, a: float, b: float, pole: Vector3) -> Vector3:
	var axis := root.direction_to(target)
	var distance := clampf(root.distance_to(target),absf(a-b)+0.001,a+b-0.001)
	var along := (a*a-b*b+distance*distance)/(2.0*distance)
	return root+axis*along+pole.slide(axis).normalized()*sqrt(maxf(0.0,a*a-along*along))

# Follow the actual forearm. Recompute the wrist about the same contact point
# instead of rotating a fixed wrist after the solve and displacing the fingers.
static func hand_frame(frame: Basis, wrist: Vector3, shoulder: Vector3, upper: float,
		lower: float, pole: Vector3, strength: float) -> Transform3D:
	var anchor := wrist+frame*GRIP
	var target := wrist
	var basis := frame
	for pass_index in 3:
		var pivot := elbow(shoulder,target,upper,lower,pole)
		var line := pivot.direction_to(target)
		var angle := frame.y.angle_to(line)
		var blend := strength*maxf(0.0,1.0-FLEX/maxf(angle,0.00001))
		var turn := Quaternion(frame.y.normalized(),line)
		basis = Basis(Quaternion.IDENTITY.slerp(turn,blend))*frame
		target = anchor-basis*GRIP
	return Transform3D(basis,target)
