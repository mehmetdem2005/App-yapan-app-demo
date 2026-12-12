extends Node3D

const Seed := preload("../doga/seed.gd")
const WIND := preload("yaprak.gdshader")
@onready var island = get_parent()
var rng := RandomNumberGenerator.new()
var fruit_mesh := SphereMesh.new()
var contacts := PhysicsMaterial.new()

func _ready() -> void:
	fruit_mesh.radial_segments = 18
	fruit_mesh.rings = 11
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
		var radius := lerpf(0.20,0.12,t) + 0.19*exp(-18.0*t) + .074*smoothstep(.90,1.0,t)
		var center := point + Vector3.UP*(height*t-0.08-.20*exp(-40.0*t)) + lean*(t*t*(3.0-2.0*t))
		var ring := PackedVector3Array()
		for side in 16:
			var angle := side*TAU/16.0
			var radial := Vector3(cos(angle),0,sin(angle))
			ring.append(center + radial*radius*(1.0+.033*sin(angle*3.0+t*9.0)))
		if row>0:
			var bark := Color("eee2cd").darkened(0.13 if row%3==0 else rng.randf_range(0.01,0.17)).lerp(Color("a48d5a"),smoothstep(.81,1.0,t))
			for side in 16:
				var next := (side+1)%16
				_quad(trunk,previous[side],previous[next],ring[side],ring[next],bark,0,0,-1,(row-1)/9.0,row/9.0,side/16.0,(side+1)/16.0)
		previous=ring
	# On the lower side of the slope the root mat is exposed.
	var soil: Dictionary = island._terrain_surface(Vector2(point.x,point.z))
	var slope: Vector3 = soil.get("normal",Vector3.UP)
	var downhill := atan2(slope.z,slope.x)
	for cluster in 4:
		var angle := downhill + rng.randf_range(-1.55,1.55)
		for i in 5:
			var ray := angle+rng.randf_range(-.25,.25)
			var direction := Vector3(cos(ray),0,sin(ray))
			var tip := point + direction*rng.randf_range(.36,.55)
			var hit: Dictionary = island._terrain_surface(Vector2(tip.x,tip.z))
			if hit.is_empty():
				continue
			tip.y=hit.position.y-.045
			var start := point+direction*.19+Vector3.UP*rng.randf_range(.048,.11)
			var arch := start.lerp(tip,.63)+Vector3.UP*.014
			_tube(trunk,start,arch,.012,.007,Color("927652"))
			_tube(trunk,arch,tip,.007,.003,Color("8f7450"))
	var bark_material := StandardMaterial3D.new()
	bark_material.albedo_texture = preload("kabuk.jpg")
	bark_material.vertex_color_use_as_albedo = true
	bark_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var crown := point+Vector3.UP*(height-.08)+lean
	var foliage := SurfaceTool.new()
	foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
	var phase := rng.randf()*TAU
	_tube(trunk,crown-Vector3.UP*.24,crown+Vector3.UP*.31,.175,.071,Color(.58,.59,.18))
	# Stagger the three layers so adjacent tips leave gaps in the silhouette.
	var middle_count := rng.randi_range(7,9)
	var lower_count := rng.randi_range(4,5)
	for leaf in 4+middle_count+lower_count:
		var upper := leaf<4
		var lower := leaf>=4+middle_count
		var layer_count := 4 if upper else (lower_count if lower else middle_count)
		var slot := leaf if upper else (leaf-4-middle_count if lower else leaf-4)
		var offset := .27 if upper else (.51 if lower else 0.0)
		var angle := phase + TAU*(slot+offset)/layer_count + rng.randf_range(-.065,.065)
		var axis := Vector3.FORWARD.rotated(Vector3.UP,angle)
		var side := axis.cross(Vector3.UP)
		var age := (.12 if upper else (.92 if lower else .51))+rng.randf_range(-.06,.06)
		var length := (1.55 if upper else (2.44 if lower else 3.22))*rng.randf_range(.92,1.08)
		var lift := 2.9-2.8*age
		var droop := 1.0+age*1.24
		var hue := Color(.97,1.0,.81).lerp(Color(.55,.74,.52),age)
		if age>.87:
			hue = Color(.95,.59,.24)
		var base := crown + axis*.066 - Vector3.UP*(age*.36+.04)
		var joint := crown + axis*.31 + Vector3.UP*(.19-age*.26)
		_tube(trunk,base,base.lerp(joint,.54)+axis*.032,.054,.061,Color(.66,.58,.34))
		_tube(trunk,base.lerp(joint,.54)+axis*.032,joint,.061,.026,Color(.64,.71,.23))
		var last := joint
		var drift := rng.randf_range(-.15,.15)
		for k in range(1,15):
			var t := k/14.0
			var mid := joint+axis*(length*t)+side*drift*t*t+Vector3.UP*(lift*t-droop*t*t+.44*sin(t*PI))
			var rib := side*lerpf(.034,.004,t)
			var u := (k-1)/14.0
			_quad(foliage,last-rib,last+rib,mid-rib,mid+rib,hue,u*u,t*t,-1,.502,.514,u,t)
			for sign_side: float in [-1.0,1.0]:
				var panel := .5 if sign_side>0 else 0.0
				var left := _edge(last,axis,side,u,age,sign_side,leaf)
				var right := _edge(mid,axis,side,t,age,sign_side,leaf)
				var fold_l := last.lerp(left,.42)+Vector3.UP*.055*sin(PI*u)
				var fold_r := mid.lerp(right,.42)+Vector3.UP*.055*sin(PI*t)
				_quad(foliage,last,mid,fold_l,fold_r,hue,u*u,t*t,-1,panel+.003,panel+.21,u,t)
				_quad(foliage,fold_l,fold_r,left,right,hue,u*u,t*t,-1,panel+.21,panel+.497,u,t)
			last=mid
	var material := ShaderMaterial.new()
	material.shader = WIND
	material.set_shader_parameter("atlas",preload("kanat.png"))
	var trunk_index := get_child_count()
	rng.seed = Seed.at(island.nature_seed,"coconut harvest",point)
	var count := rng.randi_range(0,3)
	var quota := rng.randi_range(0,count)
	for i in count:
		var direction := Vector3.RIGHT.rotated(Vector3.UP,phase+i*.77)
		var fruit := MeshInstance3D.new()
		fruit.mesh = fruit_mesh
		fruit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fruit)
		fruit.position = crown+direction*.367-Vector3.UP*(.28+i*.074)
		fruit.rotation.z = rng.randf_range(-.23,.23)
		var base := crown - Vector3.UP*.065
		var neck := fruit.position + fruit.basis.y*.076
		var joint := crown+direction*.296-Vector3.UP*.092
		var stalk := Color(.78,.63,.23)
		_tube(trunk,base,joint,.051,.033,stalk)
		var lip := fruit.position+fruit.basis.y*.133
		_tube(trunk,joint,lip,.023,.029,stalk)
		_tube(trunk,lip,neck,.043,.062,Color(.62,.5,.14))
		assert(neck.distance_to(fruit.position)<fruit_mesh.radius)
		if i<quota:
			var delay := rng.randf_range(38.0,154.0)+i*18.0
			var nudge := direction*rng.randf_range(.07,.28)
			get_tree().create_timer(delay,false,true).timeout.connect(_drop.bind(fruit,nudge),CONNECT_ONE_SHOT)

	_finish(trunk,bark_material)
	move_child(get_child(-1),trunk_index)
	_finish(foliage,material)

func _edge(center: Vector3,axis: Vector3,side: Vector3,t: float,age: float,direction: float,index: int) -> Vector3:
	var spread := (.46 if age<.25 else .66)*pow(maxf(0.0,sin(t*PI)),.58)
	var twist := .085*sin(index*2.2+t*4.4)
	return center+spread*(side*direction+axis*(.21+.48*t)-Vector3.UP*(.29+age*.46+direction*twist))

func _tube(surface: SurfaceTool,start: Vector3,end: Vector3,r0: float,r1: float,tint: Color) -> void:
	var axis := (end-start).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	var prev := u
	for i in range(1,8):
		var angle := TAU*i/7.0
		var radial := u*cos(angle)+v*sin(angle)
		_quad(surface,start+prev*r0,start+radial*r0,end+prev*r1,end+radial*r1,tint,0,0,-1,.1,.31,(i-1)/7.0,i/7.0)
		for cap in [end+prev*r1,end+radial*r1,end+axis*r1*.47]:
			surface.set_color(tint)
			surface.set_uv(Vector2(.45,.31))
			surface.add_vertex(cap)
		prev=radial

func _quad(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color,low: float,high: float,strip := -1,v0 := 0.0,v1 := 1.0,u0 := 0.0,u1 := 1.0) -> void:
	var points := [a,b,c,d]
	if strip>=0:
		u0=(strip+.05)/4.0
		u1=(strip+.95)/4.0
	for i in [0,1,2,2,1,3]:
		var bend := high if i>=2 else low
		surface.set_color(Color(tone,clampf(bend,0,1) if high>0 else 1.0))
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
