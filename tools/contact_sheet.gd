extends SceneTree
## Renders every model in the asset gallery onto one contact-sheet image (needs a window, not headless).
## Run:  tools\godot.cmd --path . --resolution 1280x720 -s res://tools/contact_sheet.gd -- --out=docs/contact_sheet.png

const ENTRY_DIR := "res://game/data/gallery/"
const TILE := 256
const COLS := 10

var out_path := "docs/contact_sheet.png"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	var entries: Array = []
	var files := DirAccess.get_files_at(ENTRY_DIR)
	files.sort()
	for f: String in files:
		if not f.ends_with(".tres"):
			continue
		var e: Resource = load(ENTRY_DIR + f)
		if String(e.get(&"scene_path")) != "":
			entries.append(e)
	print("models: %d" % entries.size())

	var vp := SubViewport.new()
	vp.size = Vector2i(TILE, TILE)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color(0.18, 0.18, 0.2)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(1, 1, 1)
	en.ambient_light_energy = 0.55
	env.environment = en
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.light_energy = 1.2
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 35.0
	vp.add_child(cam)

	var rows := ceili(entries.size() / float(COLS))
	var sheet := Image.create(COLS * TILE, rows * (TILE + 22), false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.1, 0.1, 0.11))
	var font := ThemeDB.fallback_font
	var labels: Array = []
	for i in entries.size():
		var e: Resource = entries[i]
		var ps := load(String(e.get(&"scene_path")))
		if ps == null:
			continue
		var inst := (ps as PackedScene).instantiate() as Node3D
		vp.add_child(inst)
		await process_frame
		var box := _aabb(inst)
		if box.size.length() <= 0.0:
			inst.queue_free()
			continue
		# normalise odd model units
		var s := 1.0 / maxf(box.get_longest_axis_size(), 0.0001)
		inst.scale = Vector3.ONE * s
		inst.position = -box.get_center() * s
		cam.position = Vector3(0.0, 0.35, 1.0).normalized() * 2.2
		cam.look_at(Vector3.ZERO)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var x := (i % COLS) * TILE
		var y := (i / COLS) * (TILE + 22)
		sheet.blit_rect(img, Rect2i(0, 0, TILE, TILE), Vector2i(x, y))
		labels.append([x, y + TILE, String(e.get(&"display_name"))])
		inst.queue_free()
	sheet.save_png(ProjectSettings.globalize_path("res://") + out_path)
	# labels as a separate text file (an Image cannot draw text without a renderer pass)
	var txt := FileAccess.open(ProjectSettings.globalize_path("res://") + out_path.get_basename() + ".txt", FileAccess.WRITE)
	for i in labels.size():
		txt.store_line("%d (row %d, col %d): %s" % [i + 1, i / COLS + 1, i % COLS + 1, labels[i][2]])
	print("saved %s" % out_path)
	quit()


func _aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
