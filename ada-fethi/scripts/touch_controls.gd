extends Control

signal camera_dragged(delta: Vector2)

var move_vector := Vector2.ZERO
var sprint_pressed := false
var demo: Node
var joy_touch := -1
var look_touch := -1
var run_touch := -1
var joy_center := Vector2.ZERO
var joy_knob := Vector2.ZERO
var run_center := Vector2.ZERO
var hit_center := Vector2.ZERO
var tree_health := 0
var tree_max_health := 0
var _show_hint := true


func initialize(owner_demo: Node) -> void:
	demo = owner_demo
	queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	joy_center = Vector2(104, size.y - 122)
	if joy_touch == -1:
		joy_knob = joy_center
	run_center = Vector2(size.x - 108, size.y - 126)
	hit_center = run_center - Vector2(0, 108)
	if demo!=null and demo.started and demo.autonomous:
		var b = demo.brain
		_draw_pill(Vector2(22,20),Vector2(273,67),Color("142623eb"))
		draw_string(ThemeDB.fallback_font,Vector2(48,46),"ADA FETHİ    /    GÖZLEM",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("eec58f"))
		draw_string(ThemeDB.fallback_font,Vector2(48,71),b.NAMES[b.state],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
		_draw_pill(Vector2(22,size.y-70),Vector2(322,44),Color("142623dc"))
		draw_string(ThemeDB.fallback_font,Vector2(44,size.y-42),"Odun  %d    ·    Barınak  %d / 4" % [b.wood,b.camp.completed],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
		for i in 4:
			draw_rect(Rect2(249+i*17,size.y-53,12,11),Color("eec58f") if i<b.camp.completed else Color("67746a"))
		_draw_focus(size*0.5)
		_observer_buttons(size)
		return
	_observer_buttons(size)
	if _show_hint:
		_draw_pill(Vector2(20, 18), Vector2(274, 52), Color(0.055,0.09,0.075,0.83))
		var keys := "Sol çubukla hareket et" if OS.has_feature("mobile") else "WASD / SHIFT  •  SPACE: VUR"
		draw_string(ThemeDB.fallback_font, Vector2(36, 39), keys, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.94,0.91,0.78))
		draw_string(ThemeDB.fallback_font, Vector2(36, 58), "Sağ tarafı sürükle: kamerayı çevir", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75,0.81,0.72))
	_draw_joystick(joy_center, joy_knob, joy_touch >= 0)
	_draw_action_button(run_center, "KOŞ", sprint_pressed)
	_draw_action_button(hit_center, "VUR", tree_health > 0)
	var aim := size * 0.5
	_draw_focus(aim)
	if tree_health > 0:
		_draw_pill(aim + Vector2(-66, 13), Vector2(132, 25), Color(0.055, 0.09, 0.075, 0.83))
		draw_string(ThemeDB.fallback_font, aim + Vector2(-66, 30), "Karaçam %d / %d" % [tree_health, tree_max_health],
			HORIZONTAL_ALIGNMENT_CENTER, 132, 13, Color(0.96, 0.94, 0.82))


func _draw_focus(center: Vector2) -> void:
	var active: bool = tree_health>0 and demo!=null and not demo.autonomous
	var ink := Color("142421cf")
	var tint := Color("ffd28b") if active else Color("fff6ddce")
	draw_circle(center,3.1,ink)
	draw_circle(center,1.7,tint)
	for i in 4:
		var angle := i*PI/2.0
		var span := 0.51 if active else 0.26
		var radius := 9.0 if active else 7.5
		draw_arc(center,radius,angle-span,angle+span,12,ink,3.4,true)
		draw_arc(center,radius,angle-span,angle+span,12,tint,1.55,true)


func _motion_rect(size: Vector2) -> Rect2:
	var offset := 570 if demo.autonomous else 432
	if size.x-offset < 310:
		return Rect2(size.x-156,84,131,46)
	return Rect2(size.x-offset,20,131,46)


func _observer_buttons(size: Vector2) -> void:
	if demo==null: return
	if OS.has_feature("mobile"):
		var rect := _motion_rect(size)
		var active: bool = demo.actor.walk!=null
		var title := "Hareket 03" if demo.actor.runner else "Hareket 02"
		if demo.actor.steps: title = "Hareket 05"
		if not active: title = "Hareket 01"
		_draw_pill(rect.position,rect.size,Color("185849ed") if active else Color("142623dc"))
		draw_string(ThemeDB.fallback_font,rect.position+Vector2(0,29),title,HORIZONTAL_ALIGNMENT_CENTER,131,15,Color.WHITE)
	var titles := ["V   Kamera","P   Manuel" if demo.autonomous else "P   Gözlem"]
	if demo.autonomous: titles.append("T    ×1" if Engine.time_scale==1.0 else "T    ×0.5")
	if OS.has_feature("mobile"):
		titles[0] = "Kamera"
		titles[1] = "Manuel" if demo.autonomous else "Gözlem"
	for i in titles.size():
		var x := size.x-156-i*138
		_draw_pill(Vector2(x,20),Vector2(131,46),Color("142623dc"))
		draw_string(ThemeDB.fallback_font,Vector2(x,49),titles[i],HORIZONTAL_ALIGNMENT_CENTER,131,15,Color.WHITE)


func _draw_joystick(center: Vector2, knob: Vector2, active: bool) -> void:
	draw_circle(center, 70, Color(0.025, 0.06, 0.055, 0.26))
	draw_arc(center, 66, 0, TAU, 64, Color(0.90,0.88,0.76,0.63), 2.2, true)
	draw_circle(center, 43, Color(0.72,0.79,0.68,0.15))
	draw_circle(knob, 28, Color(0.91,0.85,0.67,0.82 if active else 0.52))
	draw_string(ThemeDB.fallback_font, center + Vector2(-21, 93), "HAREKET", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.94,0.92,0.8,0.85))


func _draw_action_button(center: Vector2, label: String, active: bool) -> void:
	draw_circle(center, 48, Color(0.05,0.07,0.06,0.35))
	draw_arc(center, 46, 0, TAU, 56, Color(0.91,0.87,0.75,0.62), 2.2, true)
	draw_circle(center, 34, Color(0.72,0.49,0.26,0.86 if active else 0.62))
	draw_string(ThemeDB.fallback_font, center + Vector2(-34, 5), label, HORIZONTAL_ALIGNMENT_CENTER, 68, 14, Color(1,0.96,0.85))


func show_tree_health(health: int, max_health: int) -> void:
	if tree_health != health or tree_max_health != max_health:
		tree_health = health
		tree_max_health = max_health
		queue_redraw()


func _draw_pill(position: Vector2, size: Vector2, color: Color) -> void:
	draw_rect(Rect2(position + Vector2(16, 0), Vector2(size.x - 32, size.y)), color, true)
	draw_circle(position + Vector2(16, size.y * 0.5), size.y * 0.5, color)
	draw_circle(position + Vector2(size.x - 16, size.y * 0.5), size.y * 0.5, color)


func reset_touches() -> void:
	joy_touch = -1
	run_touch = -1
	look_touch = -1
	move_vector = Vector2.ZERO
	sprint_pressed = false
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset_touches()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
		return
	var size := get_viewport_rect().size
	if demo==null: return
	if OS.has_feature("mobile") and event is InputEventScreenTouch and event.pressed and _motion_rect(size).has_point(event.position):
		demo._toggle_motion_sample()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):
		if event.pressed:
			for i in (3 if demo.autonomous else 2):
				var button := Rect2(size.x-156-i*138,20,131,46)
				if not button.has_point(event.position):
					continue
				match i:
					0: demo._toggle_view()
					1: demo._toggle_observer()
					2: demo._toggle_slow()
				get_viewport().set_input_as_handled()
				return
	if demo.autonomous:
		if event is InputEventScreenDrag: demo.apply_camera_drag(event.relative)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(hit_center) < 51:
				if demo != null:
					demo.request_tree_hit()
				get_viewport().set_input_as_handled()
			elif event.position.distance_to(run_center) < 57:
				run_touch = event.index
				sprint_pressed = true
			elif event.position.x < size.x * 0.43 and event.position.y > size.y * 0.52 and joy_touch == -1:
				joy_touch = event.index
				joy_center = event.position
				joy_knob = joy_center
				_update_joystick(event.position)
			elif event.position.x >= size.x * 0.43 and look_touch == -1:
				look_touch = event.index
		else:
			if event.index == joy_touch:
				joy_touch = -1; move_vector = Vector2.ZERO; joy_center = Vector2(104,size.y-122); joy_knob = joy_center
			if event.index == run_touch:
				run_touch = -1; sprint_pressed = false
			if event.index == look_touch:
				look_touch = -1
			queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == joy_touch:
			_update_joystick(event.position)
		elif event.index == look_touch:
			if demo != null: demo.apply_camera_drag(event.relative)
	elif event is InputEventMouseMotion and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and demo != null:
			demo.apply_camera_drag(event.relative)


func _update_joystick(position: Vector2) -> void:
	var offset := position - joy_center
	if offset.length() > 62:
		offset = offset.normalized() * 62
	joy_knob = joy_center + offset
	move_vector = offset / 62.0
	queue_redraw()
