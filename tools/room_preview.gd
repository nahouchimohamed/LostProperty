extends SceneTree
## Screenshots a room-sized glTF from the inside, and lists its top-level parts with sizes.
## Usage: godot --path . -s res://tools/room_preview.gd -- res://path/scene.gltf out_prefix

func _initialize() -> void:
	_run.call_deferred()


func _aabb(n: Node, xf: Transform3D, acc: Array) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var b: AABB = t * (n as MeshInstance3D).mesh.get_aabb()
		if acc.is_empty():
			acc.append(b)
		else:
			acc[0] = (acc[0] as AABB).merge(b)
	for c: Node in n.get_children():
		_aabb(c, t, acc)


func _list(n: Node, xf: Transform3D, depth: int) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if depth >= 1 and n is MeshInstance3D:
		var acc: Array = []
		_aabb(n, xf, acc)
		if not acc.is_empty():
			var b: AABB = acc[0]
			print("PART %-40s size %.2f x %.2f x %.2f at (%.2f, %.2f, %.2f)" % [n.name, b.size.x, b.size.y, b.size.z, b.position.x, b.position.y, b.position.z])
	for c: Node in n.get_children():
		_list(c, t, depth + 1)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var inst := (load(args[0]) as PackedScene).instantiate() as Node3D
	root.add_child(inst)
	_list(inst, Transform3D.IDENTITY, 0)
	var acc: Array = []
	_aabb(inst, Transform3D.IDENTITY, acc)
	var b: AABB = acc[0]
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.2, 0.25)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = e
	root.add_child(we)
	var l := OmniLight3D.new()
	l.position = b.get_center() + Vector3(0, 0.8, 0)
	l.omni_range = 12.0
	root.add_child(l)
	var cam := Camera3D.new()
	cam.fov = 80
	cam.near = 0.02
	root.add_child(cam)
	cam.current = true
	var c := b.get_center()
	var y := b.position.y + 1.45
	var zs := [b.position.z + 0.4, c.z, b.end.z - 0.4]
	var i := 0
	for z: float in zs:
		for target_z: float in [b.end.z + 5.0, b.position.z - 5.0]:
			cam.position = Vector3(c.x, y, z)
			cam.look_at(Vector3(c.x, y - 0.3, target_z))
			for k in 6:
				await process_frame
			root.get_viewport().get_texture().get_image().save_png(
				ProjectSettings.globalize_path("res://") + "%s_%d.png" % [args[1], i])
			i += 1
	quit()
