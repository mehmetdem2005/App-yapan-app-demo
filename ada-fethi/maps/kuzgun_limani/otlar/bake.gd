# Run offline after terrain or canopy changes, before packaging.
extends SceneTree

func _initialize():
	run.call_deferred()

func on_ridge(p: Vector2) -> bool:
	for zone in [Vector4(37,-21,19,10), Vector4(66,12,14,9), Vector4(-63,-39,12,8)]:
		var d := p - Vector2(zone.x,zone.y)
		var axis := Vector2(d.x + 0.55*d.y, d.y - 0.25*d.x)
		if (axis / Vector2(zone.z,zone.w)).length() < 0.87:
			return true
	return false

func run():
	var demo = load("res://maps/kuzgun_limani/demo.tscn").instantiate()
	demo.autonomous = false
	root.add_child(demo)
	while not demo.started:
		await physics_frame
	var coast := Image.load_from_file("res://maps/kuzgun_limani/kiyi/mesafe.png")
	var canopy := Image.load_from_file("res://maps/kuzgun_limani/toprak/ortu.png")
	var noise := FastNoiseLite.new()
	noise.seed = 1503
	noise.frequency = 0.16
	var rng := RandomNumberGenerator.new()
	rng.seed = 1707
	var cells := {}
	var total := 0
	for z in range(-180,158):
		for x in range(-296,286):
			var p := Vector2(x+rng.randf(), z+rng.randf()) * 0.5
			var patch := noise.get_noise_2dv(p)
			if rng.randf() > 0.48 + patch or coast.get_pixel(x+296,z+180).r < 0.56:
				continue
			var uv := Vector2i((p+Vector2(99,60))*4)
			if Rect2i(0,0,400,288).has_point(uv) and canopy.get_pixelv(uv).r > 0.24:
				continue
			if on_ridge(p):
				continue
			var hit: Dictionary = demo._terrain_surface(p)
			if hit.is_empty() or hit.position.y < 1.55 or hit.normal.y < 0.964:
				continue
			var key := Vector2i((p/12.0).floor())
			if not cells.has(key):
				cells[key] = []
			cells[key].append(Vector4(p.x, hit.position.y, p.y, clampf(0.88+patch*0.65+rng.randf_range(-0.3,0.3),0.45,1.55)))
			total += 1
	var data := Resource.new()
	for key in cells:
		data.set_meta("cell_%d" % data.get_meta_list().size(), PackedVector4Array(cells[key]))
	print("Tufts ",total," cells ", cells.size())
	quit(ResourceSaver.save(data,"res://maps/kuzgun_limani/otlar/yerlesim.res",ResourceSaver.FLAG_COMPRESS))
