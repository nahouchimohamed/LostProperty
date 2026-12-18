extends "res://tools/build_dream_hospital.gd"
## Builds the dream "The Binoculars" (game/levels/dreams/binoculars.tscn): the last night of Kaito Mori, a
## hiker and bird-watcher who took the old shrine path up the mountain behind the town to look for owls.
## Night in a dark cedar forest. His lantern dims and is filled again at the waymark lanterns along the
## path; something walks behind him and comes closer each time he looks back; through the binoculars he
## finds the red paper charms that mark the old path. Trailhead -> lower path (a dead end) -> a fallen tree,
## the stream and the log bridge -> the old camp (and the loop back to it) -> the grove where only the
## charms show the way -> the keeper's hut; the front steps have fallen (a board at the top, read through the
## glass) -> the keeper's storehouse (a dial lock: the day the girl went; a phone that rings; the keeping
## ledger) -> the womb path, a black cave where only the glass sees and the girl in the glass shows the way
## (a side chamber of hanging tags holds the kept tag) -> the shrine (put back what was taken, pray) -> the
## run down -> the bus stop (the normal ending, or the true one if the tag and most of the lore were found).
## The "room shell" here is the ground (forest-floor textures), invisible walls that keep him on the paths,
## the stream bed, the shrine platform, steps, a plain shrine shell, the storehouse shell and the cave's rock.
## Every prop is a sourced model (Poly Haven CC0, Sketchfab cedars, cypresses, PS1 pines and PSX house, itch "The
## Wrapped" as the Custodian, the rigged Kuntilanak as the girl, Samara as Hachishaku-sama, Poly Pizza
## shoes/rucksack/umbrella, Yoru Mart onigiri and tea).
## New helpers in this file start with bn_ (the builders extend each other; names must not clash).
## Run: tools\godot.cmd --headless --path . -s res://tools/build_dream_binoculars.gd

const OUT_K := "res://game/levels/dreams/binoculars.tscn"
const DIR_K := "res://game/levels/dreams/binoculars/"
const DATA_K := "res://game/data/dreams/binoculars/"
const GX0 := -40
const GX1 := 50
const GZ0 := -285
const GZ1 := 24
const PLAT_Y := 3.0  # the shrine terrace: a long stone stair up to it (was 1.6)
const STREAM_Z0 := -124.0  # the stream: a pit across the whole map from z -124 to -117
const STREAM_Z1 := -117.0
const STREAM_BED := -0.6
const WATER_Y := -0.36
const TRUNK := PH + "dead_tree_trunk/dead_tree_trunk.gltf"
const TRUNK2 := PH + "dead_tree_trunk_02/dead_tree_trunk_02.gltf"
## The PSX Japanese Mountain Village pack (gravyassets, AI-assisted, free for commercial use).
const BN_VIL := "res://game/assets/itch/psx_japanese_village/FBX/"
## The forest (round 3): Sugi and Hinoki (B&B Sengoku, LoneFennec, CC BY; one variant per file, split in Blender),
## PS1 pines (Vova Truestory, CC BY), the PSX forest pack's bush (AkuVain, CC BY), Poly Haven saplings, shrubs,
## grass, roots and a stump (CC0; the saplings, roots and stump reduced in Blender).
const BN_SF := "res://game/assets/sketchfab/"
const BN_SUGI := BN_SF + "sugi_cedar/sugi_summer.glb"
const BN_SUGI_R := 0.378  # its trunk's radius 1-2 m up at scale 1 (23.45 m tall, lowest boughs 6.35 m up; measured in Blender)
const BN_HINOKI: Array[String] = [BN_SF + "hinoki_cypress/hinoki_summer.glb", BN_SF + "hinoki_cypress/hinoki_winter.glb"]
const BN_HINOKI_R := 0.337  # 19.14 m tall, lowest boughs 5.62 m up
const BN_PINES: Array[String] = [BN_SF + "pine_trees_ps1/pine_ps1_a.glb", BN_SF + "pine_trees_ps1/pine_ps1_b.glb", BN_SF + "pine_trees_ps1/pine_ps1_c.glb"]
const BN_BUSH := BN_SF + "psx_forest_pack/psx_bush_green.glb"
const BN_SAPS := [["res://game/assets/polyhaven/fir_sapling/fir_sapling_lite.glb", "fir_sapling_"],
	["res://game/assets/polyhaven/pine_sapling_small/pine_sapling_small_lite.glb", "pine_sapling_small_"]]
const BN_SHRUB3 := "res://game/assets/polyhaven/shrub_03/shrub_03.gltf"
const BN_SHRUB4 := "res://game/assets/polyhaven/shrub_04/shrub_04.gltf"
const BN_GRASS1 := "res://game/assets/polyhaven/grass_medium_01/grass_medium_01.gltf"
const BN_GRASS2 := "res://game/assets/polyhaven/grass_medium_02/grass_medium_02.gltf"
const BN_ROOTS2 := "res://game/assets/polyhaven/root_cluster_02/root_cluster_02_lite.glb"
const BN_STUMP2 := "res://game/assets/polyhaven/tree_stump_02/tree_stump_02_lite.glb"
const BN_OCC := 3.0  # bucket size (m) for the forest's spacing check
const BN_TREE_TINT := Color(0.5, 0.47, 0.45)
const BN_VFERN := BN_VIL + "15_Plants/fern_clump.fbx"
const LANTERN := PH + "wooden_lantern_01/wooden_lantern_01.gltf"
const STUMP := PH + "tree_stump_01/tree_stump_01.gltf"
const FERN := PH + "fern_02/fern_02.gltf"
const SHRUB := PH + "shrub_02/shrub_02.gltf"
const ROCKS1 := PH + "rock_moss_set_01/rock_moss_set_01.gltf"
const ROCKS2 := PH + "rock_moss_set_02/rock_moss_set_02.gltf"
const BOULDER := PH + "boulder_01/boulder_01.gltf"
const BRANCHES := PH + "dry_branches_medium_01/dry_branches_medium_01.gltf"
const ROOTS := PH + "root_cluster_01/root_cluster_01.gltf"
const CASSETTE := PH + "portable_cassette_player/portable_cassette_player.gltf"
const THRESH := "res://game/assets/itch/threshold/"
const BN_PP := "res://game/assets/polypizza/"
const BN_OBJ := "res://game/assets/itch/psx_horror_pack/sfx/Objects & Interaction/"
const BN_YORU := "res://game/assets/itch/yoru_mart_sampler/Models/"
const BN_CHILD_SHOE := "res://game/assets/sketchfab/child_shoe/scene.gltf"
const BN_ODEN := "res://game/assets/sketchfab/oden_stand/scene.gltf"
const BN_DOOR := "res://game/assets/sketchfab/house_entrance_door/scene.gltf"
const BN_LEAF := "Object_12|Object_14|Object_16"  # the door model's leaf and handles, without its frame
## The keeper's storehouse (kura): its walls' inner lines, its height, its two doorways (x from..to).
const BN_KX0 := -16.0
const BN_KX1 := -10.0
const BN_KZ0 := -244.0  # back (north) wall: the cave starts behind it
const BN_KZ1 := -239.0  # front (south) wall
const BN_KH := 2.7
const BN_KDOOR := Vector2(-13.5, -12.5)
const BN_KBACK := Vector2(-13.6, -12.4)
## The womb path: open corridors (x, z, width, depth) inside one block of rock.
## Where the girl shows the way in the womb path, and the candle lit on the floor in front of her.
const BN_CAVE_GUIDES := [["CaveJ1", Vector3(-18.5, 0, -253.0), Vector3(-17.9, 0.02, -252.45)],
	["CaveJ2", Vector3(-23.0, 0, -259.6), Vector3(-22.45, 0.02, -259.0)],
	["CaveJ3", Vector3(-20.2, 0, -265.0), Vector3(-19.6, 0.02, -264.45)]]
const BN_SIGN_AT := Vector2(-4.9, -242.9)
const BN_HIKER_AT := Vector2(-18.4, -95.2)  # the stump with the 1998 hiker's note, at the west dead end
## Open ground kept round the things he must reach by the path: [centre, radius].
const BN_KEEP_OPEN := [[Vector2(-6.4, -50.5), 1.7], [Vector2(10.4, -82.0), 1.7], [Vector2(13.8, -130.6), 1.7],
	[Vector2(12.6, -220.6), 1.7], [Vector2(-3.7, -243.6), 2.2], [Vector2(-6.4, -44.0), 1.7], [Vector2(20.6, -128.2), 1.6],
	[Vector2(-12.0, -227.0), 1.8], [Vector2(-18.6, -94.8), 1.7]]  # the cedar with the board, beside the foot of the fallen steps
const BN_SEAT_K := 0.47  # the bus stop chair's seat, as a share of its height
const BN_CAVE: Array[Rect2] = [Rect2(-14, -252, 2, 8), Rect2(-28, -254, 16, 2), Rect2(-14, -262, 2, 8),
	Rect2(-24, -266, 2, 14), Rect2(-24, -266, 15, 2), Rect2(-24, -274, 2, 8), Rect2(-31, -277, 7, 6)]
const BN_ROCK := Rect2(-32, -278, 23, 34)  # the rock the cave runs through
const BN_CEIL := 2.6
const BN_RAMP_X := -19.0  # the exit corridor climbs from here to the platform's edge (x -9)
const BN_CODE := [1, 1, 0, 3]
const BN_OMAMORI := "res://game/levels/props/omamori_flat.tscn"  # the lost thing Kaito carried down (the dream data's model)

## The paths: [points (x, z), half width, ground strip?]
var paths: Array = []
## Open areas: circles [centre, radius] and rectangles.
var circles: Array = []
var rects: Array[Rect2] = []
## Kept closed even if a path runs there (the fallen tree, the stream, the hut).
var closed: Array[Rect2] = []
var walk: PackedByteArray = PackedByteArray()
var gw: int = 0
var gh: int = 0
var near_d: PackedInt32Array = PackedInt32Array()  # grid distance (cells) to the nearest open cell
var rng := RandomNumberGenerator.new()
var taken: Array[Vector3] = []  # where trees/props already stand (x, z, radius)
var waymarks: Node3D
var charms_root: Node3D
var lore_cfg: Dictionary = {}
var events: Dictionary = {}  # paths of nodes the script needs
var grove_line: PackedVector2Array = PackedVector2Array()
var _tree_n: int = 0
var _fern_n: int = 0
var _sp_mats: Dictionary = {}
var bn_keepout: Array[Rect2] = []  # no trees or undergrowth here (the storehouse, the rock of the cave)
var bn_lore: Dictionary = {}  # extra JHLoreReader entries added by the bn_ parts
var bn_trunk_r: Dictionary = {}  # big tree name -> its trunk radius
var bn_sight: Array = []  # [trunk (x, z), look-from (x, z)]: the lines along which each charm is looked for
var bn_tints: Dictionary = {}  # shared darkened materials
var bn_occ: Dictionary = {}  # spacing buckets: Vector2i -> [Vector3 (x, z, radius)]
var bn_occ_big: Array[Vector3] = []
var bn_occ_on: bool = false


func _build() -> void:
	mat_dir = DIR_K
	data_dir = DATA_K
	for d: String in [DIR_K + "materials", DATA_K]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	rng.seed = 7311972
	_ensure_text()
	lvl = Node3D.new()
	lvl.name = "DreamBinoculars"
	get_root().add_child(lvl)
	placeholder_mat = load(DIR + "materials/m_placeholder.tres")
	markers = node3d(lvl, "Markers")
	it_root = node3d(lvl, "Interactables")
	props = node3d(lvl, "Props")
	cps = node3d(lvl, "Checkpoints")
	waymarks = node3d(lvl, "Waymarks")
	charms_root = node3d(lvl, "Charms")
	_kmats()
	_layout()
	_grid()
	_ground()
	_walls()
	_trailhead()
	_lower_path()
	_stream()
	_camp()
	_grove()
	_upper_and_hut()
	_shrine()
	_chase_path()
	_waymarks_all()
	_charms_all()
	bn_steps_block()
	bn_kura()
	bn_cave()
	var rs := rng.state  # the additions below draw no random numbers; keep the forest exactly as it was anyway
	bn_japan()
	bn_blood_all()
	rng.state = rs
	_forest()
	bn_assets()
	_lights_k()
	_sounds_k()
	var follower := _follower()
	var girl := _girl()
	bn_girl_spot()
	bn_custodians()
	_zones_k()
	bn_zones()
	_systems_k(follower, girl)

	# notes lying in the level look like the note in the hand (paper, hand, ink: the lore styles)
	lore_papers({"Props/CaveProps/KeptTag": "binoculars_kept", "Props/KuraProps/Note_keeper": "bn_keeper", "Props/KuraProps/Note_ledger": "bn_ledger",
		"Props/Hut/Note_diary": "bn_diary", "Props/Camp/Note_notebook2": "bn_notebook2", "Props/Lower/Note_hiker": "bn_hiker",
		"Props/Lower/Note_notebook1": "bn_notebook1", "Props/Trailhead/Note_receipt": "bn_bag", "Props/Trailhead/Note_poster": "bn_poster",
		"Props/Trailhead/Note_warning": "bn_warning"})
	setp(lvl.get_node("Props/CaveProps/KeptTag"), "glow", 0.22)  # found in the black by its own faint light, as before

	get_root().remove_child(lvl)
	for e: Array in pending:
		var n: Node = e[0]
		n.set_script(load(e[1]))
		for k: String in e[2]:
			typed_assign(n, k, e[2][k])
	lvl.set_script(load("res://game/scripts/dream_binoculars.gd"))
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
	err = ResourceSaver.save(ps, OUT_K)
	print("saved ", OUT_K, " err=", err, " trees=", _tree_n, " ferns=", _fern_n)
	print("placeholders: ", ", ".join(made_placeholders))
	lvl.free()
	quit()


## The notes are sized to their Japanese text: if strings.csv was changed since the last import, read the
## new lines straight from the file so this build already sees them.
func _ensure_text() -> void:
	if TranslationServer.translate(&"binoculars_ema_7") != &"binoculars_ema_7":
		return
	var f := FileAccess.open("res://game/data/text/strings.csv", FileAccess.READ)
	if f == null:
		return
	var en := Translation.new()
	en.locale = "en"
	var ja := Translation.new()
	ja.locale = "ja"
	f.get_csv_line()
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() >= 3 and row[0].begins_with("binoculars_"):
			en.add_message(StringName(row[0]), row[1])
			ja.add_message(StringName(row[0]), row[2])
	TranslationServer.add_translation(en)
	TranslationServer.add_translation(ja)


func _kmats() -> void:
	hm["leaves"] = pbr2("m_k_leaves", PH + "forest_leaves_02/", "forest_leaves_02", 0.42, Color(0.55, 0.52, 0.46))
	hm["path"] = pbr2("m_k_path", PH + "forest_ground_04/", "forest_ground_04", 0.5, Color(0.6, 0.56, 0.5))
	hm["rock"] = pbr2("m_k_rock", PH + "mossy_rock/", "mossy_rock", 0.5, Color(0.6, 0.62, 0.58))
	hm["stone"] = pbr2("m_k_stone", PH + "granite_tile_02/", "granite_tile_02", 0.6, Color(0.55, 0.56, 0.54))
	hm["road"] = pbr2("m_k_road", PH + "asphalt_02/", "asphalt_02", 0.3, Color(0.55, 0.55, 0.55))
	hm["wood"] = pbr2("m_k_wood", PH + "japanese_wooden_wall/", "japanese_wooden_wall", 0.6, Color(0.5, 0.42, 0.36))
	hm["planks"] = pbr2("m_k_planks", PH + "hinoki_planks/", "hinoki_planks", 0.8, Color(0.62, 0.55, 0.46))
	hm["roof"] = pbr2("m_k_roof", PH + "old_wood_floor/", "old_wood_floor", 0.5, Color(0.28, 0.25, 0.23))
	hm["stucco"] = pbr2("m_k_stucco", PH + "white_stucco_02/", "white_stucco_02", 0.6, Color(0.6, 0.58, 0.54))
	hm["cave"] = pbr2("m_k_cave", PH + "mossy_rock/", "mossy_rock", 0.45, Color(0.42, 0.43, 0.4))
	hm["string"] = flat2("m_k_string", Color(0.3, 0.26, 0.2), 0.95)
	# the kept tag: paper with a faint glow of its own, so it can be found in the black
	var kt := StandardMaterial3D.new()
	kt.albedo_color = Color(0.8, 0.78, 0.7)
	kt.emission_enabled = true
	kt.emission = Color(0.85, 0.82, 0.72)
	kt.emission_energy_multiplier = 0.22
	kt.roughness = 0.95
	hm["kept"] = mat2("m_k_kept_tag", kt)
	var w := StandardMaterial3D.new()
	w.albedo_color = Color(0.13, 0.16, 0.18)
	w.roughness = 0.22
	w.metallic = 0.3
	hm["water"] = mat2("m_k_water", w)
	mats["paper"] = flat2("m_k_paper", Color(0.78, 0.76, 0.68), 0.95)
	var aged := flat2("m_k_paper_old", Color(0.62, 0.55, 0.4), 0.95)
	hm["paper_old"] = aged
	# the charms: white paper with a little glow, so the binoculars pick them out far away
	var ch := StandardMaterial3D.new()
	ch.albedo_color = Color(0.86, 0.84, 0.78)
	ch.emission_enabled = true
	ch.emission = Color(0.9, 0.85, 0.75)
	ch.emission_energy_multiplier = 0.12
	ch.roughness = 0.9
	hm["charm"] = mat2("m_k_charm", ch)
	var rb := StandardMaterial3D.new()
	rb.albedo_color = Color(0.62, 0.05, 0.04)
	rb.emission_enabled = true
	rb.emission = Color(0.8, 0.05, 0.03)
	rb.emission_energy_multiplier = 0.18
	rb.roughness = 0.8
	hm["ribbon"] = mat2("m_k_ribbon", rb)


# ------------------------------------------------------------------------------------------------ layout
# Plan (metres; x east, z south; up the mountain = north = -z):
#   road end and bus stop z -2..22 | lower path to the first junction (3, -62) | west: dead end at (-20, -92)
#   | on: to (3, -96), the fallen tree north of it | detour east to the stream, the log bridge at x 18
#   (z -117..-124), a dead end west along the south bank | the camp (4, -154), a loop off its north-west
#   | the grove x -4..24, z -212..-172 (open; only the charms show the line) | the keeper's hut west of
#   (10, -222) | the shrine steps (z -245..-253) and platform (x -9..9, z -275..-253, 1.6 m up)
#   | the way down east (opens after the prayer): (14, -262) .. (34, -160).
func _layout() -> void:
	var P := func(pts: Array, hw: float, strip: bool = true) -> void:
		var a := PackedVector2Array()
		for p: Vector2 in pts:
			a.append(p)
		paths.append([a, hw, strip])
	P.call([Vector2(0, -1), Vector2(0, -16), Vector2(-5, -32), Vector2(-4, -48), Vector2(3, -62)], 1.5)  # lower
	P.call([Vector2(3, -62), Vector2(-8, -72), Vector2(-16, -84), Vector2(-20, -92)], 1.3)  # dead end 1
	P.call([Vector2(3, -62), Vector2(8, -80), Vector2(3, -96)], 1.5)  # mid
	P.call([Vector2(3, -96), Vector2(2, -105)], 1.5)  # up to the fallen tree
	P.call([Vector2(3, -96), Vector2(12, -102), Vector2(18, -112), Vector2(18, -116.2)], 1.4)  # detour
	P.call([Vector2(18, -113.5), Vector2(6, -114.2), Vector2(-8, -114.5)], 1.3)  # south bank (dead end)
	P.call([Vector2(18, -124.8), Vector2(18, -129), Vector2(14, -134), Vector2(5, -143)], 1.4)  # north bank
	P.call([Vector2(5, -143), Vector2(2, -131), Vector2(2, -126)], 1.3)  # the old path to the broken bridge
	circles.append([Vector2(4, -154), 8.5])  # the camp
	P.call([Vector2(-1, -161), Vector2(-10, -176), Vector2(-22, -174), Vector2(-24, -160), Vector2(-4, -154)], 1.3)  # the loop
	P.call([Vector2(8, -161), Vector2(12, -172)], 1.5)  # to the grove
	rects.append(Rect2(-4, -212, 28, 40))  # the grove
	grove_line = PackedVector2Array([Vector2(12, -172), Vector2(18, -182), Vector2(6, -192), Vector2(15, -202), Vector2(10, -212)])
	P.call([Vector2(10, -211), Vector2(10, -222), Vector2(5, -236), Vector2(0, -244.5)], 1.5)  # upper path
	P.call([Vector2(10, -222), Vector2(-2, -226), Vector2(-10, -229)], 1.3)  # to the hut
	rects.append(Rect2(-2, -253, 4, 9))  # the shrine steps
	rects.append(Rect2(-9, -275, 18, 22))  # the platform
	rects.append(Rect2(9, -264, 5, 4))  # the east steps (closed until the prayer: a body in the way)
	P.call([Vector2(14, -262), Vector2(26, -252), Vector2(34, -232), Vector2(36, -205), Vector2(35, -180), Vector2(34, -158)], 1.6)  # the way down
	rects.append(Rect2(-3.5, -2, 11, 24))  # road end and bus stop
	# round the keeper's house to his storehouse; the storehouse; the womb path behind it
	P.call([Vector2(-8, -228.5), Vector2(-10.5, -233), Vector2(-13, -238.6)], 1.3)
	rects.append(Rect2(BN_KX0, BN_KZ0, BN_KX1 - BN_KX0, BN_KZ1 - BN_KZ0))
	for r: Rect2 in BN_CAVE:
		rects.append(r)
	# room to stand at each lantern, note and board by the path (no tree or forest edge right up against them)
	for e: Array in BN_KEEP_OPEN:
		circles.append(e)
	closed.append(Rect2(-40, STREAM_Z0, 90, STREAM_Z1 - STREAM_Z0))  # the stream (the bridge is opened below)
	closed.append(Rect2(-1, -108.5, 6, 3))  # the fallen tree


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _path_dist(p: Vector2) -> float:
	var best := 1e9
	for e: Array in paths:
		var pts: PackedVector2Array = e[0]
		for i in pts.size() - 1:
			best = minf(best, _seg_dist(p, pts[i], pts[i + 1]) - float(e[1]))
	return best


func _open_at(p: Vector2) -> bool:
	for r: Rect2 in closed:
		if r.has_point(p):
			# the log bridge: a narrow way over the stream
			return absf(p.x - 18.0) < 0.6 and p.y > STREAM_Z0 - 0.5 and p.y < STREAM_Z1 + 0.5 and r.size.x > 50
	for r: Rect2 in rects:
		if r.has_point(p):
			return true
	for c: Array in circles:
		if p.distance_to(c[0]) < float(c[1]):
			return true
	return _path_dist(p) < 0.3


func _grid() -> void:
	gw = GX1 - GX0
	gh = GZ1 - GZ0
	walk.resize(gw * gh)
	for j in gh:
		for i in gw:
			walk[j * gw + i] = 1 if _open_at(Vector2(GX0 + i + 0.5, GZ0 + j + 0.5)) else 0
	# distance (in cells, chessboard) from every closed cell to the nearest open one
	near_d.resize(gw * gh)
	var q: Array[int] = []
	for k in gw * gh:
		near_d[k] = 0 if walk[k] == 1 else 9999
		if walk[k] == 1:
			q.append(k)
	var head := 0
	while head < q.size():
		var k := q[head]
		head += 1
		var i := k % gw
		var j := k / gw
		for dj in [-1, 0, 1]:
			for di in [-1, 0, 1]:
				var ni: int = i + di
				var nj: int = j + dj
				if ni < 0 or nj < 0 or ni >= gw or nj >= gh:
					continue
				var nk := nj * gw + ni
				if near_d[nk] > near_d[k] + 1:
					near_d[nk] = near_d[k] + 1
					q.append(nk)


func _cell_d(p: Vector2) -> int:
	var i := int(floor(p.x - GX0))
	var j := int(floor(p.y - GZ0))
	if i < 0 or j < 0 or i >= gw or j >= gh:
		return 9999
	return near_d[j * gw + i]


# ------------------------------------------------------------------------------------------------ shell

func _ground() -> void:
	var s := node3d(lvl, "Shell")
	slab(s, "GroundSouth", Vector3(GX0, -0.1, STREAM_Z1), Vector3(GX1, 0.0, GZ1), hm["leaves"])
	slab(s, "GroundNorth", Vector3(GX0, -0.1, GZ0), Vector3(GX1, 0.0, STREAM_Z0), hm["leaves"])
	# the stream: a bed, two rock banks, dark water
	slab(s, "StreamBed", Vector3(GX0, STREAM_BED - 0.1, STREAM_Z0), Vector3(GX1, STREAM_BED, STREAM_Z1), hm["rock"])
	slab(s, "BankS", Vector3(GX0, STREAM_BED, STREAM_Z1 - 0.15), Vector3(GX1, -0.004, STREAM_Z1), hm["rock"], false)
	slab(s, "BankN", Vector3(GX0, STREAM_BED, STREAM_Z0), Vector3(GX1, -0.004, STREAM_Z0 + 0.15), hm["rock"], false)
	slab(s, "Water", Vector3(GX0, WATER_Y - 0.02, STREAM_Z0 + 0.15), Vector3(GX1, WATER_Y, STREAM_Z1 - 0.15), hm["water"], false)
	# the road end
	slab(s, "Road", Vector3(-3.0, 0.0, -1.0), Vector3(3.0, 0.03, 24.0), hm["road"], false)
	var rb := box_body(s, "RoadCol", Vector3(0, -0.05, 11.5), Vector3(6.0, 0.16, 25.0), L_WALL)
	rb.set_meta(&"surface", "concrete")
	# worn earth along the paths (alternating heights where strips overlap: no flicker)
	var strips := node3d(s, "PathStrips")
	var n := 0
	for e: Array in paths:
		if not bool(e[2]):
			continue
		var pts: PackedVector2Array = e[0]
		var hw: float = e[1]
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			# not over the stream
			if (a.y < STREAM_Z1 and a.y > STREAM_Z0) or (b.y < STREAM_Z1 and b.y > STREAM_Z0):
				continue
			if (a.y > STREAM_Z1) != (b.y > STREAM_Z1) or (a.y < STREAM_Z0) != (b.y < STREAM_Z0):
				continue
			_strip(strips, "Strip%d" % n, a, b, hw * 1.7, 0.006 + 0.004 * (n % 3), hm["path"])
			n += 1
	# the bridge approaches
	_strip(strips, "BridgeS", Vector2(18, -112), Vector2(18, -117.1), 2.2, 0.009, hm["path"])
	_strip(strips, "BridgeN", Vector2(18, -123.9), Vector2(18, -129), 2.2, 0.009, hm["path"])


## A flat strip of ground from a to b (a rotated thin box, top at y).
func _strip(parent: Node3D, nm: String, a: Vector2, b: Vector2, w: float, y: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var len := a.distance_to(b) + w * 0.6
	bm.size = Vector3(w, 0.01, len)
	mi.mesh = bm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid := (a + b) * 0.5
	mi.position = Vector3(mid.x, y - 0.005, mid.y)
	mi.rotation.y = atan2(b.x - a.x, b.y - a.y)
	add(parent, mi, nm)


## A box at any angle (shell): pitch x, yaw y, roll z in degrees. Optional collision of the same box.
func rbox(parent: Node3D, nm: String, centre: Vector3, size: Vector3, rot: Vector3, m: Material, collide: bool = true) -> MeshInstance3D:
	var mi: MeshInstance3D = null
	if m != null:
		mi = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = m
		mi.position = centre
		mi.rotation_degrees = rot
		add(parent, mi, nm)
	if collide:
		var b := StaticBody3D.new()
		b.collision_layer = L_WALL
		b.collision_mask = 0
		b.position = centre
		b.rotation_degrees = rot
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.name = "Shape"
		b.add_child(cs)
		add(parent, b, nm + "_Col")
	return mi


## An invisible slope to walk up steps: from `lo` (bottom, top surface point) to `hi`, `w` wide.
func ramp(parent: Node3D, nm: String, lo: Vector3, hi: Vector3, w: float) -> void:
	var d := hi - lo
	var run := Vector2(d.x, d.z).length()
	var pitch := atan2(d.y, run)
	var yaw := atan2(d.x, d.z)
	var th := 0.3
	var basis := Basis.from_euler(Vector3(-pitch, yaw, 0))
	var centre := (lo + hi) * 0.5 - basis.y * th * 0.5
	var b := StaticBody3D.new()
	b.collision_layer = L_WALL
	b.collision_mask = 0
	b.transform = Transform3D(basis, centre)
	b.set_meta(&"surface", "concrete")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, th, Vector2(run, d.y).length() + 0.2)
	cs.shape = bs
	cs.name = "Shape"
	b.add_child(cs)
	add(parent, b, nm)


## Invisible walls: every run of closed cells in each grid row is one box.
func _walls() -> void:
	var w := node3d(lvl, "Walls")
	var n := 0
	for j in gh:
		var i := 0
		while i < gw:
			if walk[j * gw + i] == 1 or near_d[j * gw + i] > 3:
				i += 1
				continue
			var i0 := i
			while i < gw and walk[j * gw + i] == 0 and near_d[j * gw + i] <= 3:
				i += 1
			var x0 := GX0 + i0
			var x1 := GX0 + i
			# the forest's edge: it stops him, but not his hand (layer 2 only: the use ray goes through to a
			# lantern or a note standing right by the edge of the path)
			box_body(w, "W%d" % n, Vector3((x0 + x1) * 0.5, 2.5, GZ0 + j + 0.5), Vector3(x1 - x0, 7.0, 1.0), 2)
			n += 1
	# the bridge: a narrow walk on the log, walls either side of it
	box_body(w, "BridgeWallW", Vector3(17.55, 1.5, -120.5), Vector3(0.1, 5.0, 8.4), L_WALL)
	box_body(w, "BridgeWallE", Vector3(18.45, 1.5, -120.5), Vector3(0.1, 5.0, 8.4), L_WALL)
	print("walls: ", n)


# ------------------------------------------------------------------------------------------------ places

func _trailhead() -> void:
	var p := node3d(props, "Trailhead")
	# the utility pole at the road end, its lamp the last light; the notices pinned to it
	var pole := _fit_parts(p, PH + "modular_electricity_poles/modular_electricity_poles.gltf", "Pole", Vector3(-3.6, 0.0, 0.4), 8.5, 90.0, 1, "preset_03_*")
	# the trunk itself (measured: middle (-3.6, 0.114), 0.194 thick); the notes sit on its face
	box_body(p, "Pole_Body", Vector3(-3.6, 2.0, 0.114), Vector3(0.22, 4.0, 0.22), L_WALL)
	var pr := 0.097
	var px := -3.6
	var pz := 0.114
	var lamp := fit(p, PH + "security_light/security_light.gltf", "PoleLamp", Vector3(px + pr + 0.02, 4.2, pz), 0.5, 90.0, -1)
	events["pole_lamp_model"] = lamp
	var face := Vector3(px + pr + 0.004, 0, pz)
	note(p, "Note_trail", face + Vector3(0, 2.05, 0), 90.0, Vector2(0.3, 0.2), &"binoculars_sign_trail", 56, 0.0)
	note(p, "Note_warning", face + Vector3(0, 1.55, 0), 90.0, Vector2(0.32, 0.42), &"binoculars_lore_warning_body", 40, -2.0)
	var poster := note(p, "Note_poster", face + Vector3(0, 1.0, 0.0), 90.0, Vector2(0.3, 0.4), &"binoculars_poster_ja", 44, 3.0)
	events["poster_label"] = poster  # turned into the lore page (lore_papers): its text changes in the true run
	_lore_use("warning", face + Vector3(0.05, 1.55, 0), Vector3(0.12, 0.45, 0.36))
	_lore_use("poster", face + Vector3(0.05, 1.0, 0), Vector3(0.12, 0.42, 0.34))
	# the bus stop: a few old chairs left by the road, as country bus stops have
	var c1 := standing(p, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "BusChair1", Vector3(5.2, 0, 8.6), 0.8, -90.0, 1)
	bn_bag(p, c1)
	# the chairs stop him but not his hand: the bag on the seat is used through the chair's box
	(p.get_node("BusChair1_Body") as StaticBody3D).collision_layer = 2
	standing(p, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "BusChair2", Vector3(5.3, 0, 9.5), 0.8, -96.0, 1)
	(p.get_node("BusChair2_Body") as StaticBody3D).collision_layer = 2
	var bench := standing(p, PH + "painted_wooden_chair_01/painted_wooden_chair_01.gltf", "BusChair3", Vector3(5.3, 0, 10.6), 0.9, -80.0, 1)
	# where the omamori will be lying at the very end (hidden until then): on the seat
	var bt := aabb_of(bench)
	var seat_y := bt.position.y + bt.size.y * BN_SEAT_K
	var bin := fit(p, BN_OMAMORI, "BenchBinoculars", Vector3(bt.get_center().x, seat_y, bt.get_center().z), 0.12, 40.0, -1)
	events["bench_binoculars"] = bin
	# the tag on the cord (shown at the end: the omamori came down the mountain already kept)
	var btg := bn_tag(p, "BenchTag", bin.global_position + Vector3(0.06, 0.03, 0.05), -90.0, 0.03, &"", 1, null, Vector2(0.05, 0.09))
	btg.rotation_degrees = Vector3(-90, -90.0, 0)
	btg.position = Vector3(bin.global_position.x + 0.1, seat_y + 0.002, bin.global_position.z + 0.04)
	(p.get_node("BenchTag_String") as Node3D).visible = false
	events["bench_tag"] = btg
	# the true ending: he puts them down on the chair again
	# (one use box on the seat for both: taking it, and at the true end putting it down again)
	var tu := use_body(it_root, "BenchUse", Vector3(bt.get_center().x, bt.position.y + 0.5, bt.get_center().z), Vector3(0.62, 0.52, 0.62))
	(p.get_node("BusChair3_Body") as StaticBody3D).collision_layer = 2  # it stops him, not his hand
	interact(tu, "Put", {"prompt_key": &"binoculars_prompt_put", "mode": 1, "hold_time": 2.0, "emit_event": &"bn_put",
		"require_flags": PackedStringArray(["bn_true_put_ok"]), "forbid_flags": PackedStringArray(["bn_true_put"]),
		"set_flags": PackedStringArray(["bn_true_put"]), "use_sound": sfx(KN + "rpg_audio/Audio/cloth3.ogg")})
	interact(tu, "Take", {"prompt_key": &"binoculars_prompt_bench", "emit_event": &"bino_bench", "require_flags": PackedStringArray(["bino_at_bus"]),
		"use_sound": sfx(KN + "rpg_audio/Audio/cloth2.ogg")})
	# a few things at the road side
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "Bin", Vector3(5.6, 0, 12.4), 0.65, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	_fit_parts(p, SHRUB, "RoadShrub1", Vector3(-4.6, 0.0, 6.0), 1.6, 0.0, 1, "shrub_02_a")
	_fit_parts(p, SHRUB, "RoadShrub2", Vector3(7.8, 0.0, 4.0), 1.4, 80.0, 1, "shrub_02_c")
	_marker(markers, "Start", Vector3(0.6, 0, 4.5), 0.0)
	_marker(cps, "Start", Vector3(0.6, 0, 4.5), 0.0)
	_marker(markers, "Shot_Trailhead", Vector3(1.5, 0, 6.5), 20.0)
	_marker(markers, "Shot_Pole", Vector3(-1.6, 0, 1.2), 75.0)
	_marker(markers, "Shot_BusStop", Vector3(2.2, 0, 9.5), -90.0)
	_marker(markers, "BusArrive", Vector3(1.0, 0, 2.0), 180.0)


## A lore interactable box (reading opens JHLoreReader entry `id`).
## Lore ids get the prefix "bn_" (lore flags are shared by every level: "lore_bn_diary" cannot clash); the
## kept tag keeps its shared id "binoculars_kept".
func _lore_use(id: String, at: Vector3, size: Vector3, recording: bool = false, cfg: Dictionary = {}) -> StaticBody3D:
	var lid := id if id.begins_with("binoculars_") else "bn_" + id
	var u := use_body(it_root, "Lore_" + id, at, size)
	var c := {"prompt_key": &"binoculars_prompt_listen" if recording else &"binoculars_prompt_read", "emit_event": StringName("lore:" + lid),
		"use_sound": sfx(KN + ("interface_sounds/Audio/switch_003.ogg" if recording else "rpg_audio/Audio/bookFlip2.ogg"))}
	c.merge(cfg, true)
	interact(u, "Read", c)
	return u


## A sheet lying flat on something (top surface at `at`), turned `yaw`.
func flat_note(parent: Node3D, nm: String, at: Vector3, yaw: float, size: Vector2, key: StringName, px: int, m: Material = null) -> Node3D:
	var paper := note(parent, nm, at, 0.0, size, key, px, 0.0)
	paper.rotation_degrees = Vector3(-90, yaw, 0)
	paper.position = at + Vector3(0, 0.003, 0)
	if m != null:
		(paper as MeshInstance3D).material_override = m
	return paper


func _lower_path() -> void:
	var p := node3d(props, "Lower")
	# Kaito's notebook page on a stump by the path, before the first junction
	var st := standing(p, STUMP, "NoteStump", Vector3(-6.4, 0, -44.0), 1.0, 30.0, -1)
	var top := aabb_of(st).end.y
	flat_note(p, "Note_notebook1", Vector3(-6.4, top - 0.02, -44.0), 70.0, Vector2(0.15, 0.21), &"binoculars_lore_notebook1_body", 30)
	_lore_use("notebook1", Vector3(-6.4, top + 0.05, -44.0), Vector3(0.4, 0.2, 0.4))
	# the dead end west: a log, a bucket, and the note of someone who came before
	var log := standing(p, TRUNK2, "DeadEndLog", Vector3(-20.6, 0, -93.6), 3.6, 30.0, -1)
	print("dead end log ", aabb_of(log))
	# his note on a stump by the log (the log's top is round and knotted: a page would not lie flat on it)
	var hs := standing(p, STUMP, "HikerStump", Vector3(BN_HIKER_AT.x, 0, BN_HIKER_AT.y), 0.9, 200.0, -1)
	var ht := aabb_of(hs).end.y
	flat_note(p, "Note_hiker", Vector3(BN_HIKER_AT.x, ht - 0.02, BN_HIKER_AT.y), 20.0, Vector2(0.17, 0.22), &"binoculars_lore_hiker_body", 30, hm["paper_old"])
	_lore_use("hiker", Vector3(BN_HIKER_AT.x, ht + 0.05, BN_HIKER_AT.y), Vector3(0.45, 0.25, 0.45))
	standing(p, PH + "wooden_bucket_01/wooden_bucket_01.gltf", "DeadEndBucket", Vector3(-18.6, 0, -92.4), 0.42, 40.0, 1)
	fit(p, BRANCHES, "DeadEndBranches", Vector3(-19.4, 0.0, -90.6), 1.2, 10.0)
	# the girl's ribbon, tied low on a trunk at the dead end (placed with the charms)
	# the fallen tree across the old path
	var ft := standing(p, TRUNK2, "FallenTree", Vector3(2.2, 0, -107.4), 6.5, 80.0, -1)
	ft.rotation_degrees.z = 4.0
	fit(p, ROOTS, "FallenRoots", Vector3(-1.8, 0.0, -108.4), 2.6, 100.0)
	fit(p, BRANCHES, "FallenBranches1", Vector3(3.8, 0.0, -106.2), 1.4, 0.0)
	fit(p, BRANCHES, "FallenBranches2", Vector3(0.6, 0.0, -105.8), 1.2, 140.0)
	_marker(markers, "Shot_Lower", Vector3(-1.0, 0, -20.0), 20.0)
	_marker(markers, "Shot_J1", Vector3(1.0, 0, -56.0), 10.0)
	_marker(markers, "Shot_DeadEnd", Vector3(-17.0, 0, -87.0), 30.0)
	_marker(markers, "Shot_Fallen", Vector3(3.0, 0, -98.0), 0.0)


func _stream() -> void:
	var p := node3d(props, "Stream")
	# the log bridge at x 18
	var lg := fit(p, TRUNK, "BridgeLog", Vector3(18.0, 0.0, -120.5), 8.6, 90.0, -1)
	var b := aabb_of(lg)
	lg.global_position.y += -0.03 - b.end.y  # its top just at the ground
	var walk_box := box_body(p, "BridgeWalk", Vector3(18.0, -0.15, -120.5), Vector3(0.8, 0.3, 8.6), L_WALL)
	walk_box.set_meta(&"surface", "wood")
	# rocks along both banks, in the water and on the bed
	var rocks := [["rock_moss_set_01_rock01", Vector3(14.5, -0.5, -118.0)], ["rock_moss_set_01_rock03", Vector3(21.5, -0.5, -123.0)],
		["rock_moss_set_02_rock08", Vector3(9.0, -0.5, -121.5)], ["rock_moss_set_01_rock05", Vector3(26.0, -0.5, -118.6)],
		["rock_moss_set_02_rock11", Vector3(3.0, -0.5, -123.2)], ["rock_moss_set_02_rock10", Vector3(-4.0, -0.5, -118.2)],
		["rock_moss_set_01_rock02", Vector3(31.0, -0.5, -122.4)], ["rock_moss_set_02_rock13", Vector3(-12.0, -0.5, -121.0)]]
	for i in rocks.size():
		var e: Array = rocks[i]
		var path := ROCKS1 if String(e[0]).begins_with("rock_moss_set_01") else ROCKS2
		_fit_parts(p, path, "StreamRock%d" % i, e[1], 1.6, rng.randf_range(0, 360), -1, e[0])
	# the broken old bridge: two posts' worth of rocks where the old path met the water
	fit(p, BOULDER, "OldBridgeRock1", Vector3(0.6, 0.0, -125.6), 1.1, 20.0)
	fit(p, BOULDER, "OldBridgeRock2", Vector3(3.6, 0.0, -125.4), 0.9, 140.0)
	# the first recording, on a stump on the far bank
	var st := standing(p, STUMP, "TapeStump", Vector3(20.6, 0, -128.2), 0.9, 10.0, -1)
	var top := aabb_of(st).end.y
	fit(p, CASSETTE, "Tape1", Vector3(20.6, top - 0.01, -128.2), 0.17, 200.0)
	_lore_use("rec1", Vector3(20.6, top + 0.07, -128.2), Vector3(0.35, 0.2, 0.35), true)
	# the south bank dead end: a torn charm on a rock, the water close by
	fit(p, BOULDER, "BankRock", Vector3(-8.8, 0.0, -115.6), 1.3, 60.0)
	_marker(markers, "Shot_Bridge", Vector3(18.0, 0, -112.0), 0.0)
	_marker(markers, "Shot_Bank", Vector3(-3.0, 0, -114.4), 90.0)
	_marker(markers, "Shot_Stream", Vector3(2.0, 0, -127.0), 160.0)


func _camp() -> void:
	var p := node3d(props, "Camp")
	var c := Vector3(4, 0, -154)
	# a cold fire ring of stones with dead branches in it
	for i in 7:
		var a := TAU * i / 7.0
		_fit_parts(p, ROCKS2, "FireStone%d" % i, c + Vector3(cos(a) * 0.75, 0.0, sin(a) * 0.75), 0.35, rng.randf_range(0, 360), -1,
			["rock_moss_set_02_rock08", "rock_moss_set_02_rock09", "rock_moss_set_02_rock12", "rock_moss_set_02_rock13"][i % 4])
	fit(p, BRANCHES, "FireWood", c + Vector3(0, 0.0, 0), 0.9, 30.0)
	box_body(p, "FireCol", c + Vector3(0, 0.3, 0), Vector3(1.8, 0.6, 1.8), L_WALL)
	# crates and a barrel: someone camped here long ago
	var cr1 := standing(p, PH + "wooden_crate_01/wooden_crate_01.gltf", "Crate1", c + Vector3(-3.6, 0, -2.2), 0.82, 70.0, -1)
	var cr2 := standing(p, PH + "wooden_crate_01/wooden_crate_01.gltf", "Crate2", c + Vector3(-3.4, 0, -0.9), 0.82, 95.0, -1)
	standing(p, PH + "barrel_03/barrel_03.gltf", "Barrel", c + Vector3(-4.6, 0, 1.0), 0.9, 0.0, 1)
	var t1 := aabb_of(cr1).end.y
	var t2 := aabb_of(cr2).end.y
	var lamp := fit(p, PH + "vintage_oil_lamp/vintage_oil_lamp.gltf", "OldLamp", c + Vector3(-3.4, t2, -0.9), 0.34, 0.0, 1)
	events["camp_lamp"] = lamp
	var ll := omni2(p, "OldLampLight", c + Vector3(-3.4, t2 + 0.22, -0.9), Color(1.0, 0.6, 0.3), 0.0, 5.0)
	events["camp_lamp_light"] = ll
	fit(p, PH + "plastic_thermos/plastic_thermos.gltf", "Thermos", c + Vector3(-3.75, t1, -2.1), 0.3, 20.0, 1)
	var hat := fit(p, PH + "fishermans_hat/fishermans_hat.gltf", "Hat", c + Vector3(2.6, 0.0, 2.2), 0.33, 40.0)
	events["camp_hat"] = hat
	flat_note(p, "Note_notebook2", c + Vector3(-3.5, t1 + 0.002, -2.45), 100.0, Vector2(0.15, 0.21), &"binoculars_lore_notebook2_body", 30, hm["paper_old"])
	_lore_use("notebook2", c + Vector3(-3.5, t1 + 0.05, -2.4), Vector3(0.35, 0.2, 0.35))
	# the second recording on a stump by the fire
	var st := standing(p, STUMP, "TapeStump", c + Vector3(2.2, 0, -1.6), 0.95, 60.0, -1)
	var top := aabb_of(st).end.y
	fit(p, CASSETTE, "Tape2", c + Vector3(2.2, top - 0.01, -1.6), 0.17, 120.0)
	_lore_use("rec2", c + Vector3(2.2, top + 0.07, -1.6), Vector3(0.35, 0.2, 0.35), true)
	# what is waiting when he comes back round the loop: a note that was not there before (hidden)
	var back := flat_note(p, "Note_back", c + Vector3(2.2, top + 0.002, -1.3), 160.0, Vector2(0.1, 0.14), &"binoculars_camp_back_ja", 36)
	back.visible = false
	events["camp_back_note"] = back
	standing(p, PH + "wooden_bucket_01/wooden_bucket_01.gltf", "Bucket", c + Vector3(5.2, 0, 1.6), 0.42, 0.0, 1)
	_fit_parts(p, ROCKS1, "CampRock", c + Vector3(6.6, 0.0, -4.0), 2.0, 30.0, -1, "rock_moss_set_01_rock02")
	fit(p, ROOTS, "CampRoots", c + Vector3(-7.4, 0.0, 4.6), 3.0, 60.0)
	_marker(markers, "Shot_Camp", c + Vector3(1.0, 0, 6.5), 10.0)
	_marker(markers, "Shot_Loop", Vector3(-20.0, 0, -168.0), 0.0)


func _grove() -> void:
	_marker(markers, "Shot_Grove", Vector3(12.0, 0, -174.0), -30.0)
	_marker(markers, "Shot_GroveMid", Vector3(8.0, 0, -192.0), 0.0)


func _upper_and_hut() -> void:
	var p := node3d(props, "Hut")
	# the shrine keeper's hut, long empty, west of the junction
	var hut := _fit_parts(p, SF + "psx_japanese_house/scene.gltf", "Hut", Vector3(-17.5, 0.0, -229.0), 9.0, 90.0, -1, "PSX Japanese House_Material_008_0")
	var hb := aabb_of(hut)
	box_body(p, "Hut_Body", hb.get_center(), hb.size, L_WALL)
	events["hut"] = hut
	# the diary page left on the crate by the door side (east), a stone keeping it down
	var wall_x := hb.end.x + 0.004
	var crate := standing(p, PH + "wooden_crate_01/wooden_crate_01.gltf", "HutCrate", Vector3(wall_x + 0.5, 0, -226.2), 0.8, 0.0, -1)
	var ct := aabb_of(crate)
	flat_note(p, "Note_diary", Vector3(ct.get_center().x, ct.end.y, ct.get_center().z), 100.0, Vector2(0.24, 0.32), &"binoculars_lore_diary_body", 34, hm["paper_old"])
	_lore_use("diary", Vector3(ct.get_center().x, ct.end.y + 0.08, ct.get_center().z), Vector3(0.4, 0.2, 0.45))
	standing(p, PH + "wooden_bucket_01/wooden_bucket_01.gltf", "HutBucket", Vector3(wall_x + 0.4, 0, -230.6), 0.42, 0.0, 1)
	_marker(markers, "Shot_Hut", Vector3(-6.0, 0, -228.0), 95.0)
	_marker(markers, "Shot_Upper", Vector3(10.0, 0, -214.0), 0.0)


func _shrine() -> void:
	var s := node3d(lvl, "Shrine")
	# the stone steps (z -245 .. -253) and the platform
	# (the steps themselves are the village pack's stone stair: bn_stair; here only what you walk on)
	ramp(s, "StepsRamp", Vector3(0, 0.0, -247.0), Vector3(0, PLAT_Y, -253.0), 4.0)
	box_body(s, "StepsSideW", Vector3(-2.15, PLAT_Y * 0.5 + 0.8, -250.0), Vector3(0.3, PLAT_Y + 1.6, 6.2), L_WALL)
	box_body(s, "StepsSideE", Vector3(2.15, PLAT_Y * 0.5 + 0.8, -250.0), Vector3(0.3, PLAT_Y + 1.6, 6.2), L_WALL)
	(s.get_node("StepsRamp") as StaticBody3D).set_meta(&"surface", "stone")
	slab(s, "Platform", Vector3(-9.0, 0.0, -275.0), Vector3(9.0, PLAT_Y - 0.02, -253.0), hm["rock"])
	slab(s, "Paving", Vector3(-9.0, PLAT_Y - 0.02, -275.0), Vector3(9.0, PLAT_Y, -253.0), hm["stone"], false)
	(s.get_node("Platform_Col") as StaticBody3D).set_meta(&"surface", "stone")
	# the east steps down (the way out at the end)
	for i in 5:
		var x0 := 9.0 + i * 1.0
		slab(s, "EStep%d" % i, Vector3(x0, 0.0, -264.0), Vector3(x0 + 1.0, PLAT_Y - (i + 1) * PLAT_Y / 6.0, -260.0), hm["rock"], false)
	ramp(s, "EastRamp", Vector3(9.0, PLAT_Y, -262.0), Vector3(14.4, 0.0, -262.0), 4.0)
	(s.get_node("EastRamp") as StaticBody3D).set_meta(&"surface", "stone")
	# branches piled across the east steps, and a wall that keeps them shut until the prayer
	var block := node3d(s, "EastBlock")
	fit(block, BRANCHES, "Branches1", Vector3(10.2, 1.33 * PLAT_Y / 1.6, -262.6), 1.6, 20.0)
	fit(block, BRANCHES, "Branches2", Vector3(10.6, 1.07 * PLAT_Y / 1.6, -261.2), 1.4, 120.0)
	fit(block, ROOTS, "BlockRoots", Vector3(11.8, 0.53 * PLAT_Y / 1.6, -262.0), 2.0, 90.0)
	box_body(block, "BlockWall", Vector3(10.4, PLAT_Y + 0.9, -262.0), Vector3(0.6, 5.0, 4.2), L_WALL)
	events["east_block"] = block
	# the shrine itself: a plain shell of old boards (no shrine model yet), roof of two slopes
	var x0 := -3.0
	var x1 := 3.0
	var z0 := -273.0
	var z1 := -266.0
	var y0 := PLAT_Y
	var hgt := 2.4
	slab(s, "ShrineBase", Vector3(x0 - 0.3, y0, z0 - 0.3), Vector3(x1 + 0.3, y0 + 0.35, z1 + 0.3), hm["rock"])
	var yb := y0 + 0.35
	slab(s, "ShrineBack", Vector3(x0, yb, z0), Vector3(x1, yb + hgt, z0 + 0.15), hm["wood"])
	slab(s, "ShrineW", Vector3(x0, yb, z0), Vector3(x0 + 0.15, yb + hgt, z1), hm["wood"])
	slab(s, "ShrineE", Vector3(x1 - 0.15, yb, z0), Vector3(x1, yb + hgt, z1), hm["wood"])
	slab(s, "ShrineFrontL", Vector3(x0, yb, z1 - 0.15), Vector3(-1.1, yb + hgt, z1), hm["wood"])
	slab(s, "ShrineFrontR", Vector3(1.1, yb, z1 - 0.15), Vector3(x1, yb + hgt, z1), hm["wood"])
	slab(s, "ShrineFrontTop", Vector3(-1.1, yb + 1.95, z1 - 0.15), Vector3(1.1, yb + hgt, z1), hm["wood"])
	# the doors, shut: a darker board set back in the opening
	slab(s, "ShrineDoors", Vector3(-1.1, yb, z1 - 0.12), Vector3(1.1, yb + 1.95, z1 - 0.08), hm["roof"])
	# roof: two slopes meeting over the middle, overhanging
	var ridge_y := yb + hgt + 1.1
	var half_w := (x1 - x0) * 0.5 + 0.8
	var ang := rad_to_deg(atan2(1.1, half_w))
	var slope_len := Vector2(half_w, 1.1).length() + 0.1
	rbox(s, "RoofW", Vector3(-half_w * 0.5, ridge_y - 0.55 + 0.04, (z0 + z1) * 0.5), Vector3(slope_len, 0.12, (z1 - z0) + 1.6), Vector3(0, 0, ang), hm["roof"], false)
	rbox(s, "RoofE", Vector3(half_w * 0.5, ridge_y - 0.55 + 0.1, (z0 + z1) * 0.5), Vector3(slope_len, 0.12, (z1 - z0) + 1.6), Vector3(0, 0, -ang), hm["roof"], false)
	# the gables under the roof (front and back)
	for side: Array in [["GableF", z1 - 0.15, z1], ["GableB", z0, z0 + 0.15]]:
		for k in 4:
			var w := (x1 - x0) * (1.0 - k / 4.0) * 0.5
			slab(s, side[0] + str(k), Vector3(-w, yb + hgt + k * 0.25, side[1]), Vector3(w, yb + hgt + (k + 1) * 0.25, side[2]), hm["wood"], false)
	# in front: the table (altar) with candles, vases and bowls, the offering box below it
	var p := node3d(props, "ShrineProps")
	var tbl := standing(p, PH + "painted_wooden_table/painted_wooden_table.gltf", "Altar", Vector3(0, PLAT_Y, -264.6), 1.3, 0.0, 0)
	var tt := aabb_of(tbl).end.y
	events["altar_top"] = tt
	fit(p, PH + "wooden_candlestick/wooden_candlestick.gltf", "CandleL", Vector3(-0.5, tt, -264.7), 0.22, 0.0, 1)
	fit(p, PH + "wooden_candlestick/wooden_candlestick.gltf", "CandleR", Vector3(0.5, tt, -264.7), 0.22, 0.0, 1)
	var cl := omni2(p, "CandleLight", Vector3(0, tt + 0.35, -264.6), Color(1.0, 0.62, 0.3), 0.5, 4.0)
	events["candle_light"] = cl
	fit(p, PH + "wooden_bowl_02/wooden_bowl_02.gltf", "Bowl", Vector3(-0.15, tt, -264.45), 0.12, 0.0)
	fit(p, PH + "ceramic_vase_01/ceramic_vase_01.gltf", "VaseL", Vector3(-0.85, PLAT_Y, -265.5), 0.4, 0.0, 1)
	fit(p, PH + "ceramic_vase_01/ceramic_vase_01.gltf", "VaseR", Vector3(0.85, PLAT_Y, -265.5), 0.4, 0.0, 1)
	var bx := standing(p, BN_SAISEN, "OfferingBox", Vector3(0, PLAT_Y, -263.3), 1.1, 0.0, 0, "Object_2")  # the saisen box (photo scan)
	var bxb := aabb_of(bx)
	# the third recording, left on the altar
	fit(p, CASSETTE, "Tape3", Vector3(0.25, tt, -264.45), 0.17, 160.0)
	_lore_use("rec3", Vector3(0.3, tt + 0.07, -264.45), Vector3(0.3, 0.2, 0.3), true)
	# the omamori, once put back (hidden until then)
	var bin := fit(p, BN_OMAMORI, "AltarBinoculars", Vector3(-0.2, tt, -264.85), 0.12, 20.0)
	bin.visible = false
	events["altar_binoculars"] = bin
	var ru := use_body(it_root, "ReturnUse", Vector3(-0.2, tt + 0.1, -264.7), Vector3(0.7, 0.3, 0.5))
	interact(ru, "Return", {"prompt_key": &"binoculars_prompt_return", "mode": 1, "hold_time": 2.0, "emit_event": &"bino_return",
		"forbid_flags": PackedStringArray(["bino_returned"]), "set_flags": PackedStringArray(["bino_returned"]),
		"use_sound": sfx(KN + "rpg_audio/Audio/cloth3.ogg")})
	var pu := use_body(it_root, "PrayUse", bxb.get_center() + Vector3(0, 0.2, 0), bxb.size + Vector3(0.1, 0.3, 0.1))
	interact(pu, "Pray", {"prompt_key": &"binoculars_prompt_pray", "mode": 1, "hold_time": 3.0, "emit_event": &"bino_pray",
		"require_flags": PackedStringArray(["bino_returned"]), "forbid_flags": PackedStringArray(["bino_prayed"]), "set_flags": PackedStringArray(["bino_prayed"]),
		"unavailable_thought_key": &"binoculars_thought_pray_first", "hide_when_unavailable": false,
		"use_sound": load(FS + "368821_shrine_bell/shrine_bell.wav")})  # the bell rope at the offering box
	# the ema: wooden plaques pinned along the shrine's west wall (written as notes)
	var ema := node3d(s, "Ema")
	for i in 8:
		var col := i % 4
		var row := i / 4
		note(ema, "Ema%d" % i, Vector3(x0 - 0.004, yb + 1.55 - row * 0.3, -267.2 - col * 1.45), -90.0, Vector2(0.26, 0.17),
			StringName("binoculars_ema_%d" % i), 30, rng.randf_range(-6.0, 6.0))
	events["ema"] = ema
	_lore_use("ema", Vector3(x0 - 0.1, yb + 1.4, -269.5), Vector3(0.2, 0.8, 5.6))
	# stones at the platform's corners, moss
	for e: Array in [[Vector3(-8.2, PLAT_Y, -254.0), "rock_moss_set_01_rock04"], [Vector3(8.2, PLAT_Y, -274.0), "rock_moss_set_01_rock06"],
			[Vector3(-8.2, PLAT_Y, -274.0), "rock_moss_set_02_rock07"]]:
		_fit_parts(p, ROCKS1 if String(e[1]).begins_with("rock_moss_set_01") else ROCKS2, "Corner" + String(e[1]).right(2), e[0], 1.2, rng.randf_range(0, 360), -1, e[1])
	_marker(markers, "Shot_Steps", Vector3(0.5, 0, -238.0), 0.0)
	_marker(markers, "Shot_Shrine", Vector3(1.5, PLAT_Y, -256.0), 10.0)
	_marker(markers, "Shot_Ema", Vector3(-6.5, PLAT_Y, -266.0), -110.0)
	_marker(cps, "Chase", Vector3(6.0, PLAT_Y, -262.0), -90.0)
	_marker(markers, "FollowerShrine", Vector3(0.0, PLAT_Y, -254.2), 180.0)


func _chase_path() -> void:
	var p := node3d(props, "Chase")
	# a few things along the way down; it is the same forest
	fit(p, BRANCHES, "ChaseBranches1", Vector3(28.0, 0.0, -246.0), 1.2, 20.0)
	fit(p, BOULDER, "ChaseRock1", Vector3(37.8, 0.0, -214.0), 1.4, 60.0)
	_marker(markers, "Shot_Chase", Vector3(20.0, 0, -257.0), -120.0)


# ------------------------------------------------------------------------------------------------ lanterns and charms

## The waymark lanterns: a wooden lantern on a stump, lit by Kaito (refill his own, a checkpoint).
func _waymarks_all() -> void:
	var list := [
		[Vector3(-6.4, 0, -50.5), ""], [Vector3(10.4, 0, -82.0), ""], [Vector3(13.8, 0, -130.6), "Bridge"],
		[Vector3(6.6, 0, -147.6), "Camp"], [Vector3(16.4, 0, -197.0), ""], [Vector3(12.6, 0, -220.6), "Upper"],
		[Vector3(-2.9, 0, -244.0), "Shrine"]]
	var paths_out: Array[NodePath] = []
	for i in list.size():
		var at: Vector3 = list[i][0]
		var w := node3d(waymarks, "Waymark%d" % i)
		var st := standing(w, STUMP, "Stump", at, 0.85, rng.randf_range(0, 360), -1)
		var top := aabb_of(st).end.y
		var ln := fit(w, LANTERN, "Lantern", Vector3(at.x, top - 0.01, at.z), 0.42, rng.randf_range(0, 360), 1)
		var lb := aabb_of(ln)
		var light := omni2(w, "Light", lb.get_center() + Vector3(0, 0.05, 0), Color(1.0, 0.62, 0.3), 0.0, 7.5)
		light.light_energy = 0.0
		var u := use_body(w, "Use", lb.get_center(), lb.size + Vector3(0.3, 0.2, 0.3))
		interact(u, "Light", {"prompt_key": &"binoculars_prompt_lantern", "mode": 1, "hold_time": 1.2, "emit_event": StringName("bino_lantern:%d" % i),
			"use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
		var cp: String = list[i][1]
		taken.append(Vector3(at.x, at.z, 0.9))
		if cp != "":
			var stand := _nearest_open(Vector2(at.x, at.z))
			var d := Vector2(at.x, at.z) - stand
			_marker(cps, cp, Vector3(stand.x, 0, stand.y), rad_to_deg(atan2(-d.x, -d.y)))
			w.set_meta(&"checkpoint", cp)
		paths_out.append(NodePath("Waymarks/Waymark%d" % i))
	level_cfg["waymark_paths"] = paths_out


## A red paper charm on a trunk (or a post): white strip with red writing and a red ribbon above it.
func charm(at: Vector3, facing: Vector3, nm: String) -> Node3D:
	var c := node3d(charms_root, nm)
	var yaw := rad_to_deg(atan2(facing.x, facing.z))
	var paper := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.3, 0.004)
	paper.mesh = bm
	paper.material_override = hm["charm"]
	paper.position = at
	paper.rotation_degrees = Vector3(0, yaw, rng.randf_range(-4.0, 4.0))
	add(c, paper, "Paper")
	var lab := Label3D.new()
	lab.text = "御\n道\n守"
	lab.font = load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf")
	lab.font_size = 48
	lab.pixel_size = 0.0016
	lab.modulate = Color(0.75, 0.06, 0.04)
	lab.outline_size = 0
	lab.double_sided = false
	lab.line_spacing = -8.0
	lab.position = Vector3(0, 0, 0.0035)
	add(paper, lab, "Ink")
	lab.set_meta(&"read_key", "binoculars_charm_ja")  # read at a glance (the words are not a keyed label)
	var rb := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.035, 0.42, 0.004)
	rb.mesh = rm
	rb.material_override = hm["ribbon"]
	rb.position = at + Vector3(0, 0.33, 0) + Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)) * Vector3(0.05, 0, 0.002)
	rb.rotation_degrees = Vector3(0, yaw, 6.0)
	add(c, rb, "Ribbon")
	return c


## A charm on its own trunk, set `off` metres beside the path point p (facing back down the path).
func charm_tree(p: Vector2, side: Vector2, toward: Vector2, nm: String, y: float = 1.7) -> void:
	var r := rng.randf_range(0.36, 0.46)
	var trunk_at := p + side
	var len := rng.randf_range(8.0, 11.0)
	_trunk(lvl.get_node("Forest"), nm + "Trunk", trunk_at, r, len, true)
	bn_sight.append([trunk_at, toward])
	var face := (toward - trunk_at).normalized()
	charm(Vector3(trunk_at.x + face.x * (r + 0.006), y, trunk_at.y + face.y * (r + 0.006)), Vector3(face.x, 0, face.y), nm)


func _charms_all() -> void:
	node3d(lvl, "Forest")
	var specs := [
		# [path point, side offset, look-from point]
		[Vector2(-1.5, -24), Vector2(-2.4, 0), Vector2(0, -16)],
		[Vector2(-4.5, -40), Vector2(2.4, 0), Vector2(-5, -32)],
		[Vector2(6.5, -72), Vector2(2.6, 0), Vector2(3, -62)],  # the right way at the first junction
		[Vector2(7.0, -88), Vector2(2.6, 0), Vector2(8, -80)],
		[Vector2(14, -106), Vector2(2.4, 0.5), Vector2(8.5, -99)],  # the detour
		[Vector2(18, -128.5), Vector2(-2.2, -0.5), Vector2(18, -124)],
		[Vector2(9.5, -138.5), Vector2(1.8, -1.6), Vector2(14, -134)],
		[Vector2(10, -167), Vector2(2.2, 0), Vector2(8, -161)],  # the camp's right exit
		[Vector2(18, -182), Vector2(1.2, -1.2), Vector2(12, -172)],  # the grove line
		[Vector2(12, -187), Vector2(0.4, 1.4), Vector2(18, -182)],
		[Vector2(6, -192), Vector2(-1.4, -0.8), Vector2(18, -182)],
		[Vector2(10.5, -197), Vector2(-0.9, 1.3), Vector2(6, -192)],
		[Vector2(15, -202), Vector2(1.4, -0.6), Vector2(6, -192)],
		[Vector2(10, -212), Vector2(1.7, 0.4), Vector2(15, -202)],
		[Vector2(7.5, -229), Vector2(2.2, 0.6), Vector2(10, -222)],
		[Vector2(2.6, -240), Vector2(2.3, 0.8), Vector2(5, -236)],
	]
	var cp: Array[NodePath] = []
	for i in specs.size():
		var e: Array = specs[i]
		charm_tree(e[0], e[1], e[2], "Charm%d" % i)
		cp.append(NodePath("Charms/Charm%d" % i))
	level_cfg["charm_paths"] = cp
	# the girl's red ribbon at the dead end, low on a trunk (a child's height)
	var r := 0.4
	var t := Vector2(-22.6, -92.0)
	_trunk(lvl.get_node("Forest"), "RibbonTrunk", t, r, 9.0, true)
	var face := (Vector2(-18, -89) - t).normalized()
	var rbn := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.05, 0.36, 0.004)
	rbn.mesh = rm
	rbn.material_override = hm["ribbon"]
	rbn.position = Vector3(t.x + face.x * (r + 0.006), 1.05, t.y + face.y * (r + 0.006))
	rbn.rotation_degrees = Vector3(0, rad_to_deg(atan2(face.x, face.y)), -8.0)
	add(charms_root, rbn, "GirlRibbon")


# ------------------------------------------------------------------------------------------------ the forest

## One big tree: a Japanese cedar (sugi) or, now and then, a cypress (hinoki), scaled so its trunk is `r` thick
## (radius 1-2 m up). Young ones (r about 0.2) are 10-15 m tall with their lowest boughs 3-4 m up; the old ones by
## the charms are 20-30 m. Which of the two: from its name (no random numbers drawn, so the rest stays put).
## `len` and `big` are kept for the random numbers the forest draws.
func _trunk(parent: Node3D, nm: String, at: Vector2, r: float, len: float, solid: bool, big: bool = false) -> Node3D:
	var _unused := [len, big]
	var h := absi(nm.hash()) % 100
	var path := BN_SUGI
	var tr := BN_SUGI_R
	var key := "sugi"
	if h < 30:
		path = BN_HINOKI[h % 2]
		tr = BN_HINOKI_R
		key = "hinoki_%d" % (h % 2)
	var n := instance(parent, path, nm, Vector3(at.x, -0.05, at.y), rng.randf_range(0, 360), r / tr)
	# night: the bark and needles darker than the daylight textures (one shared material per model)
	bn_dress(n, 55.0, true, key, BN_TREE_TINT)
	if solid:
		box_body(parent, nm + "_Body", Vector3(at.x, 2.0, at.y), Vector3(r * 1.5, 4.0, r * 1.5), L_WALL)
	taken.append(Vector3(at.x, at.y, r + 0.6))
	bn_trunk_r[nm] = r
	_tree_n += 1
	return n


## The middle of the nearest open cell (a place to stand), two cells in from the edge where possible.
func _nearest_open(p: Vector2) -> Vector2:
	var best := p
	var bd := 1e9
	for j in range(-6, 7):
		for i in range(-6, 7):
			var c := Vector2(floor(p.x) + i + 0.5, floor(p.y) + j + 0.5)
			if not _open_at(c):
				continue
			var inner := _open_at(c + Vector2(1, 0)) and _open_at(c - Vector2(1, 0)) and _open_at(c + Vector2(0, 1)) and _open_at(c - Vector2(0, 1))
			var d := c.distance_to(p) + (0.0 if inner else 1.5)
			if d < bd:
				bd = d
				best = c
	return best


func _free_at(p: Vector2, gap: float) -> bool:
	for r: Rect2 in bn_keepout:
		if r.grow(gap).has_point(p):
			return false
	if bn_occ_on:
		for t: Vector3 in bn_occ_big:
			if p.distance_to(Vector2(t.x, t.y)) < t.z + gap:
				return false
		var k := Vector2i(floori(p.x / BN_OCC), floori(p.y / BN_OCC))
		for dj in range(-2, 3):
			for di in range(-2, 3):
				for t: Vector3 in bn_occ.get(k + Vector2i(di, dj), []):
					if p.distance_to(Vector2(t.x, t.y)) < t.z + gap:
						return false
		return true
	for t: Vector3 in taken:
		if p.distance_to(Vector2(t.x, t.y)) < t.z + gap:
			return false
	return true


## Something now stands at (x, z) with this radius (the forest's spacing).
func bn_take(x: float, z: float, r: float) -> void:
	var t := Vector3(x, z, r)
	taken.append(t)
	if not bn_occ_on:
		return
	if r > 2.0:
		bn_occ_big.append(t)
		return
	var k := Vector2i(floori(x / BN_OCC), floori(z / BN_OCC))
	if not bn_occ.has(k):
		bn_occ[k] = []
	(bn_occ[k] as Array).append(t)


## True if p is within `d` of a line along which a charm is looked for (nothing tall may stand there).
func bn_in_sight(p: Vector2, d: float) -> bool:
	for s: Array in bn_sight:
		if _seg_dist(p, s[0], s[1]) < d:
			return true
	return false


## Material of a model's first surface, its colour multiplied by `tint`: one shared, saved copy per model.
func bn_tint_mat(mi: MeshInstance3D, key: String, tint: Color) -> Material:
	if not bn_tints.has(key):
		var m := mi.mesh.surface_get_material(0)
		var d := (m.duplicate() if m != null else StandardMaterial3D.new()) as BaseMaterial3D
		d.albedo_color = d.albedo_color * tint
		d.roughness = 1.0
		d.metallic = 0.0
		d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		bn_tints[key] = mat2("m_bino_" + key, d)
	return bn_tints[key]


## A piece of the forest floor or a young tree: `vis` metres away it is no longer drawn; no shadow if `shade` false.
func bn_dress(n: Node3D, vis: float, shade: bool, tint_key: String = "", tint: Color = Color.WHITE) -> void:
	lvl.set_editable_instance(n, true)
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not mi.visible:
			continue
		mi.visibility_range_end = vis
		mi.visibility_range_end_margin = vis * 0.1
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if not shade:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if tint_key != "":
			mi.material_override = bn_tint_mat(mi, tint_key, tint)


## The forest (round 3, user 28 Dec: "it looks like bare sticks"): a dense Japanese cedar forest. Young sugi and
## hinoki with their lowest boughs 3-4 m up and old ones among them; young conifers (PS1 pines) and saplings
## crowding the path at eye level; shrubs, ferns, grass, roots and stumps on the ground; behind, a far wall of
## dark pines into the fog. Nothing tall on the lines along which a charm is looked for, nothing in the open
## (walkable) cells except the grove's trunks; the edge walls (_walls) keep him on the path as before.
func _forest() -> void:
	var f := lvl.get_node("Forest") as Node3D
	var under := node3d(lvl, "Undergrowth")
	# keep the places with props clear
	for c: Vector3 in [Vector3(4, -154, 9.0), Vector3(-17.5, -229, 6.0), Vector3(0, -264, 13.0), Vector3(2, 8, 7.0)]:
		taken.append(c)
	for group: Node in props.get_children():
		for n: Node in group.get_children():
			if n is Node3D and not (n is StaticBody3D) and (n as Node3D).visible:
				var b := aabb_of(n)
				if b.size.length() > 0.01 and b.size.length() < 12.0:
					taken.append(Vector3(b.get_center().x, b.get_center().z, maxf(b.size.x, b.size.z) * 0.5 + 0.3))
	# from here on the spacing check uses buckets (thousands of pieces)
	bn_occ_on = true
	var old := taken.duplicate()
	taken.clear()
	for t: Vector3 in old:
		bn_take(t.x, t.y, t.z)
	var in_stream := func(p: Vector2, m: float) -> bool: return p.y > STREAM_Z0 - m and p.y < STREAM_Z1 + m
	var at_road := func(p: Vector2) -> bool: return p.y > -2.0 and p.x > -6 and p.x < 10
	# 1. the big trees: along every path, thick near it, thinning into the dark
	var tries := 0
	var placed := 0
	while tries < 30000 and placed < 420:
		tries += 1
		var p := Vector2(rng.randf_range(GX0 + 1, GX1 - 1), rng.randf_range(GZ0 + 1, GZ1 - 1))
		var cd := _cell_d(p)
		if cd < 1 or cd > 10 or in_stream.call(p, 1.5) or at_road.call(p):
			continue
		if not _free_at(p, 1.5 if cd <= 3 else 2.4):
			continue
		var big := rng.randf() < 0.1
		_trunk(f, "T%d" % placed, p, rng.randf_range(0.42, 0.56) if big else rng.randf_range(0.17, 0.3), 0.0, cd <= 1, big)
		placed += 1
	# 2. the grove: trunks among which he walks (solid), never on the charm line itself
	var gp := 0
	tries = 0
	while tries < 6000 and gp < 70:
		tries += 1
		var p := Vector2(rng.randf_range(-3.0, 23.0), rng.randf_range(-211.0, -173.0))
		var dl := 1e9
		for i in grove_line.size() - 1:
			dl = minf(dl, _seg_dist(p, grove_line[i], grove_line[i + 1]))
		if dl < 1.6 or not _free_at(p, 1.7):
			continue
		var big := rng.randf() < 0.08
		_trunk(f, "G%d" % gp, p, rng.randf_range(0.34, 0.4) if big else rng.randf_range(0.15, 0.23), 0.0, true, big)
		gp += 1
	# 3. young conifers crowding the path (small near it, bigger behind) and the far wall of pines in the fog
	var pine_tint := Color(0.42, 0.5, 0.4)
	var np := 0
	var n_near := 0
	var n_far := 0
	tries = 0
	while tries < 60000 and (n_near < 800 or n_far < 350):
		tries += 1
		var p := Vector2(rng.randf_range(GX0 + 1, GX1 - 1), rng.randf_range(GZ0 + 1, GZ1 - 1))
		var cd := _cell_d(p)
		if cd < 2 or cd > 15 or in_stream.call(p, 1.2) or at_road.call(p):
			continue
		var far := cd > 6
		if (far and n_far >= 350) or (not far and n_near >= 800):
			continue
		var h := rng.randf_range(2.0, 3.2) if cd == 2 else (rng.randf_range(3.0, 6.0) if not far else rng.randf_range(6.0, 12.0))
		var foot := 0.7 if cd <= 3 else (1.1 if not far else 1.6)
		if not _free_at(p, foot) or (not far and bn_in_sight(p, 1.4 + h * 0.3)):
			continue
		var k := rng.randi() % 3
		var n := fit(under, BN_PINES[k], "Pine%d" % np, Vector3(p.x, -0.05, p.y), h, rng.randf_range(0, 360), 1)
		bn_dress(n, 75.0 if far else 45.0, not far, "pine_ps1_%d" % k, pine_tint)
		bn_take(p.x, p.y, foot * 0.6)
		np += 1
		if far:
			n_far += 1
		else:
			n_near += 1
	# 4. saplings at the path's edge
	var ns := 0
	tries = 0
	while tries < 20000 and ns < 300:
		tries += 1
		var p := Vector2(rng.randf_range(GX0 + 1, GX1 - 1), rng.randf_range(GZ0 + 1, GZ1 - 1))
		var cd := _cell_d(p)
		var pd := _path_dist(p)
		if in_stream.call(p, 0.8) or at_road.call(p) or not ((cd >= 1 and cd <= 2) or (pd > 0.35 and pd < 1.2)):
			continue
		if not _free_at(p, 0.5) or bn_in_sight(p, 1.0):
			continue
		var e: Array = BN_SAPS[rng.randi() % BN_SAPS.size()]
		var part: String = String(e[1]) + ["a", "b", "c"][rng.randi() % 3]
		var n := _fit_parts(under, e[0], "Sapling%d" % ns, Vector3(p.x, -0.02, p.y), rng.randf_range(1.0, 1.9), rng.randf_range(0, 360), 1, part)
		bn_dress(n, 30.0, false)
		bn_take(p.x, p.y, 0.45)
		ns += 1
	# 5. the floor at the edges of the paths and under the trees: ferns, bushes, shrubs, grass, roots, stumps,
	#    dead branches, rocks
	var fern_parts := ["fern_02_a", "fern_02_b", "fern_02_c", "fern_02_d"]
	var grass2 := ["grass_medium_02_a", "grass_medium_02_b", "grass_medium_02_c", "grass_medium_02_d", "grass_medium_02_e"]
	var grass1 := ["grass_medium_01_tall_a_LOD0", "grass_medium_01_tall_b_LOD0", "grass_medium_01_tall_c_LOD0", "grass_medium_01_large_a_LOD0",
		"grass_medium_01_large_b_LOD0", "grass_medium_01_mid_a_LOD0"]
	var shrub3 := ["shrub_03_a", "shrub_03_b", "shrub_03_c", "shrub_03_d"]
	var roots2 := ["root_cluster_02_a", "root_cluster_02_b", "root_cluster_02_c", "root_cluster_02_d", "root_cluster_02_e", "root_cluster_02_f"]
	tries = 0
	while tries < 40000 and _fern_n < 900:
		tries += 1
		var p := Vector2(rng.randf_range(GX0 + 1, GX1 - 1), rng.randf_range(GZ0 + 1, GZ1 - 1))
		var cd := _cell_d(p)
		var pd := _path_dist(p)
		if in_stream.call(p, 0.6) or at_road.call(p):
			continue
		var edge := pd > 0.3 and pd < 1.1  # just off the walkable edge: the things you brush past
		if not edge and not (cd >= 1 and cd <= 4):
			continue
		if not _free_at(p, 0.3):
			continue
		var roll := rng.randf()
		var yaw := rng.randf_range(0, 360)
		var at := Vector3(p.x, 0.0, p.y)
		var n: Node3D
		var vis := 26.0
		var rad := 0.35
		var dressed := false
		if roll < 0.24:
			n = fit(under, BN_VFERN, "Fern%d" % _fern_n, at, rng.randf_range(1.0, 1.8), yaw)
		elif roll < 0.34:
			n = _fit_parts(under, FERN, "FernB%d" % _fern_n, at, rng.randf_range(0.8, 1.3), yaw, 1, fern_parts[rng.randi() % 4])
		elif roll < 0.48:
			if bn_in_sight(p, 0.8):
				continue
			n = fit(under, BN_BUSH, "Bush%d" % _fern_n, at, rng.randf_range(0.9, 1.5), yaw, 1)
			bn_dress(n, vis, false, "psx_bush", Color(0.55, 0.62, 0.5))
			dressed = true
			rad = 0.6
		elif roll < 0.56:
			if bn_in_sight(p, 0.8):
				continue
			n = _fit_parts(under, BN_SHRUB3, "Shrub%d" % _fern_n, at, rng.randf_range(0.7, 1.2), yaw, 1, shrub3[rng.randi() % 4])
			rad = 0.5
		elif roll < 0.6:
			n = fit(under, BN_SHRUB4, "ShrubB%d" % _fern_n, at, rng.randf_range(0.4, 0.7), yaw, 1)
		elif roll < 0.72:
			n = _fit_parts(under, BN_GRASS2, "Grass%d" % _fern_n, at, rng.randf_range(0.35, 0.6), yaw, 1, grass2[rng.randi() % 5])
			vis = 18.0
			rad = 0.25
		elif roll < 0.78:
			n = _fit_parts(under, BN_GRASS1, "GrassB%d" % _fern_n, at, rng.randf_range(0.35, 0.6), yaw, 1, grass1[rng.randi() % grass1.size()])
			vis = 18.0
			rad = 0.25
		elif roll < 0.84 and cd >= 1:
			n = _fit_parts(under, BN_ROOTS2, "Roots%d" % _fern_n, Vector3(p.x, -0.03, p.y), rng.randf_range(1.0, 1.8), yaw, -1, roots2[rng.randi() % roots2.size()])
			rad = 0.6
		elif roll < 0.88 and cd >= 1:
			n = fit(under, BN_STUMP2, "Stump%d" % _fern_n, Vector3(p.x, -0.04, p.y), rng.randf_range(0.5, 0.9), yaw, 0)
			rad = 0.5
		elif roll < 0.93:
			n = fit(under, BRANCHES, "Twigs%d" % _fern_n, at, rng.randf_range(0.7, 1.2), yaw)
		elif cd >= 1:
			var parts := ["rock_moss_set_01_rock01", "rock_moss_set_01_rock02", "rock_moss_set_01_rock03", "rock_moss_set_02_rock09", "rock_moss_set_02_rock12"]
			var part: String = parts[rng.randi() % parts.size()]
			n = _fit_parts(under, ROCKS1 if part.begins_with("rock_moss_set_01") else ROCKS2, "Rock%d" % _fern_n, Vector3(p.x, -0.05, p.y), rng.randf_range(0.6, 1.3), yaw, -1, part)
		else:
			continue
		if not dressed:
			bn_dress(n, vis, false)
		bn_take(p.x, p.y, rad)
		_fern_n += 1
	# 6. a few fallen trunks lying in the dark beside the paths
	for i in 14:
		for k in 200:
			var p := Vector2(rng.randf_range(GX0 + 4, GX1 - 4), rng.randf_range(GZ0 + 4, GZ1 - 8))
			var cd := _cell_d(p)
			if cd < 3 or cd > 6 or not _free_at(p, 2.5) or in_stream.call(p, 4.0):
				continue
			var lg := fit(f, TRUNK2 if i % 2 == 0 else TRUNK, "Fallen%d" % i, Vector3(p.x, -0.08, p.y), rng.randf_range(4.0, 7.0), rng.randf_range(0, 360))
			bn_dress(lg, 40.0, true)
			bn_take(p.x, p.y, 3.0)
			break
	bn_occ_on = false
	print("forest: trees ", _tree_n, " pines ", np, " saplings ", ns, " floor ", _fern_n)


# ------------------------------------------------------------------------------------------------ light, sound

func _lights_k() -> void:
	var l := node3d(lvl, "Lights")
	# the pole lamp at the road end (it dies when he steps onto the path)
	var pl := omni2(l, "PoleLight", Vector3(-3.0, 4.0, 0.4), Color(0.85, 0.9, 1.0), 1.4, 14.0, true)
	events["pole_light"] = pl
	var sp := SpotLight3D.new()
	sp.light_color = Color(0.85, 0.9, 1.0)
	sp.light_energy = 2.0
	sp.spot_range = 12.0
	sp.spot_angle = 50.0
	sp.shadow_enabled = false
	add(l, sp, "PoleSpot")
	sp.look_at_from_position(Vector3(-3.0, 4.1, 0.4), Vector3(0.5, 0, 2.5), Vector3.UP)
	events["pole_spot"] = sp
	# moonlight on the stream where the trees open over it (cold, weak)
	for e: Array in [["StreamMoon1", Vector3(18.0, 3.0, -120.5)], ["StreamMoon2", Vector3(2.0, 3.0, -120.5)], ["StreamMoon3", Vector3(-10.0, 3.0, -120.5)]]:
		omni2(l, e[0], e[1], Color(0.5, 0.6, 0.85), 0.9, 9.0)
	# the moon: very weak, cold
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.62, 0.85)
	moon.light_energy = 0.06
	moon.shadow_enabled = false
	add(l, moon, "Moon")
	moon.rotation_degrees = Vector3(-38, 150, 0)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.35, 0.48)
	env.ambient_light_energy = 0.07
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.012, 0.016, 0.024)
	env.fog_density = 0.068  # thicker (round 3): the forest closes in
	we.environment = env
	add(lvl, we, "Env")


func _snd(parent: Node3D, nm: String, path: String, at: Vector3, db: float, unit: float, auto: bool = true) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.stream = load(path)
	a.volume_db = db
	a.unit_size = unit
	a.autoplay = auto
	a.bus = &"SFX"
	a.position = at
	return add(parent, a, nm) as AudioStreamPlayer3D


func _sounds_k() -> void:
	var s := node3d(lvl, "Sounds")
	var amb := AudioStreamPlayer.new()
	amb.stream = load(PSX_AMB + "AMBIENCE WIND.wav")
	amb.volume_db = -13.0
	amb.autoplay = true
	amb.bus = &"SFX"
	add(s, amb, "Wind")
	var drone := AudioStreamPlayer.new()
	drone.stream = load(THRESH + "ATM/ATM_01.wav")
	drone.volume_db = -18.0
	drone.autoplay = true
	drone.bus = &"SFX"
	add(s, drone, "Drone")
	var night := AudioStreamPlayer.new()
	night.stream = load("res://game/assets/freesound/719558_forest_night/forest_night_loop.ogg")
	night.volume_db = -14.0
	night.autoplay = true
	night.bus = &"SFX"
	add(s, night, "ForestNight")
	var JS := "res://game/assets/soundeffect_lab/japan_sounds/"
	_snd(s, "Higurashi", JS + "higurashi.ogg", Vector3(4.0, 4.0, -8.0), -6.0, 9.0)
	_snd(s, "Crows", JS + "crows_evening.ogg", Vector3(-12.0, 9.0, -30.0), -8.0, 10.0)
	_snd(s, "Owls", "res://game/assets/freesound/151241_owls_forest/owls_loop.ogg", Vector3(-20.0, 8.0, -150.0), -6.0, 14.0)
	_snd(s, "TempleBell", "res://game/assets/freesound/462757_temple_bell/temple_bell_far_loop.ogg", Vector3(6.5, PLAT_Y + 4.0, -275.0), 0.0, 40.0)
	# the stream (a small forest stream, looped)
	for x: float in [-10.0, 8.0, 26.0]:
		_snd(s, "Stream%d" % int(x + 50), FS + "197023_small_forest_stream/small_forest_stream_loop.ogg", Vector3(x, -0.3, -120.5), -8.0, 4.0)
	_snd(s, "ShrineDrone", THRESH + "ATM/ATM_05.wav", Vector3(0, PLAT_Y + 0.9, -266.0), -10.0, 8.0)
	# night insects all over the mountain, a light rain in the trees, crickets in the graves and at the shrine
	var bugs := AudioStreamPlayer.new()
	bugs.stream = load(FS + "365257_japan_night_insects/japan_night_insects_loop.ogg")
	bugs.volume_db = -20.0
	bugs.autoplay = true
	bugs.bus = &"SFX"
	add(s, bugs, "Insects")
	var rain := AudioStreamPlayer.new()
	rain.stream = load(FS + "647289_wind_trees_night_rain/wind_trees_night_rain_loop.ogg")
	rain.volume_db = -19.0
	rain.autoplay = true
	rain.bus = &"SFX"
	add(s, rain, "Rain")
	_snd(s, "CricketsGraves", FS + "400097_crickets_tokyo/crickets_tokyo_loop.ogg", Vector3(19.6, 0.3, -137.6), -9.0, 3.0)
	_snd(s, "CricketsShrine", FS + "400097_crickets_tokyo/crickets_tokyo_loop.ogg", Vector3(-6.0, PLAT_Y + 0.3, -272.0), -12.0, 3.0)
	_snd(s, "CricketsGate", FS + "400097_crickets_tokyo/crickets_tokyo_loop.ogg", Vector3(-3.4, 0.3, -9.0), -14.0, 3.0)


# ------------------------------------------------------------------------------------------------ the things

## The one who walks behind: Hachishaku-sama (the user's choice, 27 Dec; body = the user's Samara, 28 Dec): a woman
## in white, 2.4 m tall, long black hair over her face, very long arms, a wide white hat. The figure is its own scene (bn_hachi_scene), so the
## character viewer shows the same one.
func _follower() -> Node3D:
	var ppl := node3d(lvl, "People")
	var f := node3d(ppl, "Follower", Vector3(0, 0, 30.0), 0.0)
	bn_hachi_scene()
	instance(f, BN_HACHI_SCENE, "Figure", Vector3.ZERO)
	# (no skeleton, no clips: she does not walk; she is there whenever he looks, a little nearer each time)
	# the same figure far back down the path, standing still: seen now and then over the ferns and under the torii
	var far := node3d(ppl, "FollowerFar", Vector3(0, 0, 34.0), 0.0)
	instance(far, BN_HACHI_SCENE, "Figure", Vector3.ZERO)
	return f


## The girl (1972): small, pale, standing between the trunks; gone once he has looked straight at her and looks away.
func _girl() -> Node3D:
	var g := node3d(lvl.get_node("People"), "Girl", Vector3(0, 0, 40.0), 0.0)
	# (the white-gowned, long-haired rigged ghost, small; the pale woman of the konbini stays in the konbini)
	tp_sayo(g, &"Standing Idle", 1, 1.28)
	var gl := omni2(g, "Pallor", Vector3(0, 1.1, 0.8), Color(0.66, 0.72, 0.86), 1.0, 4.0)
	gl.light_cull_mask = 0xFFFFF & ~(1 << 9)
	# where she stands: far off the path, seen from where the zones fire
	var spots := node3d(lvl, "GirlSpots")
	for e: Array in [["J1", Vector3(14.0, 0, -86.0)], ["Bank", Vector3(-14.0, 0, -112.4)], ["Grove", Vector3(4.0, 0, -205.0)],
			["GroveNear", Vector3(9.0, 0, -190.0)], ["Hut", Vector3(-19.5, 0, -224.5)], ["Shrine", Vector3(6.5, PLAT_Y, -272.5)]]:
		_marker(spots, e[0], e[1], 0.0)
	# the thing standing ahead in the grove, white between the trunks (gone once he has seen it and looks away)
	var ahead := node3d(lvl.get_node("People"), "AheadFigure", Vector3(15.6, 0, -203.4), 200.0)
	instance(ahead, BN_HACHI_SCENE, "Figure", Vector3.ZERO)
	return g


func _zones_k() -> void:
	var z := node3d(lvl, "Zones")
	zone2(z, "bino_forest", Vector3(-3, 0, -9), Vector3(3, 3, -5))
	zone2(z, "bino_j1", Vector3(-1, 0, -64), Vector3(7, 3, -57))
	zone2(z, "bino_branch", Vector3(-6, 0, -36), Vector3(-1, 3, -28))
	zone2(z, "bino_d1", Vector3(-23, 0, -95), Vector3(-15, 3, -86))
	zone2(z, "bino_fallen", Vector3(-1, 0, -105), Vector3(6, 3, -99))
	zone2(z, "bino_detour", Vector3(9, 0, -106), Vector3(16, 3, -99))
	zone2(z, "bino_bank", Vector3(-10, 0, -116), Vector3(-2, 3, -112))
	zone2(z, "bino_bridge", Vector3(17, 0, -123), Vector3(19, 3, -119))
	zone2(z, "bino_l2_view", Vector3(13, 0, -131), Vector3(21, 3, -126))
	zone2(z, "bino_camp", Vector3(-1, 0, -149), Vector3(9, 3, -145))
	zone2(z, "bino_loop_far", Vector3(-25, 0, -177), Vector3(-19, 3, -170))
	zone2(z, "bino_loop_back", Vector3(-12, 0, -157), Vector3(-6, 3, -151))
	zone2(z, "bino_grove", Vector3(8, 0, -175), Vector3(16, 3, -168))
	zone2(z, "bino_grove_mid", Vector3(2, 0, -196), Vector3(12, 3, -188))
	zone2(z, "bino_upper", Vector3(7, 0, -224), Vector3(13, 3, -214))
	zone2(z, "bino_hut", Vector3(-12, 0, -232), Vector3(-4, 3, -224))
	zone2(z, "bino_steps", Vector3(-2, 0, -246), Vector3(2, 3, -241))
	zone2(z, "bino_platform", Vector3(-9, PLAT_Y - 0.1, -275), Vector3(9, PLAT_Y + 2.9, -253))
	zone2(z, "bino_chase_mid", Vector3(32, 0, -212), Vector3(39, 3, -200))
	zone2(z, "bino_chase_end", Vector3(30, 0, -166), Vector3(39, 3, -158))


func _systems_k(follower: Node3D, girl: Node3D) -> void:
	var start := markers.get_node("Start") as Node3D
	var player := instance(lvl, "res://addons/jhorror_core/player/fp_player.tscn", "Player", start.position, 0.0)
	player.rotation = start.rotation
	lvl.set_editable_instance(player, true)
	player_cfg = {"phone_light_flag": &"bino_no_phone", "stamina_seconds": 5.0}
	# his lantern in his left hand, low at the edge of the view; its light (dims as the oil goes)
	var cam := player.get_node("Head/Camera3D") as Node3D
	var hand := node3d(cam, "HandLantern", Vector3(-0.26, -0.2, -0.52), 0.0)
	var hl := fit(hand, LANTERN, "Model", Vector3.ZERO, 0.24, 25.0, 1)
	var hb := aabb_of(hl)
	hl.global_position -= Vector3(hb.get_center().x - hand.global_position.x, hb.get_center().y - hand.global_position.y, hb.get_center().z - hand.global_position.z)
	lvl.set_editable_instance(hl, true)
	for c: Node in hl.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(c as MeshInstance3D).layers = 1 << 9  # its own light does not burn it white: a soft glow lights it instead
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.3)
	glow.light_energy = 0.5
	glow.omni_range = 0.9
	glow.light_cull_mask = 1 << 9
	add(hand, glow, "Glow")
	glow.position = Vector3(0.25, 0.2, 0.15)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.64, 0.34)
	light.light_energy = 2.0
	light.omni_range = 10.5
	light.light_cull_mask = 0xFFFFF & ~(1 << 9)
	light.omni_attenuation = 1.3
	light.shadow_enabled = true
	add(hand, light, "Light")
	light.position = Vector3(0.12, 0.16, -0.05)
	var st := res_new("res://addons/jhorror_core/audio/footstep_set.gd")
	var forest: Array[AudioStream] = []
	for i in 8:  # mud and wet leaves on the earth paths (single steps cut from two recordings)
		forest.append(sfx(FS + "548384_footsteps_mud_boots/steps/mud_%02d.ogg" % i))
		forest.append(sfx(FS + "503262_footsteps_wet_leaves/steps/leaves_%02d.ogg" % i))
	var wood: Array[AudioStream] = []
	var concrete: Array[AudioStream] = []
	for i in 5:
		wood.append(sfx(KN + "impact_sounds/Audio/footstep_wood_00%d.ogg" % i))
		concrete.append(sfx(KN + "impact_sounds/Audio/footstep_concrete_00%d.ogg" % i))
	var stone: Array[AudioStream] = []
	for i in 4:  # the shrine's stone steps, the paved approach and the platform
		stone.append(sfx(FS + "231851_footsteps_stone/steps/stone_%02d.ogg" % i))
	st.set("surfaces", {&"forest": forest, &"wood": wood, &"concrete": concrete, &"stone": stone})
	st.set("default_surface", &"forest")
	st.set("volume_db", -10.0)
	player_steps = save_res(st, DATA_K + "footsteps.tres")
	var ui_font: Font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	var hud := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/hud.gd", {"ui_font": ui_font, "jp_font": ui_font,
		"hand_font": load("res://game/assets/googlefonts/caveat/Caveat-wght.ttf"), "hint_search_root": NodePath("../Interactables")}), "HUD")
	var menus := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/menus.gd", {"ui_font": ui_font, "title_font": load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"),
		"title_key": &"dream_binoculars_title", "gallery_scene": "res://game/levels/gallery/asset_gallery.tscn"}), "Menus")
	# the notes and the tapes
	var vo := THRESH + "VOC/"
	# 14 entries in the order they are met; the kept tag is the shared collectible (id binoculars_kept)
	var entries := {
		"bn_bag": {"title": &"binoculars_lore_bag_title", "body": &"binoculars_lore_bag_text"},
		"bn_warning": {"title": &"binoculars_lore_warning_title", "body": &"binoculars_lore_warning_text"},
		"bn_poster": {"title": &"binoculars_lore_poster_title", "body": &"binoculars_lore_poster_text"},
		"bn_notebook1": {"title": &"binoculars_lore_notebook1_title", "body": &"binoculars_lore_notebook1_text"},
		"bn_hiker": {"title": &"binoculars_lore_hiker_title", "body": &"binoculars_lore_hiker_text"},
		"bn_rec1": {"title": &"binoculars_lore_rec1_title", "body": &"binoculars_lore_rec1_text", "recording": true, "sound": load(PSX_AMB + "AMBIENCE WIND.wav")},
		"bn_notebook2": {"title": &"binoculars_lore_notebook2_title", "body": &"binoculars_lore_notebook2_text"},
		"bn_rec2": {"title": &"binoculars_lore_rec2_title", "body": &"binoculars_lore_rec2_text", "recording": true, "sound": load(vo + "VOC_02.wav")},
		"bn_diary": {"title": &"binoculars_lore_diary_title", "body": &"binoculars_lore_diary_text"},
		"bn_keeper": {"title": &"binoculars_lore_keeper_title", "body": &"binoculars_lore_keeper_text"},
		"bn_ledger": {"title": &"binoculars_lore_ledger_title", "body": &"binoculars_lore_ledger_text"},
		"binoculars_kept": {"title": &"binoculars_lore_kept_title", "body": &"binoculars_lore_kept_text"},
		"bn_ema": {"title": &"binoculars_lore_ema_title", "body": &"binoculars_lore_ema_text"},
		"bn_rec3": {"title": &"binoculars_lore_rec3_title", "body": &"binoculars_lore_rec3_text", "recording": true, "sound": load(vo + "VOC_05.wav")},
	}
	# Kuroda's murmur on the storehouse phone (the voice made for the shop's calls)
	var kv: Resource = load(DATA2 + "voices/voice_kuroda.tres")
	var voices: Array[Resource] = [kv]
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/audio/talk_sounds.gd", {"voices": voices}), "TalkSounds")
	add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/lore_reader.gd", {"entries": entries, "ui_font": ui_font,
		"hand_font": load("res://game/assets/googlefonts/caveat/Caveat-wght.ttf"), "page_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg"),
		"static_sound": load(PSX_AMB + "AMBIENCE WHITE NOISE.wav")}), "LoreReader")
	var presets: Array = []
	for nm: String in ["clean", "retro", "heavy_vhs"]:
		presets.append(load(DATA + "retro_%s.tres" % nm))
	add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/visuals/retro_filter.gd", {"presets": presets}), "RetroFilter")
	add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/debug/debug_overlay.gd"), "DebugOverlay")
	level_cfg["player_path"] = lvl.get_path_to(player)
	level_cfg["hud_path"] = lvl.get_path_to(hud)
	level_cfg["menus_path"] = lvl.get_path_to(menus)
	level_cfg["start_marker"] = lvl.get_path_to(start)
	level_cfg["checkpoints_root"] = lvl.get_path_to(cps)
	level_cfg["first_objective"] = &"binoculars_obj_path"
	level_cfg["sprint_speed"] = 2.9
	level_cfg["catch_sounds"] = [load("res://game/assets/made_here/death/death_hit.wav")] as Array[AudioStream]  # the death sound the user chose
	level_cfg["follower_path"] = lvl.get_path_to(follower)
	level_cfg["girl_path"] = lvl.get_path_to(girl)
	level_cfg["ahead_path"] = NodePath("People/AheadFigure")
	level_cfg["girl_spots"] = NodePath("GirlSpots")
	level_cfg["lantern_light_path"] = lvl.get_path_to(light)
	level_cfg["grove_line"] = grove_line
	for k: String in events:
		var v: Variant = events[k]
		if v is Node:
			level_cfg[k + "_path"] = lvl.get_path_to(v as Node)
		else:
			level_cfg[k] = v
	var fsteps: Array[AudioStream] = []
	fsteps.append_array(forest)
	level_cfg["follower_steps"] = fsteps
	level_cfg["wood_steps"] = wood
	level_cfg["breath_sound"] = load(CREEPY + "demon breathing.wav")
	level_cfg["whisper_sound"] = load(vo + "VOC_03.wav")
	level_cfg["giggle_sound"] = load(vo + "VOC_01.wav")
	level_cfg["cry_sound"] = load(vo + "VOC_04.wav")
	level_cfg["chant_sound"] = load(vo + "VOC_06.wav")
	level_cfg["snap_sound"] = sfx(KN + "impact_sounds/Audio/impactWood_heavy_002.ogg")
	level_cfg["clatter_sound"] = sfx(KN + "impact_sounds/Audio/impactWood_light_003.ogg")
	level_cfg["knock_sound"] = load(CREEPY + "knock door.wav")
	level_cfg["slam_sound"] = load(CREEPY + "slamming door.wav")
	level_cfg["sting_soft"] = load(THRESH + "STING/STING_03.wav")
	level_cfg["sting_hard"] = load(THRESH + "STING/STING_08.wav")
	level_cfg["hit_sound"] = load(THRESH + "HIT/HIT_02.wav")
	level_cfg["lamp_off_sound"] = fs("484157_fluorescent_flicker")
	level_cfg["ignite_sound"] = sfx(KN + "rpg_audio/Audio/metalLatch.ogg")
	level_cfg["heart_sound"] = load(CREEPY + "strong breathe person.wav")
	level_cfg["scream_sound"] = load(CREEPY + "EVENT SOUNDS 3.wav")
	# the expanded dream (round 2)
	level_cfg["code"] = PackedInt32Array(BN_CODE)
	level_cfg["kura_rect"] = Rect2(BN_KX0, BN_KZ0, BN_KX1 - BN_KX0, BN_KZ1 - BN_KZ0)
	level_cfg["cave_rect"] = Rect2(BN_ROCK.position.x, BN_ROCK.position.y, BN_ROCK.size.x - 0.4, BN_ROCK.size.y)
	level_cfg["ring_sound"] = load(BN_OBJ + "CALLING PHONE SFX.wav")
	level_cfg["dead_line_sound"] = load(BN_OBJ + "NO ANSWER PHONE SFX.wav")
	level_cfg["solved_sound"] = load(BN_OBJ + "PUZZLE SOLVED.wav")
	level_cfg["click_sound"] = sfx(KN + "interface_sounds/Audio/switch_002.ogg")
	level_cfg["dial_sound"] = sfx(KN + "interface_sounds/Audio/tick_002.ogg")
	level_cfg["unlock_sound"] = sfx(KN + "rpg_audio/Audio/doorOpen_2.ogg")
	level_cfg["gust_sound"] = load(PSX_AMB + "AMBIENCE WIND.wav")
	level_cfg["paper_sound"] = sfx(KN + "rpg_audio/Audio/bookFlip3.ogg")
	level_cfg["tape_static"] = load(PSX_AMB + "AMBIENCE WHITE NOISE.wav")
	level_cfg["suzu_sound"] = load(FS + "519190_suzu_bell/suzu_shake.ogg")
	# Hachishaku-sama's voice: a low "po... po... po..." (made here by tools/make_murmurs.py, sound synthesis)
	var po: Array[AudioStream] = []
	for i in 6:
		po.append(load("res://game/assets/made_here/murmurs/hachishaku/hachishaku_po_%02d.wav" % i) as AudioStream)
	level_cfg["po_sounds"] = po
	level_cfg["follower_far_path"] = NodePath("People/FollowerFar")
	level_cfg["plat_y"] = PLAT_Y


# ================================================================================================ round 2 (bn_)
# The expanded dream: the bag at the bus stop, the fallen steps and the board read through the glass, the
# keeper's storehouse, the womb path (the cave), the Custodian, the zones of all of it.

## His Yoake Mart carrier bag on the first chair at the bus stop: a rice ball, a tea, the receipt (lore).
func bn_bag(p: Node3D, chair: Node3D) -> void:
	var b := aabb_of(chair)
	var seat := b.position.y + b.size.y * 0.53
	var c := b.get_center()
	fit(p, BN_YORU + "onigiri.glb", "BagOnigiri", Vector3(c.x + 0.02, seat, c.z - 0.12), 0.1, 30.0)
	fit(p, BN_YORU + "drink_bottle.glb", "BagTea", Vector3(c.x + 0.04, seat, c.z + 0.13), 0.22, 0.0, 1)
	flat_note(p, "Note_receipt", Vector3(c.x - 0.04, seat, c.z + 0.0), 80.0, Vector2(0.07, 0.15), &"binoculars_receipt_ja", 20)
	_lore_use("bag", Vector3(c.x, seat + 0.1, c.z), Vector3(0.5, 0.3, 0.5), false,
		{"prompt_key": &"binoculars_prompt_bag", "use_sound": fs("339961_plastic_bag_rustle")})


## A paper luggage tag hanging on a string from `tie` (parent space), facing `yaw`; written on if `key` is set.
func bn_tag(parent: Node3D, nm: String, tie: Vector3, yaw: float, hang: float, key: StringName = &"", layer: int = 1,
		m: Material = null, size: Vector2 = Vector2(0.07, 0.13)) -> MeshInstance3D:
	var s := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.004, hang, 0.004)
	s.mesh = sm
	s.material_override = hm["string"]
	s.position = tie - Vector3(0, hang * 0.5, 0)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.layers = layer
	add(parent, s, nm + "_String")
	var centre := tie - Vector3(0, hang + size.y * 0.5, 0)
	var paper: MeshInstance3D
	if key != &"":
		paper = note(parent, nm, centre, yaw, size, key, 40, 0.0) as MeshInstance3D
	else:
		paper = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(size.x, size.y, 0.002)
		paper.mesh = bm
		paper.material_override = mats["paper"]
		paper.position = centre
		paper.rotation_degrees = Vector3(0, yaw, 0)
		add(parent, paper, nm)
	if m != null:
		paper.material_override = m
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paper.layers = layer
	for ch: Node in paper.get_children():
		if ch is GeometryInstance3D:
			(ch as GeometryInstance3D).layers = layer
	return paper


## Blank tags hanging from a ceiling at `ceil_y` over the area `r` (x, z), never within 0.35 m of `avoid`.
func bn_tag_cloud(parent: Node3D, nm: String, r: Rect2, ceil_y: float, count: int, hang_min: float, hang_max: float,
		avoid: Array[Vector2] = []) -> void:
	var made := 0
	var tries := 0
	while made < count and tries < count * 20:
		tries += 1
		var q := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		var near := false
		for a: Vector2 in avoid:
			if q.distance_to(a) < 0.35:
				near = true
		if near:
			continue
		bn_tag(parent, "%s%d" % [nm, made], Vector3(q.x, ceil_y, q.y), rng.randf_range(0, 360), rng.randf_range(hang_min, hang_max))
		made += 1


# ------------------------------------------------------------------------------------------------ the fallen steps

func bn_steps_block() -> void:
	var p := node3d(props, "StepsBlock")
	fit(p, TRUNK2, "StepsLog", Vector3(0.2, 0.25, -246.4), 6.2, 94.0)
	fit(p, BOULDER, "StepsRock1", Vector3(-1.4, 0.2, -245.6), 1.2, 30.0)
	fit(p, BOULDER, "StepsRock2", Vector3(1.5, 0.4, -247.3), 1.0, 200.0)
	fit(p, BRANCHES, "StepsBranches", Vector3(0.6, 0.45, -246.9), 1.5, 70.0)
	fit(p, ROOTS, "StepsRoots", Vector3(-1.8, 0.0, -246.7), 1.8, 10.0)
	box_body(p, "StepsWall", Vector3(0, 1.6, -246.1), Vector3(4.6, 3.2, 0.8), L_WALL)
	# the board, nailed to a cedar beside the foot of the fallen steps, facing the way he comes (read with E)
	var t := BN_SIGN_AT
	var r := 0.44
	_trunk(lvl.get_node("Forest"), "SignTrunk", t, r, 11.0, true)
	var face := (Vector2(0.0, -240.5) - t).normalized()
	var yaw := rad_to_deg(atan2(face.x, face.y))
	var sign := note(p, "Note_farsign", Vector3(t.x + face.x * (r + 0.004), 1.45, t.y + face.y * (r + 0.004)), yaw, Vector2(0.42, 0.56), &"binoculars_far_sign_ja", 80, -3.0)
	events["far_sign"] = sign
	var su := use_body(it_root, "SignUse", sign.position + Vector3(face.x, 0, face.y) * 0.1, Vector3(0.5, 0.62, 0.5), yaw)
	interact(su, "Read", {"prompt_key": &"binoculars_prompt_sign", "emit_event": &"bn_sign", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	omni2(p, "SignMoon", Vector3(t.x + face.x * 1.4, 2.6, t.y + face.y * 1.4), Color(0.55, 0.62, 0.85), 0.45, 4.0)
	_marker(markers, "Shot_StepsBlock", Vector3(0.4, 0, -241.0), 0.0)
	_marker(markers, "Shot_FarSign", Vector3(-1.4, 0, -241.6), 30.0)


# ------------------------------------------------------------------------------------------------ the storehouse

func bn_kura() -> void:
	var s := node3d(lvl, "Kura")
	var p := node3d(props, "KuraProps")
	var t := 0.2
	var x0 := BN_KX0
	var x1 := BN_KX1
	var z0 := BN_KZ0
	var z1 := BN_KZ1
	var h := BN_KH
	bn_keepout.append(Rect2(x0 - 1.0, z0 - 0.5, x1 - x0 + 2.0, z1 - z0 + 1.5))
	# white plaster walls; the front with its door, the back with the way into the rock
	slab(s, "FrontW", Vector3(x0 - t * 0.5, 0, z1 - t * 0.5), Vector3(BN_KDOOR.x, h, z1 + t * 0.5), hm["stucco"])
	slab(s, "FrontE", Vector3(BN_KDOOR.y, 0, z1 - t * 0.5), Vector3(x1 + t * 0.5, h, z1 + t * 0.5), hm["stucco"])
	slab(s, "FrontTop", Vector3(BN_KDOOR.x, 2.12, z1 - t * 0.5), Vector3(BN_KDOOR.y, h, z1 + t * 0.5), hm["stucco"], false)
	slab(s, "BackW", Vector3(x0 - t * 0.5, 0, z0 - t * 0.5), Vector3(BN_KBACK.x, h, z0 + t * 0.5), hm["stucco"])
	slab(s, "BackE", Vector3(BN_KBACK.y, 0, z0 - t * 0.5), Vector3(x1 + t * 0.5, h, z0 + t * 0.5), hm["stucco"])
	slab(s, "BackTop", Vector3(BN_KBACK.x, 2.0, z0 - t * 0.5), Vector3(BN_KBACK.y, h, z0 + t * 0.5), hm["stucco"], false)
	slab(s, "SideW", Vector3(x0 - t * 0.5, 0, z0 + t * 0.5), Vector3(x0 + t * 0.5, h, z1 - t * 0.5), hm["stucco"])
	slab(s, "SideE", Vector3(x1 - t * 0.5, 0, z0 + t * 0.5), Vector3(x1 + t * 0.5, h, z1 - t * 0.5), hm["stucco"])
	# a band of dark boards along the bottom outside, the way storehouses are built
	var o := t * 0.5
	slab(s, "BandFW", Vector3(x0 - o - 0.012, 0, z1 + o), Vector3(BN_KDOOR.x, 0.75, z1 + o + 0.012), hm["wood"], false)
	slab(s, "BandFE", Vector3(BN_KDOOR.y, 0, z1 + o), Vector3(x1 + o + 0.012, 0.75, z1 + o + 0.012), hm["wood"], false)
	slab(s, "BandW", Vector3(x0 - o - 0.012, 0, z0 - o), Vector3(x0 - o, 0.75, z1 + o), hm["wood"], false)
	slab(s, "BandE", Vector3(x1 + o, 0, z0 - o), Vector3(x1 + o + 0.012, 0.75, z1 + o), hm["wood"], false)
	slab(s, "Sill", Vector3(BN_KDOOR.x, 0.0, z1 - o), Vector3(BN_KDOOR.y, 0.03, z1 + o), hm["wood"], false)
	slab(s, "Floor", Vector3(x0 + o, 0.0, z0 + o), Vector3(x1 - o, 0.016, z1 - o), hm["planks"], false)
	slab(s, "Ceiling", Vector3(x0 + o, h - 0.1, z0 + o), Vector3(x1 - o, h, z1 - o), hm["roof"], false)
	# the roof: two slopes meeting over the middle (ridge east-west), gables of plaster at the ends
	var zc := (z0 + z1) * 0.5
	var half := (z1 - z0) * 0.5 + 0.6
	var rise := 1.1
	var ridge := h + rise
	var ang := rad_to_deg(atan2(rise, half))
	var slope := Vector2(half, rise).length() + 0.1
	var wx := (x1 - x0) + 1.0
	rbox(s, "RoofS", Vector3((x0 + x1) * 0.5, ridge - rise * 0.5 + 0.06, zc + half * 0.5), Vector3(wx, 0.12, slope), Vector3(ang, 0, 0), hm["roof"], false)
	rbox(s, "RoofN", Vector3((x0 + x1) * 0.5, ridge - rise * 0.5 + 0.1, zc - half * 0.5), Vector3(wx, 0.12, slope), Vector3(-ang, 0, 0), hm["roof"], false)
	for side: Array in [["GableW", x0 - o, x0 + o], ["GableE", x1 - o, x1 + o]]:
		for k in 4:
			var w := (z1 - z0) * 0.5 * (1.0 - k / 4.0)
			slab(s, side[0] + str(k), Vector3(side[1], h + k * rise / 4.0, zc - w), Vector3(side[2], h + (k + 1) * rise / 4.0, zc + w), hm["stucco"], false)
	note(s, "Note_kura", Vector3((BN_KDOOR.x + BN_KDOOR.y) * 0.5, 2.56, z1 + o + 0.004), 0.0, Vector2(0.3, 0.22), &"binoculars_kura_sign_ja", 70, 0.0)
	# the door: a sourced door leaf on a hinge; the dial lock is four painted numbers on it
	var hinge := Vector3(BN_KDOOR.x + 0.04, 0.0, z1)
	var pv := node3d(s, "Door", hinge, 0.0)
	var leaf := _fit_parts(pv, BN_DOOR, "Leaf", Vector3((BN_KDOOR.x + BN_KDOOR.y) * 0.5, 0.012, z1), 2.06, 90.0, 1, BN_LEAF)
	var lb := aabb_of(leaf)
	if lb.size.x > 0.97:
		leaf.scale *= 0.96 / lb.size.x
		lb = aabb_of(leaf)
		leaf.global_position += Vector3((BN_KDOOR.x + BN_KDOOR.y) * 0.5 - lb.get_center().x, 0.012 - lb.position.y, z1 - lb.get_center().z)
		lb = aabb_of(leaf)
	if lb.size.x < 0.95:
		# fill the opening (the leaf alone is narrower than the doorway: a dark gap showed down its sides)
		leaf.global_basis = Basis.from_scale(Vector3(0.955 / lb.size.x, 1.0, 1.0)) * leaf.global_basis
		lb = aabb_of(leaf)
		leaf.global_position.x += (BN_KDOOR.x + BN_KDOOR.y) * 0.5 - lb.get_center().x
		lb = aabb_of(leaf)
	print("kura door leaf ", lb)
	box_body(pv, "LeafBody", lb.get_center() - hinge, lb.size, L_WALL)
	events["kura_door"] = pv
	bn_kura_door_look(leaf)
	bn_kura_doorway(s, z1 + o)
	var font: Font = load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf")
	var front := lb.end.z + 0.004
	var cx := (BN_KDOOR.x + BN_KDOOR.y) * 0.5
	for i in 4:
		var at := Vector3(cx - 0.21 + i * 0.14, 1.28, front)
		var lab := Label3D.new()
		lab.text = "0"
		lab.font = font
		lab.font_size = 80
		lab.pixel_size = 0.001
		lab.modulate = Color(0.86, 0.82, 0.7)
		lab.outline_size = 10
		lab.outline_modulate = Color(0.06, 0.05, 0.04)
		lab.double_sided = false
		lab.position = at - hinge
		add(pv, lab, "Dial%d" % i)
		var u := use_body(pv, "DialUse%d" % i, at - hinge + Vector3(0, 0, 0.04), Vector3(0.12, 0.13, 0.08))
		interact(u, "Dial", {"prompt_key": &"binoculars_prompt_dial", "emit_event": StringName("bn_dial:%d" % i),
			"forbid_flags": PackedStringArray(["bn_kura_open"]), "use_sound": sfx(KN + "interface_sounds/Audio/tick_002.ogg")})
	# inside: the desk with the ledger and the keeper's last page, and a candle somebody lit tonight
	var ix0 := x0 + o
	var ix1 := x1 - o
	var iz0 := z0 + o
	var desk := against(p, PH + "painted_wooden_table/painted_wooden_table.gltf", "Desk", Vector3(ix0, 0.016, -241.4), Vector3(1, 0, 0), 1.25)
	var db := aabb_of(desk)
	var tt := db.end.y
	var dc := db.get_center()
	flat_note(p, "Note_ledger", Vector3(dc.x + 0.05, tt, dc.z - 0.12), 90.0, Vector2(0.24, 0.32), &"binoculars_ledger_ja", 30, hm["paper_old"])
	_lore_use("ledger", Vector3(dc.x + 0.05, tt + 0.06, dc.z - 0.12), Vector3(0.36, 0.14, 0.4))
	flat_note(p, "Note_keeper", Vector3(dc.x + 0.02, tt, dc.z + 0.32), 100.0, Vector2(0.17, 0.23), &"binoculars_keeper_ja", 30, hm["paper_old"])
	_lore_use("keeper", Vector3(dc.x + 0.02, tt + 0.06, dc.z + 0.32), Vector3(0.28, 0.14, 0.3))
	fit(p, PH + "wooden_candlestick/wooden_candlestick.gltf", "KuraCandle", Vector3(dc.x - 0.12, tt, dc.z - 0.48), 0.22, 0.0, 1)
	var cl := omni2(p, "KuraCandleLight", Vector3(dc.x - 0.05, tt + 0.36, dc.z - 0.48), Color(1.0, 0.6, 0.3), 0.85, 5.5)
	events["kura_candle"] = cl
	# the phone on the east wall
	var ph := against(p, PH + "vintage_telephone_wall_clock/vintage_telephone_wall_clock.gltf", "Phone", Vector3(ix1, 1.15, -241.2), Vector3(-1, 0, 0), 0.5, 1, "", false)
	var pb := aabb_of(ph)
	events["kura_phone"] = ph
	var pu := use_body(it_root, "PhoneUse", pb.get_center(), pb.size + Vector3(0.2, 0.15, 0.15))
	interact(pu, "Answer", {"prompt_key": &"binoculars_prompt_phone", "emit_event": &"bn_phone",
		"require_flags": PackedStringArray(["bn_phone_ringing"]), "forbid_flags": PackedStringArray(["bn_phone_done"]),
		"use_sound": sfx(KN + "interface_sounds/Audio/switch_002.ogg")})
	# a cabinet of kept things, each with its tag: a video camera, a radio, a pocket watch, a cassette player
	var cab := against(p, PH + "drawer_cabinet/drawer_cabinet.gltf", "Cabinet", Vector3(ix1, 0.016, -242.9), Vector3(-1, 0, 0), 1.0)
	var cb := aabb_of(cab)
	var ct := cb.end.y
	var items := [[PH + "vintage_video_camera/vintage_video_camera.gltf", "KeptCamera", 0.26, -0.32, 70.0],
		[PH + "vintage_radio_transceiver/vintage_radio_transceiver.gltf", "KeptRadio", 0.28, -0.02, 95.0],
		[PH + "vintage_pocket_watch/vintage_pocket_watch.gltf", "KeptWatch", 0.07, 0.2, 20.0],
		[CASSETTE, "KeptCassette", 0.16, 0.36, 110.0]]
	var cz := cb.get_center().z
	for e: Array in items:
		var z := clampf(cz + float(e[3]) * cb.size.z, cb.position.z + 0.08, cb.end.z - 0.08)
		fit(p, e[0], e[1], Vector3(cb.get_center().x + 0.02, ct, z), e[2], e[4])
		bn_tag(p, String(e[1]) + "Tag", Vector3(cb.position.x - 0.006, ct - 0.015, z), -90.0, 0.05, &"binoculars_tag_item_ja")
	# the rest of the room: shelves, a bookcase, a suitcase, a rucksack, an umbrella, baskets
	against(p, PH + "painted_wooden_shelves/painted_wooden_shelves.gltf", "Shelves", Vector3(-15.0, 0.016, iz0), Vector3(0, 0, 1), 1.5)
	against(p, PH + "wooden_bookshelf_worn/wooden_bookshelf_worn.gltf", "Bookcase", Vector3(-11.0, 0.016, iz0), Vector3(0, 0, 1), 1.6)
	standing(p, PH + "vintage_suitcase/vintage_suitcase.gltf", "Suitcase", Vector3(-10.75, 0.016, -239.75), 0.55, 80.0, -1)
	standing(p, BN_PP + "backpack/backpack.glb", "Rucksack", Vector3(-15.35, 0.016, -239.75), 0.5, 160.0, 1)
	fit(p, BN_PP + "closed_umbrella/closed_umbrella.glb", "Umbrella", Vector3(-14.7, 0.016, -239.6), 0.9, 15.0, -1)
	standing(p, PH + "wicker_basket_01/wicker_basket_01.gltf", "Basket1", Vector3(-14.1, 0.016, -243.2), 0.45, 20.0, -1)
	standing(p, PH + "wicker_basket_01/wicker_basket_01.gltf", "Basket2", Vector3(-12.0, 0.016, -243.25), 0.4, 70.0, -1)
	# paper tags hanging from the ceiling beams, all blank (kept the doorway and the path to the back clear)
	bn_tag_cloud(p, "KuraTag", Rect2(ix0 + 0.3, iz0 + 0.3, (ix1 - ix0) - 0.6, (z1 - o - iz0) - 0.6), h - 0.1, 16, 0.25, 0.5)
	_marker(markers, "Shot_KuraFront", Vector3(-12.4, 0, -235.2), 8.0)
	_marker(markers, "Shot_KuraDoor", Vector3(-13.0, 0, -237.9), 0.0)
	_marker(markers, "Shot_KuraIn", Vector3(-11.4, 0, -239.7), 55.0)
	_marker(markers, "Shot_KuraIn2", Vector3(-14.2, 0, -240.2), -70.0)
	_marker(cps, "Kura", Vector3(-12.8, 0, -240.0), 20.0)


# ------------------------------------------------------------------------------------------------ the womb path

func _bn_cave_open(i: int, j: int) -> bool:
	var c := Vector2(i + 0.5, j + 0.5)
	for r: Rect2 in BN_CAVE:
		if r.has_point(c):
			return true
	return false


## The rock's height over one cell: blocky, 4.8 to 6.0 m (taller than the exit's ceiling everywhere).
func _bn_rock_h(i: int, j: int) -> float:
	var n := 0.5 + 0.5 * sin(i * 0.41 + j * 0.27) * cos(j * 0.23 - i * 0.17)
	var h := 4.8 + 0.6 * floorf(n * 2.99)
	if i >= int(BN_RAMP_X) - 1 and j >= -268 and j < -262:
		h = maxf(h, PLAT_Y + BN_CEIL + 0.6)  # beside the exit that climbs to the terrace
	return h


func bn_cave() -> void:
	var s := node3d(lvl, "Cave")
	var p := node3d(props, "CaveProps")
	bn_keepout.append(BN_ROCK)
	var i0 := int(BN_ROCK.position.x)
	var i1 := int(BN_ROCK.end.x)
	var j0 := int(BN_ROCK.position.y)
	var j1 := int(BN_ROCK.end.y)
	# the rock: closed cells near a corridor or on the block's edge (the rest is never seen), rows merged
	var n := 0
	for j in range(j0, j1):
		var i := i0
		while i < i1:
			var need := not _bn_cave_open(i, j) and (j == j0 or j == j1 - 1 or i == i0 or i == i1 - 1 or _bn_near_cave(i, j))
			if not need:
				i += 1
				continue
			var hgt := _bn_rock_h(i, j)
			var a := i
			while i < i1 and not _bn_cave_open(i, j) and is_equal_approx(_bn_rock_h(i, j), hgt) \
					and (j == j0 or j == j1 - 1 or i == i0 or i == i1 - 1 or _bn_near_cave(i, j)):
				i += 1
			slab(s, "Rock%d" % n, Vector3(a, 0, j), Vector3(i, hgt, j + 1), hm["cave"], false)
			n += 1
	# floors and ceilings of the corridors: one slab per row of open cells (no overlaps); the exit climbs
	for j in range(j0, j1):
		var i := i0
		while i < i1:
			if not _bn_cave_open(i, j) or (i >= int(BN_RAMP_X) and j >= -266 and j < -264):
				i += 1
				continue
			var a := i
			while i < i1 and _bn_cave_open(i, j) and not (i >= int(BN_RAMP_X) and j >= -266 and j < -264):
				i += 1
			slab(s, "Floor%d" % n, Vector3(a, 0.0, j), Vector3(i, 0.02, j + 1), hm["cave"], false)
			slab(s, "Ceil%d" % n, Vector3(a, BN_CEIL, j), Vector3(i, BN_CEIL + 0.15, j + 1), hm["cave"], false)
			n += 1
	var run := -9.0 - BN_RAMP_X
	var ang := rad_to_deg(atan2(PLAT_Y, run))
	var len := Vector2(run, PLAT_Y).length()
	var mid := Vector3((BN_RAMP_X - 9.0) * 0.5, PLAT_Y * 0.5, -265.0)
	rbox(s, "RampFloor", mid + Vector3(0, -0.04, 0), Vector3(len + 0.05, 0.1, 2.0), Vector3(0, 0, ang), hm["cave"], false)
	rbox(s, "RampCeil", mid + Vector3(0, BN_CEIL + 0.07, 0), Vector3(len + 0.05, 0.15, 2.0), Vector3(0, 0, ang), hm["cave"], false)
	ramp(s, "RampCol", Vector3(BN_RAMP_X, 0.0, -265.0), Vector3(-9.0, PLAT_Y, -265.0), 2.0)
	print("cave: ", n, " slabs")
	# light: a crack of moon over the second fork, the mouth onto the shrine
	events["crack_light"] = omni2(s, "CrackLight", Vector3(-23.0, 2.35, -253.0), Color(0.5, 0.58, 0.82), 0.7, 5.0)
	omni2(s, "MouthLight", Vector3(-8.4, PLAT_Y + 2.2, -265.0), Color(0.5, 0.58, 0.82), 0.8, 6.5)
	# the first dead end (west): shoes lined up in pairs; a ledge with a tape only the glass shows
	for k in 4:
		if k == 2:
			# a child's shoe on its own (a photo scan: heavy, so it is drawn only close up)
			var cs := _fit_parts(p, BN_CHILD_SHOE, "ChildShoe", Vector3(-27.5 + k * 0.5, 0.02, -253.5), 0.17, 200.0, -1, "Object_4|Object_5|Object_6|Object_7")
			print("child shoe ", aabb_of(cs))
			for c: Node in cs.find_children("*", "MeshInstance3D", true, false):
				(c as GeometryInstance3D).visibility_range_end = 9.0
			continue
		fit(p, BN_PP + "shoes/shoes.glb", "Shoes%d" % k, Vector3(-27.5 + k * 0.5, 0.02, -253.62), 0.3, 180.0)
	var ledge := fit(p, BOULDER, "Ledge", Vector3(-27.35, 0.0, -252.55), 0.85, 40.0)
	var lt := aabb_of(ledge).end.y
	var tape := fit(p, CASSETTE, "SecretTape", Vector3(-27.35, lt - 0.03, -252.55), 0.16, 30.0)
	events["secret_tape"] = tape
	var su := use_body(it_root, "SecretUse", Vector3(-27.35, lt + 0.05, -252.55), Vector3(0.4, 0.25, 0.4))
	interact(su, "Play", {"prompt_key": &"binoculars_prompt_listen", "emit_event": &"bn_secret",
		"forbid_flags": PackedStringArray(["bn_secret_done"]),
		"set_flags": PackedStringArray(["bn_secret_done"]), "use_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg")})
	# the second dead end (north of the first fork): a cloud of blank tags
	bn_tag_cloud(p, "DeadTag", Rect2(-13.8, -261.8, 1.6, 4.6), BN_CEIL, 34, 0.4, 1.2)
	# the red ribbon at the mouth of the way to the keeping place
	var rbn := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.05, 0.36, 0.004)
	rbn.mesh = rm
	rbn.material_override = hm["ribbon"]
	rbn.position = Vector3(-21.994, 1.05, -266.55)
	rbn.rotation_degrees = Vector3(0, 90.0, -8.0)
	add(p, rbn, "CaveRibbon")
	# the keeping place: tags hanging close together, one written on (the kept tag, it glows a little)
	var kept_at := Vector3(-26.6, BN_CEIL, -274.3)
	var kept_hang := 0.72
	bn_tag_cloud(p, "KeepTag", Rect2(-30.6, -276.6, 6.2, 5.2), BN_CEIL, 46, 0.3, 1.25, [Vector2(kept_at.x, kept_at.z)] as Array[Vector2])
	var kt := bn_tag(p, "KeptTag", kept_at, 90.0, kept_hang, &"binoculars_kept_ja", 1, hm["kept"], Vector2(0.09, 0.16))
	events["kept_tag"] = kt
	_lore_use("binoculars_kept", kt.position + Vector3(0.05, 0, 0), Vector3(0.25, 0.3, 0.3), false,
		{"prompt_key": &"binoculars_prompt_tag", "set_flags": PackedStringArray(["run_kept_binoculars"]), "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip3.ogg")})
	_marker(markers, "Shot_CaveIn", Vector3(-13.0, 0, -244.6), 0.0)
	_marker(markers, "Shot_CaveJ1", Vector3(-13.0, 0, -250.0), 30.0)
	_marker(markers, "Shot_D1", Vector3(-24.6, 0, -253.0), 90.0)
	_marker(markers, "Shot_D2", Vector3(-13.0, 0, -255.0), 0.0)
	_marker(markers, "Shot_J3", Vector3(-23.0, 0, -262.0), 0.0)
	_marker(markers, "Shot_Keep", Vector3(-23.0, 0, -272.6), 90.0)
	_marker(markers, "Shot_Ramp", Vector3(-22.0, 0, -265.0), -90.0)
	_marker(markers, "Shot_Mouth", Vector3(-3.0, PLAT_Y, -263.0), 100.0)
	_marker(markers, "Shot_Rock", Vector3(-6.0, 0, -229.0), 40.0)
	_marker(cps, "CaveMid", Vector3(-23.0, 0, -253.0), 0.0)
	_marker(cps, "Platform", Vector3(-7.0, PLAT_Y, -265.0), -90.0)


func _bn_near_cave(i: int, j: int) -> bool:
	for dj in range(-2, 3):
		for di in range(-2, 3):
			if _bn_cave_open(i + di, j + dj):
				return true
	return false


# ------------------------------------------------------------------------------------------------ the Custodian

## The Custodian: The Wrapped (itch, CC0), the same long wrapped thing as everywhere in the game, standing
## still in its watchful idle (its own clip, core JHCreatureAnimator), paper tags hanging from it.
func bn_custodian(parent: Node3D, nm: String, at: Vector3, yaw: float, layer: int) -> Node3D:
	var a := node3d(parent, nm, at, yaw)
	var _layer := layer  # (every Custodian here is on the normal layer)
	_custodian_body(a)
	# tied on its front (its body stands about 0.33 m behind the node; the clasped hands are 1.43 m up)
	var spots := [Vector3(-0.1, 1.08, BN_CUST_FRONT), Vector3(0.09, 1.0, BN_CUST_FRONT), Vector3(0.0, 0.92, BN_CUST_FRONT),
		Vector3(-0.2, 1.28, BN_CUST_FRONT - 0.03), Vector3(0.2, 1.3, BN_CUST_FRONT - 0.03), Vector3(-0.1, 1.66, BN_CUST_FRONT - 0.02),
		Vector3(0.15, 0.8, BN_CUST_FRONT), Vector3(-0.17, 0.84, BN_CUST_FRONT)]
	for i in spots.size():
		bn_tag(a, "Tag%d" % i, spots[i], rng.randf_range(-20.0, 20.0), rng.randf_range(0.04, 0.16), &"", layer)
	return a


const BN_CUST_FRONT := -0.17  # the front of The Wrapped's body (node space, z)
const BN_CUST_HANDS := Vector3(-0.04, 1.36, -0.14)  # just under its clasped hands (its watchful idle)


## A cold, faint light on the Custodian where it stands, so it shows in the dark.
func bn_glass_light(parent: Node3D, at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.74, 0.85)
	l.light_energy = 0.9
	l.omni_range = 4.0
	l.light_cull_mask = 0xFFFFF & ~(1 << 9)
	l.position = at
	add(parent, l, "GlassLight")


func bn_custodians() -> void:
	var ppl := lvl.get_node("People") as Node3D
	var g := 1
	var ca := bn_custodian(ppl, "CustodianGlass", Vector3(0.9, PLAT_Y, -255.4), 0.0, g)
	bn_glass_light(ca, Vector3(0, 2.6, 1.4))
	events["cust_glass"] = ca
	var cb := bn_custodian(ppl, "CustodianKeep", Vector3(-30.0, 0.0, -274.0), 90.0, g)
	bn_glass_light(cb, Vector3(0, 2.2, 1.2))
	events["cust_keep"] = cb
	var cr := bn_custodian(ppl, "CustodianReal", Vector3(6.5, 0.0, 10.6), -90.0, 1)
	events["cust_real"] = cr
	# what it holds at the very end: the omamori hanging from its folded hands, a tag tied to the cord
	var held := fit(cr, BN_OMAMORI, "HeldBinoculars", cr.global_position + cr.global_basis * BN_CUST_HANDS, 0.12, 0.0, -1, null, "", Vector3(90, 0, 0))
	held.visible = false
	var htag := bn_tag(cr, "HeldTag", BN_CUST_HANDS + Vector3(0.05, -0.06, 0.03), 0.0, 0.1, &"binoculars_kept_ja", 1, null, Vector2(0.06, 0.11))
	htag.visible = false
	(cr.get_node("HeldTag_String") as Node3D).visible = false
	events["held_binoculars"] = held
	events["held_tag"] = htag
	# where it waits up the road at the end, and where the girl stands in the cave
	_marker(markers, "CustRoad", Vector3(0.4, 0.0, -13.5), 0.0)
	var spots := lvl.get_node("GirlSpots")
	var cp := props.get_node("CaveProps") as Node3D
	for e: Array in BN_CAVE_GUIDES:
		_marker(spots, e[0], e[1], 0.0)
		# the candle somebody lit for him on the floor in front of her (its flame is lit when she is there)
		var cc: Vector3 = e[2]
		var cn := fit(cp, PH + "wooden_candlestick/wooden_candlestick.gltf", "Candle" + String(e[0]), cc, 0.22, 0.0, 1)
		var top := aabb_of(cn).end.y
		var cf := omni2(cp, "Flame" + String(e[0]), Vector3(cc.x, top + 0.06, cc.z), Color(1.0, 0.6, 0.3), 0.0, 4.5)
		cf.light_cull_mask = 0xFFFFF & ~(1 << 9)
	_marker(markers, "Shot_Cust", Vector3(0.6, PLAT_Y, -250.6), 0.0)


func bn_zones() -> void:
	var z := lvl.get_node("Zones") as Node3D
	zone2(z, "bn_kura_front", Vector3(-14.6, 0, -238.9), Vector3(-11.4, 3, -236.2))
	zone2(z, "cp_Kura", Vector3(-15.7, 0, -243.6), Vector3(-10.3, 3, -239.5))
	zone2(z, "bn_kura_in", Vector3(-15.6, 0, -243.5), Vector3(-10.4, 3, -239.6))
	zone2(z, "bn_cave_in", Vector3(-14, 0, -247.5), Vector3(-12, 3, -244.4))
	zone2(z, "bn_cave_j1", Vector3(-14, 0, -254), Vector3(-12, 3, -252))
	zone2(z, "bn_cave_j2", Vector3(-24, 0, -254), Vector3(-22, 3, -252))
	zone2(z, "cp_CaveMid", Vector3(-24, 0, -254), Vector3(-21.5, 3, -252))
	zone2(z, "bn_cave_d1", Vector3(-28, 0, -254), Vector3(-25, 3, -252))
	zone2(z, "bn_cave_d2", Vector3(-14, 0, -262), Vector3(-12, 3, -257.5))
	zone2(z, "bn_cave_j3", Vector3(-24, 0, -266), Vector3(-22, 3, -262.5))
	zone2(z, "bn_keep", Vector3(-31, 0, -277), Vector3(-24.4, 3, -271))
	zone2(z, "bn_cave_ramp", Vector3(-18, 0, -266), Vector3(-15, 3.5, -264))
	zone2(z, "bn_cave_mouth", Vector3(-11.6, 0.6, -266), Vector3(-9.3, PLAT_Y + 3.0, -264))


# ------------------------------------------------------------------------------------------------ round 3: doors, Japan, blood

## The storehouse door: the sourced door leaf dressed as an old, heavy kura door: dark weathered boards
## (Poly Haven old_wood_floor) and rusted iron fittings (rusty_metal_02). Object-space texturing, so the
## grain does not slide across the boards while the door swings open.
func bn_kura_door_look(leaf: Node3D) -> void:
	var s := 1.0
	for c: Node in leaf.find_children("*", "MeshInstance3D", true, false):
		s = (c as MeshInstance3D).global_transform.basis.get_scale().x
		break
	var wood := pbr2("m_k_kura_door", PH + "old_wood_floor/", "old_wood_floor", 1.0, Color(0.36, 0.3, 0.25))
	wood.uv1_world_triplanar = false
	wood.uv1_scale = Vector3.ONE * 1.1 * s
	wood = mat2("m_k_kura_door", wood) as StandardMaterial3D
	var iron := pbr2("m_k_kura_iron", PH + "rusty_metal_02/", "rusty_metal_02", 1.0, Color(0.5, 0.42, 0.36))
	iron.uv1_world_triplanar = false
	iron.uv1_scale = Vector3.ONE * 2.5 * s
	iron = mat2("m_k_kura_iron", iron) as StandardMaterial3D
	lvl.set_editable_instance(leaf, true)  # or the material changes inside the model are not saved
	for c: Node in leaf.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var on := m.resource_name if m != null else ""
			mi.set_surface_override_material(i, wood if on == "metal-DarkGrey" else iron)


## Round the storehouse doorway: the thick stepped plaster surround kura doors have (two steps), and a dark
## timber lintel over the opening. Room-shell trim only (slabs with sourced textures). `face`: the outer wall face.
func bn_kura_doorway(s: Node3D, face: float) -> void:
	var a := BN_KDOOR.x + 0.01  # 1 cm into the opening: no face shared with the dark band or the sill
	var b := BN_KDOOR.y - 0.01
	var top := 2.12
	var plaster := hm["stucco"] as Material
	# outer step: wide and shallow
	slab(s, "SurroundW", Vector3(a - 0.3, 0.0, face), Vector3(a, top + 0.3, face + 0.05), plaster, false)
	slab(s, "SurroundE", Vector3(b, 0.0, face), Vector3(b + 0.3, top + 0.3, face + 0.05), plaster, false)
	slab(s, "SurroundTop", Vector3(a, top, face), Vector3(b, top + 0.3, face + 0.05), plaster, false)
	# inner step: narrower, standing further out
	slab(s, "Surround2W", Vector3(a - 0.14, 0.0, face + 0.05), Vector3(a, top + 0.14, face + 0.11), plaster, false)
	slab(s, "Surround2E", Vector3(b, 0.0, face + 0.05), Vector3(b + 0.14, top + 0.14, face + 0.11), plaster, false)
	slab(s, "Surround2Top", Vector3(a, top, face + 0.05), Vector3(b, top + 0.14, face + 0.11), plaster, false)
	# the timber lintel under the plaster, at the top of the opening
	slab(s, "Lintel", Vector3(a, top - 0.04, face - 0.19), Vector3(b, top, face + 0.112), hm["roof"], false)
	slab(s, "LintelFront", Vector3(a, top - 0.13, face - 0.05), Vector3(b, top - 0.04, face + 0.112), hm["roof"], false)


## A thin painted board with text: a sourced texture for the board, JHLocaleLabel3D for the words (Japanese).
## `at`: the middle of the board's back, on the surface it is fixed to; `yaw`: the way it faces.
func bn_board(parent: Node3D, nm: String, at: Vector3, yaw: float, size: Vector2, thick: float, m: Material,
		key: StringName, ink: Color, px: int, font: Font = null) -> MeshInstance3D:
	var bd := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y, thick)
	bd.mesh = bm
	bd.material_override = m
	bd.rotation_degrees = Vector3(0, yaw, 0)
	bd.position = at + Basis.from_euler(bd.rotation) * Vector3(0, 0, thick * 0.5 + 0.002)
	add(parent, bd, nm)
	var lab := scripted(Label3D.new(), "res://addons/jhorror_core/ui/locale_label_3d.gd", {"key": key, "locale": "ja"}) as Label3D
	lab.font = font if font != null else load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf") as Font
	lab.font_size = px
	lab.pixel_size = 0.001
	lab.modulate = ink
	lab.outline_size = 0
	lab.shaded = true
	lab.double_sided = false
	lab.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	lab.line_spacing = -2.0
	lab.position = Vector3(0, 0, thick * 0.5 + 0.0015)
	add(bd, lab, "Writing")
	return bd


## Things that say "Japan" at the road end and the shrine: the bus stop post with its name plate and
## timetable, a bear warning on the pole, the shrine's name plaque, the word on the offering box.
func bn_japan() -> void:
	var p := lvl.get_node("Props/Trailhead") as Node3D
	var sp := lvl.get_node("Props/ShrineProps") as Node3D
	var plate := pbr2("m_k_sign_plate", PH + "plastered_wall_02/", "plastered_wall_02", 2.0, Color(0.95, 0.95, 0.93))
	var yellow := pbr2("m_k_sign_yellow", PH + "plastered_wall_02/", "plastered_wall_02", 2.0, Color(1.0, 0.8, 0.22))
	var noto := load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf") as Font
	var klee := load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf") as Font
	# the bus stop: a wooden post (the pole model's small pole, alone) by the first chair, facing the road
	var post := _fit_parts(p, PH + "modular_electricity_poles/modular_electricity_poles.gltf", "BusPost", Vector3(4.75, 0.0, 7.75), 2.5, 0.0, 1, "pole_small")
	var pb := aabb_of(post)
	print("bus post ", pb)
	box_body(p, "BusPost_Body", Vector3(pb.get_center().x, 1.25, pb.get_center().z), Vector3(pb.size.x, 2.5, pb.size.z), L_WALL)
	var west := Vector3(pb.position.x, 0.0, pb.get_center().z)
	bn_board(p, "BusStopSign", west + Vector3(0, 2.18, 0), -90.0, Vector2(0.46, 0.3), 0.02, plate, &"binoculars_busstop_name",
		Color(0.06, 0.16, 0.42), 58, noto)
	bn_board(p, "BusTimetable", west + Vector3(0, 1.5, 0), -90.0, Vector2(0.26, 0.5), 0.012, plate, &"binoculars_busstop_times",
		Color(0.08, 0.08, 0.1), 33, noto)
	# the bear warning, on the pole's side that faces the way in
	var pole_b := aabb_of(p.get_node("Pole").find_child("preset_03_pole", true, false))
	print("pole trunk ", pole_b)
	bn_board(p, "BearSign", Vector3(pole_b.get_center().x + minf(pole_b.size.x, pole_b.size.z) * 0.5, 2.42, pole_b.get_center().z), 90.0, Vector2(0.36, 0.22), 0.01, yellow, &"binoculars_bear_sign",
		Color(0.05, 0.04, 0.03), 46, noto)
	# the shrine's name plaque (gaku) under the front gable, gold letters on dark wood
	var yb := PLAT_Y + 0.35
	bn_board(lvl.get_node("Shrine") as Node3D, "Plaque", Vector3(0, yb + 2.5, -266.0), 0.0, Vector2(0.34, 0.78), 0.03, hm["roof"],
		&"binoculars_shrine_plaque", Color(0.85, 0.68, 0.32), 140, klee)
	# 奉納 painted on the offering box's front
	var bx := aabb_of(sp.get_node("OfferingBox"))
	var lab := scripted(Label3D.new(), "res://addons/jhorror_core/ui/locale_label_3d.gd", {"key": &"binoculars_offering_box", "locale": "ja"}) as Label3D
	lab.font = klee
	lab.font_size = 110
	lab.pixel_size = 0.001
	lab.modulate = Color(0.85, 0.82, 0.74)
	lab.outline_size = 0
	lab.shaded = true
	lab.double_sided = false
	lab.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	lab.position = Vector3(bx.get_center().x, bx.position.y + bx.size.y * 0.55, bx.end.z + 0.004)
	add(sp, lab, "OfferingWord")
	# an old oden stall left at the road end past the chairs, gone to moss
	var od := standing(p, BN_ODEN, "OdenStall", Vector3(6.9, 0.0, 15.6), 2.6, -90.0, -1)
	print("oden stall ", aabb_of(od))
	_marker(markers, "Shot_Oden", Vector3(3.0, 0, 13.0), -120.0)
	_marker(markers, "Shot_BusPost", Vector3(2.4, 0, 7.8), -90.0)
	_marker(markers, "Shot_Plaque", Vector3(0.0, PLAT_Y, -261.0), 0.0)


## Writing in blood that has run (blood_words; Japanese, one line). `px`: its old label size (letters
## px * 2.2 mm high); `chars`, `drip_h` and `seed_v` are no longer used (the drips are in the image).
func bn_blood(parent: Node3D, nm: String, key: StringName, at: Vector3, yaw: float, px: int, _chars: int, _drip_h: float, _seed_v: float) -> void:
	blood_words(parent, nm, key, at, yaw, px * 0.0022)


## Two warnings in blood: over the way into the rock at the back of the storehouse ("don't look back"), and
## on the rock in the first stretch of the womb path ("give it back").
func bn_blood_all() -> void:
	var s := lvl.get_node("Kura") as Node3D
	bn_blood(s, "BloodLookBack", &"binoculars_blood_lookback", Vector3(-13.0, 2.34, BN_KZ0 + 0.1), 0.0, 80, 5, 0.26, 3.0)
	bn_blood(lvl.get_node("Cave") as Node3D, "BloodGiveBack", &"binoculars_blood_giveback", Vector3(-14.0, 1.6, -248.6), 90.0, 130, 4, 0.9, 7.0)
	_marker(markers, "Shot_BloodKura", Vector3(-13.0, 0, -241.2), 0.0)
	_marker(markers, "Shot_BloodCave", Vector3(-12.5, 0, -246.4), 34.0)


# ------------------------------------------------------------------------------------------------ round 4: the shrine path
# The second download round (docs/NEW_ASSETS_27DEC.md, "The Binoculars"): the mountain path is now an old shrine
# approach. A bus shelter at the road end, a big red gate where the path starts, kōshin stones, a hokora and a
# jizo hut along the way, graves off the north bank, a small shrine at the camp, a row of red torii over a paved
# approach up to the steps, stone lanterns, the old torii, komainu and foxes at the top, a bell pavilion, the
# offering box and paper lanterns at the shrine. Placed after the forest is grown (the forest stays as it was);
# forest trunks and undergrowth that stand where these go are taken out. Draws no random numbers.

const BN_TORII := SF + "torii_gate/scene.gltf"
const BN_OLD_TORII := SF + "old_torii/scene.gltf"
const BN_GATE := SF + "japanese_shrine_hall/scene.gltf"  # (named "shrine hall": it is a big roofed torii with a plaque)
const BN_TORO1 := SF + "toro_lantern_01/scene.gltf"
const BN_TORO2 := SF + "toro_lantern_02/scene.gltf"
const BN_SHORO := SF + "japanese_shrine_greeng/scene.gltf"
const BN_SHORO_PARTS := "skk*|Kolocol*|stone_001*|wood_00*"  # its bell pavilion alone (not the long gallery)
const BN_KOMAINU := SF + "komainu_scan/scene.gltf"
const BN_FOX := SF + "fox_statues_scan/scene.gltf"
const BN_SMALL_SHRINE := SF + "small_shrine_scan/scene.gltf"
const BN_HOKORA := SF + "hokora/scene.gltf"
const BN_KOSHIN := SF + "koshinto_stones_scan/scene.gltf"
const BN_JIZO := SF + "jizo_shrine/scene.gltf"
const BN_GRAVES := SF + "japanese_cemetery/scene.gltf"
const BN_BUS := SF + "kyoto_bus_stop/scene.gltf"
const BN_BUS_PARTS := "Object018*|Box010*|Object019*|Object02*|Object030*|Object031*|Lamp*|Object033_Material #66*|Object059_Material #66*"
const BN_CHOCHIN := SF + "paper_lantern/scene.gltf"
const BN_SAISEN := SF + "saisen_box/saisen_box_lite.glb"
const BN_TORII_W := 6.6  # the torii over the approach: pillars at +-0.2125 of the width (measured)
const BN_TORII_PF := 0.425
const BN_KOMAINU_TURN := 0.0  # the scan's lion faces this far off its +Z

var bn_free: Array = []  # [node, body or null, centre (x, z), radius]: forest pieces that may be taken out
var bn_pav_floor: Vector3 = Vector3.ZERO  # where the girl stands in the bell pavilion


func bn_assets() -> void:
	bn_index_forest()
	var p := node3d(props, "ShrinePath")
	bn_trailhead(p)
	bn_wayside(p)
	bn_sando(p)
	bn_platform(p)
	bn_village(p)
	for n: Node in p.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.visibility_range_end <= 0.0:
			mi.visibility_range_end = 48.0
			mi.visibility_range_end_margin = 4.0


## Every forest trunk (random ones only, never a charm's or the sign's) and every piece of undergrowth.
func bn_index_forest() -> void:
	var f := lvl.get_node("Forest")
	for c: Node in f.get_children():
		var nm := String(c.name)
		if nm.ends_with("_Body") or not (c is Node3D):
			continue
		var head := nm.left(1)
		var random_tree := (head == "T" or head == "G") and nm.substr(1).is_valid_int()
		if not random_tree and not (nm.begins_with("Fallen") and nm.substr(6).is_valid_int()):
			continue
		var b := aabb_of(c)
		var body := f.get_node_or_null(nm + "_Body")
		bn_free.append([c, body, Vector2(b.get_center().x, b.get_center().z), minf(maxf(b.size.x, b.size.z) * 0.5, 0.9) if random_tree else maxf(b.size.x, b.size.z) * 0.5])
	for c: Node in lvl.get_node("Undergrowth").get_children():
		if c is Node3D:
			var b := aabb_of(c)
			bn_free.append([c, null, Vector2(b.get_center().x, b.get_center().z), maxf(b.size.x, b.size.z) * 0.4])


## Take out forest pieces within `r` of (x, z) `at`; `trees` false: only undergrowth and fallen logs.
func bn_clear(at: Vector2, r: float, trees: bool = true) -> void:
	for e: Array in bn_free:
		if e[0] == null:
			continue
		var n := e[0] as Node
		var is_tree := String(n.name).left(1) in ["T", "G"]
		if is_tree and not trees:
			continue
		if (e[2] as Vector2).distance_to(at) < r + float(e[3]):
			n.get_parent().remove_child(n)
			n.free()
			e[0] = null
			if e[1] != null:
				var body := e[1] as Node
				body.get_parent().remove_child(body)
				body.free()
				e[1] = null


## Take out forest pieces inside a rectangle turned `yaw` (half sizes hx across, hz along) round `at`.
func bn_clear_box(at: Vector2, yaw_deg: float, hx: float, hz: float, trees: bool = true) -> void:
	var a := deg_to_rad(yaw_deg)
	var along := Vector2(sin(a), cos(a))
	var across := Vector2(cos(a), -sin(a))
	for e: Array in bn_free:
		if e[0] == null:
			continue
		var n := e[0] as Node
		if String(n.name).left(1) in ["T", "G"] and not trees:
			continue
		var d := (e[2] as Vector2) - at
		var r := float(e[3])
		if absf(d.dot(across)) < hx + r and absf(d.dot(along)) < hz + r:
			n.get_parent().remove_child(n)
			n.free()
			e[0] = null
			if e[1] != null:
				var body := e[1] as Node
				body.get_parent().remove_child(body)
				body.free()
				e[1] = null


## A model sized by its own (unturned) measure, bottom-centre on `at`, then turned `yaw` about that point.
## `parts`: only these meshes ("a*|b"); `hide`: these meshes hidden. Returns the pivot (the model is "Model").
func bn_put(parent: Node3D, path: String, nm: String, at: Vector3, size_m: float, yaw: float, axis: int = -1,
		parts: String = "", hide: PackedStringArray = PackedStringArray()) -> Node3D:
	var pv := node3d(parent, nm, at, 0.0)
	if hide.is_empty():
		_fit_parts(pv, path, "Model", at, size_m, 0.0, axis, parts)
	else:
		bn_fit_hide(pv, path, at, size_m, axis, hide)
	pv.rotation_degrees.y = yaw
	return pv


func bn_fit_hide(parent: Node3D, path: String, at: Vector3, size_m: float, axis: int, hide: PackedStringArray) -> Node3D:
	var n := instance(parent, path, "Model", Vector3.ZERO, 0.0, 1.0)
	lvl.set_editable_instance(n, true)
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		(c as Node3D).visible = not (String(c.name) in hide)
	var b := aabb_of(n)
	var dim := maxf(b.size.x, maxf(b.size.y, b.size.z)) if axis < 0 else b.size[axis]
	n.scale = Vector3.ONE * (size_m / maxf(dim, 0.000001))
	b = aabb_of(n)
	n.global_position += at - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	return n


## Yaw (degrees) that turns a model's front (+Z) from `from` toward `to` (x, z).
func bn_face(from: Vector2, to: Vector2) -> float:
	return rad_to_deg(atan2(to.x - from.x, to.y - from.y))


## A torii across the way at `at` (x, z), the way running along `dir`: a model `w` wide whose pillars stand at
## +-`pf` / 2 of its width; each pillar gets a body. Trees in the way of its beam are taken out.
func bn_torii(parent: Node3D, nm: String, path: String, at: Vector3, dir: Vector2, w: float, pf: float, parts: String = "",
		pillar: float = 0.46, deep: float = 0.46) -> Node3D:
	var yaw := rad_to_deg(atan2(dir.x, dir.y))
	var pv := bn_put(parent, path, nm, at, w, yaw, 0, parts)
	var a := deg_to_rad(yaw)
	var across := Vector3(cos(a), 0, -sin(a))
	for s: float in [-1.0, 1.0]:
		var c := at + across * (w * pf * 0.5 * s)
		box_body(parent, "%s_Pillar%s" % [nm, "W" if s < 0 else "E"], Vector3(c.x, at.y + 1.6, c.z), Vector3(pillar, 3.2, deep), L_WALL, yaw)
		bn_clear(Vector2(c.x, c.z), 0.8, false)
	bn_clear_box(Vector2(at.x, at.z), yaw, w * 0.5 + 0.2, 0.9)
	# a charm's trunk must never stand in its beam (those cannot be moved): say so if one does
	var keep: Array[String] = ["SignTrunk", "RibbonTrunk"]
	for i in 16:
		keep.append("Charm%dTrunk" % i)
	for t: String in keep:
		var tn := lvl.get_node_or_null("Forest/" + t)
		if tn == null:
			continue
		# the trunk (its boughs are overhead), not the whole tree
		var tw := float(bn_trunk_r.get(t, 0.4)) * 2.0
		var tp := (tn as Node3D).global_position
		var d := Vector2(tp.x - at.x, tp.z - at.z)
		var along := Vector2(dir).normalized()
		if absf(d.dot(along)) < 0.4 + tw * 0.5 and absf(d.dot(Vector2(along.y, -along.x))) < w * 0.5 + tw * 0.5:
			push_warning("torii %s touches %s" % [nm, t])
	return pv


## A point `along` metres from a toward b, `side` metres to the right of the way (x, z).
func bn_on(a: Vector2, b: Vector2, along: float, side: float = 0.0) -> Vector2:
	var d := (b - a).normalized()
	return a + d * along + Vector2(-d.y, d.x) * -side


# ------------------------------------------------------------------------------------------------ the road end

func bn_trailhead(p: Node3D) -> void:
	# the bus shelter round the chairs: a wooden country shelter (its own bench, lanterns and windows; the
	# model's pole and post box left out), open side to the road. Its back and sides are solid.
	var bus := bn_put(p, BN_BUS, "BusShelter", Vector3(6.17, 0.0, 10.5), 4.97, 90.0, 0, BN_BUS_PARTS)
	var bb := aabb_of(bus)
	bn_bus_bare(bus)
	print("bus shelter ", bb)
	box_body(p, "BusShelter_Back", Vector3(bb.end.x - 0.08, 1.3, bb.get_center().z), Vector3(0.16, 2.6, bb.size.z), L_WALL)
	box_body(p, "BusShelter_SideS", Vector3(bb.get_center().x, 1.3, bb.end.z - 0.08), Vector3(bb.size.x, 2.6, 0.16), L_WALL)
	box_body(p, "BusShelter_SideN", Vector3(bb.get_center().x, 1.3, bb.position.z + 0.08), Vector3(bb.size.x, 2.6, 0.16), L_WALL)
	# the big red gate where the shrine path leaves the road (its plaque names the shrine)
	bn_torii(p, "PathGate", BN_GATE, Vector3(0.0, 0.0, -3.2), Vector2(0, -1), 7.0, 0.35, "", 0.5, 2.4)
	# kōshin stones in a row along the first stretch, carved faces to the path
	bn_darken(bn_put(p, BN_KOSHIN, "Koshin", Vector3(-3.25, 0.0, -9.6), 5.15, 90.0, 0), Color(0.55, 0.55, 0.52))
	box_body(p, "Koshin_Body", Vector3(-3.25, 0.65, -9.6), Vector3(0.9, 1.3, 5.2), L_WALL)
	bn_clear_box(Vector2(-3.25, -9.6), 0.0, 0.8, 2.9)
	bn_shot("Shot_Gate", Vector3(1.2, 0, 5.5), Vector2(0, -3.2))
	bn_shot("Shot_Shelter", Vector3(1.0, 0, 10.0), Vector2(6.2, 10.5))
	bn_shot("Shot_Koshin", Vector3(0.6, 0, -6.0), Vector2(-3.25, -9.6))


# ------------------------------------------------------------------------------------------------ along the way

func bn_wayside(p: Node3D) -> void:
	# a hokora on a post beside the lower path, facing it
	bn_darken(bn_put(p, BN_HOKORA, "Hokora", Vector3(-7.0, 0.0, -37.0), 1.45, 90.0, 1, "Object_4"), Color(0.5, 0.45, 0.42))
	bn_clear(Vector2(-7.0, -37.0), 0.9)
	box_body(p, "Hokora_Body", Vector3(-7.0, 0.7, -37.0), Vector3(0.8, 1.4, 0.8), L_WALL)
	# the jizo hut at the first junction (red bibs; a stylised model, used once)
	var jz_at := Vector2(8.8, -58.6)
	bn_put(p, BN_JIZO, "JizoHut", Vector3(jz_at.x, 0.0, jz_at.y), 2.3, bn_face(jz_at, Vector2(3, -62)), 0)
	bn_clear(jz_at, 1.7)
	box_body(p, "JizoHut_Body", Vector3(jz_at.x, 0.8, jz_at.y), Vector3(1.8, 1.6, 1.8), L_WALL, bn_face(jz_at, Vector2(3, -62)))
	# graves in the dark off the north bank, their fronts to the path (the model's ground, wall and sign left out)
	var gv_at := Vector2(19.6, -137.6)
	var gy := bn_face(gv_at, Vector2(14, -134))
	var graves := bn_put(p, BN_GRAVES, "Graves", Vector3(gv_at.x, 0.0, gv_at.y), 7.4, gy, 0, "", PackedStringArray(["Object_50", "Object_51", "Object_13"]))
	bn_darken(graves, Color(0.46, 0.46, 0.43))  # its stones are clean and white: old, wet, at night
	bn_clear_box(gv_at, gy, 3.9, 1.5)
	box_body(p, "Graves_Body", Vector3(gv_at.x, 0.6, gv_at.y + 0.0), Vector3(7.2, 1.2, 2.4), L_WALL, gy)
	# a small roadside shrine (photo scan) at the edge of the camp
	var ss_at := Vector2(13.4, -151.2)
	bn_put(p, BN_SMALL_SHRINE, "SmallShrine", Vector3(ss_at.x, 0.0, ss_at.y), 2.22, bn_face(ss_at, Vector2(4, -154)), 2)
	bn_clear(ss_at, 1.5)
	box_body(p, "SmallShrine_Body", Vector3(ss_at.x, 1.0, ss_at.y), Vector3(1.6, 2.0, 2.2), L_WALL, bn_face(ss_at, Vector2(4, -154)))
	bn_shot("Shot_Hokora", Vector3(-4.6, 0, -33.5), Vector2(-7.0, -37.0))
	bn_shot("Shot_Jizo", Vector3(1.0, 0, -55.0), jz_at)
	bn_shot("Shot_Jizo2", Vector3(5.0, 0, -66.0), jz_at)
	bn_shot("Shot_Graves", Vector3(15.0, 0, -133.0), gv_at)
	bn_shot("Shot_SmallShrine", Vector3(8.0, 0, -153.0), ss_at)


# ------------------------------------------------------------------------------------------------ the approach

func bn_sando(p: Node3D) -> void:
	var s := node3d(p, "Sando")
	var u0 := Vector2(10, -211)
	var a0 := Vector2(10, -222)
	var b0 := Vector2(5, -236)
	var b1 := Vector2(0, -244.5)
	# the stones of the approach (room shell: paving slabs with the granite texture), solid, stone steps
	var segs := [[a0 + (a0 - b0).normalized() * 0.6, b0, 0.019], [b0, b1, 0.022]]
	for i in segs.size():
		var e: Array = segs[i]
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var y: float = e[2]
		_strip(s, "Paving%d" % i, a, b, 2.3, y, hm["stone"])
		var mid := (a + b) * 0.5
		var col := box_body(s, "Paving%d_Col" % i, Vector3(mid.x, y - 0.05, mid.y), Vector3(2.3, 0.1, a.distance_to(b) + 2.3 * 0.6), L_WALL, rad_to_deg(atan2(b.x - a.x, b.y - a.y)))
		col.set_meta(&"surface", "stone")
	# the torii: one where the grove ends, three after the hut's turning, then a close row up to the steps
	var spots: Array = [[u0, a0, 4.0], [a0, b0, 2.5], [a0, b0, 9.5], [a0, b0, 13.0], [b0, b1, 0.6], [b0, b1, 4.0], [b0, b1, 5.6], [b0, b1, 7.2], [b0, b1, 8.8]]
	for i in spots.size():
		var e: Array = spots[i]
		var c := bn_on(e[0], e[1], e[2])
		bn_torii(s, "Torii%d" % i, BN_TORII, Vector3(c.x, 0.0, c.y), (e[1] as Vector2) - (e[0] as Vector2), BN_TORII_W, BN_TORII_PF, "", 0.42, 0.42)
	# snow-viewing stone lanterns outside the pillars
	var lan: Array = [[a0, b0, 5.0, 2.4], [a0, b0, 5.0, -2.4], [a0, b0, 11.3, -2.4], [b0, b1, 6.4, 2.4], [b0, b1, 6.4, -2.4], [u0, a0, 7.0, -2.5]]
	for i in lan.size():
		var e: Array = lan[i]
		var c := bn_on(e[0], e[1], e[2], e[3])
		var face := bn_on(e[0], e[1], e[2])
		bn_put(s, BN_TORO2, "Toro%d" % i, Vector3(c.x, 0.0, c.y), 1.15, bn_face(c, face), -1)
		bn_clear(c, 0.7)
		box_body(s, "Toro%d_Body" % i, Vector3(c.x, 0.5, c.y), Vector3(0.8, 1.0, 0.8), L_WALL)
	# tall stone lanterns at the sides of the steps (the steps' ground beside them)
	for e: Array in [["StepToroW1", Vector2(-2.75, -248.2)], ["StepToroE1", Vector2(2.75, -248.2)], ["StepToroW2", Vector2(-2.75, -251.6)], ["StepToroE2", Vector2(2.75, -251.6)]]:
		var c: Vector2 = e[1]
		var t := bn_put(s, BN_TORO1, e[0], Vector3(c.x, 0.0, c.y), 2.1, 90.0 if c.x < 0 else -90.0, 1)
		bn_toro_unlit(t)
		bn_clear(c, 0.7)
		box_body(s, String(e[0]) + "_Body", Vector3(c.x, 1.0, c.y), Vector3(0.7, 2.0, 0.7), L_WALL)
	bn_shot("Shot_Sando", Vector3(9.6, 0, -218.0), Vector2(9.0, -226.0))
	bn_shot("Shot_ToriiRow", Vector3(5.4, 0, -234.4), Vector2(0, -244.5))
	bn_shot("Shot_StepsFoot", Vector3(0.6, 0, -242.6), Vector2(0, -254))


## The tall lantern's flame is a bright yellow mesh: these stand unlit (the candle stays).
func bn_toro_unlit(t: Node3D) -> void:
	for c: Node in t.find_children("Flame*", "MeshInstance3D", true, false):
		(c as Node3D).visible = false


# ------------------------------------------------------------------------------------------------ the top

func bn_platform(p: Node3D) -> void:
	var s := node3d(p, "Top")
	var y := PLAT_Y
	# the old torii at the head of the steps
	bn_torii(s, "OldTorii", BN_OLD_TORII, Vector3(0.0, y, -253.9), Vector2(0, -1), 5.0, 0.485, "", 0.36, 0.36)  # narrow: the sign's cedar is close
	# komainu either side, turned a little toward the way up
	for e: Array in [["KomainuW", Vector2(-3.4, -255.9)], ["KomainuE", Vector2(3.4, -255.9)]]:
		var c: Vector2 = e[1]
		var km := bn_put(s, BN_KOMAINU, e[0], Vector3(c.x, y, c.y), 2.0, bn_face(c, Vector2(0, -249.0)) + BN_KOMAINU_TURN, 1, "",
			PackedStringArray(["Object_16", "Object_17", "Object_18", "Object_19", "Object_20", "Object_21", "Object_22", "Object_23"]))
		bn_darken(km, Color(0.75, 0.75, 0.72))
		box_body(s, String(e[0]) + "_Body", Vector3(c.x, y + 1.0, c.y), Vector3(1.0, 2.0, 1.0), L_WALL)
	# tall lanterns along the walk to the shrine
	for e: Array in [["ToroW", Vector2(-3.7, -259.6)], ["ToroE", Vector2(3.7, -259.6)]]:
		var c: Vector2 = e[1]
		var t := bn_put(s, BN_TORO1, e[0], Vector3(c.x, y, c.y), 2.1, 90.0 if c.x < 0 else -90.0, 1)
		bn_toro_unlit(t)
		box_body(s, String(e[0]) + "_Body", Vector3(c.x, y + 1.0, c.y), Vector3(0.7, 2.0, 0.7), L_WALL)
	# the foxes either side of the altar, facing the way in
	for e: Array in [["FoxW", Vector2(-2.05, -264.2)], ["FoxE", Vector2(2.05, -264.2)]]:
		var c: Vector2 = e[1]
		bn_put(s, BN_FOX, e[0], Vector3(c.x, y, c.y), 1.35, 0.0, 1)
		box_body(s, String(e[0]) + "_Body", Vector3(c.x, y + 0.65, c.y), Vector3(0.75, 1.3, 0.75), L_WALL)
	# paper lanterns hanging under the front of the roof
	var yb := PLAT_Y + 0.35
	for e: Array in [["ChochinW", -1.75], ["ChochinE", 1.75]]:
		var x: float = e[1]
		var top := yb + 2.4 + 1.1 * (1.0 - absf(x) / 3.8) - 0.08  # under the roof slope
		var lt := bn_put(s, BN_CHOCHIN, e[0], Vector3(x, yb + 1.62, -265.55), 0.56, 0.0, 1)
		var lb := aabb_of(lt)
		var str_len := top - lb.end.y
		var cord := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.012, str_len, 0.012)
		cord.mesh = cm
		cord.material_override = hm["string"]
		cord.position = Vector3(x, lb.end.y + str_len * 0.5, -265.55)
		add(s, cord, String(e[0]) + "_Cord")
	# the bell pavilion in the far east corner (no one rings it); the girl stands in it, beside the bell
	var pav := bn_put(s, BN_SHORO, "BellPavilion", Vector3(6.35, y, -271.55), 5.4, -90.0, 1, BN_SHORO_PARTS)
	var pb := aabb_of(pav)
	print("bell pavilion ", pb)
	var floor_n := pav.find_child("stone_001_Stone_001_0", true, false) as Node3D
	var fb := aabb_of(floor_n)
	print("pavilion floor ", fb)
	bn_pav_floor = Vector3(fb.get_center().x - 1.0, fb.end.y, fb.get_center().z)
	box_body(s, "BellPavilion_Body", Vector3(fb.get_center().x, y + 1.5, fb.get_center().z), Vector3(fb.size.x, 3.0, fb.size.z), L_WALL)
	# its stair (outside the floor's square) is solid too, low
	box_body(s, "BellPavilion_Stair", Vector3(pb.get_center().x, y + 0.4, pb.get_center().z), Vector3(pb.size.x - 0.2, 0.8, pb.size.z - 0.2), L_WALL)
	var corner := lvl.get_node_or_null("Props/ShrineProps/Corner06")
	if corner != null:
		corner.get_parent().remove_child(corner)
		corner.free()
	bn_shot("Shot_Top", Vector3(0.0, y, -251.4), Vector2(0, -240))
	bn_shot("Shot_TopFromSteps", Vector3(0.0, 0.0, -243.0), Vector2(0, -256))
	bn_shot("Shot_Front", Vector3(0.4, y, -259.0), Vector2(0, -266))
	bn_shot("Shot_Pavilion", Vector3(5.0, y, -262.5), Vector2(6.0, -271.5))
	bn_shot("Shot_Komainu", Vector3(0.0, y, -258.5), Vector2(-3.4, -255.9))
	bn_shot("Shot_KomainuE", Vector3(1.5, y, -252.0), Vector2(3.4, -255.9))


## The girl's spot at the shrine: on the bell pavilion's floor.
func bn_girl_spot() -> void:
	var m := lvl.get_node_or_null("GirlSpots/Shrine") as Node3D
	if m != null and bn_pav_floor != Vector3.ZERO:
		m.position = bn_pav_floor


## A shot marker at `from` looking at `to` (x, z) (the player looks down its -Z).
func bn_shot(nm: String, from: Vector3, to: Vector2) -> void:
	_marker(markers, nm, from, rad_to_deg(atan2(-(to.x - from.x), -(to.y - from.z))))


## The bus shelter's back wall had small posters printed on it (possibly real adverts): the same texture with
## them painted over with the wall's own boards (Material_26_baseColor_bare.png, made with ffmpeg from the original).
func bn_bus_bare(bus: Node3D) -> void:
	var bare: StandardMaterial3D = null
	for c: Node in bus.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null or m.resource_name != "Material_26":
				continue
			if bare == null:
				bare = m.duplicate() as StandardMaterial3D
				bare.albedo_texture = load(SF + "kyoto_bus_stop/textures/Material_26_baseColor_bare.png")
				bare = mat2("m_bn_bus_wall", bare) as StandardMaterial3D
			mi.set_surface_override_material(i, bare)


## Every surface of a model's meshes, its colour multiplied by `tint` (kept in the scene).
func bn_darken(n: Node3D, tint: Color) -> void:
	var done := {}
	var model := n.get_node_or_null("Model")
	if model != null:
		lvl.set_editable_instance(model, true)  # or the overrides inside the model are not saved
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null:
				continue
			if not done.has(m):
				var d := m.duplicate() as StandardMaterial3D
				d.albedo_color = m.albedo_color * tint
				d.roughness = maxf(m.roughness, 0.85)
				done[m] = d
			mi.set_surface_override_material(i, done[m])


# ------------------------------------------------------------------------------------------------ Hachishaku-sama
# Samara (CoryRichards, CC BY; a fan copy of the film's ghost: replace before any sale), her forearms lengthened in
# Blender (samara_long_arms.glb: hands hanging to her knees), stretched to 2.4 m and a little thinned, her hair over
# her face; the wide white hat (Fallen_Fox, CC BY, rose taken off) on her head. The model has no skeleton: she does
# not walk, she is simply there each time he looks back (the dream's script moves her, as before). Saved as its own
# scene: the level and the character viewer both use it.

const BN_HACHI_MODEL := "res://game/assets/sketchfab/samara_the_ring/samara_long_arms.glb"
const BN_HAT := "res://game/assets/sketchfab/wide_brimmed_hat/scene.gltf"
const BN_HACHI_SCENE := DIR_K + "hachishaku.tscn"
const BN_HACHI_H := 2.4  # to the top of her hair, without the hat
const BN_HACHI_THIN := 0.88  # her width against her height: long and thin
## The hat model's own shape (measured from its triangles): its up axis, centre, crown top along that axis, brim radius.
const BN_HAT_UP := Vector3(-0.397131, 0.906308, 0.144544)
const BN_HAT_CENTRE := Vector3(-0.214467, 0.607683, 0.651416)
const BN_HAT_TOP := 0.2126
const BN_HAT_RADIUS := 2.0023
const BN_HAT_W := 0.78  # brim width in metres
const BN_HAT_SINK := 0.05  # crown top this far below the top of her hair (it sits down on the hair)
const BN_HAT_TILT := 9.0  # degrees forward: the brim hangs over her face


func bn_hachi_scene() -> void:
	var r := Node3D.new()
	r.name = "Hachishaku"
	get_root().add_child(r)  # (measured in place)
	var m := (load(BN_HACHI_MODEL) as PackedScene).instantiate() as Node3D
	m.name = "Model"
	r.add_child(m)
	m.owner = r
	r.set_editable_instance(m, true)
	m.rotation_degrees.y = 180.0  # her front is -Z in the file
	var b := aabb_of(m)
	var k := BN_HACHI_H / b.size.y
	m.scale = Vector3(k * BN_HACHI_THIN, k, k * BN_HACHI_THIN)
	b = aabb_of(m)
	m.position -= Vector3(b.get_center().x, b.position.y, b.get_center().z)
	# PS1 look like the other people: nearest-pixel textures, no shine; a faint pallor (not the hair)
	var made: Dictionary = {}
	var hair: MeshInstance3D = null
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var base := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var key := base.resource_name if base != null else String(mi.name)
		var is_hair := String(mi.name).begins_with("Hair")
		if is_hair:
			hair = mi
		if not made.has(key):
			var mat := StandardMaterial3D.new()
			if base != null and not is_hair:
				mat.albedo_texture = base.albedo_texture
			# her hair: near black, with a dull sheen that catches his lantern (so her head shows against the dark)
			mat.albedo_color = Color(0.07, 0.07, 0.075) if is_hair else Color(0.9, 0.9, 0.92)
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			mat.roughness = 0.55 if is_hair else 1.0
			if not is_hair:
				mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			if not is_hair:
				mat.emission_enabled = true
				mat.emission_texture = mat.albedo_texture
				mat.emission = Color(0.75, 0.78, 0.85)
				mat.emission_energy_multiplier = 0.14
			made[key] = mat2("m_bino_hachi_%s" % key.to_lower(), mat)
		mi.material_override = made[key]
	# the top of her head (her hair): its highest point and the middle of the hair near it
	var top := -1e9
	var pts := PackedVector3Array()
	if hair != null:
		var to_r := r.global_transform.affine_inverse() * hair.global_transform
		for v: Vector3 in hair.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var w := to_r * v
			pts.append(w)
			top = maxf(top, w.y)
	var mid := Vector3.ZERO
	var nmid := 0
	for w: Vector3 in pts:
		if w.y > top - 0.12:
			mid += w
			nmid += 1
	mid = mid / maxf(nmid, 1) if nmid > 0 else Vector3(0, BN_HACHI_H, 0)
	# the hat, tipped forward over her face
	var up := Vector3(0, cos(deg_to_rad(BN_HAT_TILT)), sin(deg_to_rad(BN_HAT_TILT)))
	var hs := BN_HAT_W * 0.5 / BN_HAT_RADIUS
	var hb := Basis(Quaternion(BN_HAT_UP.normalized(), up)).scaled(Vector3.ONE * hs)
	var want := Vector3(mid.x, top - BN_HAT_SINK, mid.z)
	var hat := (load(BN_HAT) as PackedScene).instantiate() as Node3D
	hat.name = "Hat"
	r.add_child(hat)
	hat.owner = r
	r.set_editable_instance(hat, true)
	hat.transform = Transform3D(hb, want - hb * (BN_HAT_CENTRE + BN_HAT_UP * BN_HAT_TOP))
	var hm2 := StandardMaterial3D.new()
	hm2.albedo_color = Color(0.97, 0.97, 0.98)
	hm2.roughness = 1.0
	hm2.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	hm2.emission_enabled = true
	hm2.emission = Color(0.8, 0.84, 0.92)
	hm2.emission_energy_multiplier = 0.2
	var hat_mat := mat2("m_bino_hachi_hat", hm2)
	for c: Node in hat.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_override = hat_mat
	get_root().remove_child(r)
	strip_editables(r)
	var ps := PackedScene.new()
	var err := ps.pack(r)
	if err == OK:
		err = ResourceSaver.save(ps, BN_HACHI_SCENE)
	print("saved ", BN_HACHI_SCENE, " err=", err, " scale=", k, " head top=", top, " head mid=", mid)
	r.free()


# ------------------------------------------------------------------------------------------------ the village pack
# The user's second download for this dream (27 Dec): gravyassets "PSX Japanese Mountain Village" (AI-assisted,
# free, commercial use). The long stone stair up to the shrine terrace, the hall's front porch with its bell rope
# over the offering box, and the way lit: the lanterns along the approach burn, the hall is lit at the top, so the
# shrine is seen from the torii row without any marker. (The cedars and ferns: _trunk and _forest.)

const BN_STAIR := BN_VIL + "06_Kit_Stone_And_Steps/stone_steps_2m.fbx"
const BN_CHEEK := BN_VIL + "06_Kit_Stone_And_Steps/stone_steps_cheek_2m.fbx"
const BN_HALL := BN_VIL + "08_Shrine_And_Graves/shrine_hall_front.fbx"
const BN_ROPE := BN_VIL + "08_Shrine_And_Graves/shrine_bell_rope.fbx"
const BN_VLANTERN := BN_VIL + "08_Shrine_And_Graves/stone_lantern.fbx"
const BN_FLAME := Color(1.0, 0.62, 0.3)


func bn_village(p: Node3D) -> void:
	var s := node3d(p, "Village")
	var y := PLAT_Y
	# the stair: a flight of 2 m pieces (1 m up each) per metre of height, two pieces wide, cheeks both sides,
	# stone under the upper flights; you walk on Shrine/StepsRamp
	var flights := int(roundf(PLAT_Y))
	for k in flights:
		var z0 := -247.0 - k * 2.0
		for c in 2:
			instance(s, BN_STAIR, "Stair%d_%d" % [k, c], Vector3(-2.0 + c * 2.0, k * 1.0, z0))
		for side: float in [-2.0, 2.0]:
			instance(s, BN_CHEEK, "Cheek%d_%s" % [k, "W" if side < 0.0 else "E"], Vector3(side, k * 1.0, z0))
		if k > 0:
			slab(s, "StairFill%d" % k, Vector3(-2.16, 0.0, z0 - 2.0), Vector3(2.16, k * 1.0, z0), hm["rock"], false)
	# the hall's front porch on the shrine's base, facing the stair; the bell rope hangs from its eave over the box
	var hall := instance(s, BN_HALL, "HallFront", Vector3(-2.0, y + 0.35, -265.8))
	var hb := aabb_of(hall)
	print("hall front ", hb)
	instance(s, BN_ROPE, "BellRope", Vector3(0.0, y + 0.35 + 3.05, -263.55))
	# lit: two stone lanterns at the head of the stair, a light under the porch
	for e: Array in [["LanternTopW", -2.65], ["LanternTopE", 2.65]]:
		var x: float = e[1]
		instance(s, BN_VLANTERN, e[0], Vector3(x, y, -253.7), 0.0)
		box_body(s, String(e[0]) + "_Body", Vector3(x, y + 0.8, -253.7), Vector3(0.7, 1.6, 0.6), L_WALL)
		bn_flame(s, String(e[0]) + "_Light", Vector3(x, y + 1.05, -253.7), 0.9, 5.0)
	bn_flame(s, "HallLight", Vector3(0.0, y + 2.7, -264.6), 1.3, 9.0)
	# the approach: its stone lanterns burn, so the way is a line of small lights up to the stair
	var sando := p.get_node_or_null("Sando")
	if sando != null:
		for c: Node in sando.get_children():
			var nm := String(c.name)
			if c is Node3D and not nm.ends_with("_Body") and (nm.begins_with("Toro") or nm.begins_with("StepToro")):
				var b := aabb_of(c)
				bn_flame(s, nm + "_Light", Vector3(b.get_center().x, b.position.y + b.size.y * (0.62 if nm.begins_with("Toro") else 0.72), b.get_center().z),
					0.6 if nm.begins_with("Toro") else 0.75, 4.0)
	bn_shot("Shot_StairFromTorii", Vector3(4.0, 0.0, -232.5), Vector2(0, -252))
	bn_shot("Shot_Stair", Vector3(0.3, 0.0, -243.5), Vector2(0, -256))
	bn_shot("Shot_Hall", Vector3(0.6, y, -257.0), Vector2(0, -265))


## A small warm light (a lantern's flame); fades out far away so the many of them cost nothing there.
func bn_flame(parent: Node3D, nm: String, at: Vector3, energy: float, reach: float) -> OmniLight3D:
	var l := omni2(parent, nm, at, BN_FLAME, energy, reach)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 55.0
	l.distance_fade_length = 10.0
	return l
