extends Node3D

const Direct = preload("res://moduller/04-hareket/dogrudan.gd")
const Eye = preload("res://moduller/08-goz-kamerasi/goz.gd")
const Follow = preload("res://moduller/09-takip-kamerasi/omuz.gd")
const Woodcutter := preload("res://scripts/woodcutter.gd")
const Pine := preload("res://assets/karacam/devrilebilir_cam.gd")
const PineForest := preload("res://scripts/pine_forest.gd")
const TERRAIN_LAYER := 2
const TREE_REACH := 3.3
const TREE_DAMAGE := 25.0
const Brain := preload("res://scripts/observer_brain.gd")
const STANDOFF := 1.18
@export var autonomous := true
var brain := Brain.new()
var observed := false
var follow_angle := 0.0
var shoulder_view := Follow.new()
var orbit := 0.0
var zoom := 0.0
var last_take := -1
var contact_error := 0.0
var strikes := 0
var recording_seed := 0
var started := false
const START := Vector2(-58, -28)
var forest_polygon := PackedVector2Array([
	Vector2(-89, -9), Vector2(-73, -33), Vector2(-39, -48), Vector2(-16, -39),
	Vector2(-12, -19), Vector2(-27, -3), Vector2(-62, 0)
])

@export var nature_seed: int = 18271
@export var extra_groves := false
@export var walk_speed := 3.2
@export var run_speed := 5.7
@onready var player: Direct = $Player
@onready var camera_pivot: Node3D = $Player/CameraPivot
@onready var camera: Camera3D = $Player/CameraPivot/Camera3D
@onready var visual: Node3D = $Player/Visual
@onready var touch_controls: Control = $Hud/TouchControls

var camera_pitch := -0.20
var yaw := 0.0
var actor := Woodcutter.new()
var chop_audio := AudioStreamPlayer3D.new()
var chop_tree: Pine
var chop_time := -1.0
var approach_left := 0.0
var first_person := false
var _tree_hit_requested := false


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
	await get_tree().physics_frame
	await get_tree().physics_frame
	var spawn := _terrain_surface(START)
	if spawn.is_empty() or spawn.position.y < 1.0:
		push_error("Oyuncu için kara üzerinde başlangıç bulunamadı.")
		return
	player.position = spawn.position
	player.ground_normal = spawn.normal
	camera_pivot.rotation.x = camera_pitch
	_add_player_model()
	_add_trees()
	if $IslandView.terrain_paint != null:
		var grass_field := preload("res://scripts/grass_field.gd").new()
		grass_field.name = "GrassField"
		$IslandView.add_child(grass_field)
		grass_field.initialize($IslandView.terrain_paint,$IslandView.paint_bounds,player,camera)
	player.rotation.y = yaw
	visual.rotation.y = PI
	if touch_controls.has_method("initialize"):
		touch_controls.initialize(self)
	var atmosphere: Environment = $IslandView/Environment.environment
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	atmosphere.tonemap_exposure = 0.94
	atmosphere.fog_enabled = true
	atmosphere.fog_density = 0.0019
	atmosphere.fog_light_color = Color("a8ced2")
	$IslandView/Sun.light_energy = 1.12
	$IslandView/Sun.shadow_enabled = false
	follow_angle = yaw
	if OS.has_feature("android") or "--manual" in OS.get_cmdline_user_args():
		autonomous = false
	if autonomous: _start_brain()
	started = true
	set_physics_process(true)


func _add_player_model() -> void:
	visual.add_child(actor)
	chop_audio.stream = preload("res://assets/characters/chop.wav")
	chop_audio.position = Vector3(0,1.2,0.9)
	actor.add_child(chop_audio)


func _add_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 191827
	var transforms: Array[Transform3D] = []
	var tries := 0
	var target := 124 if extra_groves else 34
	while transforms.size() < target and tries < 1800:
		tries += 1
		var p := Vector2(rng.randf_range(-91.0, -11.0), rng.randf_range(-50.0, 2.0))
		var count := transforms.size()
		if count >= 66:
			# Leave the crest and landing clear between the eastern groves.
			var center := Vector2(12,-25) if (count % 2 == 0) else Vector2(76,-9)
			var span := Vector2(24,21) if (count % 2 == 0) else Vector2(23,24)
			p = center + Vector2.RIGHT.rotated(rng.randf()*TAU)*sqrt(rng.randf())*span
		elif not Geometry2D.is_point_in_polygon(p, forest_polygon):
			continue
		if p.distance_squared_to(START) < 42.25:
			continue
		var surface := _terrain_surface(p)
		if surface.is_empty():
			continue
		var root: Vector3 = surface.position
		if root.y < 1.8 or root.y > 21.0 or surface.normal.y < 0.72:
			continue
		if count >= 34 and (surface.normal.y < 0.91 or root.y < 2.6):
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


func _terrain_surface(p: Vector2) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(
		Vector3(p.x, 60.0, p.y), Vector3(p.x, -20.0, p.y), TERRAIN_LAYER
	)
	return get_world_3d().direct_space_state.intersect_ray(ray)


func _start_brain() -> void:
	if not observed:
		brain.start(self,recording_seed)
		observed = true
	else:
		brain._enter(Brain.Mode.CHOOSE)
	brain.facing = -player.global_basis.z


func begin_chop(tree: Pine) -> void:
	if tree == null or chop_tree!=null or not player.is_on_floor(): return
	chop_tree = tree
	approach_left = 2.1


func _chop(delta: float,moving: bool) -> Vector3:
	var offset := chop_tree.global_position-player.global_position
	offset.y = 0.0
	var gap := offset.length()-STANDOFF
	var heading := atan2(offset.x,offset.z)-player.rotation.y
	if chop_time<0:
		approach_left -= delta
		if moving or approach_left<=0 or chop_tree.state!=Pine.State.STANDING:
			chop_tree = null
			return Vector3.ZERO
		visual.rotation.y = rotate_toward(visual.rotation.y,heading,delta*7)
		if absf(gap)>0.016 or absf(angle_difference(visual.rotation.y,heading))>0.014 or not player.is_on_floor():
			return offset.normalized()*clampf(gap/delta,-2.1,2.1)
		visual.rotation.y = heading
		actor.take = (last_take+1)%4
		if last_take==3 and autonomous: actor.take = brain.rng.randi_range(0,2)
		last_take = actor.take
		chop_time = 0.0
		chop_audio.pitch_scale = Woodcutter.RATES[actor.take]
		if DisplayServer.get_name()!="headless": chop_audio.play()
	var angle: float = Woodcutter.CUT_ANGLES[actor.take]
	var point := chop_tree.bark_point(player.global_position,angle)
	actor.contact = actor.to_local(point)
	var before := chop_time
	chop_time += delta*Woodcutter.RATES[actor.take]
	if before<Woodcutter.CONTACT and chop_time>=Woodcutter.CONTACT:
		# Evaluate the actual event frame even when rendering at low frame rates.
		actor.pose(Woodcutter.CONTACT)
		contact_error = (actor.tool.global_transform*Woodcutter.EDGE).distance_to(point)
		if contact_error<0.015 and absf(gap)<0.065 and actor.grip_error<0.035 and chop_tree.hit(TREE_DAMAGE,player.global_position):
			chop_tree.scar(player.global_position,angle)
			actor.impact()
			strikes += 1
	if chop_time>=Woodcutter.LENGTH:
		chop_time = -1.0
		chop_tree = null
		if first_person and not autonomous:
			camera.position = Vector3(0,0.11,-0.08)
			camera.rotation = Vector3(-0.08,0,0)
	return Vector3.ZERO


func _physics_process(delta: float) -> void:
	var moving: Vector2 = touch_controls.move_vector
	var keyboard := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var keys := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if keys.length_squared()>0: keyboard = keys.normalized()
	if keyboard.length()>0.05: moving = keyboard
	var local := Vector3(moving.x,0,moving.y)
	var speed := run_speed if Input.is_key_pressed(KEY_SHIFT) or touch_controls.sprint_pressed else walk_speed
	var target := player.global_basis*local*speed
	var tree: Pine
	if autonomous:
		target = brain.tick(delta)
		moving = Vector2.ZERO
		if brain.facing.length_squared()>0.1:
			yaw = rotate_toward(yaw,atan2(-brain.facing.x,-brain.facing.z),delta*4.4)
			player.rotation.y = yaw
			visual.rotation.y = PI
	else:
		tree = _aimed_tree()
		if _tree_hit_requested: begin_chop(tree)
	_tree_hit_requested = false
	if not is_instance_valid(chop_tree):
		chop_tree = null
		chop_time = -1.0
	if chop_tree!=null:
		tree = chop_tree
		target = _chop(delta,moving.length()>0.1)
	elif not autonomous:
		var heading := PI if local.length()<0.1 or first_person else atan2(local.x,local.z)
		visual.rotation.y = rotate_toward(visual.rotation.y,heading,delta*8)
	var previous := player.position
	player.advance(target,delta,$IslandView/PineForest)
	var distance := Vector2(player.position.x-previous.x,player.position.z-previous.z).length()
	actor.braced = chop_tree!=null or (autonomous and brain.state==Brain.Mode.HARVEST)
	if actor.walk:
		actor.walk.first_person = first_person
		var travel := actor.global_basis.inverse()*(player.position-previous)
		var slope := player.get_floor_angle() if player.is_on_floor() else 0.0
		actor.walk.ground_motion(travel,slope,delta)
		if actor.runner:
			actor.runner.anticipating = tree!=null and not autonomous and actor.pace<1.0 and moving.length()<0.1
			actor.runner.planned_approach = autonomous and brain.state==Brain.Mode.HARVEST
		var down := smoothstep(0.32,1.30,-camera_pitch) if first_person and not autonomous and chop_tree==null else 0.0
		actor.walk.look_down = lerpf(actor.walk.look_down,down,1.0-exp(-delta*18.0))
	actor.ground_up = (actor.global_basis.inverse()*player.ground_normal).normalized()
	actor.pose(maxf(0,chop_time),distance/delta,delta)
	_update_view(delta)
	if autonomous: touch_controls.queue_redraw()
	touch_controls.show_tree_health(ceili(tree.health) if tree else 0,ceili(tree.max_health) if tree else 0)


func _update_view(delta: float) -> void:
	var head := actor.rig.find_bone("Head")
	if first_person:
		actor.rig.set_bone_pose_scale(head,Vector3.ONE*0.001)
	if not autonomous and not (first_person and chop_time>=0):
		if not first_person:
			shoulder_view.follow(camera_pivot,camera,TERRAIN_LAYER|Pine.COLLISION_LAYER,delta,actor.runner != null)
		var tilt := -0.178 if actor.runner and not first_person else -0.08
		camera.rotation.x = tilt * (1.0-smoothstep(0.35,1.45,absf(camera_pitch)))
		if first_person and not actor.walk:
			var down := smoothstep(0.38,1.32,-camera_pitch)
			camera.position = Vector3(0,0.11,-0.08)
			if down > 0.0:
				var front := Eye.unobstructed(actor,Vector3(0,1.64,0.25),TERRAIN_LAYER|Pine.COLLISION_LAYER)
				camera.global_position = camera.global_position.lerp(front,down)
		if first_person and actor.walk:
			# Keep manual pitch/yaw under joystick or mouse control.
			var head_point := actor.rig.get_bone_global_pose(head).origin
			var local_eye := Eye.manual_eye(head_point,actor.walk.weight,actor.walk.look_down)
			camera.global_position = Eye.unobstructed(actor,local_eye,TERRAIN_LAYER|Pine.COLLISION_LAYER)
			camera.near = lerpf(0.15,0.055,actor.walk.look_down)
		return
	var cutting := (autonomous and brain.state==Brain.Mode.HARVEST) or chop_time>=0
	var concentration := smoothstep(0.47,0.84,chop_time)*(1-smoothstep(1.0,1.57,chop_time))
	if first_person:
		var eye := actor.rig.get_bone_global_pose(head).origin
		var origin := eye+Vector3(0,0.075,0.085)
		if actor.walk:
			origin = Eye.eye(eye,actor.walk.weight)
		camera.global_position = actor.to_global(origin)
		var focus := Vector3(-0.06,1.24,1.6)
		if actor.walk:
			focus.x = 0.0
			focus.y -= 0.06+0.254*actor.load_weight
		if cutting:
			focus = Vector3(-0.13,0.93+0.42*smoothstep(0.0,0.45,chop_time),1.29).lerp(actor.contact,concentration)
		elif brain.state==Brain.Mode.ASSEMBLE or brain.state==Brain.Mode.PICKUP:
			focus.y = 0.55
		camera.look_at(actor.to_global(focus))
		return
	follow_angle = lerp_angle(follow_angle,yaw,minf(1,delta*4))
	var close := cutting and is_instance_valid(brain.target) and brain.target.state==Pine.State.STANDING
	zoom = move_toward(zoom,1.0 if close else 0.0,delta*1.15)
	var basis_view := Basis(Vector3.UP,follow_angle+orbit+zoom*(1.20+0.63*smoothstep(0.7,5.1,brain.clock)))
	var look := player.global_position+Vector3.UP*lerpf(1.17,1.01,zoom)-player.global_basis.z*lerpf(0.85,0.46,zoom)
	# Leave the centre of the frame clear while following the character.
	look += basis_view.x*0.62*(1.0-zoom)
	if actor.walk:
		look = Follow.target(look,zoom)
	var desired := look+basis_view*Vector3(0,lerpf(1.85,0.50,zoom),lerpf(4.41,3.26,zoom))
	if actor.walk:
		desired = Follow.position(desired,basis_view,zoom)
	var ray := PhysicsRayQueryParameters3D.create(look,desired,TERRAIN_LAYER|Pine.COLLISION_LAYER)
	var obstruction := get_world_3d().direct_space_state.intersect_ray(ray)
	if not obstruction.is_empty():
		desired = obstruction.position+desired.direction_to(look)*0.20
	camera.global_position = desired
	camera.fov = lerpf(Follow.WALK_FOV if actor.walk else 56,46,zoom)
	camera.look_at(look)


func _toggle_observer() -> void:
	if not started or chop_tree!=null: return
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	touch_controls.reset_touches()
	autonomous = not autonomous
	if autonomous:
		_start_brain()
	else:
		actor.work = 0
		actor.carrying = false
		actor.building = false
		camera.rotation = Vector3(-0.08,0,0)
		camera.position = Vector3(0,0.11,-0.08) if first_person else Vector3(1.05,0.55,4.8)
		camera.fov = (Eye.VERTICAL_FOV if actor.walk else 80) if first_person else 66
	touch_controls.queue_redraw()


func _toggle_slow() -> void:
	Engine.time_scale = 0.5 if Engine.time_scale==1.0 else 1.0
	AudioServer.playback_speed_scale = Engine.time_scale


# Observation build only. A sample remains opt-in and is never saved.
func _toggle_motion_sample() -> void:
	if not started or chop_tree!=null or actor.work>0.0:
		return
	actor.foot_contacts.clear()
	if actor.walk:
		actor.walk = null
		if not first_person and not autonomous:
			camera.position = Vector3(1.05,0.55,4.8)
			camera.rotation.x = -0.08
			camera.fov = 66
		camera_pivot.rotation.x = camera_pitch
		if first_person:
			camera.position = Vector3(0,0.11,-0.08)
			camera.rotation = Vector3(-0.08,0,0)
			camera.near = 0.15
			camera.fov = 80
	else:
		actor.walk = Woodcutter.Step05.new()
		if first_person: camera.fov = Eye.VERTICAL_FOV
		actor.walk.first_person = first_person
		actor.walk.relaxed = 0.0 if actor.carrying else 1.0
	touch_controls.queue_redraw()


func _toggle_view() -> void:
	first_person = not first_person
	if actor.walk:
		actor.walk.first_person = first_person
		if not actor.runner: actor.walk.relaxed = 0.0
		if not first_person:
			if not actor.runner: actor.walk.look_down = 0.0
			camera_pivot.rotation.x = camera_pitch
	camera.position = Vector3(0,0.11,-0.08) if first_person else Vector3(1.05,0.55,4.8)
	camera.near = 0.15 if first_person else 0.05
	camera.fov = (Eye.VERTICAL_FOV if actor.walk else 80) if first_person else 66
	if actor.runner and not autonomous:
		camera.rotation = Vector3(-0.08,0,0)


func apply_camera_drag(delta: Vector2) -> void:
	if autonomous:
		orbit -= delta.x*0.006
		return
	if chop_tree != null:
		return
	yaw -= delta.x * 0.0048
	camera_pitch = clampf(camera_pitch - delta.y * 0.0045,-deg_to_rad(89.0),deg_to_rad(89.0))
	player.rotation.y = yaw
	camera_pivot.rotation.x = camera_pitch


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode==KEY_M and event.pressed and not event.echo:
		_toggle_motion_sample()
	elif event is InputEventKey and event.keycode==KEY_T and event.pressed and not event.echo and autonomous:
		_toggle_slow()
	elif event is InputEventKey and event.keycode==KEY_P and event.pressed and not event.echo:
		_toggle_observer()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.keycode == KEY_V and event.pressed and not event.echo:
		_toggle_view()
	elif event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and not event.echo:
		request_tree_hit()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		apply_camera_drag(event.relative)
