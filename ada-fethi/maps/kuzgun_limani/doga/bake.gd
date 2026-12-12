extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var demo = load("res://maps/kuzgun_limani/demo.tscn").instantiate()
	demo.autonomous = false
	root.add_child(demo)
	while not demo.started:
		await physics_frame
	var trees = demo.get_node("IslandView/PineForest")._positions
	var rng := RandomNumberGenerator.new()
	rng.seed = 15841
	var layout := Resource.new()
	var bushes: Array[Vector3] = []
	var stones := PackedVector4Array()
	var start := Vector2(-58,-28)
	var near := Vector2(trees[0].origin.x,trees[0].origin.z)
	for tree in trees:
		var pos := Vector2(tree.origin.x,tree.origin.z)
		if pos.distance_to(start)<near.distance_to(start):
			near=pos
	for i in 800:
		var anchor: Vector3 = trees[rng.randi_range(0,trees.size()-1)].origin
		var p := Vector2(anchor.x,anchor.z)+Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(2,6)
		if i==0:
			p=start+start.direction_to(near).rotated(0.48)*1.95
		elif p.distance_to(start)<3.5:
			continue
		var hit: Dictionary = demo._terrain_surface(p)
		if hit.is_empty() or hit.position.y<1.8 or hit.normal.y<0.96:
			continue
		var point: Vector3 = hit.position
		if bushes.any(func(q):return q.distance_to(point)<2.75) or trees.any(func(t):return t.origin.distance_to(point)<1.65):
			continue
		bushes.append(point)
		if bushes.size()==88:
			break
	for i in 750:
		var p := Vector2(rng.randf_range(-125,120),rng.randf_range(-72,60))
		if i==0:
			p=start+Vector2(1.2,0.7)
		var hit: Dictionary = demo._terrain_surface(p)
		if hit.is_empty() or hit.position.y<0.35:
			continue
		if i>0 and hit.normal.y>0.98 and hit.position.y>1.7 and rng.randf()<0.72:
			continue
		var used: Array[Vector2] = []
		for j in rng.randi_range(3,8):
			var v := p+Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(.12,1.35)
			if used.any(func(q):return q.distance_to(v)<.32):
				continue
			var h: Dictionary = demo._terrain_surface(v)
			if h.is_empty() or h.position.y<.13 or h.normal.y<.88:
				continue
			used.append(v)
			stones.append(Vector4(v.x,h.position.y,v.y,rng.randf_range(.42,1.47)))
	layout.set_meta("bushes",bushes)
	layout.set_meta("stones",stones)
	print(bushes.size()," shrubs ",stones.size()," stones ",bushes[0])
	quit(ResourceSaver.save(layout,"res://maps/kuzgun_limani/doga/alan.res",ResourceSaver.FLAG_COMPRESS))
