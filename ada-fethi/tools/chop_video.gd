extends SceneTree
const Actor = preload("res://scripts/woodcutter.gd")
const Pine = preload("res://assets/karacam/devrilebilir_cam.tscn")

func _initialize():
	run.call_deferred()

func run():
	var stage := Node3D.new()
	root.add_child(stage)
	var actor := Actor.new()
	stage.add_child(actor)
	var camera := Camera3D.new()
	stage.add_child(camera)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	var env := world.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("b6dce3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cddfea")
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_density = 0.034
	env.fog_light_color = Color("b2d5d1")
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-47,132,0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 0.98
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 16
	stage.add_child(sun)
	var ground := PlaneMesh.new()
	ground.size = Vector2(90,90)
	actor._part(stage,ground,Vector3.ZERO,Color("aaa78b"))
	ground.material.albedo_texture = preload("res://assets/terrain/cimen.png")
	ground.material.uv1_scale = Vector3(21,21,1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 725
	for i in 43:
		var tree := Pine.instantiate() if i == 0 else Node3D.new()
		if i > 0:
			var lib = preload("res://assets/karacam/devrilebilir_cam.gd").get_models()
			for key in ["Stump","TrunkLOD2","CrownLOD2"]:
				var mesh := MeshInstance3D.new()
				mesh.mesh = lib[key]
				mesh.position.y = 0 if key=="Stump" else lib["pivot_height"]
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tree.add_child(mesh)
		tree.position = Vector3(0,-0.04,1.235) if i == 0 else Vector3(rng.randf_range(-14,16),-0.2,rng.randf_range(4,26))
		if i > 0:
			if i%2 == 0:
				tree.position = Vector3(rng.randf_range(4,19),-0.2,rng.randf_range(-10,8))
			tree.rotation.y = rng.randf_range(0,TAU)
			tree.scale *= rng.randf_range(0.62,1.2)
		stage.add_child(tree)
	var grass := MultiMeshInstance3D.new()
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_colors = true
	var tuft := PrismMesh.new()
	tuft.size = Vector3(0.034,0.19,0.012)
	var green := StandardMaterial3D.new()
	green.vertex_color_use_as_albedo = true
	tuft.material = green
	field.mesh = tuft
	field.instance_count = 16000
	for i in 2000:
		var p := Vector3(rng.randf_range(-4,10),0,rng.randf_range(-4,12))
		if p.length() < 1.4: p.z += 3
		for j in 8:
			var basis := Basis(Vector3.UP,j*2.4)*Basis(Vector3.RIGHT,rng.randf_range(0.12,0.82))
			var pos := p+basis.z*rng.randf_range(0.04,0.19)+Vector3.UP*rng.randf_range(0.01,0.066)
			field.set_instance_transform(i*8+j,Transform3D(basis,pos))
			field.set_instance_color(i*8+j,Color("526333").lerp(Color("b4ab62"),rng.randf()))
	grass.multimesh = field
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(grass)
	var full := "--full" in OS.get_cmdline_user_args()
	var out := OS.get_environment("CHOP_OUT")
	for view in ["third","first"]:
		for frame in (range(48) if full else [0,16,21,24,27]):
			var t: float = frame/30.0
			var phase := fmod(t,1.6)
			actor.pose(phase)
			if view == "third":
				camera.fov = 42
				camera.position = Vector3(-2.51-t*0.23,1.56,-1.95+t*0.38)
				camera.look_at(Vector3(0,1.07,0.5))
			else:
				camera.fov = 80
				camera.near = 0.15
				var head := actor.rig.find_bone("Head")
				var eye := actor.rig.get_bone_global_pose(head).origin
				actor.rig.set_bone_pose_scale(head,Vector3.ONE*0.001)
				camera.position = Vector3(0,eye.y+0.065,eye.z*0.55+0.045)
				camera.look_at(Vector3(-0.085,1.05+0.52*smoothstep(0.15,0.56,phase)*(1-smoothstep(0.6,0.86,phase)),1.2))
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out+"/"+view+str(frame).pad_zeros(3)+".jpg",0.97)
	quit()
