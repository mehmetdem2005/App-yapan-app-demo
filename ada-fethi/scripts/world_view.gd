extends Node3D

const Models := {
	"trunk": preload("res://assets/palm_trunk.glb"),
	"crown": preload("res://assets/palm_crown.glb"),
	"boats": [preload("res://assets/rowboat.glb"), preload("res://assets/sailboat.glb"),
		preload("res://assets/cannon_ship.glb")],
}
const Match := preload("res://scripts/match.gd")
const LAND_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
varying vec3 ground;
void vertex() { ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float small = sin(ground.x * 15.0 + sin(ground.z * 23.0)) * sin(ground.z * 31.0);
	float large = sin(ground.x * 1.3 + ground.z * 0.6) * cos(ground.z * 1.1 - ground.x * 0.65);
	ALBEDO = COLOR.rgb * (0.94 + small * 0.075 + large * 0.105);
	ROUGHNESS = 1.0;
}
"""
const WATER_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec2 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 q = world;
	float tide = sin(q.x * .31 + q.y * .21 - TIME * 1.35);
	float ripple = sin(q.x * 1.47 + q.y * .7 + TIME * 1.8 + tide * .8);
	float spark = pow(max(0.0, ripple), 13.0) * (.5 + .5 * sin(q.y * 1.8 - q.x * .52 - TIME));
	float swell = sin(q.y * .45 - q.x * .16 + TIME * .7);
	vec3 deep = vec3(.016, .16, .225);
	vec3 blue = vec3(.025, .42, .49);
	ALBEDO = mix(deep, blue, .40 + tide * .11 + swell * .10) + spark * vec3(.06, .095, .10);
}
"""

var camera: Camera3D
var terrain: Node3D
var actors: Node3D
var land_material: ShaderMaterial
var trees: Array = []
var flag_materials: Array = []
var fills: Array = []
var island_meshes: Array = []
var coastlines: Array = []
var people: Dictionary = {}
var boats: Array = []
var previous_seed: int = -1
var frond_mesh: Mesh


func _ready() -> void:
	land_material = _shader(LAND_SHADER)
	var frond_model: Node3D = Models.crown.instantiate()
	if frond_model is MeshInstance3D:
		frond_mesh = frond_model.mesh
	else:
		frond_mesh = frond_model.find_children("*", "MeshInstance3D", true, false)[0].mesh
	frond_model.free()
	var sea := PlaneMesh.new()
	sea.size = Vector2(280, 280)
	_shape(self, sea, Vector3(0, -0.05, 0), _shader(WATER_SHADER))
	var environment_node := WorldEnvironment.new()
	environment_node.environment = Environment.new()
	environment_node.environment.background_mode = Environment.BG_COLOR
	environment_node.environment.background_color = Color("#0b455e")
	environment_node.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment_node.environment.ambient_light_color = Color("#bad9db")
	environment_node.environment.ambient_light_energy = 0.72
	add_child(environment_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-49, -35, 0)
	sun.light_color = Color("#ffe6c3")
	sun.light_energy = 1.1
	add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 23.0
	camera.rotation_degrees = Vector3(-59.0, 0, 0)
	camera.position = Vector3(0, 24, 13)
	camera.current = true
	add_child(camera)


func present(state: RefCounted, local_id: int, delta: float) -> void:
	var reset: bool = state.seed_value != previous_seed
	if reset:
		_build(state)
	if state.players.has(local_id):
		var player: Dictionary = state.players[local_id]
		var focus := _world(player.p) + Vector3(0.0, 24.0, 13.6)
		camera.position = focus if reset else camera.position.lerp(focus, 1.0 - exp(-9.0 * delta))
		camera.size = lerpf(camera.size, 23.0 if player.boat < 0 else 30.0, minf(delta * 3.0, 1.0))
	for index in range(state.islands.size()):
		var island: Dictionary = state.islands[index]
		flag_materials[index].albedo_color = Match.COLORS[island.owner]
		if coastlines[index] != island.coast:
			island_meshes[index].mesh = _island_mesh(island)
			coastlines[index] = island.coast
		for palm_index in range(island.palms.size()):
			var palm: Dictionary = island.palms[palm_index]
			var tree: Dictionary = trees[index][palm_index]
			if tree.fronds != palm.fronds:
				_update_fronds(tree.crown, palm.fronds)
				tree.fronds = palm.fronds
			tree.hit.visible = palm.hit > state.clock
			if palm.hp <= 0:
				var destination := Quaternion(Vector3(0, 1, 0).cross(_world(palm.fall)).normalized(), 1.51)
				tree.root.quaternion = tree.root.quaternion.slerp(destination, minf(delta * 4.0, 1.0))
		var patches: Dictionary = fills[index]
		for patch in patches.keys():
			if patch not in island.fill:
				patches[patch].queue_free()
				patches.erase(patch)
		for patch in island.fill:
			if not patches.has(patch):
				patches[patch] = _sand_patch(patch)
	for id in state.players:
		var player: Dictionary = state.players[id]
		if not people.has(id):
			people[id] = _person(player.team)
		var body: Node3D = people[id]
		var water: bool = state.island_at(player.p) < 0
		var height := 0.21 if not water else (-0.28 if player.boat < 0 else 0.36)
		var target := _world(player.p, height)
		if player.boat >= 0 and state.vessels[player.boat].passenger == id:
			target += _world(state.vessels[player.boat].dir * -0.8)
		body.position = target if reset or body.position.distance_to(target) > 6.0 			else body.position.lerp(target, minf(delta * 14.0, 1.0))
		body.rotation.y = atan2(-player.dir.x, -player.dir.y)
		body.visible = player.alive
	while boats.size() < state.vessels.size():
		var boat: Dictionary = state.vessels[boats.size()]
		var model: Node3D = Models.boats[boat.tier].instantiate()
		actors.add_child(model)
		model.position = _world(boat.p, 0.03)
		boats.append(model)
	for index in range(boats.size()):
		var vessel: Dictionary = state.vessels[index]
		boats[index].visible = vessel.hp > 0
		boats[index].position = boats[index].position.lerp(_world(vessel.p, 0.03), minf(delta * 16.0, 1.0))
		boats[index].rotation.y = lerp_angle(boats[index].rotation.y,
			atan2(-vessel.dir.x, -vessel.dir.y), minf(delta * 10.0, 1.0))


func _build(state: RefCounted) -> void:
	previous_seed = state.seed_value
	if is_instance_valid(terrain):
		terrain.queue_free()
		actors.queue_free()
	terrain = Node3D.new()
	add_child(terrain)
	actors = Node3D.new()
	add_child(actors)
	trees.clear()
	flag_materials.clear()
	fills.clear()
	island_meshes.clear()
	coastlines.clear()
	people.clear()
	boats.clear()
	for island in state.islands:
		island_meshes.append(_shape(terrain, _island_mesh(island), Vector3.ZERO, land_material))
		coastlines.append(island.coast)
		_build_flag(island.p)
		fills.append({})
		var grove: Array = []
		for palm in island.palms:
			var root := Node3D.new()
			terrain.add_child(root)
			root.position = _world(palm.p, 0.22)
			root.add_child(Models.trunk.instantiate())
			var crown := MultiMeshInstance3D.new()
			crown.multimesh = MultiMesh.new()
			crown.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			crown.multimesh.mesh = frond_mesh
			crown.multimesh.instance_count = Match.FROND_COUNT
			crown.position = Vector3(0.43, 3.43, -0.08)
			root.add_child(crown)
			_update_fronds(crown, palm.fronds)
			var hit := _box(terrain, _world(palm.p, 1.04), Vector3(0.7, 0.19, 0.66), _material(Color("#ffcf75"), true))
			hit.rotation_degrees.z = 32.0
			hit.hide()
			grove.append({"root": root, "crown": crown, "fronds": palm.fronds, "hit": hit})
		trees.append(grove)
		for point in island.mines:
			var ore := CylinderMesh.new()
			ore.radial_segments = 5
			ore.top_radius = 0.67
			ore.bottom_radius = 1.03
			ore.height = 1.1
			_shape(terrain, ore, _world(point, 0.66), _material(Color("#556569")))
			_box(terrain, _world(point, 1.2), Vector3(0.57, 0.11, 0.27), _material(Color("#db8661")))
		_build_dock(island)


func _update_fronds(crown: MultiMeshInstance3D, mask: int) -> void:
	var count := 0
	for i in range(Match.FROND_COUNT):
		if (mask & (1 << i)) == 0:
			continue
		var scale_x := 1.0 + 0.11 * sin(i * 2.3)
		var basis := Basis(Vector3.UP, TAU * i / Match.FROND_COUNT)
		basis = basis.scaled_local(Vector3(scale_x, 1, 1))
		crown.multimesh.set_instance_transform(count, Transform3D(basis, Vector3.ZERO))
		count += 1
	crown.multimesh.visible_instance_count = count


func _island_mesh(island: Dictionary) -> ArrayMesh:
	var center: Vector2 = island.p
	var outline: PackedVector2Array = island.coast
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var scales := [1.15, 1.04, 0.97, 0.79, 0.58, 0.0]
	var heights := [-0.035, -0.027, 0.045, 0.20, 0.23, 0.23]
	var colors := [Color("#268f8f"), Color("#69bba4"), Color("#dac38c"),
		Color("#d9bd83"), Color("#738b58"), Color("#5b784d")]
	for ring in range(scales.size() - 1):
		for i in range(outline.size()):
			var j := (i + 1) % outline.size()
			var a := _world(center.lerp(outline[i], scales[ring]), heights[ring])
			var b := _world(center.lerp(outline[j], scales[ring]), heights[ring])
			var c := _world(center.lerp(outline[i], scales[ring + 1]), heights[ring + 1])
			var d := _world(center.lerp(outline[j], scales[ring + 1]), heights[ring + 1])
			_triangle(surface, a, b, c, colors[ring], colors[ring], colors[ring + 1])
			if ring < scales.size() - 2:
				_triangle(surface, b, d, c, colors[ring], colors[ring + 1], colors[ring + 1])
	surface.generate_normals()
	return surface.commit()


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	surface.set_color(ca)
	surface.add_vertex(a)
	surface.set_color(cb)
	surface.add_vertex(b)
	surface.set_color(cc)
	surface.add_vertex(c)


func _sand_patch(point: Vector2) -> Node3D:
	var patch := CylinderMesh.new()
	patch.radial_segments = 18
	patch.top_radius = 2.5
	patch.bottom_radius = 2.55
	patch.height = 0.22
	return _shape(terrain, patch, _world(point, 0.01), _material(Color("#d5b579")))


func _build_flag(point: Vector2) -> void:
	var pole_color := _material(Color("#463725"))
	var flag := _material(Color.WHITE)
	flag_materials.append(flag)
	_box(terrain, _world(point, 0.17), Vector3(1.33, 0.33, 1.33), _material(Color("#b6b29b")))
	_box(terrain, _world(point, 1.83), Vector3(0.15, 3.5, 0.15), pole_color)
	_box(terrain, _world(point + Vector2(0.75, 0), 2.83), Vector3(1.6, 0.90, 0.08), flag)


func _build_dock(island: Dictionary) -> void:
	var wood := _material(Color("#8d5c37"))
	var toward: Vector2 = island.dock.direction_to(island.launch)
	for i in range(9):
		var point: Vector2 = island.dock + toward * (float(i) * 0.58 - 0.58)
		var plank := _box(terrain, _world(point, 0.29), Vector3(2.32, 0.16, 0.52), wood)
		plank.rotation.y = atan2(toward.x, toward.y)
	_box(terrain, _world(island.dock, 0.67), Vector3(1.12, 0.78, 0.81),
		_material(Color("#bc8749")))


func _person(team: int) -> Node3D:
	var body := Node3D.new()
	actors.add_child(body)
	var color := _material(Match.COLORS[team])
	var dark := _material(Color("#273746"))
	var skin := _material(Color("#e5b88e"))
	var shadow := CylinderMesh.new()
	shadow.radial_segments = 12
	shadow.top_radius = 0.58
	shadow.bottom_radius = 0.58
	shadow.height = 0.012
	_shape(body, shadow, Vector3(0, 0.013, 0), _material(Color("#364c43")))
	_box(body, Vector3(0, 0.81, 0), Vector3(0.68, 0.68, 0.47), color)
	_box(body, Vector3(0, 1.27, -0.025), Vector3(0.40, 0.33, 0.38), skin)
	_box(body, Vector3(0, 1.47, 0.01), Vector3(0.58, 0.11, 0.5), dark)
	for side in [-1, 1]:
		_box(body, Vector3(side * 0.16, 0.31, 0), Vector3(0.24, 0.61, 0.28), dark)
		_box(body, Vector3(side * 0.41, 0.78, 0), Vector3(0.16, 0.49, 0.20), skin)
	return body


func _world(point: Vector2, height := 0.0) -> Vector3:
	return Vector3(point.x, height, point.y)


func _shape(parent: Node3D, mesh: Mesh, position: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _box(parent: Node3D, position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _shape(parent, mesh, position, material)


func _material(color: Color, unlit := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	if unlit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _shader(code: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = code
	return material
