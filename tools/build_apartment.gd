extends SceneTree
## Builds game/levels/apartment/apartment.tscn around the sourced apartment model
## (yuuuusukeeee "Room apartment furniture", CC BY). Run:
##   tools\godot.cmd --headless --path . -s res://tools/build_apartment.gd
## The result is a normal scene: open it in the editor and change anything by hand afterwards.
## Re-running overwrites the scene (and its .tres data files) from this script.
##
## What this does to the model (editable-children overrides, the model file is untouched):
##  - assigns our shared materials (texture density and palette are unified)
##  - turns the bed 90 degrees and moves the TV rack 20 cm, to free the end wall
##  - turns the end window into a sliding balcony door (wall cut + model sashes made taller)
## Everything else (balcony shell, collision, props, chores, story) is added as nodes.

## The five dreams (same ids as game/scripts/lp_dream_links.gd IDS; that script needs autoloads, so not loaded here).
const LK_IDS: Array[String] = ["tape", "radio", "watch", "cassette", "binoculars"]

const OUT := "res://game/levels/apartment/apartment.tscn"
const DIR := "res://game/levels/apartment/"
const DATA := "res://game/data/part1/"
const MODEL := "res://game/assets/sketchfab/room_apartment_furniture/scene.gltf"
const PH := "res://game/assets/polyhaven/"
const SF := "res://game/assets/sketchfab/"
const FS := "res://game/assets/freesound/"
const KN := "res://game/assets/kenney/"
const PP := "res://game/assets/polypizza/"

# collision layers: 1 = blocks rays and walking (walls), 2 = blocks walking only (furniture),
# 3 (value 4) = interaction only, 4 (value 8) = zones
const L_WALL := 1 | 2
const L_FURN := 2
const L_USE := 4
const L_ZONE := 8

## Objective marker steps per task (see JHTask.hint_targets).
const HINTS := {
	"light": ["MainSwitch"],
	"cat": ["FoodTin|nocarry|hide:cat_food_in_bowl", "FoodBowlUse|carry:cat_food", "Jug|nocarry|hide:water_filled",
		"Faucet|carry:jug|hide:jug_full", "WaterBowlUse|carry:jug"],
	"dishes": ["Faucet|nocarry|hide:tap_on", "Faucet|carry:dish_dirty", "RackUse|carry:dish_clean",
		"Plate1|nocarry", "Plate2|nocarry", "Bowl|nocarry", "Cup|nocarry", "StrangeCup|nocarry"],
	"laundry": ["BalconyDoorUse|nocarry|hide:balcony_open", "BasketUse|carry:laundry", "Shirt|nocarry", "Towel|nocarry", "Socks|nocarry"],
	"eat": ["Kettle|nocarry|hide:kettle_on", "Kettle|nocarry|hide:noodles_filled", "CupNoodles|carry:kettle|hide:noodles_filled",
		"DeskTop|carry:noodles", "CupNoodles|any|nocarry"],
	"teeth": ["Basin|hide:face_washed", "BrushCup|hide:teeth_brushed"],
	"rubbish": ["Bag|nocarry", "DoorFloor|carry:rubbish"],
	"dress": ["UniformUse|hide:dressed", "WorkBag|carry:pack_item", "Wallet|nocarry", "NameTag|nocarry", "Keys|nocarry"],
	"leave": ["Shoes|hide:shoes_on", "DoorHandle"],
}

# balcony doorway in the end wall (world space)
const DOOR_X0 := -8.50
const DOOR_X1 := -6.74
const DOOR_TOP := 2.0
const WIN_Y0 := 0.86
const WIN_Y1 := 2.18

var lvl: Node3D
var model: Node3D
var mats: Dictionary = {}
var placeholder_mat: Material
var level_cfg: Dictionary = {}
var player_cfg: Dictionary = {}
var player_steps: Resource
var made_placeholders: PackedStringArray = []
var pending: Array = []  # [node, script path, cfg] applied after the level leaves the tree
var cfgs: Dictionary = {}  # node -> cfg (so later code can add settings)


## Create a plain node that gets its game script at the end (scripts must not run while building).
func scripted(base: Node, script_path: String, cfg: Dictionary = {}) -> Node:
	pending.append([base, script_path, cfg])
	cfgs[base] = cfg
	return base


func setp(n: Node, key: String, value: Variant) -> void:
	(cfgs[n] as Dictionary)[key] = value


func res_new(script_path: String) -> Resource:
	return (load(script_path) as GDScript).new() as Resource


func _initialize() -> void:
	_build.call_deferred()


# ---------------------------------------------------------------------------- helpers

func own(n: Node) -> void:
	if n != lvl:
		n.owner = lvl
	if n.scene_file_path != "" and n != lvl:
		return  # instanced scene: its insides belong to it
	for c: Node in n.get_children():
		own(c)


func add(parent: Node, n: Node, nm: String) -> Node:
	n.name = nm
	parent.add_child(n)
	own(n)
	return n


func node3d(parent: Node, nm: String, pos: Vector3 = Vector3.ZERO, yaw_deg: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw_deg
	return add(parent, n, nm) as Node3D


func instance(parent: Node, path: String, nm: String, pos: Vector3, yaw_deg: float = 0.0, scale: float = 1.0) -> Node3D:
	var n := (load(path) as PackedScene).instantiate() as Node3D
	n.position = pos
	n.rotation_degrees.y = yaw_deg
	n.scale = Vector3.ONE * scale
	return add(parent, n, nm) as Node3D


## World AABB of all meshes under n (n must be in the tree).
func aabb_of(n: Node) -> AABB:
	var out := AABB()
	var first := true
	var list: Array[Node] = [n]
	list.append_array(n.find_children("*", "MeshInstance3D", true, false))
	for c: Node in list:
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## Instance a model and move it so its world AABB bottom-centre lands on `at`.
func prop(parent: Node, path: String, nm: String, at: Vector3, yaw_deg: float = 0.0, scale: float = 1.0) -> Node3D:
	var n := instance(parent, path, nm, Vector3.ZERO, yaw_deg, scale)
	var b := aabb_of(n)
	var bottom_centre := Vector3(b.get_center().x, b.position.y, b.get_center().z)
	n.global_position += at - bottom_centre
	return n


## Instance a model, scale it so its size along `axis` (0 x, 1 y, 2 z, -1 = longest side) is
## `size_m` metres, and put its bottom-centre on `at`. Optional: show only meshes whose names
## start with `only_part`, colour every surface with `tint`, extra rotation `rot`.
func fit(parent: Node, path: String, nm: String, at: Vector3, size_m: float, yaw_deg: float = 0.0, axis: int = -1,
		tint: Material = null, only_part: String = "", rot: Vector3 = Vector3.ZERO) -> Node3D:
	var n := instance(parent, path, nm, Vector3.ZERO, yaw_deg, 1.0)
	n.rotation_degrees = Vector3(rot.x, yaw_deg + rot.y, rot.z)
	if only_part != "":
		lvl.set_editable_instance(n, true)
		for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
			(mi as Node3D).visible = String(mi.name).begins_with(only_part)
	var b := aabb_of(n)
	var dim := maxf(b.size.x, maxf(b.size.y, b.size.z)) if axis < 0 else b.size[axis]
	n.scale = Vector3.ONE * (size_m / maxf(dim, 0.000001))
	b = aabb_of(n)
	n.global_position += at - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	if tint != null:
		lvl.set_editable_instance(n, true)
		for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = tint
	return n


## The same as fit(), as the "Visual" of a carryable (bottom-centre at the item's origin).
func carry_fit(item: Node3D, path: String, size_m: float, yaw_deg: float = 0.0, axis: int = -1, tint: Material = null,
		only_part: String = "", rot: Vector3 = Vector3.ZERO) -> Node3D:
	return fit(item, path, "Visual", item.global_position, size_m, yaw_deg, axis, tint, only_part, rot)


## Save a small scene with one model fitted to `size_m`, centred on its origin: used as a tool in
## the player's hand (JHInteractable.hand_tool).
func tool_scene(path: String, out_name: String, size_m: float, tint: Material = null, rot: Vector3 = Vector3.ZERO) -> PackedScene:
	var root := Node3D.new()
	root.name = out_name
	lvl.add_child(root)
	var v := fit(root, path, "Model", Vector3.ZERO, size_m, 0.0, -1, tint, "", rot)
	var b := aabb_of(v)
	v.global_position -= b.get_center()
	lvl.remove_child(root)
	for c: Node in root.find_children("*", "", true, false):
		if c.owner == lvl:
			c.owner = root
	v.owner = root
	if tint != null:
		root.set_editable_instance(v, true)
	var ps := PackedScene.new()
	ps.pack(root)
	var out := DIR + "tools/" + out_name + ".tscn"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + "tools"))
	ResourceSaver.save(ps, out)
	root.free()
	return load(out) as PackedScene


func placeholder(parent: Node, nm: String, size: Vector3, at: Vector3, yaw_deg: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = placeholder_mat
	mi.position = at + Vector3(0, size.y * 0.5, 0)
	mi.rotation_degrees.y = yaw_deg
	var full := "PLACEHOLDER_" + nm
	made_placeholders.append(full)
	return add(parent, mi, full) as MeshInstance3D


func box_body(parent: Node, nm: String, centre: Vector3, size: Vector3, layer: int, yaw_deg: float = 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	b.position = centre
	b.rotation_degrees.y = yaw_deg
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.name = "Shape"
	b.add_child(cs)
	return add(parent, b, nm) as StaticBody3D


func use_body(parent: Node, nm: String, centre: Vector3, size: Vector3, yaw_deg: float = 0.0) -> StaticBody3D:
	return box_body(parent, nm, centre, size, L_USE, yaw_deg)


func sfx(path: String) -> AudioStream:
	return load(path) as AudioStream


func fs(folder: String) -> AudioStream:
	var d := DirAccess.open(FS + folder)
	for f: String in d.get_files():
		if f.ends_with(".wav") or f.ends_with(".mp3") or f.ends_with(".ogg") or f.ends_with(".flac"):
			return load(FS + folder + "/" + f) as AudioStream
	push_error("no sound in " + folder)
	return null


## Add an interactable to a body. `cfg` keys are JHInteractable property names.
func interact(body: Node, nm: String, cfg: Dictionary) -> Node:
	return add(body, scripted(Node.new(), "res://addons/jhorror_core/interaction/interactable.gd", cfg), nm)


## A carryable item: lvl Node3D with the carry script, a visual and a pick-up box.
func carry(parent: Node, script: String, nm: String, at: Vector3, box: Vector3, cfg: Dictionary, yaw_deg: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw_deg
	add(parent, scripted(n, script, cfg), nm)
	use_body(n, "Pick", Vector3(0, box.y * 0.5, 0), box + Vector3(0.03, 0.03, 0.03))
	return n


## Visual inside a carryable: a model scaled and centred so its bottom-centre is at the origin.
## Where an item's spout is, in the item's own space: the vertex sticking out furthest sideways
## among those above `min_height` (0..1 of the item's height). Used to place the pour stream.
func spout_point(item: Node3D, min_height: float) -> Vector3:
	var vis := item.get_node("Visual") as Node3D
	var box := aabb_of(vis)
	var c := box.get_center()
	var best := c
	var best_d := -1.0
	for m: Node in vis.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var w := mi.global_transform * v
				if w.y < box.position.y + box.size.y * min_height:
					continue
				var d := Vector2(w.x - c.x, w.z - c.z).length()
				if d > best_d:
					best_d = d
					best = w
	return item.global_transform.affine_inverse() * best


## A note stuck on a wall or door: paper with handwritten Japanese on it (translated when read).
## `yaw_deg` turns the paper's front (+Z) toward the viewer; `wall_point` is where it touches.
func note(parent: Node, nm: String, wall_point: Vector3, yaw_deg: float, size: Vector2, key: StringName, font_px: int, tilt_deg: float) -> Node3D:
	var paper := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.002)
	paper.mesh = bm
	paper.material_override = mats["paper"]
	paper.rotation_degrees = Vector3(0, yaw_deg, tilt_deg)
	paper.position = wall_point + Basis.from_euler(paper.rotation) * Vector3(0, 0, 0.0015)
	add(parent, paper, nm)
	var lab := scripted(Label3D.new(), "res://addons/jhorror_core/ui/locale_label_3d.gd", {"key": key, "locale": "ja"}) as Label3D
	lab.font = load("res://game/assets/googlefonts/yomogi/Yomogi-Regular.ttf")
	lab.pixel_size = 0.001
	lab.font_size = _fit_font_px(lab.font, key, font_px, size.x * 0.84 / lab.pixel_size, size.y * 0.84 / lab.pixel_size, 4.0)
	lab.modulate = Color(0.12, 0.14, 0.32)  # blue-black ballpoint ink
	lab.outline_size = 0
	lab.width = size.x * 0.84 / lab.pixel_size
	lab.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lab.line_spacing = 4.0
	lab.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# Label3D puts the text's left/top edge at its origin: start at the paper's top-left corner
	lab.position = Vector3(-size.x * 0.42, size.y * 0.42, 0.0016)
	lab.double_sided = false
	add(paper, lab, "Writing")
	return paper


## The largest font size (up to `start_px`) at which the Japanese text of `key` fits in w x h pixels.
func _fit_font_px(font: Font, key: StringName, start_px: int, w: float, h: float, line_gap: float) -> int:
	var was := TranslationServer.get_locale()
	TranslationServer.set_locale("ja")
	var text := String(TranslationServer.translate(key))
	TranslationServer.set_locale(was)
	if text == String(key):
		text = ""
	if text == "":
		return start_px
	var px := start_px
	while px > 6:
		var sz := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, px, -1,
				TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND)
		var lines := maxf(1.0, roundf(sz.y / font.get_height(px)))
		if sz.y + lines * line_gap <= h:
			break
		px -= 1
	return px


func carry_visual(item: Node3D, path: String, scale: float = 1.0, yaw_deg: float = 0.0, only_part: String = "") -> Node3D:
	var v := instance(item, path, "Visual", Vector3.ZERO, yaw_deg, scale)
	if only_part != "":
		lvl.set_editable_instance(v, true)
		for mi: Node in v.find_children("*", "MeshInstance3D", true, false):
			(mi as Node3D).visible = String(mi.name).begins_with(only_part)
	var b := aabb_of(v)
	v.global_position += item.global_position - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	return v


func reactor(parent: Node, nm: String, cfg: Dictionary) -> Node:
	return add(parent, scripted(Node.new(), "res://addons/jhorror_core/story/flag_reactor.gd", cfg), nm)


## Set a property, converting plain Arrays into the typed array the script expects.
func typed_assign(o: Object, key: String, value: Variant) -> void:
	var cur: Variant = o.get(key)
	if cur is Array and value is Array and (cur as Array).is_typed():
		var a: Array = (cur as Array).duplicate()
		a.clear()
		a.assign(value)
		o.set(key, a)
	else:
		o.set(key, value)
	if o.get(key) != value and not (value is Array):
		push_warning("property %s not set on %s" % [key, o])


## Call just before packing `root`. Every instanced model whose insides were changed (set_editable_instance) is
## made a plain instance again, and the changes to its insides go into a JHModelDressing node (first child of
## `root`) that puts them back when the level enters the tree. An "editable children" model makes Godot copy
## the model's whole meshes, textures and clips into the saved scene (the shrine dream was 117 MB); this way
## the scene only references the model files. Instances of our own .tscn scenes (the player) are left as they
## are. A changed value that still holds a piece embedded in a model file is reported (it would be copied in).
func strip_editables(root: Node) -> void:
	var paths: Array[NodePath] = []
	var props := PackedStringArray()
	var values: Array = []
	var stripped := 0
	var models: Array[Node] = []
	for n: Node in root.find_children("*", "", true, false):
		if not root.is_editable_instance(n):
			continue
		var file := n.scene_file_path
		if file == "" or file.ends_with(".tscn") or file.ends_with(".scn"):
			continue
		models.append(n)
	# our own nodes put inside those models (a pose modifier on a skeleton, a hat on a bone): a plain instance
	# does not save them there, so they are parked under the Dressing node and moved back in when the level loads
	var moves: Array[Node] = []
	for c: Node in root.find_children("*", "", true, false):
		var par := c.get_parent()
		if c.owner == root and par != root and par.owner != root and par.owner in models:
			moves.append(c)
	var move_to: Array[NodePath] = []
	var move_index := PackedInt32Array()
	var move_name := PackedStringArray()
	for c: Node in moves:
		move_to.append(root.get_path_to(c.get_parent()))
		move_index.append(c.get_index())
		move_name.append(String(c.name))
	for n: Node in models:
		var file := n.scene_file_path
		var fresh := (load(file) as PackedScene).instantiate()
		for f: Node in fresh.find_children("*", "", true, false):
			var live := n.get_node_or_null(fresh.get_path_to(f))
			if live == null:
				print("strip_editables: %s lost its part %s" % [root.get_path_to(n), fresh.get_path_to(f)])
				continue
			var at := root.get_path_to(live)
			if live.get_script() != f.get_script():
				paths.append(at)
				props.append("script")
				values.append(live.get_script())
			for p: Dictionary in live.get_property_list():
				var k: String = p["name"]
				if (int(p["usage"]) & PROPERTY_USAGE_STORAGE) == 0 or k == "script":
					continue
				var a: Variant = live.get(k)
				var b: Variant = f.get(k)
				if typeof(a) == typeof(b) and a == b:
					continue
				paths.append(at)
				props.append(k)
				values.append(a)
				var leak := _embedded_piece(a, 0)
				if leak != "":
					print("strip_editables: %s %s holds %s (copied into the scene)" % [at, k, leak])
		fresh.free()
		root.set_editable_instance(n, false)
		stripped += 1
	if paths.is_empty() and moves.is_empty():
		return
	var d := Node.new()
	d.set_script(load("res://addons/jhorror_core/world/model_dressing.gd"))
	d.name = "Dressing"
	root.add_child(d, true)
	root.move_child(d, 0)
	d.owner = root
	d.set(&"paths", paths)
	d.set(&"props", props)
	d.set(&"values", values)
	d.set(&"move_to", move_to)
	d.set(&"move_index", move_index)
	d.set(&"move_name", move_name)
	for c: Node in moves:
		var ours: Array[Node] = [c]
		for k: Node in c.find_children("*", "", true, false):
			if k.owner == root:
				ours.append(k)
		for k: Node in ours:
			k.owner = null
		c.get_parent().remove_child(c)
		d.add_child(c, true)
		for k: Node in ours:
			k.owner = root
	print("strip_editables: %d models, %d changes, %d nodes parked in %s/Dressing" % [stripped, paths.size(), moves.size(), root.name])


## The path of a resource built into another file (a model's own mesh, texture or clip) held by `v`, or "".
func _embedded_piece(v: Variant, depth: int) -> String:
	if depth > 4 or not (v is Resource):
		if v is Array and depth <= 4:
			for e: Variant in v:
				var s := _embedded_piece(e, depth + 1)
				if s != "":
					return s
		return ""
	var r := v as Resource
	if r.resource_path.contains("::"):
		return r.resource_path
	if r.resource_path != "":
		return ""
	for p: Dictionary in r.get_property_list():
		if (int(p["usage"]) & PROPERTY_USAGE_STORAGE) != 0 and (p["type"] == TYPE_OBJECT or p["type"] == TYPE_ARRAY):
			var s := _embedded_piece(r.get(p["name"]), depth + 1)
			if s != "":
				return s
	return ""


func save_res(res: Resource, path: String) -> Resource:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		push_error("could not save %s (%d)" % [path, err])
	return load(path)


func tex(path: String) -> Texture2D:
	return load(path) as Texture2D


func pbr(nm: String, folder: String, base: String, scale: float, tint: Color = Color.WHITE, rough_mul: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = nm
	m.albedo_texture = tex(folder + base + "_diffuse_1k.jpg") if ResourceLoader.exists(folder + base + "_diffuse_1k.jpg") else tex(folder + base + "_1K-JPG_Color.jpg")
	m.albedo_color = tint
	var nrm := folder + base + "_nor_gl_1k.jpg"
	if not ResourceLoader.exists(nrm):
		nrm = folder + base + "_1K-JPG_NormalGL.jpg"
	m.normal_enabled = true
	m.normal_texture = tex(nrm)
	m.normal_scale = 0.7
	var rough := folder + base + "_rough_1k.jpg"
	if not ResourceLoader.exists(rough):
		rough = folder + base + "_1K-JPG_Roughness.jpg"
	m.roughness_texture = tex(rough)
	m.roughness = rough_mul
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return save_res(m, DIR + "materials/" + nm + ".tres") as StandardMaterial3D


func flat(nm: String, c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = nm
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if metal > 0.5:
		m.metallic_specular = 0.6
	return save_res(m, DIR + "materials/" + nm + ".tres") as StandardMaterial3D


# ---------------------------------------------------------------------------- build

func _build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DATA))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + "materials"))
	lvl = Node3D.new()
	lvl.name = "Apartment"
	get_root().add_child(lvl)
	placeholder_mat = load(DIR + "materials/m_placeholder.tres")

	_materials()
	_model()
	_balcony_shell()
	_collision()
	_environment_and_lights()
	_sounds()
	_props()
	var chores := _chores()
	var cat := _cat()
	_zones()
	_markers()
	_night_props()
	_systems(chores, cat)

	get_root().remove_child(lvl)
	for e: Array in pending:
		var n: Node = e[0]
		n.set_script(load(e[1]))
		for k: String in e[2]:
			typed_assign(n, k, e[2][k])
	lvl.set_script(load("res://game/scripts/apartment_level.gd"))
	for k: String in level_cfg:
		typed_assign(lvl, k, level_cfg[k])
	var pl := lvl.get_node("Player")
	for k: String in player_cfg:
		pl.set(k, player_cfg[k])
	pl.get_node("Footsteps").set("footstep_set", player_steps)
	var ps := PackedScene.new()
	var err := ps.pack(lvl)
	if err != OK:
		push_error("pack failed %d" % err)
	err = ResourceSaver.save(ps, OUT)
	print("saved ", OUT, " err=", err)
	print("placeholders: ", ", ".join(made_placeholders))
	lvl.free()
	quit()


func _materials() -> void:
	var pl := "res://game/assets/ambientcg/Plaster003/"
	mats["floor"] = pbr("m_room_floor", PH + "laminate_floor_02/", "laminate_floor_02", 0.55, Color(0.82, 0.74, 0.66), 1.0)
	mats["genkan"] = pbr("m_genkan", PH + "concrete_floor_worn_001/", "concrete_floor_worn_001", 0.7, Color(0.62, 0.62, 0.6))
	mats["wash_floor"] = pbr("m_wash_floor", PH + "old_linoleum_flooring_01/", "old_linoleum_flooring_01", 0.8, Color(0.85, 0.85, 0.82))
	mats["ceiling"] = pbr("m_ceiling", PH + "ceiling_interior/", "ceiling_interior", 0.5, Color(0.78, 0.78, 0.75))
	mats["concrete"] = pbr("m_concrete", PH + "concrete_floor_worn_001/", "concrete_floor_worn_001", 0.45, Color(0.55, 0.55, 0.53))
	mats["asphalt"] = pbr("m_asphalt", PH + "asphalt_02/", "asphalt_02", 0.25, Color(0.5, 0.5, 0.5))
	var wall := ShaderMaterial.new()
	wall.shader = load(DIR + "wall_cut.gdshader")
	wall.set_shader_parameter("albedo_tex", tex(pl + "Plaster003_1K-JPG_Color.jpg"))
	wall.set_shader_parameter("normal_tex", tex(pl + "Plaster003_1K-JPG_NormalGL.jpg"))
	wall.set_shader_parameter("tint", Color(0.86, 0.85, 0.8))
	wall.set_shader_parameter("tex_scale", 0.5)
	wall.set_shader_parameter("cut_min", Vector3(DOOR_X0, -0.5, -0.06))
	wall.set_shader_parameter("cut_max", Vector3(DOOR_X1, DOOR_TOP, 0.4))
	mats["wall"] = save_res(wall, DIR + "materials/m_wall_cut.tres")
	var wall_plain := StandardMaterial3D.new()
	wall_plain.albedo_texture = tex(pl + "Plaster003_1K-JPG_Color.jpg")
	wall_plain.albedo_color = Color(0.86, 0.85, 0.8)
	wall_plain.normal_enabled = true
	wall_plain.normal_texture = tex(pl + "Plaster003_1K-JPG_NormalGL.jpg")
	wall_plain.normal_scale = 0.6
	wall_plain.roughness = 0.9
	wall_plain.uv1_triplanar = true
	wall_plain.uv1_world_triplanar = true
	wall_plain.uv1_scale = Vector3.ONE * 0.5
	mats["wall_plain"] = save_res(wall_plain, DIR + "materials/m_wall.tres")
	# the model's flat colours, toned for night and shared everywhere
	mats["color-white"] = flat("m_model_white", Color(0.74, 0.73, 0.69), 0.8)
	mats["color-grey"] = flat("m_model_grey", Color(0.3, 0.3, 0.31), 0.95)
	mats["color-black"] = flat("m_model_black", Color(0.035, 0.035, 0.04), 0.35)
	mats["color-brown"] = mats["floor"]
	mats["color-brown2"] = flat("m_model_wood", Color(0.27, 0.19, 0.13), 0.7)
	mats["metal"] = flat("m_model_metal", Color(0.62, 0.63, 0.64), 0.35, 0.85)
	mats["mirror"] = flat("m_model_mirror", Color(0.8, 0.82, 0.83), 0.03, 1.0)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.62, 0.66, 0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	mats["material"] = save_res(glass, DIR + "materials/m_model_glass.tres")
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.55, 0.56, 0.57)
	trim.metallic = 0.7
	trim.roughness = 0.4
	mats["alu"] = save_res(trim, DIR + "materials/m_aluminium.tres")
	mats["shirt"] = flat("m_cloth_shirt", Color(0.72, 0.78, 0.84), 0.95)
	mats["sock"] = flat("m_cloth_sock", Color(0.2, 0.2, 0.22), 0.95)
	mats["uniform"] = flat("m_cloth_uniform", Color(0.16, 0.3, 0.26), 0.9)
	mats["shoe"] = flat("m_shoe", Color(0.15, 0.15, 0.17), 0.8)
	mats["phone"] = flat("m_phone", Color(0.05, 0.05, 0.06), 0.3)
	mats["brush_blue"] = flat("m_brush_blue", Color(0.25, 0.45, 0.8), 0.5)
	mats["brush_pink"] = flat("m_brush_pink", Color(0.85, 0.5, 0.6), 0.5)
	mats["card"] = flat("m_card", Color(0.92, 0.92, 0.9), 0.7)
	mats["bag"] = flat("m_bag", Color(0.12, 0.12, 0.13), 0.85)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.86, 0.84, 0.78)
	paper.roughness = 0.95
	mats["paper"] = save_res(paper, DIR + "materials/m_paper.tres")


# --------------------------------------------------------------------------- the model

func _mesh_nodes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		out.append(n as MeshInstance3D)
	return out


func _in_box(b: AABB, x0: float, x1: float, z0: float, z1: float, tol: float = 0.02) -> bool:
	return b.position.x >= x0 - tol and b.end.x <= x1 + tol and b.position.z >= z0 - tol and b.end.z <= z1 + tol


var balcony_panel_nodes: Array[Node3D] = []
var closet_panel: Node3D


func _model() -> void:
	model = instance(lvl, MODEL, "Model", Vector3.ZERO)
	lvl.set_editable_instance(model, true)
	var bed_parts: Array[MeshInstance3D] = []
	var tv_parts: Array[MeshInstance3D] = []
	var window_parts: Array[MeshInstance3D] = []
	var sofa_parts: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in _mesh_nodes():
		var b := mi.global_transform * mi.mesh.get_aabb()
		var nm := String(mi.name)
		# materials
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			var key := src.resource_name if src != null else ""
			var m: Material = mats.get(key)
			if nm == "Object_338":
				m = mats["wall"]
			elif nm == "Object_340" or (b.size.y < 0.06 and b.position.y > 2.3 and b.size.x > 1.0):
				m = mats["ceiling"]
			elif nm == "Object_321":
				m = mats["genkan"]
			elif nm in ["Object_324", "Object_326", "Object_372", "Object_376"]:
				m = mats["wash_floor"]
			elif key == "color-white" and (b.size.y > 2.0 and (b.size.x < 0.25 or b.size.z < 0.25)) and b.size.x * b.size.z > 0.1:
				m = mats["wall_plain"]  # partitions and wall panels
			if m != null:
				mi.set_surface_override_material(s, m)
		# sort the parts we move
		if _in_box(b, -8.52, -6.66, -1.2, 0.05) and b.end.y < 1.4 and b.size.y < 1.0:
			bed_parts.append(mi)
		elif _in_box(b, -7.12, -6.6, -3.1, -1.6) and b.end.y < 2.0:
			tv_parts.append(mi)
		elif _in_box(b, -8.7, -7.8, -3.1, -1.4) and b.end.y < 1.2:
			sofa_parts.append(mi)
		elif _in_box(b, DOOR_X0, DOOR_X1, -0.06, 0.32, 0.03) and b.position.y > WIN_Y0 - 0.05 and b.end.y < WIN_Y1 + 0.05:
			window_parts.append(mi)
		if nm == "Object_441":
			closet_panel = mi

	# bed: turn 90 degrees, along the east wall with the pillow at the window end
	var c0 := Vector3(-7.59, 0.0, -0.58)
	var bed_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), Vector3(-7.225, 0.0, -0.94)) * Transform3D(Basis(), -c0)
	for mi: MeshInstance3D in bed_parts:
		mi.global_transform = bed_xf * mi.global_transform
	for mi: MeshInstance3D in tv_parts:
		mi.global_position += Vector3(0, 0, -0.2)
	# the tall shelf beside the TV rack: back against the wall so the moved rack no longer cuts into it
	for mi: MeshInstance3D in _mesh_nodes():
		if String(mi.name) == "Object_13":
			mi.global_position += Vector3(0, 0, -0.14)
	# sofa against the west wall, so the middle of the room is free to walk through
	for mi: MeshInstance3D in sofa_parts:
		mi.global_position += Vector3(-0.77, 0, 0)
	# window -> sliding door: frame hidden, sashes and glass stretched down to the floor
	var k := DOOR_TOP / (WIN_Y1 - WIN_Y0)
	var stretch := Transform3D(Basis.from_scale(Vector3(1, k, 1)), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -WIN_Y0, 0))
	for mi: MeshInstance3D in window_parts:
		var b := mi.global_transform * mi.mesh.get_aabb()
		if String(mi.name) == "Object_360" or b.size.x > 1.2:
			mi.visible = false
			continue
		mi.global_transform = stretch * mi.global_transform
		if b.get_center().x < -7.62:
			balcony_panel_nodes.append(mi)
	# closet starts open by a finger's width
	if closet_panel != null:
		closet_panel.global_position += Vector3(-0.05, 0, 0)
	print("sofa parts %d, bed parts %d, tv parts %d, window parts %d (sliding %d)" % [sofa_parts.size(), bed_parts.size(), tv_parts.size(), window_parts.size(), balcony_panel_nodes.size()])


func _box_mesh(parent: Node, nm: String, from: Vector3, to: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = (to - from).abs()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = (from + to) * 0.5
	return add(parent, mi, nm) as MeshInstance3D


var shell_boxes: Array[AABB] = []


## Room-shell piece: visible box plus wall collision.
func shell(parent: Node, nm: String, from: Vector3, to: Vector3, mat: Material, collide: bool = true) -> void:
	_box_mesh(parent, nm, from, to, mat)
	if collide:
		shell_boxes.append(AABB(from, to - from).abs())


func _balcony_shell() -> void:
	var s := node3d(lvl, "Shell")
	var c: Material = mats["concrete"]
	# doorway trim and the wall strip above the door
	shell(s, "DoorHeader", Vector3(DOOR_X0, DOOR_TOP, -0.01), Vector3(DOOR_X1, WIN_Y1 + 0.01, 0.17), mats["wall_plain"])
	shell(s, "JambWest", Vector3(DOOR_X0, 0, -0.02), Vector3(DOOR_X0 + 0.04, DOOR_TOP, 0.18), mats["alu"])
	shell(s, "JambEast", Vector3(DOOR_X1 - 0.04, 0, -0.02), Vector3(DOOR_X1, DOOR_TOP, 0.18), mats["alu"])
	shell(s, "DoorHead", Vector3(DOOR_X0, DOOR_TOP - 0.04, -0.02), Vector3(DOOR_X1, DOOR_TOP, 0.18), mats["alu"], false)
	shell(s, "DoorRail", Vector3(DOOR_X0, 0, -0.02), Vector3(DOOR_X1, 0.03, 0.18), mats["alu"], false)
	# end wall collision either side of the door (the model wall's own end faces are removed)
	shell_boxes.append(AABB(Vector3(-9.64, 0, -0.02), Vector3(DOOR_X0 + 9.64, 2.4, 0.2)))
	shell_boxes.append(AABB(Vector3(DOOR_X1, 0, -0.02), Vector3(-6.44 - DOOR_X1, 2.4, 0.2)))
	# balcony: slab, parapet, side screens, slab above
	shell(s, "BalconySlab", Vector3(-9.64, -0.18, 0.16), Vector3(-6.44, -0.02, 1.25), c)
	shell(s, "BalconyParapet", Vector3(-9.64, -0.02, 1.13), Vector3(-6.44, 1.1, 1.25), c)
	shell(s, "BalconyParapetCap", Vector3(-9.66, 1.1, 1.11), Vector3(-6.42, 1.14, 1.27), mats["alu"], false)
	shell(s, "BalconyScreenWest", Vector3(-9.7, -0.02, 0.16), Vector3(-9.64, 2.45, 1.25), c)
	shell(s, "BalconyScreenEast", Vector3(-6.44, -0.02, 0.16), Vector3(-6.38, 2.45, 1.25), c)
	shell(s, "BalconyCeiling", Vector3(-9.7, 2.45, 0.16), Vector3(-6.38, 2.6, 1.25), c, false)
	shell(s, "OuterWallAbove", Vector3(-9.64, 2.38, 0.0), Vector3(-6.44, 2.45, 0.17), c, false)
	# step down onto the balcony is 2 cm, the rail is 3 cm: no ramp needed
	# street far below and the building opposite
	shell(s, "Street", Vector3(-30, -6.6, 1.25), Vector3(20, -6.5, 30), mats["asphalt"], false)


# --------------------------------------------------------------------------- collision

func _collision() -> void:
	var col := node3d(lvl, "Collision")
	var arch_faces := PackedVector3Array()
	var floor_faces: Dictionary = {"concrete": PackedVector3Array(), "tile": PackedVector3Array()}
	var furn := StaticBody3D.new()
	furn.collision_layer = L_FURN
	furn.collision_mask = 0
	add(col, furn, "Furniture")
	var n_convex := 0
	for mi: MeshInstance3D in _mesh_nodes():
		if not mi.visible:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		var nm := String(mi.name)
		if b.size[b.get_longest_axis_index()] < 0.12:
			continue
		if mi in balcony_panel_nodes or _in_box(b, DOOR_X0, DOOR_X1, -0.06, 0.32, 0.03) and b.position.y > WIN_Y0 - 0.9 and b.end.y < WIN_Y1 + 0.05:
			continue  # door panels get their own boxes
		var faces := mi.mesh.get_faces()
		var xf := mi.global_transform
		var world := PackedVector3Array()
		world.resize(faces.size())
		for i in faces.size():
			world[i] = xf * faces[i]
		var mx := maxf(b.size.x, maxf(b.size.y, b.size.z))
		var mn := minf(b.size.x, minf(b.size.y, b.size.z))
		if nm == "Object_321":
			floor_faces["concrete"].append_array(world)
		elif nm in ["Object_324", "Object_326", "Object_372", "Object_376"]:
			floor_faces["tile"].append_array(world)
		elif nm == "Object_338":
			# outer walls: drop the end wall (z >= 0) so the balcony door is open; boxes replace it
			for i in range(0, world.size(), 3):
				if world[i].z > -0.05 and world[i + 1].z > -0.05 and world[i + 2].z > -0.05:
					continue
				arch_faces.append(world[i])
				arch_faces.append(world[i + 1])
				arch_faces.append(world[i + 2])
		elif (mx > 1.5 and mn < 0.3) or b.size.y < 0.06 and b.position.y > 2.2:
			arch_faces.append_array(world)
		else:
			var am := ArrayMesh.new()
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = world
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var shape := am.create_convex_shape(true, false)
			if shape == null:
				continue
			var cs := CollisionShape3D.new()
			cs.shape = shape
			add(furn, cs, "C_" + nm)
			n_convex += 1
	var arch_shape := ConcavePolygonShape3D.new()
	arch_shape.set_faces(arch_faces)
	arch_shape = save_res(arch_shape, DIR + "apartment_walls_collision.res") as ConcavePolygonShape3D
	var arch := StaticBody3D.new()
	arch.collision_layer = L_WALL
	arch.collision_mask = 0
	arch.set_meta(&"surface", "wood")
	var cs := CollisionShape3D.new()
	cs.shape = arch_shape
	cs.name = "Shape"
	arch.add_child(cs)
	add(col, arch, "Walls")
	for surf: String in floor_faces:
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(floor_faces[surf])
		var fb := StaticBody3D.new()
		fb.collision_layer = L_WALL
		fb.collision_mask = 0
		fb.set_meta(&"surface", "concrete")
		var fcs := CollisionShape3D.new()
		fcs.shape = save_res(sh, DIR + "apartment_floor_%s_collision.res" % surf)
		fcs.name = "Shape"
		fb.add_child(fcs)
		add(col, fb, "Floor_" + surf.capitalize())
	var sb := StaticBody3D.new()
	sb.collision_layer = L_WALL
	sb.collision_mask = 0
	sb.set_meta(&"surface", "concrete")
	add(col, sb, "Shell")
	var i := 0
	for a: AABB in shell_boxes:
		var bcs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = a.size
		bcs.shape = bs
		bcs.position = a.get_center()
		add(sb, bcs, "Box%d" % i)
		i += 1
	# sliding door: the moving panel blocks until opened; the fixed one always blocks
	var door := box_body(col, "BalconyDoorBlock", Vector3((DOOR_X0 + -7.62) * 0.5, 1.0, 0.08), Vector3(-7.62 - DOOR_X0, 2.0, 0.1), L_WALL)
	door.set_meta(&"surface", "wood")
	box_body(col, "BalconyDoorFixed", Vector3((-7.62 + DOOR_X1) * 0.5, 1.0, 0.1), Vector3(DOOR_X1 + 7.62, 2.0, 0.1), L_WALL)
	print("collision: %d wall faces, %d furniture hulls" % [arch_faces.size() / 3, n_convex])


# --------------------------------------------------------------------------- light

func _omni(parent: Node, nm: String, pos: Vector3, color: Color, energy: float, rng: float, shadow: bool = true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow
	l.shadow_bias = 0.05
	return add(parent, l, nm) as OmniLight3D


func _switch_light(parent: Node, nm: String, flag: String, lights: Array[Node], hum: AudioStream, start: AudioStream, unsteady: float, flicker: bool) -> Node3D:
	var sl := Node3D.new()
	add(parent, scripted(sl, "res://addons/jhorror_core/visuals/switch_light.gd"), nm)
	var paths: Array[NodePath] = []
	for l: Node in lights:
		l.reparent(sl)
		own(l)
		paths.append(sl.get_path_to(l))
	setp(sl, "lights", paths)
	setp(sl, "hum_sound", hum)
	setp(sl, "start_sound", start)
	setp(sl, "unsteady", unsteady)
	setp(sl, "flicker_on_start", flicker)
	reactor(sl, "OnFlag", {"when_flags": PackedStringArray([flag]), "call_method": &"set_on"})
	return sl


func _environment_and_lights() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.014, 0.022)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.11, 0.13, 0.18)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.0
	e.ssao_enabled = true
	e.ssao_radius = 0.6
	e.ssao_intensity = 1.6
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.04
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.06, 0.08)
	e.fog_density = 0.006
	we.environment = save_res(e, DIR + "apartment_environment.tres") as Environment
	add(lvl, we, "WorldEnvironment")

	var lights := node3d(lvl, "Lights")
	var flick := fs("484157_fluorescent_flicker")
	var start := fs("574100_switch_fluorescent_start")
	var main := _omni(lights, "MainLight", Vector3(-8.04, 2.2, -2.1), Color(0.86, 1.0, 0.86), 2.8, 6.5)
	_switch_light(lights, "MainSwitchLight", "light_main", [main], flick, start, 0.08, true)
	var kit := _omni(lights, "KitchenLight", Vector3(-7.6, 2.2, -5.7), Color(0.9, 1.0, 0.9), 1.8, 4.0)
	_switch_light(lights, "KitchenSwitchLight", "light_kitchen", [kit], null, null, 0.0, true)
	var wash := _omni(lights, "WashLight", Vector3(-8.85, 2.2, -5.65), Color(1.0, 0.95, 0.85), 1.5, 3.0)
	_switch_light(lights, "WashSwitchLight", "light_wash", [wash], null, null, 0.0, false)
	var gen := _omni(lights, "GenkanLight", Vector3(-7.7, 2.2, -7.3), Color(1.0, 0.9, 0.75), 1.2, 3.0)
	_switch_light(lights, "GenkanSwitchLight", "light_genkan", [gen], null, null, 0.0, false)
	# orange street lamp outside, shining in through the balcony door
	var street := SpotLight3D.new()
	street.light_color = Color(1.0, 0.56, 0.24)
	street.light_energy = 6.0
	street.spot_range = 18.0
	street.spot_angle = 30.0
	street.shadow_enabled = true
	street.position = Vector3(-8.6, 4.2, 9.0)
	add(lights, street, "StreetLamp")
	street.look_at(Vector3(-7.7, 0.4, -1.6))
	_omni(lights, "StreetBounce", Vector3(-7.6, 0.6, 3.0), Color(1.0, 0.55, 0.25), 0.5, 5.0, false)
	# blue night fill outside so the balcony is not pitch black
	_omni(lights, "NightFill", Vector3(-8.0, 2.0, 1.0), Color(0.45, 0.55, 0.8), 0.25, 3.0, false)


# --------------------------------------------------------------------------- sound

var rain_player: AudioStreamPlayer3D


func _sounds() -> void:
	var s := node3d(lvl, "Ambience")
	rain_player = AudioStreamPlayer3D.new()
	rain_player.stream = fs("592345_rain_on_balcony")
	rain_player.bus = &"Ambience"
	rain_player.autoplay = true
	rain_player.volume_db = -16.0
	rain_player.unit_size = 6.0
	rain_player.position = Vector3(-7.6, 1.2, 0.7)
	add(s, rain_player, "Rain")
	var fridge := AudioStreamPlayer3D.new()
	fridge.stream = fs("413566_fridge_hum")
	fridge.bus = &"Ambience"
	fridge.autoplay = true
	fridge.volume_db = 8.0
	fridge.unit_size = 1.2
	fridge.position = Vector3(-6.95, 0.6, -4.7)
	add(s, fridge, "FridgeHum")
	var train := scripted(AudioStreamPlayer3D.new(), "res://addons/jhorror_core/audio/random_sound_emitter.gd") as AudioStreamPlayer3D
	setp(train, "streams", [fs("593082_distant_train")])
	setp(train, "interval_min", 70.0)
	setp(train, "interval_max", 140.0)
	setp(train, "first_delay", 40.0)
	train.bus = &"Ambience"
	train.volume_db = -6.0
	train.unit_size = 30.0
	train.position = Vector3(-8.0, 3.0, 25.0)
	add(s, train, "DistantTrain")
	var pipes := scripted(AudioStreamPlayer3D.new(), "res://addons/jhorror_core/audio/random_sound_emitter.gd") as AudioStreamPlayer3D
	setp(pipes, "streams", [fs("219372_water_in_pipes")])
	setp(pipes, "interval_min", 50.0)
	setp(pipes, "interval_max", 110.0)
	setp(pipes, "first_delay", 25.0)
	pipes.bus = &"Ambience"
	pipes.volume_db = 10.0
	pipes.unit_size = 2.0
	pipes.position = Vector3(-9.3, 1.6, -5.6)
	add(s, pipes, "Pipes")


# --------------------------------------------------------------------------- props

func _props() -> void:
	var p := node3d(lvl, "Props")
	# kitchen: small fridge between the counter and the room partition, door to the corridor
	prop(p, SF + "not_too_modern_fridge/scene.gltf", "Fridge", Vector3(-6.95, 0.0, -4.7), -90.0, 0.0055)
	prop(p, PH + "exterior_aircon_unit/exterior_aircon_unit.gltf", "BalconyAircon", Vector3(-9.15, -0.02, 0.62), 180.0, 0.9)
	prop(p, SF + "apartment_exterior/scene.gltf", "BuildingOpposite", Vector3(-8.0, -6.5, 16.0), 180.0, 1.0)
	prop(p, PH + "wall_clock/wall_clock.gltf", "WallClock", Vector3(-9.42, 1.75, -2.4), 90.0)
	prop(p, PH + "throw_pillows_01/throw_pillows_01.gltf", "Cushions", Vector3(-8.95, 0.31, -2.2), 0.0, 0.8)
	prop(p, PH + "multi_cleaner_bottle/multi_cleaner_bottle.gltf", "Cleaner", Vector3(-9.35, 0.87, -5.35), 0.0)
	prop(p, SF + "toiletries/scene.gltf", "Toiletries", Vector3(-9.3, 1.12, -5.0), 90.0, 0.6)
	prop(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "CardboardBox", Vector3(-7.4, 0.0, -3.75), 10.0, 0.8)
	prop(p, PH + "plastic_broom/plastic_broom.gltf", "Broom", Vector3(-8.2, 0.0, 0.846), 180.0)  # out on the balcony, handle against the railing wall
	prop(p, SF + "rice_cooker/scene.gltf", "RiceCooker", Vector3(-6.82, 0.85, -7.5), -90.0, 0.08)  # on the shoe cabinet
	# laundry pole across the balcony: a plain metal rod (building trim, like the door rails)
	_box_mesh(p, "LaundryPole", Vector3(-9.5, 1.835, 0.735), Vector3(-6.6, 1.865, 0.765), mats["alu"])
	_box_mesh(p, "PoleBracketW", Vector3(-9.5, 1.835, 0.2), Vector3(-9.47, 1.865, 0.765), mats["alu"])
	_box_mesh(p, "PoleBracketE", Vector3(-6.63, 1.835, 0.2), Vector3(-6.6, 1.865, 0.765), mats["alu"])
	# desk: computer against the wall, keyboard and mouse in front, tower on the floor
	var comp := PP + "computer/computer.glb"
	fit(p, comp, "PCMonitor", Vector3(-9.32, 0.75, -0.9), 0.42, 90.0, 1, null, "Monitor")
	fit(p, comp, "PCKeyboard", Vector3(-9.08, 0.75, -0.9), 0.42, 90.0, -1, null, "Keyboard")
	fit(p, comp, "PCMouse", Vector3(-9.06, 0.75, -1.12), 0.1, 90.0, -1, null, "Comp_Mouse")
	fit(p, comp, "PCTower", Vector3(-9.25, 0.0, -1.05), 0.42, 90.0, 1, null, "System_unit")
	fit(p, PP + "headphones/headphones.glb", "Headphones", Vector3(-9.33, 0.75, -0.42), 0.2, 30.0)
	fit(p, PP + "book_stack/book_stack.glb", "Books", Vector3(-9.33, 0.75, -0.12), 0.24, 80.0)
	fit(p, PP + "tissue_box/tissue_box.glb", "Tissues", Vector3(-8.93, 0.75, -1.12), 0.22, 0.0)
	fit(p, PP + "house_plant/house_plant.glb", "BalconyPlant", Vector3(-6.95, 0.02, 1.0), 0.5, 0.0, 1)
	fit(p, PP + "trash_can/trash_can.glb", "Bin", Vector3(-9.27, 0.0, -1.42), 0.32, 0.0, 1)  # in the corner beside the desk, out of the way to the kitchen
	# genkan
	fit(p, PP + "closed_umbrella/closed_umbrella.glb", "Umbrella", Vector3(-7.3, 0.0, -7.6), 0.8, 0.0, 1, null, "", Vector3(0, 0, 12))  # leaning on the shoe cabinet
	fit(p, PP + "slippers/slippers.glb", "Slippers", Vector3(-8.0, 0.0, -6.9), 0.28, 90.0)
	# kitchen and washroom
	fit(p, PP + "sponge/sponge.glb", "Sponge", Vector3(-6.74, 0.92, -5.12), 0.11, 0.0)
	fit(p, PP + "soap_dispenser/soap_dispenser.glb", "SoapDispenser", Vector3(-9.25, 0.87, -5.8), 0.17, 0.0, 1)
	fit(p, PP + "toilet_paper/toilet_paper.glb", "ToiletPaper", Vector3(-8.95, 0.62, -5.17), 0.17, 180.0, 1)
	# rubbish-day note taped to the genkan wall, seen on the way out (handwritten, translated when read)
	note(p, "CalendarPaper", Vector3(-8.137, 1.45, -7.15), 90.0, Vector2(0.2, 0.27), &"calendar_ja", 28, 2.5)
	var calb := use_body(p, "CalendarUse", Vector3(-8.12, 1.45, -7.15), Vector3(0.04, 0.3, 0.22))
	interact(calb, "Read", {"prompt_key": &"prompt_read", "translation_key": &"calendar_ja"})


# --------------------------------------------------------------------------- chores

func _dirt_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var n := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.frequency = 0.05
	n.noise = fn
	n.width = 128
	n.height = 128
	n.seamless = true
	# patchy food stains: the noise becomes see-through except for its darker blotches
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_offset(1, 1.0)
	ramp.set_color(1, Color(0.85, 0.75, 0.55, 1))
	ramp.add_point(0.6, Color(1, 1, 1, 0))
	ramp.add_point(0.7, Color(1, 0.85, 0.6, 0.9))
	n.color_ramp = ramp
	m.albedo_texture = n
	m.albedo_color = Color(0.4, 0.25, 0.08, 1.0)  # food stains: dark enough to read under the green light
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 6.0
	return save_res(m, DIR + "materials/m_dish_dirt.tres") as StandardMaterial3D


func _chores() -> Node3D:
	var ch := node3d(lvl, "Chores")
	var lit := PackedStringArray(["light_on_once"])
	var click := sfx(KN + "interface_sounds/Audio/switch_002.ogg")
	var plate := sfx(KN + "impact_sounds/Audio/impactPlate_light_000.ogg")
	var plate2 := sfx(KN + "impact_sounds/Audio/impactPlate_light_002.ogg")
	var cloth := sfx(KN + "rpg_audio/Audio/cloth1.ogg")
	var cloth2 := sfx(KN + "rpg_audio/Audio/cloth3.ogg")
	var soft := sfx(KN + "impact_sounds/Audio/impactSoft_medium_000.ogg")
	var tin := sfx(KN + "impact_sounds/Audio/impactTin_medium_000.ogg")
	var tap_snd := fs("336368_tap_running")
	var carry_script := "res://addons/jhorror_core/interaction/carryable.gd"

	# --- alarm (phone beside the pillow) ---
	var phone_root := node3d(ch, "Phone", Vector3(-7.4, 0.79, -0.95), 15.0)
	fit(phone_root, PP + "cell_phone/cell_phone.glb", "PhoneModel", phone_root.global_position, 0.15, 105.0, -1, mats["phone"])
	var scr := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(0.062, 0.13)
	scr.mesh = sq
	var scm := StandardMaterial3D.new()
	scm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scm.albedo_color = Color(0.55, 0.7, 1.0)
	scr.material_override = scm
	scr.position = Vector3(0, 0.009, 0)
	scr.rotation_degrees = Vector3(-90, 195, 0)  # lined up with the phone body (yaw 105)
	add(phone_root, scr, "PhoneScreen")
	var glow := _omni(phone_root, "ScreenGlow", Vector3(0, 0.12, 0), Color(0.6, 0.75, 1.0), 0.8, 2.2, false)
	var pb := use_body(phone_root, "Use", Vector3(0, 0.0, 0), Vector3(0.4, 0.5, 0.5))
	interact(pb, "Alarm", {"prompt_key": &"prompt_alarm", "set_flags": PackedStringArray(["alarm_off"]), "forbid_flags": PackedStringArray(["alarm_off"]), "use_sound": click})
	reactor(phone_root, "AlarmBuzz", {"unless_flags": PackedStringArray(["alarm_off"]), "show_nodes": [NodePath("../" + str(phone_root.get_path_to(glow))), NodePath("../PhoneScreen")], "sound": fs("384487_phone_vibrating"), "loop_while_on": true, "volume_db": 2.0})
	reactor(phone_root, "HideWhenUp", {"when_flags": PackedStringArray(["woke"]), "hide_nodes": [NodePath("..")]})

	# --- light switches (model switch plates) ---
	var sw := node3d(ch, "Switches")
	var b := use_body(sw, "MainSwitch", Vector3(-8.12, 1.13, -3.985), Vector3(0.04, 0.14, 0.1))
	interact(b, "Use", {"prompt_key": &"prompt_light_switch", "toggle_flag": &"light_main", "set_flags": PackedStringArray(["light_on_once"]), "use_sound": click, "require_flags": PackedStringArray(["woke"])})
	b = use_body(sw, "KitchenSwitch", Vector3(-8.12, 1.13, -5.135), Vector3(0.04, 0.14, 0.1))
	interact(b, "Use", {"prompt_key": &"prompt_light_switch", "toggle_flag": &"light_kitchen", "use_sound": click, "require_flags": PackedStringArray(["woke"])})
	b = use_body(sw, "WashSwitch", Vector3(-8.215, 1.13, -5.095), Vector3(0.04, 0.14, 0.1))
	interact(b, "Use", {"prompt_key": &"prompt_light_switch", "toggle_flag": &"light_wash", "use_sound": click, "require_flags": PackedStringArray(["woke"])})
	b = use_body(sw, "GenkanSwitch", Vector3(-8.11, 1.13, -7.125), Vector3(0.04, 0.14, 0.1))
	interact(b, "Use", {"prompt_key": &"prompt_light_switch", "toggle_flag": &"light_genkan", "use_sound": click, "require_flags": PackedStringArray(["woke"])})

	# --- feed the cat ---
	var cat := node3d(ch, "CatFood")
	var food := carry(cat, carry_script, "FoodTin", Vector3(-7.08, 1.075, -4.66), Vector3(0.13, 0.04, 0.08),
		{"item_tag": &"cat_food", "prompt_key": &"prompt_take_food", "require_flags": lit, "pickup_sound": tin, "place_sound": tin})
	carry_fit(food, PP + "cat_food_cans/cat_food_cans.glb", 0.13)
	var bowl := fit(cat, PP + "pet_bowl_food/pet_bowl_food.glb", "FoodBowl", Vector3(-7.36, 0.0, -4.62), 0.2)
	lvl.set_editable_instance(bowl, true)
	for mi: Node in bowl.find_children("*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = not String(mi.name).begins_with("Sphere")
	var bb := use_body(cat, "FoodBowlUse", Vector3(-7.38, 0.12, -4.62), Vector3(0.24, 0.26, 0.22))
	var fill_food := interact(bb, "Fill", {"prompt_key": &"prompt_fill_bowl", "mode": 1, "hold_time": 2.4, "pour_tilt_deg": 75.0,
		"require_item": &"cat_food", "consume_item": true,
		"set_flags": PackedStringArray(["cat_food_in_bowl"]), "forbid_flags": PackedStringArray(["cat_food_in_bowl"]), "emit_event": &"cat_go_bowl",
		"hold_loop_sound": fs("496279_cat_eating"), "volume_db": -6.0, "thought_key": &"thought_cat_fed"})
	# the food: the same bowl model with only its kibble shown, inside a holder that grows from the bottom
	var food_in := node3d(cat, "FoodInBowl", Vector3(-7.36, 0.0, -4.62))
	var kib := instance(food_in, PP + "pet_bowl_food/pet_bowl_food.glb", "Kibble", Vector3.ZERO)
	kib.global_transform = bowl.global_transform
	lvl.set_editable_instance(kib, true)
	for mi: Node in kib.find_children("*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = String(mi.name).begins_with("Sphere")
	reactor(cat, "FoodShown", {"when_flags": PackedStringArray(["cat_food_in_bowl"]), "show_nodes": [NodePath("../" + str(cat.get_path_to(food_in)))]})
	food_in.visible = false
	var pv := scripted(Node.new(), "res://addons/jhorror_core/interaction/progress_visual.gd", {"scale_from": Vector3(1, 0.05, 1), "scale_to": Vector3.ONE, "keep_flag": &"cat_food_in_bowl"})
	add(cat, pv, "FoodPile")
	setp(pv, "interactable", pv.get_path_to(fill_food))
	setp(pv, "target", pv.get_path_to(food_in))
	var wbowl := fit(cat, PP + "pet_bowl/pet_bowl.glb", "WaterBowl", Vector3(-7.36, 0.0, -4.36), 0.2)
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.066
	disc.bottom_radius = 0.06
	disc.height = 0.005
	water.mesh = disc
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.25, 0.3, 0.33, 0.7)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.02
	water.material_override = wm
	water.position = Vector3(-7.36, 0.04, -4.36)
	water.visible = false
	add(cat, water, "WaterSurface")
	var wb := use_body(cat, "WaterBowlUse", Vector3(-7.38, 0.12, -4.38), Vector3(0.24, 0.26, 0.22))
	var fill_water := interact(wb, "Fill", {"prompt_key": &"prompt_fill_water", "mode": 1, "hold_time": 2.4, "pour_tilt_deg": 55.0,
		"require_item": &"jug", "require_flags": PackedStringArray(["jug_full"]),
		"set_flags": PackedStringArray(["water_filled"]), "clear_flags": PackedStringArray(["jug_full"]), "forbid_flags": PackedStringArray(["water_filled"]),
		"hold_loop_sound": tap_snd, "volume_db": -10.0, "hide_when_unavailable": true})
	var pvw := scripted(Node.new(), "res://addons/jhorror_core/interaction/progress_visual.gd", {"scale_from": Vector3(0.7, 1, 0.7), "scale_to": Vector3(1.05, 1, 1.05),
		"offset_from": Vector3(0, -0.03, 0), "offset_to": Vector3(0, 0.004, 0), "keep_flag": &"water_filled"})
	add(cat, pvw, "WaterRise")
	setp(pvw, "interactable", pvw.get_path_to(fill_water))
	setp(pvw, "target", pvw.get_path_to(water))
	reactor(cat, "WaterShown", {"when_flags": PackedStringArray(["water_filled"]), "show_nodes": [NodePath("../" + str(cat.get_path_to(water)))]})
	var jug := carry(cat, carry_script, "Jug", Vector3(-6.75, 1.075, -4.62), Vector3(0.28, 0.21, 0.17),
		{"item_tag": &"jug", "prompt_key": &"prompt_take_jug", "require_flags": lit, "pickup_sound": soft, "place_sound": soft, "hold_position": Vector3(0.16, -0.22, -0.45)}, 90.0)
	carry_visual(jug, PH + "jug_01/jug_01.gltf")
	var js := Node3D.new()
	js.position = spout_point(jug, 0.85)
	add(jug, scripted(js, "res://addons/jhorror_core/visuals/water_stream.gd", {"length": 0.35, "radius": 0.007}), "PourStream")
	jug.position.z = -4.45
	jug.position.x = -6.9
	# memo on the fridge door (Japanese, translated when read)
	note(cat, "MemoPaper", Vector3(-7.176, 0.95, -4.72), -90.0, Vector2(0.14, 0.17), &"memo_komugi", 22, -3.0)
	var mb := use_body(cat, "MemoUse", Vector3(-7.19, 0.95, -4.72), Vector3(0.04, 0.18, 0.15))
	interact(mb, "Read", {"prompt_key": &"prompt_read", "translation_key": &"memo_komugi"})

	# --- dishes ---
	var dish := node3d(ch, "Dishes")
	var dish_script := "res://game/scripts/dish.gd"
	var dirt := _dirt_material()
	var rack_path := SF + "dish_rack_with_dishes/scene.gltf"
	var parts := [["Plate1", "DishPlateA", Vector3(-6.98, 0.66, -5.36), 0.0], ["Plate2", "DishPlateB", Vector3(-6.98, 0.69, -5.36), 0.0],
		["Bowl", "DishBowl", Vector3(-6.98, 0.66, -5.36), 0.0], ["Cup", "DishCup", Vector3(-6.88, 0.66, -5.21), 0.0],
		["StrangeCup", "DishCup", Vector3(-7.08, 0.66, -5.49), 140.0]]
	# plates and bowl stacked in the sink, cups standing beside the stack (nothing cuts through anything)
	var stack_top := 0.66
	for p: Array in parts:
		var nm: String = p[0]
		var size := Vector3(0.2, 0.08, 0.2) if nm.begins_with("Plate") else Vector3(0.12, 0.12, 0.12)
		var d := carry(dish, dish_script, nm, p[2], size, {"item_tag": &"dish_dirty", "clean_tag": &"dish_clean", "dirt_material": dirt,
			"prompt_key": &"prompt_take_dish", "require_flags": lit, "pickup_sound": plate, "place_sound": plate2, "hold_position": Vector3(0.1, -0.2, -0.4)}, p[3])
		var v := carry_visual(d, rack_path, 1.0, 0.0, p[1])
		var stacked := nm.begins_with("Plate") or nm == "Bowl"
		if stacked:
			d.global_position.y = stack_top
		if nm.begins_with("Plate"):
			v.rotation_degrees.z = 90.0  # lying flat in the sink
		elif nm == "Bowl":
			v.rotation_degrees.x = 180.0  # the rack keeps it upside down; open side up in the sink
		var b2 := aabb_of(v)
		v.global_position += d.global_position - Vector3(b2.get_center().x, b2.position.y, b2.get_center().z)
		if stacked:
			stack_top = aabb_of(v).end.y - 0.003
		if nm == "StrangeCup":
			setp(d, "first_pickup_thought_key", &"thought_strange_cup")
			var dark := StandardMaterial3D.new()
			dark.albedo_color = Color(0.32, 0.12, 0.1)
			dark.roughness = 0.4
			for mi: Node in v.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = dark
	var rack := prop(dish, rack_path, "Rack", Vector3(-6.92, 0.85, -6.0), 90.0)  # its feet on the counter top (0.92)
	lvl.set_editable_instance(rack, true)
	for mi: Node in rack.find_children("*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = String(mi.name).begins_with("DishRack")
	var rb := use_body(dish, "RackUse", Vector3(-6.92, 0.98, -6.0), Vector3(0.36, 0.24, 0.44))
	var slots := [Vector3(-6.92, 0.95, -6.14), Vector3(-6.92, 0.95, -6.06), Vector3(-6.92, 0.95, -5.98), Vector3(-6.84, 0.95, -5.86), Vector3(-7.0, 0.95, -5.86)]
	var rots := [Vector3(0, 0, 75), Vector3(0, 0, 75), Vector3(0, 0, 75), Vector3.ZERO, Vector3.ZERO]
	for i in slots.size():
		var spot := scripted(Node3D.new(), "res://addons/jhorror_core/interaction/place_spot.gd", {}) as Node3D
		spot.position = slots[i]
		spot.rotation_degrees = Vector3(0, 0, 0)
		setp(spot, "accept_tags", PackedStringArray(["dish_clean"]))
		setp(spot, "prompt_key", &"prompt_rack")
		setp(spot, "add_counter", &"dishes_racked")
		setp(spot, "lock_items", true)
		setp(spot, "place_sound", plate2)
		add(dish, spot, "RackSlot%d" % i)
		setp(spot, "target_body", spot.get_path_to(rb))
	# tap + scrubbing on the faucet
	var tb := use_body(dish, "Faucet", Vector3(-6.86, 0.98, -5.31), Vector3(0.22, 0.2, 0.16))
	interact(tb, "Scrub", {"prompt_key": &"prompt_scrub", "mode": 2, "require_item": &"dish_dirty", "require_flags": PackedStringArray(["tap_on"]),
		"hold_loop_sound": fs("402166_washing_dishes"), "volume_db": -4.0, "pulse_sound": plate, "focus_carried": true, "focus_position": Vector3(0.0, -0.17, -0.42), "focus_rotation_deg": Vector3(62, 0, 0),
		"hand_tool": tool_scene(PP + "sponge/sponge.glb", "sponge_tool", 0.09), "hand_tool_offset": Vector3(0.02, -0.122, -0.36), "hand_tool_rotation_deg": Vector3(62, 20, 0)})
	interact(tb, "FillJug", {"prompt_key": &"prompt_fill_jug", "mode": 1, "hold_time": 2.2, "focus_carried": true, "require_item": &"jug",
		"require_flags": PackedStringArray(["tap_on"]), "forbid_flags": PackedStringArray(["jug_full", "water_filled"]),
		"set_flags": PackedStringArray(["jug_full"]), "volume_db": -6.0})
	interact(tb, "Tap", {"prompt_key": &"prompt_tap", "toggle_flag": &"tap_on", "use_sound": click, "require_flags": lit, "emit_event": &"tap_used"})
	var tap_loop := AudioStreamPlayer3D.new()
	tap_loop.bus = &"SFX"
	tap_loop.position = Vector3(-6.9, 0.85, -5.31)
	add(dish, tap_loop, "TapWater")
	reactor(tap_loop, "Running", {"when_flags": PackedStringArray(["tap_on"]), "sound": tap_snd, "loop_while_on": true, "volume_db": -8.0})
	var ks := Node3D.new()
	ks.position = Vector3(-6.955, 0.965, -5.31)
	add(dish, scripted(ks, "res://addons/jhorror_core/visuals/water_stream.gd", {"when_flags": PackedStringArray(["tap_on"]), "length": 0.2}), "KitchenWater")

	# --- laundry ---
	var lau := node3d(ch, "Laundry")
	# laundry basket out on the balcony, just right of the door: take the washing down straight into it
	var crate := fit(lau, PH + "wicker_basket_01/wicker_basket_01.gltf", "Basket", Vector3(-7.05, 0.0, 0.45), 0.44, 90.0)
	var cbox := aabb_of(crate)
	var cb := use_body(lau, "BasketUse", cbox.get_center() + Vector3(0, 0.05, 0), cbox.size + Vector3(0.04, 0.12, 0.04))
	for i in 3:
		var nm: String = ["Shirt", "Towel", "Socks"][i]
		var at := Vector3(-8.6 + i * 0.55, [1.15, 1.27, 1.62][i], 0.75)
		var sz: Vector3 = [Vector3(0.5, 0.5, 0.1), Vector3(0.36, 0.5, 0.08), Vector3(0.32, 0.22, 0.06)][i]
		var item := carry(lau, "res://game/scripts/laundry_item.gd", nm, at, sz, {"item_tag": &"laundry", "prompt_key": &"prompt_take_laundry", "pickup_sound": cloth, "place_sound": cloth2,
			"hold_position": Vector3(0.0, -0.3, -0.5)})
		match nm:
			"Shirt":
				var hanger := carry_fit(item, PP + "clothes_hanger/clothes_hanger.glb", 0.42)
				hanger.position.y += 0.45
				var shirt := fit(item, PP + "tshirt/tshirt.glb", "Shirt", item.global_position, 0.52, 0.0, 1, mats["shirt"])
			"Towel":
				carry_fit(item, PP + "towel_rack/towel_rack.glb", 0.6, 90.0, 1)
			"Socks":
				carry_fit(item, PP + "socks/socks.glb", 0.3, 0.0, -1, mats["sock"])
				for k in 3:
					fit(item, PP + "clothespin/clothespin.glb", "Peg%d" % k, item.global_position + Vector3(-0.1 + k * 0.1, 0.2, 0), 0.06, 90.0, -1, null, "", Vector3(90, 0, 0))
		# folded version, shown once the item lies in the basket
		var hanging: Array[NodePath] = []
		for c: Node in item.get_children():
			if c is Node3D and c.name != "Pick":
				hanging.append(NodePath(String(c.name)))
		var folded: Node3D
		match nm:
			"Shirt":
				folded = fit(item, PP + "tshirt_folded/tshirt_folded.glb", "Folded", item.global_position, 0.3, 0.0, -1, mats["shirt"])
			"Towel":
				folded = fit(item, PP + "towels_folded/towels_folded.glb", "Folded", item.global_position, 0.3, 0.0, 2)
			"Socks":
				folded = fit(item, PP + "socks/socks.glb", "Folded", item.global_position, 0.16, 0.0, -1, mats["sock"], "", Vector3(90, 0, 0))
		folded.visible = false
		setp(item, "folded_node", NodePath("Folded"))
		setp(item, "hanging_nodes", hanging)
		var spot := scripted(Node3D.new(), "res://addons/jhorror_core/interaction/place_spot.gd", {}) as Node3D
		spot.position = Vector3(cbox.get_center().x, cbox.position.y + 0.04 + i * 0.045, cbox.get_center().z - 0.08 + i * 0.08)
		setp(spot, "accept_tags", PackedStringArray(["laundry"]))
		setp(spot, "prompt_key", &"prompt_put_basket")
		setp(spot, "add_counter", &"laundry_in")
		setp(spot, "lock_items", true)
		setp(spot, "place_sound", cloth2)
		add(lau, spot, "BasketSlot%d" % i)
		setp(spot, "target_body", spot.get_path_to(cb))
	var dob := use_body(lau, "BalconyDoorUse", Vector3(-7.62, 1.0, 0.09), Vector3(1.7, 1.9, 0.28))  # wraps the door collision so it can be used from both sides
	interact(dob, "Slide", {"prompt_key": &"prompt_balcony", "toggle_flag": &"balcony_open", "use_sound": sfx(KN + "rpg_audio/Audio/doorOpen_1.ogg"), "require_flags": PackedStringArray(["woke"])})

	# --- eat: kettle on the fridge, cup noodles on the counter, eat at the desk ---
	var eat := node3d(ch, "Eat")
	var kettle := carry(eat, carry_script, "Kettle", Vector3(-6.92, 1.07, -4.88), Vector3(0.2, 0.22, 0.24),
		{"item_tag": &"kettle", "prompt_key": &"prompt_take_kettle", "require_flags": PackedStringArray(["kettle_boiled"]), "pickup_sound": soft, "place_sound": soft,
		"hold_position": Vector3(0.14, -0.24, -0.45)}, -90.0)
	carry_visual(kettle, PH + "vintage_electric_kettle/vintage_electric_kettle.gltf", 0.75)
	var kst := Node3D.new()
	kst.position = spout_point(kettle, 0.35)
	add(kettle, scripted(kst, "res://addons/jhorror_core/visuals/water_stream.gd", {"length": 0.3, "radius": 0.006, "tint": Color(0.85, 0.88, 0.9, 0.45)}), "PourStream")
	interact(kettle.get_node("Pick"), "SwitchOn", {"prompt_key": &"prompt_kettle", "set_flags": PackedStringArray(["kettle_on"]), "forbid_flags": PackedStringArray(["kettle_on"]), "require_flags": lit, "use_sound": click})
	kettle.get_node("Pick").move_child(kettle.get_node("Pick/SwitchOn"), 0)
	var boil := AudioStreamPlayer3D.new()
	boil.bus = &"SFX"
	boil.position = Vector3(-6.92, 1.15, -4.88)
	add(eat, boil, "KettleBoil")
	reactor(boil, "Boiling", {"when_flags": PackedStringArray(["kettle_on"]), "unless_flags": PackedStringArray(["kettle_boiled"]), "sound": fs("126039_kettle_boiling"), "loop_while_on": true, "volume_db": -4.0})
	var kt := scripted(Node.new(), "res://addons/jhorror_core/story/flag_timer.gd")
	setp(kt, "start_flag", &"kettle_on")
	setp(kt, "done_flag", &"kettle_boiled")
	setp(kt, "seconds", 25.0)
	setp(kt, "thought_key", &"thought_kettle_boiled")
	setp(kt, "done_sound", click)
	add(eat, kt, "KettleTimer")
	var nt := scripted(Node.new(), "res://addons/jhorror_core/story/flag_timer.gd")
	setp(nt, "start_flag", &"noodles_filled")
	setp(nt, "done_flag", &"noodles_ready")
	setp(nt, "seconds", 45.0)
	setp(nt, "thought_key", &"thought_noodles_ready")
	add(eat, nt, "NoodleTimer")
	var nood := carry(eat, carry_script, "CupNoodles", Vector3(-6.94, 0.92, -5.67), Vector3(0.16, 0.07, 0.16),
		{"item_tag": &"noodles", "prompt_key": &"prompt_take_noodles", "require_flags": lit, "forbid_flags": PackedStringArray(["ate"]), "pickup_sound": soft, "place_sound": soft})
	var pour := interact(nood.get_node("Pick"), "Pour", {"prompt_key": &"prompt_pour", "mode": 1, "hold_time": 2.6, "pour_tilt_deg": 50.0, "require_item": &"kettle",
		"require_flags": PackedStringArray(["kettle_boiled"]), "forbid_flags": PackedStringArray(["noodles_filled"]), "set_flags": PackedStringArray(["noodles_filled"]),
		"hold_loop_sound": tap_snd, "volume_db": -12.0, "thought_key": &"thought_noodles_wait", "emit_event": &"poured"})
	carry_fit(nood, PP + "ramen/ramen.glb", 0.15)
	# after eating, the bowl is put away
	reactor(nood, "Finished", {"when_flags": PackedStringArray(["ate"]), "hide_nodes": [NodePath("../Visual")]})
	var nsteam := GPUParticles3D.new()
	nsteam.amount = 14
	nsteam.lifetime = 2.2
	nsteam.position = Vector3(0, 0.07, 0)
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	spm.emission_sphere_radius = 0.04
	spm.direction = Vector3.UP
	spm.spread = 12.0
	spm.initial_velocity_min = 0.04
	spm.initial_velocity_max = 0.08
	spm.gravity = Vector3(0, 0.02, 0)
	spm.scale_min = 0.6
	spm.scale_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.25, Color(1, 1, 1, 0.22))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	spm.color_ramp = ft
	nsteam.process_material = spm
	var steam_q := QuadMesh.new()
	steam_q.size = Vector2(0.06, 0.06)
	var stm := StandardMaterial3D.new()
	stm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	stm.vertex_color_use_as_albedo = true
	var soft_dot := GradientTexture2D.new()
	soft_dot.fill = GradientTexture2D.FILL_RADIAL
	soft_dot.fill_from = Vector2(0.5, 0.5)
	soft_dot.fill_to = Vector2(1.0, 0.5)
	var sg := Gradient.new()
	sg.set_color(0, Color(1, 1, 1, 1))
	sg.set_color(1, Color(1, 1, 1, 0))
	soft_dot.gradient = sg
	stm.albedo_texture = soft_dot
	steam_q.material = stm
	nsteam.draw_pass_1 = steam_q
	nsteam.visible = false
	add(nood, nsteam, "Steam")
	reactor(nood, "Steaming", {"when_flags": PackedStringArray(["noodles_filled"]), "unless_flags": PackedStringArray(["ate"]), "show_nodes": [NodePath("../Steam")]})
	var broth := MeshInstance3D.new()
	var bd := CylinderMesh.new()
	bd.top_radius = 0.06
	bd.bottom_radius = 0.05
	bd.height = 0.003
	broth.mesh = bd
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.62, 0.42, 0.2, 0.55)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.roughness = 0.15
	broth.material_override = bm
	broth.position = Vector3(0, 0.062, 0)
	broth.visible = false
	add(nood, broth, "Broth")
	reactor(nood, "BrothShown", {"when_flags": PackedStringArray(["noodles_filled"]), "unless_flags": PackedStringArray(["ate"]), "show_nodes": [NodePath("../Broth")]})
	var pvb := scripted(Node.new(), "res://addons/jhorror_core/interaction/progress_visual.gd", {"scale_from": Vector3(0.6, 1, 0.6), "scale_to": Vector3(1.05, 1, 1.05),
		"offset_from": Vector3(0, -0.018, 0), "offset_to": Vector3(0, 0.0, 0), "keep_flag": &"noodles_filled"})
	add(nood, pvb, "BrothRise")
	setp(pvb, "interactable", pvb.get_path_to(pour))
	setp(pvb, "target", NodePath("../Broth"))
	interact(nood.get_node("Pick"), "Eat", {"prompt_key": &"prompt_eat", "mode": 4, "mash_presses": 8, "mash_decay": 0.08, "require_flags": PackedStringArray(["noodles_on_table", "noodles_ready"]),
		"forbid_flags": PackedStringArray(["ate"]), "set_flags": PackedStringArray(["ate"]), "emit_event": &"eating", "pulse_sound": load(FS + "382576_slurping_ramen/slurp_no_voices.ogg"), "volume_db": -4.0, "thought_key": &"thought_ate"})
	# the eat interactable must be checked before "pick up": move it first in the target list
	nood.get_node("Pick").move_child(nood.get_node("Pick/Eat"), 0)
	nood.get_node("Pick").move_child(nood.get_node("Pick/Pour"), 0)
	var desk_b := use_body(eat, "DeskTop", Vector3(-9.1, 0.78, -0.55), Vector3(0.34, 0.06, 0.34))
	var ds := scripted(Node3D.new(), "res://addons/jhorror_core/interaction/place_spot.gd", {}) as Node3D
	ds.position = Vector3(-9.1, 0.755, -0.55)
	setp(ds, "accept_tags", PackedStringArray(["noodles"]))
	setp(ds, "prompt_key", &"prompt_put_table")
	setp(ds, "set_flags", PackedStringArray(["noodles_on_table"]))
	setp(ds, "place_sound", soft)
	add(eat, ds, "DeskSpot")
	setp(ds, "target_body", ds.get_path_to(desk_b))

	# --- wash face and brush teeth ---
	var wash := node3d(ch, "Wash")
	var sb := use_body(wash, "Basin", Vector3(-9.15, 0.88, -5.56), Vector3(0.4, 0.08, 0.4))
	var _wf := interact(sb, "WashFace", {"prompt_key": &"prompt_wash_face", "mode": 4, "mash_presses": 5, "mash_decay": 0.1, "set_flags": PackedStringArray(["face_washed"]),
		"forbid_flags": PackedStringArray(["face_washed"]), "require_flags": lit, "hold_loop_sound": tap_snd, "volume_db": -6.0, "pulse_sound": soft, "pulse_event": &"hud_splash"})
	var ws := Node3D.new()
	ws.position = Vector3(-9.17, 0.9, -5.555)
	add(wash, scripted(ws, "res://addons/jhorror_core/visuals/water_stream.gd", {"length": 0.16}), "BasinWater")
	var steam := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.58, 0.75)
	steam.mesh = q
	var sm := StandardMaterial3D.new()
	var n := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	n.noise = fn
	sm.albedo_texture = n
	sm.albedo_color = Color(0.9, 0.92, 0.92, 0.55)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.roughness = 1.0
	steam.material_override = sm
	steam.position = Vector3(-9.282, 1.495, -5.56)
	steam.rotation_degrees.y = 90.0
	steam.visible = false
	add(wash, steam, "MirrorSteam")
	reactor(wash, "Steam", {"when_flags": PackedStringArray(["face_washed"]), "show_nodes": [NodePath("../" + str(wash.get_path_to(steam)))]})
	var cup := node3d(wash, "BrushCup", Vector3(-9.24, 0.87, -5.33))
	fit(cup, PP + "toothbrush_cup/toothbrush_cup.glb", "Cup", cup.global_position, 0.1, 0.0, 1)
	fit(cup, PP + "toothbrush/toothbrush.glb", "BrushBlue", cup.global_position + Vector3(0.008, 0.02, 0.006), 0.19, 0.0, 1, mats["brush_blue"], "", Vector3(-80, 0, 8))
	fit(cup, PP + "toothbrush/toothbrush.glb", "BrushPink", cup.global_position + Vector3(-0.008, 0.02, -0.006), 0.19, 0.0, 1, mats["brush_pink"], "", Vector3(-80, 0, -10))
	var cub := use_body(cup, "Use", Vector3(0, 0.1, 0), Vector3(0.12, 0.22, 0.12))
	interact(cub, "Brush", {"prompt_key": &"prompt_brush", "mode": 2, "hold_time": 2.5, "set_flags": PackedStringArray(["teeth_brushed"]),
		"forbid_flags": PackedStringArray(["teeth_brushed"]), "require_flags": lit, "thought_key": &"thought_two_brushes", "hold_loop_sound": tap_snd, "volume_db": -14.0,
		"pulse_sound": sfx(KN + "interface_sounds/Audio/scratch_002.ogg"),
		"hand_tool": tool_scene(PP + "toothbrush/toothbrush.glb", "toothbrush_tool", 0.17, mats["brush_blue"]), "hand_tool_offset": Vector3(0.04, -0.11, -0.3), "hand_tool_rotation_deg": Vector3(0, 60, 15)})

	var ws2 := Node3D.new()
	ws2.position = Vector3(-9.17, 0.9, -5.555)
	add(wash, scripted(ws2, "res://addons/jhorror_core/visuals/water_stream.gd", {"length": 0.16}), "BasinWaterBrush")
	setp(ws2, "interactable", ws2.get_path_to(cub.get_node("Brush")))
	setp(ws, "interactable", ws.get_path_to(sb.get_node("WashFace")))

	# --- rubbish ---
	var rub := node3d(ch, "Rubbish")
	var bag := carry(rub, carry_script, "Bag", Vector3(-6.95, 0.0, -6.75), Vector3(0.5, 0.45, 0.45),
		{"item_tag": &"rubbish", "prompt_key": &"prompt_take_bag", "require_flags": PackedStringArray(["bag_tied"]), "pickup_sound": sfx(FS + "339961_plastic_bag_rustle/" + _first_file(FS + "339961_plastic_bag_rustle")), "place_sound": soft,
		"hold_position": Vector3(0.15, -0.6, -0.5)})
	carry_visual(bag, PH + "trashbag/trashbag.gltf", 0.8)
	interact(bag.get_node("Pick"), "Tie", {"prompt_key": &"prompt_tie_bag", "mode": 4, "mash_presses": 5, "mash_decay": 0.12, "set_flags": PackedStringArray(["bag_tied"]),
		"forbid_flags": PackedStringArray(["bag_tied"]), "require_flags": lit, "thought_key": &"thought_rubbish_tied", "pulse_sound": sfx(KN + "rpg_audio/Audio/cloth4.ogg")})
	bag.get_node("Pick").move_child(bag.get_node("Pick/Tie"), 0)
	var gb := use_body(rub, "DoorFloor", Vector3(-7.95, 0.2, -7.5), Vector3(0.4, 0.4, 0.5))
	var rs := scripted(Node3D.new(), "res://addons/jhorror_core/interaction/place_spot.gd", {}) as Node3D
	rs.position = Vector3(-7.95, 0.0, -7.55)
	setp(rs, "accept_tags", PackedStringArray(["rubbish"]))
	setp(rs, "prompt_key", &"prompt_leave_bag")
	setp(rs, "set_flags", PackedStringArray(["rubbish_out"]))
	setp(rs, "lock_items", true)
	setp(rs, "place_sound", soft)
	add(rub, rs, "BagSpot")
	setp(rs, "target_body", rs.get_path_to(gb))

	# --- get dressed and pack ---
	var dr := node3d(ch, "Dress")
	# the work shirt hangs on the closet front, on a hanger hooked over the door top
	var uni := node3d(dr, "Uniform", Vector3(-8.62, 1.32, -3.47))
	var uh := fit(uni, PP + "clothes_hanger/clothes_hanger.glb", "Hanger", uni.global_position, 0.42)
	uh.position.y += 0.45
	fit(uni, PP + "tshirt/tshirt.glb", "Shirt", uni.global_position, 0.52, 0.0, 1, mats["uniform"])
	var clb := use_body(dr, "UniformUse", Vector3(-8.62, 1.6, -3.45), Vector3(0.55, 0.75, 0.12))
	reactor(dr, "UniformTaken", {"when_flags": PackedStringArray(["dressed"]), "hide_nodes": [NodePath("../Uniform")]})
	interact(clb, "Uniform", {"prompt_key": &"prompt_uniform", "mode": 1, "hold_time": 2.0, "set_flags": PackedStringArray(["dressed"]),
		"forbid_flags": PackedStringArray(["dressed"]), "require_flags": lit, "emit_event": &"dressing", "thought_key": &"thought_dressed", "hold_loop_sound": cloth})
	var bag2 := node3d(dr, "WorkBag", Vector3(-8.7, 0.0, -1.05), 20.0)
	fit(bag2, PP + "backpack/backpack.glb", "Backpack", bag2.global_position, 0.38, 20.0, 1, mats["bag"])
	var wbb := use_body(bag2, "Use", Vector3(0, 0.15, 0), Vector3(0.42, 0.32, 0.2))
	var items := [["Wallet", Vector3(0.11, 0.03, 0.09), Vector3(-9.15, 0.755, -0.2)], ["NameTag", Vector3(0.09, 0.02, 0.06), Vector3(-8.98, 0.755, -0.14)],
		["Keys", Vector3(0.08, 0.02, 0.05), Vector3(-8.97, 0.755, -0.32)]]
	for i in items.size():
		var it: Array = items[i]
		var c := carry(dr, carry_script, it[0], it[2], it[1], {"item_tag": &"pack_item", "prompt_key": &"prompt_take_item", "require_flags": lit,
			"pickup_sound": sfx(KN + "rpg_audio/Audio/handleSmallLeather.ogg") if i != 2 else sfx(KN + "rpg_audio/Audio/handleCoins.ogg"), "place_sound": cloth2})
		match String(it[0]):
			"Wallet":
				carry_fit(c, PP + "wallet/wallet.glb", 0.11, 0.0, -1, null, "", Vector3(-90, 0, 0))
			"NameTag":
				carry_fit(c, PP + "id_card/id_card.glb", 0.085, 0.0, -1, mats["card"], "", Vector3(0, 0, 90))
			"Keys":
				carry_fit(c, PP + "key/key.glb", 0.07, 30.0)
		var spot := scripted(Node3D.new(), "res://addons/jhorror_core/interaction/place_spot.gd", {}) as Node3D
		spot.position = Vector3(-0.08 + i * 0.08, 0.12, 0.0)
		setp(spot, "accept_tags", PackedStringArray(["pack_item"]))
		setp(spot, "prompt_key", &"prompt_put_in_bag")
		setp(spot, "add_counter", &"packed")
		setp(spot, "lock_items", true)
		setp(spot, "place_sound", cloth2)
		add(bag2, spot, "BagSlot%d" % i)
		setp(spot, "target_body", spot.get_path_to(wbb))

	# --- TV (optional): late local news ---
	var tv := Node3D.new()
	tv.position = Vector3(-6.938, 0.84, -2.56)
	tv.rotation_degrees.y = -90.0
	var footage: Array[VideoStream] = [load("res://game/assets/wikimedia/aquarium_clip/aquarium.ogv")]
	add(ch, scripted(tv, "res://game/scripts/tv.gd", {"jp_font": load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf"), "videos": footage,
		"hum_sound": sfx("res://game/assets/itch/psx_horror_pack/Soundtracks/Ambience/AMBIENCE WHITE NOISE.wav"),
		"glitch_sound": sfx("res://game/assets/itch/threshold/STING/STING_03.wav")}), "TV")
	var tvb := use_body(ch, "TVUse", Vector3(-6.95, 0.84, -2.56), Vector3(0.12, 0.5, 0.88))
	interact(tvb, "Toggle", {"prompt_key": &"prompt_tv", "toggle_flag": &"tv_on", "require_flags": PackedStringArray(["woke"]),
		"use_sound": sfx(KN + "interface_sounds/Audio/switch_005.ogg")})

	# --- PC on the desk (optional) ---
	var pc := Node3D.new()
	pc.position = Vector3(-9.285, 1.0, -0.9)
	pc.rotation_degrees.y = 90.0
	add(ch, scripted(pc, "res://game/scripts/tv.gd", {"jp_font": load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf"),
		"on_flag": &"pc_on", "screen_size": Vector2(0.4, 0.23), "story_keys": PackedStringArray(["pc_line_1", "pc_line_2", "pc_line_3"]),
		"channel_key": &"pc_title", "glitch_enabled": false, "ticker_enabled": false, "seconds_per_story": 7.0,
		"bg_color": Color(0.1, 0.12, 0.14), "bar_color": Color(0.2, 0.32, 0.5), "light_color": Color(0.7, 0.8, 1.0), "light_strength": 0.45,
		"hum_sound": fs("413566_fridge_hum")}), "PC")
	var pcb := use_body(ch, "PCUse", Vector3(-9.28, 0.98, -0.9), Vector3(0.12, 0.34, 0.46))
	interact(pcb, "Toggle", {"prompt_key": &"prompt_pc", "toggle_flag": &"pc_on", "require_flags": PackedStringArray(["woke"]),
		"use_sound": sfx(KN + "interface_sounds/Audio/click_003.ogg")})

	# --- leave: shoes, peephole, door ---
	var lv := node3d(ch, "Leave")
	var shoes := node3d(lv, "Shoes", Vector3(-7.62, 0.0, -7.6))
	fit(shoes, PP + "shoes/shoes.glb", "ShoesModel", shoes.global_position, 0.28, 180.0, -1, mats["shoe"])
	var shb := use_body(shoes, "Use", Vector3(0, 0.07, 0), Vector3(0.3, 0.16, 0.32))
	interact(shb, "Wear", {"prompt_key": &"prompt_shoes", "mode": 1, "hold_time": 1.5, "require_flags": PackedStringArray(["chores_done"]), "hide_when_unavailable": false,
		"unavailable_thought_key": &"thought_not_ready", "set_flags": PackedStringArray(["shoes_on"]), "forbid_flags": PackedStringArray(["shoes_on"]), "thought_key": &"thought_shoes", "hold_loop_sound": cloth})
	reactor(shoes, "Worn", {"when_flags": PackedStringArray(["shoes_on"]), "hide_nodes": [NodePath("../ShoesModel")]})
	var hb := use_body(lv, "DoorHandle", Vector3(-7.45, 1.0, -7.9), Vector3(0.14, 0.3, 0.08))
	interact(hb, "Open", {"prompt_key": &"prompt_door", "mode": 1, "hold_time": 1.2, "require_flags": PackedStringArray(["shoes_on"]), "hide_when_unavailable": false,
		"unavailable_thought_key": &"thought_not_ready", "forbid_flags": PackedStringArray(["left"]), "emit_event": &"leave_door", "use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	var peep := use_body(lv, "Peephole", Vector3(-7.74, 1.45, -7.9), Vector3(0.12, 0.12, 0.06))
	interact(peep, "Look", {"prompt_key": &"prompt_peephole", "require_flags": PackedStringArray(["beat:intercom"]), "forbid_flags": PackedStringArray(["peeked"]),
		"set_flags": PackedStringArray(["peeked"]), "emit_event": &"peephole"})
	var chime := AudioStreamPlayer3D.new()
	chime.bus = &"SFX"
	chime.position = Vector3(-8.12, 1.36, -5.13)
	chime.unit_size = 4.0
	add(lv, chime, "IntercomChime")
	reactor(chime, "Ring", {"when_flags": PackedStringArray(["beat:intercom"]), "sound": fs("555016_doorbell_chime"), "volume_db": 0.0})
	return ch


func _first_file(dir: String) -> String:
	for f: String in DirAccess.open(dir).get_files():
		if not f.ends_with(".import") and not f.ends_with(".txt"):
			return f
	return ""


# --------------------------------------------------------------------------- cat

func _cat() -> Node3D:
	var c := node3d(lvl, "Cat")
	var spots := node3d(c, "Spots")
	var sp_idle := node3d(spots, "OnSofa", Vector3(-8.88, 0.31, -2.8), 140.0)
	var sp_bowl := node3d(spots, "AtBowl", Vector3(-7.62, 0.0, -4.55), 90.0)
	var sp_door := node3d(spots, "AtDoor", Vector3(-7.75, 0.0, -6.95), 180.0)
	var sp_end := node3d(spots, "Watching", Vector3(-7.7, 0.0, -4.75), 180.0)
	# floor route off the sofa and through the gap at the end of the low wall
	var exit_pts: Array[Vector3] = [Vector3(-8.3, 0.0, -3.2), Vector3(-7.9, 0.0, -3.22), Vector3(-7.88, 0.0, -4.0)]
	var exits: Array[NodePath] = []
	var cat := Node3D.new()
	add(c, scripted(cat, "res://game/scripts/cat.gd"), "Mochi")
	var model_cat := instance(cat, SF + "black_cat_psx/scene.gltf", "Model", Vector3.ZERO)
	setp(cat, "spot_idle", cat.get_path_to(sp_idle))
	setp(cat, "spot_bowl", cat.get_path_to(sp_bowl))
	setp(cat, "spot_door", cat.get_path_to(sp_door))
	setp(cat, "spot_end", cat.get_path_to(sp_end))
	for k in exit_pts.size():
		var ep := node3d(spots, "SofaExit%d" % (k + 1), exit_pts[k], 0.0)
		exits.append(cat.get_path_to(ep))
	setp(cat, "sofa_exit", exits)
	setp(cat, "eat_sound", fs("496279_cat_eating"))
	setp(cat, "purr_sound", fs("508688_cat_purring_loop"))
	setp(cat, "meow_sounds", [fs("110011_cat_meow"), fs("508686_cat_high_meows")])
	cat.global_transform = sp_idle.global_transform
	var pet := use_body(cat, "Pet", Vector3(0, 0.15, 0), Vector3(0.22, 0.3, 0.45))
	interact(pet, "Pet", {"prompt_key": &"prompt_pet_cat", "mode": 1, "hold_time": 2.0, "require_flags": PackedStringArray(["cat_food_in_bowl"]),
		"set_flags": PackedStringArray(["cat_petted"]), "thought_key": &"thought_cat_purr"})
	var _unused := model_cat
	return cat


# --------------------------------------------------------------------------- zones and markers

func _zone(parent: Node, id: String, from: Vector3, to: Vector3) -> void:
	var z := scripted(Area3D.new(), "res://addons/jhorror_core/story/zone_trigger.gd", {"zone_id": StringName(id)}) as Area3D
	z.collision_layer = L_ZONE
	z.collision_mask = 1
	z.position = (from + to) * 0.5
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = (to - from).abs()
	cs.shape = bs
	cs.name = "Shape"
	z.add_child(cs)
	add(parent, z, "Zone_" + id)


func _zones() -> void:
	var z := node3d(lvl, "Zones")
	_zone(z, "main", Vector3(-9.44, 0, -4.15), Vector3(-6.64, 2.3, 0.0))
	_zone(z, "kitchen", Vector3(-8.14, 0, -7.15), Vector3(-6.64, 2.3, -4.15))
	_zone(z, "wash", Vector3(-9.44, 0, -6.05), Vector3(-8.2, 2.3, -5.24))
	_zone(z, "genkan", Vector3(-8.14, 0, -7.95), Vector3(-6.44, 2.3, -7.15))
	_zone(z, "balcony", Vector3(-9.64, 0, 0.16), Vector3(-6.44, 2.3, 1.13))


func _marker(parent: Node, nm: String, pos: Vector3, yaw: float) -> Marker3D:
	var m := Marker3D.new()
	m.position = pos
	m.rotation_degrees.y = yaw
	return add(parent, m, nm) as Marker3D


var m_wake: Marker3D
var m_stand: Marker3D
var m_look: Marker3D


func _markers() -> void:
	var m := node3d(lvl, "Markers")
	m_wake = _marker(m, "Spawn_Bed", Vector3(-7.25, 0.8, -0.45), 180.0)
	m_stand = _marker(m, "Spawn_Stand", Vector3(-8.3, 0.0, -0.75), 0.0)
	m_look = _marker(m, "EndLookTarget", Vector3(-7.7, 0.25, -4.75), 0.0)
	# camera positions for screenshots and quick testing (--dev-marker=<name>)
	_marker(m, "Shot_Room", Vector3(-7.4, 0.0, -3.7), 160.0)
	_marker(m, "Shot_Desk", Vector3(-8.2, 0.0, -2.0), 145.0)
	_marker(m, "Shot_Bed", Vector3(-8.6, 0.0, -2.6), -150.0)
	_marker(m, "Shot_Kitchen", Vector3(-7.7, 0.0, -4.5), 180.0)
	_marker(m, "Shot_Sink", Vector3(-7.65, 0.0, -5.4), -90.0)
	_marker(m, "Shot_Corridor", Vector3(-7.7, 0.0, -7.4), 180.0 + 180.0)
	_marker(m, "Shot_Wash", Vector3(-8.5, 0.0, -5.45), 90.0)
	_marker(m, "Shot_Genkan", Vector3(-7.7, 0.0, -6.4), 0.0)
	_marker(m, "Shot_Basin", Vector3(-8.45, 0.0, -5.56), 90.0)
	_marker(m, "Shot_Counter", Vector3(-7.75, 0.0, -5.35), -90.0)
	_marker(m, "Shot_Phone", Vector3(-7.9, 0.0, -0.95), -90.0)
	_marker(m, "Shot_Laundry", Vector3(-8.0, 0.0, -0.4), 180.0)
	_marker(m, "Shot_CatBowls", Vector3(-7.75, 0.0, -4.0), -32.0)
	_marker(m, "Shot_Basket", Vector3(-8.2, 0.0, -2.4), -126.0)
	_marker(m, "Shot_Closet", Vector3(-8.5, 0.0, -2.2), 0.0)
	_marker(m, "Shot_Shoes", Vector3(-7.75, 0.0, -6.7), 0.0)
	_marker(m, "Shot_TV", Vector3(-8.3, 0.0, -2.45), -90.0)
	_marker(m, "Shot_Balcony", Vector3(-7.9, 0.0, 0.7), 0.0)
	_marker(m, "Shot_FromBalcony", Vector3(-8.0, 0.0, 0.9), 180.0 + 180.0)


# --------------------------------------------------------------------------- systems

func _line(style: int, text_key: String, speaker: String = "", ja: bool = false, delay: float = 0.0, sound: AudioStream = null, dur: float = 4.0) -> Resource:
	var l := res_new("res://addons/jhorror_core/dialogue/dialogue_line.gd")
	l.set("style", style)
	l.set("text_key", StringName(text_key))
	l.set("speaker_key", StringName(speaker))
	l.set("show_japanese", ja)
	l.set("delay_before", delay)
	l.set("sound", sound)
	l.set("duration", dur)
	return l


func _beat(id: String, cfg: Dictionary) -> Resource:
	var b := res_new("res://addons/jhorror_core/story/story_beat.gd")
	b.set("id", StringName(id))
	for k: String in cfg:
		b.set(k, cfg[k])
	return save_res(b, DATA + "beat_%s.tres" % id)


func _task(id: String, order: int, title: String, done: Array, counts: Dictionary = {}, optional: bool = false, after: Array = ["woke"]) -> Resource:
	var t := res_new("res://addons/jhorror_core/tasks/task.gd")
	t.set("id", StringName(id))
	t.set("order", order)
	t.set("title_key", StringName(title))
	t.set("done_flags", PackedStringArray(done))
	t.set("done_counts", counts)
	t.set("optional", optional)
	t.set("visible_after_flags", PackedStringArray(after))
	t.set("hint_targets", PackedStringArray(HINTS.get(id, [])))
	return save_res(t, DATA + "task_%s.tres" % id)


func _preset(nm: String, key: String, cfg: Dictionary) -> Resource:
	var p := res_new("res://addons/jhorror_core/visuals/retro_preset.gd")
	p.set("name_key", StringName(key))
	for k: String in cfg:
		p.set(k, cfg[k])
	return save_res(p, DATA + "retro_%s.tres" % nm)


func _systems(_chores: Node3D, _cat_node: Node3D) -> void:
	# player
	var player := instance(lvl, "res://addons/jhorror_core/player/fp_player.tscn", "Player", m_stand.position, 0.0)
	lvl.set_editable_instance(player, true)
	player_cfg = {"phone_light_flag": &"has_phone", "phone_light_sound": sfx(KN + "interface_sounds/Audio/click_002.ogg")}
	var steps := res_new("res://addons/jhorror_core/audio/footstep_set.gd")
	var surf := {}
	for s: String in ["wood", "concrete", "carpet"]:
		var arr: Array[AudioStream] = []
		for i in 5:
			arr.append(sfx(KN + "impact_sounds/Audio/footstep_%s_00%d.ogg" % [s, i]))
		surf[StringName(s)] = arr
	steps.set("surfaces", surf)
	steps.set("default_surface", &"wood")
	steps.set("volume_db", -14.0)
	player_steps = save_res(steps, DATA + "footsteps.tres")

	# tasks
	var tl := res_new("res://addons/jhorror_core/tasks/task_list.gd")
	tl.set("title_key", &"note_title")
	tl.set("all_done_flag", &"chores_done")
	var tasks: Array = [
		_task("light", 1, "task_light", ["light_on_once"]),
		_task("cat", 2, "task_cat", ["cat_food_in_bowl", "water_filled"]),
		_task("dishes", 3, "task_dishes", [], {&"dishes_racked": 5}),
		_task("laundry", 4, "task_laundry", [], {&"laundry_in": 3}),
		_task("eat", 5, "task_eat", ["ate"]),
		_task("teeth", 6, "task_teeth", ["face_washed", "teeth_brushed"]),
		_task("rubbish", 7, "task_rubbish", ["rubbish_out"]),
		_task("post", 8, "task_post", ["post_read"]),
		_task("page", 8, "task_page", ["page_read"]),
		_task("dress", 9, "task_dress", ["dressed"], {&"packed": 3}),
		_task("leave", 10, "task_leave", ["left"], {}, true, ["chores_done"]),
	]
	# later nights at home are short: only some chores are on that night's list (apartment_level.night_jobs)
	for t: Resource in tasks:
		if String(t.get("id")) in ["dishes", "laundry", "eat", "teeth", "rubbish", "post", "page"]:
			t.set("pooled", true)
			save_res(t, t.resource_path)
	level_cfg["night_jobs"] = {
		1: PackedStringArray(["dishes", "laundry", "eat", "teeth", "rubbish"]),
		2: PackedStringArray(["teeth", "post"]),
		3: PackedStringArray(["dishes", "eat"]),
		4: PackedStringArray(["rubbish", "page"]),
		5: PackedStringArray([]),
	}
	typed_assign(tl, "tasks", tasks)
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/tasks/task_tracker.gd", {"task_list": save_res(tl, DATA + "tasks_part1.tres")}), "TaskTracker")

	# story beats (quiet wrongness)
	var beats: Array = [
		_beat("cat_door", {"require_flags": PackedStringArray(["night_1", "tap_on"]), "forbid_flags": PackedStringArray(["task:dishes"]), "emit_events": PackedStringArray(["cat_go_door"])}),
		_beat("cat_back", {"require_flags": PackedStringArray(["night_1", "task:dishes", "cat_food_in_bowl", "beat:cat_door"]), "emit_events": PackedStringArray(["cat_go_bowl"])}),
		_beat("phone", {"require_flags": PackedStringArray(["night_1", "cat_food_in_bowl"]), "delay_seconds": 8.0, "gap_after": PackedStringArray(["intercom"]), "min_gap_seconds": 60.0,
			"wait_for_gap": true, "lines": [_line(2, "phone_kuroda_thanks", "speaker_kuroda", true, 0.0, fs("384487_phone_vibrating"), 5.0),
				_line(0, "thought_didnt_tell", "", false, 1.0, null, 3.5)]}),
		_beat("intercom", {"trigger_event": &"zone_enter:wash", "require_flags": PackedStringArray(["night_1", "light_on_once"]), "gap_after": PackedStringArray(["phone"]), "min_gap_seconds": 60.0,
			"wait_for_gap": false, "delay_seconds": 2.0}),
		_beat("closet", {"trigger_event": &"zone_exit:main", "require_flags": PackedStringArray(["night_1", "light_on_once", "task:dishes"]), "emit_events": PackedStringArray(["closet_creep"])}),
	]
	beats.append_array(_night_beats())
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/story/story_director.gd", {"beats": beats}), "StoryDirector")

	# UI, filter, debug
	var ui_font: Font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	var hud := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/hud.gd", {"ui_font": ui_font, "jp_font": ui_font,
		"hand_font": load("res://game/assets/googlefonts/caveat/Caveat-wght.ttf"), "note_title_key": &"note_title", "hint_search_root": NodePath("../Chores")}), "HUD")
	var menus := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/menus.gd", {"ui_font": ui_font, "title_font": load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"),
		"title_key": &"game_title", "gallery_scene": "res://game/levels/gallery/asset_gallery.tscn"}), "Menus")
	var presets: Array = [
		_preset("clean", "settings_preset_clean", {"render_scale": 1.0, "contrast": 1.02, "saturation": 0.95, "vignette": 0.25}),
		_preset("retro", "settings_preset_retro", {"render_scale": 0.5, "contrast": 1.08, "saturation": 0.72, "tint": Color(0.93, 1.0, 0.94), "grain": 0.055,
			"dither_levels": 28.0, "vignette": 0.55, "chroma_shift": 0.0012, "scanlines": 0.04, "black_lift": 0.015}),
		_preset("heavy_vhs", "settings_preset_vhs", {"render_scale": 0.38, "contrast": 1.12, "saturation": 0.6, "tint": Color(0.9, 1.0, 0.9), "grain": 0.11,
			"dither_levels": 20.0, "vignette": 0.7, "chroma_shift": 0.0035, "vhs_wobble": 0.0018, "scanlines": 0.14, "black_lift": 0.03}),
	]
	add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/visuals/retro_filter.gd", {"presets": presets}), "RetroFilter")
	add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/debug/debug_overlay.gd"), "DebugOverlay")

	# level script wiring
	level_cfg["player_path"] = lvl.get_path_to(player)
	level_cfg["hud_path"] = lvl.get_path_to(hud)
	level_cfg["menus_path"] = lvl.get_path_to(menus)
	level_cfg["wake_marker"] = lvl.get_path_to(m_wake)
	level_cfg["next_scene"] = "res://game/levels/night_walk/night_walk.tscn"
	level_cfg["stand_marker"] = lvl.get_path_to(m_stand)
	level_cfg["door_look_target"] = lvl.get_path_to(m_look)
	level_cfg["phone_path"] = lvl.get_path_to(lvl.get_node("Chores/Phone"))
	level_cfg["rain_path"] = lvl.get_path_to(rain_player)
	level_cfg["balcony_block_path"] = lvl.get_path_to(lvl.get_node("Collision/BalconyDoorBlock/Shape"))
	var panels: Array[NodePath] = []
	for n: Node3D in balcony_panel_nodes:
		panels.append(lvl.get_path_to(n))
	level_cfg["balcony_panels"] = panels
	if closet_panel != null:
		level_cfg["closet_panel_path"] = lvl.get_path_to(closet_panel)


# ---------------------------------------------------------------------------- later nights

## Things that are only in the flat on some nights (each under a JHFlagGate): the vet card (from the
## start), the letter for Aoi (night 2), a note in someone else's handwriting (night 3 on), Mrs. Sonoda's
## diary page under the door (night 4). Their Japanese is read with the translation overlay.
func _night_props() -> void:
	var g := node3d(lvl, "NightChanges")
	var fridge := lvl.get_node("Props/Fridge") as Node3D
	var fb := aabb_of(fridge)
	var front := fb.position.x - 0.004  # the fridge door faces the corridor (-x); it is only 1.07 m tall
	# the vet card, under a magnet: こむぎ (the cat's real name), the owner's name torn off
	var card := note(g, "VetCard", Vector3(front, 0.7, fb.get_center().z + 0.15), -90.0, Vector2(0.16, 0.12), &"vet_card_text", 15, 3.0)
	use_body(card, "Read", Vector3.ZERO, Vector3(0.18, 0.14, 0.04))
	interact(card.get_node("Read"), "Use", {"prompt_key": &"prompt_read", "translation_key": &"vet_card_tr", "thought_key": &"thought_vet_card",
		"set_flags": PackedStringArray(["run_saw_vet_card"]), "hide_when_unavailable": false})
	# night 5: the lost thing Haru never chose, on her desk (LPHomeDream lays it out and starts its dream)
	var hd := scripted(Node3D.new(), "res://game/scripts/lp_home_dream.gd", {"sit_sound": sfx("res://game/assets/kenney/rpg_audio/Audio/cloth2.ogg")}) as Node3D
	hd.position = Vector3(-9.1, 0.755, -0.2)
	add(g, hd, "HomeDream")
	# night 2: a letter on the step below the door slot
	var n2 := scripted(Node3D.new(), "res://addons/jhorror_core/story/flag_gate.gd", {"show_if_all": PackedStringArray(["night_2"])}) as Node3D
	add(g, n2, "Night2")
	var env := note(n2, "Envelope", Vector3.ZERO, 0.0, Vector2(0.19, 0.11), &"envelope_text", 17, 0.0)
	env.rotation_degrees = Vector3(-90, 12, 0)
	env.position = Vector3(-7.55, 0.012, -7.2)  # slid in under the door, clear of the shoes and the rubbish spot
	use_body(env, "Read", Vector3.ZERO, Vector3(0.21, 0.13, 0.05))
	interact(env.get_node("Read"), "Use", {"prompt_key": &"prompt_read", "translation_key": &"envelope_tr", "thought_key": &"thought_envelope",
		"set_flags": PackedStringArray(["post_read", "run_saw_envelope"]), "hide_when_unavailable": false})
	# night 3 on: a note on the fridge in round, careful handwriting that is not Haru's
	var n3 := scripted(Node3D.new(), "res://addons/jhorror_core/story/flag_gate.gd", {"show_if_all": PackedStringArray(["night_ge_3"]), "hide_if_any": PackedStringArray(["night_5"])}) as Node3D
	add(g, n3, "Night3")
	var memo := note(n3, "AoiMemo", Vector3(front, 0.5, fb.get_center().z - 0.16), -90.0, Vector2(0.09, 0.09), &"aoi_memo_text", 15, -4.0)
	use_body(memo, "Read", Vector3.ZERO, Vector3(0.11, 0.11, 0.04))
	interact(memo.get_node("Read"), "Use", {"prompt_key": &"prompt_read", "translation_key": &"aoi_memo_tr", "thought_key": &"thought_aoi_memo",
		"set_flags": PackedStringArray(["run_saw_memo"]), "hide_when_unavailable": false})
	# night 4: a page from Mrs. Sonoda's diary, pushed under the door
	var n4 := scripted(Node3D.new(), "res://addons/jhorror_core/story/flag_gate.gd", {"show_if_all": PackedStringArray(["night_4"])}) as Node3D
	add(g, n4, "Night4")
	var page := note(n4, "DiaryPage", Vector3.ZERO, 0.0, Vector2(0.15, 0.2), &"diary_page_text", 14, 0.0)
	page.rotation_degrees = Vector3(-90, -20, 0)
	page.position = Vector3(-7.5, 0.012, -7.2)  # slid in under the door, clear of the shoes and the rubbish spot
	use_body(page, "Read", Vector3.ZERO, Vector3(0.17, 0.22, 0.05))
	interact(page.get_node("Read"), "Use", {"prompt_key": &"prompt_read", "translation_key": &"diary_page_tr", "thought_key": &"thought_diary_page",
		"set_flags": PackedStringArray(["page_read", "run_saw_diary"]), "hide_when_unavailable": false})
	# ...and a second page with it: the people she is trying not to forget (the dream owners)
	var page2 := note(n4, "DiaryPage2", Vector3.ZERO, 0.0, Vector2(0.15, 0.2), &"link_diary2_text", 14, 0.0)
	page2.rotation_degrees = Vector3(-90, 14, 0)
	page2.position = Vector3(-7.28, 0.013, -6.98)
	use_body(page2, "Read", Vector3.ZERO, Vector3(0.17, 0.22, 0.05))
	interact(page2.get_node("Read"), "Use", {"prompt_key": &"prompt_read", "translation_key": &"link_diary2_tr", "thought_key": &"link_thought_diary2",
		"thought_seconds": 4.5, "set_flags": PackedStringArray(["run_saw_diary2"]), "hide_when_unavailable": false})
	lk_dream_traces(g)


## The morning after a dream, something of it is on Haru's desk: a slip of paper from the owner's last
## night (LPDreamLinks "run_lastdream_<id>"). Gone the night after; not after the night-5 dream at her desk.
func lk_dream_traces(g: Node3D) -> void:
	var t := node3d(g, "DreamTraces")
	var spot := Vector3(-8.95, 0.757, -0.5)  # by the keyboard, clear of the keys, the name tag and the noodles
	for id: String in LK_IDS:
		var gg := scripted(Node3D.new(), "res://addons/jhorror_core/story/flag_gate.gd", {"show_if_all": PackedStringArray(["run_lastdream_%s" % id]),
			"hide_if_any": PackedStringArray(["run_home_dream_done", "night_1"])}) as Node3D
		add(t, gg, "Trace_" + id)
		var slip := note(gg, "Slip", Vector3.ZERO, 0.0, Vector2(0.11, 0.075), StringName("link_trace_%s" % id), 14, 0.0)
		slip.rotation_degrees = Vector3(-90, 18, 0)
		slip.position = spot
		use_body(slip, "Read", Vector3.ZERO, Vector3(0.14, 0.1, 0.05))
		interact(slip.get_node("Read"), "Use", {"prompt_key": &"prompt_read", "translation_key": StringName("link_trace_%s_tr" % id),
			"thought_key": StringName("link_thought_trace_%s" % id), "thought_seconds": 4.0,
			"set_flags": PackedStringArray(["run_saw_trace_%s" % id]), "hide_when_unavailable": false})


func _night_beats() -> Array:
	var vib := fs("384487_phone_vibrating")
	return [
		# night 2: a message from Kuroda while Haru feeds the cat
		_beat("n2_kuroda_msg", {"require_flags": PackedStringArray(["night_2", "cat_food_in_bowl"]), "delay_seconds": 6.0,
			"lines": [_line(2, "phone_kuroda_n2", "speaker_kuroda", true, 0.0, vib, 5.0)]}),
		# night 3: something in the flat is different
		_beat("n3_home", {"require_flags": PackedStringArray(["night_3", "light_on_once"]), "delay_seconds": 3.0,
			"lines": [_line(0, "thought_n3_home", "", false, 0.0, null, 3.5)]}),
		# night 4: Kuroda knows about the page
		_beat("n4_kuroda_msg", {"require_flags": PackedStringArray(["night_4", "page_read"]), "delay_seconds": 9.0,
			"lines": [_line(2, "phone_kuroda_n4", "speaker_kuroda", true, 0.0, vib, 5.0), _line(0, "thought_n4_msg", "", false, 1.0, null, 3.5)]}),
		# night 5: the flat is quieter; the cat will not stop watching her
		# the morning after a dream: something of it is on her desk (LPDreamLinks)
		_beat("link_trace_seen", {"require_flags": PackedStringArray(["run_lastdream", "light_on_once"]), "forbid_flags": PackedStringArray(["night_1", "run_home_dream_done"]),
			"delay_seconds": 5.0, "lines": [_line(0, "link_thought_trace_seen", "", false, 0.0, null, 3.5)]}),
		_beat("n5_home", {"require_flags": PackedStringArray(["night_5", "light_on_once"]), "delay_seconds": 2.0,
			"lines": [_line(0, "thought_n5_home", "", false, 0.0, null, 4.0), _line(0, "thought_n5_home2", "", false, 1.0, null, 4.0)]}),
	]
