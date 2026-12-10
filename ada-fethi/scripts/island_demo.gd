extends Node3D

const PLAYER_SCENE := preload("res://assets/third_party/KayKit-Rogue.glb")
const Pine := preload("res://assets/karacam/devrilebilir_cam.gd")
const PineForest := preload("res://scripts/pine_forest.gd")
const TERRAIN_LAYER := 2
const TREE_REACH := 3.3
const TREE_DAMAGE := 25.0
const START := Vector2(-58, -28)
var forest_polygon := PackedVector2Array([
	Vector2(-89, -9), Vector2(-73, -33), Vector2(-39, -48), Vector2(-16, -39),
	Vector2(-12, -19), Vector2(-27, -3), Vector2(-62, 0)
])

@export var walk_speed := 3.2
@export var run_speed := 5.7
@export var acceleration := 15.0
@onready var player: CharacterBody3D = $Player
@onready var camera_pivot: Node3D = $Player/CameraPivot
@onready var camera: Camera3D = $Player/CameraPivot/Camera3D
@onready var visual: Node3D = $Player/Visual
@onready var touch_controls: Control = $Hud/TouchControls

var camera_pitch := -0.20
var yaw := 0.0
var player_animation: AnimationPlayer
var active_animation := ""
var idle_animation := ""
var walk_animation := ""
var run_animation := ""
var _tree_hit_requested := false
var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))


func _ready() -> void:
	set_physics_process(false)
	camera.make_current()
	var ground := _find_mesh(get_node("IslandView/Island"))
	if ground == null:
		push_error("Ada zemini bulunamadı.")
		return
	ground.create_trimesh_collision()
	for child in ground.get_children():
		if child is StaticBody3D:
			child.collision_layer = TERRAIN_LAYER
			child.collision_mask = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.65
	$Player/CollisionShape3D.shape = capsule
	player.collision_mask |= TERRAIN_LAYER | Pine.COLLISION_LAYER
	await get_tree().physics_frame
	await get_tree().physics_frame
	var spawn := _terrain_surface(START)
	if spawn.is_empty() or spawn.position.y < 1.0:
		push_error("Oyuncu için kara üzerinde başlangıç bulunamadı.")
		return
	player.position = spawn.position + Vector3.UP * 0.08
	camera_pivot.rotation.x = camera_pitch
	_add_player_model()
	_add_trees()
	var grass_field := preload("res://scripts/grass_field.gd").new()
	grass_field.name = "GrassField"
	get_node("IslandView").add_child(grass_field)
	grass_field.initialize(get_node("IslandView").terrain_paint, get_node("IslandView").paint_bounds, player, camera)
	player.floor_snap_length = 0.35
	player.rotation.y = yaw
	visual.rotation.y = PI
	if touch_controls.has_method("initialize"):
		touch_controls.initialize(self)
	set_physics_process(true)


func _add_player_model() -> void:
	var instance := PLAYER_SCENE.instantiate()
	instance.name = "KayKitRogue"
	instance.scale = Vector3.ONE
	visual.add_child(instance)
	player_animation = _find_animation_player(instance)
	if player_animation != null:
		idle_animation = _find_clip(["Idle", "Unarmed_Idle"])
		walk_animation = _find_clip(["Walking_A", "Walking_B", "Walking_C"])
		run_animation = _find_clip(["Running_A", "Running_B"])
		if idle_animation.is_empty() or walk_animation.is_empty() or run_animation.is_empty():
			push_warning("KayKit modelinde Idle/Walk/Run kliplerinden biri bulunamadı.")
		else:
			_set_animation(idle_animation)


func _add_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 191827
	var transforms: Array[Transform3D] = []
	var tries := 0
	while transforms.size() < 34 and tries < 1800:
		tries += 1
		var p := Vector2(rng.randf_range(-91.0, -11.0), rng.randf_range(-50.0, 2.0))
		if p.distance_squared_to(START) < 42.25 or not Geometry2D.is_point_in_polygon(p, forest_polygon):
			continue
		var surface := _terrain_surface(p)
		if surface.is_empty():
			continue
		var root: Vector3 = surface.position
		if root.y < 1.8 or root.y > 21.0 or surface.normal.y < 0.72:
			continue
		if transforms.any(func(tree: Transform3D) -> bool: return tree.origin.distance_squared_to(root) < 13.0):
			continue
		var scale := rng.randf_range(0.74, 1.01)
		var rotation := Basis(Vector3.UP, rng.randf_range(0, TAU))
		transforms.append(Transform3D(rotation.scaled(Vector3.ONE * scale), root - Vector3.UP * 0.04))
	var nearest := INF
	for placement in transforms:
		var direction := Vector2(placement.origin.x, placement.origin.z) - START
		if direction.length_squared() < nearest:
			nearest = direction.length_squared()
			yaw = atan2(-direction.x, -direction.y)

	var forest := PineForest.new()
	forest.name = "PineForest"
	get_node("IslandView").add_child(forest)
	forest.initialize(transforms, player, camera)


func request_tree_hit() -> void:
	_tree_hit_requested = true


func _aimed_tree() -> Pine:
	var from := camera.global_position
	var reach := from.distance_to(player.global_position) + TREE_REACH
	var query := PhysicsRayQueryParameters3D.create(
		from, from - camera.global_basis.z * reach, TERRAIN_LAYER | Pine.COLLISION_LAYER
	)
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty() or (player.global_position + Vector3.UP).distance_squared_to(result.position) > TREE_REACH * TREE_REACH:
		return null
	var tree := result.collider.owner as Pine
	return tree if tree != null and tree.state == Pine.State.STANDING else null


func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var result := _find_mesh(child)
		if result != null:
			return result
	return null


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var result := _find_animation_player(child)
		if result != null:
			return result
	return null


func _terrain_surface(p: Vector2) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(
		Vector3(p.x, 60.0, p.y), Vector3(p.x, -20.0, p.y), TERRAIN_LAYER
	)
	return get_world_3d().direct_space_state.intersect_ray(ray)


func _physics_process(delta: float) -> void:
	var moving := Vector2.ZERO
	var joystick: Vector2 = touch_controls.get("move_vector")
	moving = joystick
	var keyboard := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	)
	if keyboard.length() > 1.0:
		keyboard = keyboard.normalized()
	if keyboard.length() > 0.05:
		moving = keyboard
	var local := Vector3(moving.x, 0, moving.y)
	var direction := (player.global_basis * local).normalized()
	var wants_run := Input.is_key_pressed(KEY_SHIFT) or bool(touch_controls.get("sprint_pressed"))
	var top_speed := run_speed if wants_run else walk_speed
	var target := direction * top_speed * minf(moving.length(), 1.0)
	player.velocity.x = move_toward(player.velocity.x, target.x, acceleration * delta)
	player.velocity.z = move_toward(player.velocity.z, target.z, acceleration * delta)
	if not player.is_on_floor():
		player.velocity.y -= gravity * delta
	else:
		player.velocity.y = -0.1
	player.move_and_slide()
	var tree := _aimed_tree()
	if _tree_hit_requested:
		_tree_hit_requested = false
		if tree != null:
			tree.hit(TREE_DAMAGE, player.global_position)
	touch_controls.show_tree_health(ceili(tree.health) if tree != null else 0,
		ceili(tree.max_health) if tree != null else 0)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_set_animation(run_animation if speed > walk_speed + 0.6 else walk_animation if speed > 0.25 else idle_animation)
	if speed > 0.25:
		visual.rotation.y = lerp_angle(visual.rotation.y, player.rotation.y + PI, minf(delta * 9.0, 1.0))


func _set_animation(name: String) -> void:
	if player_animation == null or active_animation == name or not player_animation.has_animation(name):
		return
	active_animation = name
	player_animation.play(name, 0.14)


func _find_clip(candidates: Array[String]) -> String:
	if player_animation == null:
		return ""
	for clip in candidates:
		if player_animation.has_animation(clip):
			return clip
	return ""


func apply_camera_drag(delta: Vector2) -> void:
	yaw -= delta.x * 0.0048
	camera_pitch = clampf(camera_pitch - delta.y * 0.0045, -0.68, 0.10)
	player.rotation.y = yaw
	camera_pivot.rotation.x = camera_pitch


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and not event.echo:
		request_tree_hit()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		apply_camera_drag(event.relative)
