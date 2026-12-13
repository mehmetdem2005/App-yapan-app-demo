extends CanvasLayer

var panel: PanelContainer
var fps_label: Label
var menu_button: Button
var old_mouse := Input.MOUSE_MODE_VISIBLE
var elapsed := 0.0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_button = Button.new()
	menu_button.text = "☰ Menü"
	root.add_child(menu_button)
	menu_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	menu_button.offset_left = -75
	menu_button.offset_right = 75
	menu_button.offset_top = -60
	menu_button.offset_bottom = -12
	menu_button.pressed.connect(_toggle)
	fps_label = Label.new()
	root.add_child(fps_label)
	fps_label.position = Vector2(16, 12)
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.add_theme_font_size_override("font_size", 18)
	fps_label.add_theme_color_override("font_color", Color.WHITE)
	fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
	fps_label.add_theme_constant_override("outline_size", 5)
	fps_label.text = "FPS: --"
	panel = PanelContainer.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -240
	panel.offset_right = 240
	panel.offset_top = -100
	panel.offset_bottom = 100
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	var heading := Label.new()
	heading.text = "ADA FETHİ  /  Grafik ayarları"
	heading.add_theme_font_size_override("font_size", 24)
	box.add_child(heading)
	var info := Label.new()
	info.text = "Performans modu · 60 FPS hedefi"
	box.add_child(info)
	var resume := Button.new()
	resume.text = "Oyuna dön"
	resume.custom_minimum_size.y = 48
	box.add_child(resume)
	resume.pressed.connect(_toggle)
	panel.hide()
	_apply()
	_apply.call_deferred()
	if "--graphics-preview" in OS.get_cmdline_user_args():
		await get_tree().create_timer(0.8).timeout
		_toggle()

func _apply() -> void:
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	Engine.max_fps = 60
	vp.scaling_3d_scale = 0.6
	var scene := get_tree().current_scene
	if scene != null:
		for light in scene.find_children("*", "Light3D", true, false):
			light.shadow_enabled = false

func _process(delta: float) -> void:
	if not is_instance_valid(fps_label):
		return
	elapsed += delta
	if elapsed >= 0.5:
		elapsed = 0.0
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

func _toggle() -> void:
	if panel.visible:
		panel.hide()
		get_tree().paused = false
		Input.mouse_mode = old_mouse
	else:
		old_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var scene := get_tree().current_scene
		if scene != null:
			var touch := scene.get_node_or_null("Hud/TouchControls")
			if touch != null and touch.has_method("reset_touches"):
				touch.reset_touches()
		get_tree().paused = true
		panel.show()
		_apply()

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(panel) and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle()
		get_viewport().set_input_as_handled()
