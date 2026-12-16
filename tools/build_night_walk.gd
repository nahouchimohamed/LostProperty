extends "res://tools/build_apartment.gd"
## Builds game/levels/night_walk/night_walk.tscn (Part 2): the apartment block's outdoor corridor,
## the night street, and Yoake Mart with its back corridor. Reuses the apartment builder's helpers.
## Run: tools\godot.cmd --headless --path . -s res://tools/build_night_walk.gd
##
## World layout (metres, y up, north = -z):
##   apartment block   x -8.3..8.3, z 23.5..32 (front corridor faces north), upper floor y 3.17
##   side street       x -3.6..3.9, z 20 .. -12.5   (from the street model)
##   main road         z -12.5 .. -20.5
##   Yoake Mart        x 2.11..9.19, z -22.77..-31.73, back corridor to z -34.0

const OUT2 := "res://game/levels/night_walk/night_walk.tscn"
const INC := "res://game/assets/incompetech/radio_music/"
const PSX_AMB := "res://game/assets/itch/psx_horror_pack/Soundtracks/Ambience/"
const DIR2 := "res://game/levels/night_walk/"
const DATA2 := "res://game/data/part2/"
const APT := "res://game/assets/sketchfab/apartment_exterior/scene.gltf"
const STREET := "res://game/assets/sketchfab/street_town/scene.gltf"
const STORE := "res://game/assets/sketchfab/convenience_store/scene.gltf"
const PSX := "res://game/assets/itch/psx_horror_pack/sfx/"

# apartment block placement: world = (APT_X - lx, y, APT_Z - lz), turned 180 degrees
const APT_X := 8.1
const APT_Z := 25.8
const FLOOR2 := 3.17
# Yoake Mart (store model in centimetres, front towards +z)
const ST_X := 5.65
const ST_Z := -27.25
const ST_X0 := 2.11
const ST_X1 := 14.6  # the shop is widened east past the store model's own end
const MODEL_X1 := 9.19
## The lot across the junction from the shop (south-east corner), where the corner shop stands.
const CORNER_LOT := AABB(Vector3(4.2, -1.0, -12.4), Vector3(13.0, 40.0, 12.0))
const ST_Z0 := -31.73  # back wall of the shop floor
const ST_Z1 := -22.77  # glass front
const BACK_Z := -34.0  # end of the back corridor
# the staff room (事務所) behind the back corridor, entered by a door in the corridor's back wall
const SR_X0 := 8.6
const SR_X1 := 13.0
const SR_Z0 := -37.7  # its back wall
const SRD_X0 := 9.3  # door opening
const SRD_X1 := 10.26
const SHOP_H := 2.85
const SDOOR_X0 := 6.97
const SDOOR_X1 := 8.63
const STAFF_X0 := 8.28
const STAFF_X1 := 9.12

const HINTS2 := {
	"lock": ["HaruDoor"],
	"walk": ["StoreDoorHint"],
	"clock": ["PunchClockUse"],
	"n4_callback": ["CallKurodaUse"],
	"n_restock": ["GapUse0|carry:stock_box|hide:gap0_filled", "GapUse1|carry:stock_box|hide:gap1_filled", "GapUse2|carry:stock_box|hide:gap2_filled",
		"StockBox0|nocarry", "StockBox1|nocarry", "StockBox2|nocarry"],
	"n_expired": ["WasteBinUse|carry:expired_food", "OnigiriHint|nocarry"],
	"n_glass": ["SmudgeUse0|carry:cleaner|hide:smudge0_clean", "SmudgeUse1|carry:cleaner|hide:smudge1_clean", "SmudgeUse2|carry:cleaner|hide:smudge2_clean", "GlassCleaner|nocarry"],
	"n_spill": ["SpillSignUse|carry:wet_sign", "SpillUse|carry:mop|hide:spill_clean", "WetFloorSign|nocarry|hide:spill_sign_out", "Mop|nocarry|hide:spill_clean"],
	"n_baskets": ["BasketStackUse|carry:basket", "StrayBasket0|nocarry", "StrayBasket1|nocarry", "StrayBasket2|nocarry"],
	"n_sweep": ["Dirt0|carry:broom|hide:dirt0_clean", "Dirt1|carry:broom|hide:dirt1_clean", "Dirt2|carry:broom|hide:dirt2_clean", "Broom|nocarry"],
	"n_customers": ["TillUse"],
}
const CARRY := "res://addons/jhorror_core/interaction/carryable.gd"

var m2: Dictionary = {}  # materials
var markers: Node3D
var it_root: Node3D  # interactables (objective hints search here)


func _apt(lx: float, y: float, lz: float) -> Vector3:
	return Vector3(APT_X - lx, y, APT_Z - lz)


func _st(cx: float, cy: float, cz: float) -> Vector3:  # store model centimetres -> world
	return Vector3(ST_X + cx * 0.01, cy * 0.01, ST_Z + cz * 0.01)


## Where mat2/pbr2/flat2 save materials and beat2 saves beats (the dream builders point these at their own
## folders).
var mat_dir: String = DIR2
var data_dir: String = DATA2


func mat2(nm: String, m: Material) -> Material:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(mat_dir + "materials"))
	m.resource_name = nm
	# the street and block models are made of one-sided walls drawn from both sides (their own materials are
	# double-sided); ours must be too, or every wall seen from behind turns invisible
	if m is BaseMaterial3D:
		(m as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	return save_res(m, mat_dir + "materials/" + nm + ".tres") as Material


func flat2(nm: String, c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return mat2(nm, m) as StandardMaterial3D


func pbr2(nm: String, folder: String, base: String, scale: float, tint: Color = Color.WHITE, rough_mul: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var col := folder + base + "_diffuse_1k.jpg"
	if not ResourceLoader.exists(col):
		col = folder + base + "_1K-JPG_Color.jpg"
	m.albedo_texture = tex(col)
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
	return mat2(nm, m) as StandardMaterial3D


func beat2(id: String, cfg: Dictionary) -> Resource:
	var b := res_new("res://addons/jhorror_core/story/story_beat.gd")
	b.set("id", StringName(id))
	for k: String in cfg:
		typed_assign(b, k, cfg[k])
	return save_res(b, data_dir + "beat_%s.tres" % id)


## A reply choice: each entry is [option text key, flag it sets, Haru's spoken line key or ""].
## Show only the named meshes of a model (for files that hold several things).
func _keep_parts(model: Node3D, keep: Array) -> void:
	lvl.set_editable_instance(model, true)
	for mi: Node in model.find_children("*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = String(mi.name) in keep


## One question in a conversation. Each option is [text_key, flag, lines, next choice or null].
func _talk(id: String, opts: Array, end_flags: Array = []) -> Resource:
	var c := res_new("res://addons/jhorror_core/dialogue/choice.gd")
	c.set("id", StringName(id))
	c.set("focus_group", &"customer_at_till")
	c.set("end_flags", PackedStringArray(end_flags))
	var list: Array[Resource] = []
	for o: Array in opts:
		var op := res_new("res://addons/jhorror_core/dialogue/choice_option.gd")
		op.set("text_key", StringName(o[0]))
		op.set("set_flags", PackedStringArray([o[1]]))
		var ls: Array[Resource] = []
		ls.assign(o[2])
		op.set("lines", ls)
		op.set("next", o[3])
		list.append(op)
	typed_assign(c, "options", list)
	return save_res(c, DATA2 + "choice_%s.tres" % id)


## Haru's words, then the other person's.
func _say(key: String, dur: float = 2.4) -> Resource:
	return _line(1, key, "speaker_haru", true, 0.0, null, dur)


func _cust1_talk() -> Resource:
	var m := "speaker_customer_m"
	var second := _talk("cust1b", [
		["c1b_opt_who", "cust1_asked_who", [_say("c1b_say_who"), _line(1, "c1b_re_who", m, true, 0.8, null, 4.2), _line(1, "c1b_re_who2", m, true, 0.6, null, 2.4)], null],
		["c1b_opt_why", "cust1_asked_why", [_say("c1b_say_why"), _line(1, "c1b_re_why", m, true, 0.8, null, 4.0)], null],
		["c1b_opt_warm", "cust1_warm", [_say("c1b_say_warm"), _line(1, "c1b_re_warm", m, true, 0.8, null, 2.8)], null]])
	return _talk("cust1", [
		["c1a_opt_new", "cust1_said_new", [_say("c1a_say_new"), _line(1, "c1a_re_new", m, true, 0.6, null, 5.0)], second],
		["c1a_opt_often", "cust1_said_often", [_say("c1a_say_often", 2.8), _line(1, "c1a_re_often", m, true, 0.6, null, 5.0)], second],
		["c1a_opt_quiet", "cust1_said_quiet", [_line(0, "c1a_re_quiet", "", false, 0.3, null, 3.0), _line(1, "c1a_re_quiet2", m, true, 0.4, null, 2.8)], second]],
		["cust1_talked"])


func _cust2_talk() -> Resource:
	var f := "speaker_customer_f"
	var second := _talk("cust2b", [
		["c2b_opt_her", "cust2_asked_her", [_say("c2b_say_her"), _line(1, "c2b_re_her", f, true, 0.8, null, 4.6)], null],
		["c2b_opt_kuroda", "cust2_asked_kuroda", [_say("c2b_say_kuroda"), _line(1, "c2b_re_kuroda", f, true, 0.8, null, 5.0), _line(1, "c2b_re_kuroda2", f, true, 0.6, null, 2.4)], null],
		["c2b_opt_work", "cust2_back_to_work", [_say("c2b_say_work"), _line(1, "c2b_re_work", f, true, 0.8, null, 3.4)], null]])
	return _talk("cust2", [
		["c2a_opt_yes", "cust2_said_alone", [_say("c2a_say_yes"), _line(1, "c2a_re_yes", f, true, 0.8, null, 4.6)], second],
		["c2a_opt_lie", "cust2_said_lie", [_say("c2a_say_lie"), _line(1, "c2a_re_lie", f, true, 0.8, null, 4.2)], second],
		["c2a_opt_why", "cust2_said_why", [_say("c2a_say_why"), _line(1, "c2a_re_why", f, true, 0.8, null, 4.4)], second]],
		["cust2_talked"])


func task2(id: String, order: int, title: String, done: Array, after: Array = [], counts: Dictionary = {}) -> Resource:
	var t := res_new("res://addons/jhorror_core/tasks/task.gd")
	t.set("id", StringName(id))
	t.set("order", order)
	t.set("title_key", StringName(title))
	t.set("done_flags", PackedStringArray(done))
	t.set("done_counts", counts)
	t.set("visible_after_flags", PackedStringArray(after))
	t.set("hint_targets", PackedStringArray(HINTS2.get(id, [])))
	return save_res(t, DATA2 + "task_%s.tres" % id)


func zone2(parent: Node, id: String, from: Vector3, to: Vector3) -> void:
	var a := scripted(Area3D.new(), "res://addons/jhorror_core/story/zone_trigger.gd", {"zone_id": StringName(id)}) as Area3D
	a.collision_layer = 0
	a.collision_mask = 1
	a.position = (from + to) * 0.5
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = (to - from).abs()
	cs.shape = bs
	cs.name = "Shape"
	a.add_child(cs)
	add(parent, a, "Zone_" + id)


## An invisible wall from one corner to the other (y from 0 to 4).
func wall(parent: Node, nm: String, from: Vector2, to: Vector2) -> void:
	var c := Vector3((from.x + to.x) * 0.5, 2.0, (from.y + to.y) * 0.5)
	var size := Vector3(maxf(absf(to.x - from.x), 0.2), 4.0, maxf(absf(to.y - from.y), 0.2))
	box_body(parent, nm, c, size, L_WALL)


## A visible plain wall/floor slab (room shell) with collision.
func slab(parent: Node, nm: String, from: Vector3, to: Vector3, m: Material, collide: bool = true) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = (to - from).abs()
	mi.mesh = bm
	mi.material_override = m
	mi.position = (from + to) * 0.5
	add(parent, mi, nm)
	if collide:
		box_body(parent, nm + "_Col", (from + to) * 0.5, (to - from).abs(), L_WALL)


func omni2(parent: Node, nm: String, pos: Vector3, c: Color, energy: float, rng: float, shadow: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.4
	l.shadow_enabled = shadow
	return add(parent, l, nm) as OmniLight3D


func label3d(parent: Node, nm: String, key: StringName, pos: Vector3, yaw: float, px: int, c: Color, font: Font, unshaded: bool = true, locale: String = "ja") -> Label3D:
	var l := scripted(Label3D.new(), "res://addons/jhorror_core/ui/locale_label_3d.gd", {"key": key, "locale": locale}) as Label3D
	l.font = font
	l.font_size = px
	l.pixel_size = 0.002
	l.modulate = c
	l.outline_size = 0
	l.shaded = not unshaded
	l.double_sided = false
	l.position = pos
	l.rotation_degrees.y = yaw
	l.text = String(key)
	return add(parent, l, nm) as Label3D


## The text key each printed image was made from (tools/make_signs.py).
const SIGN_KEYS := {"plate_office": "staff_room_sign", "plate_staff_only": "staff_only_sign",
	"notice_lost_property": "lost_property_sign", "poster_24h": "shop_poster_24h", "poster_onigiri": "shop_poster_onigiri",
	"poster_oden": "shop_poster_oden", "poster_atm": "shop_poster_atm", "hang_drinks": "shop_sign_drinks",
	"hang_noodles": "shop_sign_noodles", "hang_bento": "shop_sign_bento", "hang_snacks": "shop_sign_snacks", "hang_daily": "shop_sign_daily"}


## A printed sign or poster: one flat face showing an image from made_here/signs (made by tools/make_signs.py),
## seen only from the front. glow > 0 makes it a lit sign box.
func sign_face(parent: Node, nm: String, image: String, center: Vector3, size: Vector2, yaw: float, glow: float = 0.0) -> MeshInstance3D:
	var key := "m_sign_%s%s" % [image, "_lit" if glow > 0.0 else ""]
	var m: StandardMaterial3D
	if m2.has(key):
		m = m2[key]
	else:
		m = StandardMaterial3D.new()
		m.albedo_texture = load("res://game/assets/made_here/signs/%s.png" % image)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness = 0.75
		if glow > 0.0:
			m.emission_enabled = true
			m.emission_texture = m.albedo_texture
			m.emission_energy_multiplier = glow
		mat2(key, m)
		m.cull_mode = BaseMaterial3D.CULL_BACK  # the back of a poster is plain paper, not mirrored print
		m = save_res(m, DIR2 + "materials/" + key + ".tres") as StandardMaterial3D
		m2[key] = m
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.position = center
	mi.rotation_degrees.y = yaw
	# JHLookReader: looking at it shows the translation (the text key the image was printed from)
	mi.set_meta(&"read_key", SIGN_KEYS.get(image, image))
	return add(parent, mi, nm) as MeshInstance3D


# ---------------------------------------------------------------------------- build

func _build() -> void:
	for d: String in [DATA2, DIR2 + "materials", DIR2 + "collision"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	lvl = Node3D.new()
	lvl.name = "NightWalk"
	get_root().add_child(lvl)
	placeholder_mat = load(DIR + "materials/m_placeholder.tres")

	_mats2()
	markers = node3d(lvl, "Markers")
	it_root = node3d(lvl, "Interactables")
	_ground_and_bounds()
	_apartment_block()
	_street()
	_alley()
	_traffic()
	_store()
	_back_corridor()
	_lights_and_env()
	_sounds2()
	_talk_voices()
	var people := _people()
	_zones2()
	_night_shift(people)
	_night_store(people)
	_systems2(people)

	get_root().remove_child(lvl)
	for e: Array in pending:
		var n: Node = e[0]
		n.set_script(load(e[1]))
		for k: String in e[2]:
			typed_assign(n, k, e[2][k])
	lvl.set_script(load("res://game/scripts/night_walk_level.gd"))
	for k: String in level_cfg:
		typed_assign(lvl, k, level_cfg[k])
	var pl := lvl.get_node("Player")
	for k: String in player_cfg:
		pl.set(k, player_cfg[k])
	pl.get_node("Footsteps").set("footstep_set", player_steps)
	strip_editables(lvl)
	var ps := PackedScene.new()
	var err := ps.pack(lvl)
	if err != OK:
		push_error("pack failed %d" % err)
	err = ResourceSaver.save(ps, OUT2)
	print("saved ", OUT2, " err=", err)
	print("placeholders: ", ", ".join(made_placeholders))
	lvl.free()
	m2.clear()
	_window_lit = null
	_window_dark = null
	_window_curtain = null
	mats.clear()
	pending.clear()
	level_cfg.clear()
	player_cfg.clear()
	player_steps = null
	placeholder_mat = null
	quit()


func _mats2() -> void:
	m2["ground"] = pbr2("m_asphalt", PH + "asphalt_02/", "asphalt_02", 0.25, Color(0.55, 0.55, 0.58), 0.75)
	m2["concrete"] = pbr2("m_concrete", PH + "concrete_floor_worn_001/", "concrete_floor_worn_001", 0.5, Color(0.75, 0.75, 0.75))
	m2["plaster"] = pbr2("m_store_wall", "res://game/assets/ambientcg/PaintedPlaster017/", "PaintedPlaster017", 0.6, Color(0.93, 0.94, 0.92))
	m2["corridor_wall"] = pbr2("m_corridor_wall", "res://game/assets/ambientcg/Plaster003/", "Plaster003", 0.6, Color(0.78, 0.8, 0.74))
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.55, 0.65, 0.68, 0.18)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.05
	g.metallic = 0.3
	m2["glass"] = mat2("m_glass", g)
	m2["frame"] = flat2("m_frame", Color(0.32, 0.34, 0.36), 0.4, 0.8)
	m2["sign_board"] = flat2("m_sign_board", Color(0.95, 0.97, 1.0), 0.6)
	m2["paper"] = flat2("m_paper", Color(0.9, 0.89, 0.84), 0.9)
	var sb := StandardMaterial3D.new()
	sb.albedo_color = Color(0.12, 0.45, 0.42)
	sb.emission_enabled = true
	sb.emission = Color(0.15, 0.55, 0.5)
	sb.emission_energy_multiplier = 0.6
	m2["sign_green"] = mat2("m_sign_green", sb)
	m2["uniform"] = flat2("m_clerk_uniform", Color(0.2, 0.45, 0.4), 0.85)
	# the street and the block: the same textures as the flat, toned for night
	var pl := "res://game/assets/ambientcg/Plaster003/"
	m2["wall_light"] = pbr2("m_out_wall_light", pl, "Plaster003", 0.45, Color(0.78, 0.78, 0.74))
	m2["wall_beige"] = pbr2("m_out_wall_beige", pl, "Plaster003", 0.45, Color(0.8, 0.76, 0.66))
	m2["wall_grey"] = pbr2("m_out_wall_grey", pl, "Plaster003", 0.45, Color(0.55, 0.56, 0.56))
	m2["concrete_dark"] = pbr2("m_out_concrete_dark", PH + "concrete_floor_worn_001/", "concrete_floor_worn_001", 0.45, Color(0.38, 0.38, 0.37))
	m2["pavement"] = pbr2("m_out_pavement", PH + "concrete_floor_worn_001/", "concrete_floor_worn_001", 0.35, Color(0.6, 0.6, 0.58))
	m2["road"] = pbr2("m_out_road", PH + "asphalt_02/", "asphalt_02", 0.2, Color(0.42, 0.42, 0.44), 0.85)
	m2["brown"] = flat2("m_out_brown", Color(0.2, 0.15, 0.11), 0.75)
	m2["metal"] = flat2("m_out_metal", Color(0.5, 0.51, 0.52), 0.45, 0.75)
	_window_dark = flat2("m_window_dark", Color(0.03, 0.035, 0.05), 0.08, 0.6)
	var lit := StandardMaterial3D.new()
	lit.albedo_color = Color(0.3, 0.24, 0.15)
	lit.emission_enabled = true
	lit.emission = Color(1.0, 0.78, 0.45)
	lit.emission_energy_multiplier = 1.3
	_window_lit = mat2("m_window_lit", lit) as StandardMaterial3D
	# a drawn curtain with a lamp far behind it: barely lit, warm (it used to be a green TV glow,
	# which read as flat green squares on the houses)
	var cur := StandardMaterial3D.new()
	cur.albedo_color = Color(0.09, 0.075, 0.065)
	cur.emission_enabled = true
	cur.emission = Color(0.55, 0.36, 0.22)
	cur.emission_energy_multiplier = 0.12
	_window_curtain = mat2("m_window_curtain", cur) as StandardMaterial3D
	# the shop
	m2["shop_floor"] = pbr2("m_shop_floor", PH + "long_white_tiles/", "long_white_tiles", 0.6, Color(0.8, 0.82, 0.8))
	m2["shop_ceiling"] = mat2("m_shop_ceiling", pbr2("m_shop_ceiling_t", PH + "ceiling_interior/", "ceiling_interior", 1.0, Color(0.95, 0.96, 0.95)))
	m2["stripe"] = flat2("m_shop_stripe", Color(0.96, 0.47, 0.12), 0.6)
	m2["stripe2"] = flat2("m_shop_stripe2", Color(0.12, 0.42, 0.78), 0.6)
	# counter and fittings: light wood-grain laminate instead of flat grey
	m2["shop_fitting"] = mat2("m_shop_fitting", pbr2("m_shop_fitting_t", PH + "laminate_floor_02/", "laminate_floor_02", 1.0, Color(0.95, 0.92, 0.86)))
	m2["grey_hair"] = flat2("m_grey_hair", Color(0.62, 0.62, 0.6), 0.9)
	m2["cardigan"] = flat2("m_cardigan", Color(0.22, 0.2, 0.24), 0.95)
	m2["skirt"] = flat2("m_dark_skirt", Color(0.14, 0.14, 0.16), 0.95)


# ---------------------------------------------------------------------------- ground

func _ground_and_bounds() -> void:
	var g := node3d(lvl, "Ground")
	# one flat walking surface under everything; kerbs and pavements are only visual. It has a hole
	# where the stairs behind the Lost Property door go down (and it is thin, clear of the maze below).
	var hole := Rect2(Vector2(-1.12, -38.52), Vector2(3.23, 6.34))  # x, z of the stairwell
	var parts := [Rect2(Vector2(-80, -80), Vector2(160, hole.position.y + 80)),  # north of it
		Rect2(Vector2(-80, hole.end.y), Vector2(160, 80 - hole.end.y)),  # south of it
		Rect2(Vector2(-80, hole.position.y), Vector2(hole.position.x + 80, hole.size.y)),  # west
		Rect2(Vector2(hole.end.x, hole.position.y), Vector2(80 - hole.end.x, hole.size.y))]  # east
	for i in parts.size():
		var r: Rect2 = parts[i]
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = r.size
		mi.mesh = pm
		mi.material_override = m2["ground"]
		mi.position = Vector3(r.get_center().x, -0.012, r.get_center().y)
		add(g, mi, "GroundPlane" if i == 0 else "GroundPlane%d" % i)
		box_body(g, "GroundBody" if i == 0 else "GroundBody%d" % i, Vector3(r.get_center().x, -0.15, r.get_center().y), Vector3(r.size.x, 0.3, r.size.y), L_WALL)
	# keep the player on the route: yard, side street, main road, shop front
	var b := node3d(lvl, "Bounds")
	# Inside, buildings, walls and poles are solid with their own shape (walk_collision). Around the
	# town and the yard runs a chain-link fence: the level's edge is that fence and nothing else.
	# Only the two ends of the main road stay open for the cars; there the edge is far out in the
	# fog and Haru says it's the wrong way.
	for i in FENCE_LOOP.size():
		var f: Array = FENCE_LOOP[i]
		wall(b, "Fence%d" % i, f[0], f[1])
	for side: float in [-1.0, 1.0]:
		var x := 33.0 * side
		wall(b, "RoadEnd%s" % ("W" if side < 0 else "E"), Vector2(x, ROAD_GAP.x), Vector2(x, ROAD_GAP.y))
		var a := scripted(Area3D.new(), "res://addons/jhorror_core/story/edge_thought.gd", {"thought_key": &"thought_wrong_way"}) as Area3D
		a.collision_layer = 0
		a.collision_mask = 1
		a.position = Vector3(30.8 * side, 1.5, (ROAD_GAP.x + ROAD_GAP.y) * 0.5)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(4.4, 3.0, ROAD_GAP.y - ROAD_GAP.x)
		cs.shape = bs
		cs.name = "Shape"
		a.add_child(cs)
		add(b, a, "WrongWay%s" % ("W" if side < 0 else "E"))
	_fence(lvl.get_node("Ground"))


## The fence line round the town and the apartment yard (x, z), measured so that no building stands
## on it; the main road crosses it between ROAD_GAP (z) at both ends, where the cars come and go.
const ROAD_GAP := Vector2(-21.0, -13.0)
const FENCE_LOOP: Array = [
	[Vector2(-28.6, -43.0), Vector2(28.6, -43.0)],
	[Vector2(28.6, -43.0), Vector2(28.6, -21.0)], [Vector2(28.6, -21.0), Vector2(33.0, -21.0)],
	[Vector2(28.6, -13.0), Vector2(33.0, -13.0)], [Vector2(28.6, -13.0), Vector2(28.6, 21.0)],
	[Vector2(28.6, 21.0), Vector2(10.5, 21.0)], [Vector2(10.5, 21.0), Vector2(10.5, 34.0)],
	[Vector2(10.5, 34.0), Vector2(-10.5, 34.0)], [Vector2(-10.5, 34.0), Vector2(-10.5, 21.0)],
	[Vector2(-10.5, 21.0), Vector2(-28.6, 21.0)], [Vector2(-28.6, 21.0), Vector2(-28.6, -13.0)],
	[Vector2(-28.6, -13.0), Vector2(-33.0, -13.0)], [Vector2(-28.6, -21.0), Vector2(-33.0, -21.0)],
	[Vector2(-28.6, -21.0), Vector2(-28.6, -43.0)],
]
const CHAIN := "res://game/assets/polyhaven/modular_chainlink_fence/modular_chainlink_fence.gltf"


## Pull one piece out of the modular fence model as a saved mesh: [mesh, its transform in the model].
func _fence_piece(piece: String) -> Array:
	var n := (load(CHAIN) as PackedScene).instantiate() as Node3D
	get_root().add_child(n)
	var mi := n.find_child(piece, true, false) as MeshInstance3D
	var xf := n.global_transform.affine_inverse() * mi.global_transform
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR2 + "fence"))
	var saved := save_res(mi.mesh.duplicate(), DIR2 + "fence/" + piece + ".res") as Mesh
	n.free()
	return [saved, xf]


## The chain-link fence along FENCE_LOOP: posts and two-bay panels, panels stretched a little so
## each run fits a whole number of bays. Drawn as two instanced meshes.
func _fence(parent: Node3D) -> void:
	var panel := _fence_piece("modular_chainlink_fence_double")
	var post := _fence_piece("modular_chainlink_post_middle")
	var pb: AABB = (panel[1] as Transform3D) * (panel[0] as Mesh).get_aabb()
	var qb: AABB = (post[1] as Transform3D) * (post[0] as Mesh).get_aabb()
	var bay := pb.size.x + qb.size.x * 0.5
	var panels: Array[Transform3D] = []
	var posts: Array[Transform3D] = []
	var bays := 0
	for f: Array in FENCE_LOOP:
		var a := Vector3(f[0].x, 0.0, f[0].y)
		var b := Vector3(f[1].x, 0.0, f[1].y)
		var d := (b - a).normalized()
		var n := maxi(1, roundi(a.distance_to(b) / bay))
		var step := a.distance_to(b) / n
		var basis := Basis(Vector3.UP, atan2(-d.z, d.x))
		for k in n + 1:
			var at := a + d * step * k
			posts.append(Transform3D(basis, at) * Transform3D(Basis(), -Vector3(qb.get_center().x, qb.position.y, qb.get_center().z)) * (post[1] as Transform3D))
			if k == n:
				break
			var sx := (step - qb.size.x * 0.5) / pb.size.x
			var local := Transform3D(Basis().scaled(Vector3(sx, 1, 1)), Vector3(qb.size.x * 0.25, 0, -pb.get_center().z)) * Transform3D(Basis(), Vector3(-pb.position.x, 0, 0))
			panels.append(Transform3D(basis, at) * local * (panel[1] as Transform3D))
			bays += 1
	var g := node3d(parent, "Fence")
	add(g, scripted(MultiMeshInstance3D.new(), "res://addons/jhorror_core/visuals/instanced_props.gd", {"mesh": panel[0], "transforms": panels}), "Panels")
	add(g, scripted(MultiMeshInstance3D.new(), "res://addons/jhorror_core/visuals/instanced_props.gd", {"mesh": post[0], "transforms": posts}), "Posts")
	print("fence bays: ", bays)


# ---------------------------------------------------------------------------- apartment block

## Collision from a model's own triangles (saved as a binary resource next to the level).
func trimesh_body(parent: Node, nm: String, model: Node3D, skip_prefixes: Array = [], skip_box: AABB = AABB()) -> void:
	var faces := PackedVector3Array()
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var skip := false
		for p: String in skip_prefixes:
			if String(mi.name).begins_with(p):
				skip = true
		if skip:
			continue
		var xf := mi.global_transform
		var f := mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var v0 := xf * f[i]
			var v1 := xf * f[i + 1]
			var v2 := xf * f[i + 2]
			if skip_box.size != Vector3.ZERO and skip_box.has_point((v0 + v1 + v2) / 3.0):
				var nrm := (v1 - v0).cross(v2 - v0).normalized()
				if absf(nrm.x) < 0.7:
					continue  # a tread or riser of the stairs: the ramp replaces it (side walls stay)
			faces.append(v0)
			faces.append(v1)
			faces.append(v2)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var path := DIR2 + "collision/" + nm + ".res"
	ResourceSaver.save(shape, path)
	var b := StaticBody3D.new()
	b.collision_layer = L_WALL
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = load(path)
	cs.name = "Shape"
	b.add_child(cs)
	add(parent, b, nm)


var _window_lit: StandardMaterial3D
var _window_dark: StandardMaterial3D
var _window_curtain: StandardMaterial3D


## Gives the flat-coloured street and block models the same textures as the flat in Part 1.
func retexture(model: Node3D) -> void:
	lvl.set_editable_instance(model, true)
	var n := 0
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		n += 1
		for si in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(si) as StandardMaterial3D
			if src == null:
				continue
			var key := src.resource_name
			var col := src.albedo_color
			var lum := col.get_luminance()
			var m: Material = null
			if key in ["color-window", "C-Window"]:
				var h := absi(hash(String(mi.name) + str(si))) % 100
				m = _window_lit if h < 8 else (_window_curtain if h < 16 else _window_dark)  # a late night: most rooms dark
			elif key == "Emissive" or key == "color_yellow":
				m = null
			elif key in ["galvanize_gate", "metal-Grey", "M-darkGrey"]:
				m = m2["metal"]
			elif b.size.y < 0.35 and b.size.x * b.size.z > 12.0 and lum < 0.45:
				m = m2["road"]
			elif b.size.y < 0.4 and b.size.x * b.size.z > 3.0:
				m = m2["pavement"]
			elif key == "color_brown":
				m = m2["brown"]
			elif lum < 0.35:
				m = m2["concrete_dark"]
			elif key == "C-beige":
				m = m2["wall_beige"]
			elif lum > 0.8:
				m = m2["wall_light"]
			else:
				m = m2["wall_grey"]
			if m != null:
				mi.set_surface_override_material(si, m)
	print("retextured meshes: ", n)


func _apartment_block() -> void:
	var a := node3d(lvl, "ApartmentBlock")
	var model := instance(a, APT, "Model", Vector3(APT_X, 0, APT_Z), 180.0)
	retexture(model)
	# the stairs' own steps are left out of the collision; one smooth ramp replaces them
	var stair_box := AABB(Vector3(APT_X - 15.95, 0.24, APT_Z - 0.18), Vector3(0.85, FLOOR2 - 0.3, 3.5))
	trimesh_body(a, "BlockCollision", model, [], stair_box)
	# the stairs: one smooth ramp over the steps (top landing to the ground behind the block)
	var top := _apt(15.55, FLOOR2, 0.15)
	var bottom := _apt(15.55, 0.18, -3.35)
	var rb := StaticBody3D.new()
	rb.collision_layer = L_WALL
	rb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	var length := top.distance_to(bottom)
	bs.size = Vector3(0.72, 0.1, length)
	cs.shape = bs
	cs.name = "Shape"
	rb.add_child(cs)
	rb.position = (top + bottom) * 0.5 + Vector3(0, -0.05, 0)
	rb.look_at_from_position(rb.position, (top + Vector3(0, -0.05, 0)), Vector3.UP)
	add(a, rb, "StairRamp")
	# Haru's door (third from the left as seen from the street) and Mrs. Sonoda's next to it
	var door := use_body(it_root, "HaruDoor", _apt(9.45, FLOOR2 + 1.05, 1.3), Vector3(0.95, 2.0, 0.14))
	interact(door, "Lock", {"prompt_key": &"prompt_lock_door", "mode": 1, "hold_time": 1.6,
		"set_flags": PackedStringArray(["door_locked"]), "forbid_flags": PackedStringArray(["door_locked"]), "emit_event": &"door_locked",
		"use_sound": load(PSX + "Creepy Events Sounds/door key.wav"), "volume_db": -4.0})
	var start := _marker(markers, "Spawn_Door", _apt(9.45, FLOOR2, 1.72), 180.0)
	start.rotation_degrees.y = 0.0  # facing the door (towards +z in the world)
	start.look_at_from_position(start.position, start.position + Vector3(0, 0, 1), Vector3.UP)
	_marker(markers, "SonodaDoor", _apt(12.95, FLOOR2, 1.6), 0.0)
	_marker(markers, "SonodaScareSpot", _apt(10.1, FLOOR2, 1.98), 0.0)
	_marker(markers, "Shot_Corridor2", _apt(7.0, FLOOR2, 1.5), 90.0)
	_marker(markers, "Shot_Stairs", _apt(14.6, FLOOR2, 1.4), -90.0)
	_marker(markers, "Shot_Yard", Vector3(-6.0, 0, 21.5), 140.0)


# ---------------------------------------------------------------------------- street

func _street() -> void:
	var s := node3d(lvl, "Street")
	var model := instance(s, STREET, "Model", Vector3.ZERO, 0.0)
	retexture(model)
	# Old street buildings are removed only where one of ours stands (Yoake Mart, the Japanese houses,
	# the corner shop). A removed building goes whole: its walls, and then every window, balcony and
	# air-con unit that sat on them, so nothing is left floating. Everything else stays intact.
	lvl.set_editable_instance(model, true)
	var lots: Array[AABB] = _japanese_town(s)
	var shop_lot := AABB(Vector3(ST_X0 - 0.4, -1, SR_Z0 - 0.6), Vector3(ST_X1 - ST_X0 + 0.8, 40, ST_Z1 - SR_Z0 + 0.9))
	lots.append(shop_lot)
	lots.append(CORNER_LOT)
	var meshes: Array[MeshInstance3D] = []
	var boxes: Array[AABB] = []
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		meshes.append(c as MeshInstance3D)
		boxes.append((c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb())
	var gone: Array[AABB] = []  # the blocks (building bodies) that were removed
	var hidden := 0
	for i in meshes.size():
		var b := boxes[i]
		var flat_ground := b.size.y < 0.35 and b.position.y < 0.25
		if flat_ground:
			continue
		var tall := b.size.y > 2.5 and b.size.x * b.size.z > 4.0
		for lot: AABB in lots:
			var flat_lot := AABB(Vector3(lot.position.x, -5, lot.position.z), Vector3(lot.size.x, 80, lot.size.z))
			var inside := flat_lot.intersection(b)
			# a building may not reach into the shop at all (one stood in the back corridor and hid the time clock)
			var pokes_in := lot == shop_lot and inside.size.x > 0.3 and inside.size.z > 0.3
			if flat_lot.has_point(b.get_center()) or (tall and (inside.get_volume() > 0.3 * b.get_volume() or pokes_in)):
				meshes[i].visible = false
				hidden += 1
				if tall:
					gone.append(b.grow(0.7))
				break
	# the windows, balconies and units of the removed blocks
	for i in meshes.size():
		if not meshes[i].visible or (boxes[i].size.y < 0.35 and boxes[i].position.y < 0.25):
			continue
		for g: AABB in gone:
			if g.has_point(boxes[i].get_center()):
				meshes[i].visible = false
				hidden += 1
				break
		if String(meshes[i].name) == "Object_390":
			meshes[i].visible = false
	print("street meshes hidden: ", hidden, " (", gone.size(), " old blocks removed)")
	# the old street had a knee-high guard rail on the kerb right across Yoake Mart's door: open it up
	var door_gap := AABB(Vector3(ST_X0 + 2.0, -0.2, -20.4), Vector3(5.4, 1.4, 1.3))
	var rail := 0
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		var rb := (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
		if (c as Node3D).visible and rb.end.y < 1.1 and rb.size.y > 0.05 and door_gap.encloses(rb):
			(c as Node3D).visible = false
			rail += 1
	print("rail pieces cleared at the shop door: ", rail)
	# the back alley stands where the side street was: hide every bit of the old street inside it
	var cleared := 0
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var cb := mi.global_transform * mi.get_aabb()
		if mi.visible and not (cb.size.y < 0.35 and cb.position.y < 0.25) and ALLEY_CLEAR.has_point(cb.get_center()):
			mi.visible = false
			cleared += 1
	print("street meshes cleared for the alley: ", cleared)
	# the zebra crossing that ran over the old side street's mouth now leads into the alley: paint it out
	# (the crossing over the main road, to Yoake Mart, stays)
	# (its stripes run along the old side street: centres at z -11.15, x -2.7 .. 2.7)
	var side_crossing := AABB(Vector3(-3.4, -0.5, -11.6), Vector3(6.6, 1.0, 1.0))
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var cb := mi.global_transform * mi.get_aabb()
		if mi.visible and cb.size.y < 0.05 and cb.size.z > 3.0 and cb.size.x < 0.6 and side_crossing.has_point(cb.get_center()):
			mi.visible = false
	print("street collision triangles ", walk_collision(s, "StreetCollision", model))
	var col := node3d(s, "PoleCollision")
	# a few street lights along the way (the model's own lamps are too few)
	# (the side street's own lamps went with it: the alley has wall lamps instead)
	var lamp_spots: Array = [[Vector3(-9.0, 0, -12.8), 180.0], [Vector3(14.0, 0, -12.8), 180.0], [Vector3(-1.4, 0, -13.0), 180.0]]
	var i := 0
	for spot: Array in lamp_spots:
		var p: Vector3 = spot[0]
		var lamp := fit(s, PP + "street_light/street_light.glb", "StreetLight%d" % i, p, 5.2, spot[1], 1)
		var b := aabb_of(lamp)
		var head := Vector3(p.x, b.end.y - 0.3, p.z) + (lamp.global_basis * Vector3(0, 0, 1.2) if false else Vector3.ZERO)
		omni2(s, "LampLight%d" % i, head + (Vector3(-1.0, 0, 0) if p.x > 0 else Vector3(1.0, 0, 0)), Color(1.0, 0.72, 0.42), 2.2, 11.0, false)
		walk_collision(col, "LampPole%d" % i, lamp)
		i += 1
	# the vending machines at the end of the alley's first stretch, against the wall where it turns,
	# their lit fronts facing back down the alley towards the yard
	var vpos := Vector3(-1.75, 0.03, ALLEY_JOG0 + 0.45)
	# a pair of Japanese drink machines taken from the afx night street (red and blue, lit fronts), facing the street
	var vm := model_parts(s, "res://game/assets/sketchfab/japanese_street_at_night/scene.gltf", "VendingMachines",
		["Object_4", "Object_6", "Object_8", "Object_10"], vpos, 90.0)
	var vb := AABB()
	var vfirst := true
	for c: Node in vm.find_children("*", "MeshInstance3D", true, false):
		var vmi := c as MeshInstance3D
		var one := vmi.global_transform * vmi.get_aabb() if vmi.mesh != null else AABB()
		if vmi.is_visible_in_tree() and one.size.y > 0.3:  # the machines, not their base plates
			vb = one if vfirst else vb.merge(one)
			vfirst = false
	# push them back against the wall
	vm.global_position.z += (ALLEY_JOG0 + 0.02) - vb.position.z
	vb.position.z = ALLEY_JOG0 + 0.02
	box_body(col, "VendingBody", vb.get_center(), vb.size, L_WALL)
	var vu := use_body(it_root, "VendingUse", vb.get_center() + Vector3(0, 0, 0.1), vb.size + Vector3(0, 0, 0.1))
	interact(vu, "Look", {"prompt_key": &"prompt_vending", "thought_key": &"thought_no_money"})
	omni2(s, "VendingGlow", vb.get_center() + Vector3(0, 0.3, 0.9), Color(0.85, 0.95, 1.0), 1.4, 4.0)
	_marker(markers, "Shot_Street", Vector3(-1.7, 0, 19.0), 0.0)
	_marker(markers, "Shot_Junction", Vector3(1.4, 0, -10.8), -20.0)
	_marker(markers, "Shot_Vending", Vector3(-1.6, 0, 7.0), 0.0)


# ---------------------------------------------------------------------------- the back alley

## The walk to work goes down a narrow back alley where the side street used to be: 2.4 m between the backs
## of buildings, a dog-leg halfway (with the vending machines at its end) and out onto the main road at the
## crossing in front of Yoake Mart. Room shell only (walls, floor, caps) from Poly Haven textures; everything
## on and against the walls is a sourced model (Poly Haven "hidden alley" props and others, CC0).
##   near half  x ALLEY_A0..ALLEY_A1, z ALLEY_MOUTH .. ALLEY_JOG0 (the yard end)
##   the jog    x ALLEY_A0..ALLEY_B1, z ALLEY_JOG0 .. ALLEY_JOG1
##   far half   x ALLEY_B0..ALLEY_B1, z ALLEY_JOG0 .. ALLEY_EXIT (the road end)
const ALLEY_A0 := -2.9
const ALLEY_A1 := -0.5
const ALLEY_B0 := 0.2
const ALLEY_B1 := 2.6
const ALLEY_JOG0 := 3.0
const ALLEY_JOG1 := 5.6
const ALLEY_MOUTH := 20.7
const ALLEY_EXIT := -11.7
## Everything of the old street model inside this box is hidden (lamp posts, rails, parked things).
const ALLEY_CLEAR := AABB(Vector3(-5.2, -1.0, -11.9), Vector3(9.4, 40.0, 33.0))
const AT := 0.3  # wall thickness
const HAVEN := "res://game/assets/polyhaven/"

var alley_cfg: Dictionary = {}
var _custodian_mat: Material


func _alley() -> void:
	var a := node3d(lvl, "Alley")
	var w := node3d(a, "Walls")
	# Japanese back lane: the plain backs of two-storey houses (white stucco, siding, one old charred-plank
	# house), low ribbed block fences with a narrow garden gap and a house set back behind, dark roof eaves:
	# the same pale palette as the street's houses.
	var m_stucco := pbr2("m_alley_plaster", HAVEN + "white_stucco_02/", "white_stucco_02", 0.5, Color(0.78, 0.77, 0.74))
	var m_siding := pbr2("m_alley_concrete", HAVEN + "exterior_wall_cladding_03/", "exterior_wall_cladding_03", 0.45, Color(0.74, 0.74, 0.72))
	var m_wood := pbr2("m_alley_wood", HAVEN + "japanese_wooden_wall/", "japanese_wooden_wall", 0.4, Color(0.8, 0.8, 0.8))
	var m_fence := pbr2("m_alley_block", HAVEN + "ribbed_block_wall/", "ribbed_block_wall", 0.55, Color(0.7, 0.7, 0.68))
	var m_tin := pbr2("m_alley_tin", HAVEN + "worn_corrugated_iron/", "worn_corrugated_iron", 0.45, Color(0.42, 0.47, 0.5), 0.9)
	var m_floor := pbr2("m_alley_floor", HAVEN + "dirty_concrete/", "dirty_concrete", 0.35, Color(0.5, 0.5, 0.5))
	var m_cap := pbr2("m_alley_cap", PH + "concrete_floor_worn_001/", "concrete_floor_worn_001", 0.6, Color(0.24, 0.25, 0.27))
	var m_coping := pbr2("m_alley_coping", PH + "concrete_floor_worn_001/", "concrete_floor_worn_001", 0.6, Color(0.55, 0.55, 0.53))
	const BACK := 1.3  # how far a house stands back behind a block fence
	const FENCE_H := 1.7
	# houses: [name, x0, x1, z0, z1, height, material]; the eave sticks out over every side.
	# No two houses share a face or an eave height where they meet (that flickers: z-fighting).
	var houses: Array = [
		# west side of the near half
		["NearW1", ALLEY_A0 - BACK - AT, ALLEY_A0, 13.2, ALLEY_MOUTH + AT, 6.2, m_stucco],
		["NearW2Back", ALLEY_A0 - BACK - AT, ALLEY_A0 - BACK, 9.2, 13.2, 5.8, m_siding],
		["NearW3", ALLEY_A0 - BACK - AT, ALLEY_A0, ALLEY_JOG0 - AT, 9.2, 5.6, m_wood],
		["JogEnd", ALLEY_A0, ALLEY_B0 - AT, ALLEY_JOG0 - AT, ALLEY_JOG0, 5.7, m_wood],
		["FarW1", ALLEY_B0 - AT, ALLEY_B0, -4.0, ALLEY_JOG0, 6.2, m_stucco],
		["FarW2", ALLEY_B0 - AT, ALLEY_B0, ALLEY_EXIT, -4.0, 5.8, m_siding],
		# east side of the near half: a house with a painted tin shed in front, then siding round the jog
		["NearE1Back", ALLEY_A1 + 1.4, ALLEY_A1 + 1.4 + AT, 12.6, ALLEY_MOUTH, 6.1, m_stucco],
		["NearE2", ALLEY_A1, ALLEY_A1 + 1.4 + AT, ALLEY_JOG1 + AT, 12.6, 6.0, m_siding],
		["JogTop", ALLEY_A1, ALLEY_B1 + BACK + AT, ALLEY_JOG1, ALLEY_JOG1 + AT, 6.15, m_siding],
		# east side of the far half: stucco, then a fenced garden, then the old plank house by the road
		["FarE1", ALLEY_B1, ALLEY_B1 + BACK + AT, -1.0, ALLEY_JOG1, 6.0, m_stucco],
		["FarE2Back", ALLEY_B1 + BACK, ALLEY_B1 + BACK + AT, -9.5, -1.0, 5.8, m_siding],
		["FarE3", ALLEY_B1, ALLEY_B1 + BACK + AT, ALLEY_EXIT - AT, -9.5, 5.4, m_wood],
		# the faces seen from the yard and from the road, closing off what is left of the old street
		["MouthW", -5.2, ALLEY_A0 - BACK - AT, ALLEY_MOUTH, ALLEY_MOUTH + AT, 6.3, m_stucco],
		["MouthE", ALLEY_A1 + 1.4, 5.0, ALLEY_MOUTH, ALLEY_MOUTH + AT, 6.0, m_stucco],
		["ExitW", -5.2, ALLEY_B0, ALLEY_EXIT - AT, ALLEY_EXIT, 5.9, m_stucco],
	]
	for r: Array in houses:
		var h: float = r[5]
		slab(w, r[0], Vector3(r[1], 0.0, r[3]), Vector3(r[2], h, r[4]), r[6])
		# the dark roof eave along the top
		slab(w, String(r[0]) + "Cap", Vector3(r[1] - 0.3, h, r[3] - 0.3), Vector3(r[2] + 0.3, h + 0.18, r[4] + 0.3), m_cap, false)
	# low block fences in front of the set-back houses: [name, x0, x1, z0, z1, material, height]
	var fences: Array = [
		["NearW2Fence", ALLEY_A0 - 0.15, ALLEY_A0, 9.2, 13.2, m_fence, FENCE_H],
		["FarE2Fence", ALLEY_B1, ALLEY_B1 + 0.15, -9.5, -1.0, m_fence, FENCE_H],
		# the tin shed in front of the near east house, and its face towards the yard
		["NearE1Shed", ALLEY_A1, ALLEY_A1 + 1.4, 12.6, ALLEY_MOUTH + AT, m_tin, 2.6],
	]
	for r: Array in fences:
		var h: float = r[6]
		slab(w, r[0], Vector3(r[1], 0.0, r[3]), Vector3(r[2], h, r[4]), r[5])
		slab(w, String(r[0]) + "Cap", Vector3(r[1] - 0.03, h, r[3] - 0.03), Vector3(r[2] + 0.03, h + 0.08, r[4] + 0.03), m_coping, false)
	# the garden strips behind the fences
	var gf := node3d(a, "Gardens")
	slab(gf, "NearW2Garden", Vector3(ALLEY_A0 - BACK, -0.06, 9.2), Vector3(ALLEY_A0 - 0.15, 0.04, 13.2), m_floor, false)
	slab(gf, "FarE2Garden", Vector3(ALLEY_B1 + 0.15, -0.06, -9.5), Vector3(ALLEY_B1 + BACK, 0.04, -1.0), m_floor, false)
	var f := node3d(a, "Floor")
	slab(f, "NearFloor", Vector3(ALLEY_A0, -0.06, ALLEY_JOG0), Vector3(ALLEY_A1, 0.03, ALLEY_MOUTH), m_floor, false)
	slab(f, "JogFloor", Vector3(ALLEY_A1, -0.06, ALLEY_JOG0), Vector3(ALLEY_B1, 0.03, ALLEY_JOG1), m_floor, false)
	slab(f, "FarFloor", Vector3(ALLEY_B0, -0.06, ALLEY_EXIT), Vector3(ALLEY_B1, 0.03, ALLEY_JOG0), m_floor, false)
	# a strip in front of the mouth so the yard's edge meets the alley floor
	slab(f, "MouthFloor", Vector3(ALLEY_A0, -0.06, ALLEY_MOUTH), Vector3(ALLEY_A1, 0.03, ALLEY_MOUTH + AT), m_floor, false)
	_alley_props(a)
	_alley_lights(a)
	_alley_people(a)
	_marker(markers, "Shot_Alley", Vector3(-1.7, 0, 19.8), 0.0)
	_marker(markers, "Shot_AlleyMid", Vector3(-1.7, 0, 13.5), 0.0)
	_marker(markers, "Shot_AlleyJog", Vector3(-1.4, 0, 8.0), 0.0)
	_marker(markers, "Shot_AlleyFar", Vector3(1.4, 0, 4.4), 0.0)
	_marker(markers, "Shot_AlleyFarMid", Vector3(1.4, 0, -3.0), 0.0)
	_marker(markers, "Shot_AlleyBack", Vector3(1.4, 0, -9.5), 180.0)
	_marker(markers, "Shot_AlleyMouth", Vector3(-2.6, 0, 22.9), -8.0)
	_marker(markers, "Shot_AlleyFromRoad", Vector3(1.4, 0, -16.5), 180.0)
	_marker(markers, "Shot_AlleyRoadWide", Vector3(-4.0, 0, -19.5), 160.0)
	_marker(markers, "Shot_AlleyRoadWide2", Vector3(8.0, 0, -19.5), -160.0)
	_marker(markers, "Shot_AlleyOut", Vector3(1.4, 0, -9.0), 0.0)
	_marker(markers, "AlleyFarStart", Vector3((ALLEY_B0 + ALLEY_B1) * 0.5, 0, ALLEY_JOG0 - 0.3), 0.0)
	_marker(markers, "AlleyFarEnd", Vector3((ALLEY_B0 + ALLEY_B1) * 0.5, 0, ALLEY_EXIT + 0.3), 0.0)
	# night 1: she stands just round the west corner of the alley's end, hidden by the wall, facing the alley
	_marker(markers, "AlleyPeek", Vector3(-0.25, 0, -12.4), 0.0)
	_marker(markers, "AlleyRunTo", Vector3(-9.0, 0, -13.5), 0.0)


## A model put flat against a wall: `at` is the point on the wall face (y = its bottom), `normal` points
## out of the wall into the alley. The model's front (+Z) is turned to face along the normal.
func against(parent: Node3D, path: String, nm: String, at: Vector3, normal: Vector3, size_m: float, axis: int = -1,
		only_part: String = "", solid: bool = true, turn: float = 0.0) -> Node3D:
	var yaw := rad_to_deg(atan2(normal.x, normal.z)) + turn
	var n := _fit_parts(parent, path, nm, at, size_m, yaw, axis, only_part)
	var b := aabb_of(n)
	# slide it so its back touches the wall
	var back := b.position.x if normal.x > 0.5 else (b.end.x if normal.x < -0.5 else (b.position.z if normal.z > 0.5 else b.end.z))
	var wall_c := at.x if absf(normal.x) > 0.5 else at.z
	var shift := (wall_c - back) + 0.01 * (1.0 if (normal.x + normal.z) > 0.0 else -1.0)
	if absf(normal.x) > 0.5:
		n.global_position.x += shift
	else:
		n.global_position.z += shift
	if solid:
		b = aabb_of(n)
		box_body(parent, nm + "_Body", b.get_center(), b.size, L_WALL)
	return n


## A model standing on the alley floor at `at`, turned `yaw`; solid.
func standing(parent: Node3D, path: String, nm: String, at: Vector3, size_m: float, yaw: float, axis: int = -1, only_part: String = "") -> Node3D:
	var n := _fit_parts(parent, path, nm, at + Vector3(0, 0.03, 0), size_m, yaw, axis, only_part)
	var b := aabb_of(n)
	box_body(parent, nm + "_Body", b.get_center(), b.size, L_WALL)
	return n


## fit() with only the meshes named exactly in `parts` ("a|b|c"; "pre*" = every name starting "pre"; empty = all),
## sized and placed by those alone.
func _fit_parts(parent: Node3D, path: String, nm: String, at: Vector3, size_m: float, yaw: float, axis: int, parts: String) -> Node3D:
	if parts == "":
		return fit(parent, path, nm, at, size_m, yaw, axis)
	var keep := parts.split("|")
	var n := instance(parent, path, nm, Vector3.ZERO, yaw, 1.0)
	lvl.set_editable_instance(n, true)
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var cn := String(c.name)
		var on := cn in keep
		for k: String in keep:
			if k.ends_with("*") and cn.begins_with(k.trim_suffix("*")):
				on = true
		(c as Node3D).visible = on
	var b := aabb_of(n)
	var dim := maxf(b.size.x, maxf(b.size.y, b.size.z)) if axis < 0 else b.size[axis]
	n.scale = Vector3.ONE * (size_m / maxf(dim, 0.000001))
	b = aabb_of(n)
	n.global_position += at - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	return n


## What makes the walls read as the backs of Japanese houses: shuttered windows upstairs (and over the fences),
## potted plants and clay pots along the walls, a wall hose, a broom, shrubs in the fenced gardens.
func _alley_house_details(p: Node3D, E: Vector3, W: Vector3) -> void:
	var d := node3d(p, "HouseDetails")
	var win1 := HAVEN + "rollershutter_window_01/rollershutter_window_01.gltf"
	var win2 := HAVEN + "rollershutter_window_02/rollershutter_window_02.gltf"
	var w1 := "rollershutter_window_01"
	var w2 := "rollershutter_window_02 "  # (the name in the file ends with a space)
	# [name, model, part, wall point (y = bottom), out of the wall, width]
	var wins: Array = [
		["WinNearW1a", win1, w1, Vector3(ALLEY_A0, 3.3, 16.2), E, 1.6],
		["WinNearW1b", win2, w2, Vector3(ALLEY_A0, 3.4, 19.6), E, 1.2],
		["WinNearW2", win1, w1, Vector3(ALLEY_A0 - 1.3, 2.6, 11.2), E, 1.6],
		["WinNearW3", win2, w2, Vector3(ALLEY_A0, 3.2, 5.4), E, 1.1],
		["WinFarW1", win1, w1, Vector3(ALLEY_B0, 3.4, -0.2), E, 1.6],
		["WinFarW2", win2, w2, Vector3(ALLEY_B0, 3.3, -9.2), E, 1.2],
		["WinNearE1", win2, w2, Vector3(ALLEY_A1 + 1.4, 3.5, 16.6), W, 1.2],
		["WinNearE2", win1, w1, Vector3(ALLEY_A1, 3.3, 9.6), W, 1.6],
		["WinFarE1", win1, w1, Vector3(ALLEY_B1, 3.4, 2.2), W, 1.6],
		["WinFarE2", win2, w2, Vector3(ALLEY_B1 + 1.3, 2.7, -5.2), W, 1.2],
		["WinFarE3", win2, w2, Vector3(ALLEY_B1, 3.0, -10.6), W, 1.0],
	]
	for r: Array in wins:
		# (all on side walls, so the window's width runs along the alley: world Z)
		against(d, r[1], r[0], r[3], r[4], r[5], 2, r[2], false)
	# the house faces that look onto the road and the yard (width along X)
	against(d, win1, "WinExitW", Vector3(-2.6, 3.2, ALLEY_EXIT - AT), Vector3(0, 0, -1), 1.6, 0, w1, false)
	against(d, win2, "WinExitW2", Vector3(-1.0, 1.0, ALLEY_EXIT - AT), Vector3(0, 0, -1), 1.1, 0, w2, false)
	against(d, win2, "WinExitE", Vector3(3.3, 3.0, ALLEY_EXIT - AT), Vector3(0, 0, -1), 0.9, 0, w2, false)
	against(d, win2, "WinMouthW", Vector3(-4.0, 3.4, ALLEY_MOUTH + AT), Vector3(0, 0, 1), 1.2, 0, w2, false)
	var plant := HAVEN + "potted_plant_02/potted_plant_02.gltf"
	var pot := HAVEN + "planter_pot_clay/planter_pot_clay.gltf"
	standing(d, plant, "Plant1", Vector3(ALLEY_A0 + 0.32, 0, 20.2), 0.6, 30.0, 1)
	standing(d, pot, "Pot1", Vector3(ALLEY_A0 + 0.2, 0, 15.7), 0.3, 0.0, 1)
	standing(d, pot, "Pot2", Vector3(ALLEY_A0 + 0.22, 0, 15.25), 0.26, 40.0, 1)
	standing(d, plant, "Plant2", Vector3(ALLEY_A1 - 0.32, 0, 8.6), 0.55, -70.0, 1)
	standing(d, pot, "Pot3", Vector3(ALLEY_A1 - 0.2, 0, 9.1), 0.28, 0.0, 1)
	standing(d, pot, "Pot4", Vector3(ALLEY_B1 - 0.2, 0, -2.6), 0.3, 10.0, 1)
	standing(d, plant, "Plant3", Vector3(ALLEY_B1 - 0.32, 0, -3.15), 0.6, 120.0, 1)
	against(d, HAVEN + "garden_hose_wall_mounted_01/garden_hose_wall_mounted_01.gltf", "Hose", Vector3(ALLEY_A1, 0.7, 10.4), W, 0.5, 1, "", false)
	standing(d, HAVEN + "plastic_broom/plastic_broom.gltf", "Broom", Vector3(ALLEY_B0 + 0.3, 0, -2.0), 1.15, 90.0, 1)
	# where the lane meets the road: a utility pole with its transformer on the corner, a manhole in the lane
	var pole := _fit_parts(d, HAVEN + "modular_electricity_poles/modular_electricity_poles.gltf", "CornerPole",
		Vector3(2.95, 0.0, ALLEY_EXIT - 0.75), 8.5, 90.0, 1, "preset_03_*")
	box_body(d, "CornerPole_Body", Vector3(2.95, 2.0, ALLEY_EXIT - 0.75), Vector3(0.36, 4.0, 0.36), L_WALL)
	pole.name = "CornerPole"
	_fit_parts(d, HAVEN + "water_manhole_cover/water_manhole_cover.gltf", "Manhole", Vector3(1.4, 0.032, -7.6), 0.62, 15.0, 0, "")
	var shrub := HAVEN + "shrub_02/shrub_02.gltf"
	_fit_parts(d, shrub, "ShrubW1", Vector3(ALLEY_A0 - 0.7, 0.03, 10.1), 1.5, 0.0, 1, "shrub_02_a")
	_fit_parts(d, shrub, "ShrubW2", Vector3(ALLEY_A0 - 0.75, 0.03, 12.4), 1.2, 70.0, 1, "shrub_02_c")
	_fit_parts(d, shrub, "ShrubE1", Vector3(ALLEY_B1 + 0.7, 0.03, -2.8), 1.4, 20.0, 1, "shrub_02_b")
	_fit_parts(d, shrub, "ShrubE2", Vector3(ALLEY_B1 + 0.7, 0.03, -7.4), 1.6, -40.0, 1, "shrub_02_d")


func _drainpipe(parent: Node3D, nm: String, at: Vector3, normal: Vector3, height: float) -> void:
	var n := 0
	var y := 0.03
	while y < height - 0.2:
		against(parent, HAVEN + "modular_pipes/modular_pipes.gltf", "%s_%d" % [nm, n], Vector3(at.x, y, at.z), normal, 2.0, 1,
			"pipe_200cm_metal", false)
		y += 2.0
		n += 1


func _alley_props(a: Node3D) -> void:
	var p := node3d(a, "Props")
	var E := Vector3(1, 0, 0)   # out of a west wall
	var W := Vector3(-1, 0, 0)  # out of an east wall
	var S := Vector3(0, 0, 1)   # out of a wall at the north end, towards the yard
	var N := Vector3(0, 0, -1)  # out of a wall at the south end, towards the road
	var ac := HAVEN + "exterior_aircon_unit/exterior_aircon_unit.gltf"
	var shutter := HAVEN + "rollershutter_door/rollershutter_door.gltf"
	var bag := HAVEN + "trashbag/trashbag.gltf"
	var crate := HAVEN + "plastic_crate_02/plastic_crate_02.gltf"
	var box := HAVEN + "cardboard_box_01/cardboard_box_01.gltf"
	_alley_house_details(p, E, W)
	# --- near half, west wall (walking north from the yard)
	against(p, shutter, "BackDoor1", Vector3(ALLEY_A0, 0.03, 18.6), E, 2.4, 1, "rollershutter_door")
	against(p, HAVEN + "utility_box_02/utility_box_02.gltf", "UtilityBox1", Vector3(ALLEY_A0, 0.03, 16.6), E, 1.12, 1)
	_drainpipe(p, "DrainNear1", Vector3(ALLEY_A0, 0, 14.6), E, 6.2)
	against(p, HAVEN + "power_box_01/power_box_01.gltf", "PowerBox", Vector3(ALLEY_A0, 1.35, 13.6), E, 0.5, 1, "", false)
	# the bags the cat hides in (night 2)
	var bags := node3d(p, "CatBags", Vector3(ALLEY_A0 + 0.45, 0, 10.6))
	standing(bags, bag, "Bag1", Vector3(ALLEY_A0 + 0.35, 0, 10.9), 0.75, 20.0)
	standing(bags, bag, "Bag2", Vector3(ALLEY_A0 + 0.4, 0, 10.25), 0.7, -60.0)
	standing(bags, bag, "Bag3", Vector3(ALLEY_A0 + 0.85, 0, 10.6), 0.6, 140.0)
	standing(bags, box, "Box1", Vector3(ALLEY_A0 + 0.32, 0, 11.5), 0.5, 10.0)
	standing(p, HAVEN + "barrel_03/barrel_03.gltf", "Barrel1", Vector3(ALLEY_A0 + 0.36, 0, 6.1), 0.9, 0.0, 1)
	# --- near half, east wall
	standing(p, crate, "Crate1", Vector3(ALLEY_A1 - 0.3, 0, 19.4), 0.6, 85.0)
	standing(p, crate, "Crate2", Vector3(ALLEY_A1 - 0.3, 0.33, 19.4), 0.6, 95.0)
	against(p, ac, "AirCon1", Vector3(ALLEY_A1, 0.03, 13.0), W, 0.8, 0, "exterior_aircon_unit")
	against(p, ac, "AirCon2", Vector3(ALLEY_A1, 0.03, 11.3), W, 0.8, 0, "exterior_aircon_unit_rusted")
	_drainpipe(p, "DrainNear2", Vector3(ALLEY_A1, 0, 7.2), W, 6.0)
	# --- the jog: the bins
	against(p, HAVEN + "metal_trash_can/metal_trash_can.gltf", "Bin1", Vector3(2.2, 0.03, ALLEY_JOG1), N, 0.9, 1,
		"metal_trash_can_rust|metal_trash_can_rust_handle_left|metal_trash_can_rust_handle_right")
	against(p, HAVEN + "metal_trash_can/metal_trash_can.gltf", "Bin2", Vector3(1.55, 0.03, ALLEY_JOG1), N, 0.9, 1,
		"metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	# --- the far half, west wall (the concrete block, then plaster)
	against(p, ac, "AirCon3", Vector3(ALLEY_B0, 0.03, 1.2), E, 0.8, 0, "exterior_aircon_unit_rusted")
	against(p, HAVEN + "utility_box_01/utility_box_01.gltf", "UtilityBox2", Vector3(ALLEY_B0, 0.03, -1.0), E, 1.12, 1)
	_drainpipe(p, "DrainFar1", Vector3(ALLEY_B0, 0, -3.2), E, 6.2)
	against(p, shutter, "BackDoor2", Vector3(ALLEY_B0, 0.03, -6.2), E, 2.4, 1, "rollershutter_door_graffiti")
	standing(p, bag, "Bag4", Vector3(ALLEY_B0 + 0.35, 0, -9.0), 0.7, 30.0)
	standing(p, bag, "Bag5", Vector3(ALLEY_B0 + 0.4, 0, -9.6), 0.6, -40.0)
	# --- the far half, east wall
	standing(p, crate, "Crate3", Vector3(ALLEY_B1 - 0.3, 0, -6.6), 0.6, 0.0)
	standing(p, box, "Box2", Vector3(ALLEY_B1 - 0.28, 0, -7.3), 0.45, 25.0)
	standing(p, HAVEN + "barrel_03/barrel_03.gltf", "Barrel2", Vector3(ALLEY_B1 - 0.36, 0, -4.6), 0.9, 0.0, 1)
	against(p, ac, "AirCon4", Vector3(ALLEY_B1, 0.03, -8.0), W, 0.8, 0, "exterior_aircon_unit")
	# --- the camcorder on a crate by the vending machines (nights 4-5), with a lost-property tag
	var cc := node3d(p, "CamcorderSpot")
	standing(cc, crate, "Crate", Vector3(-0.15, 0, ALLEY_JOG0 + 0.33), 0.6, 0.0)
	var item := node3d(p, "CamcorderItem")
	var cam := fit(item, PP + "video_camera/video_camera.glb", "Model", Vector3(-0.15, 0.36, ALLEY_JOG0 + 0.33), 0.26, 30.0)
	lvl.set_editable_instance(cam, true)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.16, 0.16, 0.17)
	dark.roughness = 0.6
	dark.metallic = 0.2
	var dm := mat2("m_camcorder", dark)
	for c: Node in cam.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_override = dm
	var cb := aabb_of(cam)
	if not mats.has("paper"):
		mats["paper"] = m2["paper"]
	var tag := note(item, "Tag", Vector3(cb.get_center().x + 0.02, cb.end.y + 0.002, cb.get_center().z + 0.08), 30.0, Vector2(0.06, 0.09),
		&"camcorder_tag", 12, 0.0)
	tag.rotation_degrees.x = -90.0
	var u := use_body(item, "Take", cb.get_center() + Vector3(0, 0.05, 0), cb.size + Vector3(0.25, 0.2, 0.25))
	interact(u, "Take", {"prompt_key": &"prompt_take_camcorder", "emit_event": &"camcorder_taken",
		"use_sound": load("res://game/assets/itch/psx_horror_pack/sfx/Objects & Interaction/PICK UP OBJECT.wav"), "volume_db": -6.0})
	alley_cfg["camcorder_item"] = item
	alley_cfg["bags"] = bags


func _alley_lights(a: Node3D) -> void:
	var l := node3d(a, "Lamps")
	var E := Vector3(1, 0, 0)
	var W := Vector3(-1, 0, 0)
	var N := Vector3(0, 0, -1)
	var lights: Array[Node] = []
	# over the first back door: a caged security lamp, warm
	against(l, HAVEN + "security_light/security_light.gltf", "DoorLamp", Vector3(ALLEY_A0, 2.75, 18.6), E, 0.5, 1, "", false)
	lights.append(omni2(l, "DoorLampLight", Vector3(ALLEY_A0 + 0.45, 2.6, 18.6), Color(1.0, 0.68, 0.38), 0.9, 5.0, true))
	# a bulkhead lamp, cold and weak
	against(l, HAVEN + "industrial_wall_lamp/industrial_wall_lamp.gltf", "WallLamp1", Vector3(ALLEY_A1, 2.0, 15.2), W, 0.42, 1, "", false)
	lights.append(omni2(l, "WallLamp1Light", Vector3(ALLEY_A1 - 0.3, 2.05, 15.2), Color(0.82, 0.9, 1.0), 0.45, 4.0))
	# the sodium lamp that flickers (night 3)
	against(l, HAVEN + "security_light/security_light.gltf", "FlickerLamp", Vector3(ALLEY_A0, 3.0, 8.6), E, 0.5, 1, "", false)
	var flick := omni2(l, "FlickerLampLight", Vector3(ALLEY_A0 + 0.45, 2.85, 8.6), Color(1.0, 0.6, 0.3), 0.85, 5.5, true)
	lights.append(flick)
	# over the bins at the jog
	against(l, HAVEN + "industrial_wall_lamp/industrial_wall_lamp.gltf", "JogLamp", Vector3(0.7, 2.6, ALLEY_JOG1), N, 0.42, 1, "", false)
	lights.append(omni2(l, "JogLampLight", Vector3(0.7, 2.6, ALLEY_JOG1 - 0.3), Color(0.82, 0.9, 1.0), 0.35, 3.5))
	# the far half: one lamp over the second back door (it dies from night 4)
	against(l, HAVEN + "security_light/security_light.gltf", "FarLamp", Vector3(ALLEY_B0, 2.75, -6.2), E, 0.5, 1, "", false)
	var far := omni2(l, "FarLampLight", Vector3(ALLEY_B0 + 0.45, 2.6, -6.2), Color(0.85, 0.92, 1.0), 0.6, 5.0)
	lights.append(far)
	# a small lamp on the corner house, facing the road, so the lane's mouth is not a black slot from the street
	against(l, HAVEN + "industrial_wall_lamp/industrial_wall_lamp.gltf", "MouthLamp", Vector3(-0.35, 2.7, ALLEY_EXIT - AT), Vector3(0, 0, -1), 0.42, 1, "", false)
	var mouth := omni2(l, "MouthLampLight", Vector3(-0.35, 2.6, ALLEY_EXIT - AT - 0.35), Color(1.0, 0.82, 0.6), 0.6, 4.5)
	lights.append(mouth)
	for x: Node in lights:
		x.add_to_group(&"alley_light", true)
	alley_cfg["lights"] = lights
	alley_cfg["flicker"] = flick
	alley_cfg["far"] = far


func _alley_people(a: Node3D) -> void:
	var ppl := node3d(a, "Things")
	# the woman (nights 1 and 3): the same pale woman as the shop's, seen with the eyes
	var wk := node3d(ppl, "AlleyWoman", Vector3(-1.7, 0, 6.0), 0.0)
	rig_woman(wk, 1.62, Color(0.5, 0.52, 0.56), &"Standing Idle", 1, true)
	# the same woman again, only on the camcorder's tape (render layer 16, night 4)
	var tf := node3d(ppl, "TapeWoman", Vector3(1.4, 0, -6.0), 0.0)
	rig_woman(tf, 1.62, Color(0.75, 0.78, 0.8), &"Sad Idle", 1 << 15, true)
	# the Custodian (night 5): the same long wrapped thing that hunts the maze
	var cust := node3d(ppl, "AlleyCustodian", Vector3(1.4, 0, -8.0), 0.0)
	_custodian_body(cust)
	# a black stray cat (night 2), bolting from the bags
	var cat := node3d(ppl, "AlleyCat", Vector3(-2.2, 0, 10.6), 0.0)
	var cm := instance(cat, SF + "black_cat_psx/scene.gltf", "Model", Vector3.ZERO)
	# (natural size, like Haru's cat at home: the mesh boxes ignore the skeleton and are no guide)
	alley_cfg["walker"] = wk
	alley_cfg["tape"] = tf
	alley_cfg["custodian"] = cust
	alley_cfg["cat"] = cat


## The Custodian's body: The Wrapped (2.4 m: a little stretched, long and thin) with its own clips, driven by
## core JHCreatureAnimator (walk while it moves, the watchful idle while it stands; scripts call the lunge).
func _custodian_body(root: Node3D) -> Node3D:
	var m := instance(root, "res://game/assets/itch/the_wrapped/the_wrapped.glb", "Model", Vector3.ZERO)
	lvl.set_editable_instance(m, true)
	m.scale = Vector3(1.2, 1.38, 1.2)
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if _custodian_mat == null:
			var nm := StandardMaterial3D.new()
			nm.albedo_texture = load("res://game/assets/itch/the_wrapped/MonsterPSX_Diffuse.png")
			nm.albedo_color = Color(0.86, 0.84, 0.8)
			nm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			nm.roughness = 1.0
			nm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			_custodian_mat = mat2("m_custodian", nm)
		mi.material_override = _custodian_mat
	add(root, scripted(Node.new(), "res://addons/jhorror_core/npc/creature_animator.gd", {
		"idle_clip": &"Idle_Watchful", "walk_clip": &"Walk_Nervous", "run_clip": &"Run_Frantic"}), "Animator")
	return m


## The alley's scares (game/scripts/alley_events.gd), wired once the player and the HUD exist.
func _alley_systems(player: Node, hud: Node) -> void:
	var ev := scripted(Node.new(), "res://game/scripts/alley_events.gd", {}) as Node
	add(lvl, ev, "AlleyEvents")
	var rel := func(x: Node) -> NodePath: return NodePath("../" + String(lvl.get_path_to(x)))
	var c := alley_cfg
	var lp: Array[NodePath] = []
	for x: Node in c["lights"]:
		lp.append(rel.call(x))
	# her own footsteps on concrete (the same sounds as Haru's), a beat late behind her
	var steps: Array[AudioStream] = []
	for i in 5:
		steps.append(sfx(KN + "impact_sounds/Audio/footstep_concrete_00%d.ogg" % i))
	var cfg := {"player_path": rel.call(player), "hud_path": rel.call(hud), "lights": lp,
		"flicker_light": rel.call(c["flicker"]), "far_light": rel.call(c["far"]),
		"vending_path": rel.call(lvl.find_child("VendingMachines", true, false)), "vending_glow": rel.call(lvl.find_child("VendingGlow", true, false)),
		"walker_path": rel.call(c["walker"]), "tape_figure_path": rel.call(c["tape"]), "custodian_path": rel.call(c["custodian"]),
		"cat_path": rel.call(c["cat"]), "bags_path": rel.call(c["bags"]), "camcorder_item": rel.call(c["camcorder_item"]),
		"peek_at": rel.call(markers.get_node("AlleyPeek")), "run_to": rel.call(markers.get_node("AlleyRunTo")),
		"far_start": rel.call(markers.get_node("AlleyFarStart")), "far_end": rel.call(markers.get_node("AlleyFarEnd")),
		"step_sounds": steps, "rustle": fs("339961_plastic_bag_rustle"), "cat_cry": fs("508686_cat_high_meows"),
		"buzz": fs("484157_fluorescent_flicker"), "power_down": load(CREEPY + "EVENT SOUNDS 4.wav"),
		"sting": load("res://game/assets/itch/threshold/STING/STING_03.wav"), "hit": load("res://game/assets/itch/threshold/HIT/HIT_06.wav"),
		"impact": load(CREEPY + "scary impact.wav"), "shriek": load("res://game/assets/itch/threshold/STING/STING_08.wav"),
		"breath": load(CREEPY + "demon breathing.wav"), "heavy_step": load("res://game/assets/itch/threshold/STEP/STEP_03.wav"),
		"can_drop": load("res://game/assets/freesound/250194_vending_can_drop/vending_can_drop.wav")}
	if night_cfg.has("batteries"):
		cfg["batteries_root"] = rel.call(night_cfg["batteries"])
	for k: String in cfg:
		setp(ev, k, cfg[k])


# ---------------------------------------------------------------------------- traffic

## A few cars come down the main road now and then (left-hand traffic). They stop for the player.
## Each: model, which pack car to show (or ""), yaw that turns the model's front to +Z, lane, direction, first delay.
func _traffic() -> void:
	var t := node3d(lvl, "Traffic")
	var SFC := "res://game/assets/sketchfab/"
	var cars: Array = [
		[SFC + "generic_kei_car/scene.gltf", "", 0.0, -18.2, 1, 3.0],
		[SFC + "generic_car_pack/scene.gltf", "Sedan Body", 180.0, -14.8, -1, 12.0],
		[SFC + "simple_kei_truck/scene.gltf", "", 0.0, -18.2, 1, 24.0],
	]
	var i := 0
	for c: Array in cars:
		var body := AnimatableBody3D.new()
		add(t, scripted(body, "res://game/scripts/traffic_car.gd"), "Car%d" % i)
		body.collision_layer = L_WALL
		body.collision_mask = 0
		var model := instance(body, c[0], "Model", Vector3.ZERO, c[2], 1.0)
		if c[1] != "":
			_only_pack_car(model, c[1])
		# stand the car's bottom centre on the body's origin
		var b := aabb_of(model)
		model.position -= Vector3(b.get_center().x, b.position.y, b.get_center().z)
		b = aabb_of(model)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b.size
		cs.shape = bs
		cs.position = b.get_center()
		add(body, cs, "Shape")
		var half := b.size.z * 0.5
		var lights: Array[NodePath] = []
		for side: float in [-1.0, 1.0]:
			var sp := SpotLight3D.new()
			sp.position = Vector3(side * b.size.x * 0.32, b.size.y * 0.38, half + 0.05)
			sp.rotation_degrees = Vector3(-6.0, 180.0, 0.0)
			sp.light_color = Color(1.0, 0.95, 0.85)
			sp.light_energy = 6.0
			sp.spot_range = 24.0
			sp.spot_angle = 28.0
			sp.shadow_enabled = false
			add(body, sp, "Headlight%d" % int(side > 0))
			lights.append(body.get_path_to(sp))
		var tail := omni2(body, "TailLights", Vector3(0, b.size.y * 0.42, -half - 0.15), Color(1.0, 0.08, 0.05), 0.8, 2.2)
		lights.append(body.get_path_to(tail))
		var eng := AudioStreamPlayer3D.new()
		eng.bus = &"SFX"
		eng.unit_size = 6.0
		eng.max_distance = 60.0
		eng.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
		eng.position = Vector3(0, 0.6, 0)
		eng.stream = fs("748027_sedan_engine_loop")
		eng.volume_db = -4.0 if i != 2 else -1.0  # the little truck is the loudest
		add(body, eng, "Engine")
		var x0 := -48.0 * float(c[4])
		body.position = Vector3(x0, 0.0, c[3])
		body.rotation_degrees.y = 90.0 * float(c[4])
		setp(body, "lane_z", c[3])
		setp(body, "x_start", x0)
		setp(body, "x_end", -x0)
		setp(body, "first_delay", c[5])
		setp(body, "engine_path", body.get_path_to(eng))
		setp(body, "light_nodes", lights)
		i += 1
	print("traffic cars: ", i)


## In the car pack scene, show only one car: its body and the wheels that sit under it.
func _only_pack_car(model: Node3D, body_name: String) -> void:
	lvl.set_editable_instance(model, true)
	var body := model.find_child(body_name, true, false) as Node3D
	var keep := aabb_of(body).grow(0.35)
	for c: Node in body.get_parent().get_children():
		var n3 := c as Node3D
		if n3 == null:
			continue
		var b := aabb_of(n3)
		n3.visible = keep.has_point(b.get_center())
	# re-centre: the car sits away from the pack's origin
	var nb := aabb_of(body)
	model.position -= Vector3(nb.get_center().x, 0.0, nb.get_center().z)


## Instance a model showing only the meshes named exactly in `names`, standing with their bottom centre on `at`.
func model_parts(parent: Node3D, path: String, nm: String, names: Array, at: Vector3, yaw_deg: float) -> Node3D:
	var n := instance(parent, path, nm, Vector3.ZERO, yaw_deg, 1.0)
	lvl.set_editable_instance(n, true)
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		(c as Node3D).visible = String(c.name) in names
	var b := aabb_of(n)
	n.global_position += at - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	return n


## Collision that matches what you see: every visible triangle of the model between knee and head height
## (kerbs, road paint, wires and roofs are left out), saved next to the level. Used for the street, the
## houses, the corner shop and the lamp posts, so open-looking places are walkable and solid things are solid.
func walk_collision(parent: Node, nm: String, model: Node3D, lo: float = 0.3, hi: float = 1.9) -> int:
	var faces := PackedVector3Array()
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var bb := mi.global_transform * mi.get_aabb()
		if bb.end.y < lo or bb.position.y > hi:
			continue
		var xf := mi.global_transform
		var f := mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var v0 := xf * f[i]
			var v1 := xf * f[i + 1]
			var v2 := xf * f[i + 2]
			if maxf(v0.y, maxf(v1.y, v2.y)) < lo or minf(v0.y, minf(v1.y, v2.y)) > hi:
				continue
			faces.append(v0)
			faces.append(v1)
			faces.append(v2)
	if faces.is_empty():
		return 0
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var path := DIR2 + "collision/" + nm + ".res"
	ResourceSaver.save(shape, path)
	var b := StaticBody3D.new()
	b.collision_layer = L_WALL
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = load(path)
	cs.name = "Shape"
	b.add_child(cs)
	add(parent, b, nm)
	return faces.size() / 3


## Murmur voices: while a character's subtitle is up they mumble wordlessly (clips made by
## tools/make_murmurs.py). Each voice: speaker, lowest and highest pitch, loudness, gap between clips,
## share of the line spent talking, and whether it comes through a phone.
func _talk_voices() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DATA2 + "voices"))
	var setup := {
		"sasaki": [&"speaker_sasaki", 0.96, 1.05, -10.0, 0.06, 0.75, false],
		"customer_m": [&"speaker_customer_m", 0.95, 1.03, -11.0, 0.08, 0.7, false],
		"customer_f": [&"speaker_customer_f", 0.97, 1.05, -12.0, 0.08, 0.7, false],
		"kuroda": [&"speaker_kuroda", 0.97, 1.03, -6.0, 0.05, 0.8, true],
		"sonoda": [&"speaker_sonoda", 0.9, 1.0, -5.0, 0.2, 0.9, false],
		# night 5: the dreams' owners thank Haru from their rooms (a customer's murmurs, pitched to fit them)
		"owner_tape": [&"maze_speaker_tape", 1.0, 1.06, -10.0, 0.08, 0.7, false, "customer_m"],
		"owner_radio": [&"maze_speaker_radio", 0.86, 0.92, -9.0, 0.08, 0.7, false, "customer_m"],
		"owner_watch": [&"maze_speaker_watch", 0.8, 0.85, -9.0, 0.14, 0.65, false, "customer_m"],
		"owner_cassette": [&"maze_speaker_cassette", 1.14, 1.2, -11.0, 0.08, 0.7, false, "customer_f"],
		"owner_binoculars": [&"maze_speaker_binoculars", 0.95, 1.0, -10.0, 0.08, 0.7, false, "customer_m"],
	}
	var voices: Array = []
	for nm: String in setup:
		var c: Array = setup[nm]
		var v: Resource = load("res://addons/jhorror_core/audio/voice.gd").new()
		v.set(&"speaker_key", c[0])
		var clips: Array[AudioStream] = []
		var folder := "res://game/assets/made_here/murmurs/%s/" % (c[7] if c.size() > 7 else nm)
		for f: String in DirAccess.get_files_at(folder):
			if f.ends_with(".wav"):
				clips.append(load(folder + f) as AudioStream)
		v.set(&"clips", clips)
		v.set(&"pitch_min", c[1])
		v.set(&"pitch_max", c[2])
		v.set(&"volume_db", c[3])
		v.set(&"gap", c[4])
		v.set(&"talk_share", c[5])
		v.set(&"phone", c[6])
		voices.append(save_res(v, DATA2 + "voices/voice_%s.tres" % nm))
		print("voice ", nm, ": ", clips.size(), " clips")
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/audio/talk_sounds.gd", {"voices": voices}), "TalkSounds")


## Japanese buildings for the street (CC BY, see docs/ASSETS.md). Each entry: model, the point its centre
## should stand on (x, z), its scale, and the offset (metres) of the model's own centre from its origin.
func _japanese_town(s: Node3D) -> Array[AABB]:
	var lots: Array[AABB] = []
	var town := node3d(s, "JapaneseTown")
	var sf := "res://game/assets/sketchfab/"
	var homes: Array = [
		["Home1", sf + "japanese_residential_home_01/scene.gltf", Vector2(-19.0, -2.0), 0.01, Vector3.ZERO],
		["Home2", sf + "japanese_residential_home_02/scene.gltf", Vector2(-19.6, 12.0), 0.01, Vector3.ZERO],
		["Home3", sf + "japanese_residential_home_03/scene.gltf", Vector2(21.2, -30.0), 0.01, Vector3(-2.174, 0, -2.394)],
		["Home4", sf + "japanese_residential_home_02/scene.gltf", Vector2(-10.0, -30.0), 0.01, Vector3.ZERO],
		["Home5", sf + "japanese_residential_home_01/scene.gltf", Vector2(-21.0, -30.0), 0.01, Vector3.ZERO],
		["Alley", sf + "japanese_street_at_night/scene.gltf", Vector2(16.0, 10.0), 1.0, Vector3(0.44, 0, -5.085)],
	]
	for h: Array in homes:
		var nm: String = h[0]
		var sc: float = h[3]
		var off: Vector3 = h[4]
		var centre := Vector3(h[2].x, 0.0, h[2].y)
		var origin := centre - off  # the offset is already in metres
		var model := instance(town, h[1], nm, origin, 0.0, sc)
		var b := aabb_of(model)
		print("placed ", nm, " ", b.size.snappedf(0.1), " collision triangles ", walk_collision(town, nm + "Collision", model))
		lots.append(b.grow(0.3))
	# the two old tiled-roof houses you see first on leaving the yard ("PSX Japanese House", DeadFrame
	# Studio, CC BY): one faces the yard, the other faces the side street. They replace two plain blocks.
	for o: Array in [["OldHouseYard", Vector2(-9.95, 17.3), -90.0], ["OldHouseSide", Vector2(8.0, 15.0), 180.0]]:
		var house := instance(town, sf + "psx_japanese_house/scene.gltf", o[0], Vector3.ZERO, o[2], 1.2)
		var hb := aabb_of(house)
		house.position += Vector3(o[1].x - hb.get_center().x, -hb.position.y, o[1].y - hb.get_center().z)
		hb = aabb_of(house)
		print("placed ", o[0], " ", hb.size.snappedf(0.1), " collision triangles ", walk_collision(town, o[0] + "Collision", house))
		lots.append(hb.grow(0.3))
	_corner_shop(town)
	return lots


## The corner across the junction from Yoake Mart: a small shop building with an izakaya and a
## real-estate sign ("Japanese house 2.0", annzep, CC BY). Its own ground plate is hidden; its
## shop fronts face the side street (west) and the main road (north).
func _corner_shop(town: Node3D) -> void:
	var sc := 0.47
	var h := instance(town, "res://game/assets/sketchfab/japanese_house_2/scene.gltf", "CornerShop", Vector3.ZERO, 180.0, sc)
	lvl.set_editable_instance(h, true)
	for c: Node in h.find_children("*", "MeshInstance3D", true, false):
		if String(c.name).begins_with("polySurface1456_"):
			(c as Node3D).visible = false  # the round ground plate under the model
	# line the walls up with the corner: west face on the side street, north face on the main road
	var walls := AABB()
	var first := true
	for c: Node in h.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var b := mi.global_transform * mi.mesh.get_aabb()
		if mi.visible and b.size.y > 6.0 * sc and b.size.x > 2.0 * sc and b.size.z > 2.0 * sc:
			walls = b if first else walls.merge(b)
			first = false
	h.global_position += Vector3(CORNER_LOT.position.x + 0.3 - walls.position.x, -walls.position.y, CORNER_LOT.position.z + 0.6 - walls.position.z)
	var hb := aabb_of(h)
	print("placed CornerShop ", hb.position.snappedf(0.1), " size ", hb.size.snappedf(0.1))
	print("corner shop collision triangles ", walk_collision(town, "CornerShopCollision", h))
	# its neon and shop windows glow a little at night
	omni2(town, "CornerShopNeon", Vector3(CORNER_LOT.position.x - 0.6, 6.5, CORNER_LOT.position.z + 3.0), Color(0.45, 0.95, 1.0), 1.2, 7.0)
	omni2(town, "CornerShopWindow", Vector3(CORNER_LOT.position.x - 0.8, 2.0, CORNER_LOT.position.z + 1.5), Color(1.0, 0.75, 0.45), 1.0, 6.0)


# ---------------------------------------------------------------------------- Yoake Mart

func _store() -> void:
	var s := node3d(lvl, "YoakeMart")
	var model := instance(s, STORE, "Model", Vector3(ST_X, -0.076, ST_Z), 0.0, 0.01)
	lvl.set_editable_instance(model, true)
	var hide := ["walls1", "window_panes1", "door_window2", "door_upper", "door_poster", "walkway", "road",
		"polySurface4_slirp", "polySurface2_metallic_slurp", "door_frame", "door_handles",
		# blank product pictures (their brand photos were removed) and the bare gondolas / fridges they sat on:
		# real shelf and fridge models replace them below
		"polySurface20", "polySurface23", "polySurface22", "polySurface19", "polySurface5", "polySurface6", "polySurface7",
		"bottles", "group14", "pCube10", "pCube16", "pCube17", "body_ref5", "frame_ref", "glass_glass", "ref_light",
		"pCube6", "pCube7", "pCube8", "pCube9",
		# the model's own untextured till and boxes on the counter (our till and POS stand there instead)
		"inven_cashier", "screen_cashier", "stash1_mini", "stash2_mini",
		# its plain box counter: a real checkout counter model stands there instead (_checkout_counter)
		"counter_blinn6", "counter2_cashier", "stash_mini"]
	var colliders: Array[MeshInstance3D] = []
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var nm := String(mi.name)
		var off := false
		for h: String in hide:
			if nm.begins_with(h):
				off = true
		# along the west wall from the till back: bare grey boards and untextured dispenser cabinets (replaced by stocked shelves)
		var wb := mi.global_transform * mi.get_aabb()
		if wb.get_center().x < 3.2 and wb.get_center().z > -31.7 and wb.get_center().z < -23.5 and wb.position.y > -0.1 \
				and (nm.begins_with("pCube") or nm.begins_with("pCylinder") or nm.begins_with("polySurface3_")):
			off = true
		mi.visible = not off
		if nm.begins_with("floor"):
			mi.set_surface_override_material(0, m2["shop_floor"])
		elif nm.begins_with("ceiling_lambert"):
			mi.set_surface_override_material(0, m2["shop_ceiling"])
		elif not off and mi.mesh.surface_get_material(0) != null and mi.mesh.surface_get_material(0).resource_name in ["lambert1", "blinn6", "patungan", "stash_big", "mini_stash"]:
			mi.set_surface_override_material(0, m2["shop_fitting"])
		if not off and not nm.begins_with("floor") and not nm.begins_with("ceiling") and not nm.begins_with("bottles") \
				and not nm.begins_with("group14") and not nm.begins_with("frame_ref") and not nm.begins_with("glass_glass"):
			colliders.append(mi)
	# solid fittings: one box per fitting
	var col := node3d(s, "Collision")
	var n := 0
	for mi: MeshInstance3D in colliders:
		var b := mi.global_transform * mi.get_aabb()
		if b.size.y < 0.3 or b.size.x * b.size.z < 0.04:
			continue
		box_body(col, "Fit%d" % n, b.get_center(), b.size, L_FURN)
		n += 1
	print("shop fitting boxes: ", n)
	_stock(s, col)
	_shop_extension(s, col)
	# the shell: plain walls, glass front with the automatic door, ceiling above the back corridor
	var sh := node3d(s, "Shell")
	var t := 0.12
	var ld := (ST_Z0 + BACK_Z) * 0.5  # the Lost Property door is set into this wall
	slab(sh, "WallW", Vector3(ST_X0 - t, 0, ld + 0.47), Vector3(ST_X0, SHOP_H, ST_Z1), m2["plaster"])
	slab(sh, "WallWBack", Vector3(ST_X0 - t, 0, BACK_Z), Vector3(ST_X0, SHOP_H, ld - 0.47), m2["plaster"])
	slab(sh, "WallWTop", Vector3(ST_X0 - t, 2.05, ld - 0.47), Vector3(ST_X0, SHOP_H, ld + 0.47), m2["plaster"])
	slab(sh, "WallWBehindDoor", Vector3(ST_X0 - t - 0.25, 0, ld - 0.6), Vector3(ST_X0 - t - 0.2, 2.2, ld + 0.6), m2["frame"])
	slab(sh, "WallE", Vector3(ST_X1, 0, BACK_Z), Vector3(ST_X1 + t, SHOP_H, ST_Z1), m2["plaster"])
	slab(sh, "WallBack", Vector3(ST_X0, 0, BACK_Z - t), Vector3(SRD_X0, SHOP_H, BACK_Z), m2["corridor_wall"])
	slab(sh, "WallBackE", Vector3(SRD_X1, 0, BACK_Z - t), Vector3(ST_X1, SHOP_H, BACK_Z), m2["corridor_wall"])
	slab(sh, "WallBackTop", Vector3(SRD_X0, 2.12, BACK_Z - t), Vector3(SRD_X1, SHOP_H, BACK_Z), m2["corridor_wall"])
	# partition between the shop floor and the back corridor, with the staff doorway
	slab(sh, "PartitionA", Vector3(ST_X0, 0, ST_Z0 - t), Vector3(STAFF_X0, SHOP_H, ST_Z0), m2["plaster"])
	slab(sh, "PartitionB", Vector3(STAFF_X1, 0, ST_Z0 - t), Vector3(ST_X1, SHOP_H, ST_Z0), m2["plaster"])
	slab(sh, "PartitionTop", Vector3(STAFF_X0, 2.05, ST_Z0 - t), Vector3(STAFF_X1, SHOP_H, ST_Z0), m2["plaster"])
	slab(sh, "Roof", Vector3(ST_X0 - t, SHOP_H, BACK_Z - t), Vector3(ST_X1 + t, SHOP_H + 0.25, ST_Z1 + 0.6), m2["frame"])
	slab(sh, "CorridorCeiling", Vector3(ST_X0, 2.55, BACK_Z), Vector3(ST_X1, 2.6, ST_Z0 - t), m2["corridor_wall"], false)
	slab(sh, "CorridorFloor", Vector3(ST_X0, -0.01, BACK_Z), Vector3(ST_X1, 0.012, ST_Z0 - t), m2["concrete"], false)
	# glass front: low frame, glass panes either side of the door, a header above
	slab(sh, "FrontBase", Vector3(ST_X0, 0, ST_Z1 - 0.05), Vector3(SDOOR_X0, 0.35, ST_Z1 + 0.05), m2["frame"])
	slab(sh, "FrontBaseE", Vector3(SDOOR_X1, 0, ST_Z1 - 0.05), Vector3(ST_X1, 0.35, ST_Z1 + 0.05), m2["frame"])
	slab(sh, "FrontHeader", Vector3(ST_X0, 2.2, ST_Z1 - 0.06), Vector3(ST_X1, SHOP_H, ST_Z1 + 0.06), m2["frame"])
	slab(sh, "GlassW", Vector3(ST_X0, 0.35, ST_Z1 - 0.01), Vector3(SDOOR_X0, 2.2, ST_Z1 + 0.01), m2["glass"])
	slab(sh, "GlassE", Vector3(SDOOR_X1, 0.35, ST_Z1 - 0.01), Vector3(ST_X1, 2.2, ST_Z1 + 0.01), m2["glass"])
	var mull: Array[float] = [ST_X0 + 1.6, ST_X0 + 3.2, SDOOR_X0, SDOOR_X1]
	var mx := SDOOR_X1 + 1.5
	while mx < ST_X1 - 0.5:
		mull.append(mx)
		mx += 1.5
	for x: float in mull:
		slab(sh, "Mullion%d" % int(x * 10), Vector3(x - 0.03, 0.35, ST_Z1 - 0.04), Vector3(x + 0.03, 2.2, ST_Z1 + 0.04), m2["frame"], false)
	# automatic door: two glass panels that slide apart
	var door := scripted(Node3D.new(), "res://addons/jhorror_core/world/auto_door.gd", {}) as Node3D
	# on the floor, so the open distance is measured across the ground (a door centre 1 m up cut the reach short)
	door.position = Vector3((SDOOR_X0 + SDOOR_X1) * 0.5, 0.0, ST_Z1)
	add(s, door, "AutoDoor")
	var half := (SDOOR_X1 - SDOOR_X0) * 0.5
	var pl := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(half, 2.2, 0.03)
	pl.mesh = bm
	pl.material_override = m2["glass"]
	pl.position = Vector3(-half * 0.5, 1.1, 0.03)  # standing on the floor, 0 to 2.2 m
	add(door, pl, "PanelL")
	var pr := pl.duplicate() as MeshInstance3D
	pr.position = Vector3(half * 0.5, 1.1, 0.03)
	add(door, pr, "PanelR")
	_door_frame(pl, half)
	_door_frame(pr, half)
	var block := box_body(door, "Block", Vector3(0, 1.1, 0), Vector3(SDOOR_X1 - SDOOR_X0, 2.2, 0.1), L_WALL)
	setp(door, "panels", [NodePath("PanelL"), NodePath("PanelR")])
	setp(door, "open_offsets", [Vector3(-half * 0.95, 0, 0), Vector3(half * 0.95, 0, 0)])
	setp(door, "block_shape", NodePath("Block/Shape"))
	setp(door, "open_sound", load(PSX + "Creepy Events Sounds/open door store.wav"))
	setp(door, "radius", 2.4)
	_marker(it_root, "StoreDoorHint", Vector3((SDOOR_X0 + SDOOR_X1) * 0.5, 1.2, ST_Z1 + 0.2), 0.0)
	# the sign above the front
	slab(sh, "SignBoard", Vector3(ST_X0 + 0.3, 2.3, ST_Z1 + 0.06), Vector3(ST_X1 - 0.3, 2.78, ST_Z1 + 0.16), m2["sign_green"], false)
	var cx := (ST_X0 + ST_X1) * 0.5
	sign_face(sh, "SignFace", "store_sign", Vector3(cx, 2.54, ST_Z1 + 0.162), Vector2(ST_X1 - ST_X0 - 0.6, 0.48), 0.0, 0.55)
	# konbini colour bands under the sign
	slab(sh, "StripeOrange", Vector3(ST_X0, 2.2, ST_Z1 + 0.06), Vector3(ST_X1, 2.25, ST_Z1 + 0.1), m2["stripe"], false)
	slab(sh, "StripeBlue", Vector3(ST_X0, 2.25, ST_Z1 + 0.06), Vector3(ST_X1, 2.29, ST_Z1 + 0.1), m2["stripe2"], false)
	# posters on the inside of the glass, readable from the street
	# printed posters taped to the inside of the glass, facing the street; from inside you see their white backs
	var posters: Array = [["poster_24h", ST_X0 + 0.75], ["poster_onigiri", ST_X0 + 1.45],
		["poster_oden", SDOOR_X1 + 0.6], ["poster_atm", SDOOR_X1 + 1.3]]
	for ps: Array in posters:
		var at := Vector3(ps[1], 1.32, ST_Z1 - 0.02)
		sign_face(sh, "Poster_%s" % ps[0], ps[0], at, Vector2(0.48, 0.68), 0.0, 0.18)
		sign_face(sh, "PosterBack_%s" % ps[0], "poster_back", at + Vector3(0, 0, -0.002), Vector2(0.48, 0.68), 180.0)
	omni2(sh, "SignGlow", Vector3(ST_X, 2.5, ST_Z1 + 1.2), Color(0.6, 1.0, 0.9), 0.9, 4.5)
	# the clerk's spot and the path to the back
	_marker(markers, "ClerkCounter", _st(-290, 0, 330), 90.0)
	_marker(markers, "ClerkP1", _st(-290, 0, 175), 0.0)
	_marker(markers, "ClerkP2", Vector3(8.7, 0, _st(0, 0, 175).z), 0.0)
	_marker(markers, "ClerkP3", Vector3(8.7, 0, ST_Z0 + 0.5), 0.0)
	_marker(markers, "ClerkP4", Vector3(8.7, 0, ST_Z0 - 0.7), 0.0)
	_marker(markers, "ClerkDoorOut", Vector3((SRD_X0 + SRD_X1) * 0.5, 0, BACK_Z + 0.55), 0.0)
	_marker(markers, "ClerkDoorIn", Vector3((SRD_X0 + SRD_X1) * 0.5, 0, BACK_Z - 0.75), 0.0)
	_marker(markers, "ClerkClock", Vector3(10.95, 0, BACK_Z - 0.85), 0.0)
	_marker(markers, "ClerkOut1", Vector3(8.7, 0, ST_Z0 + 0.5), 0.0)
	_marker(markers, "ClerkOut2", Vector3(8.7, 0, _st(0, 0, 175).z), 0.0)
	_marker(markers, "ClerkOut3", Vector3(7.8, 0, ST_Z1 + 0.8), 0.0)
	_marker(markers, "ClerkOut4", Vector3(6.0, 0, -17.0), 0.0)
	_marker(markers, "ClerkOut5", Vector3(-14.0, 0, -16.5), 0.0)
	_marker(markers, "Shot_StoreFront", Vector3(6.0, 0, -15.0), 0.0)
	_marker(markers, "Shot_StoreIn", Vector3(7.8, 0, -23.3), 10.0)
	_marker(markers, "Shot_Counter2", Vector3(6.4, 0, -24.6), 70.0)


## Shelves of goods in the two aisles, drinks fridges along the back wall, the till on the counter.
func _stock(s: Node3D, col: Node3D) -> void:
	var st := node3d(s, "Stock")
	# Japanese gondolas stocked with noodles and 2 L bottles (BluePudding free konbini kit);
	# the one nearest the till has onigiri on the end facing the door
	var g := 0
	for gx: float in [_st(-58.36, 0, 0).x, _st(144.35, 0, 0).x]:
		_jp_gondola(st, col, "Gondola%d" % g, Vector3(gx, 0, -27.75), 3, g * 7, g == 0, [[1, 1, 2]] if g == 0 else [[0, -1, 1]])
		g += 1
	_konbini_extras(st, col)
	var fridge := SF + "commercial_fridge/scene.gltf"
	for k in 6:
		var x := 3.15 + 0.85 * k + 0.425
		var fr := fit(st, fridge, "DrinksFridge%d" % k, Vector3(x, 0, ST_Z0 + 0.52), 2.0, 180.0, 1)
		var fb := aabb_of(fr)
		box_body(col, "FridgeBody%d" % k, fb.get_center(), fb.size, L_FURN)
		_fridge_drinks(st, fb, k)
	# a modern till: screen and keys face the clerk, with the hand scanner and receipt printer beside it
	# (the set's card reader is left out: its texture carried real payment-brand logos)
	_checkout_counter(st, col)
	var till := fit(st, SF + "korean_pos_set/scene.gltf", "Till", Vector3(4.02, COUNTER_TOP, -23.62), 0.9, -90.0, 2)
	lvl.set_editable_instance(till, true)
	for mi: Node in till.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) == "Object_6":
			(mi as Node3D).visible = false
	# stocked shelves on the wall behind the till (in place of the model's bare grey boards); the first bay,
	# right behind the clerk, is the back counter instead
	_back_counter(st, col)
	for k in range(1, 7):
		_wall_shelf(st, col, "WallShelf%d" % k, Vector3(ST_X0 + 0.03, 0, -24.55 - k * 0.92), 90.0, k)
	_marker(markers, "Shot_Aisle", Vector3(6.1, 0, -25.4), 180.0)
	_marker(markers, "Shot_Fridges", Vector3(5.9, 0, -28.9), 0.0)


# ---------------------------------------------------------------------------- Japanese konbini shelves

const JCS := "res://game/assets/itch/bluepudding_konbini_free/"
## The barcode scanner's spot on the counter, and where scanned items are put down (clerk's side).
const BAG_X := 3.62
## The mop model is in centimetres-ish units; this makes it 1.3 m tall. MOP_TIP is the bottom of
## its head (where it touches the floor) in the model's own units.
const MOP_SCALE := 0.0085
const MOP_TIP := Vector3(-0.1, -25.3, 26.0)
## Where the broom's head is and which way its handle runs, in the carried broom's own space (for sweeping).
var broom_tip: Vector3 = Vector3.ZERO
var broom_axis: Vector3 = Vector3.UP
const YORU := "res://game/assets/itch/yoru_mart_sampler/"
## Shelf tops of the BluePudding gondola, bottom to top (measured from the model).
const JCS_SHELVES: Array[float] = [0.13, 0.51, 0.83, 1.13]
## Drink inside each 2 L bottle label (labels 00..05: green tea, barley tea, water, cola, cider, sports drink).
const PET_LIQUID: Array[String] = ["GreenTea", "Barley", "Water", "Cola", "Water", "Sports"]

var _jcs_mats: Dictionary = {}
var _jcs_meshes: Dictionary = {}  # "CupNoodle_03" -> [mesh, transform of the mesh inside its model]
var _jcs_unity: Dictionary = {}


## A material from the kit, made to match its Unity material (texture, tile of the label sheet, colour).
func _jcs_mat(nm: String) -> Material:
	if _jcs_mats.has(nm):
		return _jcs_mats[nm]
	if _jcs_unity.is_empty():
		_jcs_unity = JSON.parse_string(FileAccess.get_file_as_string(JCS + "unity_materials.json"))
	var u: Dictionary = _jcs_unity.get("JCS_" + nm, {})
	var m := StandardMaterial3D.new()
	var c: Array = u.get("color", [1, 1, 1, 1]) if u.get("color") != null else [1, 1, 1, 1]
	m.albedo_color = Color(c[0], c[1], c[2], c[3])
	var main: Variant = u.get("main")
	if main != null:
		m.albedo_texture = tex(JCS + "textures/" + String(main[0]).get_file())
		# Unity tiles from the bottom-left, Godot from the top-left
		m.uv1_scale = Vector3(main[1], main[2], 1.0)
		m.uv1_offset = Vector3(main[3], 1.0 - float(main[2]) - float(main[4]), 0.0)
	if float(u.get("mode", 0.0)) >= 2.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.08
		m.metallic_specular = 0.8
	else:
		m.roughness = 0.6
	var file := nm.get_slice("(", 0).to_lower()  # "Basket(0.8, 0.12, 0.12)" -> "basket"
	var out := mat2("m_jcs_" + file, m)
	_jcs_mats[nm] = out
	return out


## One product with its label, as a mesh ready for a MultiMesh: [mesh, local transform].
func _jcs_mesh(kind: String, label: int) -> Array:
	var key := "%s_%02d" % [kind, label]
	if _jcs_meshes.has(key):
		return _jcs_meshes[key]
	var n := (load(JCS + "Models/Product_%s.fbx" % kind) as PackedScene).instantiate() as Node3D
	get_root().add_child(n)
	var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var xf := n.global_transform.affine_inverse() * mi.global_transform
	var mesh := mi.mesh.duplicate() as Mesh
	for i in mesh.get_surface_count():
		var orig := mi.mesh.surface_get_material(i)
		var on := orig.resource_name if orig != null else ""
		var mat: Material
		if on.begins_with("Label"):
			mat = _jcs_mat("Label_%s_%02d" % [kind, label])
		elif on == "Liquid":
			mat = _jcs_mat("Liquid_" + PET_LIQUID[label % PET_LIQUID.size()])
		else:
			mat = _jcs_mat(on)
		mesh.surface_set_material(i, mat)
	n.free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR2 + "konbini"))
	var saved := save_res(mesh, DIR2 + "konbini/" + key.to_lower() + ".res") as Mesh
	_jcs_meshes[key] = [saved, xf]
	return _jcs_meshes[key]


## Give the kit's untextured print surfaces (sign strips, shelf talkers) their print sheets.
func _jcs_dress(n: Node) -> void:
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var on := m.resource_name if m != null else ""
			if on in ["PrintAtlas", "PrintAtlas2", "Acrylic", "PopCard", "CartGrey"] or on.begins_with("Basket"):
				mi.set_surface_override_material(i, _jcs_mat(on))  # baskets: "Basket(0.8, 0.12, 0.12)", the kit's red


## A run of `islands` one-metre gondolas with an end cap at each end, along world Z, fully stocked.
## Each shelf holds one kind of product in facings of the same flavour, like a real konbini.
var _gap_n: int = 0  # empty shelf sections to restock, numbered across all gondolas


## `gaps`: [island, side, level] shelf sections left empty for the restocking job (their stock is
## built hidden and appears when Haru fills the gap from a box).
func _jp_gondola(parent: Node3D, col: Node3D, nm: String, centre: Vector3, islands: int, seed: int, onigiri_front: bool, gaps: Array = []) -> void:
	var g := node3d(parent, nm, centre, 90.0)  # the kit runs along local X: turn it to run along Z
	var half := islands * 0.5
	for i in islands:
		_jcs_dress(instance(g, JCS + "Models/Gondola_Island_1m.fbx", "Island%d" % i, Vector3(i + 0.5 - half, 0, 0), 0.0))
	# local -X is the end nearest the shop door (world +Z)
	_jcs_dress(instance(g, JCS + "Models/Gondola_EndCap.fbx", "EndCapDoor", Vector3(-half, 0, 0), -90.0))
	_jcs_dress(instance(g, JCS + "Models/Gondola_EndCap.fbx", "EndCapBack", Vector3(half, 0, 0), 90.0))
	box_body(col, nm + "Body", centre + Vector3(0, 0.7, 0), Vector3(0.95, 1.4, islands + 0.8), L_FURN)
	var items: Dictionary = {}  # mesh key -> Array[Transform3D] (gondola-local)
	var gap_items: Array[Dictionary] = []
	for gp: Variant in gaps:
		gap_items.append({})
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + seed
	# [kind, width step, depth step, rows deep, stacked, labels]
	var plan: Array = [["PET2L", 0.104, 0.112, 3, 1, 6], ["BowlNoodle", 0.178, 0.18, 2, 3, 6], ["CupNoodle", 0.103, 0.112, 3, 2, 8], ["BagNoodle", 0.116, 0.058, 6, 1, 6]]
	var heights := {"PET2L": 0.318, "BowlNoodle": 0.068, "CupNoodle": 0.105, "BagNoodle": 0.15}
	for i in islands:
		for side: float in [-1.0, 1.0]:
			for level in 4:
				var dest := items
				for gi in gaps.size():
					if gaps[gi] == [i, int(side), level]:
						dest = gap_items[gi]
				var p: Array = plan[level]
				var across := int(0.9 / float(p[1]))
				var facing := 3 if p[0] != "BowlNoodle" else 2
				var first := rng.randi() % int(p[5])
				for a in across:
					var label := (first + a / facing) % int(p[5])
					var x := i + 0.5 - half - 0.45 + float(p[1]) * (a + 0.5) + (0.9 - across * float(p[1])) * 0.5
					for d in int(p[3]):
						var z := side * (0.44 - float(p[2]) * (d + 0.5))
						for h in int(p[4]):
							var y: float = JCS_SHELVES[level] + h * float(heights[p[0]])
							var t := Transform3D(Basis(Vector3.UP, 0.0 if side > 0 else PI), Vector3(x, y, z))
							var key := "%s_%02d" % [p[0], label]
							if not dest.has(key):
								dest[key] = []
							(dest[key] as Array).append(t)
	# end caps: front one with onigiri at the top if asked, else cup noodles; bowls; bottles at the bottom
	for e in 2:
		var ex := -half - 0.2 if e == 0 else half + 0.2
		var face := -1.0 if e == 0 else 1.0  # end caps face along local X
		for level in 4:
			var kind := ["PET2L", "BowlNoodle", "CupNoodle", "CupNoodle"][level] as String
			if onigiri_front and e == 0 and level >= 2:
				continue  # onigiri go here (below)
			var step := {"PET2L": 0.104, "BowlNoodle": 0.178, "CupNoodle": 0.103}[kind] as float
			var across := int(0.8 / step)
			var label := rng.randi() % (8 if kind == "CupNoodle" else 6)
			for a in across:
				var zz := -0.4 + step * (a + 0.5) + (0.8 - across * step) * 0.5
				for d in 2:
					var xx := ex + face * (0.1 - d * 0.12)
					var t := Transform3D(Basis(Vector3.UP, face * PI * 0.5), Vector3(xx, JCS_SHELVES[level], zz))
					var key := "%s_%02d" % [kind, label]
					if not items.has(key):
						items[key] = []
					(items[key] as Array).append(t)
	var k := _emit_stock(g, items)
	for gi in gaps.size():
		var cell: Array = gaps[gi]
		var gn := node3d(g, "Gap%d" % _gap_n)
		_emit_stock(gn, gap_items[gi])
		gn.visible = false
		reactor(gn, "WhenFilled", {"when_flags": PackedStringArray(["gap%d_filled" % _gap_n]), "show_nodes": [NodePath("..")]})
		var local := Vector3(int(cell[0]) + 0.5 - half, JCS_SHELVES[int(cell[2])] + 0.13, int(cell[1]) * 0.25)
		var gu := use_body(it_root, "GapUse%d" % _gap_n, g.global_transform * local, Vector3(0.9, 0.26, 0.42), 90.0)
		interact(gu, "Restock", {"prompt_key": &"prompt_restock", "mode": 1, "hold_time": 2.0, "require_item": &"stock_box", "consume_item": true,
			"require_flags": PackedStringArray(["shift_started", "job:n_restock"]), "forbid_flags": PackedStringArray(["gap%d_filled" % _gap_n]),
			"set_flags": PackedStringArray(["gap%d_filled" % _gap_n]), "add_counter": &"shelves_restocked",
			"hold_loop_sound": fs("339961_plastic_bag_rustle"), "volume_db": -8.0})
		_gap_n += 1
	if onigiri_front:
		# the front row can be checked for its date; three of them are yesterday's and must be binned
		var on := node3d(g, "Onigiri")
		var expired := [[2, 1], [2, 5], [3, 3]]
		var n := 0
		var x_n := 0
		for level: int in [2, 3]:
			for a in 7:
				for d in 3:
					var p := Vector3(-half - 0.3 + d * 0.09, JCS_SHELVES[level], -0.36 + a * 0.12)
					var w := g.global_transform * p
					if d == 0 and [level, a] in expired:
						var it := carry(it_root, CARRY, "ExpiredOnigiri%d" % x_n, w, Vector3(0.1, 0.09, 0.05), {"item_tag": &"expired_food",
							"prompt_key": &"prompt_check_date", "require_flags": PackedStringArray(["shift_started", "job:n_expired"]),
							"first_pickup_thought_key": &"thought_expired", "hold_position": Vector3(0.06, -0.12, -0.32)})
						var v := carry_visual(it, YORU + "Models/onigiri.glb")
						v.rotation_degrees.x = -12.0
						x_n += 1
					else:
						var o := instance(on, YORU + "Models/onigiri.glb", "Onigiri%d" % n, p, -90.0)
						o.rotation_degrees.x = -12.0  # leaning back a little, label up front
						if d == 0:
							var cu := use_body(it_root, "OnigiriCheck%d" % n, w + Vector3(0, 0.045, 0), Vector3(0.1, 0.09, 0.05))
							interact(cu, "Check", {"prompt_key": &"prompt_check_date", "require_flags": PackedStringArray(["shift_started", "job:n_expired"]),
								"thought_key": &"thought_date_ok", "thought_seconds": 2.0})
					n += 1
		_marker(it_root, "OnigiriHint", g.global_transform * Vector3(-half - 0.3, 1.0, 0.0), 0.0)
		k += n
	print(nm, ": ", k, " products")


## One MultiMesh per product kind and label; returns how many products were placed.
func _emit_stock(g: Node3D, items: Dictionary) -> int:
	var k := 0
	for key: String in items:
		var parts := key.rsplit("_", true, 1)
		var src := _jcs_mesh(parts[0], int(parts[1]))
		var list: Array = items[key]
		var xfs: Array[Transform3D] = []
		for j in list.size():
			xfs.append((list[j] as Transform3D) * (src[1] as Transform3D))
		var mmi := MultiMeshInstance3D.new()
		add(g, scripted(mmi, "res://addons/jhorror_core/visuals/instanced_props.gd", {"mesh": src[0], "transforms": xfs}), "Stock_" + key)
		k += list.size()
	return k


## A single-sided shelf against a wall (the kit's end cap), stocked. Its shelves face local +Z.
func _wall_shelf(parent: Node3D, col: Node3D, nm: String, at: Vector3, yaw: float, seed: int) -> void:
	var g := node3d(parent, nm, at, yaw)
	_jcs_dress(instance(g, JCS + "Models/Gondola_EndCap.fbx", "EndCap", Vector3.ZERO, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2000 + seed
	var items: Dictionary = {}
	var kinds := ["PET2L", "BowlNoodle", "CupNoodle", "CupNoodle"]
	for level in 4:
		var kind: String = kinds[level]
		var step: float = {"PET2L": 0.104, "BowlNoodle": 0.178, "CupNoodle": 0.103}[kind]
		var across := int(0.8 / step)
		var first := rng.randi() % (8 if kind == "CupNoodle" else 6)
		for a in across:
			var label := (first + a / 2) % (8 if kind == "CupNoodle" else 6)
			var x := -0.4 + step * (a + 0.5) + (0.8 - across * step) * 0.5
			for d in 2:
				var key := "%s_%02d" % [kind, label]
				if not items.has(key):
					items[key] = []
				(items[key] as Array).append(Transform3D(Basis(), Vector3(x, JCS_SHELVES[level], 0.27 - d * 0.12)))
	_emit_stock(g, items)
	var b := aabb_of(g)
	box_body(col, nm + "Body", b.get_center(), b.size, L_FURN)


## Small Japanese konbini things around the shop (YORU MART free sampler, BluePudding baskets).
func _konbini_extras(st: Node3D, col: Node3D) -> void:
	var ex := node3d(st, "Extras")
	# shopping baskets just inside the door
	_jcs_dress(instance(ex, JCS + "Models/Basket_Stack.fbx", "Baskets", Vector3(SDOOR_X1 + 0.45, 0, ST_Z1 - 0.45), 0.0))
	# outside: umbrella stand by the door, recycling bins against the window
	instance(ex, YORU + "Models/umbrella_stand.glb", "UmbrellaStand", Vector3(SDOOR_X0 - 0.35, 0, ST_Z1 + 0.3), 0.0)
	var bins := instance(ex, YORU + "Models/trash_station.glb", "RecyclingBins", Vector3(ST_X0 + 1.4, 0, ST_Z1 + 0.32), 0.0)
	box_body(col, "RecyclingBinsBody", bins.global_position + Vector3(0, 0.5, 0), Vector3(1.34, 1.04, 0.5), L_FURN)
	# a clock on the wall behind the till, and a drinks poster on the east wall
	instance(ex, YORU + "Models/wall_clock.glb", "WallClock", Vector3(ST_X0 + 0.05, 1.95, -24.0), 90.0)
	var poster := instance(ex, YORU + "Models/poster_drink.glb", "DrinksPoster", Vector3(ST_X1 - 0.04, 1.62, -26.2), -90.0)
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = tex(YORU + "Textures/poster_drink.png")  # shop name painted out (see docs/ASSETS.md)
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pm.roughness = 0.7
	var pmat := mat2("m_yoru_poster_drink", pm)
	for c: Node in poster.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m != null and m.resource_name.begins_with("M_poster_drink"):
				mi.set_surface_override_material(i, pmat)
	# "SALE" price cards on the till-side gondola end
	for k in 2:
		instance(ex, YORU + "Models/price_pop.glb", "PricePop%d" % k, Vector3(_st(-58.36, 0, 0).x - 0.25 + k * 0.5, 1.4, -25.86), 0.0)


## Drinks on four shelves inside each fridge (YumeForge konbini pack, 1 unit = 1 m).
func _fridge_drinks(st: Node3D, fb: AABB, k: int) -> void:
	var drinks := ["Water", "SportsDrink", "BarleyTea", "Milk_Blue"]
	var root_drinks := node3d(st, "FridgeDrinks%d" % k)
	var n := int((fb.size.x - 0.1) / 0.13)
	for row in drinks.size():
		var y := fb.position.y + 0.32 + row * 0.44
		for i in n:
			var x := fb.position.x + 0.07 + i * 0.13
			instance(root_drinks, "res://game/assets/itch/yumeforge_konbini_drinks/glTF/%s.gltf" % drinks[row],
				"Drink%d_%d" % [row, i], Vector3(x, y, fb.get_center().z), 0.0, 1.0)


## The shop's east section (past the store model): floor and ceiling shell, the model's own fluorescent
## strips repeated, gondolas, a back wall of konbini drinks fridges, and hanging aisle signs.
func _shop_extension(s: Node3D, col: Node3D) -> void:
	var ex := node3d(s, "Extension")
	slab(ex, "Floor", Vector3(MODEL_X1, -0.04, ST_Z0), Vector3(ST_X1, 0.01, ST_Z1), m2["shop_floor"], false)
	slab(ex, "Ceiling", Vector3(MODEL_X1 - 0.03, 2.69, ST_Z0), Vector3(ST_X1, 2.74, ST_Z1), m2["shop_ceiling"], false)
	# light strips: a second copy of the store model showing only its ceiling strips, moved 5.6 m east
	var strips := instance(ex, STORE, "LightStrips", Vector3(ST_X + 5.6, -0.076, ST_Z), 0.0, 0.01)
	lvl.set_editable_instance(strips, true)
	for c: Node in strips.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		mi.visible = String(mi.name).begins_with("ceiling_L") and b.position.x > MODEL_X1 - 0.1 and b.end.x < ST_X1 - 0.2
	# gondolas down the middle of the new section
	_jp_gondola(ex, col, "GondolaExt", Vector3(11.75, 0, -27.75), 3, 19, false, [[2, 1, 0]])
	_jp_gondola(ex, col, "GondolaExt2", Vector3(9.45, 0, -27.75), 3, 23, false)
	# shelves all along the east wall, facing into the shop (like the west wall)
	for k in 7:
		_wall_shelf(ex, col, "EastWallShelf%d" % k, Vector3(ST_X1 - 0.03, 0, -24.0 - k * 0.92), -90.0, 10 + k)
	# konbini drinks fridges along the back wall (YumeForge, Japanese labels)
	var yf := "res://game/assets/itch/yumeforge_konbini_drinks/glTF/Fridge.gltf"
	for k in 5:
		var x := MODEL_X1 + 0.55 + k * 1.02
		var fr := instance(ex, yf, "KonbiniFridge%d" % k, Vector3(x, 0, ST_Z0 + 0.42), 0.0, 1.0)
		_konbini_materials(fr)
		var fb := aabb_of(fr)
		box_body(col, "KonbiniFridgeBody%d" % k, fb.get_center(), fb.size, L_FURN)
		_fridge_drinks(ex, fb, 10 + k)
	# hanging aisle signs, in Japanese
	var hangs: Array = [[&"shop_sign_bento", Vector3(_st(-58.36, 0, 0).x, 2.25, -27.75)],
		[&"shop_sign_noodles", Vector3(_st(144.35, 0, 0).x, 2.25, -27.75)], [&"shop_sign_noodles", Vector3(11.75, 2.25, -27.75)], [&"shop_sign_drinks", Vector3(9.45, 2.25, -27.75)],
		[&"shop_sign_drinks", Vector3(5.7, 2.25, ST_Z0 + 1.6)]]
	var n := 0
	for h: Array in hangs:
		var at: Vector3 = h[1]
		var img := "hang_" + String(h[0]).trim_prefix("shop_sign_")
		slab(ex, "HangSign%d" % n, at + Vector3(-0.55, -0.16, -0.008), at + Vector3(0.55, 0.16, 0.008), m2["frame"], false)
		sign_face(ex, "HangFace%dF" % n, img, at + Vector3(0, 0, 0.0085), Vector2(1.08, 0.315), 0.0)
		sign_face(ex, "HangFace%dB" % n, img, at + Vector3(0, 0, -0.0085), Vector2(1.08, 0.315), 180.0)
		# two thin wires up to the ceiling
		for wx: float in [-0.42, 0.42]:
			slab(ex, "HangWire%d_%d" % [n, int(wx > 0)], at + Vector3(wx - 0.003, 0.16, -0.003), Vector3(at.x + wx + 0.003, 2.69, at.z + 0.003), m2["frame"], false)
		n += 1


## The YumeForge pack asks for its glass to be alpha-blended and its label sheet to use the texture's alpha.
func _konbini_materials(model: Node3D) -> void:
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(si) as BaseMaterial3D
			if m == null:
				continue
			if m.resource_name == "Transparent":
				var g := m.duplicate() as BaseMaterial3D
				g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				g.albedo_color.a = minf(g.albedo_color.a, 0.25)
				mi.set_surface_override_material(si, mat2("m_konbini_glass", g))
			elif m.resource_name == "Drawing":
				var d := m.duplicate() as BaseMaterial3D
				d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				d.alpha_scissor_threshold = 0.4
				mi.set_surface_override_material(si, mat2("m_konbini_labels", d))


func _back_corridor() -> void:
	var b := node3d(lvl, "BackCorridor")
	sign_face(b, "StaffOnly", "plate_staff_only", Vector3((STAFF_X0 + STAFF_X1) * 0.5, 2.3, ST_Z0 + 0.006), Vector2(0.64, 0.15), 0.0)
	_staff_room(b)
	# the Lost Property door at the dark end of the corridor
	# set into the wall: only the frame's lip stands proud of the plaster
	var door := fit(b, SF + "house_entrance_door/scene.gltf", "LostPropertyDoor", Vector3(ST_X0 - 0.07, 0, (ST_Z0 + BACK_Z) * 0.5), 2.05, 0.0, 1)
	var db := aabb_of(door)
	_rusty_door(door)
	# on the door panel itself (Object_12), not out at the handle, which sticks out further
	var face := aabb_of(door.find_child("Object_12", true, false) as Node3D).end.x + 0.003
	# an old handwritten notice taped to it, yellowed and water-stained (made_here/signs, tools/make_signs.py)
	var notice := sign_face(b, "LostSign", "notice_lost_property", Vector3(face, 1.58, db.get_center().z + 0.02), Vector2(0.42, 0.31), 90.0)
	notice.rotation_degrees.z = 2.0
	var du := use_body(it_root, "LostPropertyUse", db.get_center() + Vector3(0.05, 0, 0), Vector3(0.12, db.size.y, maxf(db.size.z, 0.8)))
	interact(du, "Try", {"prompt_key": &"prompt_lost_property", "thought_key": &"thought_locked_room", "use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	_marker(markers, "LostDoorLook", db.get_center(), 0.0)
	# one weak, dirty-yellow light above it, just enough to show the rust
	omni2(b, "LostDoorBulb", Vector3(ST_X0 + 0.7, 2.4, db.get_center().z), Color(1.0, 0.8, 0.5), 0.7, 3.2, true)
	_marker(markers, "Shot_Back", Vector3(8.6, 0, BACK_Z + 1.2), 90.0)
	_lost_crate(b)


## The new lost things, waiting on a desk by the Lost Property door to be logged and put away. The things
## themselves are laid out at runtime by game/scripts/lp_lost_crate.gd (whichever dreams Haru has not had).
func _lost_crate(_b: Node3D) -> void:
	# Lost things are found on the way, not on a desk: a crate in the far half of the back alley, the
	# recycling bins outside the shop, the customer end of the till counter. LPLostCrate lays tonight's
	# things on these and makes each one glint, make its own faint sound, and catch Haru's eye when she is near.
	var c := node3d(lvl, "LostCrate", Vector3.ZERO, 0.0)  # at the origin: its children use world positions
	var crate := lvl.find_child("Crate3", true, false) as Node3D
	var ct := aabb_of(crate)
	# an open plastic crate: the things lie on its bottom inside (its box's top is the rim)
	_marker(c, "Slot0", Vector3(ct.get_center().x, ct.position.y + 0.025, ct.get_center().z), 0.0)
	var bins := lvl.find_child("RecyclingBins", true, false) as Node3D
	var bt := aabb_of(bins)
	_marker(c, "Slot1", Vector3(bt.get_center().x + 0.25, bt.end.y, bt.get_center().z), 0.0)
	var counter := lvl.find_child("CheckoutCounter", true, false) as Node3D
	var kt := aabb_of(counter)
	_marker(c, "Slot2", Vector3(kt.get_center().x + 0.12, kt.end.y, kt.position.z + 0.32), 0.0)
	var tick := sfx(KN + "interface_sounds/Audio/tick_004.ogg")
	scripted(c, "res://game/scripts/lp_lost_crate.gd", {"take_sound": sfx(KN + "rpg_audio/Audio/cloth1.ogg"),
		"call_sounds": {"watch": sfx(KN + "interface_sounds/Audio/tick_001.ogg"),
			"radio": load("res://game/assets/itch/psx_horror_pack/Soundtracks/Ambience/AMBIENCE WHITE NOISE.wav")},
		"call_default": tick, "call_every": 2.4, "call_db": -16.0,
		"near_keys": [&"thought_find_alley", &"thought_find_bins", &"thought_find_counter"],
		"intro_key": &"thought_find_intro"})
	_marker(markers, "Shot_LostCrate", Vector3(bt.get_center().x + 0.25, 0, bt.get_center().z + 2.2), 180.0)


## The staff room behind the corridor: a door you open and close, the time clock and lockers by it, a desk
## with the security monitor, a chair and a stool, a steel shelf of spare stock, notices on the wall.
func _staff_room(b: Node3D) -> void:
	var r := node3d(b, "StaffRoom")
	var wall: Material = m2["corridor_wall"]
	var wz := BACK_Z - 0.12  # inner face of the corridor's back wall
	slab(r, "WallW", Vector3(SR_X0 - 0.12, 0, SR_Z0), Vector3(SR_X0, SHOP_H, wz), wall)
	slab(r, "WallE", Vector3(SR_X1, 0, SR_Z0), Vector3(SR_X1 + 0.12, SHOP_H, wz), wall)
	slab(r, "WallS", Vector3(SR_X0 - 0.12, 0, SR_Z0 - 0.12), Vector3(SR_X1 + 0.12, SHOP_H, SR_Z0), wall)
	slab(r, "Ceiling", Vector3(SR_X0, 2.5, SR_Z0), Vector3(SR_X1, 2.55, wz), mat2("m_staff_ceiling", pbr2("m_staff_ceiling_t", PH + "ceiling_interior/", "ceiling_interior", 1.2, Color(0.8, 0.82, 0.78))), false)
	slab(r, "Floor", Vector3(SR_X0, -0.01, SR_Z0), Vector3(SR_X1, 0.012, wz), mat2("m_staff_floor", pbr2("m_staff_floor_t", PH + "old_linoleum_flooring_01/", "old_linoleum_flooring_01", 1.6, Color(0.82, 0.8, 0.74))), false)
	slab(r, "Roof", Vector3(SR_X0 - 0.12, SHOP_H, SR_Z0 - 0.12), Vector3(SR_X1 + 0.12, SHOP_H + 0.25, wz), m2["frame"])
	_staff_door(r)
	sign_face(r, "OfficeSign", "plate_office", Vector3((SRD_X0 + SRD_X1) * 0.5, 2.3, BACK_Z + 0.006), Vector2(0.4, 0.15), 0.0)
	# time clock on the wall just inside the door, lockers along the east wall
	var clock := fit(r, SF + "punch_clock/scene.gltf", "PunchClock", Vector3(10.95, 1.05, wz - 0.21), 0.42, 0.0, 1)
	var cb := aabb_of(clock)
	var cu := use_body(it_root, "PunchClockUse", cb.get_center(), cb.size + Vector3(0.08, 0.08, 0.08))
	interact(cu, "ClockIn", {"prompt_key": &"prompt_clock_in", "mode": 1, "hold_time": 1.0,
		"require_flags": PackedStringArray(["can_clock"]), "forbid_flags": PackedStringArray(["clocked_in"]),
		"set_flags": PackedStringArray(["clocked_in"]), "use_sound": sfx(KN + "impact_sounds/Audio/impactMetal_heavy_000.ogg"), "volume_db": -6.0})
	for i in 4:
		var lk := fit(r, SF + "metal_locker/scene.gltf", "Locker%d" % i, Vector3(SR_X1 - 0.3, 0, wz - 0.45 - i * 0.52), 1.8, 90.0, 1)
		walk_collision(r, "LockerBody%d" % i, lk, 0.05, 2.0)
	# desk with the security monitor against the back wall
	var desk := fit(r, PH + "metal_office_desk/metal_office_desk.gltf", "Desk", Vector3(10.7, 0, SR_Z0 + 0.5), 1.8, 180.0, 0)
	walk_collision(r, "DeskBody", desk, 0.05, 2.0)
	var top := aabb_of(desk).end.y
	var tv := fit(r, PH + "television_02/television_02.gltf", "SecurityMonitor", Vector3(10.2, top, SR_Z0 + 0.35), 0.38, 0.0, 1)
	_cctv(r, tv)
	_corner_monitor()
	fit(r, PH + "clipboard/clipboard.gltf", "Clipboard", Vector3(10.95, top, SR_Z0 + 0.62), 0.32, 170.0, 2)
	fit(r, PH + "binder_notebook/binder_notebook.gltf", "Binder", Vector3(9.95, top, SR_Z0 + 0.82), 0.3, 160.0, 0)
	fit(r, PH + "vintage_stapler/vintage_stapler.gltf", "Stapler", Vector3(11.35, top, SR_Z0 + 0.78), 0.2, 120.0, -1)
	fit(r, PH + "plastic_thermos/plastic_thermos.gltf", "Thermos", Vector3(9.92, top, SR_Z0 + 0.33), 0.3, 30.0, 1)
	fit(r, PH + "stationery_supplies/stationery_supplies.gltf", "Pens", Vector3(10.66, top, SR_Z0 + 0.32), 0.26, 200.0, -1, null, "", Vector3(-90, 0, 0))  # the set is modelled standing up: laid flat
	var ch := fit(r, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "Chair", Vector3(10.6, 0, SR_Z0 + 1.35), 0.82, 10.0, 1)
	walk_collision(r, "ChairBody", ch, 0.05, 1.2)
	var st := fit(r, PH + "metal_stool_02/metal_stool_02.gltf", "Stool", Vector3(12.2, 0, SR_Z0 + 1.0), 0.46, 0.0, 1)
	walk_collision(r, "StoolBody", st, 0.05, 1.0)
	# spare stock on a steel shelf by the west wall
	var sh := fit(r, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "StockShelf", Vector3(SR_X0 + 0.3, 0, SR_Z0 + 0.8), 2.0, 90.0, 1)
	walk_collision(r, "StockShelfBody", sh, 0.05, 2.2)
	var sb := aabb_of(sh)
	for k in 3:
		fit(r, PH + "cardboard_box_01/cardboard_box_01.gltf", "SpareBox%d" % k, Vector3(sb.get_center().x, [0.02, 0.62, 1.22][k] + sb.position.y, sb.get_center().z + (k - 1) * 0.08), 0.28, k * 23.0, 1)
	var cr := fit(r, PH + "plastic_crate_02/plastic_crate_02.gltf", "Crate", Vector3(SR_X0 + 0.35, 0, SR_Z0 + 1.6), 0.25, 90.0, 1)
	walk_collision(r, "CrateBody", cr, 0.05, 1.0)
	fit(r, PH + "fire_alarm/fire_alarm.gltf", "FireAlarm", Vector3(SR_X0 + 0.02, 1.35, wz - 0.5), 0.14, 90.0, 1)
	fit(r, PH + "wall_clock/wall_clock.gltf", "OfficeClock", Vector3(10.7, 1.85, SR_Z0 + 0.03), 0.3, 0.0, 1)
	# notices pinned on the wall above the desk: the shift rota and a reminder
	if not mats.has("paper"):
		mats["paper"] = m2["paper"]
	note(r, "Note_staff_note_rota", Vector3(11.75, 1.55, SR_Z0 + 0.004), 0.0, Vector2(0.3, 0.22), &"staff_note_rota", 44, -2.0)
	note(r, "Note_staff_note_rules", Vector3(12.35, 1.42, SR_Z0 + 0.004), 0.0, Vector2(0.3, 0.2), &"staff_note_rules", 44, 3.0)
	omni2(r, "OfficeLight", Vector3(10.8, 2.35, (SR_Z0 + wz) * 0.5), Color(0.9, 1.0, 0.92), 0.75, 5.0, true)
	zone2(r, "staffroom", Vector3(SR_X0, 0, SR_Z0), Vector3(SR_X1, 3, wz))


## The staff-room door: the frame stays in the wall, the leaf (with its window and handles) turns on
## a JHSwingDoor hinge, opening into the room. It starts open so Sasaki can walk through.
func _staff_door(r: Node3D) -> void:
	const DOOR := SF + "house_entrance_door/scene.gltf"
	var leaf_parts := ["Object_12", "Object_7", "Object_14", "Object_16"]
	var whole := instance(r, DOOR, "DoorMeasure", Vector3.ZERO, 90.0, 1.0)
	var ab := aabb_of(whole)
	var offset := Vector3((SRD_X0 + SRD_X1) * 0.5 - ab.get_center().x, -ab.position.y, BACK_Z - 0.06 - ab.get_center().z)
	whole.free()
	var frame := instance(r, DOOR, "StaffDoorFrame", offset, 90.0, 1.0)
	lvl.set_editable_instance(frame, true)
	for c: Node in frame.find_children("*", "MeshInstance3D", true, false):
		(c as Node3D).visible = not (String(c.name) in leaf_parts)
	# the leaf's own extent decides where the hinge goes (its west edge)
	var probe := instance(r, DOOR, "LeafMeasure", offset, 90.0, 1.0)
	for c: Node in probe.find_children("*", "MeshInstance3D", true, false):
		(c as Node3D).visible = String(c.name) in leaf_parts
	var lb := aabb_of(probe)
	probe.free()
	var hinge_pos := Vector3(lb.position.x, 0.0, lb.get_center().z)
	var hinge := scripted(Node3D.new(), "res://addons/jhorror_core/world/swing_door.gd", {
		"open_angle_deg": 95.0, "start_open": true, "open_flag": &"staff_door_open",
		"open_sound": load(PSX + "Creepy Events Sounds/open door.wav"),
		"close_sound": load(PSX + "Creepy Events Sounds/closing wood door.wav")}) as Node3D
	hinge.position = hinge_pos
	add(r, hinge, "StaffDoor")
	var leaf := instance(hinge, DOOR, "Leaf", offset - hinge_pos, 90.0, 1.0)
	lvl.set_editable_instance(leaf, true)
	for c: Node in leaf.find_children("*", "MeshInstance3D", true, false):
		(c as Node3D).visible = String(c.name) in leaf_parts
	var w := lb.size.x
	var body := AnimatableBody3D.new()
	body.collision_layer = L_WALL
	body.collision_mask = 0
	# follow the hinge as it turns: with physics sync on, the body stayed where the closed door is
	# and blocked the open doorway
	body.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, 2.08, 0.06)
	cs.shape = bs
	cs.name = "Shape"
	cs.position = Vector3(w * 0.5, 1.04, 0.0)
	body.add_child(cs)
	add(hinge, body, "LeafBody")
	var u := use_body(hinge, "DoorUse", Vector3(w * 0.5, 1.05, 0.0), Vector3(w, 2.0, 0.16))
	interact(u, "Door", {"prompt_key": &"prompt_close_door"})


## television_02's glass as parts of the whole model: width, height, and the height of its middle.
const TV_GLASS := Vector3(0.79, 0.575, 0.624)


## The security monitor on the desk shows the shop floor, live, from the camera in the corner by the door.
func _cctv(r: Node3D, tv: Node3D) -> void:
	var cam_at := Vector3(ST_X1 - 0.3, 2.45, ST_Z1 - 0.3)
	var cam_model := fit(lvl.get_node("YoakeMart"), PH + "security_camera_01/security_camera_01.gltf", "SecurityCamera", cam_at + Vector3(0, -0.2, 0), 0.28, rad_to_deg(atan2(6.5 - cam_at.x, -27.0 - cam_at.z)), -1)  # the lens on the shop floor
	cam_only_for_eyes(cam_model)
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 240)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add(r, vp, "CctvFeed")
	var cam := Camera3D.new()
	cam.fov = 82.0
	cam.position = cam_at
	add(vp, cam, "CctvCamera")
	cam.set_cull_mask_value(19, false)  # the pale customer is not on camera
	cam.set_cull_mask_value(18, false)  # nor are the cameras themselves (a camera cannot film itself)
	cam.look_at_from_position(cam_at, Vector3(6.5, 0.6, -27.0), Vector3.UP)
	var tb := aabb_of(tv)
	var scr := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(tb.size.x * TV_GLASS.x, tb.size.y * TV_GLASS.y)  # the model's glass, measured from a front view
	scr.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.75, 0.9, 0.8)
	var vt := ViewportTexture.new()
	vt.viewport_path = lvl.get_path_to(vp)
	m.albedo_texture = vt
	m.resource_local_to_scene = true
	scr.material_override = m
	scr.position = Vector3(tb.get_center().x, tb.position.y + tb.size.y * TV_GLASS.z, tb.end.z + 0.004)
	add(r, scr, "CctvScreen")
	omni2(r, "CctvGlow", scr.position + Vector3(0, 0, 0.3), Color(0.6, 0.85, 0.75), 0.25, 1.6)


## An old TV up in the top corner behind the till (west wall meets the glass), on a small wall shelf, tipped
## towards the shop. It plays a looping video that cuts to static now and then, and sometimes to the shop camera
## (JHTvChannel), so a later story beat can put something on it.
func _corner_monitor() -> void:
	var st := lvl.get_node("YoakeMart") as Node3D
	var piv := node3d(st, "CornerMonitor")
	# built facing +z at the origin, then turned and lifted into the corner
	var tv := fit(piv, PH + "television_02/television_02.gltf", "Monitor", Vector3.ZERO, 0.42, 0.0, 0)
	var tb := aabb_of(tv)
	slab(piv, "WallShelf", Vector3(tb.position.x - 0.04, -0.03, tb.position.z - 0.02), Vector3(tb.end.x + 0.04, 0.0, tb.end.z + 0.06), m2["frame"], false)
	var hiss := AudioStreamPlayer3D.new()
	hiss.unit_size = 3.0
	hiss.volume_db = -10.0
	hiss.bus = &"SFX"
	add(piv, hiss, "Hiss")
	var vids: Array[VideoStream] = [load("res://game/assets/wikimedia/aquarium_clip/aquarium.ogv")]
	var ch := scripted(SubViewport.new(), "res://addons/jhorror_core/props/tv_channel.gd", {
		"videos": vids,
		"static_sound": load(PSX_AMB + "AMBIENCE WHITE NOISE.wav")}) as SubViewport
	ch.size = Vector2i(320, 240)
	add(st, ch, "CornerTvChannel")
	setp(ch, "feed_viewport", ch.get_path_to(lvl.find_child("CctvFeed", true, false)))
	setp(ch, "sound_player", ch.get_path_to(hiss))
	var scr := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(tb.size.x * TV_GLASS.x, tb.size.y * TV_GLASS.y)  # the model's glass, measured from a front view
	scr.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.9, 0.88)
	var vt := ViewportTexture.new()
	vt.viewport_path = lvl.get_path_to(ch)
	m.albedo_texture = vt
	m.resource_local_to_scene = true
	scr.material_override = m
	scr.position = Vector3(tb.get_center().x, tb.position.y + tb.size.y * TV_GLASS.z, tb.end.z + 0.004)
	add(piv, scr, "Screen")
	hiss.position = scr.position
	omni2(piv, "Glow", scr.position + Vector3(0, -0.1, 0.35), Color(0.6, 0.85, 0.75), 0.5, 1.8)
	piv.rotation_degrees.y = 135.0  # screen towards the till and the aisles
	piv.position = Vector3(ST_X0 + 0.34, 2.02, ST_Z1 - 0.36)


## The old radio on the office desk: E switches it on or off; it plays calm late-night music, and a
## story beat can cut in with the news later (JHRadio.interrupt / EventBus "radio_interrupt").
func _radio(r: Node3D, at: Vector3, yaw: float = 180.0) -> void:
	var tracks: Array[AudioStream] = []
	for f: String in DirAccess.get_files_at(INC):
		if f.ends_with(".mp3"):
			tracks.append(load(INC + f))
	var radio := scripted(Node3D.new(), "res://addons/jhorror_core/audio/radio.gd", {"tracks": tracks, "volume_db": -6.0, "unit_size": 5.0,
		"static_sound": load(PSX_AMB + "AMBIENCE WHITE NOISE.wav"), "switch_sound": sfx(KN + "interface_sounds/Audio/switch_002.ogg")}) as Node3D
	radio.position = at
	add(r, radio, "Radio")
	var box := fit(radio, PH + "boombox/boombox.gltf", "Boombox", at, 0.42, yaw, -1)
	var bb := aabb_of(box)
	var u := use_body(radio, "RadioUse", bb.get_center() - at, bb.size + Vector3(0.04, 0.04, 0.04))
	interact(u, "Switch", {"prompt_key": &"prompt_radio_on"})


## The checkout counter: blue and white with drawers on the clerk's side, in place of the store model's plain
## box and just as long (2.3 m), so there is still a way round its end to the clerk's side. The model's flat
## top is low (0.537 of a 2.3 m-long copy), so it is stretched upwards until the top meets the till (0.765 m).
const COUNTER_TOP := 0.765
func _checkout_counter(st: Node3D, col: Node3D) -> void:
	var c := fit(st, SF + "cash_counter_checkout/scene.gltf", "CheckoutCounter", Vector3(3.95, 0, -22.86 - 1.15), 2.3, -90.0, 2)
	c.scale.y *= COUNTER_TOP / 0.5367
	var b := aabb_of(c)
	c.global_position.y -= b.position.y
	b = aabb_of(c)
	box_body(col, "CheckoutCounterBody", Vector3(b.get_center().x, COUNTER_TOP * 0.5, b.get_center().z), Vector3(b.size.x, COUNTER_TOP, b.size.z), L_FURN)


## The clerk's back counter against the wall behind the till: a metal desk with the radio; the old CCTV
## monitor goes on its far end later (_corner_monitor, once the camera feed exists). Kept slim so the clerk still has room to stand at the register.
func _back_counter(st: Node3D, col: Node3D) -> void:
	var desk := fit(st, PH + "metal_office_desk/metal_office_desk.gltf", "BackCounter", Vector3(2.5, 0, -24.3), 1.25, 90.0, 2)
	var db := aabb_of(desk)
	desk.global_position += Vector3(ST_X0 + 0.02 - db.position.x, 0, 0)  # back edge against the wall
	db = aabb_of(desk)
	walk_collision(col, "BackCounterBody", desk, 0.05, 2.0)
	var top := db.end.y
	var cx := db.get_center().x
	_radio(st, Vector3(cx, top, db.position.z + 0.3), 90.0)


## A soft-edged blotch texture for smudges and spills: noise faded out towards the edges.
func _blotch(nm: String, col: Color, freq: float, cut: float, sharp: float = 4.0) -> Texture2D:
	var path := DIR2 + "materials/%s.res" % nm
	if ResourceLoader.exists(path):
		return load(path)
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var nz := FastNoiseLite.new()
	nz.frequency = freq
	nz.fractal_octaves = 4
	nz.seed = nm.hash()
	for y in 256:
		for x in 256:
			var d := Vector2(x - 128, y - 128).length() / 128.0
			var v := (nz.get_noise_2d(x, y) + 1.0) * 0.5
			var a := clampf((v - cut) * sharp, 0.0, 1.0) * clampf((1.0 - d) * 1.6, 0.0, 1.0)
			img.set_pixel(x, y, Color(col, col.a * a))
	img.generate_mipmaps()
	return save_res(ImageTexture.create_from_image(img), path)


## Tonight's job pool beyond restocking, expired food and sweeping: smudges on the windows, a spilled
## drink in an aisle (wet-floor sign first), baskets left lying around. Each night draws a few
## (JHJobDraw); the mess of a job left out is never there.
func _pool_jobs(ns: Node3D) -> void:
	var drink := PackedStringArray(["shift_started"])
	# --- window smudges: spray and wipe with the glass cleaner from the back
	var cleaner := carry(it_root, CARRY, "GlassCleaner", Vector3(6.2, 0, BACK_Z + 0.2), Vector3(0.12, 0.3, 0.1),
		{"item_tag": &"cleaner", "prompt_key": &"prompt_pick_cleaner", "require_flags": PackedStringArray(["shift_started", "job:n_glass"]),
		"hold_position": Vector3(0.16, -0.2, -0.42), "hold_rotation_deg": Vector3(0, -30, 0)})
	carry_visual(cleaner, PH + "multi_cleaner_bottle/multi_cleaner_bottle.gltf", 1.0)
	var smudge_tex := _blotch("t_smudge3", Color(0.88, 0.88, 0.82, 0.6), 0.012, 0.28, 2.2)  # greasy, soft-edged
	var spots := [Vector3(5.3, 0.98, ST_Z1 - 0.02), Vector3(10.4, 1.08, ST_Z1 - 0.02), Vector3(13.2, 0.92, ST_Z1 - 0.02)]
	var wipe_tool := tool_scene(SF + "filthy_bar_towel/scene.gltf", "towel_wipe", 0.24)
	var wt := wipe_tool.instantiate() as Node3D
	lvl.add_child(wt)
	var wtb := aabb_of(wt)
	wt.free()
	var thin := 0 if wtb.size.x <= minf(wtb.size.y, wtb.size.z) else (1 if wtb.size.y <= wtb.size.z else 2)
	var wipe_axis := Vector3.ZERO
	wipe_axis[thin] = 1.0  # out of the back of the folded cloth; its other side goes on the glass
	var wipe_tip := -wipe_axis * wtb.size[thin] * 0.5
	for i in 3:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.55, 0.45)
		q.mesh = qm
		var m := StandardMaterial3D.new()
		m.albedo_texture = smudge_tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.9
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = spots[i]
		q.rotation_degrees = Vector3(0, 180, i * 40.0)
		add(ns, q, "Smudge%d" % i)
		reactor(q, "WhenClean", {"when_flags": PackedStringArray(["smudge%d_clean" % i]), "hide_nodes": [NodePath("..")]})
		var su := use_body(it_root, "SmudgeUse%d" % i, spots[i] + Vector3(0, 0, -0.04), Vector3(0.6, 0.5, 0.08))
		interact(su, "Wipe", {"prompt_key": &"prompt_wipe_glass", "mode": 2, "hold_time": 5.0, "require_item": &"cleaner", "keep_progress": true,
			"hand_tool": wipe_tool, "work_motion": 1, "work_area": Vector2(0.2, 0.15), "work_tool_axis": wipe_axis, "work_tool_tip": wipe_tip,
			"require_flags": PackedStringArray(["shift_started", "job:n_glass"]), "forbid_flags": PackedStringArray(["smudge%d_clean" % i]),
			"set_flags": PackedStringArray(["smudge%d_clean" % i]), "add_counter": &"glass_wiped",
			"pulse_sound": sfx(KN + "rpg_audio/Audio/cloth3.ogg"), "volume_db": -6.0})
		var fd := scripted(Node.new(), "res://addons/jhorror_core/interaction/scrub_fade.gd", {"shrink_to": 0.8, "dust_color": Color(0.9, 0.95, 1.0, 0.35)})
		add(su.get_node("Wipe"), fd, "Fade")
		setp(fd, "interactable", fd.get_path_to(su.get_node("Wipe")))
		var ft: Array[NodePath] = [fd.get_path_to(q)]
		setp(fd, "targets", ft)
	# --- a spilled drink in the middle aisle: put the wet-floor sign out, then mop it up
	var spill_at := Vector3(10.6, 0, -27.1)
	var sign := carry(it_root, CARRY, "WetFloorSign", Vector3(5.5, 0, BACK_Z + 0.3), Vector3(0.3, 0.62, 0.35),
		{"item_tag": &"wet_sign", "prompt_key": &"prompt_pick_sign", "require_flags": PackedStringArray(["shift_started", "job:n_spill"]),
		"hold_position": Vector3(0.18, -0.55, -0.6), "hold_rotation_deg": Vector3(0, 90, 0)})
	carry_visual(sign, PH + "WetFloorSign_01/WetFloorSign_01.gltf", 1.0)
	var spill := Decal.new()
	spill.texture_albedo = _blotch("t_spill2", Color(0.36, 0.2, 0.04, 0.95), 0.015, 0.3, 3.0)
	spill.size = Vector3(1.3, 0.3, 1.05)
	spill.position = spill_at + Vector3(0, 0.05, 0)
	spill.cull_mask = 1
	add(ns, spill, "Spill")
	reactor(spill, "WhenClean", {"when_flags": PackedStringArray(["spill_clean"]), "hide_nodes": [NodePath("..")]})
	var bottle := node3d(ns, "SpilledBottle", spill_at + Vector3(0.38, 0.05, 0.2))
	_jcs_dress(instance(bottle, JCS + "Models/Product_PET2L.fbx", "Visual", Vector3.ZERO, 0.0))
	bottle.rotation_degrees = Vector3(0, 35, 90)
	reactor(bottle, "WhenClean", {"when_flags": PackedStringArray(["spill_clean"]), "hide_nodes": [NodePath("..")]})
	var sign_use := use_body(it_root, "SpillSignUse", spill_at + Vector3(0, 0.1, 0.75), Vector3(0.7, 0.2, 0.5))
	var sp := scripted(Node3D.new(), "res://addons/jhorror_core/interaction/place_spot.gd", {}) as Node3D
	sp.position = spill_at + Vector3(0, 0, 0.75)
	sp.rotation_degrees.y = 0.0
	setp(sp, "accept_tags", PackedStringArray(["wet_sign"]))
	setp(sp, "prompt_key", &"prompt_place_sign")
	setp(sp, "set_flags", PackedStringArray(["spill_sign_out"]))
	setp(sp, "place_sound", sfx(KN + "impact_sounds/Audio/impactPlank_medium_000.ogg"))
	add(ns, sp, "SpillSignSpot")
	setp(sp, "target_body", sp.get_path_to(sign_use))
	# the mop and its bucket stand in the back by the wet-floor sign
	var mop := carry(it_root, CARRY, "Mop", Vector3(8.3, 0, BACK_Z + 0.3), Vector3(0.3, 1.3, 0.3),
		{"item_tag": &"mop", "prompt_key": &"prompt_pick_mop", "require_flags": PackedStringArray(["shift_started", "job:n_spill"]),
		"hold_position": Vector3(0.22, -0.95, -0.55), "hold_rotation_deg": Vector3(-25.0, 0.0, 0.0)})
	var mv := instance(mop, SF + "mop_bucket_low_poly/scene.gltf", "Visual", Vector3.ZERO, 0.0, MOP_SCALE)
	_keep_parts(mv, ["Object_7", "Object_8"])  # the mop alone (the file also holds a bucket, a floor and a sky)
	mv.rotation_degrees.z = -34.7  # its handle stands upright
	mv.position = -(mv.transform.basis * MOP_TIP)  # the bottom of the mop head at the item's origin
	var bucket := instance(ns, SF + "mop_bucket_low_poly/scene.gltf", "MopBucket", Vector3.ZERO, 20.0, MOP_SCALE)
	_keep_parts(bucket, ["Object_4", "Object_5", "Object_6"])
	var bkb := aabb_of(bucket)
	bucket.global_position += Vector3(7.85, 0, BACK_Z + 0.4) - Vector3(bkb.get_center().x, bkb.position.y, bkb.get_center().z)
	var mu := use_body(it_root, "SpillUse", spill_at + Vector3(0, 0.03, 0), Vector3(1.0, 0.06, 0.8))
	interact(mu, "Mop", {"prompt_key": &"prompt_mop", "mode": 2, "hold_time": 6.0, "keep_progress": true, "require_item": &"mop",
		"work_motion": 2, "work_area": Vector2(0.4, 0.3), "work_tool_axis": Vector3.UP, "work_tool_tip": Vector3.ZERO,
		"require_flags": PackedStringArray(["shift_started", "job:n_spill", "spill_sign_out"]), "forbid_flags": PackedStringArray(["spill_clean"]),
		"unavailable_thought_key": &"thought_sign_first", "hide_when_unavailable": false,
		"set_flags": PackedStringArray(["spill_clean"]), "pulse_sound": fs("339961_plastic_bag_rustle"), "volume_db": -12.0})
	var mf := scripted(Node.new(), "res://addons/jhorror_core/interaction/scrub_fade.gd", {"shrink_to": 0.6, "dust_color": Color(0.5, 0.35, 0.15, 0.0)})
	add(mu.get_node("Mop"), mf, "Fade")
	setp(mf, "interactable", mf.get_path_to(mu.get_node("Mop")))
	var mt: Array[NodePath] = [mf.get_path_to(spill)]
	setp(mf, "targets", mt)
	# --- baskets left lying in the aisles: carry each back to the stack by the door
	var stack := lvl.find_child("Baskets", true, false) as Node3D
	var sb := aabb_of(stack)
	var stack_use := use_body(it_root, "BasketStackUse", sb.get_center(), sb.size + Vector3(0.06, 0.06, 0.06))
	var strays := [[Vector3(6.05, 0, -26.3), 20.0], [Vector3(13.7, 0, -25.4), -55.0], [Vector3(8.2, 0, -30.2), 80.0]]
	for i in 3:
		var bk := carry(it_root, CARRY, "StrayBasket%d" % i, strays[i][0], Vector3(0.5, 0.22, 0.34),
			{"item_tag": &"basket", "prompt_key": &"prompt_pick_basket", "require_flags": PackedStringArray(["shift_started", "job:n_baskets"]),
			"hold_position": Vector3(0.05, -0.35, -0.55), "pickup_sound": sfx(KN + "rpg_audio/Audio/cloth2.ogg")}, strays[i][1])
		_jcs_dress(carry_visual(bk, JCS + "Models/Basket.fbx", 1.0))
		reactor(bk, "WhenTidy", {"when_flags": PackedStringArray(["baskets_tidy"]), "hide_nodes": [NodePath("..")]})
		var bs := scripted(Node3D.new(), "res://addons/jhorror_core/interaction/place_spot.gd", {}) as Node3D
		bs.position = Vector3(sb.get_center().x, sb.end.y + i * 0.07, sb.get_center().z)
		setp(bs, "accept_tags", PackedStringArray(["basket"]))
		setp(bs, "prompt_key", &"prompt_stack_basket")
		setp(bs, "add_counter", &"baskets_returned")
		setp(bs, "lock_items", true)
		setp(bs, "place_sound", sfx(KN + "impact_sounds/Audio/impactPlate_light_000.ogg"))
		add(ns, bs, "BasketSlot%d" % i)
		setp(bs, "target_body", bs.get_path_to(stack_use))


## The barcode scanner's beep: a short pure tone (that is all a real one is), made once and saved.
func _scan_beep() -> AudioStream:
	var path := DIR2 + "sfx/scan_beep.tres"
	if ResourceLoader.exists(path):
		return load(path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR2 + "sfx"))
	var rate := 44100
	var n := int(rate * 0.11)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var env := minf(1.0, minf(t / 0.004, (0.11 - t) / 0.01))
		var v := sin(TAU * 2730.0 * t) * 0.55 * env
		data.encode_s16(i * 2, int(v * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return save_res(w, path)


## Thin aluminium edges round a sliding glass panel (room-shell trim), so the closed door reads as a door.
func _door_frame(panel: MeshInstance3D, w: float) -> void:
	var t := 0.045
	var bars: Array = [[Vector3(-w * 0.5, -1.1, -0.02), Vector3(-w * 0.5 + t, 1.1, 0.02)], [Vector3(w * 0.5 - t, -1.1, -0.02), Vector3(w * 0.5, 1.1, 0.02)],
		[Vector3(-w * 0.5, 1.1 - t, -0.02), Vector3(w * 0.5, 1.1, 0.02)], [Vector3(-w * 0.5, -1.1, -0.02), Vector3(w * 0.5, -1.1 + 0.12, 0.02)],
		[Vector3(-w * 0.5, -0.1, -0.02), Vector3(w * 0.5, -0.07, 0.02)]]
	for i in bars.size():
		slab(panel, "Edge%d" % i, bars[i][0], bars[i][1], m2["frame"], false)


## The Lost Property door: an old steel door gone to rust, its window filmed with grime (Poly Haven textures).
func _rusty_door(door: Node3D) -> void:
	var leaf := pbr2("m_lost_door_leaf", PH + "rusty_metal_02/", "rusty_metal_02", 0.9, Color(0.78, 0.7, 0.62))
	var frame := pbr2("m_lost_door_frame", PH + "green_metal_rust/", "green_metal_rust", 1.4, Color(0.6, 0.62, 0.55))
	var grime := StandardMaterial3D.new()
	grime.albedo_texture = tex(PH + "rusty_metal_02/rusty_metal_02_diffuse_1k.jpg")
	grime.albedo_color = Color(0.16, 0.12, 0.09, 0.88)
	grime.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grime.roughness = 0.9
	var glass := mat2("m_lost_door_grime", grime)
	lvl.set_editable_instance(door, true)  # or the material changes inside the model are not saved
	for c: Node in door.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var on := m.resource_name if m != null else ""
			mi.set_surface_override_material(i, glass if on.contains("glass") else (leaf if on == "metal-DarkGrey" else frame))


# ---------------------------------------------------------------------------- light, sound

func _lights_and_env() -> void:
	var l := node3d(lvl, "Lighting")
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.02, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.36, 0.48)
	env.ambient_light_energy = 0.22
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.06, 0.09)
	env.fog_density = 0.028
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_hdr_threshold = 1.1
	we.environment = env
	add(l, we, "WorldEnvironment")
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.45, 0.52, 0.75)
	moon.light_energy = 0.12
	moon.rotation_degrees = Vector3(-50, 35, 0)
	moon.shadow_enabled = false
	moon.light_cull_mask = 0xFFFFF & ~MAZE_LAYER  # not under the street
	add(l, moon, "Moon")
	# corridor lamps outside each upper-floor door; the one by Haru's door hums and flickers
	for i in 4:
		var lx: float = [2.45, 5.95, 9.45, 12.95][i]
		omni2(l, "CorridorLamp%d" % i, _apt(lx - 0.6, FLOOR2 + 2.2, 1.3), Color(0.85, 0.92, 1.0), 0.9 if i != 1 else 0.5, 3.6, i == 2)
		omni2(l, "GroundLamp%d" % i, _apt(lx - 0.6, 2.2, 1.3), Color(0.85, 0.92, 1.0), 0.6, 3.2)
	# shop: bright cold fluorescent light, spilling out onto the pavement
	for x: float in [3.6, 5.65, 7.7, 9.9, 12.1, 14.0]:
		for z: float in [-24.5, -27.3, -30.0]:
			omni2(l, "ShopLight_%d_%d" % [int(x * 10), int(-z * 10)], Vector3(x, 2.55, z), Color(0.93, 1.0, 0.98), 0.85, 5.0, x == 5.65 and z == -27.3)
	var spill := SpotLight3D.new()
	spill.position = Vector3((ST_X0 + ST_X1) * 0.5, 2.3, ST_Z1 - 0.6)
	spill.rotation_degrees = Vector3(-40, 0, 0)
	spill.light_color = Color(0.9, 1.0, 0.97)
	spill.light_energy = 2.5
	spill.spot_range = 9.0
	spill.spot_angle = 60.0
	add(l, spill, "ShopSpill")
	omni2(l, "StairFootLamp", _apt(15.55, 2.4, -3.8), Color(0.85, 0.92, 1.0), 0.6, 4.0)
	omni2(l, "BackLight", Vector3(6.0, 2.4, (ST_Z0 + BACK_Z) * 0.5), Color(0.85, 1.0, 0.85), 0.55, 4.5, true)
	omni2(l, "BackLightEast", Vector3(12.0, 2.4, (ST_Z0 + BACK_Z) * 0.5), Color(0.85, 1.0, 0.85), 0.35, 4.5)
	omni2(l, "BackLightDoorEnd", Vector3(3.2, 2.4, (ST_Z0 + BACK_Z) * 0.5), Color(0.85, 1.0, 0.85), 0.12, 2.5)


func _sounds2() -> void:
	var s := node3d(lvl, "Sounds")
	var rain := AudioStreamPlayer.new()
	var rs := fs("592345_rain_on_balcony")
	if rs is AudioStreamWAV:
		(rs as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	rain.stream = rs
	rain.bus = &"Ambience"
	rain.volume_db = -10.0
	rain.autoplay = true
	add(s, rain, "Rain")
	var hum := AudioStreamPlayer3D.new()
	hum.stream = fs("413566_fridge_hum")
	hum.bus = &"Ambience"
	hum.volume_db = 6.0
	hum.unit_size = 2.0
	hum.autoplay = true
	hum.position = Vector3(-3.0, 1.0, -11.2)
	add(s, hum, "VendingHum")
	var shop_hum := AudioStreamPlayer3D.new()
	shop_hum.stream = fs("413566_fridge_hum")
	shop_hum.bus = &"Ambience"
	shop_hum.volume_db = 8.0
	shop_hum.unit_size = 3.0
	shop_hum.autoplay = true
	shop_hum.position = Vector3(ST_X, 1.0, ST_Z0 + 0.8)
	add(s, shop_hum, "ShopFridgeHum")
	var buzz := AudioStreamPlayer3D.new()
	buzz.stream = fs("484157_fluorescent_flicker")
	buzz.bus = &"Ambience"
	buzz.volume_db = -8.0
	buzz.unit_size = 1.5
	buzz.autoplay = true
	buzz.position = Vector3(3.2, 2.4, (ST_Z0 + BACK_Z) * 0.5)
	add(s, buzz, "BackCorridorBuzz")
	var train := scripted(AudioStreamPlayer3D.new(), "res://addons/jhorror_core/audio/random_sound_emitter.gd",
		{"streams": [fs("593082_distant_train")], "interval_min": 50.0, "interval_max": 110.0, "first_delay": 35.0}) as AudioStreamPlayer3D
	train.bus = &"Ambience"
	train.volume_db = -6.0
	train.unit_size = 40.0
	train.position = Vector3(-30, 4, -30)
	add(s, train, "DistantTrain")
	# now and then a car passes somewhere out of sight
	var far_car := scripted(AudioStreamPlayer3D.new(), "res://addons/jhorror_core/audio/random_sound_emitter.gd",
		{"streams": [fs("268865_car_passing_distance")], "interval_min": 40.0, "interval_max": 90.0, "first_delay": 20.0}) as AudioStreamPlayer3D
	far_car.bus = &"Ambience"
	far_car.volume_db = -8.0
	far_car.unit_size = 30.0
	far_car.position = Vector3(40, 2, -45)
	add(s, far_car, "DistantCar")


# ---------------------------------------------------------------------------- people

## Recolour some of a model's surfaces by material name.
func recolour(model: Node3D, by_name: Dictionary) -> void:
	lvl.set_editable_instance(model, true)
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m != null and by_name.has(m.resource_name):
				mi.set_surface_override_material(i, by_name[m.resource_name])


const KC := "res://game/assets/itch/katcho_free_characters/"
const SONODA_BENDS := {"Back": 6.0, "Chest": 30.0, "Neck": 14.0, "Head": -46.0,
	"Arm_Upper.L": -30.0, "Arm_Upper.R": -30.0, "Arm_Lower.L": -20.0, "Arm_Lower.R": -20.0}
const CUST2_LIFT := {"chest": -8.0, "neck": -22.0, "head": -30.0}


## A low-poly PS1-style person (katcho pack) with its own skeleton and animations. Sized to `height` by its
## meshes, feet on the ground; `hide` lists meshes to leave out (spare heads, a walking stick).
func kc_person(parent: Node3D, file: String, skin: String, height: float, hide: Array = [], tint: Color = Color.WHITE) -> Node3D:
	var m := instance(parent, KC + file, "Model", Vector3.ZERO, 0.0)
	lvl.set_editable_instance(m, true)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex(KC + skin)
	mat.albedo_color = tint
	# hard texels like the old consoles these models imitate
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.9
	var shared := mat2("m_kc_" + skin.get_file().get_basename() + ("" if tint == Color.WHITE else "_dim"), mat)
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var leave := false
		for h: String in hide:
			if String(mi.name).begins_with(h):
				leave = true
		mi.visible = not leave
		mi.material_override = shared
	var bb := aabb_of(m)
	var k := height / bb.size.y
	m.scale = Vector3.ONE * k
	m.position.y = -(bb.position.y - parent.global_position.y) * k
	print(file, " box ", bb, " scale ", k)
	return m


## Copies of a model's own clips with the listed bones' tracks taken out, so those bones stay in their
## rest pose (and a JHHunchPose can place them); saved as the actor's extra "npc" library.
func kc_quiet_clips(file: String, clips: Dictionary, still_bones: Array) -> AnimationLibrary:
	var sc: Node = (load(KC + file) as PackedScene).instantiate()
	var ap := sc.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var lib := AnimationLibrary.new()
	for key: String in clips:
		var a := (ap.get_animation(clips[key]) as Animation).duplicate(true) as Animation
		a.loop_mode = Animation.LOOP_LINEAR
		for t in range(a.get_track_count() - 1, -1, -1):
			var bone := String(a.track_get_path(t)).get_slice(":", 1)
			if bone in still_bones:
				a.remove_track(t)
		lib.add_animation(StringName(key), a)
	sc.free()
	return save_res(lib, DATA2 + "anims_%s.tres" % file.get_file().get_basename()) as AnimationLibrary


func _hunch(sk_owner: Node3D, actor: Node3D, bends: Dictionary) -> void:
	var sk := sk_owner.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var h := scripted(SkeletonModifier3D.new(), "res://addons/jhorror_core/npc/hunch_pose.gd", {"bends": bends})
	add(sk, h, "Hunch")
	setp(h, "facing_node", h.get_path_to(actor))


func _people() -> Dictionary:
	var p := node3d(lvl, "People")
	var steps: Array = []
	for i in 5:
		steps.append(sfx(KN + "impact_sounds/Audio/footstep_concrete_00%d.ogg" % i))
	# Sasaki, the evening clerk, behind the counter
	var cpos := (markers.get_node("ClerkCounter") as Node3D).position
	var clerk := scripted(Node3D.new(), "res://addons/jhorror_core/npc/npc_actor.gd",
		{"idle_anim": &"idle", "walk_anim": &"walk", "walk_speed": 1.0, "step_interval": 0.6, "step_sounds": steps}) as Node3D
	clerk.position = cpos
	clerk.rotation_degrees.y = 90.0
	add(p, clerk, "Clerk")
	clerk.add_to_group(&"door_opener", true)
	kc_person(clerk, "john_doe/john_doe.glb", "john_doe/paintSkin.png", 1.72)
	# Mrs. Sonoda: hidden until she is suddenly behind Haru. Small, grey and bent nearly double, her head
	# lifted to stare up at Haru, her arms hanging in front of her
	var sonoda := scripted(Node3D.new(), "res://addons/jhorror_core/npc/npc_actor.gd",
		{"idle_anim": &"idle", "walk_anim": &"walk", "walk_speed": 0.88, "step_sounds": steps, "step_interval": 0.75,
		"step_volume_db": -18.0, "animation_library": kc_quiet_clips("granny/granny.glb", {"idle": "Oidle", "walk": "Owalk"},
		["Arm_Upper.L", "Arm_Lower.L", "Hand.L", "Arm_Upper.R", "Arm_Lower.R", "Hand.R"])}) as Node3D
	sonoda.position = _apt(12.95, FLOOR2, 1.4)
	add(p, sonoda, "Sonoda")
	var sm := kc_person(sonoda, "granny/granny.glb", "granny/granny.png", 1.42, ["Cane"], Color(0.62, 0.6, 0.62))
	_hunch(sm, sonoda, SONODA_BENDS)
	# night-shift customers: a man on his way home from work, then a woman from an office. Both carry
	# themselves a little wrong: heavy, head low, too still
	var custs: Array[Node3D] = []
	for c: Array in [["Customer1", "male/male_z.glb", "male/male_z01.png", 1.74, 1.05, &"idlez_01", &"walkz_03", []],
			["Customer2", "female/female_z.glb", "female/female_base_001.png", 1.6, 0.85, &"idlez_001", &"walkz_001", ["zf_head_02"]]]:
		var cu := scripted(Node3D.new(), "res://addons/jhorror_core/npc/npc_actor.gd",
			{"idle_anim": c[5], "walk_anim": c[6], "walk_speed": c[4], "step_sounds": steps, "step_interval": 0.62}) as Node3D
		cu.position = Vector3(7.8, 0, -18.5)
		add(p, cu, c[0])
		var cm := kc_person(cu, c[1], c[2], c[3], c[7])
		if c[0] == "Customer2":
			# her own clips hang the head on the chest; lift it so she looks tired, not dead
			_hunch(cm, cu, CUST2_LIFT)
		custs.append(cu)
	return {"clerk": clerk, "sonoda": sonoda, "customers": custs}


func _zones2() -> void:
	var z := node3d(lvl, "Zones")
	# the alley (the "street" zone keeps its name: night 1's phone call rings there)
	zone2(z, "street", Vector3(ALLEY_A0, 0, 12.0), Vector3(ALLEY_A1, 3, 17.0))
	zone2(z, "vending", Vector3(ALLEY_A0, 0, ALLEY_JOG0), Vector3(ALLEY_B0, 3, 6.5))
	zone2(z, "alley_cat", Vector3(ALLEY_A0, 0, 11.9), Vector3(ALLEY_A1, 3, 13.2))
	zone2(z, "alley_flick", Vector3(ALLEY_A0, 0, 10.4), Vector3(ALLEY_A1, 3, 11.8))
	zone2(z, "alley_jog", Vector3(ALLEY_A1, 0, ALLEY_JOG0), Vector3(ALLEY_B1, 3, ALLEY_JOG1))
	zone2(z, "alley_b", Vector3(ALLEY_B0, 0, -1.0), Vector3(ALLEY_B1, 3, 1.6))
	# night 1: as Haru turns into the far half, the woman leans out at its end
	zone2(z, "alley_b2", Vector3(ALLEY_B0, 0, 0.5), Vector3(ALLEY_B1, 3, 2.5))
	zone2(z, "alley_exit", Vector3(ALLEY_B0, 0, ALLEY_EXIT - 0.8), Vector3(ALLEY_B1, 3, ALLEY_EXIT + 1.2))
	zone2(z, "store", Vector3(ST_X0, 0, ST_Z0), Vector3(ST_X1, 3, ST_Z1 - 0.4))
	zone2(z, "back", Vector3(ST_X0, 0, BACK_Z), Vector3(ST_X1, 3, ST_Z0 - 0.15))


# ---------------------------------------------------------------------------- the night shift

## The four jobs on the night list once Sasaki has gone: serve two customers, restock three empty
## shelf sections from boxes in the back, bin yesterday's onigiri, and sweep the dirt by the door.
## Everything here is ordinary carryables, interactables and flag reactors; only the customers' walking
## is a script (game/scripts/konbini_customers.gd).
func _night_shift(people: Dictionary) -> void:
	var ns := node3d(lvl, "NightShift")
	var shift := PackedStringArray(["shift_started"])
	# boxes of stock in the back corridor
	for i in 3:
		var bx := carry(it_root, CARRY, "StockBox%d" % i, Vector3(3.4 + i * 0.6, 0, BACK_Z + 0.32), Vector3(0.42, 0.3, 0.32),
			{"item_tag": &"stock_box", "prompt_key": &"prompt_pick_box", "require_flags": PackedStringArray(["shift_started", "job:n_restock"]),
			"hold_position": Vector3(0.0, -0.3, -0.55), "pickup_sound": sfx(KN + "rpg_audio/Audio/cloth2.ogg")}, 8.0 - i * 11.0)
		carry_visual(bx, PH + "cardboard_box_01/cardboard_box_01.gltf", 0.8)
	# a broom by the lockers, and the waste bin next to the time clock
	var br := carry(it_root, CARRY, "Broom", Vector3(6.75, 0, BACK_Z + 0.22), Vector3(0.3, 1.3, 0.24),
		{"item_tag": &"broom", "prompt_key": &"prompt_pick_broom", "require_flags": PackedStringArray(["shift_started", "job:n_sweep"]),
		"hold_position": Vector3(0.22, -0.95, -0.55), "hold_rotation_deg": Vector3(-25.0, 0.0, 0.0)})
	var brv := carry_visual(br, PH + "plastic_broom/plastic_broom.gltf")
	broom_tip = brv.transform * Vector3.ZERO  # the model's origin is the middle of the brush head
	broom_axis = brv.transform.basis * Vector3(0.0, 1.2, -0.52)  # along the handle
	var bin := fit(ns, PP + "trash_can/trash_can.glb", "WasteBin", Vector3(7.35, 0, BACK_Z + 0.25), 0.5, 0.0, 1)
	var bb := aabb_of(bin)
	box_body(ns, "WasteBinBody", bb.get_center(), bb.size, L_FURN)
	var bu := use_body(it_root, "WasteBinUse", bb.get_center() + Vector3(0, 0.05, 0), bb.size + Vector3(0.06, 0.1, 0.06))
	for i in 3:
		var spot := scripted(Node3D.new(), "res://addons/jhorror_core/interaction/place_spot.gd", {}) as Node3D
		spot.position = Vector3(bb.get_center().x - 0.06 + i * 0.06, bb.position.y + bb.size.y * 0.55, bb.get_center().z)
		setp(spot, "accept_tags", PackedStringArray(["expired_food"]))
		setp(spot, "prompt_key", &"prompt_bin")
		setp(spot, "add_counter", &"expired_binned")
		setp(spot, "lock_items", true)
		setp(spot, "place_sound", sfx(KN + "impact_sounds/Audio/impactSoft_medium_000.ogg"))
		add(ns, spot, "BinSlot%d" % i)
		setp(spot, "target_body", spot.get_path_to(bu))
	# dirt walked in from the street, by the door and the till
	var dirt_tex := NoiseTexture2D.new()
	dirt_tex.width = 256
	dirt_tex.height = 256
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	dirt_tex.noise = noise
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.16, 0.12, 0.08, 0.0))
	ramp.set_color(1, Color(0.16, 0.12, 0.08, 0.0))
	ramp.add_point(0.55, Color(0.2, 0.15, 0.1, 0.0))
	ramp.add_point(0.72, Color(0.14, 0.1, 0.06, 0.85))
	dirt_tex.color_ramp = ramp
	dirt_tex.seamless = true
	var dirt_at := [Vector3(7.7, 0, -23.7), Vector3(6.1, 0, -25.2), Vector3(5.0, 0, -23.4)]
	for i in 3:
		var dc := Decal.new()
		dc.texture_albedo = dirt_tex
		dc.size = Vector3(1.1, 0.3, 1.1)
		dc.position = dirt_at[i] + Vector3(0, 0.05, 0)
		dc.rotation_degrees.y = i * 67.0
		dc.cull_mask = 1
		add(ns, dc, "DirtDecal%d" % i)
		reactor(dc, "WhenSwept", {"when_flags": PackedStringArray(["dirt%d_clean" % i]), "hide_nodes": [NodePath("..")]})
		var du := use_body(it_root, "Dirt%d" % i, dirt_at[i] + Vector3(0, 0.03, 0), Vector3(1.0, 0.06, 1.0))
		# a proper sweep: brush with the mouse, the dirt thins and gathers with each stroke, dust puffs up,
		# and stopping halfway keeps what's done
		interact(du, "Sweep", {"prompt_key": &"prompt_sweep", "mode": 2, "hold_time": 6.0, "require_item": &"broom", "keep_progress": true,
			"work_motion": 2, "work_area": Vector2(0.32, 0.25), "work_tool_axis": broom_axis, "work_tool_tip": broom_tip,
			"require_flags": PackedStringArray(["shift_started", "job:n_sweep"]), "forbid_flags": PackedStringArray(["dirt%d_clean" % i]), "set_flags": PackedStringArray(["dirt%d_clean" % i]),
			"add_counter": &"floor_swept", "pulse_sound": sfx(KN + "rpg_audio/Audio/cloth1.ogg"), "volume_db": -6.0})
		var fade := scripted(Node.new(), "res://addons/jhorror_core/interaction/scrub_fade.gd", {"shrink_to": 0.5})
		add(du.get_node("Sweep"), fade, "Fade")
		setp(fade, "interactable", fade.get_path_to(du.get_node("Sweep")))
		var fade_targets: Array[NodePath] = [fade.get_path_to(dc)]
		setp(fade, "targets", fade_targets)
	_pool_jobs(ns)
	# what the customers buy, on the counter; each is scanned, then payment is taken at the till
	var till := lvl.get_node("YoakeMart/Stock/Till") as Node3D
	var tb := aabb_of(till.find_child("Object_8", true, false) as Node3D)  # the till itself
	var scanner_box := aabb_of(till.find_child("Object_4", true, false) as Node3D)
	var tu := use_body(it_root, "TillUse", tb.get_center(), tb.size + Vector3(0.1, 0.1, 0.1))
	var buys: Array = [["drink_bottle", "onigiri", "onigiri"], ["noodle_cup", "drink_bottle"]]
	# scanning: each item passes over the scanner (a red line flashes, it beeps) and is put down on the
	# clerk's side, where it stays until the customer has paid
	var top := tb.position.y
	# items are held up in front of the hand scanner's head
	var scan_pt := Vector3(scanner_box.get_center().x + 0.06, top + 0.16, scanner_box.get_center().z)
	print("scanner ", scanner_box)
	print("till ", tb, " scan point ", scan_pt)
	var laser := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.004, 0.003, 0.2)
	laser.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(1.0, 0.08, 0.05)
	laser.material_override = lmat
	laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	laser.position = scan_pt + Vector3(0, -0.06, 0)
	add(ns, laser, "ScanLine")
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.1, 0.06)
	glow.light_energy = 1.6
	glow.omni_range = 0.45
	glow.shadow_enabled = false
	glow.position = scan_pt
	add(ns, glow, "ScanGlow")
	for c in buys.size():
		var k := c + 1
		var paid_needs := PackedStringArray(["cust%d_waiting" % k, "cust%d_talked" % k])
		# serving starts the conversation; the customer waits at the till for as long as it takes
		interact(tu, "Serve%d" % k, {"prompt_key": &"prompt_serve", "require_flags": PackedStringArray(["cust%d_waiting" % k]),
			"forbid_flags": PackedStringArray(["cust%d_talk" % k]), "set_flags": PackedStringArray(["cust%d_talk" % k])})
		for i in (buys[c] as Array).size():
			var at := Vector3(4.05, tb.position.y + 0.005, (-25.1 if k == 1 else -24.45) + i * 0.2)  # each customer's own spot
			var item := node3d(ns, "Cust%dItem%d" % [k, i], at)
			item.visible = false
			instance(item, YORU + "Models/%s.glb" % buys[c][i], "Visual", Vector3.ZERO, 90.0)
			var flag := "cust%d_item%d" % [k, i]
			reactor(item, "OnCounter", {"when_flags": PackedStringArray(["cust%d_waiting" % k]), "unless_flags": PackedStringArray(["cust%d_paid" % k]),
				"show_nodes": [NodePath("..")]})
			var su := use_body(it_root, "Scan%d_%d" % [k, i], at + Vector3(0, 0.07, 0), Vector3(0.16, 0.16, 0.16))
			interact(su, "Scan", {"prompt_key": &"prompt_scan", "require_flags": PackedStringArray(["cust%d_talked" % k]),
				"forbid_flags": PackedStringArray([flag]), "set_flags": PackedStringArray([flag])})
			var done_at := Vector3(BAG_X, top + 0.005, -24.3 - i * 0.16 - (k - 1) * 0.5)
			var mv := scripted(Node.new(), "res://addons/jhorror_core/interaction/use_motion.gd", {"flash_at": 1, "flash_sound": _scan_beep(),
				"flash_volume_db": -8.0, "done_flag": StringName(flag), "points": PackedVector3Array([at + Vector3(-0.12, 0.13, 0), scan_pt, done_at])})
			add(su.get_node("Scan"), mv, "Motion")
			setp(mv, "interactable", NodePath(".."))
			setp(mv, "target", mv.get_path_to(item))
			var fl: Array[NodePath] = [mv.get_path_to(laser), mv.get_path_to(glow)]
			setp(mv, "flash_nodes", fl)
			paid_needs.append(flag)
		interact(tu, "Pay%d" % k, {"prompt_key": &"prompt_take_payment", "mode": 1, "hold_time": 1.2, "require_flags": paid_needs,
			"forbid_flags": PackedStringArray(["cust%d_paid" % k]), "set_flags": PackedStringArray(["cust%d_paid" % k]),
			"add_counter": &"customers_served", "use_sound": sfx(KN + "rpg_audio/Audio/handleCoins.ogg")})
	# the customers' walks: in through the door, a look at the shelves, then the till; out the same way
	var routes: Array[NodePath] = []
	var in_pts: Array = [
		[["Start", Vector3(7.6, 0, -18.6), 0.0], ["Door", Vector3(7.8, 0, -22.3), 0.0], ["In", Vector3(7.6, 0, -23.9), 0.0],
			["Aisle", Vector3(6.1, 0, -24.7), 0.0], ["Browse", Vector3(6.1, 0, -28.6), 90.0], ["Back", Vector3(6.1, 0, -24.7), 0.0],
			["Counter", Vector3(4.85, 0, -24.35), 0.0]],
		[["Start", Vector3(8.4, 0, -18.2), 0.0], ["Door", Vector3(7.8, 0, -22.3), 0.0], ["In", Vector3(7.6, 0, -23.9), 0.0],
			["Aisle", Vector3(6.1, 0, -24.7), 0.0], ["Browse", Vector3(6.1, 0, -26.9), -90.0], ["Back", Vector3(6.1, 0, -24.7), 0.0],
			["Counter", Vector3(4.85, 0, -24.35), 0.0]]]
	for c in in_pts.size():
		var r := node3d(markers, "CustIn%d" % (c + 1))
		for pt: Array in in_pts[c]:
			_marker(r, pt[0], pt[1], pt[2])
		routes.append(NodePath("../Markers/" + String(r.name)))
	var out := node3d(markers, "CustOut")
	for pt: Array in [["Turn", Vector3(5.9, 0, -24.1), 0.0], ["In", Vector3(7.6, 0, -23.8), 0.0], ["Door", Vector3(7.8, 0, -21.8), 0.0],
			["Street", Vector3(7.2, 0, -17.2), 0.0], ["Away", Vector3(-1.0, 0, -16.6), 0.0]]:
		_marker(out, pt[0], pt[1], pt[2])
	# (paths are relative to the Customers node, a child of the level)
	var cust_paths: Array[NodePath] = []
	for cu: Node3D in people["customers"]:
		cust_paths.append(NodePath("../" + String(lvl.get_path_to(cu))))
	add(lvl, scripted(Node.new(), "res://game/scripts/konbini_customers.gd", {"customers": cust_paths, "routes_in": routes,
		"route_out": NodePath("../" + String(lvl.get_path_to(out))), "face_point": NodePath("../" + String(lvl.get_path_to(till))),
		"wait_flags": [&"ren_time", &"cust2_time"] as Array[StringName]}), "Customers")


# ---------------------------------------------------------------------------- systems

func _systems2(people: Dictionary) -> void:
	var start := markers.get_node("Spawn_Door") as Node3D
	var player := instance(lvl, "res://addons/jhorror_core/player/fp_player.tscn", "Player", start.position, 0.0)
	player.rotation = start.rotation
	lvl.set_editable_instance(player, true)
	player_cfg = {"phone_light_flag": &"", "phone_light_sound": sfx(KN + "interface_sounds/Audio/click_002.ogg")}
	# the camcorder Haru finds in the alley on night 4 (kept for the rest of the game: run_camcorder)
	add(player, scripted(Node.new(), "res://addons/jhorror_core/player/camcorder.gd", {"owned_flag": &"run_camcorder", "tape_layer": 16,
		"raise_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg"), "lower_sound": sfx(KN + "interface_sounds/Audio/switch_006.ogg"),
		"low_battery_sound": sfx(KN + "interface_sounds/Audio/error_004.ogg"), "zoom_sound": sfx(KN + "interface_sounds/Audio/tick_001.ogg")}), "Camcorder")
	var st := res_new("res://addons/jhorror_core/audio/footstep_set.gd")
	var surf := {}
	for s: String in ["concrete", "wood"]:
		var arr: Array[AudioStream] = []
		for i in 5:
			arr.append(sfx(KN + "impact_sounds/Audio/footstep_%s_00%d.ogg" % [s, i]))
		surf[StringName(s)] = arr
	st.set("surfaces", surf)
	st.set("default_surface", &"concrete")
	st.set("volume_db", -14.0)
	player_steps = save_res(st, DATA2 + "footsteps.tres")

	# tasks
	var tl := res_new("res://addons/jhorror_core/tasks/task_list.gd")
	tl.set("title_key", &"note_title_p2")
	tl.set("all_done_flag", &"part2_tasks_done")
	var n_after := ["clocked_in"]
	typed_assign(tl, "tasks", [
		task2("lock", 1, "task_lock", ["door_locked"]),
		task2("walk", 2, "task_walk", ["arrived"], ["sonoda_gone"]),
		task2("clock", 3, "task_clock", ["clocked_in"], ["arrived"]),
		task2("n_customers", 4, "task_n_customers", [], n_after, {"customers_served": 2}),
		task2("n_restock", 5, "task_n_restock", [], n_after, {"shelves_restocked": 3}),
		task2("n_expired", 6, "task_n_expired", [], n_after, {"expired_binned": 3}),
		task2("n_sweep", 7, "task_n_sweep", [], n_after, {"floor_swept": 3}),
		task2("n_glass", 8, "task_n_glass", [], n_after, {"glass_wiped": 3}),
		task2("n_spill", 9, "task_n_spill", ["spill_clean"], n_after),
		task2("n_baskets", 10, "task_n_baskets", [], n_after, {"baskets_returned": 3}),
	] + _night_tasks())
	for t: Resource in tl.get("tasks"):
		if String(t.get("id")) in ["n_restock", "n_expired", "n_sweep", "n_glass", "n_spill", "n_baskets"]:
			t.set("pooled", true)
			save_res(t, t.resource_path)
		if String(t.get("id")) == "n_customers":
			t.set("active_if_flags", PackedStringArray(["night_1"]))
			save_res(t, t.resource_path)
	var tl_saved := save_res(tl, DATA2 + "tasks_part2.tres")
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/tasks/task_tracker.gd", {"task_list": tl_saved}), "TaskTracker")
	# each night draws three jobs from the pool when Haru leaves home; a job left out leaves no mess behind
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/tasks/job_draw.gd", {"task_list": tl_saved, "start_flag": &"door_locked", "draw_count": 3,
		"skip_if_flags": PackedStringArray(["night_5"]),
		"skip_flags": {
			"n_restock": PackedStringArray(["gap0_filled", "gap1_filled", "gap2_filled"]),
			"n_sweep": PackedStringArray(["dirt0_clean", "dirt1_clean", "dirt2_clean"]),
			"n_glass": PackedStringArray(["smudge0_clean", "smudge1_clean", "smudge2_clean"]),
			"n_spill": PackedStringArray(["spill_clean"]),
			"n_baskets": PackedStringArray(["baskets_tidy"])}}), "JobDraw")

	# story beats
	var vib := fs("384487_phone_vibrating")
	var beats: Array = [
		beat2("sonoda_lines", {"require_flags": PackedStringArray(["night_1", "sonoda_seen"]),
			"lines": [_line(1, "sonoda_careful", "speaker_sonoda", true, 0.0, null, 3.2), _line(1, "sonoda_nights", "speaker_sonoda", true, 0.6, null, 3.6)]}),
		beat2("sonoda_after", {"require_flags": PackedStringArray(["night_1", "sonoda_gone"]), "delay_seconds": 0.6,
			"lines": [_line(0, "thought_sonoda", "", false, 0.0, null, 3.5)]}),
		beat2("kuroda_ring", {"trigger_event": &"zone_enter:street", "require_flags": PackedStringArray(["night_1", "sonoda_gone"]), "delay_seconds": 1.5,
			"emit_events": PackedStringArray(["phone_ring:walk"])}),
		beat2("kuroda_walk", {"trigger_event": &"phone_answered:walk",
			"lines": [_line(2, "phone_kuroda_walk", "speaker_kuroda", true, 0.4, null, 5.5)]}),
		# the can itself drops in game/scripts/alley_events.gd (loud, from the machine, its lights stutter)
		beat2("vending", {"trigger_event": &"alley_can_dropped", "require_flags": PackedStringArray(["sonoda_gone"]),
			"lines": [_line(0, "thought_vending", "", false, 1.3, null, 3.5)]}),
		beat2("store_hello", {"trigger_event": &"zone_enter:store", "require_flags": PackedStringArray(["night_1"]), "set_flags": PackedStringArray(["arrived"]),
			"lines": [_line(1, "sasaki_hello", "speaker_sasaki", true, 0.8, null, 3.8), _line(1, "sasaki_follow", "speaker_sasaki", true, 0.3, null, 3.0)],
			"delay_seconds": 0.5}),
		beat2("clerk_go", {"require_flags": PackedStringArray(["beat:store_hello"]), "delay_seconds": 8.0, "emit_events": PackedStringArray(["sasaki_to_back"])}),
		beat2("clock_explain", {"require_flags": PackedStringArray(["night_1", "sasaki_at_clock", "in_zone:back"]), "delay_seconds": 0.5,
			"set_flags": PackedStringArray(["can_clock"]), "emit_events": PackedStringArray(["clock_ready"]),
			"lines": [_line(1, "sasaki_clock", "speaker_sasaki", true, 0.0, null, 3.8)]}),
		beat2("handover1", {"require_flags": PackedStringArray(["night_1", "clocked_in"]), "delay_seconds": 1.0,
			"lines": [_line(1, "sasaki_list", "speaker_sasaki", true, 0.0, null, 3.8), _line(1, "sasaki_kuroda", "speaker_sasaki", true, 0.4, null, 4.2)]}),
		beat2("handover2", {"require_flags": PackedStringArray(["beat:handover1"]), "delay_seconds": 9.5, "emit_events": PackedStringArray(["sasaki_look_door"]),
			"lines": [_line(1, "sasaki_door", "speaker_sasaki", true, 1.0, null, 4.0)]}),
		beat2("handover3", {"require_flags": PackedStringArray(["beat:handover2"]), "delay_seconds": 6.5, "emit_events": PackedStringArray(["sasaki_leave"]),
			"lines": [_line(1, "sasaki_bye", "speaker_sasaki", true, 0.0, null, 3.0)]}),
		beat2("alone", {"require_flags": PackedStringArray(["sasaki_gone"]), "delay_seconds": 2.5, "set_flags": PackedStringArray(["shift_started"]),
			"lines": [_line(0, "thought_alone", "", false, 0.0, null, 4.0), _line(0, "thought_shift_start", "", false, 0.5, null, 3.5)]}),
		# customers: they wait at the till until Haru serves them; then a short conversation (a mini cutscene),
		# then the scanning. What they say hints at the girl who worked here before.
		beat2("cust1_hello", {"require_flags": PackedStringArray(["night_1", "cust1_talk"]), "delay_seconds": 0.2,
			"lines": [_line(1, "cust1_hello", "speaker_customer_m", true, 0.6, null, 3.0)], "choice": _cust1_talk()}),
		beat2("cust1_after", {"require_flags": PackedStringArray(["night_1", "cust1_talked"]), "delay_seconds": 0.6,
			"lines": [_line(0, "thought_cust1_after", "", false, 0.0, null, 3.0)]}),
		beat2("cust1_bye", {"require_flags": PackedStringArray(["cust1_paid"]), "delay_seconds": 0.4,
			"lines": [_line(1, "cust1_bye", "speaker_customer_m", true, 0.0, null, 2.6)]}),
		beat2("cust2_hello", {"require_flags": PackedStringArray(["night_1", "cust2_talk"]), "delay_seconds": 0.2,
			"lines": [_line(1, "cust2_hello", "speaker_customer_f", true, 0.6, null, 3.2)], "choice": _cust2_talk()}),
		beat2("cust2_bye", {"require_flags": PackedStringArray(["cust2_paid"]), "delay_seconds": 0.8,
			"lines": [_line(1, "cust2_bye", "speaker_customer_f", true, 0.0, null, 2.6)]}),
		beat2("shift_done", {"require_flags": PackedStringArray(["night_1", "part2_tasks_done", "cust2_gone"]), "delay_seconds": 2.0,
			"lines": [_line(0, "thought_shift_done", "", false, 0.0, null, 4.5)]}),
	]
	beats.append_array(_night_beats())
	beats.append_array(_late_night_talks())
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/story/story_director.gd", {"beats": beats}), "StoryDirector")

	# UI, filter, debug (the same presets as Part 1)
	var ui_font: Font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	var hud := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/hud.gd", {"ui_font": ui_font, "jp_font": ui_font,
		"hand_font": load("res://game/assets/googlefonts/caveat/Caveat-wght.ttf"), "note_title_key": &"note_title_p2", "hint_search_root": NodePath("../Interactables")}), "HUD")
	var menus := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/menus.gd", {"ui_font": ui_font, "title_font": load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"),
		"title_key": &"night1_title", "gallery_scene": "res://game/levels/gallery/asset_gallery.tscn"}), "Menus")
	var presets: Array = []
	for nm: String in ["clean", "retro", "heavy_vhs"]:
		presets.append(load(DATA + "retro_%s.tres" % nm))
	add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/visuals/retro_filter.gd", {"presets": presets}), "RetroFilter")
	add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/debug/debug_overlay.gd"), "DebugOverlay")

	level_cfg["player_path"] = lvl.get_path_to(player)
	level_cfg["hud_path"] = lvl.get_path_to(hud)
	level_cfg["menus_path"] = lvl.get_path_to(menus)
	level_cfg["start_marker"] = lvl.get_path_to(start)
	level_cfg["sonoda_path"] = lvl.get_path_to(people["sonoda"])
	level_cfg["sonoda_door_marker"] = lvl.get_path_to(markers.get_node("SonodaDoor"))
	level_cfg["sonoda_scare_marker"] = lvl.get_path_to(markers.get_node("SonodaScareSpot"))
	level_cfg["clerk_path"] = lvl.get_path_to(people["clerk"])
	var to_clock: Array[NodePath] = []
	for m: String in ["ClerkP1", "ClerkP2", "ClerkP3", "ClerkP4", "ClerkDoorOut", "ClerkDoorIn", "ClerkClock"]:
		to_clock.append(lvl.get_path_to(markers.get_node(m)))
	level_cfg["clerk_to_clock"] = to_clock
	var leave: Array[NodePath] = []
	for m: String in ["ClerkDoorIn", "ClerkDoorOut", "ClerkP4", "ClerkOut1", "ClerkOut2", "ClerkOut3", "ClerkOut4", "ClerkOut5"]:
		leave.append(lvl.get_path_to(markers.get_node(m)))
	level_cfg["clerk_leave"] = leave
	level_cfg["lost_door_marker"] = lvl.get_path_to(markers.get_node("LostDoorLook"))
	level_cfg["scare_sound"] = load(PSX + "Creepy Events Sounds/scary impact.wav")
	level_cfg["scare_hit"] = load("res://game/assets/itch/threshold/HIT/HIT_06.wav")
	level_cfg["shriek"] = load("res://game/assets/itch/threshold/STING/STING_08.wav")
	level_cfg["breath_sound"] = load(PSX + "Creepy Events Sounds/strong breathe person.wav")
	level_cfg["ring_sound"] = fs("384487_phone_vibrating")
	level_cfg["phone_model"] = load(PP + "cell_phone/cell_phone.glb")
	level_cfg["phone_material"] = load("res://game/levels/apartment/materials/m_phone.tres")
	level_cfg["phone_font"] = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	level_cfg["knock_sound"] = load(PSX + "Creepy Events Sounds/knock door.wav")
	level_cfg["door_sound"] = load(PSX + "Creepy Events Sounds/closing wood door.wav")
	level_cfg["clock_sound"] = sfx(KN + "impact_sounds/Audio/impactMetal_heavy_000.ogg")
	_night_systems(player, hud, menus)


# ---------------------------------------------------------------------------- nights 2 to 5

const VX := "res://game/assets/sketchfab/"
const OBJ := "res://game/assets/itch/psx_horror_pack/sfx/Objects & Interaction/"
const CREEPY := "res://game/assets/itch/psx_horror_pack/sfx/Creepy Events Sounds/"
## Arms down from the T-pose these two models come in (character space, degrees).
const ARMS_DOWN := {"upper_arm.L": Vector3(0, 0, -84), "upper_arm.R": Vector3(0, 0, 84),
	"forearm.L": Vector3(0, 0, -4), "forearm.R": Vector3(0, 0, 4), "head": Vector3(12, 0, 0)}
## The pale customer: an ordinary woman standing too still, arms at her sides, head a little down and
## tilted, eyes on the counter (her pallor and the trickle of blood: game/shaders/pale_ghost.gdshader). Neck and head come last: night_events turns them towards Haru on top of this.
const PALE_POSE := {"upper_arm.L": Vector3(0, 0, -44), "upper_arm.R": Vector3(0, 0, 44),
	"forearm.L": Vector3(0, 0, -3), "forearm.R": Vector3(0, 0, 3),
	"neck": Vector3(8, 0, 4), "head": Vector3(12, 0, 9)}
## The pale woman's tilt on the rig (Mixamo bones, same angles as PALE_POSE's neck and head).
const PALE_TILT := {"mixamorig_Neck": Vector3(8, 0, 4), "mixamorig_Head": Vector3(12, 0, 9)}
## The Custodian: standing like a clerk behind a counter, hands folded in front.
## The Custodian in the maze: too tall, bent under the ceiling, its neck broken over to one side, arms
## hanging long and loose (the forearms and hands stretched), fingers down by its knees.
const CUSTODIAN_POSE := {"spine": Vector3(10, 0, 0), "chest": Vector3(16, 0, 4), "neck": Vector3(26, 0, -14), "head": Vector3(14, 10, -34),
	"upper_arm_l": Vector3(-12, 0, -26), "upper_arm_r": Vector3(-8, 0, 30), "forearm_l": Vector3(-6, 0, -6), "forearm_r": Vector3(-10, 0, 8)}
const CUSTODIAN_STRETCH := {"forearm_l": 1.45, "forearm_r": 1.45, "hand_l": 1.6, "hand_r": 1.6, "upper_arm_l": 1.15, "upper_arm_r": 1.15}
const HANDS_FOLDED := {"upper_arm_l": Vector3(-14, 0, -70), "upper_arm_r": Vector3(-14, 0, 70),
	"forearm_l": Vector3(-78, -34, 0), "forearm_r": Vector3(-78, 34, 0), "neck": Vector3(10, 0, 0), "head": Vector3(8, 0, 0)}

var night_cfg: Dictionary = {}


## A still figure (vinrax PSX model): sized, tinted, posed by a JHBonePose. Faces +Z of `actor`.
func vx_figure(actor: Node3D, file: String, height: float, tint: Color, pose: Dictionary, layer: int = 1, ghost: bool = false,
		shader_file: String = "", stretch: Dictionary = {}, walks: bool = false) -> Node3D:
	var m := instance(actor, VX + file, "Model", Vector3.ZERO, 0.0)
	lvl.set_editable_instance(m, true)
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var base := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var mat := StandardMaterial3D.new()
		if base != null:
			mat.albedo_texture = base.albedo_texture
		mat.albedo_color = tint
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.roughness = 0.95
		mi.material_override = mat2("m_vx_%s_%s" % [file.get_slice("/", 0), tint.to_html(false)], mat)
		if ghost or shader_file != "":
			var gm := ShaderMaterial.new()
			gm.shader = load("res://game/shaders/" + (shader_file if shader_file != "" else "pale_ghost.gdshader"))
			gm.set_shader_parameter(&"albedo_tex", mat.albedo_texture)
			gm.set_shader_parameter(&"height", height)
			mi.material_override = gm
		mi.layers = layer
	# the meshes' own boxes ignore the skeleton, so the height comes from the skeleton itself: its highest
	# bone at rest (the top of the head), through the nodes between the model and the skeleton. Feet are at 0.
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var chain := Transform3D.IDENTITY
	var nd: Node = sk
	while nd != m:
		chain = (nd as Node3D).transform * chain
		nd = nd.get_parent()
	var top := 0.0
	for b in sk.get_bone_count():
		top = maxf(top, (chain * sk.get_bone_global_rest(b)).origin.y)
	m.scale = Vector3.ONE * (height / maxf(top, 0.01))
	var bp := scripted(SkeletonModifier3D.new(), "res://addons/jhorror_core/npc/bone_pose.gd", {"turns": pose, "stretch": stretch})
	add(sk, bp, "Pose")
	setp(bp, "facing_node", bp.get_path_to(actor))
	if walks:
		# no walk clip in these models: core JHWalkCycle strides the legs and swings the arms while it moves
		var wc := scripted(SkeletonModifier3D.new(), "res://addons/jhorror_core/npc/walk_cycle.gd", {})
		add(sk, wc, "Walk")
		setp(wc, "facing_node", wc.get_path_to(actor))
	return m


## The pale woman, animated: the user's Mixamo re-rig of vinrax's secretary (27 clips: Standing Idle, Sad Idle,
## Walking, Zombie Run, ...). Real size as rigged (her Armature is already scaled to metres; never size her by
## her mesh box), scaled a touch to `height`. Faces +Z of `actor`. Core JHCreatureAnimator loops `idle`
## (Walking while she moves; her sudden appearances elsewhere do not count as walking); scripts can play_once() other clips.
## A "Pose" JHBonePose sits on top of the clips (empty until a script turns her head).
## ghost: the pale skin with the ruined face (pale_ghost_rig.gdshader, kept on her head by LPPaleFace; `tint` is
## then unused). Otherwise her own texture darkened by `tint`.
const RIG_WOMAN := "res://game/assets/sketchfab/secretary_psx/rigged/secretary_rigged.glb"
const RIG_WOMAN_TEX := "res://game/assets/sketchfab/secretary_psx/textures/secretary_mat_baseColor.png"
const RIG_WOMAN_H := 1.652  # top of her head as rigged (mixamorig_HeadTop_End)


func rig_woman(actor: Node3D, height: float, tint: Color, idle: StringName, layer: int = 1, ghost: bool = false) -> Node3D:
	var m := instance(actor, RIG_WOMAN, "Model", Vector3.ZERO, 0.0, height / RIG_WOMAN_H)
	lvl.set_editable_instance(m, true)
	var tex := load(RIG_WOMAN_TEX) as Texture2D
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if ghost:
			var gm := ShaderMaterial.new()
			gm.shader = load("res://game/shaders/pale_ghost_rig.gdshader")
			gm.set_shader_parameter(&"albedo_tex", tex)
			gm.set_shader_parameter(&"height", height)
			mi.material_override = gm
		else:
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = tex
			mat.albedo_color = tint
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			mat.roughness = 0.95
			mi.material_override = mat2("m_rigwoman_%s" % tint.to_html(false), mat)
		mi.layers = layer
	# her clips turn the arms too far for her A-posed skeleton (the elbows met behind her back, the hands crossed):
	# LPRestFix straightens the clips she plays
	add(actor, scripted(Node.new(), "res://game/scripts/lp_rest_fix.gd", {"clips": PackedStringArray([String(idle), "Walking", "Zombie Run"])}), "RestFix")
	if ghost:
		add(actor, scripted(Node.new(), "res://game/scripts/lp_pale_face.gd", {}), "Face")
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bp := scripted(SkeletonModifier3D.new(), "res://addons/jhorror_core/npc/bone_pose.gd", {"turns": {}})
	add(sk, bp, "Pose")
	setp(bp, "facing_node", bp.get_path_to(actor))
	add(actor, scripted(Node.new(), "res://addons/jhorror_core/npc/creature_animator.gd", {
		"idle_clip": idle, "walk_clip": &"Walking", "run_clip": &"Zombie Run", "jump_distance": 0.5, "walk_after_jump": 0.0}), "Animator")
	return m


func gate(parent: Node, nm: String, show_if: Array, hide_if: Array = []) -> Node3D:
	var g := scripted(Node3D.new(), "res://addons/jhorror_core/story/flag_gate.gd",
		{"show_if_all": PackedStringArray(show_if), "hide_if_any": PackedStringArray(hide_if)}) as Node3D
	return add(parent, g, nm) as Node3D


## One security camera: a model on the ceiling and a SubViewport that sees what it sees.
## A security camera hanging just under the ceiling (`ceil_y`) at `at` (x, z), filming towards `look`.
func cam_feed(r: Node3D, nm: String, at: Vector3, look: Vector3, ceil_y: float = 2.69) -> SubViewport:
	at.y = ceil_y - 0.12  # the lens, just below the model's mount
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add(r, vp, nm)
	var cam := Camera3D.new()
	cam.fov = 78.0
	add(vp, cam, "Camera")
	cam.set_cull_mask_value(19, false)  # the pale customer is not on camera
	cam.set_cull_mask_value(18, false)  # nor are the cameras themselves
	cam.look_at_from_position(at, look, Vector3.UP)
	cam_only_for_eyes(fit(lvl.get_node("YoakeMart"), PH + "security_camera_01/security_camera_01.gltf", nm + "Model", Vector3(at.x, ceil_y - 0.165, at.z), 0.26,
		rad_to_deg(atan2(look.x - at.x, look.z - at.z)), -1))  # the lens points where it films
	return vp


## Security camera models go on render layer 18: Haru sees them, the camera feeds leave them out.
func cam_only_for_eyes(model: Node3D) -> void:
	lvl.set_editable_instance(model, true)
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).layers = 1 << 17


func _night_store(people: Dictionary) -> void:
	var n := node3d(lvl, "Nights")
	var ld := (ST_Z0 + BACK_Z) * 0.5
	# --- the pale customer (night 2): just there at the till, then not
	var pale := node3d(lvl.get_node("People"), "PaleWoman", Vector3(4.92, 0, -23.92), -90.0)
	# on render layer 19 only: Haru sees her, the security cameras do not
	var pm := rig_woman(pale, 1.63, Color(0.74, 0.76, 0.8), &"Standing Idle", 1 << 18, true)
	# her head a little down and tilted, the empty eyes looking up from under her fringe (as the old posed
	# figure stood: PALE_POSE); night_events turns the head round on top of this tilt
	var pbp := pm.find_children("Pose", "SkeletonModifier3D", true, false)[0]
	setp(pbp, "turns", PALE_TILT.duplicate())
	_marker(markers, "PaleSpot", Vector3(4.92, 0, -23.92), -90.0)
	# the late items, on the counter once tagged
	var g1 := gate(n, "Umbrella", ["late1_tagged"])
	# laid down flat along the counter (fit() turns it first, then sits its lowest point on the counter top)
	fit(g1, PP + "closed_umbrella/closed_umbrella.glb", "Item", Vector3(4.12, COUNTER_TOP, -24.25), 0.85, 10.0, -1, null, "", Vector3(0, 0, 90))
	var g2 := gate(n, "Shoe", ["late2_tagged"])
	# one small worn trainer (Kids old vans, alban, CC BY: a scan of real branded shoes, replace before sale)
	fit(g2, "res://game/assets/sketchfab/kids_old_vans/scene.gltf", "Item", Vector3(4.1, COUNTER_TOP, -24.1), 0.17, 70.0, 0)
	# serve her: talk at the till (one more thing the till can do, only while she waits)
	interact(it_root.get_node("TillUse"), "ServePale", {"prompt_key": &"prompt_serve_pale", "require_flags": PackedStringArray(["pale_waiting"]),
		"forbid_flags": PackedStringArray(["pale_talk"]), "set_flags": PackedStringArray(["pale_talk"])})

	# --- the security cameras (night 3) and the figure only they can see
	var r := lvl.find_child("StaffRoom", true, false) as Node3D
	var f0 := cam_feed(r, "CamFeed0", Vector3(9.6, 2.55, -23.05), Vector3(5.4, 0.6, -27.2))
	var f1 := cam_feed(r, "CamFeed1", Vector3(6.1, 2.55, -24.9), Vector3(6.1, 0.8, -30.6))
	var f2 := cam_feed(r, "CamFeed2", Vector3(4.2, 2.42, -32.35), Vector3(9.78, 1.1, -33.9), 2.55)  # the back corridor's lower ceiling
	var fig := node3d(lvl.get_node("People"), "CamFigure", Vector3(6.1, 0, -28.6), 0.0)
	rig_woman(fig, 1.62, Color(0.3, 0.3, 0.34), &"Standing Idle", 1 << 19)
	_marker(markers, "FigAisle", Vector3(6.1, 0, -28.6), 0.0)
	_marker(markers, "FigDoor", Vector3(9.78, 0, -33.7), -90.0)
	var c2 := Vector3(4.2, 2.42, -32.35)
	var dir := (Vector3(9.78, 1.1, -33.9) - c2).normalized()
	var face := c2 + dir * 0.75
	_marker(markers, "FigFace", face - Vector3(0, 1.46, 0), rad_to_deg(atan2(-dir.x, -dir.z)))
	var tv := lvl.find_child("SecurityMonitor", true, false) as Node3D
	var tvb := aabb_of(tv)
	var cu := use_body(it_root, "CamsUse", tvb.get_center(), tvb.size + Vector3(0.1, 0.1, 0.1))
	interact(cu, "Watch", {"prompt_key": &"prompt_cams", "require_flags": PackedStringArray(["clocked_in"]), "emit_event": &"open_cams"})
	# something rattling behind the lockers: Aoi's name tag
	var g3 := gate(n, "NameTag", ["night_3", "time_0100"], ["nametag_found"])
	var tag_at := Vector3(SR_X1 - 0.24, 0.012, BACK_Z - 0.12 - 0.45 - 3 * 0.52 - 0.5)
	var nt := fit(g3, PP + "id_card/id_card.glb", "Card", tag_at, 0.085, 20.0, -1)
	var rattle := AudioStreamPlayer3D.new()
	rattle.stream = sfx(KN + "impact_sounds/Audio/impactPlate_light_001.ogg")
	rattle.volume_db = -6.0
	rattle.unit_size = 2.5
	rattle.position = tag_at + Vector3(0, 0.6, 0.2)
	add(g3, rattle, "Rattle")
	var ru := use_body(it_root, "NameTagUse", aabb_of(nt).get_center() + Vector3(-0.05, 0.2, 0), Vector3(0.45, 0.45, 0.4))
	interact(ru, "Pick", {"prompt_key": &"prompt_behind_lockers", "require_flags": PackedStringArray(["night_3", "time_0100"]),
		"forbid_flags": PackedStringArray(["nametag_found"]), "set_flags": PackedStringArray(["nametag_found", "run_saw_nametag"]),
		"translation_key": &"nametag_tr", "thought_key": &"thought_nametag", "thought_seconds": 4.5,
		"use_sound": sfx(KN + "rpg_audio/Audio/cloth1.ogg")})

	# --- night 4: Mr. Kuroda's number on the office wall; the phone behind the locked door
	# a big sheet at eye height, so the number is easy to find
	note(r, "Note_staff_note_kuroda", Vector3(9.45, 1.55, SR_Z0 + 0.004), 0.0, Vector2(0.34, 0.24), &"staff_note_kuroda", 54, -3.0)
	var ku := use_body(it_root, "CallKurodaUse", Vector3(9.45, 1.55, SR_Z0 + 0.06), Vector3(0.42, 0.32, 0.1))
	interact(ku, "Call", {"prompt_key": &"prompt_call_kuroda", "require_flags": PackedStringArray(["night_4", "time_0400"]),
		"forbid_flags": PackedStringArray(["called_back"]), "set_flags": PackedStringArray(["called_back"]), "emit_event": &"phone_call_out",
		"use_sound": load(OBJ + "DIALING PHONE SFX.wav")})
	var ring := AudioStreamPlayer3D.new()
	ring.stream = load(OBJ + "CALLING PHONE SFX.wav")
	ring.volume_db = 2.0
	ring.unit_size = 4.0
	ring.position = Vector3(ST_X0 - 0.6, 1.4, ld)
	add(n, ring, "DoorRing")

	lk_newspaper(r)
	_lost_room(n, ld)
	night_cfg.merge({"pale": pale, "pale_spot": markers.get_node("PaleSpot"), "umbrella": g1, "shoe": g2, "feeds": [f0, f1, f2],
		"figure": fig, "figure_spots": [markers.get_node("FigAisle"), markers.get_node("FigDoor"), markers.get_node("FigFace")],
		"nametag": g3, "door_ring": ring})
	_night_extras()


## Today's Kagehara paper on the office desk: after a dream, a small item about its owner (nobody has
## reported them missing; their thing was found). One paper per dream, shown on the night after it.
func lk_newspaper(r: Node3D) -> void:
	var desk := r.get_node("Desk") as Node3D
	var top := aabb_of(desk).end.y
	var papers := node3d(r, "Newspaper")
	for id: String in LK_IDS:
		var g := gate(papers, "Paper_" + id, ["run_lastdream_%s" % id])
		var p := note(g, "Paper", Vector3.ZERO, 0.0, Vector2(0.26, 0.34), StringName("link_paper_%s" % id), 22, 0.0)
		p.rotation_degrees = Vector3(-90, -8, 0)
		p.position = Vector3(11.36, top + 0.002, SR_Z0 + 0.36)
		# printed, not handwritten: a newspaper's type in black ink
		var w := p.get_node("Writing") as Label3D
		w.font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
		w.modulate = Color(0.08, 0.08, 0.09)
		use_body(p, "Read", Vector3.ZERO, Vector3(0.28, 0.36, 0.05))
		interact(p.get_node("Read"), "Use", {"prompt_key": &"prompt_read", "translation_key": StringName("link_paper_%s_tr" % id),
			"thought_key": &"link_thought_paper", "thought_seconds": 4.0, "set_flags": PackedStringArray(["run_read_paper_%s" % id]),
			"hide_when_unavailable": false})


## Night 5: behind the open Lost Property door a narrow concrete stair goes down, a long way down, into
## a maze of old tiled corridors under the street: the lost things nobody came back for, dead ends, bulbs
## on chains, notes Aoi left, and the three tagged things at the far ends. The Custodian walks it, but
## only while Haru is not looking (game/scripts: JHMazeStalker).
const MZ_O := Vector3(-11.6, -3.2, -38.4)  # the maze's north-west corner, at its floor
const MZ_CELL := 2.2
const MZ_N := 12
const MZ_IN := 5  # the stairs come down into this column of the first row
const MZ_H := 2.5
const MZ_T := 0.16  # wall thickness
const MZ_DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]  # north (+z), east, south (-z), west
const MAZE_LAYER := 1 << 9  # the moon does not light anything on this layer
## Night 5's goal: five rooms open off the maze, one per dream, each a 2x2 block of cells (its north-west
## cell here) with one doorway into the corridors. Each waits for its owner's belonging.
const MZ_ROOMS := {"tape": Vector2i(1, 3), "radio": Vector2i(8, 2), "watch": Vector2i(0, 8), "cassette": Vector2i(4, 10),
	"binoculars": Vector2i(9, 9)}


## A wall or floor material with blood on it (game/shaders/bloody_wall.gdshader) over a sourced texture.
func bloody_mat(nm: String, folder: String, base: String, scale: float, tint: Color, floor_y: float, amount: float, is_floor: bool = false) -> Material:
	var col := folder + base + "_diffuse_1k.jpg"
	if not ResourceLoader.exists(col):
		col = folder + base + "_1K-JPG_Color.jpg"
	var rough := folder + base + "_rough_1k.jpg"
	if not ResourceLoader.exists(rough):
		rough = folder + base + "_1K-JPG_Roughness.jpg"
	var m := ShaderMaterial.new()
	m.shader = load("res://game/shaders/bloody_wall.gdshader")
	m.set_shader_parameter(&"albedo_tex", tex(col))
	m.set_shader_parameter(&"rough_tex", tex(rough))
	m.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter(&"tex_scale", scale)
	m.set_shader_parameter(&"floor_y", floor_y)
	m.set_shader_parameter(&"amount", amount)
	m.set_shader_parameter(&"is_floor", 1.0 if is_floor else 0.0)
	m.set_shader_parameter(&"streak_tex", tex("res://game/assets/ambientcg/Leaking004/Leaking004_1K-PNG_Opacity.png"))
	var nrm := folder + base + "_nor_gl_1k.jpg"
	if ResourceLoader.exists(nrm):
		m.set_shader_parameter(&"normal_tex", tex(nrm))
		m.set_shader_parameter(&"use_normal", true)
	return mat2(nm, m)


func mz_centre(c: Vector2i) -> Vector3:
	return Vector3(MZ_O.x + (c.x + 0.5) * MZ_CELL, MZ_O.y, MZ_O.z - (c.y + 0.5) * MZ_CELL)


func mz_open(open: PackedByteArray, c: Vector2i, d: int) -> bool:
	return (open[c.y * MZ_N + c.x] & (1 << d)) != 0


## The room (dream id) a cell belongs to, or "".
func mz_room_of(c: Vector2i) -> String:
	for id: String in MZ_ROOMS:
		var tl: Vector2i = MZ_ROOMS[id]
		if c.x >= tl.x and c.y >= tl.y and c.x <= tl.x + 1 and c.y <= tl.y + 1:
			return id
	return ""


func _maze_grid() -> PackedByteArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var open := PackedByteArray()
	open.resize(MZ_N * MZ_N)
	var inside := func(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < MZ_N and c.y < MZ_N
	var seen := {Vector2i(MZ_IN, 0): true}
	# the rooms are left out of the maze itself; each gets its own doorway below
	for id: String in MZ_ROOMS:
		var tl: Vector2i = MZ_ROOMS[id]
		for dx in 2:
			for dy in 2:
				seen[tl + Vector2i(dx, dy)] = true
	var stack: Array[Vector2i] = [Vector2i(MZ_IN, 0)]
	while not stack.is_empty():
		var c: Vector2i = stack.back()
		var nb: Array[int] = []
		for d in 4:
			var o: Vector2i = c + MZ_DIRS[d]
			if inside.call(o) and not seen.has(o):
				nb.append(d)
		if nb.is_empty():
			stack.pop_back()
			continue
		var d: int = nb[rng.randi() % nb.size()]
		var o: Vector2i = c + MZ_DIRS[d]
		open[c.y * MZ_N + c.x] |= 1 << d
		open[o.y * MZ_N + o.x] |= 1 << ((d + 2) % 4)
		seen[o] = true
		stack.append(o)
	# knock through some more walls, so there is more than one way round it (and away from it)
	var extra := 0
	while extra < 16:
		var c := Vector2i(rng.randi_range(0, MZ_N - 1), rng.randi_range(1, MZ_N - 1))
		var d := rng.randi() % 4
		var o: Vector2i = c + MZ_DIRS[d]
		if not inside.call(o) or o.y == 0 or mz_open(open, c, d) or mz_room_of(c) != "" or mz_room_of(o) != "":
			continue
		open[c.y * MZ_N + c.x] |= 1 << d
		open[o.y * MZ_N + o.x] |= 1 << ((d + 2) % 4)
		extra += 1
	# each room: no walls inside it, and one doorway out into a corridor
	for id: String in MZ_ROOMS:
		var tl: Vector2i = MZ_ROOMS[id]
		for dx in 2:
			for dy in 2:
				var c := tl + Vector2i(dx, dy)
				if dx == 0:
					open[c.y * MZ_N + c.x] |= 1 << 1
					open[c.y * MZ_N + c.x + 1] |= 1 << 3
				if dy == 0:
					open[c.y * MZ_N + c.x] |= 1 << 2
					open[(c.y + 1) * MZ_N + c.x] |= 1 << 0
		var doors: Array[Vector2i] = []  # (cell index in the room, direction) packed as x = cell, y = dir
		for k in 4:
			var c := tl + Vector2i(k % 2, k / 2)
			for d in 4:
				var o: Vector2i = c + MZ_DIRS[d]
				if inside.call(o) and mz_room_of(o) == "" and o.y > 0:
					doors.append(Vector2i(k, d))
		var pick: Vector2i = doors[rng.randi() % doors.size()]
		var dc := tl + Vector2i(pick.x % 2, pick.x / 2)
		var dn: Vector2i = dc + MZ_DIRS[pick.y]
		open[dc.y * MZ_N + dc.x] |= 1 << pick.y
		open[dn.y * MZ_N + dn.x] |= 1 << ((pick.y + 2) % 4)
	return open


## Steps from the entrance to every cell.
func _maze_dist(open: PackedByteArray, from: Vector2i) -> Dictionary:
	var dist := {from: 0}
	var q: Array[Vector2i] = [from]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		for d in 4:
			if mz_open(open, c, d):
				var o: Vector2i = c + MZ_DIRS[d]
				if o.x >= 0 and o.y >= 0 and o.x < MZ_N and o.y < MZ_N and not dist.has(o):
					dist[o] = int(dist[c]) + 1
					q.append(o)
	return dist


## A wall run (room shell) between two points on the floor plan.
func _mz_wall(parent: Node3D, nm: String, a: Vector2, b: Vector2, m: Material) -> void:
	var lo := Vector3(minf(a.x, b.x) - MZ_T * 0.5, MZ_O.y, minf(a.y, b.y) - MZ_T * 0.5)
	var hi := Vector3(maxf(a.x, b.x) + MZ_T * 0.5, MZ_O.y + MZ_H, maxf(a.y, b.y) + MZ_T * 0.5)
	slab(parent, nm, lo, hi, m)


func _lost_room(n: Node3D, _ld: float) -> void:
	var rm := node3d(n, "LostRoom")
	var mz := node3d(rm, "Maze")
	var tiles := bloody_mat("m_maze_tiles", PH + "concrete_wall_007/", "concrete_wall_007", 0.42, Color(0.72, 0.69, 0.62), MZ_O.y, 0.75)
	m2["maze_tiles"] = tiles
	var grime := bloody_mat("m_maze_plaster", "res://game/assets/ambientcg/PaintedPlaster017/", "PaintedPlaster017", 0.5, Color(0.45, 0.44, 0.4), 0.0, 0.45)
	var stair_wall := bloody_mat("m_stair_plaster", PH + "concrete_wall_006/", "concrete_wall_006", 0.45, Color(0.68, 0.65, 0.6), -1.7, 0.65)
	var floor_m: Material = m2["concrete"]
	var maze_floor := bloody_mat("m_maze_floor", PH + "concrete_floor_worn_001/", "concrete_floor_worn_001", 0.5, Color(0.6, 0.6, 0.6), MZ_O.y, 0.6, true)
	var ceil_m: Material = m2["concrete_dark"]
	# --- the landing behind the door, and the stair down (the room's footprint: x -1..1.99, z -38.4..-32.3)
	var x0 := -1.0
	var x1 := ST_X0 - 0.12
	var zl := -34.3  # the landing ends here and the steps begin
	var zb := MZ_O.z  # the foot of the stair, where the maze begins
	var sx0 := MZ_O.x + MZ_IN * MZ_CELL + MZ_T * 0.5  # the stair is as wide as a maze corridor
	var sx1 := sx0 + MZ_CELL - MZ_T
	var top := 2.4
	slab(rm, "Landing", Vector3(x0, -0.3, zl), Vector3(x1, 0.0, -32.3), floor_m)
	slab(rm, "Ceiling", Vector3(x0, top, zl - 0.3), Vector3(x1, top + 0.05, -32.3), ceil_m, false)
	slab(rm, "Roof", Vector3(x0 - 0.12, SHOP_H, zb - 0.24), Vector3(x1, SHOP_H + 0.2, -32.18), m2["frame"])
	slab(rm, "WallW", Vector3(x0 - 0.12, 0, zl), Vector3(x0, SHOP_H, -32.18), grime)
	slab(rm, "WallN", Vector3(x0, 0, -32.3), Vector3(x1, SHOP_H, -32.18), grime)
	slab(rm, "WallE", Vector3(x1, 0, zl), Vector3(x1 + 0.12, SHOP_H, BACK_Z - 0.12), grime)
	# the stairwell's own walls go all the way down
	slab(rm, "StairWallW", Vector3(x0 - 0.12, MZ_O.y, zb), Vector3(sx0, top, zl), stair_wall)
	slab(rm, "StairWallE", Vector3(sx1, MZ_O.y, zb), Vector3(x1 + 0.12, top, zl), stair_wall)
	var post := lvl.get_node("Street").find_child("Object_1133", true, false) as Node3D
	if post != null:
		post.visible = false
	# the street's road and the shop's walkway floor run flat over this room: cut the room's footprint out of
	# both (same look, nothing drawn inside the rectangle) or they cover the stairwell like a lid
	for pair: Array in [["Street", "Object_733"], ["YoakeMart", "walkway_walkway1_0"]]:
		var gm := lvl.get_node(String(pair[0])).find_child(String(pair[1]), true, false) as MeshInstance3D
		if gm == null:
			push_warning("floor over the stairwell not found: %s" % pair[1])
			continue
		var src := gm.get_active_material(0) as BaseMaterial3D
		var hm := ShaderMaterial.new()
		hm.shader = load("res://game/shaders/floor_with_hole.gdshader")
		hm.set_shader_parameter(&"albedo", src.albedo_color)
		hm.set_shader_parameter(&"roughness", src.roughness)
		hm.set_shader_parameter(&"hole", Vector4(x0, zb - 0.1, x1, -32.3))
		if src.albedo_texture != null:
			hm.set_shader_parameter(&"use_textures", true)
			hm.set_shader_parameter(&"texture_albedo", src.albedo_texture)
			hm.set_shader_parameter(&"texture_roughness", src.roughness_texture)
			hm.set_shader_parameter(&"texture_normal", src.normal_texture)
			hm.set_shader_parameter(&"normal_scale", src.normal_scale)
			hm.set_shader_parameter(&"uv1_scale", src.uv1_scale)
		gm.material_override = mat2("m_hole_" + String(pair[1]).to_lower(), hm)
	var steps := 16
	var run := (zl - zb) / steps
	var rise := -MZ_O.y / (steps + 1)
	var edge := flat2("m_step_edge", Color(0.5, 0.4, 0.14), 0.8)  # worn yellow anti-slip strips
	for i in steps:
		var ztop := zl - i * run
		var sy := -rise * (i + 1)
		slab(rm, "Step%02d" % i, Vector3(sx0, MZ_O.y, ztop - run), Vector3(sx1, sy, ztop), floor_m, false)
		# a worn metal edge on each step, so the steps read from the top
		slab(rm, "Nosing%02d" % i, Vector3(sx0 + 0.05, sy - 0.04, ztop - run - 0.012), Vector3(sx1 - 0.05, sy + 0.008, ztop - run + 0.04), edge, false)
	# one smooth slope under the steps to walk on
	var ramp := StaticBody3D.new()
	ramp.collision_layer = L_WALL
	ramp.collision_mask = 0
	var ramp_len := Vector2(zl - zb, -MZ_O.y).length()
	ramp.position = Vector3((sx0 + sx1) * 0.5, MZ_O.y * 0.5 - 0.07, (zl + zb) * 0.5)
	ramp.rotation.x = -atan2(-MZ_O.y, zl - zb)
	var rcs := CollisionShape3D.new()
	var rbs := BoxShape3D.new()
	rbs.size = Vector3(sx1 - sx0, 0.1, ramp_len)
	rcs.shape = rbs
	rcs.name = "Shape"
	ramp.add_child(rcs)
	add(rm, ramp, "StairRamp")
	# the ceiling: one smooth slope over the stairs, parallel to them and low overhead
	var head_room := 2.5
	var sc := MeshInstance3D.new()
	var scm := BoxMesh.new()
	scm.size = Vector3(sx1 - sx0, 0.15, ramp_len + 0.6)
	sc.mesh = scm
	sc.material_override = ceil_m
	sc.position = Vector3((sx0 + sx1) * 0.5, MZ_O.y * 0.5 + head_room + 0.075, (zl + zb) * 0.5)
	sc.rotation.x = ramp.rotation.x
	add(rm, sc, "StairCeiling")
	# above that slope up to the landing's ceiling, and over the maze's first cell, it is closed off
	slab(rm, "StairHead", Vector3(sx0, MZ_O.y + MZ_H, zb - 0.2), Vector3(sx1, MZ_O.y + head_room + 0.3, zb + 0.05), ceil_m, false)
	# a bare bulb halfway down, and one at the bottom that is nearly dead
	var b1i := 5  # a bulb over the sixth step
	var b1y := -rise * (b1i + 1) + 2.45
	var b1 := omni2(rm, "StairBulb", Vector3((sx0 + sx1) * 0.5, b1y - 0.35, zl - (b1i + 0.5) * run), Color(1.0, 0.75, 0.48), 1.4, 6.0)
	var b2 := omni2(rm, "StairFootBulb", Vector3((sx0 + sx1) * 0.5, MZ_O.y + MZ_H - 0.35, zb - 0.7), Color(1.0, 0.72, 0.45), 0.8, 4.5)
	fit(rm, PH + "pull_chain_light_socket/pull_chain_light_socket.gltf", "StairFootSocket", Vector3(b2.position.x, MZ_O.y + MZ_H - 0.14, b2.position.z), 0.12, 0.0, 1)
	omni2(rm, "LandingGlow", Vector3((x0 + x1) * 0.5, 2.1, -33.3), Color(0.85, 1.0, 0.85), 0.5, 3.5)
	fit(rm, PH + "pull_chain_light_socket/pull_chain_light_socket.gltf", "StairSocket", Vector3(b1.position.x, b1y - 0.14, b1.position.z), 0.12, 0.0, 1)
	zone2(rm, "lost_room", Vector3(x0, -3.5, zb), Vector3(x1, 3.0, -33.75))

	# --- the maze
	var open := _maze_grid()
	var w := MZ_N * MZ_CELL
	slab(mz, "Floor", Vector3(MZ_O.x, MZ_O.y - 0.3, MZ_O.z - w), Vector3(MZ_O.x + w, MZ_O.y, MZ_O.z), maze_floor)
	slab(mz, "Ceiling", Vector3(MZ_O.x, MZ_O.y + MZ_H, MZ_O.z - w), Vector3(MZ_O.x + w, MZ_O.y + MZ_H + 0.2, MZ_O.z), ceil_m)
	var k := 0
	# walls along each row line (east-west), joined into runs
	for r in MZ_N + 1:
		var z := MZ_O.z - r * MZ_CELL
		var run_start := -1
		for c in MZ_N + 1:
			var closed := false
			if c < MZ_N:
				if r == MZ_N:
					closed = true
				elif r == 0:
					closed = c != MZ_IN
				else:
					closed = not mz_open(open, Vector2i(c, r), 0)
			if closed and run_start < 0:
				run_start = c
			elif not closed and run_start >= 0:
				_mz_wall(mz, "WallH%d" % k, Vector2(MZ_O.x + run_start * MZ_CELL, z), Vector2(MZ_O.x + c * MZ_CELL, z), tiles)
				k += 1
				run_start = -1
	# and along each column line (north-south)
	for c in MZ_N + 1:
		var x := MZ_O.x + c * MZ_CELL
		var run_start := -1
		for r in MZ_N + 1:
			var closed := false
			if r < MZ_N:
				closed = c == 0 or c == MZ_N or not mz_open(open, Vector2i(c, r), 3)
			if closed and run_start < 0:
				run_start = r
			elif not closed and run_start >= 0:
				_mz_wall(mz, "WallV%d" % k, Vector2(x, MZ_O.z - run_start * MZ_CELL), Vector2(x, MZ_O.z - r * MZ_CELL), tiles)
				k += 1
				run_start = -1
	# --- where things are: the five rooms (one per dream) and, at the dead ends, batteries and shelves
	var entry := Vector2i(MZ_IN, 0)
	var dist := _maze_dist(open, entry)
	var ends: Array[Vector2i] = []
	for cc: Vector2i in dist:
		var exits := 0
		for d in 4:
			if mz_open(open, cc, d):
				exits += 1
		if exits == 1 and cc != entry and mz_room_of(cc) == "":
			ends.append(cc)
	ends.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return int(dist[a]) > int(dist[b]))
	var used := {entry: true}
	for cc: Vector2i in dist:
		if mz_room_of(cc) != "":
			used[cc] = true
	var rooms := node3d(mz, "Rooms")
	for id: String in MZ_ROOMS:
		lk_room(rooms, id, open)
	# camcorder batteries lying at three other dead ends (picked up with E: more night vision)
	var bat_root := node3d(mz, "Batteries")
	var bn := 0
	for cc: Vector2i in ends:
		if bn == 3:
			break
		if used.has(cc) or int(dist[cc]) < 5:
			continue
		var far_enough := true
		for p: Vector2i in used:
			if absi(p.x - cc.x) + absi(p.y - cc.y) < 3:
				far_enough = false
		if not far_enough:
			continue
		used[cc] = true
		var bat := node3d(bat_root, "Battery%d" % bn)
		var bat_at := mz_centre(cc) + Vector3(0.25, 0.0, -0.2)
		fit(bat, PP + "aa_batteries/aa_batteries.glb", "Model", bat_at, 0.11, 35.0)
		var bu := use_body(bat, "Take", bat_at + Vector3(0, 0.06, 0), Vector3(0.4, 0.25, 0.4))
		interact(bu, "Take", {"prompt_key": &"prompt_take_battery", "require_flags": PackedStringArray(["run_camcorder"]),
			"emit_event": StringName("battery_taken:Battery%d" % bn),
			"use_sound": load("res://game/assets/itch/psx_horror_pack/sfx/Objects & Interaction/PICK UP OBJECT.wav"), "volume_db": -6.0})
		bn += 1
	print("maze batteries: ", bn)
	night_cfg["batteries"] = bat_root
	# the list of all five names at the foot of the stairs, for a run that found every kept tag
	lk_kept_list(mz, open, entry)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4049
	var lights: Array[Node] = []
	# Aoi's notes, taped to the walls on the way in
	var notes := ["maze_note_1", "maze_note_2", "maze_note_3"]
	var note_cells: Array[Vector2i] = []
	for want: int in [2, 9, 16]:
		var best := Vector2i(-1, -1)
		for cc: Vector2i in dist:
			if used.has(cc) or note_cells.has(cc):
				continue
			if best.x < 0 or absi(int(dist[cc]) - want) < absi(int(dist[best]) - want):
				best = cc
		if best.x >= 0:
			note_cells.append(best)
	for i in note_cells.size():
		var cc := note_cells[i]
		var wd := -1
		for d in 4:
			if not mz_open(open, cc, d) and not (cc.y == 0 and d == 0 and cc.x == MZ_IN):
				wd = d
				break
		if wd < 0:
			continue
		used[cc] = true
		var wv := Vector3(MZ_DIRS[wd].x, 0, -MZ_DIRS[wd].y)
		var at := mz_centre(cc) + wv * (MZ_CELL * 0.5 - MZ_T * 0.5 - 0.004) + Vector3(0, 1.5, 0)
		var nyaw := rad_to_deg(atan2(-wv.x, -wv.z))
		note(mz, "Note_" + notes[i], at, nyaw, Vector2(0.2, 0.26), StringName(notes[i]), 30, rng.randf_range(-6, 6))
		var nb := use_body(it_root, "MazeNoteUse%d" % i, at - wv * 0.05, Vector3(0.3, 0.34, 0.3))
		interact(nb, "Read", {"prompt_key": &"prompt_read", "translation_key": StringName(notes[i] + "_tr")})
		lights.append(omni2(mz, "NoteBulb%d" % i, mz_centre(cc) + Vector3(0, MZ_H - 0.35, 0), Color(1.0, 0.76, 0.5), 0.45, 3.0))
	# the other dead ends: shelves of things nobody came back for
	var things := [
		[PH + "vintage_suitcase/vintage_suitcase.gltf", 0.44, -1, "vintage_suitcase_01"], [PP + "closed_umbrella/closed_umbrella.glb", 0.62, 1],
		[PH + "fishermans_hat/fishermans_hat.gltf", 0.32, 0], [PP + "backpack/backpack.glb", 0.3, 1],
		[PH + "garden_gloves_01/garden_gloves_01.gltf", 0.22, 0], [PH + "vintage_flashlight/vintage_flashlight.gltf", 0.22, 0],
		[PP + "shoes/shoes.glb", 0.28, 0], [PP + "book_stack/book_stack.glb", 0.26, 1], [PP + "headphones/headphones.glb", 0.2, 0],
		[PH + "vintage_pocket_watch/vintage_pocket_watch.gltf", 0.07, 0], [PP + "wallet/wallet.glb", 0.12, 0],
		[PH + "cardboard_box_01/cardboard_box_01.gltf", 0.24, 1], [PH + "postcard_set_01/postcard_set_01.gltf", 0.16, 0],
		[PP + "toothbrush_cup/toothbrush_cup.glb", 0.1, 1]]
	var ti := 0
	var si := 0
	for cc: Vector2i in ends:
		if used.has(cc):
			continue
		used[cc] = true
		var face_d := 0
		for d in 4:
			if mz_open(open, cc, d):
				face_d = d
		var back_d := (face_d + 2) % 4
		var dv := Vector3(MZ_DIRS[back_d].x, 0, -MZ_DIRS[back_d].y)
		var yaw := rad_to_deg(atan2(dv.x, dv.z))
		var sh_at := mz_centre(cc) + dv * (MZ_CELL * 0.5 - MZ_T * 0.5 - 0.24)
		var axis := 0 if absf(dv.z) > 0.5 else 2
		# (the model's width is its own x: unturned, it stands across the dead end, 1.05 m wide, 2 m tall, 0.48 m deep)
		var sh := fit(mz, PH + "steel_frame_shelves_01/steel_frame_shelves_01.gltf", "Shelf%d" % si, sh_at, 1.05, yaw, axis)
		walk_collision(mz, "ShelfBody%d" % si, sh, 0.05, 2.2)
		si += 1
		var sb := aabb_of(sh)
		var across := Vector3(-dv.z, 0, dv.x)
		for y: float in _shelf_levels(sh):
			for j in 2:
				var t: Array = things[ti % things.size()]
				ti += 1
				var at := Vector3(sb.get_center().x, y, sb.get_center().z) + across * ((j - 0.5) * 0.46 + rng.randf_range(-0.05, 0.05))
				fit(mz, t[0], "Thing%d" % ti, at, t[1], yaw + rng.randf_range(-25.0, 25.0), t[2], null, t[3] if t.size() > 3 else "")
	# lost things dropped along the corridors
	var floor_things := [[PP + "shoes/shoes.glb", 0.28, 0], [PP + "closed_umbrella/closed_umbrella.glb", 0.62, 1], [PP + "backpack/backpack.glb", 0.32, 1],
		[PH + "vintage_suitcase/vintage_suitcase.gltf", 0.46, -1, "vintage_suitcase_01"], [PH + "cardboard_box_01/cardboard_box_01.gltf", 0.34, 1],
		[PH + "fishermans_hat/fishermans_hat.gltf", 0.3, 0]]
	var fi := 0
	for cc: Vector2i in dist:
		if used.has(cc) or rng.randf() > 0.22:
			continue
		var t: Array = floor_things[fi % floor_things.size()]
		fi += 1
		var off := Vector3(rng.randf_range(-0.55, 0.55), 0, rng.randf_range(-0.55, 0.55))
		var lie := Vector3(0, 0, 90) if t[0].ends_with("closed_umbrella.glb") else Vector3.ZERO
		fit(mz, t[0], "Dropped%d" % fi, mz_centre(cc) + off, t[1], rng.randf_range(0, 360), t[2], null, t[3] if t.size() > 3 else "", lie)
	# a few dim bulbs along the way; long stretches of nothing in between
	var bi := 0
	for cc: Vector2i in dist:
		if used.has(cc) or int(dist[cc]) % 5 != 3 or rng.randf() > 0.7:
			continue
		var l := omni2(mz, "Bulb%d" % bi, mz_centre(cc) + Vector3(0, MZ_H - 0.35, 0), Color(1.0, 0.74, 0.46), rng.randf_range(0.3, 0.55), 3.4)
		fit(mz, PH + "pull_chain_light_socket/pull_chain_light_socket.gltf", "Socket%d" % bi, mz_centre(cc) + Vector3(0, MZ_H - 0.14, 0), 0.12, 0.0, 1)
		lights.append(l)
		bi += 1
	for l: Node in lights:
		l.add_to_group(&"maze_light", true)
	# nothing down here is lit by the moon
	for v: Node in rm.find_children("*", "VisualInstance3D", true, false):
		if v is GeometryInstance3D:
			(v as VisualInstance3D).layers = MAZE_LAYER
	_marker(markers, "MazeStart", mz_centre(entry) + Vector3(0, 0, 0.4), 0.0)
	_marker(markers, "Shot_LostRoom", Vector3((sx0 + sx1) * 0.5, 0, -33.2), 0.0)
	_marker(markers, "Shot_Maze", mz_centre(entry), 0.0)
	# the Custodian: tall, still, hands folded like a clerk; paper tags hang from it
	var lair := Vector2i(MZ_N - 1 - MZ_IN, MZ_N / 2)
	var cust := node3d(lvl.get_node("People"), "Custodian", mz_centre(lair), 0.0)
	# a long, thin thing wrapped head to foot in grey bandages (itch.io "The Wrapped" by Codyanka, CC0), animated:
	# it stands watching, breathing and twitching, walks with a nervous lurch, screams and lunges
	_custodian_body(cust)
	var fl := omni2(cust, "FaceLight", Vector3(0, 2.3, 0.6), Color(0.7, 0.76, 0.9), 0.35, 1.8)
	fl.shadow_enabled = false
	# the hunt: a stalker that walks the maze's cells, but only while Haru is not looking
	var st := scripted(Node.new(), "res://addons/jhorror_core/npc/maze_stalker.gd", {
		"origin": MZ_O, "cell": MZ_CELL, "cols": MZ_N, "rows": MZ_N, "open": open, "lair": lair,
		"start_flag": &"maze_hunt", "stop_flags": PackedStringArray(["ending", "secret_path"]),
		"step_sound": load("res://game/assets/itch/threshold/STEP/STEP_03.wav"),
		"near_sound": load(CREEPY + "demon breathing.wav")})
	add(lvl, st, "MazeStalker")
	setp(st, "stalker_path", NodePath("../" + String(lvl.get_path_to(cust))))
	night_cfg["custodian"] = cust
	night_cfg["bulb"] = b2
	night_cfg["stalker"] = st


## Night 5: one room off the maze for one dream, built from props its dream uses (room shell + sourced
## models): its floor, walls and ceiling lined with the dream's textures, a doorway narrowed into the
## corridor, the dream's light (game/scripts/lp_maze_room.gd makes it stutter until the belonging is back)
## and its ambience, faint, so it can be found by ear. "Spot" is where the belonging goes.
func lk_room(parent: Node3D, id: String, open: PackedByteArray) -> Node3D:
	var tl: Vector2i = MZ_ROOMS[id]
	var c := (mz_centre(tl) + mz_centre(tl + Vector2i(1, 1))) * 0.5
	c.y = 0.0  # (heights below are given from the maze floor, y0)
	var h := MZ_CELL - MZ_T * 0.5  # from the room's centre to the face of its walls
	# the doorway: the one side of the block that opens onto a corridor
	var door_c := Vector3.ZERO
	var dv := Vector3.ZERO
	for k in 4:
		var cc := tl + Vector2i(k % 2, k / 2)
		for d in 4:
			if mz_open(open, cc, d) and mz_room_of(cc + MZ_DIRS[d]) != id:
				dv = Vector3(MZ_DIRS[d].x, 0, -MZ_DIRS[d].y)
				door_c = mz_centre(cc) + dv * (MZ_CELL * 0.5)
	var fwd := -dv  # from the doorway towards the back wall
	var right := Vector3(-fwd.z, 0, fwd.x)
	var door_u := (door_c - c).dot(right)
	var s := -signf(door_u)  # the side of the room away from the doorway
	var y0 := MZ_O.y
	var at := func(u: float, v: float, y: float = 0.0) -> Vector3: return c + right * u + fwd * v + Vector3(0, y0 + y, 0)
	var face := rad_to_deg(atan2(-fwd.x, -fwd.z))  # a model's front (+Z) towards the doorway
	var d := load("res://game/data/dreams/dream_%s.tres" % id) as LPDream
	var cfg: Dictionary = LK_ROOM_LOOK[id]
	var rn := scripted(Node3D.new(), "res://game/scripts/lp_maze_room.gd", {"dream": d, "light_mode": cfg["light"],
		"place_sound": sfx(KN + "rpg_audio/Audio/cloth3.ogg"), "sting": load("res://game/assets/itch/threshold/STING/STING_02.wav")}) as Node3D
	add(parent, rn, "Room_" + id)
	# --- the shell
	var floor_m := pbr2("m_room_floor_" + id, PH + cfg["floor"] + "/", cfg["floor"], cfg["floor_scale"], cfg["floor_tint"])
	var wall_m := pbr2("m_room_wall_" + id, PH + cfg["wall"] + "/", cfg["wall"], cfg["wall_scale"], cfg["wall_tint"])
	var ceil_m := pbr2("m_room_ceil_" + id, PH + cfg["ceil"] + "/", cfg["ceil"], 0.6, cfg["ceil_tint"])
	slab(rn, "Floor", c + Vector3(-h, y0, -h), c + Vector3(h, y0 + 0.012, h), floor_m, false)
	slab(rn, "Ceiling", c + Vector3(-h, y0 + MZ_H - 0.012, -h), c + Vector3(h, y0 + MZ_H, h), ceil_m, false)
	var lin := 0.025
	var dw := 0.62  # half the doorway's width
	var door_top := 2.05
	for side in 4:
		var n := [fwd, -fwd, right, -right][side] as Vector3  # the wall's direction from the centre
		var along := Vector3(-n.z, 0, n.x)
		var face_c := c + n * h
		if side == 1:
			# the doorway's wall: lining beside and above the opening; the maze wall is narrowed to match
			var du := (door_c - c).dot(along)
			for piece: Array in [[-h, du - dw], [du + dw, h]]:
				var a := face_c + along * float(piece[0])
				var b := face_c + along * float(piece[1]) - n * lin
				slab(rn, "Lining%d_%d" % [side, int(piece[0] * 10)], Vector3(a.x, y0, a.z), Vector3(b.x, y0 + MZ_H, b.z), wall_m, false)
			# (the maze leaves the doorway cell's whole side open: close it down to a door)
			for piece: Array in [[du - MZ_CELL * 0.5, du - dw], [du + dw, du + MZ_CELL * 0.5]]:
				var wa := c + n * MZ_CELL + along * float(piece[0])
				var wb := c + n * MZ_CELL + along * float(piece[1])
				_mz_wall(rn, "Jamb_%d" % int(piece[0] * 10), Vector2(wa.x, wa.z), Vector2(wb.x, wb.z), m2["maze_tiles"])
			var la := face_c + along * (du - dw)
			var lb := face_c + along * (du + dw) - n * lin
			slab(rn, "LiningOver", Vector3(la.x, y0 + door_top, la.z), Vector3(lb.x, y0 + MZ_H, lb.z), wall_m, false)
			var oa := c + n * (MZ_CELL - MZ_T * 0.5) + along * (du - dw)
			var ob := c + n * (MZ_CELL + MZ_T * 0.5) + along * (du + dw)
			slab(rn, "Lintel", Vector3(oa.x, y0 + door_top, oa.z), Vector3(ob.x, y0 + MZ_H, ob.z), m2["maze_tiles"])
		else:
			var a := face_c - along * h
			var b := face_c + along * h - n * lin
			slab(rn, "Lining%d" % side, Vector3(a.x, y0, a.z), Vector3(b.x, y0 + MZ_H, b.z), wall_m, false)
	# --- the set, the light and where the belonging goes (per dream)
	var spot: Vector3 = Callable(self, "lk_room_" + id).call(rn, at, face, s, fwd, right)
	var sp := _marker(rn, "Spot", spot, face)
	var glint := omni2(sp, "Glint", Vector3(0, 0.22, 0), Color(1.0, 0.92, 0.75), 0.35, 1.0)
	glint.shadow_enabled = false
	# its sound, faint, carrying a little way into the corridors
	var k := 0
	for snd: Array in cfg["sounds"]:
		var p := AudioStreamPlayer3D.new()
		p.stream = load(String(snd[0]))
		p.bus = &"Ambience"
		p.volume_db = float(snd[1])
		p.unit_size = 2.5
		p.max_distance = 16.0
		p.position = at.call(0.0, 0.3, 1.6)
		add(rn, p, "Ambience%d" % k)
		p.add_to_group(&"maze_room_ambience", true)
		k += 1
	# the owner's thanks (their murmur voice is set up in _talk_voices)
	var line := _line(1, "maze_thanks_" + id, "maze_speaker_" + id, true, 0.0, null, 5.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DATA2 + "maze"))
	setp(rn, "thanks_line", save_res(line, DATA2 + "maze/thanks_%s.tres" % id))
	# placing it, and then (optional) writing the owner's name on its tag
	var u := use_body(it_root, "PlaceUse_" + id, spot + Vector3(0, 0.12, 0), Vector3(0.6, 0.4, 0.6))
	interact(u, "Place", {"prompt_key": StringName("maze_place_" + id), "require_flags": PackedStringArray(["night_5", "room_entered", "carry_" + id]),
		"forbid_flags": PackedStringArray(["placed_" + id, "ending"]), "hide_when_unavailable": false,
		"unavailable_thought_key": &"maze_thought_not_carried", "emit_event": StringName("place:" + id)})
	interact(u, "Write", {"prompt_key": &"link_prompt_kept", "require_flags": PackedStringArray(["night_5", "placed_" + id]),
		"forbid_flags": PackedStringArray(["freed_" + id, "ending"]), "emit_event": StringName("kept_tag:" + id)})
	var tag_at := spot - right * 0.2 * s - fwd * 0.12 + Vector3(0, 0.003, 0)
	var g := gate(rn, "Tag", ["placed_" + id])
	var blank := gate(g, "Blank", [], ["freed_" + id])
	var t1 := note(blank, "Tag", tag_at, face, Vector2(0.08, 0.12), &"room_tag_blank", 14, 0.0)
	t1.rotation_degrees.x = -90.0
	var done := gate(g, "Written", ["freed_" + id])
	var t2 := note(done, "Tag", tag_at, face, Vector2(0.08, 0.12), StringName("link_kept_written_" + id), 14, 0.0)
	t2.rotation_degrees.x = -90.0
	var stand: Vector3 = spot - fwd * 0.9
	_marker(markers, "RoomStand_" + id, Vector3(stand.x, y0, stand.z), rad_to_deg(atan2(-fwd.x, -fwd.z)) + 180.0)
	var door_in := door_c - dv * 0.6
	_marker(markers, "Shot_Room_" + id, Vector3(door_in.x, y0, door_in.z), rad_to_deg(atan2(-fwd.x, -fwd.z)) + 180.0 + (12.0 * s))
	print("room ", id, ": door ", door_c, " spot ", spot)
	return rn


## Each room's textures (Poly Haven folders), light (lp_maze_room.gd modes) and faint sounds [stream, dB].
const LK_ROOM_LOOK := {
	"tape": {"floor": "worn_tile_floor", "floor_scale": 0.55, "floor_tint": Color(0.8, 0.85, 0.8), "wall": "dirty_tiles", "wall_scale": 1.0,
		"wall_tint": Color(0.7, 0.88, 0.76), "ceil": "ceiling_interior", "ceil_tint": Color(0.6, 0.62, 0.6), "light": "flicker",
		"sounds": [["res://game/assets/freesound/125064_fluorescent_hum/hum_loop.ogg", -12.0], ["res://game/assets/itch/threshold/AMB/AMB_03.wav", -20.0]]},
	"radio": {"floor": "garage_floor", "floor_scale": 0.4, "floor_tint": Color(0.75, 0.75, 0.75), "wall": "rough_concrete", "wall_scale": 0.5,
		"wall_tint": Color(0.7, 0.7, 0.68), "ceil": "rough_concrete", "ceil_tint": Color(0.45, 0.45, 0.45), "light": "sodium",
		"sounds": [["res://game/assets/itch/threshold/AMB/AMB_01.wav", -16.0], ["res://game/assets/itch/psx_horror_pack/Soundtracks/Ambience/AMBIENCE WHITE NOISE.wav", -30.0]]},
	"watch": {"floor": "tatami_mat", "floor_scale": 0.55, "floor_tint": Color(0.9, 0.88, 0.8), "wall": "plastered_wall_02", "wall_scale": 0.5,
		"wall_tint": Color(0.85, 0.8, 0.7), "ceil": "hinoki_planks", "ceil_tint": Color(0.6, 0.5, 0.4), "light": "lantern",
		"sounds": [["res://game/assets/itch/threshold/AMB/AMB_02.wav", -16.0]]},
	"cassette": {"floor": "old_wood_floor", "floor_scale": 0.5, "floor_tint": Color(0.8, 0.78, 0.74), "wall": "peeling_painted_wall", "wall_scale": 0.5,
		"wall_tint": Color(0.85, 0.85, 0.8), "ceil": "grey_plaster", "ceil_tint": Color(0.6, 0.6, 0.6), "light": "moon",
		"sounds": [["res://game/assets/itch/threshold/AMB/AMB_04.wav", -16.0]]},
	"binoculars": {"floor": "forest_ground_04", "floor_scale": 0.6, "floor_tint": Color(0.7, 0.7, 0.65), "wall": "japanese_wooden_wall", "wall_scale": 0.5,
		"wall_tint": Color(0.5, 0.45, 0.4), "ceil": "hinoki_planks", "ceil_tint": Color(0.35, 0.3, 0.26), "light": "candle",
		"sounds": [["res://game/assets/freesound/719558_forest_night/forest_night_loop.ogg", -16.0], ["res://game/assets/freesound/462757_temple_bell/temple_bell_far_loop.ogg", -22.0]]},
}


func _room_light(rn: Node3D, nm: String, pos: Vector3, col: Color, energy: float, rng: float, shadow: bool = false) -> OmniLight3D:
	var l := omni2(rn, nm, pos, col, energy, rng, shadow)
	l.add_to_group(&"maze_room_light", true)
	return l


## The hospital ward (The Tape): an old bed, a drip stand, a wheelchair, a stool by the pillow, a cold tube.
func lk_room_tape(rn: Node3D, at: Callable, face: float, s: float, _fwd: Vector3, _right: Vector3) -> Vector3:
	var bed := fit(rn, SF + "old_hospital_bed/scene.gltf", "Bed", at.call(s * 1.15, 1.0), 2.0, face, 2)
	walk_collision(rn, "BedBody", bed, 0.05, 1.0)
	var stool := fit(rn, PH + "metal_stool_01/metal_stool_01.gltf", "Stool", at.call(s * 0.05, 1.75), 0.5, face, 1)
	walk_collision(rn, "StoolBody", stool, 0.05, 0.6)
	var iv := fit(rn, SF + "iv_stand_and_bag/scene.gltf", "IVStand", at.call(-s * 0.45, 1.8), 1.85, face + 30.0, 1)
	walk_collision(rn, "IVBody", iv, 0.05, 1.6)
	var wc := fit(rn, PH + "wheelchair_01/wheelchair_01.gltf", "Wheelchair", at.call(-s * 1.35, 1.35), 0.95, face + 35.0 * s, 1)
	walk_collision(rn, "WheelchairBody", wc, 0.05, 1.0)
	fit(rn, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "Tube", at.call(0.0, 0.4, MZ_H - 0.05), 0.9, face + 90.0)
	_room_light(rn, "TubeLight", at.call(0.0, 0.4, MZ_H - 0.3), Color(0.82, 0.95, 1.0), 1.9, 6.5, true)
	var sb := aabb_of(stool)
	return Vector3(sb.get_center().x, sb.end.y, sb.get_center().z)


## The car park and the guard's booth (The Radio): oil-stained concrete, a marked bay with cones, the ticket
## machine, the booth desk with its monitor, a sodium lamp.
func lk_room_radio(rn: Node3D, at: Callable, face: float, s: float, fwd: Vector3, right: Vector3) -> Vector3:
	var line_m := flat2("m_room_bay_line", Color(0.78, 0.62, 0.14), 0.75)
	for uu: float in [-s * 0.3, -s * 1.95]:
		var a: Vector3 = at.call(uu - 0.05, -0.4)
		var b: Vector3 = at.call(uu + 0.05, 2.0)
		slab(rn, "BayLine%d" % int(absf(uu) * 10), Vector3(minf(a.x, b.x), MZ_O.y + 0.012, minf(a.z, b.z)), Vector3(maxf(a.x, b.x), MZ_O.y + 0.02, maxf(a.z, b.z)), line_m, false)
	standing(rn, SF + "barrier_traffic_cone_pack/scene.gltf", "Cone1", at.call(-s * 1.0, -0.1), 0.5, face + 20.0, 1, "Object_3")
	standing(rn, SF + "barrier_traffic_cone_pack/scene.gltf", "Cone2", at.call(-s * 1.3, 0.9), 0.5, face - 40.0, 1, "Object_3")
	var mach := fit(rn, SF + "japanese_parking_machine/scene.gltf", "TicketMachine", at.call(-s * 1.15, 1.85), 1.45, face, 1)
	walk_collision(rn, "TicketMachineBody", mach, 0.05, 1.5)
	var desk := fit(rn, PH + "metal_office_desk/metal_office_desk.gltf", "BoothDesk", at.call(s * 1.15, 1.7), 0.76, face + 180.0, 1)
	walk_collision(rn, "BoothDeskBody", desk, 0.05, 0.8)
	var db := aabb_of(desk)
	fit(rn, PH + "television_02/television_02.gltf", "Monitor", Vector3(db.get_center().x, db.end.y, db.get_center().z) + right * s * 0.32 + fwd * 0.05, 0.4, face, 1)
	# (no chair: the user did not like the white plastic one, and there is no plain office chair among our models)
	fit(rn, PH + "security_light/security_light.gltf", "Lamp", at.call(0.0, MZ_CELL - MZ_T * 0.5 - 0.2, MZ_H - 0.62), 0.45, face)
	_room_light(rn, "SodiumLight", at.call(0.0, 1.2, MZ_H - 0.5), Color(1.0, 0.56, 0.2), 1.6, 6.5, true)
	return Vector3(db.get_center().x, db.end.y, db.get_center().z) - right * s * 0.18


## The old house (The Pocket Watch): tatami, fusuma along one wall, the low table with cushions, a paper
## lantern over it, the tall clock in the corner.
func lk_room_watch(rn: Node3D, at: Callable, face: float, s: float, fwd: Vector3, right: Vector3) -> Vector3:
	for i in 2:
		var p: Vector3 = at.call(s * (MZ_CELL - MZ_T * 0.5), -0.88 + i * 1.76)
		against(rn, SF + "fusuma_low_poly/scene.gltf", "Fusuma%d" % i, p, -right * s, 1.85, 1)
	var tb := fit(rn, SF + "chabudai_table/chabudai_table_lite.glb", "LowTable", at.call(-s * 0.15, 0.75), 1.15, face, 0)
	walk_collision(rn, "LowTableBody", tb, 0.02, 0.4)
	var tbb := aabb_of(tb)
	for i in 2:
		fit(rn, SF + "japanese_zabuton/japanese_zabuton_lite.glb", "Zabuton%d" % i, at.call(-s * 0.15 + (i - 0.5) * 0.62, 0.0), 0.5, face + 8.0 * i, 0)
	fit(rn, SF + "japanese_zabuton/japanese_zabuton_lite.glb", "Zabuton2", at.call(-s * 0.15, 1.5), 0.5, face - 5.0, 0)
	fit(rn, SF + "paper_lantern/scene.gltf", "Lantern", at.call(-s * 0.15, 0.75, MZ_H - 0.5), 0.42, face, 1)
	_room_light(rn, "LanternLight", at.call(-s * 0.15, 0.75, MZ_H - 0.3), Color(1.0, 0.7, 0.4), 1.6, 6.0)  # (no shadows: the lantern itself would hide it)
	against(rn, PH + "vintage_grandfather_clock_01/vintage_grandfather_clock_01.gltf", "Clock", at.call(-s * 1.55, MZ_CELL - MZ_T * 0.5), -fwd, 2.05, 1)
	return Vector3(tbb.get_center().x, tbb.end.y, tbb.get_center().z)


const MZ_SCHOOL_DESK := "res://game/assets/sketchfab/school_desk/school_desk_lite.glb"
const MZ_SCHOOL_CHAIR := "res://game/assets/sketchfab/school_chair/scene.gltf"


## The classroom (The Cassette): wooden floor, a chalkboard at the front, four desks and chairs, moonlight
## coming in sideways as if through a window.
func lk_room_cassette(rn: Node3D, at: Callable, face: float, s: float, _fwd: Vector3, _right: Vector3) -> Vector3:
	var board := fit(rn, PH + "standing_chalkboard_01/standing_chalkboard_01.gltf", "Chalkboard", at.call(0.0, 1.7), 1.6, face, 1)
	walk_collision(rn, "ChalkboardBody", board, 0.05, 1.6)
	var front: Node3D = null
	for row in 2:
		for col in 2:
			var u := (col - 0.5) * 1.5
			var v := 0.75 - row * 1.15
			# the Japanese school desk and steel-and-wood chair of the school dream (tools/build_dream_cassette.gd)
			var dk := fit(rn, MZ_SCHOOL_DESK, "Desk%d%d" % [row, col], at.call(u, v), 0.73, face + 180.0, 1)
			walk_collision(rn, "DeskBody%d%d" % [row, col], dk, 0.05, 0.8)
			var chr := fit(rn, MZ_SCHOOL_CHAIR, "Chair%d%d" % [row, col], at.call(u, v - 0.5), 0.78, face + 180.0 + (row * 2 - col) * 6.0, 1)
			walk_collision(rn, "ChairBody%d%d" % [row, col], chr, 0.05, 0.5)
			if row == 0 and (col - 0.5) * s > 0.0:
				front = dk
	fit(rn, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "DeadTube", at.call(0.0, 0.2, MZ_H - 0.05), 0.9, face + 90.0)
	var moon := SpotLight3D.new()
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.light_energy = 3.0
	moon.spot_range = 7.0
	moon.spot_angle = 38.0
	moon.shadow_enabled = true
	add(rn, moon, "MoonLight")
	moon.position = at.call(-s * 2.0, 0.1, 2.3)
	moon.look_at_from_position(moon.position, at.call(s * 0.6, 0.5, 0.0), Vector3.UP)
	moon.add_to_group(&"maze_room_light", true)
	_room_light(rn, "MoonFill", at.call(0.0, 0.3, 2.0), Color(0.5, 0.6, 0.9), 0.3, 5.0)
	var fb := aabb_of(front)
	return Vector3(fb.get_center().x, fb.end.y, fb.get_center().z)


## The shrine (The Binoculars): earth underfoot, an old torii just inside, the altar table with candles at
## the back, a lantern either side.
func lk_room_binoculars(rn: Node3D, at: Callable, face: float, s: float, fwd: Vector3, right: Vector3) -> Vector3:
	var torii := fit(rn, SF + "old_torii/scene.gltf", "Torii", at.call(-s * 0.4, -0.15), 2.2, face, 1)
	walk_collision(rn, "ToriiBody", torii, 0.05, 1.9)
	var tb := fit(rn, PH + "painted_wooden_table/painted_wooden_table.gltf", "Altar", at.call(0.0, 1.65), 0.8, face, 1)
	walk_collision(rn, "AltarBody", tb, 0.05, 0.9)
	var ab := aabb_of(tb)
	var top := Vector3(ab.get_center().x, ab.end.y, ab.get_center().z)
	for i in 2:
		var cp := top + right * (i - 0.5) * 0.8 + fwd * 0.1
		fit(rn, PH + "wooden_candlestick/wooden_candlestick.gltf", "Candle%d" % i, cp, 0.24, face, 1)
		_room_light(rn, "CandleLight%d" % i, cp + Vector3(0, 0.36, 0), Color(1.0, 0.6, 0.28), 1.4, 5.0, i == 0)
	for i in 2:
		var lt := fit(rn, PH + "wooden_lantern_01/wooden_lantern_01.gltf", "Lantern%d" % i, at.call((i - 0.5) * 3.3, 1.7), 0.95, face, 1)
		walk_collision(rn, "LanternBody%d" % i, lt, 0.05, 0.7)
	return top - fwd * 0.05


## For a run that found all five kept tags: at the foot of the stairs, a tag with every one of their names
## (and a blank line under them). Reading it sets "kept_list_read": the first time the thing catches her,
## it stops and lets her go (night_events.gd _spared).
func lk_kept_list(mz: Node3D, open: PackedByteArray, entry: Vector2i) -> void:
	var wd := -1
	for d: int in [1, 3, 2]:
		if not mz_open(open, entry, d):
			wd = d
			break
	if wd < 0:
		push_warning("no wall at the foot of the stairs for the list of names")
		return
	var show: Array = ["night_5"]
	for i: String in LK_IDS:
		show.append("run_kept_" + i)
	var g := gate(mz, "KeptList", show)
	var wv := Vector3(MZ_DIRS[wd].x, 0, -MZ_DIRS[wd].y)
	var at := mz_centre(entry) + wv * (MZ_CELL * 0.5 - MZ_T * 0.5 - 0.004) + Vector3(0, 1.45, 0)
	if wd != 2:
		at.z -= 0.35  # a little past the last step
	var paper := note(g, "Tag", at, rad_to_deg(atan2(-wv.x, -wv.z)), Vector2(0.11, 0.24), &"link_kept_list_text", 16, 2.0)
	use_body(paper, "Read", Vector3.ZERO, Vector3(0.16, 0.28, 0.06))
	interact(paper.get_node("Read"), "Use", {"prompt_key": &"prompt_read", "translation_key": &"link_kept_list_tr", "thought_key": &"link_thought_kept_list",
		"thought_seconds": 4.5, "set_flags": PackedStringArray(["kept_list_read"]), "hide_when_unavailable": false})
	_marker(markers, "KeptListLook", at - wv * 1.0 - Vector3(0, at.y - MZ_O.y, 0), rad_to_deg(atan2(-wv.x, -wv.z)))


## The heights of a steel shelf's boards, lowest first (the top board is left bare).
func _shelf_levels(sh: Node3D) -> Array:
	var bb := aabb_of(sh)
	# the model's boards are at 5.6%, 29.5%, 53.3% and 76.8% of its height (measured from its mesh)
	return [bb.position.y + bb.size.y * 0.058, bb.position.y + bb.size.y * 0.297, bb.position.y + bb.size.y * 0.535, bb.position.y + bb.size.y * 0.77]


func _night_systems(player: Node, hud: Node, menus: Node) -> void:
	var ui_font: Font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	var tw := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/tag_writer.gd", {"ui_font": ui_font,
		"hand_font": load("res://game/assets/googlefonts/yomogi/Yomogi-Regular.ttf")}), "TagWriter")
	var keys: Array[StringName] = [&"cam_label_0", &"cam_label_1", &"cam_label_2"]
	var cams := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/camera_console.gd", {"ui_font": ui_font, "label_keys": keys}), "CameraConsole")
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/story/shift_clock.gd", {"start_flag": &"clocked_in", "minutes_per_second": 0.55,
		"marks": {"01:00": "time_0100", "01:30": "time_0130", "02:00": "time_0200", "02:10": "time_0210", "02:30": "time_0230", "03:00": "time_0300",
			"03:33": "time_0333", "04:00": "time_0400", "04:30": "time_0430"},
		"holds": {"01:50": "part2_tasks_done", "05:40": "night_beats_done"}}), "ShiftClock")
	var ev := scripted(Node.new(), "res://game/scripts/night_events.gd", {}) as Node
	add(lvl, ev, "NightEvents")
	var c := night_cfg
	var rel := func(x: Node) -> NodePath: return NodePath("../" + String(lvl.get_path_to(x)))
	var feeds: Array[NodePath] = []
	for f: Node in c["feeds"]:
		feeds.append(rel.call(f))
	var fspots: Array[NodePath] = []
	for f: Node in c["figure_spots"]:
		fspots.append(rel.call(f))
	var cfg := {"player_path": rel.call(player), "hud_path": rel.call(hud), "menus_path": rel.call(menus), "tag_writer_path": rel.call(tw),
		"cams_path": rel.call(cams), "pale_path": rel.call(c["pale"]), "pale_spot": rel.call(c["pale_spot"]), "umbrella_path": rel.call(c["umbrella"]),
		"shoe_path": rel.call(c["shoe"]), "feeds": feeds, "figure_path": rel.call(c["figure"]), "figure_spots": fspots,
		"nametag_path": rel.call(c["nametag"]), "lost_door_path": rel.call(lvl.find_child("LostPropertyDoor", true, false)),
		"door_ring_path": rel.call(c["door_ring"]), "custodian_path": rel.call(c["custodian"]), "stalker_path": rel.call(c["stalker"]), "maze_start_path": rel.call(markers.get_node("MazeStart")),
		"room_bulb_path": rel.call(c["bulb"]),
		"scare_hit": load("res://game/assets/itch/threshold/HIT/HIT_06.wav"), "sting": load("res://game/assets/itch/threshold/STING/STING_03.wav"),
		"shriek": load("res://game/assets/itch/threshold/STING/STING_08.wav"), "scare_impact": load(CREEPY + "scary impact.wav"),
		"static_sound": load(PSX_AMB + "AMBIENCE WHITE NOISE.wav"), "rattle_sound": load(CREEPY + "knock door.wav"),
		"pale_breath": load(CREEPY + "sleeping breathe.wav"), "power_down": load(CREEPY + "EVENT SOUNDS 4.wav"), "bulb_buzz": load(CREEPY + "EVENT SOUNDS 3.wav"),
		"pen_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg"), "free_sound": sfx(KN + "interface_sounds/Audio/bong_001.ogg")}
	for k: String in cfg:
		setp(ev, k, cfg[k])
	# lights the blackout puts out
	for l: Node in lvl.get_node("Lighting").get_children():
		if String(l.name).begins_with("ShopLight") or String(l.name).begins_with("BackLight") or String(l.name) == "ShopSpill":
			l.add_to_group(&"store_light", true)
	var ol := lvl.find_child("OfficeLight", true, false)
	if ol != null:
		ol.add_to_group(&"store_light", true)
	_alley_systems(player, hud)


func _night_tasks() -> Array:
	var t: Array = [
		task2("n3_cams", 20, "task_n3_cams", ["figure_seen"], ["night_3", "time_0300"]),
		task2("n3_aisle", 21, "task_n3_aisle", ["aisle_checked"], ["figure_seen"]),
		task2("n3_recheck", 22, "task_n3_recheck", ["cam_scare_done"], ["aisle_checked"]),
		task2("n3_rattle", 23, "task_n3_rattle", ["nametag_found"], ["night_3", "time_0100"]),
		task2("n4_callback", 24, "task_n4_callback", ["called_back"], ["night_4", "time_0400"]),
		task2("n5_door", 25, "task_n5_door", ["room_entered"], ["night_5", "clocked_in"]),
		task2("clock_out", 30, "task_clock_out", ["clocked_out"], ["shift_over"]),
	]
	# night 5: take the belongings back to their rooms. One task per number Haru carries (1 to 5; the night
	# events set "carry_<n>"), so the list shows "2/5" or "1/3" as it should.
	for k in range(1, 6):
		var r: Resource = task2("n5_return_%d" % k, 26, "task_n5_return", [], ["room_entered"], {"returned": k})
		r.set("active_if_flags", PackedStringArray(["night_5", "carry_%d" % k]))
		t.append(r)
	for x: Resource in t:
		x.set("optional", true)
		save_res(x, x.resource_path)
	return t


func _night_beats() -> Array:
	var vib := fs("384487_phone_vibrating")
	var kd := "speaker_kuroda"
	var m := "speaker_customer_m"
	var f := "speaker_customer_f"
	var pale := "speaker_pale"
	return [
		# arriving alone (nights 2-5)
		beat2("arrive_n", {"trigger_event": &"zone_enter:store", "require_flags": PackedStringArray(["night_ge_2"]), "delay_seconds": 0.8,
			"set_flags": PackedStringArray(["arrived", "can_clock"]), "emit_events": PackedStringArray(["clock_ready"]),
			"lines": [_line(0, "thought_arrive_n", "", false, 0.0, null, 3.5)]}),
		beat2("arrive_n5", {"require_flags": PackedStringArray(["night_5", "arrived"]), "delay_seconds": 4.5,
			"lines": [_line(0, "thought_arrive_n5", "", false, 0.0, null, 4.0)]}),
		beat2("alone_n", {"require_flags": PackedStringArray(["night_ge_2", "clocked_in"]), "delay_seconds": 2.0, "set_flags": PackedStringArray(["shift_started"]),
			"lines": [_line(0, "thought_alone_n", "", false, 0.0, null, 3.5)]}),
		# when tonight's jobs are done
		beat2("jobs_done_n", {"require_flags": PackedStringArray(["night_ge_2", "part2_tasks_done", "shift_started"]), "forbid_flags": PackedStringArray(["night_5"]),
			"delay_seconds": 2.0, "lines": [_line(0, "thought_jobs_done", "", false, 0.0, null, 3.5)]}),
		# who comes when: Ren (the man) and the woman; night 1 both after the handover
		beat2("cust_time_n1", {"require_flags": PackedStringArray(["night_1", "shift_started"]), "set_flags": PackedStringArray(["ren_time", "cust2_time"])}),
		beat2("cust_time_n2", {"require_flags": PackedStringArray(["night_2", "shift_started"]), "set_flags": PackedStringArray(["cust2_time"])}),
		beat2("ren_time_n", {"require_flags": PackedStringArray(["night_ge_2", "time_0333"]), "forbid_flags": PackedStringArray(["night_5"]), "set_flags": PackedStringArray(["ren_time"])}),
		beat2("cust_skip_n3", {"require_flags": PackedStringArray(["night_3"]), "set_flags": PackedStringArray(["cust2_skip"])}),
		beat2("cust2_time_n4", {"require_flags": PackedStringArray(["night_4", "time_0230"]), "set_flags": PackedStringArray(["cust2_time"])}),
		beat2("cust_skip_n5", {"require_flags": PackedStringArray(["night_5"]), "set_flags": PackedStringArray(["cust1_skip", "cust2_skip"])}),
		# night 1: Mr. Kuroda's first call at the store, with the two rules
		beat2("n1_call", {"require_flags": PackedStringArray(["night_1", "time_0100"]), "emit_events": PackedStringArray(["phone_ring:rules"])}),
		beat2("n1_rules", {"trigger_event": &"phone_answered:rules", "lines": [_line(2, "phone_rules_1", kd, true, 0.4, null, 4.5),
			_line(2, "phone_rules_2", kd, true, 0.4, null, 4.0), _line(2, "phone_rules_3", kd, true, 0.4, null, 5.5), _line(2, "phone_rules_4", kd, true, 0.4, null, 3.5),
			_line(0, "thought_rules", "", false, 1.0, null, 3.5)]}),
		beat2("n1_missed", {"trigger_event": &"phone_missed:rules", "lines": [_line(0, "thought_missed_call", "", false, 0.5, null, 3.5)]}),
		beat2("n1_knock", {"require_flags": PackedStringArray(["night_1", "time_0300"]), "trigger_event": &"zone_enter:back",
			"emit_events": PackedStringArray(["sasaki_look_door"]), "lines": [_line(0, "thought_knock", "", false, 1.6, null, 3.0)]}),
		beat2("n1_done", {"require_flags": PackedStringArray(["night_1", "time_0430", "beat:n1_call"]), "set_flags": PackedStringArray(["night_beats_done"])}),
		# night 2: a call, the pale customer at 2:10, the light under the door, Ren at 3:33
		beat2("n2_call", {"require_flags": PackedStringArray(["night_2", "time_0130"]), "emit_events": PackedStringArray(["phone_ring:n2"])}),
		beat2("n2_call_lines", {"trigger_event": &"phone_answered:n2", "lines": [_line(2, "phone_n2_1", kd, true, 0.4, null, 4.5), _line(2, "phone_n2_2", kd, true, 0.4, null, 4.0)]}),
		beat2("n2_pale", {"require_flags": PackedStringArray(["night_2", "time_0210"]), "emit_events": PackedStringArray(["pale_arrive"])}),
		beat2("n2_pale_seen", {"require_flags": PackedStringArray(["pale_waiting"]), "delay_seconds": 1.0, "lines": [_line(0, "thought_pale_seen", "", false, 0.0, null, 3.0)]}),
		beat2("n2_pale_talk", {"require_flags": PackedStringArray(["pale_talk"]), "delay_seconds": 0.3,
			"lines": [_line(1, "pale_hello", pale, true, 0.6, null, 3.6), _line(1, "pale_hello2", pale, true, 0.5, null, 3.4)], "choice": _late_choice(1, pale)}),
		beat2("n2_tag", {"require_flags": PackedStringArray(["late1_take"]), "delay_seconds": 0.4, "emit_events": PackedStringArray(["write_tag:1"])}),
		beat2("n2_bye_tag", {"require_flags": PackedStringArray(["late1_tagged", "night_2"]), "delay_seconds": 0.6, "emit_events": PackedStringArray(["pale_leave"]),
			"lines": [_line(1, "pale_thanks", pale, true, 0.0, null, 3.4)]}),
		beat2("n2_bye_ret", {"require_flags": PackedStringArray(["late1_return"]), "delay_seconds": 0.6, "emit_events": PackedStringArray(["pale_leave"]),
			"lines": [_line(1, "pale_returned", pale, true, 0.0, null, 3.2)]}),
		beat2("n2_pale_gone", {"require_flags": PackedStringArray(["pale_gone"]), "delay_seconds": 0.8, "emit_events": PackedStringArray(["late_item_away"]),
			"lines": [_line(0, "thought_pale_gone", "", false, 0.0, null, 3.5)]}),
		beat2("door_light_n2", {"require_flags": PackedStringArray(["night_2", "time_0230"]), "set_flags": PackedStringArray(["door_light"])}),
		beat2("n2_light_seen", {"require_flags": PackedStringArray(["night_2", "door_light"]), "trigger_event": &"zone_enter:back",
			"lines": [_line(0, "thought_door_light", "", false, 0.8, null, 3.5)]}),
		beat2("n2_done", {"require_flags": PackedStringArray(["night_2", "pale_gone", "cust1_gone", "cust2_gone"]), "set_flags": PackedStringArray(["night_beats_done"])}),
		# night 3: the rattle, the cameras, the aisle, the doorway
		beat2("n3_rattle", {"require_flags": PackedStringArray(["night_3", "time_0100"]), "delay_seconds": 1.0, "lines": [_line(0, "thought_rattle", "", false, 0.0, null, 3.5)]}),
		beat2("n3_call", {"require_flags": PackedStringArray(["night_3", "time_0300"]), "emit_events": PackedStringArray(["phone_ring:n3"])}),
		beat2("n3_call_lines", {"trigger_event": &"phone_answered:n3", "lines": [_line(2, "phone_n3_1", kd, true, 0.4, null, 4.5), _line(2, "phone_n3_2", kd, true, 0.4, null, 3.5)]}),
		beat2("n3_cams_hint", {"require_flags": PackedStringArray(["night_3", "time_0300"]), "delay_seconds": 30.0, "forbid_flags": PackedStringArray(["figure_seen"]),
			"lines": [_line(0, "thought_cams_hint", "", false, 0.0, null, 3.5)]}),
		beat2("n3_seen", {"require_flags": PackedStringArray(["figure_seen"]), "delay_seconds": 0.5, "lines": [_line(0, "thought_figure_seen", "", false, 0.0, null, 3.5)]}),
		beat2("n3_aisle", {"require_flags": PackedStringArray(["figure_seen"]), "trigger_event": &"zone_enter:aisle3", "set_flags": PackedStringArray(["aisle_checked"]),
			"emit_events": PackedStringArray(["figure_move"]), "lines": [_line(0, "thought_aisle_empty", "", false, 0.6, null, 3.5), _line(0, "thought_aisle_empty2", "", false, 0.6, null, 3.5)]}),
		beat2("n3_after", {"require_flags": PackedStringArray(["cam_scare_done"]), "delay_seconds": 1.2, "lines": [_line(0, "thought_cam_after", "", false, 0.0, null, 3.5)]}),
		beat2("n3_done", {"require_flags": PackedStringArray(["night_3", "cam_scare_done", "nametag_found", "cust1_gone"]), "set_flags": PackedStringArray(["night_beats_done"])}),
		# night 4: a call about a shoe, the woman brings one, Ren remembers a name, Haru calls back
		beat2("n4_call", {"require_flags": PackedStringArray(["night_4", "time_0200"]), "emit_events": PackedStringArray(["phone_ring:n4"])}),
		beat2("n4_call_lines", {"trigger_event": &"phone_answered:n4", "lines": [_line(2, "phone_n4_1", kd, true, 0.4, null, 4.5), _line(2, "phone_n4_2", kd, true, 0.4, null, 4.0)]}),
		beat2("n4_tag", {"require_flags": PackedStringArray(["late2_take"]), "delay_seconds": 0.4, "emit_events": PackedStringArray(["write_tag:2"])}),
		beat2("n4_tagged", {"require_flags": PackedStringArray(["late2_tagged"]), "delay_seconds": 0.6, "emit_events": PackedStringArray(["late_item_away"]),
			"lines": [_line(1, "c2n4_thanks", f, true, 0.0, null, 3.2)]}),
		beat2("n4_ring", {"require_flags": PackedStringArray(["called_back"]), "delay_seconds": 2.5, "emit_events": PackedStringArray(["door_ring"]),
			"lines": [_line(0, "thought_ring_1", "", false, 3.0, null, 3.0), _line(0, "thought_ring_2", "", false, 0.8, null, 3.5)]}),
		beat2("n4_after", {"require_flags": PackedStringArray(["n4_door_done"]), "delay_seconds": 1.0, "lines": [_line(0, "thought_after_dark", "", false, 0.0, null, 3.5)]}),
		beat2("n4_done", {"require_flags": PackedStringArray(["night_4", "n4_door_done", "cust1_gone", "cust2_gone"]), "set_flags": PackedStringArray(["night_beats_done"])}),
		# night 5: the door is open; her phone rings; the room
		beat2("n5_ring", {"require_flags": PackedStringArray(["night_5", "clocked_in"]), "delay_seconds": 6.0, "emit_events": PackedStringArray(["phone_ring:n5"])}),
		beat2("n5_call_lines", {"trigger_event": &"phone_answered:n5", "lines": [_line(2, "phone_n5_1", kd, true, 0.4, null, 4.0), _line(2, "phone_n5_2", kd, true, 0.4, null, 4.0)]}),
		beat2("n5_room", {"require_flags": PackedStringArray(["night_5"]), "trigger_event": &"zone_enter:lost_room", "set_flags": PackedStringArray(["room_entered"]),
			"emit_events": PackedStringArray(["room_enter"]), "lines": [_line(0, "thought_room_1", "", false, 0.8, null, 3.5), _line(0, "thought_room_2", "", false, 0.6, null, 4.0)]}),
		beat2("n5_secret", {"require_flags": PackedStringArray(["room_entered", "secret_path"]), "delay_seconds": 8.0,
			"lines": [_line(0, "thought_secret_1", "", false, 0.0, null, 4.0), _line(0, "thought_secret_2", "", false, 0.6, null, 4.0)]}),
		beat2("n5_leave", {"require_flags": PackedStringArray(["secret_path", "beat:n5_secret"]), "trigger_event": &"zone_enter:shop_exit", "emit_events": PackedStringArray(["nobody_end"])}),
	] + lk_dream_calls()


## The night after a dream, Mr. Kuroda's call ends with one more line: he knows what she took home.
func lk_dream_calls() -> Array:
	var out: Array = []
	for n in range(2, 6):
		for id: String in LK_IDS:
			out.append(beat2("link_call_n%d_%s" % [n, id], {"require_flags": PackedStringArray(["night_%d" % n, "run_lastdream_%s" % id]),
				"trigger_event": StringName("phone_answered:n%d" % n), "delay_seconds": 0.5,
				"lines": [_line(2, "link_call_" + id, "speaker_kuroda", true, 0.6, null, 6.5)]}))
	return out


## A late lost item handed in: take it and write the tag, or hand it back.
func _late_choice(which: int, speaker: String) -> Resource:
	return _talk("late%d" % which, [
		["late_opt_take", "late%d_take" % which, [_say("late_say_take", 2.6)], null],
		["late_opt_return", "late%d_return" % which, [_say("late_say_return", 3.2)], null]],
		["late%d_talked" % which])


## Ren (the man, at 3:33) and the woman on the later nights: short talks that move the story on.
func _late_night_talks() -> Array:
	var m := "speaker_customer_m"
	var f := "speaker_customer_f"
	var ren2 := _talk("ren_n2", [
		["ren2_opt_time", "ren2_time", [_say("ren2_say_time"), _line(1, "ren2_re_time", m, true, 0.8, null, 4.2)], null],
		["ren2_opt_girl", "ren2_girl", [_say("ren2_say_girl"), _line(1, "ren2_re_girl", m, true, 0.8, null, 4.6)], null]], ["cust1_talked"])
	var ren3 := _talk("ren_n3", [
		["ren3_opt_cam", "ren3_cam", [_say("ren3_say_cam"), _line(1, "ren3_re_cam", m, true, 0.8, null, 4.6)], null],
		["ren3_opt_name", "ren3_name", [_say("ren3_say_name"), _line(1, "ren3_re_name", m, true, 0.8, null, 4.6)], null]], ["cust1_talked"])
	var ren4 := _talk("ren_n4", [
		["ren4_opt_kuroda", "ren4_kuroda", [_say("ren4_say_kuroda"), _line(1, "ren4_re_kuroda", m, true, 0.8, null, 4.4), _line(1, "ren4_re_kuroda2", m, true, 0.6, null, 3.6)], null],
		["ren4_opt_tired", "ren4_tired", [_say("ren4_say_tired"), _line(1, "ren4_re_tired", m, true, 0.8, null, 4.4), _line(1, "ren4_re_kuroda2", m, true, 0.6, null, 3.6)], null]], ["cust1_talked"])
	var w2 := _talk("woman_n2", [
		["w2_opt_umbrella", "w2_umbrella", [_say("w2_say_umbrella"), _line(1, "w2_re_umbrella", f, true, 0.8, null, 4.6)], null],
		["w2_opt_quiet", "w2_quiet", [_say("w2_say_quiet"), _line(1, "w2_re_quiet", f, true, 0.8, null, 4.2)], null]], ["cust2_talked"])
	var w4 := _talk("late2", [
		["late_opt_take", "late2_take", [_say("late_say_take", 2.6)], null],
		["late_opt_return", "late2_return", [_say("late_say_return_shoe", 3.2), _line(1, "c2n4_re_return", f, true, 0.6, null, 3.6)], null]],
		["late2_talked", "cust2_talked"])
	return [
		beat2("ren_n2", {"require_flags": PackedStringArray(["night_2", "cust1_talk"]), "delay_seconds": 0.2,
			"lines": [_line(1, "ren2_hello", m, true, 0.6, null, 3.4)], "choice": ren2}),
		beat2("ren_n3", {"require_flags": PackedStringArray(["night_3", "cust1_talk"]), "delay_seconds": 0.2,
			"lines": [_line(1, "ren3_hello", m, true, 0.6, null, 3.4)], "choice": ren3}),
		beat2("ren_n4", {"require_flags": PackedStringArray(["night_4", "cust1_talk"]), "delay_seconds": 0.2,
			"lines": [_line(1, "ren4_hello", m, true, 0.6, null, 3.4)], "choice": ren4}),
		beat2("ren_n4_after", {"require_flags": PackedStringArray(["night_4", "cust1_talked"]), "delay_seconds": 0.6, "set_flags": PackedStringArray(["run_heard_kuroda_name"]),
			"lines": [_line(0, "thought_ren4_after", "", false, 0.0, null, 3.5)]}),
		beat2("woman_n2", {"require_flags": PackedStringArray(["night_2", "cust2_talk"]), "delay_seconds": 0.2,
			"lines": [_line(1, "w2_hello", f, true, 0.6, null, 3.4)], "choice": w2}),
		beat2("woman_n4", {"require_flags": PackedStringArray(["night_4", "cust2_talk"]), "delay_seconds": 0.2,
			"lines": [_line(1, "c2n4_hello", f, true, 0.6, null, 3.6), _line(1, "c2n4_hello2", f, true, 0.5, null, 3.6)], "choice": w4}),
		beat2("late1_returned", {"require_flags": PackedStringArray(["late1_return"]), "set_flags": PackedStringArray(["run_late1_returned"])}),
		beat2("late2_returned", {"require_flags": PackedStringArray(["late2_return"]), "set_flags": PackedStringArray(["run_late2_returned"])}),
		beat2("late2_gate", {"require_flags": PackedStringArray(["late2_take"]), "set_flags": PackedStringArray(["late2_seen"])}),
	]


## The things every night needs that the first night built in its own way: clocking out at six, the zones
## the night events listen for, and the Lost Property door that stands open on the last night.
func _night_extras() -> void:
	var n := lvl.get_node("Nights") as Node3D
	# clocking out is one more thing the time clock does, once it is six
	interact(it_root.get_node("PunchClockUse"), "ClockOut", {"prompt_key": &"prompt_clock_out", "mode": 1, "hold_time": 1.0,
		"require_flags": PackedStringArray(["shift_over"]), "forbid_flags": PackedStringArray(["clocked_out", "night_5"]),
		"set_flags": PackedStringArray(["clocked_out"]), "emit_event": &"clock_out",
		"use_sound": sfx(KN + "impact_sounds/Audio/impactMetal_heavy_000.ogg"), "volume_db": -6.0})
	zone2(n, "aisle3", Vector3(5.55, 0, -31.2), Vector3(6.65, 3, -28.6))
	zone2(n, "shop_exit", Vector3(SDOOR_X0 - 0.6, 0, -22.3), Vector3(SDOOR_X1 + 0.6, 3, -20.6))
	# the closed door and what goes with it, hidden once the door stands open
	var g := gate(lvl.get_node("BackCorridor"), "LostDoorClosed", [], ["lost_door_open"])
	for nm: String in ["LostPropertyDoor", "LostSign"]:
		lvl.find_child(nm, true, false).reparent(g, true)
	for nm: String in ["WallWBehindDoor", "WallWBehindDoor_Col"]:
		lvl.get_node("YoakeMart").find_child(nm, true, false).reparent(g, true)
	it_root.get_node("LostPropertyUse").reparent(g, true)
