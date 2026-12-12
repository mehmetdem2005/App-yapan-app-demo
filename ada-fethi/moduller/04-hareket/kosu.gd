extends "res://moduller/04-hareket/yuruyus.gd"
## An optional locomotion layer. The player capsule and the work clock are independent.
const FRAMES = preload("kosu_egrisi.gd").FRAMES
enum { ARM, LAG, HIPS, THORAX, SIDE_CM, HEIGHT_CM, BANK }

var intensity := 0.0
var arm_speed := 0.0
var framing := 0.0
var support := 0.54
var fast_walk := 0.0
var turn_in := 0.0
var breathing := 0.0
var arm_drive := 0.0
var lag := 0.0
var anticipating := false
var planned_approach := false
var wrist := [Transform3D.IDENTITY,Transform3D.IDENTITY]
var elbow := [Vector3.ZERO,Vector3.ZERO]
var curve := PackedFloat32Array([0,0,0,0,0,0,0])

func advance(dt: float, speed: float, turn: float, occupied: bool, breath: float) -> void:
	var target := smoothstep(3.32,5.36,speed) if not occupied else 0.0
	intensity = lerpf(intensity,target,1.0-exp(-dt*18.0))
	arm_speed = lerpf(arm_speed,intensity,1.0-exp(-dt*12.0))
	framing = lerpf(framing,1.0 if first_person else 0.0,1.0-exp(-dt*15.0))
	turn_in = lerpf(turn_in,turn,1.0-exp(-dt*9.0))
	breathing = breath
	fast_walk = smoothstep(2.05,3.2,speed)
	support = lerpf(0.54-0.1*fast_walk,0.222,intensity)

func cycle_length(speed: float, load_amount: float) -> float:
	# Distance for two steps. Shorten only a little on a slope, not once per foot.
	var walk_length := clampf(1.04+speed*0.19-load_amount*0.12,1.0,1.74)
	var running := clampf(speed/1.67,2.12,3.48)
	return lerpf(walk_length,running,intensity)*(1.0-lerpf(0.23,0.09,intensity)*incline)

func sample(phase: float, gait: float, free: float, load_amount: float) -> void:
	super.sample(phase,gait,free,load_amount)
	var frame := fposmod(phase,1.0)*(FRAMES.size()-1)
	var i := mini(floori(frame),FRAMES.size()-2)
	for k in curve.size():
		curve[k] = lerpf(FRAMES[i][k],FRAMES[i+1][k],frame-i)
	var blend := intensity*(1.0-load_amount)
	hip.x = lerpf(hip.x,curve[SIDE_CM]*0.01*stepping,blend)
	hip.y = lerpf(hip.y,0.052*free+curve[HEIGHT_CM]*0.01*stepping,blend)
	pelvis = lerpf(pelvis,curve[HIPS]*stepping,blend)
	chest = lerpf(chest,curve[THORAX]*stepping,blend)
	bank = lerpf(bank,curve[BANK]*stepping,blend)
	hip_bank *= 1.0-0.48*blend
	arm_drive = lerpf(-cos(phase*TAU-0.25),curve[ARM],blend)*stepping
	lag = lerpf(-cos(phase*TAU-0.61),curve[LAG],blend)*stepping

func update_hold(dt: float, _phase: float, braced: bool, occupied: bool) -> void:
	# Working and load pickup own the two-handed pose. A camera switch never does.
	var gather := braced or occupied or anticipating
	# The observer pauses for 0.38 s before starting work. Manual input keeps its response.
	var reach_rate := 3.25 if planned_approach else 5.0
	relaxed = move_toward(relaxed,0.0 if gather else 1.0,dt*(reach_rate if gather else 3.5))
	swing = arm_drive

func step_position(t: float, length: float) -> float:
	var lead := lerpf(0.27-0.07*fast_walk,0.088,intensity)
	if t<=support:
		return (lead-t)*length
	var u := (t-support)/(1.0-support)
	# Match the backward ground velocity on each side of the flight interval.
	var recovery := smoothstep(0.0,1.0,u)-u
	return length*(lead-support+support*u+recovery*lerpf(support,0.58,intensity))

func heel_lift(t: float, u: float) -> float:
	var rise := smoothstep(support*0.52,support,t)
	return rise*(1.0-smoothstep(0.02,0.35,u))*stepping

func flight_height(u: float) -> float:
	var peak := sin(PI*pow(u,0.77))
	return maxf(0.0,peak)*stepping*intensity*0.127

func foot_pitch(u: float) -> float:
	return (0.93*sin(PI*pow(u,0.69))-0.34*sin(PI*u))*stepping*intensity

func prepare_arm(index: int, start: Vector3, a: float, b: float) -> void:
	# Angles from vertical, lengths from the imported skeleton. Index 0 is left.
	var left := index==0
	var s := 1.0 if left else -1.0
	var drive := arm_drive*s
	var trailing := lag*s
	var eye := framing*(1.0-look_down)
	var upper := -9.0+19.0*drive
	var lower := 14.0+22.0*trailing
	var shoulder_out := 0.25
	var inward := -0.01
	if left:
		upper = lerpf(upper,-18.0+34.0*drive,arm_speed)
		lower = lerpf(lower,69.0+30.0*drive+7.0*trailing,arm_speed)
		upper += eye*(6.0+5.0*drive)
		lower += eye*(8.0+3.0*drive)
		shoulder_out += 0.065*arm_speed
		inward = -0.08-0.22*arm_speed-0.13*maxf(drive,0.0)
	else:
		# The carried object has less travel and trails the unloaded arm.
		upper = lerpf(-8.0+11.0*drive,-14.0+16.0*drive,arm_speed)
		lower = lerpf(26.0+11.0*trailing,52.0+13.0*trailing,arm_speed)
		upper += eye*lerpf(48.0,57.0,arm_speed)-8.0*drive+incline*4.0
		lower += eye*lerpf(65.0,40.0,arm_speed)-8.0*trailing+incline*2.0
		shoulder_out += 0.05
		inward = 0.085-0.21*eye
	upper += -2.0*breathing*(1.0-stepping)+turn_in*s*6.0
	lower += 1.3*breathing-5.0*look_down*arm_speed
	var up := deg_to_rad(upper)
	var low := deg_to_rad(lower)
	var humerus := Vector3(s*shoulder_out,-cos(up),sin(up)).normalized()
	var line := Vector3(s*inward,-cos(low),sin(low)).normalized()
	elbow[index] = start+humerus*a
	var x := Vector3(s,0,0).cross(line).normalized()
	var palm := Basis(x,line,x.cross(line))
	var roll := deg_to_rad(9.0+8.0*trailing+eye*10.0 if left else 7.0+eye*12.0+5.0*trailing)
	# Subtle extension lags the elbow. A relaxed hand need not be rigidly collinear.
	var fold := 6.0-3.0*trailing if left else -4.5-6.0*eye+1.8*trailing
	palm = Basis(line,roll)*palm*Basis(Vector3.RIGHT,deg_to_rad(fold))
	if not left:
		palm = Basis(Vector3.RIGHT,deg_to_rad(8.0*eye))*palm
	wrist[index] = Transform3D(palm,elbow[index]+line*b)

func carry_frame(slide: float, local_grip: Vector3) -> Transform3D:
	var right: Transform3D = wrist[1]
	var axis := right.basis.x
	var x := Vector3.RIGHT.slide(axis).normalized()
	var pose := Basis(x,axis,x.cross(axis))*Basis(Vector3.UP,-1.04+0.15*lag)
	return Transform3D(pose,right*local_grip-axis*slide)
