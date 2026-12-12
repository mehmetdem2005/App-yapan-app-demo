extends SceneTree

const Pine := preload("res://assets/karacam/devrilebilir_cam.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func seam(mesh: Mesh) -> Dictionary:
	var ring := {}
	for point in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(point.y) < 0.002:
			ring[point] = true
	return ring

func triangles(mesh: Mesh) -> int:
	var count := 0
	for i in mesh.get_surface_count():
		count += mesh.surface_get_array_index_len(i)/3
	return count

func _initialize() -> void:
	var source := Pine.MODEL.instantiate()
	var start := Time.get_ticks_usec()
	Pine.get_models()
	print("Model hazırlığı (µs) ",Time.get_ticks_usec()-start)
	for broad in [false,true]:
		var library := Pine.get_models(broad)
		check(library.Stump == source.get_node("Stump").mesh,"Kütük")
		check(library.pivot_height == source.get_node("TrunkLOD0").position.y,"Kesim düzlemi")
		check(library.trunk_length == source.get_node("TrunkLOD0").mesh.get_aabb().end.y,"Çarpışma boyu")
		check(library.support_points == source.get_node("TrunkLOD2").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],"Devrilme örnekleri")
		for level in 3:
			var before := 0
			var after := 0
			for kind in ["Trunk","Crown"]:
				var key: String = kind + "LOD%d" % level
				var mesh: Mesh = library[key]
				var original: Mesh = source.get_node(key).mesh
				before += triangles(original)
				after += triangles(mesh)
				if kind == "Trunk":
					check(seam(mesh) == seam(original) and not seam(mesh).is_empty(),"Kesim çevresi")
				check(mesh == Pine.get_models(broad)[key],"Ortak model")
				check(mesh.get_surface_count() == original.get_surface_count(),"Yüzey sayısı")
				for i in mesh.get_surface_count():
					check(mesh.surface_get_material(i) == original.surface_get_material(i),"Malzeme")
					var a := mesh.surface_get_arrays(i)
					for v in a[Mesh.ARRAY_VERTEX]:
						check(v.is_finite(),"Geçersiz konum")
			print("Geniş ",broad," ayrıntı ",level," üçgen ",before," → ",after)
			check(after <= before,"Üçgen bütçesi")
	source.free()
	check_forest.call_deferred()


func check_forest() -> void:
	var d = preload("res://maps/kirilmis_burun/demo.tscn").instantiate()
	d.autonomous = false
	d.recording_seed = 191827
	root.add_child(d)
	while not d.started:
		await physics_frame
	d.set_physics_process(false)
	var forest = d.get_node("IslandView/PineForest")
	var count := 0
	var broad_count := 0
	for i in forest._positions.size():
		var p: Vector3 = forest._positions[i].origin
		var broad: bool = forest._is_broad(i)
		broad_count += int(broad)
		for dist in [50,25,8,22,50]:
			d.player.global_position = p + Vector3.RIGHT * dist
			d.camera.global_position = d.player.global_position
			forest._update_buckets()
			check(forest._active.size()+forest._stumps.visible_instance_count == forest._positions.size(),"Kütük sayısı")
			var sum_instances := 0
			for group in 4:
				check(forest._trunks[group].visible_instance_count == forest._crowns[group].visible_instance_count,"Dal eşleşmesi")
				sum_instances += forest._trunks[group].visible_instance_count
			check(sum_instances == forest._stumps.visible_instance_count,"Ağaç sayısı")
			if dist < 16:
				check(forest._active[i].broad_crown == broad,"Yakın biçim")
			else:
				var group := (2 if broad else 0) + (1 if dist >= 45 else 0)
				var level := 2 if dist >= 45 else 1
				check(forest._crowns[group].mesh == Pine.get_models(broad)["CrownLOD%d" % level],"Toplu biçim")
				check(forest._buckets[i] == level,"Uzaklık düzeyi")
			count += 1
		await process_frame
	print("Ağaç ",forest._positions.size()," geniş ",broad_count," kontrol ",count," hata ",failures)
	d.queue_free()
	await process_frame
	quit(1 if failures else 0)
