extends SceneTree
## Builds game/levels/gallery/asset_gallery.tscn and one gallery entry (.tres) per asset, read
## from docs/ASSETS.md (so the gallery always matches the register). Run:
##   tools\godot.cmd --headless --path . -s res://tools/build_gallery.gd

const OUT := "res://game/levels/gallery/asset_gallery.tscn"
const DATA := "res://game/data/gallery/"
const MAX_SOUNDS_PER_PACK := 8

## Models whose files are not in metres, or that are whole rooms (shown smaller).
const SCALE := {
	"sketchfab/not_too_modern_fridge": 0.0055, "sketchfab/rice_cooker": 0.08, "sketchfab/japanese_futonbed": 0.0027,
	"sketchfab/washing_machine_top_load": 0.6, "sketchfab/room_apartment_furniture": 0.22, "sketchfab/room_simple_apartment": 0.22,
	"sketchfab/apartment_exterior": 0.12, "sketchfab/kitchen_houseapartment": 0.5, "sketchfab/room_toilet": 0.6,
}

var lvl: Node3D


func _initialize() -> void:
	_build.call_deferred()


func _rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var f := FileAccess.open("res://docs/ASSETS.md", FileAccess.READ)
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if not line.begins_with("| `"):
			continue
		var cols := line.trim_prefix("|").trim_suffix("|").split("|")
		if cols.size() < 8:
			continue
		out.append({"folder": cols[0].strip_edges().replace("`", ""), "pack": cols[1].strip_edges(), "author": cols[2].strip_edges(),
			"licence": cols[5].strip_edges(), "ai": cols[7].strip_edges()})
	return out


func _files(dir: String, exts: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f: String in d.get_files():
		if f.get_extension().to_lower() in exts:
			out.append(dir + "/" + f)
	for sub: String in d.get_directories():
		out.append_array(_files(dir + "/" + sub, exts))
	return out


func _short(s: String, n: int) -> String:
	return s if s.length() <= n else s.substr(0, n - 1) + "…"


func _build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DATA))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://game/levels/gallery"))
	var entry_script: GDScript = load("res://addons/jhorror_core/debug/gallery_entry.gd")
	var entries: Array = []
	var n := 0
	for r: Dictionary in _rows():
		var folder: String = r["folder"]
		var base := "res://game/assets/" + folder
		var models := _files(base, PackedStringArray(["gltf", "glb"]))
		var sounds := _files(base, PackedStringArray(["wav", "ogg", "mp3"]))
		var ai := "AI: " + _short(String(r["ai"]), 110)
		for m: String in models:
			var e: Resource = entry_script.new()
			e.set("display_name", String(r["pack"]))
			e.set("author", _short(String(r["author"]), 60))
			e.set("licence", String(r["licence"]))
			e.set("ai_evidence", ai)
			e.set("scene_path", m)
			e.set("scale", float(SCALE.get(folder, 1.0)))
			if SCALE.has(folder) and float(SCALE[folder]) < 0.3:
				e.set("display_name", String(r["pack"]) + "  (shown small)")
			n += 1
			ResourceSaver.save(e, DATA + "entry_%03d.tres" % n)
			entries.append(load(DATA + "entry_%03d.tres" % n))
		var count := 0
		for s: String in sounds:
			if count >= MAX_SOUNDS_PER_PACK or s.get_file().begins_with("Preview"):
				break
			var e: Resource = entry_script.new()
			e.set("display_name", "%s: %s" % [_short(String(r["pack"]), 28), _short(s.get_file().get_basename(), 34)])
			e.set("author", _short(String(r["author"]), 60))
			e.set("licence", String(r["licence"]))
			e.set("ai_evidence", ai)
			e.set("sound", load(s))
			n += 1
			ResourceSaver.save(e, DATA + "entry_%03d.tres" % n)
			entries.append(load(DATA + "entry_%03d.tres" % n))
			count += 1

	lvl = Node3D.new()
	lvl.name = "AssetGallery"
	get_root().add_child(lvl)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.16, 0.17)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.82)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	_add(lvl, we, "WorldEnvironment")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	_add(lvl, sun, "Light")
	# floor (room shell)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 3
	var rows := ceili(entries.size() / 6.0)
	var size := Vector3(6 * 2.6 + 6.0, 0.2, rows * 2.6 * 1.4 + 6.0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.name = "Shape"
	floor_body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.32, 0.32, 0.33)
	mi.material_override = fm
	mi.name = "Mesh"
	floor_body.add_child(mi)
	floor_body.position = Vector3(6 * 2.6 * 0.5 - 1.3, -0.1, -size.z * 0.5 + 3.0)
	_add(lvl, floor_body, "Floor")
	var player := (load("res://addons/jhorror_core/player/fp_player.tscn") as PackedScene).instantiate() as Node3D
	player.position = Vector3(6.5, 0.0, 3.0)
	_add(lvl, player, "Player")
	var filter := CanvasLayer.new()
	_add(lvl, filter, "RetroFilter")
	var ui_font: Font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")

	get_root().remove_child(lvl)
	filter.set_script(load("res://addons/jhorror_core/visuals/retro_filter.gd"))
	var presets: Array[Resource] = []
	for p: String in ["clean", "retro", "heavy_vhs"]:
		presets.append(load("res://game/data/part1/retro_%s.tres" % p))
	var typed: Array = filter.get("presets")
	typed.assign(presets)
	filter.set("presets", typed)
	lvl.set_script(load("res://addons/jhorror_core/debug/asset_gallery.gd"))
	var et: Array = lvl.get("entries")
	et.assign(entries)
	lvl.set("entries", et)
	lvl.set("label_font", ui_font)
	lvl.set("ui_font", ui_font)
	lvl.set("return_scene", "res://game/levels/apartment/apartment.tscn")
	lvl.set("filter_path", NodePath("RetroFilter"))
	var ps := PackedScene.new()
	ps.pack(lvl)
	print("saved ", OUT, " err=", ResourceSaver.save(ps, OUT), " entries=", entries.size())
	lvl.free()
	quit()


func _add(parent: Node, n: Node, nm: String) -> void:
	n.name = nm
	parent.add_child(n)
	n.owner = lvl
	if n.scene_file_path != "":
		return
	for c: Node in n.get_children():
		c.owner = lvl
