extends Node3D

const Pine := preload("res://assets/karacam/devrilebilir_cam.gd")
const PINE_SCENE := preload("res://assets/karacam/devrilebilir_cam.tscn")
const ACTIVE_RADIUS := 16.0
const RELEASE_RADIUS := 19.0
const UPDATE_INTERVAL := 0.22
const FAR_DISTANCE := 45.0

enum Bucket { ACTIVE, MID, FAR }

var _positions: Array[Transform3D]
var _active: Dictionary[int, Pine] = {}
var _buckets := PackedByteArray()
var _player: Node3D
var _camera: Camera3D
var _pivot_offset: Transform3D
var _stumps: MultiMesh
var _trunks: Array[MultiMesh] = []
var _crowns: Array[MultiMesh] = []
var _time_until_update := UPDATE_INTERVAL


func initialize(positions: Array[Transform3D], player: Node3D, camera: Camera3D) -> void:
	_positions = positions
	_player = player
	_camera = camera
	var models := Pine.get_models()
	_pivot_offset = Transform3D(Basis.IDENTITY, Vector3.UP * float(models[&"pivot_height"]))
	_stumps = _create_batch("StandingStumps", models[&"Stump"])
	for lod in [1, 2]:
		_trunks.append(_create_batch("StandingTrunks%d" % lod, models["TrunkLOD%d" % lod]))
		_crowns.append(_create_batch("StandingCrowns%d" % lod, models["CrownLOD%d" % lod]))
	_update_buckets()


func _physics_process(delta: float) -> void:
	_time_until_update -= delta
	if _time_until_update <= 0.0:
		_time_until_update = UPDATE_INTERVAL
		_update_buckets()


func _update_buckets() -> void:
	var regions := PackedByteArray()
	regions.resize(_positions.size())
	var player_position := _player.global_position
	var camera_position := _camera.global_position
	for i in _positions.size():
		var location := _positions[i].origin
		var distance_squared := Vector2(location.x - player_position.x, location.z - player_position.z).length_squared()
		var tree: Pine = _active.get(i)
		if tree != null:
			# Keep damaged trees and fallen trunks alive when the player leaves the area.
			if tree.health < tree.max_health or distance_squared <= RELEASE_RADIUS * RELEASE_RADIUS:
				regions[i] = Bucket.ACTIVE
				continue
			_active.erase(i)
			remove_child(tree)
			tree.queue_free()
		if distance_squared <= ACTIVE_RADIUS * ACTIVE_RADIUS:
			tree = PINE_SCENE.instantiate() as Pine
			tree.name = "Pine%d" % i
			tree.transform = _positions[i]
			add_child(tree)
			_active[i] = tree
			regions[i] = Bucket.ACTIVE
		else:
			regions[i] = Bucket.FAR if camera_position.distance_squared_to(location) >= FAR_DISTANCE * FAR_DISTANCE else Bucket.MID

	if regions == _buckets:
		return
	_buckets = regions
	var bases: Array[Transform3D] = []
	var middle: Array[Transform3D] = []
	var far: Array[Transform3D] = []
	for i in regions.size():
		if regions[i] == Bucket.ACTIVE:
			continue
		var tree := _positions[i]
		bases.append(tree)
		var tops := far if regions[i] == Bucket.FAR else middle
		tops.append(tree * _pivot_offset)
	_apply_batch(_stumps, bases)
	for lod in _trunks.size():
		var transforms := middle if lod == 0 else far
		_apply_batch(_trunks[lod], transforms)
		_apply_batch(_crowns[lod], transforms)


func _create_batch(label: String, mesh: Mesh) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = _positions.size()
	batch.visible_instance_count = 0
	var visual := MultiMeshInstance3D.new()
	visual.name = label
	visual.multimesh = batch
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	return batch


func _apply_batch(batch: MultiMesh, transforms: Array[Transform3D]) -> void:
	for i in transforms.size():
		batch.set_instance_transform(i, transforms[i])
	batch.visible_instance_count = transforms.size()
