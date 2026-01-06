extends SceneTree
## Loads every glTF under the given folders, prints its real-world size (metres) and
## saves one screenshot per model. Needs a real window (do not use --headless).
## Usage: godot --path . -s res://tools/model_preview.gd -- --out=screenshots/tmp/models res://game/assets/sketchfab

var _out_dir := "screenshots/tmp/models"
var _roots: PackedStringArray = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out_dir = a.trim_prefix("--out=")
		else:
			_roots.append(a)
	_run.call_deferred()


func _find_gltf(dir_path: String, found: PackedStringArray) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f: String in d.get_files():
		if f.ends_with(".gltf") or f.ends_with(".glb"):
			found.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		_find_gltf(dir_path.path_join(sub), found)


func _mesh_aabb(n: Node, xf: Transform3D, acc: Array) -> void:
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
		_mesh_aabb(c, t, acc)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(_out_dir))
	var files: PackedStringArray = []
	for r: String in _roots:
		_find_gltf(r, files)
	files.sort()

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.35, 0.37, 0.4)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.8)
	e.ambient_light_energy = 0.6
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true

	for f: String in files:
		var ps := load(f) as PackedScene
		if ps == null:
			print("MODEL ", f, " | FAILED TO LOAD")
			continue
		var inst := ps.instantiate() as Node3D
		root.add_child(inst)
		var acc: Array = []
		_mesh_aabb(inst, Transform3D.IDENTITY, acc)
		if acc.is_empty():
			print("MODEL ", f, " | NO MESH")
			inst.queue_free()
			continue
		var b: AABB = acc[0]
		print("MODEL %s | size m: %.2f x %.2f x %.2f | min y %.2f" % [f, b.size.x, b.size.y, b.size.z, b.position.y])
		var c := b.get_center()
		var radius := maxf(b.size.length() * 0.5, 0.05)
		var dist := radius / tan(deg_to_rad(cam.fov * 0.5)) * 1.1
		cam.position = c + Vector3(0.75, 0.45, 1.0).normalized() * dist
		cam.near = maxf(dist * 0.01, 0.01)
		cam.far = dist * 10.0
		cam.look_at(c)
		for i in 6:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		var name := f.get_base_dir().get_file()
		img.save_png(ProjectSettings.globalize_path("res://").path_join(_out_dir).path_join(name + ".png"))
		inst.queue_free()
		await process_frame
	quit()
