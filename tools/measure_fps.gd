extends SceneTree
## Measures the frame rate in the apartment (needs a real window; VSync is turned off).
## Run:  tools\godot.cmd --path . --resolution 1920x1080 -s res://tools/measure_fps.gd
## Prints average and worst frame rate at several viewpoints, for High and Low quality.

const MARKERS := ["Shot_Main", "Shot_Counter", "Shot_Basin", "Shot_Laundry", "Shot_TV", "Shot_Genkan"]
const SECONDS := 4.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	change_scene_to_file("res://game/levels/apartment/apartment.tscn")
	for i in 3:
		await process_frame
	var lvl := current_scene
	var story := root.get_node("Story")
	for f: String in ["woke", "alarm_off", "has_phone", "light_main", "light_on_once", "light_kitchen", "light_wash", "light_genkan"]:
		story.call("set_flag", StringName(f), true)
	if lvl.has_method(&"_skip_to_awake"):
		lvl.call(&"_skip_to_awake")
	var player: Node3D = get_first_node_in_group(&"player")
	var settings := root.get_node("Settings")
	print("GPU: %s | %s | window %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), root.get_window().size])
	for q in [1, 0]:
		settings.call("set_value", &"quality", q)
		await create_timer(0.5).timeout
		var all_avg := 0.0
		var worst := 1e9
		var n := 0
		for m: String in MARKERS:
			var mk := lvl.find_child(m, true, false) as Node3D
			if mk == null:
				continue
			player.global_position = mk.global_position
			player.rotation.y = mk.global_rotation.y
			await create_timer(0.6).timeout
			var frames := 0
			var slowest := 0.0
			var t0 := Time.get_ticks_usec()
			var last := t0
			while Time.get_ticks_usec() - t0 < int(SECONDS * 1e6):
				await process_frame
				var now := Time.get_ticks_usec()
				slowest = maxf(slowest, (now - last) / 1e6)
				last = now
				frames += 1
			var avg := frames / ((Time.get_ticks_usec() - t0) / 1e6)
			print("  %s %-14s avg %6.1f fps, slowest frame %5.1f ms" % ["High" if q == 1 else "Low ", m, avg, slowest * 1000.0])
			all_avg += avg
			worst = minf(worst, avg)
			n += 1
		print("%s quality: average %.0f fps, lowest viewpoint %.0f fps" % ["High" if q == 1 else "Low", all_avg / maxf(n, 1), worst])
	quit()
