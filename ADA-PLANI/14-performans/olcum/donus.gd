extends SceneTree
## Independent fixed camera to inspect one manual test turn. Reuses measured
## ground points only if the replay matches the recorded body and gait.
const INPUTS = preload("giris.gd")
const DEMO = preload("res://maps/kirilmis_burun/demo.tscn")
const FIRST := 147
const LAST := 218
const START := 166
const STOP := 204
var camera := Camera3D.new()
var overlay := Control.new()
var points := PackedVector2Array()
var first_point: Vector3
var tick := 0
var peak := 0.0
var heel: Vector2

func _initialize() -> void:
	film.call_deferred()

func film() -> void:
	var out := OS.get_environment("ADA_CAPTURE")
	var file := FileAccess.open(OS.get_environment("ADA_TRACE"),FileAccess.READ)
	if not file or out.is_empty() or DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error("ADA_TRACE must point to the manual trace. Set ADA_CAPTURE for output.")
		quit(1)
		return
	var fields := file.get_csv_line()
	var samples := {}
	while file.get_position()<file.get_length():
		var row := file.get_csv_line()
		if row.size()!=fields.size() or row[fields.find("side")]!="Left": continue
		var pose := {}
		for i in fields.size(): pose[fields[i]] = row[i].to_float()
		samples[int(pose.tick)] = pose
	file.close()
	var demo = DEMO.instantiate()
	demo.autonomous = false
	demo.recording_seed = 191827
	RenderingServer.render_loop_enabled = false
	root.add_child(demo)
	demo.get_node("Hud").visible = false
	root.add_child(camera)
	camera.fov = 43
	camera.make_current()
	root.add_child(overlay)
	overlay.draw.connect(draw_legend)
	for i in LAST+1:
		tick = i
		await physics_frame
		if not demo.started: continue
		INPUTS.apply(demo,tick)
		await process_frame
		if tick < FIRST: continue
		var r: Dictionary = samples[tick]
		var anchor: Dictionary = samples[158]
		var center := Vector3(anchor.x,anchor.y,anchor.z)
		var pos := Vector3(r.x,r.y,r.z)
		if pos.distance_to(demo.player.global_position) > 0.0001 or absf(demo.actor.stride-r.stride)>0.0001 or absf(angle_difference(demo.actor.global_rotation.y,r.yaw)) > 0.0001:
			push_error("Replay mismatch at tick "+str(tick))
			quit(1)
			return
		camera.global_position = center + Vector3(-0.14,1.03,1.46)
		camera.look_at(center + Vector3(-0.24,0.33,0))
		var point := Vector3(r.heel_x,r.heel_y,r.heel_z)
		heel = camera.unproject_position(point)
		if tick >= START and tick <= STOP:
			if tick == START: first_point = point
			points.append(heel)
			var delta := point-first_point
			peak = maxf(peak,Vector2(delta.x,delta.z).length()*100)
		overlay.queue_redraw()
		RenderingServer.force_draw(false,1.0/60)
		var image := root.get_texture().get_image()
		if image.save_jpg(out.path_join("%04d.jpg" % (tick-FIRST)),0.97)!=OK:
			quit(1)
			return
	print("Peak (cm) ",peak)
	quit()

func label(pos: Vector2, value: String, size: int, color: Color) -> void:
	overlay.draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw_legend() -> void:
	var mint := Color("71f6c0")
	var dim := Color("bccbd1")
	var ink := Color("0b1922ee")
	overlay.draw_rect(Rect2(34,35,405,188),ink)
	overlay.draw_rect(Rect2(34,35,5,188),mint)
	label(Vector2(61,74),"KIRILMIŞ BURUN    /    0,25×",21,mint)
	label(Vector2(61,110),"Sol topuk  ·  en uzak konum",23,Color.WHITE)
	label(Vector2(61,167),("%.1f cm" % peak).replace(".",","),46,Color.WHITE)
	var state := "Dönüşe hazırlık" if tick<START else ("Basış" if tick<=STOP else "Basış sonu")
	label(Vector2(61,201),"%s   /   adım %d" % [state,tick],19,dim)
	if points.size() > 1:
		overlay.draw_polyline(points,ink,9.0,true)
		overlay.draw_polyline(points,mint,4.5,true)
	if not points.is_empty():
		overlay.draw_circle(points[0],10.0,ink)
		overlay.draw_circle(points[0],6.0,Color.WHITE)
	overlay.draw_circle(heel,10.0,ink)
	overlay.draw_circle(heel,6.0,mint)
