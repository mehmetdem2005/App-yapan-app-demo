# godot --headless --script res://maps/kuzgun_limani/toprak/bake.gd
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var demo = preload("../demo.tscn").instantiate()
	demo.autonomous = false
	root.add_child(demo)
	while not demo.started:
		await physics_frame
	var trees = demo.get_node("IslandView/PineForest")._positions
	var mask := Image.create(400, 288, false, Image.FORMAT_L8)
	# 25 cm grid with a margin around the forest.
	for tree in trees:
		var center := (Vector2(tree.origin.x, tree.origin.z) + Vector2(99, 60)) * 4.0
		var radius: float = 36.0 * tree.basis.get_scale().x
		for y in range(maxi(0,int(center.y)-36), mini(mask.get_height(),int(center.y)+37)):
			for x in range(maxi(0,int(center.x)-36), mini(mask.get_width(),int(center.x)+37)):
				var distance := center.distance_to(Vector2(x,y) + Vector2.ONE * 0.5)
				var weight := 1.0 - smoothstep(2.0, radius, distance)
				var old := mask.get_pixel(x,y).r
				mask.set_pixel(x,y,Color(old + (1.0-old)*weight,0,0))
	print("Pines ",trees.size())
	quit(mask.save_png("res://maps/kuzgun_limani/toprak/ortu.png"))
