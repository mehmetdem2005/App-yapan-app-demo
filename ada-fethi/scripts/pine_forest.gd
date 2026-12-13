extends Node3D

const Pine := preload("res://assets/karacam/devrilebilir_cam.gd")
const PINE_SCENE := preload("res://assets/karacam/devrilebilir_cam.tscn")
const ACTIVE_RADIUS := 16.0
const RELEASE_RADIUS := 19.0
const UPDATE_INTERVAL := 0.22
const FAR_DISTANCE := 80.0
const FAR_MARGIN := 5.0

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
	for broad in [false, true]:
		var form := Pine.get_models(broad)
		var suffix := "Broad" if broad else ""
		for lod in [0, 1]:
			_trunks.append(_create_batch("StandingTrunks%d" % lod + suffix, form["TrunkLOD%d" % lod]))
			_crowns.append(_create_batch("StandingCrowns%d" % lod + suffix, form["CrownLOD%d" % lod]))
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
			tree.broad_crown = _is_broad(i)
			tree.transform = _positions[i]
			add_child(tree)
			_active[i] = tree
			regions[i] = Bucket.ACTIVE
		else:
			var was_far := i < _buckets.size() and _buckets[i] == Bucket.FAR
			var threshold := FAR_DISTANCE - FAR_MARGIN if was_far else FAR_DISTANCE + FAR_MARGIN
			regions[i] = Bucket.FAR if camera_position.distance_squared_to(location) >= threshold * threshold else Bucket.MID

	if regions == _buckets:
		return
	_buckets = regions
	var bases: Array[Transform3D] = []
	var groups := [[], [], [], []]
	for i in regions.size():
		if regions[i] == Bucket.ACTIVE:
			continue
		var tree := _positions[i]
		bases.append(tree)
		var group := (2 if _is_broad(i) else 0) + (1 if regions[i] == Bucket.FAR else 0)
		groups[group].append(tree * _pivot_offset)
	_apply_batch(_stumps, bases)
	for group in _trunks.size():
		_apply_batch(_trunks[group], groups[group])
		_apply_batch(_crowns[group], groups[group])


func _is_broad(index: int) -> bool:
	# Aynı örnek yakın ve toplu gösterimde biçimini korur.
	return _positions[index].basis.x.length_squared() > 0.88 * 0.88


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


func _apply_batch(batch: MultiMesh, transforms: Array) -> void:
	for i in transforms.size():
		batch.set_instance_transform(i, transforms[i])
	batch.visible_instance_count = transforms.size()
