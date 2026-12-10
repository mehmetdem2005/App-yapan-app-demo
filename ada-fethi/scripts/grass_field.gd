extends Node3D
## Lightweight island grass: four alpha-card variants, four MultiMeshes, one draw per variant.

const CARD_PATHS := [
	"res://assets/grass/grass_green_01.png",
	"res://assets/grass/grass_green_02.png",
	"res://assets/grass/grass_dry_01.png",
	"res://assets/grass/grass_dry_02.png",
]
const MAX_CLUMPS := 3600
const MAX_ATTEMPTS := 22000
const TERRAIN_MASK := 2
const MIN_SLOPE_Y := 0.78
const MIN_GRASS_WEIGHT := 0.30

const GRASS_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D grass_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform float alpha_cutoff = 0.34;
void vertex() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.35 + world_position.x * 0.73 + world_position.z * 0.61);
	VERTEX.x += sway * 0.018 * UV.y * UV.y;
}
void fragment() {
	vec4 texel = texture(grass_texture, UV);
	ALBEDO = texel.rgb;
	ROUGHNESS = 0.94;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cutoff;
}
"""

var _rng := RandomNumberGenerator.new()
var _player: Node3D
var _camera: Camera3D
var _paint_image: Image
var _paint_bounds := Vector4.ZERO
var _card_mesh: ArrayMesh
var _batches: Array[MultiMesh] = []


func initialize(paint_texture: Texture2D, paint_bounds: Vector4, player: Node3D, camera: Camera3D) -> void:
	_player = player
	_camera = camera
	_paint_bounds = paint_bounds
	_rng.seed = 0xA4D4F371
	if paint_texture == null or paint_bounds.z <= 0.0 or paint_bounds.w <= 0.0:
		push_warning("GrassField: valid terrain paint texture/bounds required.")
		return
	_paint_image = paint_texture.get_image()
	if _paint_image == null or _paint_image.is_empty():
		push_warning("GrassField: terrain paint image could not be read.")
		return
	_paint_image.convert(Image.FORMAT_RGBA8)
	_card_mesh = _make_card_mesh()
	_build_batches()
	_scatter()


func _make_card_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# Two crossed quads make the tuft readable from oblique and near-top views.
	for plane in 2:
		var angle := float(plane) * PI * 0.5
		var axis := Vector3(cos(angle), 0.0, sin(angle))
		var half_width := 0.34
		var height := 0.78
		var base := vertices.size()
		vertices.append_array([
			-axis * half_width,
			axis * half_width,
			axis * half_width + Vector3.UP * height,
			-axis * half_width + Vector3.UP * height,
		])
		normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		uvs.append_array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_batches() -> void:
	for path in CARD_PATHS:
		var texture := load(path) as Texture2D
		if texture == null:
			push_error("GrassField: missing generated grass card: " + path)
			continue
		var material := ShaderMaterial.new()
		material.shader = Shader.new()
		material.shader.code = GRASS_SHADER
		material.set_shader_parameter("grass_texture", texture)
		var mesh := _card_mesh.duplicate() as ArrayMesh
		mesh.surface_set_material(0, material)
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = 0
		var instance := MultiMeshInstance3D.new()
		instance.name = path.get_file().get_basename()
		instance.multimesh = multimesh
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(instance)
		_batches.append(multimesh)


func _scatter() -> void:
	if _batches.size() != CARD_PATHS.size():
		return
	var transforms: Array[Array] = [[], [], [], []]
	var bounds_min_x := _paint_bounds.x
	var bounds_min_z := _paint_bounds.y
	var bounds_max_x := _paint_bounds.x + _paint_bounds.z
	var bounds_max_z := _paint_bounds.y + _paint_bounds.w
	var accepted := 0
	var attempts := 0
	while accepted < MAX_CLUMPS and attempts < MAX_ATTEMPTS:
		attempts += 1
		var x := _rng.randf_range(bounds_min_x, bounds_max_x)
		var z := _rng.randf_range(bounds_min_z, bounds_max_z)
		var uv := Vector2(
			(x - _paint_bounds.x + 0.5) / _paint_bounds.z,
			(z - _paint_bounds.y + 0.5) / _paint_bounds.w
		)
		if uv.x < 0.0 or uv.x >= 1.0 or uv.y < 0.0 or uv.y >= 1.0:
			continue
		var px := clampi(int(uv.x * _paint_image.get_width()), 0, _paint_image.get_width() - 1)
		var py := clampi(int(uv.y * _paint_image.get_height()), 0, _paint_image.get_height() - 1)
		var grass_weight := _paint_image.get_pixel(px, py).b
		if grass_weight < MIN_GRASS_WEIGHT or _rng.randf() > grass_weight * 0.78:
			continue
		var query := PhysicsRayQueryParameters3D.create(
			Vector3(x, 70.0, z), Vector3(x, -25.0, z), TERRAIN_MASK
		)
		query.collide_with_areas = false
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.normal.y < MIN_SLOPE_Y or hit.position.y < 0.12:
			continue
		if _player != null and hit.position.distance_squared_to(_player.global_position) < 3.2 * 3.2:
			continue
		var variant := _rng.randi_range(0, CARD_PATHS.size() - 1)
		var yaw := _rng.randf_range(0.0, TAU)
		var width_scale := _rng.randf_range(0.78, 1.28)
		var height_scale := _rng.randf_range(0.72, 1.24)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(width_scale, height_scale, width_scale))
		transforms[variant].append(Transform3D(basis, hit.position + Vector3.UP * 0.012))
		accepted += 1
	for variant in transforms.size():
		var entries: Array = transforms[variant]
		var multimesh := _batches[variant]
		multimesh.instance_count = entries.size()
		for index in entries.size():
			multimesh.set_instance_transform(index, entries[index])
		multimesh.visible_instance_count = entries.size()
	print("GrassField: placed %d low-poly grass clumps in %d attempts." % [accepted, attempts])
