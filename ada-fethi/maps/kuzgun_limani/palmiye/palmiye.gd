extends Node3D

const Seed := preload("../doga/seed.gd")
const WIND := preload("yaprak.gdshader")
@onready var island = get_parent()
var rng := RandomNumberGenerator.new()
var fruit_mesh := SphereMesh.new()
var contacts := PhysicsMaterial.new()

func _ready() -> void:
	fruit_mesh.radial_segments = 9
	fruit_mesh.rings = 5
	fruit_mesh.radius = 0.094
	fruit_mesh.height = 0.25
	var husk := StandardMaterial3D.new()
	husk.albedo_color = Color("77613a")
	husk.roughness = 0.91
	fruit_mesh.material = husk
	contacts.friction = 0.86
	contacts.bounce = 0.075
	contacts.rough = true
	contacts.absorbent = true
	_place.call_deferred()

func _place() -> void:
	while not island.started:
		await get_tree().physics_frame
	var coast := preload("../kiyi/mesafe.png").get_image()
	rng.seed = Seed.at(island.nature_seed,"palm coast",Vector3.ZERO)
	var sites: Array[Vector3] = []
	for attempt in 2400:
		var p := Vector2(rng.randf_range(-120,113), rng.randf_range(-72,62))
		var pixel := Vector2i((p + Vector2(148,90))*2)
		var distance := coast.get_pixelv(pixel).r * 16.0
		if distance < 3.7 or distance > 9.2:
			continue
		var hit: Dictionary = island._terrain_surface(p)
		if hit.is_empty() or hit.position.y < 0.7 or hit.position.y > 2.35 or hit.normal.y < 0.965:
			continue
		var point: Vector3 = hit.position
		if sites.any(func(q): return q.distance_to(point)<11.0):
			continue
		sites.append(point)
		if sites.size()==18:
			break
	for point in sites:
		rng.seed = Seed.at(island.nature_seed,"cocos nucifera",point)
		_tree(point)
	print("Kuzgun palms ",sites.size())

func _tree(point: Vector3) -> void:
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height := rng.randf_range(5.1,8.4)
	var lean := Vector3(rng.randf_range(-1.5,1.5),0,rng.randf_range(-1.5,1.5))
	var previous := PackedVector3Array()
	for row in 27:
		var t := float(row)/26.0
		var radius := lerpf(0.20,0.12,t) + 0.14*exp(-30.0*t)
		var center := point + Vector3.UP*(height*t-0.08) + lean*t*t
		var ring := PackedVector3Array()
		for side in 9:
			var angle := side*TAU/9.0
			var radial := Vector3(cos(angle),0,sin(angle))
			ring.append(center + radial*radius)
		if row>0:
			var bark := Color("827364").darkened(0.24 if row%3==0 else rng.randf_range(0.01,0.17))
			for side in 9:
				var next := (side+1)%9
				_quad(trunk,previous[side],ring[side],previous[next],ring[next],bark,0,0)
		previous=ring
	for i in 11:
		var direction := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/11.0+rng.randf_range(-0.12,0.12))
		var tip := point + direction*rng.randf_range(.29,.47)-Vector3.UP*.12
		var collar := point+direction*.055+Vector3.UP*rng.randf_range(.12,.28)
		var width := direction.cross(Vector3.UP)*rng.randf_range(.026,.052)
		_quad(trunk,collar-width,collar+width,tip-width*.22,tip+width*.22,Color("716052"),0,0)
	var bark_material := StandardMaterial3D.new()
	bark_material.vertex_color_use_as_albedo = true
	bark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_finish(trunk,bark_material)
	var crown := point+Vector3.UP*(height-.08)+lean
	var foliage := SurfaceTool.new()
	foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
	var phase := rng.randf()*TAU
	for leaf in rng.randi_range(11,17):
		var axis := Vector3.FORWARD.rotated(Vector3.UP, phase+leaf*2.39996+rng.randf_range(-.18,.18))
		var side := axis.cross(Vector3.UP)
		var length := rng.randf_range(1.65,2.75)
		var incline := rng.randf_range(-.48,.62)
		for k in range(1,17):
			var t := k/17.0
			var mid := crown+axis*(t*length)+Vector3.UP*(sin(t*PI)*.58+incline*t-.72*t*t)
			var u := (k+1)/17.0
			var next := crown+axis*(u*length)+Vector3.UP*(sin(u*PI)*.58+incline*u-.72*u*u)
			var rib := side*.018*(1.0-t)
			_quad(foliage,mid-rib,mid+rib,next-rib*.75,next+rib*.75,Color("8a8c4e"),t*.4,u*.4)
			var breadth := .57*pow(sin(t*PI),.77)
			for sign_value in [-1.0,1.0]:
				var tip: Vector3 = mid+side*(float(sign_value)*breadth)+axis*.37-Vector3.UP*(.16+t*.11)
				var b := mid.lerp(tip,.53)+Vector3.UP*.034
				var tone := Color("607738").lerp(Color("87904b"),rng.randf())
				_quad(foliage,mid,mid+axis*.064,b-axis*.048,b+axis*.052,tone,t*.4,t*.67)
				_quad(foliage,b-axis*.048,b+axis*.052,tip,tip+axis*.005,tone,t*.67,t*.9)
	var material := ShaderMaterial.new()
	material.shader = WIND
	_finish(foliage,material)
	var count := rng.randi_range(0,3)
	var quota := rng.randi_range(0,count)
	for i in count:
		var direction := Vector3.RIGHT.rotated(Vector3.UP,phase+i*.77)
		var fruit := MeshInstance3D.new()
		fruit.mesh = fruit_mesh
		fruit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fruit)
		fruit.position = crown+direction*.29-Vector3.UP*(.315+i*.083)
		fruit.rotation.z = rng.randf_range(-.35,.35)
		if i<quota:
			var delay := rng.randf_range(38.0,154.0)+i*18.0
			var nudge := direction*rng.randf_range(.07,.28)
			get_tree().create_timer(delay,false,true).timeout.connect(_drop.bind(fruit,nudge),CONNECT_ONE_SHOT)

func _quad(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color,low: float,high: float) -> void:
	for vertex in [a,b,c,c,b,d]:
		surface.set_color(tone)
		surface.set_uv(Vector2(high if vertex==c or vertex==d else low,0))
		surface.add_vertex(vertex)

func _finish(surface: SurfaceTool, material: Material) -> void:
	surface.generate_normals()
	surface.set_material(material)
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

func _drop(fruit: MeshInstance3D,nudge: Vector3) -> void:
	if not is_instance_valid(fruit):
		return
	var pose := fruit.transform
	var body := RigidBody3D.new()
	body.mass = 1.25
	body.collision_layer = 0
	body.collision_mask = 2
	body.physics_material_override = contacts
	body.continuous_cd = true
	body.linear_damp = 0.68
	body.angular_damp = 3.3
	var collider := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	var vertices := PackedVector3Array()
	for y in [-.117, -.058, .048, .116]:
		for i in 8:
			var radius := .086 if absf(y)<.1 else .043
			vertices.append(Vector3(cos(i*TAU/8)*radius,y,sin(i*TAU/8)*radius))
	hull.points = vertices
	collider.shape = hull
	body.add_child(collider)
	add_child(body)
	body.transform = pose
	fruit.reparent(body,false)
	fruit.transform = Transform3D.IDENTITY
	body.linear_velocity = nudge
	body.angular_velocity = Vector3(nudge.z*3,0.2,-nudge.x*3)
