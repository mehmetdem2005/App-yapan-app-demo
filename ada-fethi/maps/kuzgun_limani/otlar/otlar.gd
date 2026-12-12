extends Node3D

const POINTS_PATH := "res://maps/kuzgun_limani/otlar/yerlesim.res"
const GRASS := preload("ot.gdshader")

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 715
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
			var rotation := Basis(Vector3.UP, rng.randf()*TAU).scaled(Vector3.ONE*p.w)
			batch.set_instance_transform(i, Transform3D(rotation,Vector3(p.x,p.y-0.031,p.z)))
			var dry := rng.randf()
			batch.set_instance_color(i,Color(0.93+dry*0.16,0.94+dry*0.06,0.86+dry*0.24))
		var tile := MultiMeshInstance3D.new()
		tile.multimesh = batch
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.visibility_range_end = 33.0
		tile.visibility_range_end_margin = 1.0
		add_child(tile)

func _tuft(rng: RandomNumberGenerator) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 18:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i*2.4)
		var root := dir * rng.randf_range(0.012,0.165)
		var width := dir.cross(Vector3.UP) * rng.randf_range(0.006,0.012)
		var height := rng.randf_range(0.105,0.25)
		var mid := root + Vector3.UP * height * 0.56 + dir * 0.025
		var tip := root + Vector3.UP * height + dir * rng.randf_range(0.06,0.21)
		var verts := [root-width, root+width, mid-width*0.65, mid+width*0.65, tip]
		for index in [0,1,2,2,1,3,2,3,4]:
			surface.set_uv(Vector2(0.0, clampf(verts[index].y / height,0,1)))
			surface.add_vertex(verts[index])
	var material := ShaderMaterial.new()
	material.shader = GRASS
	surface.set_material(material)
	return surface.commit()
