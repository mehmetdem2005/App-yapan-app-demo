extends Node3D
## Every delivery installs one real group of timbers. No timers generate wood.
const STAGES := 4
var completed := 0
var timber := StandardMaterial3D.new()
var dark := StandardMaterial3D.new()
var boards := StandardMaterial3D.new()
var bark := StandardMaterial3D.new()

func _ready() -> void:
	bark.albedo_texture = preload("res://assets/karacam/karacam_Mobile_Bark.jpg")
	bark.roughness = 0.94
	timber.albedo_color = Color("985c33")
	dark.albedo_color = Color("5b3824")
	boards.albedo_color = Color("be874d")
	for material in [timber,dark,boards]:
		material.roughness = 0.88


func _beam(a: Vector3,b: Vector3,width: float,mat: Material, flat := false) -> void:
	var length := a.distance_to(b)
	var obj := MeshInstance3D.new()
	if flat:
		var board := BoxMesh.new()
		board.size = Vector3(width,length,0.056)
		obj.mesh = board
	else:
		var post := CylinderMesh.new()
		post.radial_segments = 10
		post.height = length
		post.top_radius = width*0.47
		post.bottom_radius = width*0.5
		obj.mesh = post
	obj.material_override = mat
	add_child(obj)
	obj.position = (a+b)*0.5
	obj.quaternion = Quaternion(Vector3.UP,a.direction_to(b))
	obj.scale.y = 0.001
	var tween := obj.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(obj,"scale:y",1.0,0.37).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func deliver() -> void:
	match completed:
		0:
			for x in [-1.1,1.1]:
				for z in [-0.84,0.84]:
					_beam(Vector3(x,-1.2,z),Vector3(x,0.28,z),0.21,dark)
				_beam(Vector3(x,0.23,-1),Vector3(x,0.23,1),0.15,bark)
			for i in 12:
				var z := (i-5.5)*0.167
				_beam(Vector3(-1.26,0.33,z),Vector3(1.26,0.33,z),0.16,boards if i%3 else timber,true)
			# Rotate the planks around their long axis into the floor.
			for node in get_children():
				if node is MeshInstance3D and node.mesh is BoxMesh:
					node.rotate_object_local(Vector3.UP,PI/2)
			var floor_body := StaticBody3D.new()
			var collision := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(2.52,0.3,2.0)
			collision.shape = box
			floor_body.add_child(collision)
			floor_body.position.y = 0.21
			add_child(floor_body)
		1:
			for x in [-1.1,1.1]:
				for z in [-0.84,0.84]:
					_beam(Vector3(x,0.33,z),Vector3(x,2.17,z),0.15,bark)
				_beam(Vector3(x,2.1,-1),Vector3(x,2.1,1),0.18,bark)
				_beam(Vector3(x,1.61,-0.84),Vector3(x,2.07,-0.3),0.10,boards)
		2:
			for i in 11:
				var y := 0.46+i*0.145
				_beam(Vector3(-1.24,y,-0.84),Vector3(1.24,y,-0.84),0.158,bark if i%3 else timber)
				for x in [-1.1,1.1]:
					if i<4 or i>8:
						_beam(Vector3(x,y,-0.95),Vector3(x,y,0.96),0.143,bark if i%2 else timber)
			for z in [-0.84,0.84]:
				for x in [-1.35,1.35]:
					_beam(Vector3(x,2,z),Vector3(0,2.83,z),0.125,dark)
		3:
			_beam(Vector3(0,2.82,-1.2),Vector3(0,2.82,1.2),0.17,timber)
			for x in [-1.1,1.1]:
				_beam(Vector3(x,1.00,0.84),Vector3(x,0.39,0.2),0.105,boards)
				_beam(Vector3(x,1.96,0.84),Vector3(x,2.19,0.84),0.06,timber)
			for z in [-0.84,0.84]:
				_beam(Vector3(-1.28,2.09,z),Vector3(1.28,2.09,z),0.12,bark)
				_beam(Vector3(0,2.09,z),Vector3(0,2.81,z),0.11,timber)
			for x in [-1.44,1.44]:
				for i in 14:
					var z := (i-6.5)*0.17
					_beam(Vector3(x,2.01,z),Vector3(0,2.9,z),0.175,dark if i%3 else timber,true)
					(get_child(-1) as Node3D).rotate_object_local(Vector3.UP,PI/2)
		_:
			return
	completed += 1
