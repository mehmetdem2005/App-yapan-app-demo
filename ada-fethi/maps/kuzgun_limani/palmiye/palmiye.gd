extends Node3D

const Seed := preload("../doga/seed.gd")
const WIND := preload("yaprak.gdshader")
@onready var island = get_parent()
var rng := RandomNumberGenerator.new()
var fruit_mesh := SphereMesh.new()
var contacts := PhysicsMaterial.new()

func _ready() -> void:
	fruit_mesh.radial_segments = 14
	fruit_mesh.rings = 8
	fruit_mesh.radius = 0.094
	fruit_mesh.height = 0.25
	var husk := ShaderMaterial.new()
	husk.shader = preload("meyve.gdshader")
	husk.set_shader_parameter("atlas",preload("meyve.jpg"))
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
		var center := point + Vector3.UP*(height*t-0.08) + lean*(t*t*(3.0-2.0*t))
		var ring := PackedVector3Array()
		for side in 9:
			var angle := side*TAU/9.0
			var radial := Vector3(cos(angle),0,sin(angle))
			ring.append(center + radial*radius)
		if row>0:
			var bark := Color("eee2cd").darkened(0.24 if row%3==0 else rng.randf_range(0.01,0.17))
			for side in 9:
				var next := (side+1)%9
				_quad(trunk,previous[side],previous[next],ring[side],ring[next],bark,0,0,-1,(row-1)/9.0,row/9.0,side/9.0,(side+1)/9.0)
		previous=ring
	for i in 11:
		var direction := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/11.0+rng.randf_range(-0.12,0.12))
		var tip := point + direction*rng.randf_range(.29,.47)-Vector3.UP*.12
		var collar := point+direction*.055+Vector3.UP*rng.randf_range(.12,.28)
		var width := direction.cross(Vector3.UP)*rng.randf_range(.026,.052)
		_quad(trunk,collar-width,collar+width,tip-width*.22,tip+width*.22,Color("716052"),0,0)
	var bark_material := StandardMaterial3D.new()
	bark_material.albedo_texture = preload("kabuk.jpg")
	bark_material.vertex_color_use_as_albedo = true
	bark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_finish(trunk,bark_material)
	var crown := point+Vector3.UP*(height-.08)+lean
	var foliage := SurfaceTool.new()
	foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
	var phase := rng.randf()*TAU
	var fronds := rng.randi_range(16,21)
	for leaf in fronds:
		var age := float(leaf)/(fronds-1)
		var axis := Vector3.FORWARD.rotated(Vector3.UP, phase+leaf*2.39996+rng.randf_range(-.14,.14))
		var side := axis.cross(Vector3.UP)
		var length := rng.randf_range(2.8,3.65)*(.36+.64*sin(age*2.35))
		var lift := 2.9-2.8*age
		var droop := 1.0+age*1.24
		var hue := Color(.97,1.0,.81).lerp(Color(.55,.74,.52),age)
		if age>.87:
			hue = Color(.95,.59,.24)
		var last := crown
		for k in range(1,25):
			var t := k/24.0
			var mid := crown+axis*(t*length)+Vector3.UP*(lift*t-droop*t*t+.42*sin(t*PI))
			var rib := side*lerpf(.051,.009,t)
			_quad(foliage,last-rib,last+rib,mid-rib,mid+rib,Color(1.1,.95,.55),pow((k-1)/24.0,2),t*t,k%4)
			last=mid
			if k<3:
				continue
			for direction: float in [-1.0,1.0]:
				var reach := .61*pow(sin(t*3.08),.65)*rng.randf_range(.8,1.12)
				var tip := mid+side*direction*reach+axis*(.19+.21*t)-Vector3.UP*(reach*(.48+age*.55))
				var fold := mid.lerp(tip,.48)+Vector3.UP*.057
				var width := axis*lerpf(.060,.022,t)
				var strip := (k+leaf)%4
				_quad(foliage,mid-width,mid+width,fold-width,fold+width,hue,t*t,t*t+.04,strip,0.0,.46)
				_quad(foliage,fold-width,fold+width,tip,tip+width*.09,hue,t*t+.04,t*t+.11,strip,.46,1.0)
	var material := ShaderMaterial.new()
	material.shader = WIND
	material.set_shader_parameter("atlas",preload("yaprak.jpg"))
	var count := rng.randi_range(0,3)
	var quota := rng.randi_range(0,count)
	for i in count:
		var direction := Vector3.RIGHT.rotated(Vector3.UP,phase+i*.77)
		var fruit := MeshInstance3D.new()
		fruit.mesh = fruit_mesh
		fruit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fruit)
		fruit.position = crown+direction*.29-Vector3.UP*(.315+i*.083)
		fruit.rotation.z = rng.randf_range(-.23,.23)
		var base := crown - Vector3.UP*.065
		var neck := fruit.position + fruit.basis.y*.108
		var width := direction.cross(Vector3.UP)*.021
		var stalk := Color(.93,.73,.28)
		_quad(foliage,base-width,base+width,neck-width*.47,neck+width*.47,stalk,0,0,1)
		_quad(foliage,base-direction*.018,base+direction*.018,neck-direction*.009,neck+direction*.009,stalk,0,0,1)
		if i<quota:
			var delay := rng.randf_range(38.0,154.0)+i*18.0
			var nudge := direction*rng.randf_range(.07,.28)
			get_tree().create_timer(delay,false,true).timeout.connect(_drop.bind(fruit,nudge),CONNECT_ONE_SHOT)

	_finish(foliage,material)

func _quad(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color,low: float,high: float,strip := -1,v0 := 0.0,v1 := 1.0,u0 := 0.0,u1 := 1.0) -> void:
	var points := [a,b,c,d]
	if strip>=0:
		u0=(strip+.05)/4.0
		u1=(strip+.95)/4.0
	for i in [0,1,2,2,1,3]:
		var bend := high if i>=2 else low
		surface.set_color(Color(tone,clampf(bend,0,1) if strip>=0 else 1.0))
		surface.set_uv(Vector2(u0 if i%2==0 else u1,v0 if i<2 else v1))
		surface.add_vertex(points[i])

func _finish(surface: SurfaceTool, material: Material) -> void:
	surface.generate_normals()
	surface.index()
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
