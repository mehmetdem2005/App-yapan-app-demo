extends Node3D

const Joints = preload("res://moduller/03-anatomi/eklem.gd")
const Walk = preload("res://moduller/04-hareket/yuruyus.gd")
const Run = preload("res://moduller/04-hareket/kosu.gd")
const Step05 = preload("res://moduller/04-hareket/yuruyus05.gd")
var steps: Step05:
	get: return walk as Step05
const Wrist = preload("res://moduller/03-anatomi/bilek.gd")
const Approach = preload("res://moduller/03-anatomi/gecis.gd")
var walk: Walk
var runner: Run:
	get: return walk as Run

const MODEL := preload("res://assets/characters/woodcutter.glb")
const TOOL := preload("res://assets/characters/forester.glb")
const CONTACT := 0.80
const LENGTH := 1.60
const EDGE := Vector3(0,0.544,0.168)
const CUT_ANGLES := [-0.78,-0.56,-0.72,-0.60]
const RATES := [1.0,1.09,0.93,1.04]
var rig: Skeleton3D
var tool: Node3D = TOOL.instantiate()
var clips: Array
var take := 0
var contact := Vector3(-0.14,0.35,1.02)
var grip_error := 0.0
var foot_error := 0.0
var stride := 0.0
var braced := false
var plant := 0.0
var gait := 0.0
var foot_contacts := {}
var previous_yaw := 0.0
var turning := 0.0
var pace := 0.0
var acceleration_lean := 0.0
var step_length := 1.2
var breathing := 0.0
var chips: Array[MeshInstance3D] = []
var splinter_age := 1.0
var splinter_point := Vector3.ZERO
var work := 0.0
var bundle := Node3D.new()
var load_weight := 0.0
var building := false
var carrying := false
var slide := 0.08
var hand_targets := {}

func _ready() -> void:
	if "--adim05" in OS.get_cmdline_user_args():
		walk = Step05.new()
	elif "--adim03" in OS.get_cmdline_user_args():
		walk = Run.new()
	elif "--adim02" in OS.get_cmdline_user_args():
		walk = Walk.new()
	clips = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/forest_motion.json"))
	var model := MODEL.instantiate()
	add_child(model)
	previous_yaw = global_rotation.y
	rig = model.find_children("*","Skeleton3D")[0]
	add_child(tool)
	add_child(bundle)
	for i in 3:
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.068
		log_mesh.bottom_radius = 0.073
		log_mesh.height = 1.04+0.06*i
		var log_part := _part(bundle,log_mesh,Vector3(0,0.112 if i==2 else 0.0,(i-1)*0.13 if i!=1 else 0.0),Color("744322"))
		log_part.rotation.z = PI/2
		log_mesh.material.albedo_color = Color.WHITE
		log_mesh.material.albedo_texture = preload("res://assets/karacam/karacam_Mobile_Bark.jpg")
		if i==2: log_part.position.z = -0.065
	for i in 22:
		var chip := BoxMesh.new()
		chip.size = Vector3(0.012,0.014,0.026+0.007*(i%4))
		chips.append(_part(self,chip,Vector3.ZERO,Color("e9b575") if i%2 else Color("995e38")))
	pose(0)

func _part(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mesh.material = mat
	part.mesh = mesh
	parent.add_child(part)
	part.position = at
	return part

func _rotate(bone: String, axis: Vector3, angle: float) -> void:
	var i := rig.find_bone(bone)
	var rest := rig.get_bone_rest(i).basis
	rig.set_bone_pose_rotation(i,(rest * Basis(axis,angle)).get_rotation_quaternion())

func _aim(i: int, child: int, goal: Vector3) -> void:
	var p := rig.get_bone_global_pose(i)
	var axis := rig.get_bone_global_pose(child).origin - p.origin
	p.basis = Basis(Quaternion(axis.normalized(),(goal-p.origin).normalized())) * p.basis
	rig.set_bone_global_pose(i,p)

# Solve in skeleton space. Twist stays in the imported bone basis.
func _limb(root: int, mid: int, tip: int, goal: Vector3, bend: Vector3) -> float:
	var base := rig.get_bone_global_pose(root).origin
	var axis := base.direction_to(goal)
	var a := rig.get_bone_rest(mid).origin.length()
	var b := rig.get_bone_rest(tip).origin.length()
	var d := clampf(base.distance_to(goal),absf(a-b)+0.001,a+b-0.001)
	var along := (a*a-b*b+d*d)/(2*d)
	var elbow := base + axis*along + bend.slide(axis).normalized()*sqrt(maxf(0,a*a-along*along))
	_aim(root,mid,elbow)
	_aim(mid,tip,goal)
	return rig.get_bone_global_pose(tip).origin.distance_to(goal)


func _arm(side: String, s: float, pitch: float, yaw: float, working: float, delta: float) -> void:
	var arm := rig.find_bone(side+"Arm")
	var fore := rig.find_bone(side+"ForeArm")
	var hand := rig.find_bone(side+"Hand")
	var shoulder := rig.find_bone(side+"Shoulder")
	var grip := tool.position + tool.basis.y*(slide if s<0 else -0.081)
	# Forearm roll is independent of the cutting edge's bank.
	var cross_axis := Basis(Vector3.UP,yaw).x.slide(tool.basis.y).normalized()
	var palm := Basis(-s*tool.basis.y,cross_axis.cross(tool.basis.y),-s*cross_axis)
	palm = palm.rotated(cross_axis,clampf(-pitch*0.46,-0.89,0.2))
	if walk:
		palm = palm.slerp(walk.palm_basis(s,walk.raised_axis if s>0 else tool.basis.y),walk.weight)
	var loose := walk.low_hold() if walk else 0.0
	if loose > 0.0 and s < 0 and not runner:
		var x := tool.basis.y
		var y := Vector3.DOWN.slide(x).normalized()
		palm = palm.slerp(Basis(x,y,x.cross(y)),loose)
	var carry_basis := Basis(-s*Vector3.UP,Vector3.BACK,-s*Vector3.RIGHT)
	var hand_load := bundle.transform*Vector3(s*0.202,-0.047,-0.035)
	if walk:
		carry_basis = bundle.basis*Basis(Vector3.RIGHT,0.29)
		hand_load = bundle.transform*Vector3(s*0.221,0.034,-0.149)
	palm = palm.slerp(carry_basis,load_weight)
	grip = grip.lerp(hand_load,load_weight)
	var wrist := grip - palm*Joints.GRIP if walk else grip - palm.y*0.094 - palm.z*0.049
	var free_hand := loose*(1.0-load_weight) if s>0 else 0.0
	var independent := loose*(1.0-load_weight) if runner else 0.0
	var index := 0 if s>0 else 1
	if independent>0:
		var natural: Transform3D = runner.wrist[index]
		palm = palm.slerp(natural.basis,independent)
		wrist = wrist.lerp(natural.origin,independent)
		if s<0:
			wrist = grip-palm*Joints.GRIP
	elif free_hand>0:
		wrist = wrist.lerp(walk.resting_wrist(),free_hand)
		palm = palm.slerp(walk.resting_palm(),free_hand)
	hand_targets[side] = wrist
	# Scapula follows the reach before the elbow extends.
	var upper := rig.get_bone_global_pose(arm).origin
	var extension := smoothstep(0.37,0.62,upper.distance_to(wrist))*(1.0-independent)
	_aim(shoulder,arm,upper+upper.direction_to(wrist)*extension*0.128)
	var bend := Vector3(s*(0.83+working*0.31),-1,-0.57)
	if walk and walk.first_person:
		bend = bend.lerp(Vector3(0.08*s,-1,-0.3),walk.weight)
	if independent>0:
		var pole: Vector3 = runner.elbow[index]-upper
		bend = bend.lerp(pole.normalized(),independent)
	elif loose > 0:
		bend = bend.lerp(Vector3(0.14*s,-0.5,-1),loose)
	var strength := 1.0 if runner else (maxf(walk.weight,load_weight) if walk else 0.0)
	if strength>0.001 and independent<0.99999:
		var solved := Joints.hand_frame(palm,wrist,rig.get_bone_global_pose(arm).origin,
			rig.get_bone_rest(fore).origin.length(),rig.get_bone_rest(hand).origin.length(),bend,strength)
		palm = solved.basis
		wrist = solved.origin
		hand_targets[side] = wrist
	var error := 0.0
	if independent>=0.99999:
		_aim(arm,fore,runner.elbow[index])
		_aim(fore,hand,wrist)
		error = rig.get_bone_global_pose(hand).origin.distance_to(wrist)
	else:
		error = _limb(arm,fore,hand,wrist,bend)
	grip_error = maxf(grip_error,error)
	# Share pronation with the forearm to avoid a sharp crease at the wrist.
	var basis_fore := rig.get_bone_global_pose(fore)
	var line := (rig.get_bone_global_pose(hand).origin-basis_fore.origin).normalized()
	if runner:
		basis_fore.basis = Wrist.forearm(basis_fore.basis,rig.get_bone_rest(hand).basis,palm,line)
	else:
		var ref := basis_fore.basis.x.slide(line).normalized()
		var aim := palm.x.slide(line).normalized()
		var twist := clampf(ref.signed_angle_to(aim,line),-1.38,1.38)
		basis_fore.basis = Basis(line,twist*0.52)*basis_fore.basis
	if walk:
		basis_fore.basis = walk.stabilize_roll(side,basis_fore.basis,line,delta)
	rig.set_bone_global_pose(fore,basis_fore)
	rig.set_bone_global_pose(hand,Transform3D(palm,rig.get_bone_global_pose(hand).origin))
	var curl := 1.0-0.68*free_hand
	if runner:
		curl += (0.11+0.76*runner.arm_speed+0.035*runner.lag)*free_hand
	for finger in ["Index","Middle","Ring","Pinky"]:
		var bend_factor := curl
		if runner and free_hand>0:
			var bias := -0.065 if finger=="Index" else (0.07 if finger=="Pinky" else 0.015)
			bend_factor += bias*free_hand
		for j in 3:
			_rotate(side+"Hand"+finger+str(j+1),Vector3.RIGHT,[0.59,1.03,0.74][j]*(1.0-0.43*load_weight)*bend_factor)
	var thumb := rig.find_bone(side+"HandThumb1")
	var knuckle := grip - palm.y*0.025 - palm.x*s*0.036
	if walk:
		knuckle = knuckle.lerp(wrist+palm*Vector3(-s*0.049,0.075,0.046),walk.weight)
	if runner and free_hand>0:
		knuckle = knuckle.lerp(wrist+palm*Vector3(-0.032,0.067,0.045),free_hand)
	_aim(thumb,rig.find_bone(side+"HandThumb2"),knuckle)
	var end := knuckle+palm.z*0.022
	if walk:
		end = end.lerp(wrist+palm*Vector3(-s*0.028,0.088,0.067),walk.weight)
	if runner and free_hand>0:
		end = end.lerp(wrist+palm*Vector3(-0.009,0.090,0.056),free_hand)
	_aim(rig.find_bone(side+"HandThumb2"),rig.find_bone(side+"HandThumb3"),end)
	_rotate(side+"HandThumb3",Vector3.RIGHT,0.52)
	if walk and walk.weight>0.0:
		var tip := rig.find_bone(side+"HandThumb3")
		var pose_tip := rig.get_bone_global_pose(tip)
		var direction := palm*Vector3(s*0.96,0.23,0.16).normalized()
		var bend_tip := Quaternion(pose_tip.basis.y.normalized(),direction)
		pose_tip.basis = Basis(Quaternion.IDENTITY.slerp(bend_tip,walk.weight))*pose_tip.basis
		rig.set_bone_global_pose(tip,pose_tip)


func _foot(s: float, stance: float, stride_length: float) -> Transform3D:
	var phase := fposmod(stride+(0.5 if s<0 else 0.0),1.0)
	var support := runner.support if runner else 0.54
	var swing := clampf((phase-support)/(1.0-support),0.0,1.0) if runner else clampf((phase-0.54)/0.46,0.0,1.0)
	var step_z := (0.27-phase) if phase<0.54 else -0.27+0.54*smoothstep(0,1,swing)
	var lift := sin(PI*swing)*gait
	var step_in := smoothstep(0.0,0.51,plant) if s>0 else smoothstep(0.49,1.0,plant)
	var standing := Vector3(s*(0.157+0.112*step_in),0,-0.055+s*0.133*step_in)
	var landing := Vector3(s*0.12,0,step_z*stride_length-0.035)
	if walk:
		var step := runner.step_position(phase,stride_length) if runner else step_z*stride_length
		landing = walk.step_target(s,step)
		standing.x -= s*0.035*walk.weight
	var amount := gait
	if steps:
		standing = standing.lerp(Vector3(s*0.098,0,-0.024),steps.blend)
		amount = lerpf(gait,steps.stride_amount,steps.blend)
	var sole := standing.lerp(landing,amount)
	# Anchor the support foot in world space, releasing it through toe-off.
	if amount > 0.3 and phase < support and plant < 0.1 and not (steps and steps.closing()):
		if not foot_contacts.has(s):
			foot_contacts[s] = to_global(sole)
		var fixed := to_local(foot_contacts[s])
		var correction := Vector3(fixed.x-sole.x,0,fixed.z-sole.z)
		var hold := smoothstep(0.3,0.85,amount)*(1.0-smoothstep(0.8*support if runner else 0.43,support,phase))
		sole += correction.limit_length(0.14)*hold
	else:
		foot_contacts.erase(s)
	if walk and plant<0.1:
		sole = walk.keep_foot_on_side(sole,s)
	if steps:
		sole = steps.placement(self,s,phase,sole,standing)
	var up := Vector3.UP
	if is_inside_tree():
		var point := to_global(sole)
		var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.8,point-Vector3.UP*0.8,2)
		var ground := get_world_3d().direct_space_state.intersect_ray(query)
		if not ground.is_empty():
			sole.y = to_local(ground.position).y
			up = (global_basis.inverse()*ground.normal).normalized()
	var tilt := Basis(Quaternion(Vector3.UP,up))
	var face := Basis(Vector3.UP,s*(0.10+step_in*0.21))
	if steps and steps.blend>=1.0:
		return steps.foot_pose(s,phase,sole,tilt*face,Transform3D.IDENTITY)
	var roll := Basis(Vector3.RIGHT,lift*(0.8-1.11*swing))
	var toe_off := walk.trailing_heel(phase) if walk else 0.0
	var extra_height := 0.0
	if runner:
		toe_off = runner.heel_lift(phase,swing)
		extra_height = runner.flight_height(swing)
		roll *= Basis(Vector3.RIGHT,runner.foot_pitch(swing))
	var heel := smoothstep(0.38,0.65,stance)*0.27 if s<0 else 0.0
	roll = roll*Basis(Vector3.RIGHT,heel+0.32*toe_off)
	if walk:
		lift *= 1.0-0.45*walk.weight
	var ankle := sole+tilt.y*0.108+Vector3.UP*(lift*lerpf(0.093,0.17,smoothstep(2.0,5.5,pace))+0.05*sin(step_in*PI)+heel*0.13+toe_off*0.05+extra_height)
	var original := Transform3D(tilt*face*roll,ankle)
	if steps:
		return steps.foot_pose(s,phase,sole,tilt*face,original)
	return original


func _leg(side: String, s: float, target: Transform3D) -> void:
	var upper := rig.find_bone(side+"UpLeg")
	var lower := rig.find_bone(side+"Leg")
	var foot := rig.find_bone(side+"Foot")
	var spread := lerpf(0.39,0.045,walk.weight) if walk else 0.39
	var error := _limb(upper,lower,foot,target.origin,Vector3(spread*s,0,1))
	foot_error = maxf(foot_error,error)
	var ankle := rig.get_bone_global_pose(foot)
	ankle.basis = target.basis*rig.get_bone_global_rest(foot).basis
	rig.set_bone_global_pose(foot,ankle)
	if steps and steps.blend>0.0:
		var angle := steps.roll_toes[0 if s>0 else 1]
		var tip := rig.find_bone(side+"ToeBase")
		var toe := rig.get_bone_global_pose(tip)
		var axis := target.basis.x
		toe.basis = Basis(axis,-angle)*toe.basis
		rig.set_bone_global_pose(tip,toe)


func _sample(time: float) -> Array:
	var frame := clampf(time*60,0,96)
	var i := mini(floori(frame),95)
	var a: Array = clips[take][i]
	var b: Array = clips[take][i+1]
	var result := []
	for j in a.size():
		result.append(lerpf(a[j],b[j],frame-i))
	if runner and (take==0 or take==2) and frame>Approach.START and frame<Approach.END:
		result[1] = Approach.height(clips[take],frame)
	return result


func pose(time: float, speed := 0.0, delta := 0.0) -> void:
	rig.reset_bone_poses()
	var c := _sample(time)
	var lock: float = c[14]
	var stance := smoothstep(0.0,0.32,time)*(1.0-smoothstep(1.17,1.60,time))
	var pitch := deg_to_rad(c[3])
	var yaw := deg_to_rad(c[4])
	var bank := deg_to_rad(c[6])
	var hand := Vector3(c[0],c[1],c[2])
	var pelvis := Vector3(c[7],c[8],c[9])
	var lean: float = c[10]
	var turn: float = c[11]
	var lateral: float = c[12]
	slide = c[13]
	breathing += delta
	var heading := global_rotation.y
	if delta > 0.0:
		var response := 1.0-exp(-delta*10.0)
		var rate := angle_difference(previous_yaw,heading)/delta
		turning = lerpf(turning,clampf(rate/4.4,-1.0,1.0),response)
		acceleration_lean = lerpf(acceleration_lean,clampf((speed-pace)*4.5,-5.0,6.0),response)
		pace = lerpf(pace,speed,response)
		previous_yaw = heading
	var breath := sin(breathing*2.15+0.14*sin(breathing*0.8))*(1.0-stance)
	var run := smoothstep(2.7,5.4,pace)
	var rotation_step := absf(turning)*(1.0-stance)*(1.0-work)
	var advance := maxf(speed,rotation_step*0.83)
	var length_goal := clampf(1.04+pace*0.18+run*0.31-load_weight*0.12,1.0,2.28)
	if runner:
		runner.advance(delta,pace,turning,braced or carrying or building or time>0.0,breath)
		length_goal = runner.cycle_length(pace,load_weight)
	elif walk:
		length_goal *= 1.0-0.29*walk.incline
	step_length = lerpf(step_length,length_goal,1.0-exp(-delta*(16.0 if runner else 7.0)))
	stride = fposmod(stride+advance*delta/step_length,1.0)
	gait = move_toward(gait,clampf(advance/1.15,0,1),delta*5.8)
	var bob := sin(stride*TAU*2-1.2)*gait*(0.8+0.38*run)
	var sway := sin(stride*TAU)*gait
	var free := (1.0-stance)*(1.0-work)
	var idle := free*(1.0-gait)
	var shift := idle*sin(breathing*0.91)*0.017
	pelvis.x += shift
	lean += free*(acceleration_lean+run*7.0+load_weight*4.0)
	lateral -= free*turning*minf(7.0,pace*2.1)
	turn += free*(turning*9.0+sin(breathing*0.71)*idle*2.8)
	hand += Vector3(shift,0.0,-0.026*run*free)
	var target_load := 1.0 if carrying or building else 0.0
	load_weight = move_toward(load_weight,target_load,delta*3.5)
	var crouch := work
	lean += 43*crouch+3*gait+breath
	if walk:
		if steps:
			stride = steps.animate_step(advance,delta,stride,rotation_step)
		walk.sample(stride,gait,free,load_weight)
		walk.update_hold(delta,stride,braced or time>0,carrying or building or work>0.0)
		if runner:
			if time>0.0: walk.relaxed = 0.0
			lean += 3.2*runner.intensity*free
			lateral -= 4.0*runner.turn_in*runner.intensity*free
		# The ready pose is still the common base for switching to work.
		lean -= (9.0+1.6*gait)*free
		turn += 5.5*free
		lean += 15.5*walk.look_down*free
		pelvis += walk.hip+Vector3(0,0.003*breath-0.205*crouch,0.026*crouch)
		hand += Vector3(0.023,0.245+0.005*breath,0.135)*free+walk.grip
		pitch += deg_to_rad(2.0+walk.values[Walk.GRIP_PITCH]*gait)*free
		yaw += deg_to_rad(-16.0+walk.values[Walk.GRIP_YAW]*gait)*free
		slide += 0.058*free
		if walk.first_person:
			hand += Vector3(-0.004+walk.grip.x*0.31,-0.023+0.006*breath,0.033)*free
			yaw += deg_to_rad(7.0+2.3*walk.swing)*free
			pitch += deg_to_rad(8.4+1.2*breath)*free
			bank -= deg_to_rad(25.0)*free
	else:
		turn += 7*sway
		pelvis += Vector3(0.032*sway,0.006*breath+0.027*bob-0.031*gait-0.205*crouch,0.026*crouch)
		hand += Vector3(0.025*sway,0.016*bob+0.008*breath,0.018*sway)
	plant = move_toward(plant,1.0 if braced or time>0.0 else 0.0,delta*2.25)
	var left := _foot(1,lock,step_length)
	var right := _foot(-1,lock,step_length)
	var base_height := pelvis
	if not steps or steps.blend<1.0:
		var ground_bias := (left.origin.y+right.origin.y)*0.5-0.108
		pelvis.y += ground_bias*(1.0-gait)
		# Lower the pelvis instead of stretching a planted leg on slopes.
		for s in [-1.0,1.0]:
			var foot := left if s>0 else right
			var offset := Vector3(0.098*s,0,0)
			if walk:
				offset = Basis(Vector3.UP,deg_to_rad(turn*0.31+walk.pelvis))*offset
			var horizontal := Vector2(foot.origin.x-pelvis.x-offset.x,foot.origin.z-pelvis.z-offset.z)
			var limit := foot.origin.y+0.052+sqrt(maxf(0.01,0.837*0.837-horizontal.length_squared()))
			if runner:
				# Ease into the leg reach boundary to avoid a hard straight-knee snap.
				var margin := 0.055*runner.intensity
				if margin>0.001 and absf(pelvis.y-limit)<margin:
					var edge := margin-absf(pelvis.y-limit)
					pelvis.y = minf(pelvis.y,limit)-edge*edge/(4.0*margin)
				else:
					pelvis.y = minf(pelvis.y,limit)
			else:
				pelvis.y = minf(pelvis.y,limit)
	if steps and steps.blend>0.0:
		var balanced := steps.set_height(base_height,left.origin,right.origin,turn,lean,lateral,delta)
		pelvis = pelvis.lerp(balanced,steps.blend)
	var height_adjust := clampf(contact.y-0.34,-0.25,0.27)*lock
	pelvis.y += height_adjust*0.44
	lean -= height_adjust*39.0
	var hip_id := rig.find_bone("Hips")
	rig.set_bone_pose_position(hip_id,pelvis)
	for part in ["Hips","Spine","Spine1","Spine2","Neck","Head"]:
		var id := rig.find_bone(part)
		var frac := float({"Hips":0.31,"Spine":0.57,"Spine1":0.83,"Spine2":1.0,"Neck":0.71,"Head":0.45}[part])
		var flex := lean*frac
		if part=="Head" or part=="Neck":
			flex += 14*stance+5
		var extra := walk.spine_angles(part,frac) if walk else Vector2(-7.0*sway*(1.0-frac),0)
		var twist := turn*frac+extra.x+turning*free*(5.0 if part=="Head" else 0.0)
		var orientation := Basis.from_euler(Vector3(deg_to_rad(flex),deg_to_rad(twist),deg_to_rad(lateral*frac+extra.y)))
		var pose_bone := rig.get_bone_global_pose(id)
		pose_bone.basis = orientation*rig.get_bone_global_rest(id).basis
		rig.set_bone_global_pose(id,pose_bone)
	grip_error = 0
	foot_error = 0
	_leg("Left",1,left)
	_leg("Right",-1,right)
	tool.basis = Basis.from_euler(Vector3(pitch,yaw,deg_to_rad(c[5]+(15.0*free if walk else 0.0))))*Basis(Vector3.UP,bank)
	if walk and walk.first_person:
		var axis := Vector3(-0.813,0.566,0.134).normalized()
		var adjust := Quaternion(tool.basis.y.normalized(),axis)
		tool.basis = Basis(Quaternion.IDENTITY.slerp(adjust,free*0.94))*tool.basis
	tool.position = hand.lerp(contact-tool.basis*EDGE,lock)
	if walk:
		walk.raised_axis = tool.basis.y
	if runner and walk.low_hold()>0:
		for index in 2:
			var side := "Left" if index==0 else "Right"
			runner.prepare_arm(index,rig.get_bone_global_pose(rig.find_bone(side+"Arm")).origin,
				rig.get_bone_rest(rig.find_bone(side+"ForeArm")).origin.length(),
				rig.get_bone_rest(rig.find_bone(side+"Hand")).origin.length())
		tool.transform = tool.transform.interpolate_with(runner.carry_frame(slide,Joints.GRIP),walk.low_hold())
	elif walk and walk.low_hold()>0:
		var low := walk.low_hold()
		var down := Basis.from_euler(Vector3(1.093+walk.swing*0.227,-0.13,0.02))
		tool.basis = tool.basis.slerp(down,low)
		var relaxed_grip := Vector3(-0.306,0.876-0.018*walk.swing,0.092-0.103*walk.swing)
		tool.position = tool.position.lerp(relaxed_grip-down.y*slide,low)
	bundle.position = Vector3(0,1.01+0.028*bob-0.46*crouch,0.365+0.24*crouch)
	bundle.rotation.z = 0.055*sway
	if walk:
		bundle.position += Vector3(0,0.257,0.139)*free+walk.grip*0.4
		bundle.rotation.y = deg_to_rad(walk.chest)*0.52
	bundle.visible = load_weight>0.55
	tool.visible = not bundle.visible
	_arm("Right",-1,pitch,yaw,stance,delta)
	_arm("Left",1,pitch,yaw,stance,delta)
	_splinters(delta)


func impact() -> void:
	splinter_age = 0
	splinter_point = contact


func _splinters(delta: float) -> void:
	splinter_age += delta
	var t := splinter_age
	for i in chips.size():
		var chip := chips[i]
		chip.visible = t<0.42
		if chip.visible:
			var v := Vector3(sin(i*2.4+take)*1.22-0.36,0.4+(i%6)*0.29,-0.27-absf(cos(i*4.5)))
			chip.position = splinter_point+v*t+Vector3.DOWN*4.9*t*t
			chip.rotation = Vector3(i,t*12,t*i)
			chip.scale = Vector3.ONE*(1-smoothstep(0.21,0.42,t))
