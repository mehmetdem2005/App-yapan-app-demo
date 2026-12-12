extends Node3D
## Lightweight island grass: four alpha-card variants, four MultiMeshes, one draw per variant.

const CARD_PATHS := [
	"res://assets/grass/grass_green_01.png",
	"res://assets/grass/grass_green_02.png",
	"res://assets/grass/grass_dry_01.png",
	"res://assets/grass/grass_dry_02.png",
]
const MAX_CLUMPS := 1800
const GRID_SPACING := 2.9
const TERRAIN_MASK := 2
const MIN_SLOPE_Y := 0.82
const MIN_GRASS_WEIGHT := 0.26
const YIELD_EVERY_CELLS := 320

const GRASS_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D grass_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform float alpha_cutoff = 0.34;
void vertex() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.35 + world_position.x * 0.73 + world_position.z * 0.61);
	VERTEX.x += sway * 0.018 * (1.0 - UV.y) * (1.0 - UV.y);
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
var _coverage_noise := FastNoiseLite.new()
var _detail_noise := FastNoiseLite.new()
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
	if _paint_image.is_compressed() and _paint_image.decompress()!=OK:
		push_warning("Terrain mask unavailable")
		return
	_paint_image.convert(Image.FORMAT_RGBA8)
	_coverage_noise.seed = 0x51A7
	_coverage_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_coverage_noise.frequency = 0.032
	_coverage_noise.fractal_octaves = 2
	_detail_noise.seed = 0x2C91
	_detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_detail_noise.frequency = 0.095
	_detail_noise.fractal_octaves = 2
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

	var transforms: Array = [[], [], [], []]
	var min_x := _paint_bounds.x
	var min_z := _paint_bounds.y
	var max_x := _paint_bounds.x + _paint_bounds.z
	var max_z := _paint_bounds.y + _paint_bounds.w
	var columns := ceili(_paint_bounds.z / GRID_SPACING)
	var rows := ceili(_paint_bounds.w / GRID_SPACING)

	# Shuffle a fixed grid instead of throwing random points at the whole map.
	# This keeps coverage even while preserving repeatable, natural placement.
	var cells: Array[Vector2i] = []
	for row in rows:
		for column in columns:
			cells.append(Vector2i(column, row))
	for i in range(cells.size() - 1, 0, -1):
		var swap_index := _rng.randi_range(0, i)
		var temp := cells[i]
		cells[i] = cells[swap_index]
		cells[swap_index] = temp

	var accepted := 0
	var tested := 0
	for cell in cells:
		if accepted >= MAX_CLUMPS:
			break
		tested += 1
		var x := minf(min_x + (float(cell.x) + _rng.randf_range(0.16, 0.84)) * GRID_SPACING, max_x - 0.01)
		var z := minf(min_z + (float(cell.y) + _rng.randf_range(0.16, 0.84)) * GRID_SPACING, max_z - 0.01)
		var uv := Vector2(
			(x - _paint_bounds.x + 0.5) / _paint_bounds.z,
			(z - _paint_bounds.y + 0.5) / _paint_bounds.w
		)
		if uv.x < 0.0 or uv.x >= 1.0 or uv.y < 0.0 or uv.y >= 1.0:
			continue
		var px := clampi(int(uv.x * _paint_image.get_width()), 0, _paint_image.get_width() - 1)
		var py := clampi(int(uv.y * _paint_image.get_height()), 0, _paint_image.get_height() - 1)
		# Blue is the existing hand-painted grass layer used by the terrain shader.
		var paint_weight := _paint_image.get_pixel(px, py).b
		if paint_weight < MIN_GRASS_WEIGHT:
			continue

		# Low-frequency noise creates broad natural patches; fine noise breaks up edges.
		var coverage := clampf((_coverage_noise.get_noise_2d(x, z) + 0.48) / 1.18, 0.0, 1.0)
		coverage = coverage * coverage * (3.0 - 2.0 * coverage)
		var density := paint_weight * lerpf(0.38, 1.0, coverage)
		if _rng.randf() > density:
			continue

		var query := PhysicsRayQueryParameters3D.create(
			Vector3(x, 70.0, z), Vector3(x, -25.0, z), TERRAIN_MASK
		)
		query.collide_with_areas = false
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.normal.y < MIN_SLOPE_Y or hit.position.y < 0.18:
			continue
		if _player != null and hit.position.distance_squared_to(_player.global_position) < 3.2 * 3.2:
			continue

		var fine := _detail_noise.get_noise_2d(x, z)
		var dry_factor: float = clampf((hit.position.y - 2.5) / 18.0, 0.0, 0.48)
		dry_factor += clampf((fine + 0.15) * 0.30, 0.0, 0.24)
		var dry := _rng.randf() < dry_factor
		var variant := _rng.randi_range(2, 3) if dry else _rng.randi_range(0, 1)
		var yaw := _rng.randf_range(0.0, TAU)
		var width_scale := _rng.randf_range(0.76, 1.26)
		var height_scale := _rng.randf_range(0.72, 1.22)
		# Align the tuft to the ground normal so it does not float on gentle slopes.
		var align := Basis(Quaternion(Vector3.UP, hit.normal))
		var rotation := align * Basis(Vector3.UP, yaw)
		var basis := rotation.scaled(Vector3(width_scale, height_scale, width_scale))
		transforms[variant].append(Transform3D(basis, hit.position + hit.normal * 0.012))
		accepted += 1

		if tested % YIELD_EVERY_CELLS == 0:
			await get_tree().process_frame

	for variant in transforms.size():
		var entries: Array = transforms[variant]
		var multimesh := _batches[variant]
		multimesh.instance_count = entries.size()
		for index in entries.size():
			multimesh.set_instance_transform(index, entries[index])
		multimesh.visible_instance_count = entries.size()
	print("GrassField: placed %d natural grass clumps after testing %d map cells." % [accepted, tested])