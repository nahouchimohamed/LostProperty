extends Node
## Development launch options (autoload "DevLaunch"). Pass after `--` on the command line:
##   --dev-scene=res://path/scene.tscn   load this scene instead of the main scene
##   --dev-marker=Name                   put the player at the Marker3D with this name
##   --dev-pitch=-10                     look up/down (degrees) after placing
##   --dev-flags=a,b,c                   story flags to set (forwarded via the "dev_flags" signal)
##   --dev-shot=path.png                 save a screenshot after --dev-wait frames
##   --dev-wait=30                       frames to wait before the screenshot (default 30)
##   --dev-quit                          quit after the screenshot
## Several shots in one run:  --dev-shots=Marker1:pitch:file1.png;Marker2:pitch:file2.png

signal dev_flags(flags: PackedStringArray)

var args: Dictionary = {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--dev-"):
			var kv := a.substr(6).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.is_empty():
		return
	_run.call_deferred()


func _run() -> void:
	if args.has("scene"):
		var err := get_tree().change_scene_to_file(args["scene"])
		if err != OK:
			push_error("DevLaunch: cannot load scene %s (%s)" % [args["scene"], error_string(err)])
			get_tree().quit(1)
			return
		await get_tree().scene_changed
	await get_tree().process_frame
	if args.has("flags"):
		var flags := PackedStringArray(String(args["flags"]).split(",", false))
		if dev_flags.get_connections().is_empty():
			# no level-specific handler: just set the flags
			for f: String in flags:
				Story.set_flag(StringName(f), true)
		else:
			dev_flags.emit(flags)
	var wait := int(args.get("wait", "30"))

	if args.has("shots"):
		for spec: String in String(args["shots"]).split(";", false):
			var p := spec.split(":")
			place_player(p[0], float(p[1]) if p.size() > 1 else 0.0)
			await _frames(wait)
			save_screenshot(p[2] if p.size() > 2 else "user://shot_%s.png" % p[0])
	else:
		if args.has("marker"):
			place_player(args["marker"], float(args.get("pitch", "0")))
		if args.has("shot"):
			await _frames(wait)
			save_screenshot(args["shot"])
	if args.has("quit"):
		get_tree().quit(0)


func place_player(marker_name: String, pitch_deg: float = 0.0) -> bool:
	var scene := get_tree().current_scene
	var marker := scene.find_child(marker_name, true, false) as Node3D
	var player := get_tree().get_first_node_in_group(&"player")
	if marker == null or player == null:
		push_error("DevLaunch: marker '%s' or player not found" % marker_name)
		return false
	if args.has("shot") or args.has("shots"):
		player.set(&"controls_enabled", false)  # stray mouse motion would tilt the camera
	player.call(&"teleport_to", marker.global_transform)
	player.call(&"set_pitch_deg", pitch_deg)
	return true


func save_screenshot(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var abs_path := path if path.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(path)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err := img.save_png(abs_path)
	if err != OK:
		push_error("DevLaunch: screenshot failed %s" % error_string(err))
	else:
		print("DevLaunch: saved ", abs_path)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
