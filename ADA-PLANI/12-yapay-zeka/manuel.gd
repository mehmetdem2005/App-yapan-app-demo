extends SceneTree

var failures := 0

func check(condition: bool, label: String) -> void:
	print(label, " ", condition)
	if not condition:
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)

func drag(index: int, point: Vector2, delta: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	event.relative = delta
	root.push_input(event, true)

func tap(point: Vector2) -> void:
	touch(3,point,true)
	touch(3,point,false)

func run() -> void:
	RenderingServer.render_loop_enabled = false
	var d = preload("res://maps/kirilmis_burun/demo.tscn").instantiate()
	d.recording_seed = 191827
	root.add_child(d)
	while not d.started:
		await physics_frame
	await process_frame
	RenderingServer.force_draw(false,1.0/60)
	var size := root.get_visible_rect().size
	var controls = d.touch_controls
	var start: Vector3 = d.player.global_position
	for i in 600:
		await physics_frame
	var diff: Vector3 = d.player.global_position - start
	print("10 sn yatay kayma (m) ",Vector2(diff.x,diff.z).length())
	check(not d.autonomous and not d.observed and d.brain.camp == null and d.strikes == 0,"Yapay zekâ kapalı")
	check(Vector2(diff.x,diff.z).length() < 0.01,"Bekleme")
	var mode_button: Vector2 = controls.toolbar_rect(1).get_center()
	tap(mode_button+Vector2.DOWN*40)
	check(not d.autonomous,"Gözlem dışı dokunma")
	tap(controls.toolbar_rect(0).get_center())
	check(d.first_person and not d.autonomous,"Kamera")
	if OS.has_feature("mobile"):
		tap(controls.toolbar_rect(2).get_center())
		check(d.actor.walk != null,"Hareket seçimi")
		tap(controls.toolbar_rect(2).get_center())
		check(d.actor.walk == null,"Hareket geri dönüş")
	var initial_yaw: float = d.yaw
	touch(2,size*0.6,true)
	drag(2,size*0.6+Vector2(33,0),Vector2(33,0))
	touch(2,size*0.6,false)
	check(absf(d.yaw-initial_yaw) > 0.1,"Sağ sürükleme")
	var joy := Vector2(104,size.y-122)
	touch(0,joy,true)
	drag(0,joy-Vector2(0,62),Vector2(0,-62))
	for i in 30:
		await physics_frame
	check(d.player.global_position.distance_to(start)>0.6,"Sol çubuk")
	touch(1,Vector2(size.x-108,size.y-126),true)
	for i in 15:
		await physics_frame
	check(controls.sprint_pressed and d.player.velocity.length()>3.3,"Koş")
	touch(0,joy,false)
	touch(1,Vector2(size.x-108,size.y-126),false)
	for i in 36:
		await physics_frame
	check(controls.move_vector == Vector2.ZERO and not controls.sprint_pressed and d.player.velocity.length()<0.2,"Durma")
	touch(0,joy,true)
	drag(0,joy-Vector2(0,62),Vector2(0,-62))
	touch(1,Vector2(size.x-108,size.y-126),true)
	controls.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(controls.move_vector == Vector2.ZERO and not controls.sprint_pressed and controls.joy_touch == -1,"Odak kaybı")
	touch(0,joy,true)
	drag(0,joy-Vector2(0,62),Vector2(0,-62))
	tap(mode_button)
	check(d.autonomous and d.observed,"Gözlem açma")
	tap(mode_button)
	check(not d.autonomous and controls.move_vector == Vector2.ZERO and controls.joy_touch == -1,"Yeniden manuel")
	print("Hata ",failures)
	quit(1 if failures else 0)
