extends Node3D

const PLAYER_SCENE := preload("res://assets/third_party/KayKit-Rogue.glb")
const TREE_SCENE := preload("res://assets/aleppo_pine.glb")
const HEIGHT_TEXTURE := preload("res://maps/kirilmis_burun/height.png")
var forest_polygon := PackedVector2Array([
	Vector2(-89, -9), Vector2(-73, -33), Vector2(-39, -48), Vector2(-16, -39),
	Vector2(-12, -19), Vector2(-27, -3), Vector2(-62, 0)
])

@export var walk_speed := 3.2
@export var run_speed := 5.7
@export var acceleration := 15.0
@onready var player: CharacterBody3D = $Player
@onready var camera_pivot: Node3D = $Player/CameraPivot
@onready var visual: Node3D = $Player/Visual
@onready var touch_controls: Control = $Hud/TouchControls

var camera_pitch := -0.20
var yaw := 0.0
var player_animation: AnimationPlayer
var active_animation := ""
var idle_animation := ""
var walk_animation := ""
var run_animation := ""
var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var height_image: Image


func _ready() -> void:
	var island_camera := get_node_or_null("IslandView/Camera") as Camera3D
	if island_camera != null:
		island_camera.current = false
	var ground := _find_mesh(get_node("IslandView/Island"))
	if ground != null:
		ground.create_trimesh_collision()
	height_image = HEIGHT_TEXTURE.get_image()
	_add_player_model()
	_add_trees()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.65
	$Player/CollisionShape3D.shape = shape
	var start := Vector2(-58, -28)
	player.position = Vector3(start.x, _height_at(start) + 0.10, start.y)
	player.floor_snap_length = 0.35
	yaw = 0.0
	player.rotation.y = yaw
	visual.rotation.y = PI
	if touch_controls.has_method("initialize"):
		touch_controls.initialize(self)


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
	var tree_root := TREE_SCENE.instantiate()
	var tree_mesh := _find_mesh(tree_root)
	if tree_mesh == null or tree_mesh.mesh == null:
		push_warning("Prosedürel çam modeli içinde mesh bulunamadı.")
		tree_root.queue_free()
		return
	var image := height_image
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = tree_mesh.mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 191827
	var transforms: Array[Transform3D] = []
	var tries := 0
	while transforms.size() < 34 and tries < 1800:
		tries += 1
		var p := Vector2(rng.randf_range(-91.0, -11.0), rng.randf_range(-50.0, 2.0))
		if not Geometry2D.is_point_in_polygon(p, forest_polygon):
			continue
		var h := _height_at(p, image)
		if h < 1.8 or h > 21.0:
			continue
		var scale := rng.randf_range(0.82, 1.12)
		# The Blender-generated tree mesh is Z-up; this basis turns it into Godot Y-up
		# while keeping all instances in one batched MultiMesh draw.
		var upright := Basis(Vector3.RIGHT, PI * 0.5)
		var rotation := Basis(Vector3.UP, rng.randf_range(0, TAU)) * upright
		transforms.append(Transform3D(rotation.scaled(Vector3.ONE * scale), Vector3(p.x, h, p.y)))
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	var forest := MultiMeshInstance3D.new()
	forest.name = "AleppoPineForest"
	forest.multimesh = multimesh
	forest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	get_node("IslandView").add_child(forest)
	tree_root.queue_free()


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


func _height_at(p: Vector2, source: Image = null) -> float:
	var image := source
	if image == null:
		image = height_image
	if image == null:
		return 0.0
	var x := clampi(roundi(p.x + 138.0), 0, image.get_width() - 1)
	var z := clampi(roundi(p.y + 103.0), 0, image.get_height() - 1)
	return image.get_pixel(x, z).r * 41.0 - 9.0


func _process(delta: float) -> void:
	camera_pivot.global_position = camera_pivot.global_position.lerp(player.global_position + Vector3.UP * 1.55, minf(delta * 9.0, 1.0))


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
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		apply_camera_drag(event.relative)
