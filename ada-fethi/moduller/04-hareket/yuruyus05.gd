extends "res://moduller/04-hareket/kosu.gd"
## Visual gait only. All positions are actor local, +Z forward and +X left.
const KEYS05 = preload("taban05.gd").KEYS
const ANKLE := 0.10846
const HEEL := -0.0399
const BALL := 0.13856
const HIP_DROP := 0.06031
const REACH := 0.838
var roll_toes := Vector2.ZERO
var grade := 0.0
var crossfall := 0.0
var jog := 0.0
var pace05 := 0.0
var blend := 1.0
var leg_length := Vector2.ZERO
var stride_amount := 0.0
var stance_height := Vector2.ZERO
var side_slope := Vector2.ZERO

func ground_motion(displacement: Vector3, slope: float, dt: float) -> void:
	super.ground_motion(displacement,slope,dt)
	var distance := Vector2(displacement.x,displacement.z).length()
	if distance>0.002:
		grade = lerpf(grade,clampf(displacement.y/distance,-0.38,0.38),1.0-exp(-dt*14.0))

func advance(dt: float, speed: float, turn: float, occupied: bool, breath: float) -> void:
	super.advance(dt,speed,turn,occupied,breath)
	pace05 = speed
	jog = smoothstep(2.18,3.45,speed)
	# Leave the original work choreography in charge during a task.
	blend = move_toward(blend,0.0 if occupied else 1.0-smoothstep(3.35,5.0,speed),dt*6.0)
	var contact := lerpf(0.625,0.511,smoothstep(0.65,2.23,speed))
	contact = lerpf(contact,0.335,jog)
	support = lerpf(support,lerpf(contact,0.222,intensity),blend)

func cycle_length(speed: float, load_amount: float) -> float:
	var rate := 86.0+49.0*(speed-0.85)
	if speed>1.4: rate = 112.95+42.0*(speed-1.4)
	if speed>2.2: rate = 146.55+22.0*(speed-2.2)
	if speed>3.2: rate = 168.55+12.74*(speed-3.2)
	var distance := clampf(120.0*speed/rate,0.93,3.45)
	distance *= 1.0-0.065*incline-0.12*absf(grade)
	if blend>=1.0: return distance
	return lerpf(super.cycle_length(speed,load_amount),distance,blend)

func sample(phase: float, gait: float, free: float, load_amount: float) -> void:
	super.sample(phase,gait,free,load_amount)
	# Transfer weight over the support side, with the sternum counter-rotating.
	var walk_mix := blend*free*(1.0-intensity)
	var stride_scale := smoothstep(0.3,1.55,pace05)
	var settle := 0.5+0.5*cos((phase-0.034)*TAU*2)
	var drop := lerpf(0.017,0.041,stride_scale)+0.006*jog
	hip.y = lerpf(hip.y,0.060-drop*settle*stride_amount,walk_mix)
	hip.x = lerpf(hip.x,sin((phase-0.012)*TAU)*lerpf(0.033,0.018,jog)*stride_amount,walk_mix)
	pelvis *= 1.0+walk_mix*0.28
	hip_bank += blend*crossfall

func step_target(side: float, distance: float) -> Vector3:
	var target := super.step_target(side,distance)
	target.x -= side*blend*lerpf(0.039,0.049,jog)
	return target

func step_position(t: float, length: float) -> float:
	if blend<=0.0: return super.step_position(t,length)
	# Travel back by exactly the distance covered during contact. Offload the
	# downhill leg by shifting the contact patch slightly uphill.
	var lead := support*lerpf(0.411,0.414,jog)
	var arc := lead-t
	if t>support:
		var u := (t-support)/(1.0-support)
		var edge := minf(u,1.0-u)
		var tangent := edge*pow(maxf(0.0,1.0-edge/0.24),2)
		arc = lead-support+support*smoothstep(0.0,1.0,u)+(1.0-support)*signf(u-0.5)*tangent
	var shift := grade*lerpf(0.37,0.31,jog)
	if blend>=1.0: return arc*length+shift
	return lerpf(super.step_position(t,length),arc*length+shift,blend)

func key(u: float, channel: int) -> float:
	var f := clampf(u,0,1)*(KEYS05.size()-1)
	var i := mini(floori(f),KEYS05.size()-2)
	return lerpf(KEYS05[i][channel],KEYS05[i+1][channel],f-i)

func foot_pose(side: float, phase: float, sole: Vector3, flat: Basis, original: Transform3D) -> Transform3D:
	var left := side>0
	var amount := stride_amount
	var extra := 0.0
	if closing():
		var t := finish(side)
		phase = close_phase[0 if left else 1]
		amount = close_weight*(1.0-smoothstep(0,1,t))
		extra = 0.042*pow(sin(t*PI),2)
	var u := maxf(0.0,(phase-support)/(1.0-support))
	var angle := key(phase/support,0) if phase<=support else key(u,1)
	angle *= amount*lerpf(0.73,1.0,smoothstep(0.35,1.4,pace05))
	# On descents the terrain itself already points the toe down.
	if angle>0.0: angle *= 1.0-0.52*smoothstep(0.05,0.34,-grade)
	var pivot := BALL if angle>=0 else HEEL
	var swing := sin(PI*u)
	var lift := key(u,2)*lerpf(0.82,1.24,jog)+swing*swing*(0.024*jog+0.097*intensity)
	# Rock around the heel or ball. Counter-rotate the toe bone while the
	# heel rises so the toes remain planted instead of cutting into the floor.
	var roll := Basis(Vector3.RIGHT,angle)
	var ankle := Vector3(0,0,pivot)+roll*Vector3(0,ANKLE,-pivot)
	# Outer toes carry partial Foot weights and need clearance at toe-off.
	ankle.y += maxf(0.0,0.026*sin(angle)-0.0015)+maxf(0.0,-0.01*angle)
	var toe := minf(maxf(angle,0),0.79)*(1.0-smoothstep(0.0,0.55,u))
	roll_toes[0 if left else 1] = toe*blend
	stance_height[0 if left else 1] = sole.y
	side_slope[0 if left else 1] = rad_to_deg(atan2(-flat.y.x,flat.y.y))
	var at := sole+flat*ankle+Vector3.UP*(lift*amount+extra)
	var pose := Transform3D(flat*roll,at)
	return pose if blend>=1.0 else original.interpolate_with(pose,blend)

func set_height(p: Vector3, left: Vector3, right: Vector3, turn: float, lean: float, bank_deg: float, dt: float) -> Vector3:
	# Match the actual hip offset of woodcutter.glb before solving the knees.
	var tilt := clampf((side_slope.x+side_slope.y)*0.405,-14.0,14.0)
	crossfall = lerpf(crossfall,tilt,1.0-exp(-dt*12.0))
	var floor_offset := (stance_height.x+stance_height.y)*0.5
	p.y += lerpf(floor_offset,0.014-0.017*incline,stride_amount)
	var axes := Basis.from_euler(Vector3(deg_to_rad(lean*0.31),deg_to_rad(turn*0.31+pelvis),deg_to_rad(bank_deg*0.31+hip_bank)))
	# Limit a rapid snap into extension using the distance of each knee chain.
	# Adjust only pelvis height. Planted heels and toes stay on their pivots.
	var ceiling := INF
	var floor_y := -INF
	var support_delta := Vector2.ZERO
	var lateral_sq := Vector2.ZERO
	for s in [-1.0,1.0]:
		var ankle := left if s>0 else right
		var offset := axes*Vector3(s*0.098236,-HIP_DROP,-0.00879)
		var relative := ankle-p-offset
		var index := 0 if s>0 else 1
		var horizontal := relative.x*relative.x+relative.z*relative.z
		var top := ankle.y-offset.y
		lateral_sq[index] = horizontal
		support_delta[index] = top
		var cap := top+sqrt(maxf(0.01,REACH*REACH-horizontal))
		ceiling = minf(ceiling,cap)
		var last := leg_length[index]
		if last>0.0 and dt>0.0 and blend>0.999:
			var margin := sqrt(maxf(0.0,REACH-last))
			var rate := (0.225+0.172*pace05)*(0.35+2.65*margin)*dt
			ceiling = minf(ceiling,top+sqrt(maxf(0.01,(last+rate)*(last+rate)-horizontal)))
			floor_y = maxf(floor_y,top+sqrt(maxf(0.01,(last-rate)*(last-rate)-horizontal)))
		var edge := maxf(0.0,0.026-absf(p.y-cap))
		p.y = minf(p.y,cap)-edge*edge/0.104
	var goal := minf(maxf(p.y,floor_y),minf(ceiling,p.y+0.009))
	p.y = lerpf(p.y,maxf(p.y-0.020,goal),0.84*stride_amount*blend)
	for i in 2:
		var h := p.y-support_delta[i]
		leg_length[i] = sqrt(h*h+lateral_sq[i])
	return p

# A stopped root cannot finish a stride by distance. Close the unloaded foot
# first, then lift and place the other one, retaining its world-space pivot.
const CLOSE := 0.205
var previous_speed := 0.0
var settle_time := 1.0
var first := 1.0
var landing := [Vector3.ZERO,Vector3.ZERO]
var last_phase := Vector2(0.0,0.5)
var last_weight := 0.0
var close_phase := Vector2.ZERO
var close_weight := 0.0

func animate_step(speed: float, dt: float, phase: float, pivot: float) -> float:
	var moving := speed>0.08
	var starting := moving and previous_speed<=0.08 and pivot<0.05 and blend>0.99
	if starting:
		phase = 0.215
		stride_amount = 0.0
	if speed<0.72 and previous_speed>=0.72 and blend>0.99 and pivot<0.05:
		settle_time = 0.0
		close_phase = last_phase
		close_weight = last_weight
		first = -1.0 if absf(close_phase.x-support*0.5)<absf(close_phase.y-support*0.5) else 1.0
	if speed>0.72 or speed>previous_speed+0.06 or blend<0.99 or pivot>0.05:
		settle_time = 1.0
	settle_time += dt
	previous_speed = speed
	stride_amount = move_toward(stride_amount,clampf(speed/0.83,0.0,1.0),dt*5.5)
	return phase

func closing() -> bool:
	return settle_time<2.0*CLOSE

func finish(side: float) -> float:
	return clampf((settle_time-(0.0 if side==first else CLOSE))/CLOSE,0,1)

func placement(actor: Node3D, side: float, phase: float, target: Vector3, rest: Vector3) -> Vector3:
	var index := 0 if side>0 else 1
	if closing():
		var local := actor.to_local(landing[index])
		local.y = 0.0
		return local.lerp(rest,smoothstep(0,1,finish(side)))
	landing[index] = actor.to_global(target)
	last_phase[index] = phase
	last_weight = stride_amount
	return target

func prepare_arm(index: int, start: Vector3, a: float, b: float) -> void:
	super.prepare_arm(index,start,a,b)
	var amount := blend*stepping*(1.0-intensity)
	if amount<=0.0: return
	# Swing the forearm around the elbow. Rotate the palm with it, preserving
	# the wrist angle and the distance from the elbow to the grip.
	var free := index==0
	var drive := arm_drive if free else -arm_drive
	var delta := lerpf(-10.0+7.0*drive,4.0+8.0*drive,jog) if free else (-8.0+5.0*drive)*(1.0-framing)
	var arm: Transform3D = wrist[index]
	var bend := Basis(Vector3.RIGHT,-deg_to_rad(delta*amount))
	wrist[index] = Transform3D(bend*arm.basis,elbow[index]+bend*(arm.origin-elbow[index]))

func update_hold(dt: float, phase: float, braced: bool, occupied: bool) -> void:
	# Ease into a nearby tree's ready pose. Actual work retains its exact timing.
	if anticipating and not braced and not occupied and not planned_approach:
		relaxed = move_toward(relaxed,0.0,dt*2.5)
		swing = arm_drive
	else:
		super.update_hold(dt,phase,braced,occupied)
