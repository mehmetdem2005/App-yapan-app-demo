extends CanvasLayer

const SAVE := "user://graphics.cfg"
var cfg := ConfigFile.new()
var panel: PanelContainer
var fps_label: Label
var menu_button: Button
var status: Label
var old_mouse := Input.MOUSE_MODE_VISIBLE
var elapsed := 0.0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	cfg.load(SAVE)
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
	panel.offset_top = -270
	panel.offset_bottom = 270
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
	_choice(box, "MSAA", "msaa", ["Kapalı", "2x", "4x", "8x"], 0)
	_choice(box, "Gölge", "shadow", ["Kapalı", "Düşük · 512", "Orta · 1024", "Yüksek · 2048", "Ultra · 4096"], 0)
	_choice(box, "FPS sınırı", "fps", ["30", "60", "90", "Sınırsız"], 1)
	_choice(box, "3D çözünürlük", "scale", ["%60", "%75", "%85", "%100"], 0)
	var renderer := Label.new()
	renderer.text = "Renderer: " + RenderingServer.get_current_rendering_method()
	box.add_child(renderer)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.text = "Renderer başlangıçta belirlenir. Android için ayrı APK gerekir."
	box.add_child(status)
	var resume := Button.new()
	resume.text = "Oyuna dön"
	resume.custom_minimum_size.y = 48
	box.add_child(resume)
	resume.pressed.connect(_toggle)
	panel.hide()
	_apply()
	if "--graphics-preview" in OS.get_cmdline_user_args():
		await get_tree().create_timer(0.8).timeout
		_toggle()

func _choice(box: VBoxContainer, title: String, key: String, values: Array, fallback: int) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(180, 44)
	row.add_child(opt)
	for value in values:
		opt.add_item(value)
	var device := RenderingServer.get_rendering_device()
	if key == "msaa" and device != null:
		for i in range(1, values.size()):
			if not device.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM, RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT) or not device.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_D32_SFLOAT, RenderingDevice.TEXTURE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT):
				opt.set_item_disabled(i, true)
				opt.set_item_text(i, values[i] + " · Desteklenmiyor")
	if key == "shadow":
		var max_size := 0
		if device != null:
			max_size = device.limit_get(RenderingDevice.LIMIT_MAX_TEXTURE_SIZE_2D)
		if max_size > 0:
			for i in range(1, values.size()):
				if [512, 512, 1024, 2048, 4096][i] > max_size:
					opt.set_item_disabled(i, true)
					opt.set_item_text(i, values[i] + " · Desteklenmiyor")
	var selected := clampi(int(cfg.get_value("graphics", key, fallback)), 0, values.size()-1)
	while selected > 0 and opt.is_item_disabled(selected):
		selected -= 1
	cfg.set_value("graphics", key, selected)
	opt.select(selected)
	opt.item_selected.connect(func(index: int):
		cfg.set_value("graphics", key, index)
		cfg.save(SAVE)
		_apply()
	)

func _apply() -> void:
	var vp := get_viewport()
	vp.msaa_3d = clampi(int(cfg.get_value("graphics", "msaa", 0)), 0, 3)
	Engine.max_fps = [30, 60, 90, 0][clampi(int(cfg.get_value("graphics", "fps", 1)), 0, 3)]
	vp.scaling_3d_scale = [0.6, 0.75, 0.85, 1.0][clampi(int(cfg.get_value("graphics", "scale", 0)), 0, 3)]
	var shadow := clampi(int(cfg.get_value("graphics", "shadow", 0)), 0, 4)
	RenderingServer.directional_shadow_atlas_set_size([512, 512, 1024, 2048, 4096][shadow], true)
	var scene := get_tree().current_scene
	if scene != null:
		var sun := scene.get_node_or_null("IslandView/Sun") as DirectionalLight3D
		if sun != null:
			sun.shadow_enabled = shadow != 0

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
