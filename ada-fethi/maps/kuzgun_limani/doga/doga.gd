extends Node3D

const SOURCE := preload("doga.glb")
const LAYOUT := "res://maps/kuzgun_limani/doga/alan.res"
const SECONDS := 60.0
var plants: Array[Node3D] = []
var stock: Array[int] = []
var timers: Array[float] = []
var inventory := 0
var target := -1
var elapsed := 0.0
var meshes := {}
var rng := RandomNumberGenerator.new()
@onready var demo = get_parent()

func _ready():
	if not ResourceLoader.exists(LAYOUT):
		return
	var layout := load(LAYOUT)
	rng.seed = 252
	var source := SOURCE.instantiate()
	for part in source.find_children("*","MeshInstance3D",true,false):
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.94
		var key := String(part.name)
		if key.begins_with("Stone"):
			mat.albedo_texture = preload("tas.jpg")
		elif key.begins_with("Fruit"):
			mat.albedo_texture = preload("yemis.jpg")
			mat.roughness = 0.48
		elif key.ends_with("Stem"):
			mat.albedo_color = Color("675234")
		else:
			mat.albedo_texture = preload("rubus.png") if key=="Rubus" else preload("ageratina.png")
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.49
		meshes[key] = part.mesh
		part.mesh.surface_set_material(0,mat)
	source.free()
	var points: Array = layout.get_meta("bushes")
	for i in points.size():
		var plant := Node3D.new()
		add_child(plant)
		plant.position = points[i]
		plant.rotation.y = rng.randf()*TAU
		plant.scale = Vector3.ONE*rng.randf_range(.85,1.16)
		var species := "Rubus" if i%2==0 else "Ageratina"
		if species=="Rubus":
			plants.append(plant)
			timers.append(0.0)
			stock.append(5)
			for j in 5:
				_part(plant,"Fruit%d"%j,10)
		_part(plant,species,31)
		_part(plant,species+"Stem",25)
	_stones(layout.get_meta("stones"))

func _part(parent: Node3D,key: String,limit: float):
	var obj := MeshInstance3D.new()
	obj.mesh = meshes[key]
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.visibility_range_end = limit
	obj.visibility_range_end_margin = 1
	parent.add_child(obj)

func _stones(points: PackedVector4Array):
	var cells := {}
	for p in points:
		var key := Vector3i(floori(p.x/24),floori(p.z/24),rng.randi_range(0,3))
		if not cells.has(key):
			cells[key] = []
		var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*p.w)
		cells[key].append(Transform3D(basis,Vector3(p.x,p.y,p.z)))
	for key in cells:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = meshes["Stone%d"%key.z]
		batch.instance_count = cells[key].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,cells[key][i])
		var tile := MultiMeshInstance3D.new()
		tile.multimesh = batch
		tile.visibility_range_end = 36
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tile)

func nearest() -> int:
	if not demo.started or demo.autonomous:
		return -1
	var best := 2.65
	var found := -1
	for i in plants.size():
		var distance: float = demo.player.global_position.distance_to(plants[i].global_position)
		if distance < best:
			best = distance
			found = i
	return found

func collect() -> bool:
	target = nearest()
	if target < 0 or stock[target]==0:
		return false
	if stock[target]==5:
		timers[target] = SECONDS
	stock[target] -= 1
	plants[target].get_child(stock[target]).hide()
	inventory += 1
	demo.touch_controls.queue_redraw()
	return true

func advance(seconds: float):
	for i in plants.size():
		if stock[i]==5:
			continue
		timers[i] -= seconds
		while timers[i]<=0 and stock[i]<5:
			plants[i].get_child(stock[i]).show()
			stock[i] += 1
			timers[i] += SECONDS

func _process(delta):
	if not demo.started:
		return
	elapsed += delta
	if elapsed < 0.15:
		return
	var prev := target
	target = nearest()
	advance(elapsed)
	elapsed = 0
	if prev != target or target>=0:
		demo.touch_controls.queue_redraw()
