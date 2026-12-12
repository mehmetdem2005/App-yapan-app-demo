extends Node3D

const MODEL := preload("res://assets/characters/woodcutter.glb")
const CONTACT := 0.80
const LENGTH := 1.60
# Time, grip centre, shaft pitch, lateral tilt, torso lean and turn (degrees).
const KEYS := [
	[0.0, Vector3(-0.07,1.16,0.34), 32, 17, 6,-6],
	[0.14,Vector3(-0.09,1.13,0.32), 38, 20, 8,-8],
	[0.49,Vector3(-0.215,1.51,0.29),-19,22,-4,-26],
	[0.61,Vector3(-0.22,1.56,0.28),-27,19,-5,-28],
	[0.71,Vector3(-0.12,1.49,0.395),5,13,5,-16],
	[CONTACT,Vector3(0,1.19,0.445),68,0,22,5],
	[0.84,Vector3(0,1.18,0.44),69,0,23,6],
	[0.91,Vector3(0,1.205,0.435),65,0,20,4],
	[1.04,Vector3(0,1.19,0.432),67,0,19,3],
	[1.26,Vector3(-0.04,1.14,0.31),46,9,11,-2],
	[1.48,Vector3(-0.07,1.17,0.34),31,17,6,-6],
	[LENGTH,Vector3(-0.07,1.16,0.34),32,17,6,-6]
]
var rig: Skeleton3D
var tool := Node3D.new()
var chips: Array[MeshInstance3D] = []
var stride := 0.0

func _ready() -> void:
	var model := MODEL.instantiate()
	add_child(model)
	rig = model.find_children("*","Skeleton3D")[0]
	add_child(tool)
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.021
	shaft.bottom_radius = 0.024
	shaft.height = 0.78
	_part(tool,shaft,Vector3(0,0.15,0),Color("99552b"))
	for i in 14:
		var wrap := CylinderMesh.new()
		wrap.height = 0.022
		wrap.top_radius = 0.025
		wrap.bottom_radius = 0.025
		_part(tool,wrap,Vector3(0,-0.217+i*0.024,0),Color("49291f"))
	var poll := BoxMesh.new()
	poll.size = Vector3(0.079,0.108,0.132)
	_part(tool,poll,Vector3(0,0.47,-0.015),Color("455061"))
	var edge := PrismMesh.new()
	edge.size = Vector3(0.075,0.19,0.185)
	var blade := _part(tool,edge,Vector3(0,0.47,0.091),Color("8595a4"))
	blade.rotation.x = PI/2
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

func _arm(side: String, sign_x: float) -> void:
	var arm := rig.find_bone(side+"Arm")
	var fore := rig.find_bone(side+"ForeArm")
	var hand := rig.find_bone(side+"Hand")
	var shoulder := rig.get_bone_global_pose(arm).origin
	var grip := tool.position - tool.basis.y * sign_x * 0.079
	var across := tool.basis.x * sign_x
	var palm := Basis(-sign_x*tool.basis.y,tool.basis.z,-across)
	palm = palm.rotated(across,-0.53*sign_x)
	var wrist := grip - palm.y*0.094 - palm.z*0.049
	var axis := shoulder.direction_to(wrist)
	var pole := Vector3(sign_x,-1.1,-0.5).slide(axis).normalized()
	var a := rig.get_bone_rest(fore).origin.length()
	var b := rig.get_bone_rest(hand).origin.length()
	var d := clampf(shoulder.distance_to(wrist),absf(a-b)+0.001,a+b-0.001)
	var along := (a*a-b*b+d*d)/(2*d)
	var elbow := shoulder + axis*along + pole*sqrt(maxf(0,a*a-along*along))
	_aim(arm,fore,elbow)
	_aim(fore,hand,wrist)
	rig.set_bone_global_pose(hand,Transform3D(palm,rig.get_bone_global_pose(hand).origin))
	for finger in ["Index","Middle","Ring","Pinky"]:
		for j in 3:
			_rotate(side+"Hand"+finger+str(j+1),Vector3.RIGHT,[0.59,1.03,0.74][j])
	var thumb := rig.find_bone(side+"HandThumb1")
	var knuckle := grip - tool.basis.z*0.025 + tool.basis.y*0.036
	_aim(thumb,rig.find_bone(side+"HandThumb2"),knuckle)
	_aim(rig.find_bone(side+"HandThumb2"),rig.find_bone(side+"HandThumb3"),knuckle-across*0.022)

func pose(time: float, speed := 0.0, delta := 0.0) -> void:
	time = clampf(time,0,LENGTH)
	rig.reset_bone_poses()
	var k := 0
	while k < KEYS.size()-2 and time > KEYS[k+1][0]:
		k += 1
	var u := inverse_lerp(KEYS[k][0],KEYS[k+1][0],time)
	var values := []
	for j in range(1,6):
		var a = KEYS[maxi(k-1,0)][j]
		var b = KEYS[k][j]
		var c = KEYS[k+1][j]
		var d = KEYS[mini(k+2,KEYS.size()-1)][j]
		if k == 5 or k == 0: a = c
		if k == 4 or k == KEYS.size()-2: d = b
		values.append(b+((c-a)+((a*2.0-b*5.0+c*4.0-d)+(b*3.0-a-c*3.0+d)*u)*u)*u*0.5)
	var lean := deg_to_rad(values[3])
	var turn := deg_to_rad(values[4])
	for bone in ["Spine","Spine1","Spine2"]:
		var i := rig.find_bone(bone)
		rig.set_bone_pose_rotation(i,(rig.get_bone_rest(i).basis*Basis.from_euler(Vector3(lean/3,turn/3,0))).get_rotation_quaternion())
	_rotate("Head",Vector3.RIGHT,0.24-lean*0.72)
	_rotate("Neck",Vector3.UP,-turn*0.8)
	stride += delta * speed * 3.5
	var weight := minf(speed/4.0,1.0)
	for side in ["Right","Left"]:
		var s := 1.0 if side == "Left" else -1.0
		var phase := sin(stride)*s
		_rotate(side+"Leg",Vector3.RIGHT,-weight*maxf(0,cos(stride)*s)*0.85)
		_rotate(side+"UpLeg",Vector3.RIGHT,weight*phase*0.62)
	tool.position = values[0]
	tool.position.y += weight*0.023*sin(stride*2)
	tool.rotation = Vector3(deg_to_rad(values[1]),0,deg_to_rad(values[2]))
	_arm("Right",-1)
	_arm("Left",1)
	var t := time-CONTACT
	for i in chips.size():
		var chip := chips[i]
		chip.visible = t >= 0 and t < 0.54
		if chip.visible:
			chip.position = Vector3(0,1.23,0.935)+Vector3(sin(i*2.4)*1.6,0.4+(i%6)*0.37,-0.3-absf(cos(i*4.5)))*t+Vector3.DOWN*5*t*t
			chip.rotation = Vector3(i,t*12,t*i)
			chip.scale = Vector3.ONE*(1-smoothstep(0.26,0.54,t))
