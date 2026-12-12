extends "../olcum/temas.gd"
## Recorder for a simulated 60 Hz run. The real demo owns movement and posing.
const Probe = preload("poz.gd")
const Variant = preload("deney.gd")
const TRACKS := ["flat","up","down","cross"]
var d: Node3D
var output: FileAccess
var dest: String
var mode: String
var origin: Vector3
var normal: Vector3
var last: Vector3
var frame := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	dest = OS.get_environment("ADA_CAPTURE")
	mode = args[0] if args.size() else ""
	if "--adim03" not in args or mode not in ["base","frozen","unlock","plane","unframe","tempo","trial"] or dest.is_empty() or DirAccess.make_dir_recursive_absolute(dest)!=OK:
		push_error("Set ADA_CAPTURE and supply a test variant followed by --adim03")
		quit(1)
		return
	output = FileAccess.open(dest.path_join("run.csv"),FileAccess.WRITE)
	if output==null:
		quit(1)
		return
	var header := "track,target,tick,x,y,z,horizontal,actual,gap_mm,floor,slope,phase,support,hips,head,eye,step_length"
	for side in ["L","R"]:
		for name in ["knee","elbow","wrist_delta","heel_x","heel_z","heel_mm","fore_x","fore_z","fore_mm"]:
			header += ","+side+"_"+name
	output.store_line(header)
	d = DEMO.instantiate()
	d.actor.tool.free()
	d.actor.bundle.free()
	d.actor.free()
	d.actor = Probe.new()
	d.actor.mode = mode
	d.autonomous = false
	d.recording_seed = 191827
	RenderingServer.render_loop_enabled = false
	root.add_child(d)
	while not d.started: await physics_frame
	rig = d.actor.rig
	locate_markers()
	d.actor.walk = Variant.new()
	d.actor.walk.mode = mode
	d._toggle_view()
	if "--island" in args:
		await island(args)
	else:
		d.yaw = 0
		d.player.rotation.y = 0
		for track in TRACKS:
			await course(track)
	output.close()
	d.queue_free()
	await process_frame
	print(mode," OK ",frame," frames")
	quit()

func ramp(track: String) -> StaticBody3D:
	# Match island triangle collisions. Avoid oversized, single-face test floors.
	var grid := PackedVector3Array()
	for x in range(-6,6,2):
		for z in range(-50,50,2):
			var p := Vector3(x,0,z)
			var q := p+Vector3(2,0,2)
			grid.append_array(PackedVector3Array([p,p+Vector3.RIGHT*2,p+Vector3.BACK*2,q,q+Vector3.LEFT*2,q+Vector3.FORWARD*2]))
	var body := StaticBody3D.new()
	var surface := ConcavePolygonShape3D.new()
	surface.set_faces(grid)
	var collision := CollisionShape3D.new()
	collision.shape = surface
	body.add_child(collision)
	body.collision_layer = d.TERRAIN_LAYER
	body.collision_mask = 0
	d.add_child(body)
	body.position = Vector3(0,40,0)
	var angle := deg_to_rad(18)
	if track=="up": body.rotation.x = angle
	if track=="down": body.rotation.x = -angle
	if track=="cross": body.rotation.z = angle
	normal = body.global_basis.y
	origin = body.global_position
	d.actor.plane_normal = normal
	return body

func course(track: String) -> void:
	var body := ramp(track)
	for speed in [0.85,1.4,2.2,3.2,5.7]:
		d.player.global_position = body.to_global(Vector3(0.35,0,32))+Vector3.UP*0.08
		d.player.velocity = Vector3.ZERO
		last = d.player.global_position
		for t in 832:
			await physics_frame
			d.actor.frozen = mode=="frozen" and t>=35
			d.touch_controls.sprint_pressed = speed>3.2
			d.touch_controls.move_vector = Vector2.UP*speed/(d.run_speed if speed>3.2 else d.walk_speed) if t>=36 and t<730 else Vector2.ZERO
			await process_frame
			if t>=35: record(track,speed,t)
			last = d.player.global_position
	body.queue_free()
	await process_frame

func record(track: String, speed: float, t: int) -> void:
	var p: Vector3 = d.player.global_position
	var v := (p-last)*60.0
	var shape: CollisionShape3D = d.player.get_node("CollisionShape3D")
	var capsule := shape.shape as CapsuleShape3D
	var bottom := shape.global_position-Vector3.UP*(capsule.height/2-capsule.radius)
	var gap := ((bottom-origin).dot(normal)-capsule.radius)*1000.0
	if track=="island": gap = estimate_gap(bottom,capsule.radius)
	var floor_ok: bool = d.player.is_on_floor()
	var row := [track,speed,t,p.x,p.y,p.z,Vector2(v.x,v.z).length(),v.length(),gap,int(floor_ok),
		rad_to_deg(d.player.get_floor_angle()) if floor_ok else -1.0,d.actor.stride,d.actor.runner.support,
		joint("Hips").y,joint("Head").y,d.camera.global_position.y-p.y,d.actor.step_length]
	for side in SIDES:
		for names in [["UpLeg","Leg","Foot"],["Arm","ForeArm","Hand"]]:
			var mid := joint(side+names[1])
			row.append(rad_to_deg((mid-joint(side+names[0])).angle_to(joint(side+names[2])-mid)))
		row.append(angle_step(side+"Hand",true))
		for key in ["heel","fore"]:
			var point := marker(side+key)
			var dist := (point-origin).dot(normal)
			if track=="island":
				var ground: Dictionary = d._terrain_surface(Vector2(point.x,point.z))
				dist = (point-ground.position).dot(ground.normal)
			row.append_array([point.x,point.z,dist*1000])
	output.store_csv_line(PackedStringArray(row))

func estimate_gap(center: Vector3, radius: float) -> float:
	# Approximate nearest surface across a triangle boundary. Not a contact manifold.
	var p := center
	var best := INF
	for i in 3:
		var hit: Dictionary = d._terrain_surface(Vector2(p.x,p.z))
		assert(not hit.is_empty())
		best = minf(best,center.distance_to(hit.position)-radius)
		p = center-hit.normal*radius
	return best*1000.0

class RestoreHead extends Node:
	var rig: Skeleton3D
	func _physics_process(_delta: float) -> void:
		rig.set_bone_pose_scale(rig.find_bone("Head"),Vector3.ONE)

func island(args: PackedStringArray) -> void:
	assert(mode!="plane")
	var pitch := 0.0
	var film := "--film" in args or "--quick" in args
	if film: assert(DisplayServer.get_name()!="headless")
	if "--side" in args or "--front" in args:
		d.get_node("Hud").visible = false
		var head := RestoreHead.new()
		head.rig = rig
		head.process_physics_priority = 10
		d.add_child(head)
	last = d.player.global_position
	for t in 390:
		await physics_frame
		if t==6: d.apply_camera_drag(Vector2(-0.88/0.0048,0))
		d.actor.frozen = mode=="frozen" and t>=29
		d.touch_controls.move_vector = Vector2.UP if t>=48 and t<300 else Vector2.ZERO
		d.touch_controls.sprint_pressed = t>=160 and t<284
		var down := smoothstep(192,239,t)*(1.0-smoothstep(267,329,t))
		d.apply_camera_drag(Vector2(0,1.18*(down-pitch)/0.0045))
		pitch = down
		await process_frame
		if t>=30:
			record("island",5.7 if d.touch_controls.sprint_pressed else (3.2 if d.touch_controls.move_vector!=Vector2.ZERO else 0.0),t)
			if film and t%2==0:
				if "--quick" not in args or t in [42,84,94,104,114,124,154,180,192,202,212,222,232,240,252,262,274,296,310,332]:
					capture(args,t)
		last = d.player.global_position

func capture(args: PackedStringArray, t: int) -> void:
	var camera: Camera3D = d.camera
	var orig := camera.global_transform
	var fov := camera.fov
	if "--side" in args or "--front" in args:
		# Photograph exactly the same first-person pose from outside.
		var aim: Vector3 = d.player.global_position+Vector3.UP*0.9
		var offset := Vector3(1.58,0.76,0.40) if "--side" in args else Vector3(0.6,1.1,3.0)
		camera.global_position = aim+d.actor.global_basis*offset
		camera.look_at(aim)
		camera.fov = 64 if "--side" in args else 41
	if "--62" in args: camera.fov = 62
	if "--74" in args: camera.fov = 74
	camera.force_update_transform()
	RenderingServer.force_draw(false,1.0/60)
	var image := root.get_texture().get_image()
	var number := t if "--quick" in args else frame
	if image.save_jpg(dest.path_join("%04d.jpg"%number),0.96)!=OK:
		push_error("Could not save film frame")
		quit(1)
	frame += 1
	camera.global_transform = orig
	camera.fov = fov
