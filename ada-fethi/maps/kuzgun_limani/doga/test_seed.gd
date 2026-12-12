extends SceneTree

func _initialize():
	run.call_deferred()

func sample(world: int) -> Array:
	var demo = preload("../demo.tscn").instantiate()
	demo.nature_seed = world
	demo.autonomous = false
	root.add_child(demo)
	while not demo.started:
		await physics_frame
	var nature = demo.get_node("Doga")
	var samples := []
	var variants := [{},{}]
	for i in 88:
		var node = nature.get_child(i)
		var v = node.get_meta("variant")
		variants[i%2][v] = true
		samples.append([v,node.transform])
	for species in variants:
		assert(species.size()==5)
	assert(nature.meshes[0].size()==17)
	assert(nature.plants.size()==44 and nature.stock.min()==5)
	demo.queue_free()
	await process_frame
	return samples

func run():
	var a = await sample(18271)
	var b = await sample(18271)
	var c = await sample(96131)
	assert(a==b)
	var changed := 0
	for i in a.size():
		if a[i][0] != c[i][0]:
			changed += 1
	assert(changed > 40)
	print("PASS identical replay, 5 variants per species, new seed changed ",changed," of 88 forms")
	quit()
