extends "res://moduller/04-hareket/kosu.gd"
## Isolate framing, then try an inexpensive gait variant using the existing controls.
var mode := "base"

func advance(dt: float, speed: float, turn: float, occupied: bool, breath: float) -> void:
	var prior := intensity
	super.advance(dt,speed,turn,occupied,breath)
	if mode=="unframe": framing = 0.0
	if mode not in ["tempo","trial"] or occupied: return
	intensity = lerpf(prior,smoothstep(1.75,4.95,speed),1.0-exp(-dt*18.0))
	support = minf(0.54,(0.675+0.008*intensity-0.205*incline)/cycle_length(speed,0.0))

func cycle_length(speed: float, load_amount: float) -> float:
	if mode not in ["tempo","trial"] or load_amount>0.0:
		return super.cycle_length(speed,load_amount)
	# Two footsteps per cycle. Preserve phase, root position and collision speed.
	var rate := 85.0+47.0*(speed-0.85)
	if speed>1.4: rate = 111.0+28.0*(speed-1.4)
	if speed>3.2: rate = 161.4+13.0*(speed-3.2)
	return clampf(speed*120.0/rate,1.09,3.55)*(1.0-0.055*incline)

func prepare_arm(index: int, start: Vector3, a: float, b: float) -> void:
	super.prepare_arm(index,start,a,b)
	if mode!="trial" or index!=0: return
	# Vary the free elbow during the backswing while carrying the wrist with it.
	var flex := deg_to_rad(arm_speed*(-12.0+17.0*arm_drive+4.0*(lag-arm_drive)))
	var bend := Basis(Vector3.RIGHT,-flex)
	wrist[0] = Transform3D(bend*wrist[0].basis,elbow[0]+bend*(wrist[0].origin-elbow[0]))

func step_position(t: float, length: float) -> float:
	if mode not in ["tempo","trial"]: return super.step_position(t,length)
	var lead := support*lerpf(0.46,0.44,intensity)
	if t<=support: return (lead-t)*length
	var u := (t-support)/(1.0-support)
	# Ease into flight. Match the support velocity at both boundaries with
	# short cubic tangents instead of overshooting the reachable foot arc.
	var edge := (1.0-u if u>0.5 else u)
	var turn := edge*pow(maxf(0.0,1.0-edge/(0.15*support)),2)
	var adjustment := (1.0-support)*turn*signf(u-0.5)
	return length*(lead-support+support*smoothstep(0.0,1.0,u)+adjustment)

func flight_height(u: float) -> float:
	if mode not in ["tempo","trial"]: return super.flight_height(u)
	return maxf(0.0,sin(PI*u))*stepping*intensity*intensity*0.097

func sample(phase: float, gait: float, free: float, load_amount: float) -> void:
	super.sample(phase,gait,free,load_amount)
	if mode in ["tempo","trial"]:
		# Smaller vertical arc. Never move the collision body or solve extra contacts.
		var neutral := lerpf(0.015,-0.002,intensity)-incline*0.022
		hip.y = lerpf(hip.y,neutral,0.38*stepping)
