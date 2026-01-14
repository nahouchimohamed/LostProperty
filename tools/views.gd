extends SceneTree
## Renders views of a scene or model from given eye positions. Needs a window.
## godot --path . -s res://tools/views.gd -- <scene> <out_prefix> "x,y,z,yaw,pitch" ...
## yaw 0 looks toward -Z, 90 toward -X.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var inst := (load(args[0]) as PackedScene).instantiate()
	root.add_child(inst)
	if not (inst is Node3D and inst.find_children("*", "WorldEnvironment", true, false).size() > 0):
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.3, 0.3, 0.35)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color.WHITE
		e.ambient_light_energy = 0.25
		e.ssao_enabled = true
		var we := WorldEnvironment.new()
		we.environment = e
		root.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 75
	cam.near = 0.03
	root.add_child(cam)
	cam.current = true
	var lamp := OmniLight3D.new()
	lamp.omni_range = 9.0
	lamp.light_energy = 1.4
	lamp.shadow_enabled = true
	lamp.position = Vector3(0.25, 0.3, 0.2)
	cam.add_child(lamp)
	for i in range(2, args.size()):
		var v := args[i].split(",")
		cam.position = Vector3(float(v[0]), float(v[1]), float(v[2]))
		cam.rotation_degrees = Vector3(float(v[4]) if v.size() > 4 else 0.0, float(v[3]), 0)
		for k in 8:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png(
			ProjectSettings.globalize_path("res://") + "%s_%d.png" % [args[1], i - 2])
	quit()
