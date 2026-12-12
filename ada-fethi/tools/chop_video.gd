extends SceneTree
## Capture the actual island demo at fixed 60 Hz, skipping draws between requested frames.
## CHOP_OUT=/tmp/frames godot --fixed-fps 60 --disable-vsync -s tools/chop_video.gd -- --full
const Demo := preload("res://maps/kirilmis_burun/demo.tscn")
const STILLS := [127,249,267,276,282,289,377,573,620,714,915,1100,2778,4370,6034,6110]
func _initialize(): run.call_deferred()

func run():
	var out := OS.get_environment("CHOP_OUT")
	if out.is_empty():
		push_error("Set CHOP_OUT")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var d = Demo.instantiate()
	d.recording_seed = 191827
	RenderingServer.render_loop_enabled = false
	root.add_child(d)
	var first := "--first" in OS.get_cmdline_user_args()
	var full := "--full" in OS.get_cmdline_user_args()
	d.get_node("Hud").visible = "--hud" in OS.get_cmdline_user_args()
	d.chop_audio.process_mode = Node.PROCESS_MODE_DISABLED
	var count := 0
	for i in 6450:
		await physics_frame
		if i==10 and first: d._toggle_view()
		if full:
			if first and i<222: continue
			if first and i>420: break
			if i%2!=0: continue
			if not ((i>=180 and i<=420) or (i>=552 and i<=744) or (i>=870 and i<966) or (i>=1050 and i<=1128) or (i>=2750 and i<=2796) or (i>=4340 and i<=4386) or (i>=5988 and i<=6126)): continue
		elif i not in STILLS: continue
		await process_frame
		RenderingServer.force_draw(false,1.0/60)
		var image := root.get_texture().get_image()
		var label := str(count if full else i).pad_zeros(4)
		image.save_jpg(out+"/"+label+".jpg",0.96)
		if count%12==0: print(i," ",d.brain.NAMES[d.brain.state]," ",d.strikes," ",d.brain.camp.completed)
		count += 1
	d.chop_audio.stop()
	d.queue_free()
	await process_frame
	await process_frame
	quit()
