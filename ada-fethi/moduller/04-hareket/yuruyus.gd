extends RefCounted
## Phase-sampled Blender controls. The character body still owns horizontal motion.
const KEYS = preload("adim.gd").KEYS
enum { HIP_X, HIP_Y, HIP_TURN, HIP_BANK, CHEST_TURN, CHEST_BANK,
	GRIP_X, GRIP_Y, GRIP_Z, GRIP_PITCH, GRIP_YAW }
var values := PackedFloat32Array()
var weight := 0.0
var stepping := 0.0
var hip := Vector3.ZERO
var grip := Vector3.ZERO
var chest := 0.0
var pelvis := 0.0
var bank := 0.0
var hip_bank := 0.0

func _init() -> void:
	values.resize(KEYS[0].size())

func sample(phase: float, gait: float, free: float, load_amount: float) -> void:
	var frame := fposmod(phase,1.0)*(KEYS.size()-1)
	var i := mini(floori(frame),KEYS.size()-2)
	for k in values.size():
		values[k] = lerpf(KEYS[i][k],KEYS[i+1][k],frame-i)
	weight = free
	stepping = free*gait
	var upper := stepping*(1.0-0.42*load_amount)
	hip = Vector3(values[HIP_X],values[HIP_Y],0)*0.01*stepping
	hip.y += (0.049-0.012*load_amount)*weight
	grip = Vector3(values[GRIP_X],values[GRIP_Y],values[GRIP_Z])*0.01*upper
	pelvis = values[HIP_TURN]*stepping
	hip_bank = values[HIP_BANK]*stepping
	chest = values[CHEST_TURN]*upper
	bank = values[CHEST_BANK]*upper

func spine_angles(part: String, portion: float) -> Vector2:
	if part == "Hips":
		return Vector2(pelvis,hip_bank)
	if part == "Head" or part == "Neck":
		return Vector2(chest,bank)*(0.08 if part=="Head" else 0.32)
	return Vector2(pelvis,hip_bank).lerp(Vector2(chest,bank),inverse_lerp(0.31,1.0,portion))

func trailing_heel(phase: float) -> float:
	# Roll off the forefoot only after the planted part of stance.
	return smoothstep(0.43,0.55,phase)*(1.0-smoothstep(0.55,0.70,phase))*stepping

func palm_basis(side: float, axis: Vector3) -> Basis:
	var x := -side*axis
	var y := Vector3(-side*0.42,0.32,1.0).normalized()
	var along := y.slide(x)
	if along.length_squared() < 0.001:
		along = Vector3.UP.slide(x)
	var aligned := along.normalized().slerp(y,0.52 if side>0 else 0.35)
	var z := x.cross(aligned).normalized()
	return Basis(aligned.cross(z),aligned,z)

# The left hand is free on the way to a task. Gather both arms before contact.
var first_person := false
var look_down := 0.0
var relaxed := 1.0
var swing := 0.0

func update_hold(delta: float, phase: float, braced: bool, occupied: bool) -> void:
	var target := look_down if first_person else 1.0
	if braced or occupied:
		target = 0.0
	relaxed = move_toward(relaxed,target,delta*3.6)
	swing = -cos(phase*TAU-0.26)*stepping

func low_hold() -> float:
	return smoothstep(0.0,1.0,relaxed)*weight

func resting_wrist() -> Vector3:
	return Vector3(0.285-0.03*swing,0.891+0.039*swing*swing+0.026*swing,0.044+0.197*swing)

func resting_palm() -> Basis:
	var direction := Vector3(-0.1,-1.0,0.14+0.42*swing).normalized()
	var x := Vector3.FORWARD.slide(direction).normalized()
	return Basis(x,direction,x.cross(direction))

var raised_axis := Vector3.UP
var previous_forearm := {}

# Parallel transport about the solved forearm. Limit only axial roll, keeping
# both endpoints fixed and preserving the current frame's wrist target.
func stabilize_roll(side: String, proposed: Basis, axis: Vector3, dt: float) -> Basis:
	var result := proposed
	if previous_forearm.has(side):
		var last: Basis = previous_forearm[side]
		var carried := Basis(Quaternion(last.y.normalized(),axis))*last
		var twist := carried.x.signed_angle_to(proposed.x,axis)
		var limit := dt*deg_to_rad(540.0)
		result = Basis(axis,clampf(twist,-limit,limit))*carried
	if dt>0.0:
		previous_forearm[side] = result.orthonormalized()
	return result

var heading := Vector3.BACK
var incline := 0.0

func ground_motion(displacement: Vector3, slope: float, dt: float) -> void:
	displacement.y = 0.0
	if displacement.length_squared()>0.000002:
		heading = heading.lerp(displacement.normalized(),1.0-exp(-dt*22.0))
	incline = lerpf(incline,smoothstep(0.08,0.41,slope),1.0-exp(-dt*19.0))

func step_target(side: float, distance: float) -> Vector3:
	var direction := Vector3(clampf(heading.x,-0.46,0.46),0,heading.z)
	return Vector3(side*0.108,0,-0.028)+distance*direction

func keep_foot_on_side(foot: Vector3, side: float) -> Vector3:
	var outer := lerpf(0.177,0.15,incline)
	foot.x = side*clampf(side*foot.x,0.073,outer)
	return foot
