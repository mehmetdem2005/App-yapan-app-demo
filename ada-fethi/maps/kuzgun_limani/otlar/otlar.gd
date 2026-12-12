extends Node3D
const Seed := preload("../doga/seed.gd")

var grass_material: ShaderMaterial

func _process(_delta: float) -> void:
	if grass_material and get_parent().started:
		grass_material.set_shader_parameter("walker",get_parent().player.global_position)

const POINTS_PATH := "res://maps/kuzgun_limani/otlar/yerlesim.res"
const GREEN := preload("../doga/ot_yesil.png")
const DRY := preload("../doga/ot_sari.png")
const GRASS := preload("ot.gdshader")

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = get_parent().nature_seed
	var tuft := _tuft(rng)
	if not ResourceLoader.exists(POINTS_PATH):
		return
	var layout := load(POINTS_PATH)
	for cell in layout.get_meta_list():
		var points: PackedVector4Array = layout.get_meta(cell)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = tuft
		batch.instance_count = points.size()
		for i in points.size():
			var p := points[i]
			rng.seed = Seed.at(get_parent().nature_seed,"grass",Vector3(p.x,p.y,p.z))
			var rotation := Basis(Vector3.UP, rng.randf()*TAU).scaled(Vector3.ONE*p.w)
			batch.set_instance_transform(i, Transform3D(rotation,Vector3(p.x,p.y-0.031,p.z)))
			var dry := rng.randf()
			batch.set_instance_color(i,Color(1.0,1.0,1.0,1.0 if dry < 0.23 else 0.0))
		var tile := MultiMeshInstance3D.new()
		tile.multimesh = batch
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.visibility_range_end = 33.0
		tile.visibility_range_end_margin = 1.0
		add_child(tile)

func _tuft(rng: RandomNumberGenerator) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var width := Vector3.RIGHT.rotated(Vector3.UP, i*PI/3.0)*0.23
		var top := Vector3.UP*rng.randf_range(0.25,0.33) + Vector3.RIGHT*0.035
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
			surface.set_uv(uv)
			surface.add_vertex(width*(uv.x*2.0-1.0)+top*(1.0-uv.y))
	var material := ShaderMaterial.new()
	material.shader = GRASS
	grass_material = material
	material.set_shader_parameter("green",GREEN)
	material.set_shader_parameter("dry",DRY)
	surface.set_material(material)
	return surface.commit()
