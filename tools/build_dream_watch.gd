extends "res://tools/build_dream_hospital.gd"
## Builds the dream "The Pocket Watch" (game/levels/dreams/watch.tscn): the last night of Tanabe Isao, 78, in
## his old wooden house in the hills. The big clock in the corridor strikes three and the night starts over,
## like a loop: five times, each time the house a little more wrong. Each loop he finds one thing the clock
## needs (the hour hand, the minute hand, Fumiko's key, her watch) until he can stop it at 3:12, the minute
## his wife died behind her screen while he lay angry in the next room. Fumiko (Tsukiya from The Mimic, pale) is
## glimpsed, then stands in corners, then follows him while unseen, then walks the house.
## What changes per loop is gated on story flags (watch_L1..watch_L5, watch_ge2..watch_ge5) set by
## game/scripts/dream_watch.gd. Room shell from sourced textures; every prop is a sourced model.
## Run: tools\godot.cmd --headless --path . -s res://tools/build_dream_watch.gd

const OUT_W := "res://game/levels/dreams/watch.tscn"
const DIR_W := "res://game/levels/dreams/watch/"
const DATA_W := "res://game/data/dreams/watch/"
const WH := 2.45  # ceiling
const WT := 0.14  # wall thickness
const W_DOOR_TOP := 2.0
## The doorway in the east wall of her room (z from, to): walled up, open only in the true ending.
const WT_HER_DOOR := Vector2(-7.25, -6.25)
## The hidden alcove off the long corridor (loop 3): its opening in the east wall (z from, to).
## Loop 5: how deep the flood is.
const WT_WATER := 0.32
const WT_ALCOVE := Vector2(-19.2, -18.3)
const WT_VOC := "res://game/assets/itch/threshold/VOC/"
const WT_FS := "res://game/assets/freesound/"
# round 4: the user's downloads (docs/NEW_ASSETS_27DEC.md, "The Pocket Watch")
const WT_FUSUMA := "res://game/assets/sketchfab/fusuma_low_poly/scene.gltf"
const WT_SET := "res://game/assets/sketchfab/japanese_tatami_room_set/scene.gltf"  # only single pieces are used
const WT_TANSU := "res://game/assets/sketchfab/tansu/scene.gltf"
const WT_DOLL := "res://game/assets/sketchfab/japanese_doll/scene.gltf"
const WT_MASK := "res://game/assets/sketchfab/ko_omote_mask/scene.gltf"
const WT_ZABUTON := "res://game/assets/sketchfab/japanese_zabuton/japanese_zabuton_lite.glb"
const WT_CHABUDAI := "res://game/assets/sketchfab/chabudai_light/scene.gltf"
const WT_TEA_TABLE := "res://game/assets/sketchfab/japanese_tea_table/scene.gltf"
const WT_TEA_SET := "res://game/assets/sketchfab/japanese_tea_set/scene.gltf"
const WT_BYOBU := "res://game/assets/sketchfab/shoji_screen/scene.gltf"
const WT_JUBAKO := "res://game/assets/sketchfab/jubako/scene.gltf"
const WT_ORNAMENT := "res://game/assets/sketchfab/japanese_ornament/scene.gltf"
const WT_FUTON_BED := "res://game/assets/sketchfab/futon_bed/scene.gltf"
const WT_VIL := "res://game/assets/itch/psx_japanese_village/FBX/"
const WT_HANNYA := "res://game/assets/sketchfab/hannya_mask/hannya_mask_lite.glb"
const WT_KOTATSU_AT := Vector3(-4.0, 0.0, 1.15)
const WT_SET_DESK := "Object_92|Object_94|Object_96|Object_98|Object_100"  # the room set's low writing desk

var wm: Dictionary = {}  # materials
var spots: Node3D
var waypoints: Node3D
var lore_nodes: Dictionary = {}
var house_lights: Array[Node3D] = []
var light_levels: Array = []  # per light: energies for loops 1..5
var ext_lights: Array[Node3D] = []
var wt_stand_top: Vector3  # the top of her nightstand (centre)
var wt_frozen: Array[AnimationPlayer] = []  # tansu clips held on their first frame (wt_freeze)


func _build() -> void:
	wt_kill_style()  # first: the level script preloads it
	mat_dir = DIR_W
	data_dir = DATA_W
	for d: String in [DIR_W + "materials", DATA_W]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	lvl = Node3D.new()
	lvl.name = "DreamWatch"
	get_root().add_child(lvl)
	placeholder_mat = load(DIR + "materials/m_placeholder.tres")
	markers = node3d(lvl, "Markers")
	it_root = node3d(lvl, "Interactables")
	props = node3d(lvl, "Props")
	cps = node3d(lvl, "Checkpoints")
	spots = node3d(lvl, "FumikoSpots")
	waypoints = node3d(lvl, "HuntPoints")
	_wmats()
	_house_shell()
	_garden()
	_extension()
	_corridor()
	_bedroom()
	_study()
	_fumiko_room()
	_living()
	_kitchen()
	_back_room()
	_genkan()
	wt_room_doors()
	_loop4_dressing()
	wt_lost_door()
	wt_alcove()
	wt_lore_extra()
	wt_dress()
	wt_dress_rooms()
	wt_her_view()
	wt_true_wall()
	_lights_w()
	_sounds_w()
	_spots_and_points()
	var fumiko := _fumiko()
	var hunter := _hunter()
	wt_custodians()
	_zones_w()
	_systems_w(fumiko, hunter)

	# notes lying in the level look like the note in the hand (paper, hand, ink: the lore styles)
	lore_papers({"Props/Genkan/NeighbourNote/Note_neighbour": "neighbour", "Extension/Alcove/KeptTag": "kept",
		"Props/Kitchen/Note_calendar": "calendar", "Props/Kitchen/ClinicLetter": "doctor", "Props/Newspapers/Paper": "newspapers",
		"Props/Receipt/Receipt": "receipt", "Props/SonodaLetter/Letter": "sonoda", "Props/FumikoRoom/HerNight/LetterOnStand/Letter": "letter"},
		["Props/FumikoRoom/HerNight/LetterOnStand/Letter"])

	get_root().remove_child(lvl)
	for ap: AnimationPlayer in wt_frozen:
		ap.autoplay = ap.get_animation_list()[0]
	for e: Array in pending:
		var n: Node = e[0]
		n.set_script(load(e[1]))
		for k: String in e[2]:
			typed_assign(n, k, e[2][k])
	lvl.set_script(load("res://game/scripts/dream_watch.gd"))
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
	err = ResourceSaver.save(ps, OUT_W)
	print("saved ", OUT_W, " err=", err)
	print("placeholders: ", ", ".join(made_placeholders))
	lvl.free()
	quit()


func _wmats() -> void:
	wm["tatami"] = pbr2("m_w_tatami", PH + "tatami_mat/", "tatami_mat", 0.55, Color(0.86, 0.82, 0.68))
	wm["boards"] = pbr2("m_w_boards", PH + "hinoki_planks/", "hinoki_planks", 0.6, Color(0.62, 0.5, 0.38))
	wm["oldfloor"] = pbr2("m_w_oldfloor", PH + "old_wood_floor/", "old_wood_floor", 0.5, Color(0.7, 0.62, 0.52))
	wm["woodwall"] = pbr2("m_w_woodwall", PH + "japanese_wooden_wall/", "japanese_wooden_wall", 0.45, Color(0.72, 0.62, 0.5))
	wm["plaster"] = pbr2("m_w_plaster", PH + "plastered_wall_02/", "plastered_wall_02", 0.5, Color(0.8, 0.76, 0.66))
	wm["earth"] = pbr2("m_w_earth", PH + "grey_plaster/", "grey_plaster", 0.5, Color(0.5, 0.48, 0.44))
	wm["ceiling"] = pbr2("m_w_ceiling", PH + "hinoki_planks/", "hinoki_planks", 0.5, Color(0.36, 0.28, 0.22))
	wm["post"] = pbr2("m_w_post", PH + "hinoki_planks/", "hinoki_planks", 1.2, Color(0.3, 0.22, 0.16))
	wm["ground"] = pbr2("m_w_ground", PH + "forest_ground_04/", "forest_ground_04", 0.35, Color(0.5, 0.52, 0.48))
	wm["fence"] = pbr2("m_w_fence", PH + "grey_plaster/", "grey_plaster", 0.4, Color(0.32, 0.32, 0.3))
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.6, 0.68, 0.72, 0.12)
	g.roughness = 0.05
	g.metallic = 0.3
	wm["glass"] = mat2("m_w_glass", g)
	var w := StandardMaterial3D.new()
	w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	w.albedo_color = Color(0.05, 0.06, 0.07, 0.55)
	w.roughness = 0.02
	w.metallic = 0.6
	wm["water"] = mat2("m_w_water", w)
	mats["paper"] = flat2("m_w_paper", Color(0.84, 0.81, 0.72), 0.95)
	# the round chabudai model has no textures: dark old wood
	wm["chabudai"] = pbr2("m_w_chabudai", PH + "hinoki_planks/", "hinoki_planks", 1.6, Color(0.4, 0.26, 0.17))
	wt_door_mats()


# ------------------------------------------------------------------------------------------------ walls

## A straight wall centred on a line: along x at z = `fixed` (horizontal) or along z at x = `fixed`, from a to b.
## `openings` = [[from, to], ...] along the wall: a doorway (header above W_DOOR_TOP, dark posts at both sides
## and a lintel). A dark skirting runs along the foot on both sides.
func ww(parent: Node3D, nm: String, horizontal: bool, fixed: float, a: float, b: float, m: Material, openings: Array = []) -> void:
	var cuts := openings.duplicate()
	cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var pos := a
	var i := 0
	for o: Array in cuts:
		var top: float = o[2] if o.size() > 2 else W_DOOR_TOP
		_wseg(parent, "%s_%d" % [nm, i], horizontal, fixed, pos, o[0], 0.0, WH, m, true)
		_wseg(parent, "%s_H%d" % [nm, i], horizontal, fixed, o[0], o[1], top, WH, m, false)
		# posts either side and the lintel (kamoi): proud of the wall so no face is shared
		for e: float in [o[0], o[1]]:
			_box(parent, "%s_Post%d_%d" % [nm, i, int(e * 100)], horizontal, fixed, e - 0.05, e + 0.05, 0.0, WH, WT + 0.05, wm["post"])
		_box(parent, "%s_Lintel%d" % [nm, i], horizontal, fixed, o[0] - 0.04, o[1] + 0.04, top, top + 0.09, WT + 0.03, wm["post"])
		pos = o[1]
		i += 1
	_wseg(parent, "%s_%d" % [nm, i], horizontal, fixed, pos, b, 0.0, WH, m, true)


func _wseg(parent: Node3D, nm: String, horizontal: bool, fixed: float, a: float, b: float, y0: float, y1: float, m: Material, skirt: bool) -> void:
	if b - a < 0.01:
		return
	_box(parent, nm, horizontal, fixed, a, b, y0, y1, WT, m, true)
	if skirt:
		_box(parent, nm + "Skirt", horizontal, fixed, a + 0.01, b - 0.01, 0.0, 0.07, WT + 0.024, wm["post"])


func _box(parent: Node3D, nm: String, horizontal: bool, fixed: float, a: float, b: float, y0: float, y1: float, thick: float, m: Material, collide: bool = false) -> void:
	if horizontal:
		slab(parent, nm, Vector3(a, y0, fixed - thick * 0.5), Vector3(b, y1, fixed + thick * 0.5), m, collide)
	else:
		slab(parent, nm, Vector3(fixed - thick * 0.5, y0, a), Vector3(fixed + thick * 0.5, y1, b), m, collide)


# Plan (metres; x east, z south). One storey, ceiling 2.45.
#   corridor x -0.9..0.9, z -10..9 (the garden glass at its north end; in loop 3 it goes on to z -26)
#   west: storeroom z -10..-4 | living room z -4..3 | kitchen z 3..9     (x -6..-0.9)
#   east: Fumiko's room z -10..-4 | study z -4..2 | Isao's room z 2..9  (x 0.9..6)
#   genkan x -1.8..1.8, z 9..12, the front door in its south wall.
func _house_shell() -> void:
	var s := node3d(lvl, "Shell")
	# floors (side by side, never overlapping)
	slab(s, "FloorCorridor", Vector3(-0.9, -0.1, -10.0), Vector3(0.9, 0.0, 9.0), wm["boards"])
	slab(s, "FloorStore", Vector3(-6.0, -0.1, -10.0), Vector3(-0.9, 0.0, -4.0), wm["oldfloor"])
	slab(s, "FloorLiving", Vector3(-6.0, -0.1, -4.0), Vector3(-0.9, 0.0, 3.0), wm["tatami"])
	slab(s, "FloorKitchen", Vector3(-6.0, -0.1, 3.0), Vector3(-0.9, 0.0, 9.0), wm["oldfloor"])
	slab(s, "FloorFumiko", Vector3(0.9, -0.1, -10.0), Vector3(6.0, 0.0, -4.0), wm["tatami"])
	slab(s, "FloorStudy", Vector3(0.9, -0.1, -4.0), Vector3(6.0, 0.0, 2.0), wm["tatami"])
	slab(s, "FloorBedroom", Vector3(0.9, -0.1, 2.0), Vector3(6.0, 0.0, 9.0), wm["tatami"])
	slab(s, "FloorGenkan", Vector3(-1.8, -0.1, 9.0), Vector3(1.8, 0.0, 12.0), wm["earth"])
	# round 4: tatami floors sound like tatami (footsteps read the collider's "surface")
	for nm: String in ["FloorLiving", "FloorFumiko", "FloorStudy", "FloorBedroom"]:
		s.get_node(nm + "_Col").set_meta(&"surface", &"tatami")
	# the step up from the genkan (a dark board across the corridor's end)
	slab(s, "Step", Vector3(-0.83, 0.0, 8.86), Vector3(0.83, 0.025, 9.0), wm["post"], false)
	slab(s, "Ceiling", Vector3(-6.1, WH, -10.1), Vector3(6.1, WH + 0.12, 12.1), wm["ceiling"], false)
	# outer walls
	ww(s, "OuterW", false, -6.0, -10.07, 9.07, wm["plaster"])
	ww(s, "OuterE", false, 6.0, -10.07, 9.07, wm["plaster"], [[WT_HER_DOOR.x, WT_HER_DOOR.y]])
	ww(s, "OuterN1", true, -10.0, -6.07, -0.83, wm["plaster"])
	ww(s, "OuterN2", true, -10.0, 0.83, 6.07, wm["plaster"])
	ww(s, "OuterS1", true, 9.0, -6.07, -0.83, wm["plaster"])
	ww(s, "OuterS2", true, 9.0, 0.83, 6.07, wm["plaster"])
	# genkan
	ww(s, "GenkanW", false, -1.8, 9.07, 12.07, wm["plaster"])
	ww(s, "GenkanE", false, 1.8, 9.07, 12.07, wm["plaster"])
	ww(s, "GenkanS", true, 12.0, -1.87, 1.87, wm["plaster"], [[-0.9, 0.9, 2.12]])
	# corridor walls with the doorways
	ww(s, "CorrW", false, -0.9, -9.93, 8.93, wm["woodwall"], [[-7.4, -6.0], [-2.8, -1.0], [5.0, 6.4]])
	ww(s, "CorrE", false, 0.9, -9.93, 8.93, wm["woodwall"], [[-7.7, -6.2], [-2.6, -1.0], [3.0, 4.4]])
	# walls between rooms
	ww(s, "DivW1", true, -4.0, -5.93, -0.97, wm["plaster"])
	ww(s, "DivW2", true, 3.0, -5.93, -0.97, wm["plaster"])
	ww(s, "DivE1", true, -4.0, 0.97, 5.93, wm["plaster"])
	ww(s, "DivE2", true, 2.0, 0.97, 5.93, wm["plaster"])
	# corner posts where the corridor meets the outer walls
	for p: Vector2 in [Vector2(-0.9, -9.9), Vector2(0.9, -9.9)]:
		slab(s, "CornerPost%d" % int(p.x * 10), Vector3(p.x - 0.1, 0, p.y - 0.12), Vector3(p.x + 0.1, WH, p.y + 0.1), wm["post"], false)


## The corridor's north end: a glass door onto the garden (gone in loop 3, when the corridor goes on).
func _garden() -> void:
	var s := lvl.get_node("Shell") as Node3D
	# the header above the glass stays in every loop
	slab(s, "GlassHead", Vector3(-0.83, W_DOOR_TOP, -10.07), Vector3(0.83, WH, -9.93), wm["woodwall"])
	slab(s, "GlassLintel", Vector3(-0.83, W_DOOR_TOP - 0.05, -10.1), Vector3(0.83, W_DOOR_TOP + 0.05, -9.9), wm["post"], false)
	var g := gate(lvl, "Garden", [], ["watch_L3"])
	slab(g, "Glass", Vector3(-0.8, 0.0, -10.01), Vector3(0.8, W_DOOR_TOP - 0.05, -9.99), wm["glass"])
	slab(g, "Mullion", Vector3(-0.025, 0.0, -10.04), Vector3(0.025, W_DOOR_TOP - 0.05, -9.96), wm["post"], false)
	slab(g, "Sill", Vector3(-0.83, 0.0, -10.06), Vector3(0.83, 0.05, -9.94), wm["post"], false)
	slab(g, "GardenGround", Vector3(-8.0, -0.12, -20.0), Vector3(8.0, -0.02, -10.08), wm["ground"], false)
	slab(g, "FenceN", Vector3(-8.0, -0.02, -19.6), Vector3(8.0, 1.9, -19.4), wm["fence"], false)
	slab(g, "FenceW", Vector3(-8.0, -0.02, -19.4), Vector3(-7.8, 1.9, -10.08), wm["fence"], false)
	slab(g, "FenceE", Vector3(7.8, -0.02, -19.4), Vector3(8.0, 1.9, -10.08), wm["fence"], false)
	var gp := node3d(g, "Plants")
	fit(gp, PH + "fir_tree_01/fir_tree_01_lite.glb", "Pine1", Vector3(-4.6, -0.02, -16.4), 6.5, 30.0, 1, null, "fir_tree_01_a")
	fit(gp, PH + "fir_tree_01/fir_tree_01_lite.glb", "Pine2", Vector3(5.2, -0.02, -17.6), 7.5, 160.0, 1, null, "fir_tree_01_b")
	fit(gp, PH + "boulder_01/boulder_01.gltf", "Rock1", Vector3(2.4, -0.06, -13.6), 1.1, 40.0)
	fit(gp, PH + "boulder_01/boulder_01.gltf", "Rock2", Vector3(-2.9, -0.06, -12.6), 0.8, 200.0)
	fit(gp, PH + "fern_02/fern_02.gltf", "Fern", Vector3(1.3, -0.02, -11.6), 1.0, 10.0)
	fit(gp, PH + "fern_02/fern_02.gltf", "Fern2", Vector3(-5.6, -0.02, -11.2), 1.2, 110.0)
	fit(gp, PH + "wooden_lantern_01/wooden_lantern_01.gltf", "Lantern", Vector3(-1.9, -0.02, -14.8), 0.75, 20.0, 1)
	fit(gp, PH + "dry_branches_medium_01/dry_branches_medium_01.gltf", "Branches", Vector3(4.0, -0.02, -11.4), 1.0, 70.0)
	fit(gp, PH + "dead_tree_trunk/dead_tree_trunk.gltf", "Log", Vector3(-1.0, -0.02, -18.4), 2.6, 80.0)
	wt_garden_wall(g)
	# the moon on the garden
	omni2(g, "Moon", Vector3(1.5, 5.5, -15.0), Color(0.55, 0.65, 0.95), 2.6, 16.0, true)
	omni2(g, "LanternGlow", Vector3(-1.9, 0.4, -14.8), Color(1.0, 0.6, 0.3), 0.25, 1.6)


## The garden's walls, a small roadside shrine and a stone lantern: pieces of the user's download "DAE Diorama -
## Japanese Suburban Grandma's House" (Trisha Lui, CC BY; cut out in Blender by build/tmp/blender/diorama_pieces.py
## and split_lanterns.py: its watermarked plant and the bus-company-like sign are left out). The wall stands
## just inside the plain fence slabs (they stay behind it as its back and its collision).
const WT_DIO := "res://game/assets/sketchfab/grandma_house_diorama/"
const WT_WALL_LEN := 4.1  # one wall section, scaled (5.5 m in the file: stone posts, wooden slats, a tiled top)


func wt_garden_wall(g: Node3D) -> void:
	var w := node3d(g, "GardenWall")
	# north: four sections across x -8..8, facing the house (+z)
	for i in 4:
		var x := -8.0 + WT_WALL_LEN * (i + 0.5) - (4 * WT_WALL_LEN - 16.0) * 0.5
		fit(w, WT_DIO + "garden_wall.glb", "WallN%d" % i, Vector3(x, -0.02, -19.08), WT_WALL_LEN, 0.0, 0)
	# west and east: from the north wall to the house, facing in
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var z := -18.75 + WT_WALL_LEN * (i + 0.5)  # (the last one runs on behind the house, out of sight)
			fit(w, WT_DIO + "garden_wall.glb", ("WallW%d" if side < 0.0 else "WallE%d") % i,
				Vector3(side * 7.47, -0.02, z), WT_WALL_LEN, 90.0, 2)
	# a small shrine in the north-west corner, a stone lantern by the rock on the east side
	fit(w, WT_DIO + "hokora.glb", "Hokora", Vector3(-6.3, -0.02, -17.9), 1.15, 35.0, 1)
	fit(w, WT_DIO + "stone_lantern.glb", "StoneLantern", Vector3(3.5, -0.02, -14.7), 1.25, -20.0, 1)


## Loop 3: the corridor goes on past the garden, sixteen more metres of it, a bulb every four metres,
## and her suitcase at the end. Built here, shown only in loop 3.
func _extension() -> void:
	var e := gate(lvl, "Extension", ["watch_L3"])
	slab(e, "ExtFloor", Vector3(-0.9, -0.1, -26.0), Vector3(0.9, 0.0, -10.0), wm["boards"])
	slab(e, "ExtCeil", Vector3(-1.0, WH, -26.1), Vector3(1.0, WH + 0.12, -10.1), wm["ceiling"], false)
	ww(e, "ExtW", false, -0.9, -26.07, -10.07, wm["woodwall"])
	ww(e, "ExtE", false, 0.9, -26.07, -10.07, wm["woodwall"], [[WT_ALCOVE.x, WT_ALCOVE.y]])
	ww(e, "ExtEnd", true, -26.0, -0.97, 0.97, wm["woodwall"], [[-0.48, 0.48, 2.12]])
	for i in 4:
		var z := -12.5 - i * 4.0
		ext_lights.append(_bulb(e, "Ext%d" % i, Vector3(0, 0, z), 0.75, 4.5, i == 3))
	# old photographs (postcards) pinned along the walls, getting closer together
	for i in 6:
		var z := -13.0 - i * 2.2
		var side := -1.0 if i % 2 == 0 else 1.0
		var ph := fit(e, PH + "postcard_set_01/postcard_set_01.gltf", "Photo%d" % i, Vector3(side * 0.82, 1.35, z), 0.16, -90.0 * side, -1, null, "postcard_0%d" % (i + 1))
		if i == 3:
			# the fourth photograph, beside a panel that is not a wall
			var pb := aabb_of(ph)
			var pu := use_body(it_root, "PhotoUse", pb.get_center(), pb.size + Vector3(0.12, 0.16, 0.16))
			interact(pu, "Look", {"prompt_key": &"watch_prompt_photo", "require_flags": PackedStringArray(["watch_L3"]), "forbid_flags": PackedStringArray(["watch_alcove"]),
				"set_flags": PackedStringArray(["watch_alcove"]), "emit_event": &"watch_photo", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg")})
	var sc := standing(e, PH + "vintage_suitcase/vintage_suitcase.gltf", "Suitcase", Vector3(0.0, 0.0, -25.55), 0.75, 0.0, -1, "vintage_suitcase_01*")
	var sb := aabb_of(sc)
	var su := use_body(it_root, "SuitcaseUse", sb.get_center(), sb.size + Vector3(0.15, 0.1, 0.15))
	interact(su, "Open", {"prompt_key": &"watch_prompt_open", "require_flags": PackedStringArray(["watch_L3"]), "forbid_flags": PackedStringArray(["watch_has_key"]),
		"set_flags": PackedStringArray(["watch_has_key"]), "emit_event": &"watch_got_key", "use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})


## A bare bulb on a pull-chain socket under the ceiling, and its light.
func _bulb(parent: Node3D, nm: String, at: Vector3, energy: float, rng: float, shadow: bool = false) -> OmniLight3D:
	var sock := fit(parent, PH + "pull_chain_light_socket/pull_chain_light_socket.gltf", nm + "Socket", Vector3(at.x, WH - 0.16, at.z), 0.16, 0.0, 1)
	sock.global_position.y += WH - aabb_of(sock).end.y - 0.002
	var by := aabb_of(sock).position.y
	var bulb := fit(parent, PH + "lightbulb_01/lightbulb_01.gltf", nm + "Bulb", Vector3(at.x, by - 0.1, at.z), 0.1, 0.0, 1, null, "", Vector3(180, 0, 0))
	bulb.global_position.y += by + 0.01 - aabb_of(bulb).end.y
	return omni2(parent, nm + "Light", Vector3(at.x, by - 0.18, at.z), Color(1.0, 0.74, 0.46), energy, rng, shadow)


func _lit(l: Node3D, levels: Array) -> void:
	house_lights.append(l)
	light_levels.append(PackedFloat32Array(levels))


func _corridor() -> void:
	var p := node3d(props, "Corridor")
	var clock := against(p, PH + "vintage_grandfather_clock_01/vintage_grandfather_clock_01.gltf", "Clock", Vector3(-0.9 + WT * 0.5, 0.0, 1.7), Vector3(1, 0, 0), 2.1, 1)
	lvl.set_editable_instance(clock, true)
	_clear_glass(clock)
	var cb := aabb_of(clock)
	# round 4: in the last loops her doll sits on top of the clock, looking down the corridor
	var dg := gate(p, "DollClock", ["watch_ge5"])
	fit(dg, WT_DOLL, "Doll", Vector3(cb.get_center().x, cb.end.y, cb.get_center().z), minf(0.3, WH - cb.end.y - 0.04), -90.0, 1)
	var cu := use_body(it_root, "ClockUse", cb.get_center() + Vector3(0.05, 0, 0), cb.size + Vector3(0.1, 0.0, 0.1))
	interact(cu, "Clock", {"prompt_key": &"watch_prompt_clock", "emit_event": &"watch_clock"})
	level_cfg["clock_path"] = clock
	_marker(markers, "ClockFace", Vector3(cb.end.x, cb.position.y + cb.size.y * 0.78, cb.get_center().z), 0.0)
	# a little spill on the dial so its hands read in the dark
	omni2(p, "ClockFaceLight", Vector3(cb.end.x + 0.5, cb.position.y + cb.size.y * 0.8, cb.get_center().z), Color(1.0, 0.8, 0.55), 0.3, 1.2)
	# bulbs: their brightness per loop (1..5)
	_lit(_bulb(p, "CorrN", Vector3(0, 0, -7.0), 0.55, 4.5), [0.55, 0.45, 0.0, 0.6, 0.12, 0.55])
	_lit(_bulb(p, "CorrMid", Vector3(0, 0, -2.0), 0.6, 4.5, true), [0.6, 0.6, 0.5, 0.65, 0.3, 0.6])
	_lit(_bulb(p, "CorrClock", Vector3(0, 0, 3.6), 0.65, 4.5, true), [0.65, 0.55, 0.55, 0.7, 0.42, 0.65])
	_lit(_bulb(p, "CorrS", Vector3(0, 0, 8.0), 0.5, 4.0), [0.5, 0.0, 0.4, 0.55, 0.2, 0.5])
	standing(p, PH + "ceramic_vase_01/ceramic_vase_01.gltf", "VaseNorth", Vector3(0.62, 0.0, -9.6), 0.4, 0.0, 1)


func _bedroom() -> void:
	var p := node3d(props, "Bedroom")
	fit(p, SF + "japanese_futonbed/scene.gltf", "Futon", Vector3(4.3, 0.0, 6.6), 2.0, 90.0)
	var ns := against(p, PH + "painted_wooden_nightstand/painted_wooden_nightstand.gltf", "Nightstand", Vector3(6.0 - WT * 0.5, 0.0, 5.3), Vector3(-1, 0, 0), 0.55, 1)
	var top := aabb_of(ns).end.y
	var nc := aabb_of(ns).get_center()
	fit(p, PH + "vintage_oil_lamp/vintage_oil_lamp.gltf", "Lamp", Vector3(nc.x + 0.05, top, nc.z - 0.12), 0.42, 0.0, 1)
	_lit(omni2(p, "LampLight", Vector3(nc.x - 0.1, top + 0.45, nc.z - 0.12), Color(1.0, 0.66, 0.38), 0.55, 4.0, true), [0.55, 0.5, 0.45, 0.6, 0.32, 0.55])
	var tape := fit(p, PH + "portable_cassette_player/portable_cassette_player.gltf", "Cassette", Vector3(nc.x - 0.02, top, nc.z + 0.13), 0.17, -100.0)
	var tb := aabb_of(tape)
	var tu := use_body(it_root, "CassetteUse", tb.get_center(), tb.size + Vector3(0.18, 0.12, 0.18))
	interact(tu, "Play", {"prompt_key": &"watch_prompt_play", "emit_event": &"lore:tape", "use_sound": load("res://game/assets/freesound/98329_cassette_buttons/play_click.ogg")})
	level_cfg["cassette_path"] = tape
	fit(p, PH + "wall_clock/wall_clock.gltf", "WallClock", Vector3(4.0, 1.75, 2.0 + WT * 0.5 + 0.03), 0.3, 0.0, 1)
	_hide_wardrobe(p, "WardrobeBed", Vector3(2.4, 0.0, 9.0 - WT * 0.5), Vector3(0, 0, -1))
	fit(p, PH + "throw_pillows_01/throw_pillows_01.gltf", "Pillow", Vector3(5.1, 0.18, 6.6), 0.55, 90.0, -1, null, "throw_pillows_01_pillow01")
	# round 4: his old lacquered tansu against the north wall; from loop 3 its drawers stand pulled out
	var shut := gate(p, "TansuShut", [], ["watch_ge3"])
	var ts := against(shut, WT_TANSU, "Tansu", Vector3(5.35, 0.0, 2.0 + WT * 0.5), Vector3(0, 0, 1), 0.8, 1)
	wt_freeze(ts)
	var open := gate(p, "TansuOpen", ["watch_ge3"])
	against(open, WT_TANSU, "Tansu", Vector3(5.35, 0.0, 2.0 + WT * 0.5), Vector3(0, 0, 1), 0.8, 1)
	# loop 3: her doll sits on it, looking at his futon
	var tsb := aabb_of(ts)
	var dg := gate(p, "DollTansu", ["watch_L3"])
	fit(dg, WT_DOLL, "Doll", Vector3(tsb.get_center().x - 0.15, tsb.end.y, tsb.get_center().z - 0.02), 0.34, 145.0, 1)
	_marker(markers, "Wake", Vector3(2.5, 0.05, 6.1), 62.0)
	for n: int in [1, 2, 3, 5, 6]:
		_marker(cps, "Loop%d" % n, Vector3(2.5, 0.05, 6.1), 62.0)
	# second-chance checkpoints: the end of the long corridor with her key (3), by the clock once it is set (6)
	_marker(cps, "Loop3b", Vector3(0.0, 0.05, -24.6), 180.0)
	_marker(cps, "Loop6b", Vector3(0.0, 0.05, 0.4), 0.0)
	_marker(markers, "Start", Vector3(2.5, 0.05, 6.1), 62.0)


## A closet to hide in (JHHideSpot). Round 3: an oshiire, the built-in closet of a Japanese room, in place of
## a western wardrobe: room-shell sides and header standing out from the wall, a pair of fusuma across its
## front with a finger's-width gap between them (he can see out through it when hidden).
func _hide_wardrobe(p: Node3D, nm: String, at: Vector3, nrm: Vector3) -> void:
	var hs := node3d(p, nm)
	var yaw := rad_to_deg(atan2(nrm.x, nrm.z))
	# round 4 (user: the closets looked too big): a narrow one-bay oshiire, not a wall of cupboard
	var w := 1.15
	var dp := 0.7
	var cl := node3d(hs, "Oshiire", at, yaw)  # local +z points into the room; z 0 is the wall's face
	slab(cl, "SideL", Vector3(-w * 0.5, 0.0, 0.0), Vector3(-w * 0.5 + 0.06, WH, dp), wm["plaster"])
	slab(cl, "SideR", Vector3(w * 0.5 - 0.06, 0.0, 0.0), Vector3(w * 0.5, WH, dp), wm["plaster"])
	slab(cl, "Header", Vector3(-w * 0.5 + 0.06, 2.08, dp - 0.06), Vector3(w * 0.5 - 0.06, WH, dp), wm["plaster"])
	slab(cl, "Kamoi", Vector3(-w * 0.5 - 0.01, 2.0, dp - 0.075), Vector3(w * 0.5 + 0.01, 2.08, dp + 0.012), wm["post"], false)
	slab(cl, "Sill", Vector3(-w * 0.5 + 0.06, 0.0, dp - 0.07), Vector3(w * 0.5 - 0.06, 0.018, dp + 0.005), wm["post"], false)
	slab(cl, "PostL", Vector3(-w * 0.5 - 0.01, 0.0, dp - 0.075), Vector3(-w * 0.5 + 0.07, 2.0, dp + 0.012), wm["post"], false)
	slab(cl, "PostR", Vector3(w * 0.5 - 0.07, 0.0, dp - 0.075), Vector3(w * 0.5 + 0.01, 2.0, dp + 0.012), wm["post"], false)
	var la := node3d(cl, "LeafA", Vector3(0, 0, dp - 0.035), 0.0)
	wt_leaf(la, "fusuma", -w * 0.5 + 0.06, -0.011, 1.994, "fus_cream", -0.08)
	var lb := node3d(cl, "LeafB", Vector3(0, 0, dp - 0.035), 0.0)
	wt_leaf(lb, "fusuma", 0.011, w * 0.5 - 0.06, 1.994, "fus_cream", 0.08)
	var bs := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var inside := at + bs * Vector3(0, 0, dp * 0.45)
	inside.y = 0.05
	_marker(hs, "Inside", inside, yaw + 180.0)
	_marker(hs, "Out", at + bs * Vector3(0, 0, dp + 0.6) + Vector3(0, 0.05, 0), yaw + 180.0)
	var u := use_body(hs, "Use", at + bs * Vector3(0, 1.0, dp + 0.04), Vector3(w - 0.1, 1.9, 0.12), yaw)
	interact(u, "Hide", {"prompt_key": &"watch_prompt_hide", "require_flags": PackedStringArray(["watch_L5"])})
	scripted(hs, "res://addons/jhorror_core/interaction/hide_spot.gd", {"enter_sound": load(CREEPY + "closing wood door.wav"),
		"exit_sound": load(CREEPY + "open door.wav"), "look_limit_deg": 30.0})


func _study() -> void:
	var p := node3d(props, "Study")
	# round 3: a low writing desk on the tatami, his cushion before it
	# round 4: a real low Japanese table (its own wave-printed runner), his zabuton before it
	var desk := standing(p, WT_TEA_TABLE, "Desk", Vector3(5.2, -0.03, -1.0), 1.4, 90.0, 2)
	fit(p, WT_ZABUTON, "Zabuton", Vector3(4.25, 0.0, -1.0), 0.56, 8.0)
	var db := aabb_of(desk)
	var top := db.end.y
	var diary := fit(p, PH + "binder_notebook/binder_notebook.gltf", "Diary", Vector3(db.get_center().x - 0.05, top, -1.15), 0.3, 80.0, -1, null, "binder_notebook_closed")
	var dib := aabb_of(diary)
	var du := use_body(it_root, "DiaryUse", dib.get_center(), dib.size + Vector3(0.2, 0.12, 0.2))
	interact(du, "Read", {"prompt_key": &"watch_prompt_read", "emit_event": &"lore:diary", "use_sound": sfx(KN + "rpg_audio/Audio/bookOpen.ogg")})
	fit(p, PH + "stationery_supplies/stationery_supplies.gltf", "Pens", Vector3(db.get_center().x + 0.1, top, -0.5), 0.22, 90.0, -1, null, "stationery_supplies_pencilcup")
	fit(p, PH + "vintage_oil_lamp/vintage_oil_lamp.gltf", "DeskLamp", Vector3(db.get_center().x + 0.12, top, -1.5), 0.4, 0.0, 1)
	var sl := omni2(p, "DeskLight", Vector3(db.get_center().x - 0.1, top + 0.45, -1.5), Color(1.0, 0.66, 0.38), 0.5, 4.0, true)
	_lit(sl, [0.5, 0.0, 0.4, 0.5, 0.2, 0.5])
	level_cfg["study_light"] = sl
	against(p, PH + "wooden_bookshelf_worn/wooden_bookshelf_worn.gltf", "Books", Vector3(3.6, 0.0, 2.0 - WT * 0.5), Vector3(0, 0, -1), 2.0, 1)
	# round 3: the house phone, an old rotary one on a little stand in the corner (a Showa house's denwa-dai)
	var pst := standing(p, PH + "side_table_01/side_table_01.gltf", "PhoneStand", Vector3(1.5, 0.0, -3.55), 0.55, 0.0, 1)
	var psb := aabb_of(pst)
	var phone := fit(p, SF + "rotary_telephone/scene.gltf", "Phone", Vector3(psb.get_center().x, psb.end.y, psb.get_center().z), 0.22, WT_PHONE_YAW)
	var pb := aabb_of(phone)
	var pu := use_body(it_root, "PhoneUse", pb.get_center(), pb.size + Vector3(0.15, 0.1, 0.15))
	interact(pu, "Listen", {"prompt_key": &"watch_prompt_listen", "emit_event": &"watch_phone", "use_sound": sfx(KN + "interface_sounds/Audio/click_004.ogg")})
	level_cfg["phone_path"] = phone
	_hide_wardrobe(p, "WardrobeStudy", Vector3(4.4, 0.0, -4.0 + WT * 0.5), Vector3(0, 0, 1))


func _fumiko_room() -> void:
	var p := node3d(props, "FumikoRoom")
	# round 4: her sickbed, a futon on a low wooden frame; her tea tray on the tatami beside it
	standing(p, WT_FUTON_BED, "Futon", Vector3(4.25, -0.03, -8.4), 1.9, 0.0, 0)
	fit(p, WT_TEA_SET, "TeaTray", Vector3(2.75, 0.0, -8.55), 0.4, 75.0)
	# her low dressing desk under the mirror, a cushion before it; loop 4 (her night) her doll sits on it
	var hd := against(p, WT_SET, "HerDesk", Vector3(2.6, 0.0, -10.0 + WT * 0.5), Vector3(0, 0, 1), 0.9, 0, WT_SET_DESK, true, 90.0)
	var hdb := aabb_of(hd)
	fit(p, WT_ZABUTON, "Zabuton", Vector3(2.6, 0.0, hdb.end.z + 0.38), 0.52, -6.0)
	var dg := gate(p, "DollDesk", ["watch_L4"])
	fit(dg, WT_DOLL, "Doll", Vector3(hdb.get_center().x + 0.28, hdb.end.y, hdb.get_center().z), 0.34, 180.0, 1)
	var ns := against(p, PH + "painted_wooden_nightstand/painted_wooden_nightstand.gltf", "Nightstand", Vector3(6.0 - WT * 0.5, 0.0, -5.0), Vector3(-1, 0, 0), 0.55, 1)
	var top := aabb_of(ns).end.y
	var c := aabb_of(ns).get_center()
	wt_stand_top = Vector3(c.x, top, c.z)
	fit(p, PH + "mantel_clock_01/mantel_clock_01.gltf", "MantelClock", Vector3(c.x, top, c.z + 0.1), 0.3, -90.0)
	fit(p, PH + "vintage_oil_lamp/vintage_oil_lamp.gltf", "Lamp", Vector3(c.x, top, c.z - 0.15), 0.4, 0.0, 1)
	_lit(omni2(p, "LampLight", Vector3(c.x - 0.15, top + 0.45, c.z - 0.15), Color(1.0, 0.62, 0.35), 0.0, 4.0, true), [0.0, 0.0, 0.0, 0.75, 0.0, 0.6])
	against(p, PH + "ornate_mirror_01/ornate_mirror_01.gltf", "Mirror", Vector3(2.6, 0.95, -10.0 + WT * 0.5), Vector3(0, 0, 1), 0.74, 1, "", false)
	standing(p, PH + "ceramic_vase_01/ceramic_vase_01.gltf", "Vase", Vector3(5.5, 0.0, -9.5), 0.42, 0.0, 1)
	standing(p, PH + "vintage_suitcase/vintage_suitcase.gltf", "Bag", Vector3(1.55, 0.0, -9.6), 0.5, 0.0, -1, "vintage_suitcase_02*")
	# her screen across the doorway (loops 1-3); folded against the wall after
	var sg := gate(p, "ScreenClosed", [], ["watch_L5", "watch_ajar", "watch_her_open"])
	# round 3: her fusuma, shut, in the doorway itself (it slides as he holds E in the last loop)
	var su := use_body(sg, "ScreenUse", Vector3(0.95, 1.0, -6.95), Vector3(0.3, 1.9, 1.5))
	interact(su, "Screen", {"prompt_key": &"watch_prompt_screen", "emit_event": &"watch_screen", "forbid_flags": PackedStringArray(["watch_L4", "watch_gauntlet"])})
	# loop 6: hold to slide it open (the progress stays if he lets go to look back down the corridor)
	interact(su, "ScreenHold", {"prompt_key": &"watch_prompt_open_screen", "mode": 1, "hold_time": 7.0, "keep_progress": true,
		"require_flags": PackedStringArray(["watch_gauntlet"]), "emit_event": &"watch_her_open_done",
		"hold_loop_sound": sfx(KN + "rpg_audio/Audio/creak3.ogg")})
	var shut := wt_slider(sg, "Fusuma", 0.9, -7.7, -6.2, "fusuma", "fus_her", {"rest": 0.0})
	cfgs[shut]["hold_source"] = shut.get_path_to(su.get_node("ScreenHold"))
	wt_her_blood(shut)
	# loop 4 (her side, thirteen years ago): the screen slides a hand's width open by itself
	var sa := gate(p, "ScreenAjar", ["watch_ajar"])
	# (the south leaf slides north a hand's width, opening a gap at the south jamb, where he can be seen)
	wt_slider(sa, "Fusuma", 0.9, -7.7, -6.2, "fusuma", "fus_her", {"rest": 1.0, "open_on_show": true,
		"travel": [Vector3.ZERO, Vector3(0.26, 0, 0)] as Array[Vector3]})
	for k: String in ["watch_L5", "watch_her_open"]:
		var so := gate(p, "ScreenOpen_" + k, [k])
		wt_slider(so, "Fusuma", 0.9, -7.7, -6.2, "fusuma", "fus_her", {"rest": 1.0})


func _living() -> void:
	var p := node3d(props, "Living")
	# round 5 (user's downloads): the family kotatsu (village pack) in place of the bare chabudai, its quilt
	# still over it, a cushion on each side (south-west of the middle: her walk from the corner to the
	# kitchen side passes north-east of it)
	var tc := WT_KOTATSU_AT
	var table := standing(p, WT_VIL + "09_House_Furniture/kotatsu.fbx", "Table", tc, 1.5, 0.0, -1)
	var tb := aabb_of(table)
	var tea := fit(p, PH + "tea_set_01/tea_set_01.gltf", "TeaSet", Vector3(tc.x - 0.08, tb.end.y, tc.z - 0.12), 0.46, 15.0)
	lvl.set_editable_instance(tea, true)
	level_cfg["tea_cup_path"] = tea.find_children("tea_set_01_cup_small_02", "", true, false)[0]
	# the New Year boxes nobody opened, on the table's far side
	fit(p, WT_JUBAKO, "Jubako", Vector3(tc.x + 0.2, tb.end.y, tc.z + 0.2), 0.22, 30.0)
	for i in 4:
		var a := deg_to_rad(90.0 * i)
		var at := tc + Vector3(sin(a) * (tb.size.x * 0.5 + 0.28), 0.0, cos(a) * (tb.size.z * 0.5 + 0.28))
		fit(p, WT_ZABUTON, "Zabuton%d" % i, at, 0.56, 90.0 * i + float(i % 2) * 7.0)
	# a painted folding screen standing open along the north wall
	against(p, WT_BYOBU, "Byobu", Vector3(-3.2, 0.0, -4.0 + WT * 0.5), Vector3(0, 0, 1), 1.45, 1, "", true, -90.0)
	# the family altar: an old lacquered cabinet (tansu) against the west wall, candles, a vase, their photographs
	var alt := against(p, WT_TANSU, "Altar", Vector3(-6.0 + WT * 0.5, 0.0, -0.6), Vector3(1, 0, 0), 0.86, 1)
	wt_freeze(alt)
	# the house's lost thing in this dream (the Noh mask Haru brought home) hangs above it, looking into the room
	var ab := aabb_of(alt)
	var at := ab.end.y
	var ax := ab.get_center().x
	# round 5: the butsudan (village pack, a small household altar with doors) standing on the old chest, its
	# back to the wall; the mask hangs higher, above it
	var bt := fit(p, WT_VIL + "09_House_Furniture/household_altar.fbx", "Butsudan", Vector3(ab.position.x + 0.15, at, -0.6), 0.72, 90.0, 1)
	bt.global_position.x += (-6.0 + WT * 0.5 + 0.01) - aabb_of(bt).position.x
	var btb := aabb_of(bt)
	wt_mask(p, "Mask", Vector3(-6.0 + WT * 0.5, btb.end.y + 0.3, -0.6), 90.0)
	var front := btb.end.x + 0.07
	for i in 2:
		var z := -0.6 + (i * 2 - 1) * 0.42
		fit(p, PH + "wooden_candlestick/wooden_candlestick.gltf", "Candle%d" % i, Vector3(ax, at, z), 0.22, 0.0, 1)
		_lit(omni2(p, "CandleLight%d" % i, Vector3(ax + 0.08, at + 0.32, z), Color(1.0, 0.6, 0.3), 0.22, 2.2), [0.22, 0.0, 0.18, 0.25, 0.0, 0.3])
	# photographs: standing up (loops 1, 3, 5), turned face down (2, 4)
	var up := gate(p, "PhotosUp", [], ["watch_L2", "watch_L5"])
	var dn := gate(p, "PhotosDown", ["watch_ge2"], ["watch_L3", "watch_L4", "watch_L6"])
	for i in 2:
		var z := -0.6 + (i * 2 - 1) * 0.115
		fit(up, PH + "postcard_set_01/postcard_set_01.gltf", "Photo%d" % i, Vector3(front, at, z), 0.17, 90.0, -1, null, "postcard_0%d" % (i + 2))
		var pd := fit(dn, PH + "postcard_set_01/postcard_set_01.gltf", "Photo%d" % i, Vector3(front + 0.02, at + 0.002, z), 0.17, 0.0, -1, null, "postcard_0%d" % (i + 2), Vector3(90, 0, 0))
		pd.global_position.y += at + 0.002 - aabb_of(pd).position.y
	var allb := ab.merge(btb)
	var au := use_body(it_root, "AltarUse", allb.get_center() + Vector3(0.05, 0, 0), allb.size + Vector3(0.1, 0.1, 0.1))
	interact(au, "Look", {"prompt_key": &"watch_prompt_look", "require_flags": PackedStringArray(["watch_L2"]), "forbid_flags": PackedStringArray(["watch_has_minute"]),
		"set_flags": PackedStringArray(["watch_has_minute"]), "emit_event": &"watch_got_minute", "use_sound": sfx(KN + "rpg_audio/Audio/creak2.ogg")})
	_lit(_bulb(p, "LivingBulb", Vector3(-3.0, 0, -0.4), 0.45, 5.0, true), [0.45, 0.35, 0.4, 0.5, 0.18, 0.5])
	var sh := against(p, PH + "painted_wooden_shelves/painted_wooden_shelves.gltf", "Shelves", Vector3(-5.5, 0.0, 3.0 - WT * 0.5), Vector3(0, 0, -1), 1.13, 1)
	var shb := aabb_of(sh)
	fit(p, WT_ORNAMENT, "Ornament", Vector3(shb.get_center().x + 0.22, shb.end.y, shb.get_center().z), 0.26, 200.0)
	# her doll: on the shelf in the first two loops; then it is somewhere else each time (bedroom, her room, corridor)
	var dg := gate(p, "DollShelf", [], ["watch_ge3"])
	fit(dg, WT_DOLL, "Doll", Vector3(shb.get_center().x - 0.2, shb.end.y, shb.get_center().z), 0.34, 0.0, 1)


func _kitchen() -> void:
	var p := node3d(props, "Kitchen")
	var cab := against(p, PH + "painted_wooden_cabinet/painted_wooden_cabinet.gltf", "Cabinet", Vector3(-3.4, 0.0, 9.0 - WT * 0.5), Vector3(0, 0, -1), 1.19, 0)
	wt_stain(cab, "m_w_cabinet_stained", Color(0.5, 0.38, 0.28))  # round 4: old stained wood, not white western paint
	var cb := aabb_of(cab)
	var cu := use_body(it_root, "DrawerUse", cb.get_center() + Vector3(0, 0, -0.05), cb.size + Vector3(0.1, 0.1, 0.1))
	interact(cu, "Open", {"prompt_key": &"watch_prompt_open", "require_flags": PackedStringArray(["watch_L1"]), "forbid_flags": PackedStringArray(["watch_has_hour"]),
		"set_flags": PackedStringArray(["watch_has_hour"]), "emit_event": &"watch_got_hour", "use_sound": sfx(KN + "rpg_audio/Audio/drawKnife2.ogg")})
	fit(p, PH + "pot_enamel_01/pot_enamel_01.gltf", "Pot", Vector3(cb.get_center().x - 0.3, cb.end.y, cb.get_center().z), 0.26, 20.0)
	fit(p, PH + "vintage_electric_kettle/vintage_electric_kettle.gltf", "Kettle", Vector3(cb.get_center().x + 0.3, cb.end.y, cb.get_center().z), 0.28, -30.0)
	var st := standing(p, PH + "side_table_01/side_table_01.gltf", "SideTable", Vector3(-1.6, 0.0, 7.9), 0.62, 0.0, 1)
	var sb := aabb_of(st)
	fit(p, PH + "jug_01/jug_01.gltf", "Jug", Vector3(sb.get_center().x + 0.12, sb.end.y, sb.get_center().z - 0.08), 0.24, 60.0)
	var letter := tp_flat_paper(p, "ClinicLetter", Vector3(sb.get_center().x - 0.08, sb.end.y, sb.get_center().z + 0.05), 20.0, Vector2(0.15, 0.21), &"watch_lore_doctor_b")
	var lu := use_body(it_root, "ClinicUse", letter.position + Vector3(0, 0.03, 0), Vector3(0.35, 0.14, 0.35))
	interact(lu, "Read", {"prompt_key": &"watch_prompt_read", "emit_event": &"lore:doctor", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	standing(p, PH + "wooden_bucket_01/wooden_bucket_01.gltf", "Bucket", Vector3(-5.5, 0.0, 3.5), 0.5, 30.0, 1)
	fit(p, PH + "wooden_bowl_01/wooden_bowl_01.gltf", "Bowl", Vector3(-3.0, cb.end.y, cb.get_center().z + 0.05), 0.2, 0.0)
	var cal := note(p, "Note_calendar", Vector3(-2.2, 1.5, 3.0 + WT * 0.5 + 0.002), 0.0, Vector2(0.34, 0.46), &"watch_paper_calendar", 44, 0.0)
	var cu2 := use_body(it_root, "CalendarUse", cal.position, Vector3(0.4, 0.5, 0.1))
	interact(cu2, "Read", {"prompt_key": &"watch_prompt_read", "emit_event": &"lore:calendar", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg")})
	_hide_wardrobe(p, "WardrobeKitchen", Vector3(-6.0 + WT * 0.5, 0.0, 6.6), Vector3(1, 0, 0))
	_lit(_bulb(p, "KitchenBulb", Vector3(-3.4, 0, 5.8), 0.55, 4.5, true), [0.55, 0.45, 0.4, 0.55, 0.22, 0.55])


## The storeroom (nando): her things. Shut behind a second screen until loop 4.
func _back_room() -> void:
	var p := node3d(props, "Store")
	var ns := against(p, PH + "painted_wooden_nightstand/painted_wooden_nightstand.gltf", "Nightstand", Vector3(-6.0 + WT * 0.5, 0.0, -7.0), Vector3(1, 0, 0), 0.62, 1)
	var top := aabb_of(ns).end.y
	var c := aabb_of(ns).get_center()
	against(p, PH + "ornate_mirror_01/ornate_mirror_01.gltf", "Mirror", Vector3(-6.0 + WT * 0.5, top + 0.35, -7.0), Vector3(1, 0, 0), 0.74, 1, "", false)
	var wg := gate(p, "Watch", ["watch_L5"], ["watch_has_watch"])
	fit(wg, PH + "vintage_pocket_watch/vintage_pocket_watch.gltf", "PocketWatch", Vector3(c.x + 0.02, top, c.z + 0.08), 0.08, 30.0, -1, null, "", Vector3(-90, 0, 0))
	var wu := use_body(it_root, "WatchUse", Vector3(c.x, top + 0.05, c.z + 0.08), Vector3(0.4, 0.2, 0.35))
	interact(wu, "Take", {"prompt_key": &"watch_prompt_take", "require_flags": PackedStringArray(["watch_L5"]), "forbid_flags": PackedStringArray(["watch_has_watch"]),
		"set_flags": PackedStringArray(["watch_has_watch"]), "emit_event": &"watch_got_watch", "use_sound": load(OBJ + "PICK UP OBJECT.wav")})
	var od := fit(p, PH + "binder_notebook/binder_notebook.gltf", "OldDiary", Vector3(c.x - 0.02, top, c.z - 0.13), 0.26, 10.0, -1, null, "binder_notebook_closed")
	var ob := aabb_of(od)
	var ou := use_body(it_root, "OldDiaryUse", ob.get_center(), ob.size + Vector3(0.2, 0.1, 0.12))
	interact(ou, "Read", {"prompt_key": &"watch_prompt_read", "emit_event": &"lore:old", "use_sound": sfx(KN + "rpg_audio/Audio/bookOpen.ogg")})
	fit(p, PH + "wooden_candlestick/wooden_candlestick.gltf", "Candle", Vector3(c.x + 0.05, top, c.z - 0.32 + 0.1), 0.2, 0.0, 1)
	_lit(omni2(p, "CandleLight", Vector3(c.x + 0.15, top + 0.3, c.z - 0.2), Color(1.0, 0.58, 0.3), 0.0, 3.0, true), [0.0, 0.0, 0.0, 0.0, 0.35, 0.3])
	for i in 3:
		fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % i, Vector3(-5.4 + i * 0.05, i * 0.0, -9.4 + i * 0.55), 0.48, 12.0 * i)
	box_body(p, "BoxesCol", Vector3(-5.35, 0.25, -8.85), Vector3(0.6, 0.5, 1.6), L_WALL)
	against(p, PH + "painted_wooden_shelves/painted_wooden_shelves.gltf", "Shelves", Vector3(-3.0, 0.0, -10.0 + WT * 0.5), Vector3(0, 0, 1), 1.13, 1)
	standing(p, PH + "wooden_bucket_01/wooden_bucket_01.gltf", "Bucket", Vector3(-1.6, 0.0, -9.5), 0.45, 0.0, 1)
	# round 4: guest cushions stacked away
	for i in 4:
		var z := fit(p, WT_ZABUTON, "Zabuton%d" % i, Vector3(-4.3 + float(i % 2) * 0.03, 0.0, -9.5), 0.56, float(i * 11 % 17) - 8.0)
		if i > 0:
			z.global_position.y += aabb_of(p.get_node("Zabuton%d" % (i - 1))).end.y - 0.008 - aabb_of(z).position.y
	var sg := gate(p, "ScreenClosed", [], ["watch_ge5"])
	# round 3: the storeroom's old wooden sliding door (itado), shut until loop 5
	wt_slider(sg, "Itado", -0.9, -7.4, -6.0, "itado", "boards_old", {"rest": 0.0})
	var su := use_body(sg, "ScreenUse", Vector3(-0.95, 1.0, -6.7), Vector3(0.3, 1.9, 1.4))
	interact(su, "Store", {"prompt_key": &"watch_prompt_store", "thought_key": &"watch_t_store"})
	var so := gate(p, "ScreenOpen", ["watch_ge5"])
	wt_slider(so, "Itado", -0.9, -7.4, -6.0, "itado", "boards_old", {"rest": 1.0})


func _genkan() -> void:
	var p := node3d(props, "Genkan")
	# round 3: the old sliding genkan door (frosted glass, wooden bars) in place of a modern swing door
	var door := wt_genkan_door()
	var du := use_body(it_root, "DoorUse", Vector3(0.0, 1.0, 11.86), Vector3(1.6, 1.9, 0.2))
	interact(du, "Door", {"prompt_key": &"watch_prompt_door", "emit_event": &"watch_front", "use_sound": load(CREEPY + "door key.wav")})
	level_cfg["front_door"] = door
	against(p, PH + "painted_wooden_shelves/painted_wooden_shelves.gltf", "ShoeShelf", Vector3(1.8 - WT * 0.5, 0.0, 10.4), Vector3(-1, 0, 0), 1.0, 1)
	# shoes left on the earth floor, slippers waiting on the step up (round 3: a Japanese entrance)
	fit(p, PP + "shoes/shoes.glb", "Shoes", Vector3(0.45, 0.0, 9.45), 0.3, 170.0)
	fit(p, PP + "slippers/slippers.glb", "Slippers", Vector3(-0.35, 0.0, 8.7), 0.28, 180.0)
	standing(p, PH + "wooden_bucket_01/wooden_bucket_01.gltf", "Bucket", Vector3(-1.45, 0.0, 11.6), 0.45, 0.0, 1)
	fit(p, PH + "wicker_basket_01/wicker_basket_01.gltf", "Basket", Vector3(-1.4, 0.0, 9.6), 0.38, 10.0)
	_lit(_bulb(p, "GenkanBulb", Vector3(0, 0, 10.0), 0.55, 4.0), [0.55, 0.4, 0.4, 0.5, 0.15, 0.55])
	# loop 2 on: the neighbour's note, stuck in the door frame
	var ng := gate(p, "NeighbourNote", ["watch_ge2"], ["watch_L4"])
	# on the inner leaf's bars (their inner face is at z 11.954)
	var nn := note(ng, "Note_neighbour", Vector3(-0.6, 1.35, 11.951), 180.0, Vector2(0.18, 0.24), &"watch_paper_neighbour", 40, 4.0)
	# its use box reaches out past the door's own (front face z 11.76), or aiming at the note only finds the door
	var nu := use_body(ng, "NoteUse", Vector3(nn.position.x, nn.position.y, 11.84), Vector3(0.26, 0.32, 0.24))
	interact(nu, "Read", {"prompt_key": &"watch_prompt_read", "emit_event": &"lore:neighbour", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip3.ogg")})


## Loop 5: the house flooded to the knee (one dark water surface over every floor), things floating on it, and
## slips of paper with the time on them all along the corridor.
func _loop4_dressing() -> void:
	var g := gate(lvl, "Loop4", ["watch_L5"])
	var fm := StandardMaterial3D.new()
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_color = Color(0.07, 0.09, 0.1, 0.8)
	fm.roughness = 0.04
	fm.metallic = 0.75
	slab(g, "Water", Vector3(-5.95, 0.0, -9.95), Vector3(5.95, WT_WATER, 11.95), mat2("m_w_flood", fm), false)
	var fl := node3d(g, "Floaters")
	fit(fl, PH + "postcard_set_01/postcard_set_01.gltf", "Photo1", Vector3(0.2, WT_WATER, -3.2), 0.16, 30.0, -1, null, "postcard_02", Vector3(90, 0, 0))
	fit(fl, PH + "postcard_set_01/postcard_set_01.gltf", "Photo2", Vector3(-0.3, WT_WATER, 5.1), 0.16, -70.0, -1, null, "postcard_03", Vector3(90, 0, 0))
	fit(fl, PH + "postcard_set_01/postcard_set_01.gltf", "Photo3", Vector3(-3.4, WT_WATER, -1.8), 0.16, 140.0, -1, null, "postcard_04", Vector3(90, 0, 0))
	fit(fl, PH + "wooden_bowl_02/wooden_bowl_02.gltf", "Bowl", Vector3(-3.9, WT_WATER - 0.03, 5.0), 0.2, 0.0)
	fit(fl, PH + "throw_pillows_01/throw_pillows_01.gltf", "Pillow", Vector3(2.9, WT_WATER - 0.06, 5.6), 0.5, 20.0, -1, null, "throw_pillows_01_pillow01")
	fit(fl, PH + "wooden_bowl_01/wooden_bowl_01.gltf", "Bowl2", Vector3(3.1, WT_WATER - 0.03, -7.6), 0.18, 0.0)
	fit(fl, PH + "postcard_set_01/postcard_set_01.gltf", "Photo4", Vector3(0.1, WT_WATER, 7.2), 0.16, 200.0, -1, null, "postcard_05", Vector3(90, 0, 0))
	level_cfg["floaters"] = fl
	var slips := [[-0.83, -8.6, 90.0], [0.83, -5.0, -90.0], [-0.83, -4.2, 90.0], [-0.83, -3.4, 90.0], [0.83, -0.6, -90.0],
		[0.83, 0.3, -90.0], [-0.83, 3.0, 90.0], [0.83, 1.4, -90.0], [0.83, 5.6, -90.0], [-0.83, 7.2, 90.0], [0.83, 7.9, -90.0]]
	for i in slips.size():
		var s: Array = slips[i]
		var x: float = s[0] + (0.002 if s[0] < 0 else -0.002)
		note(g, "Note_slip%d" % i, Vector3(x, 1.1 + 0.37 * float(i % 3), s[1]), s[2], Vector2(0.08, 0.24), &"watch_slip", 40, float(i % 5) * 3.0 - 6.0)


func _lights_w() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.42, 0.55)
	env.ambient_light_energy = 0.07
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.02, 0.022, 0.03)
	env.fog_density = 0.035
	we.environment = env
	add(lvl, we, "Env")


func _sounds_w() -> void:
	var s := node3d(lvl, "Sounds")
	var amb := AudioStreamPlayer.new()
	amb.stream = load("res://game/assets/itch/threshold/AMB/AMB_02.wav")
	amb.volume_db = -16.0
	amb.autoplay = true
	amb.bus = &"SFX"
	add(s, amb, "Ambience")
	var wind := AudioStreamPlayer3D.new()
	wind.stream = load(PSX_AMB + "AMBIENCE WIND.wav")
	wind.volume_db = -14.0
	wind.unit_size = 5.0
	wind.autoplay = true
	wind.position = Vector3(0, 1.5, -11.0)
	add(s, wind, "Wind")
	# round 4: the user's recordings. Heavy rain on an old farmhouse roof over the whole house (loop) ...
	var rain := AudioStreamPlayer.new()
	rain.stream = load(WT_FS + "361873_farmhouse_heavy_rain/farmhouse_heavy_rain.ogg")
	rain.volume_db = -8.0
	rain.autoplay = true
	rain.bus = &"SFX"
	add(s, rain, "RainRoof")
	# ... wind in the trees and the old wood creaking, out by the garden glass (loop)
	var creak := AudioStreamPlayer3D.new()
	creak.stream = load(WT_FS + "796198_wind_creaking_wood/wind_creaking_wood.ogg")
	creak.volume_db = -4.0
	creak.unit_size = 4.0
	creak.autoplay = true
	creak.bus = &"SFX"
	creak.position = Vector3(0, 2.0, -10.6)
	add(s, creak, "WindCreak")
	# the furin hanging at the garden glass, now and then
	_wt_random(s, "Furin", Vector3(0.5, 2.1, -10.2), [WT_FS + "501168_furin_wind_chime/furin_wind_chime.wav"], -4.0, 3.0, 14.0, 35.0, 6.0, [])
	# a woman humming far off (her room, behind the screen), loops 1-3; crying in the storeroom, loop 5 on
	_wt_random(s, "HumFar", Vector3(4.5, 1.4, -8.5), [WT_FS + "816687_woman_humming/woman_humming.ogg"], -4.0, 3.0, 70.0, 120.0, 25.0, [], ["watch_L4", "watch_ge5"])
	_wt_random(s, "CryFar", Vector3(-4.5, 1.2, -8.0), [WT_FS + "172738_crying_woman/crying_woman.wav"], -16.0, 3.0, 45.0, 80.0, 20.0, ["watch_ge5"])
	# someone walking in another part of the house (loop 2 on; not on her night)
	var far: Array[String] = []
	for i in range(1, 4):
		far.append(WT_FS + "361862_farmhouse_footsteps/steps_far_0%d.ogg" % i)
	_wt_random(s, "StepsFar", Vector3(-3.5, 1.0, -7.0), far, -8.0, 4.0, 50.0, 95.0, 40.0, ["watch_ge2"], ["watch_L4"])
	# her night (loop 4): the broken music box plays in her room
	var mb := gate(s, "MusicBoxGate", ["watch_L4"])
	_wt_random(mb, "MusicBox", Vector3(5.4, 0.8, -9.3), [WT_FS + "613091_broken_music_box/broken_music_box.ogg"], -8.0, 2.5, 100.0, 140.0, 6.0, ["watch_L4"])


## A JHRandomSoundEmitter: one of `paths` now and then, only while `need` flags are all set (and none of `never`:
## those are a flag gate around it, so it also falls silent when they come on).
func _wt_random(parent: Node3D, nm: String, at: Vector3, paths: Array, db: float, unit: float, t_min: float, t_max: float, first: float,
		need: Array, never: Array = []) -> void:
	var host: Node3D = parent
	if not never.is_empty():
		host = gate(parent, nm + "Gate", [], never)
	var e := AudioStreamPlayer3D.new()
	e.position = at
	e.volume_db = db
	e.unit_size = unit
	e.bus = &"SFX"
	var streams: Array[AudioStream] = []
	for pth: String in paths:
		streams.append(load(pth))
	scripted(e, "res://addons/jhorror_core/audio/random_sound_emitter.gd", {"streams": streams, "interval_min": t_min, "interval_max": t_max,
		"first_delay": first, "require_flags": PackedStringArray(need)})
	add(host, e, nm)


func _spots_and_points() -> void:
	_marker(spots, "PeekKitchen", Vector3(-1.45, 0.0, 5.75), 90.0)
	_marker(spots, "Garden", Vector3(-1.1, -0.02, -14.2), 0.0)
	_marker(spots, "Corner", Vector3(-5.55, 0.0, -3.5), -135.0)
	_marker(spots, "ExtEnd", Vector3(0.0, 0.0, -24.6), 0.0)
	_marker(spots, "Final", Vector3(4.5, 0.0, -6.05), 90.0)
	_marker(spots, "Away", Vector3(0.0, -20.0, 30.0), 0.0)
	_marker(spots, "Genkan", Vector3(0.0, 0.0, 10.6), 180.0)
	var pts := {"C1": Vector3(0, 0, -8.0), "C2": Vector3(0, 0, -4.5), "C3": Vector3(0, 0, -1.8), "C4": Vector3(0, 0, 1.0), "C5": Vector3(0, 0, 3.7),
		"C6": Vector3(0, 0, 5.7), "C7": Vector3(0, 0, 8.3), "G1": Vector3(0, 0, 10.6),
		"S1": Vector3(-2.2, 0, -6.7), "S2": Vector3(-3.8, 0, -6.2), "L1": Vector3(-2.0, 0, -1.9), "L2": Vector3(-4.6, 0, -2.4), "L3": Vector3(-2.2, 0, 1.6),
		"K1": Vector3(-2.0, 0, 5.7), "K2": Vector3(-3.6, 0, 5.6), "F1": Vector3(2.2, 0, -6.9), "F2": Vector3(3.6, 0, -5.4),
		"T1": Vector3(2.1, 0, -1.8), "T2": Vector3(3.2, 0, -0.2), "B1": Vector3(2.0, 0, 3.7), "B2": Vector3(2.4, 0, 5.4)}
	for k: String in pts:
		_marker(waypoints, k, pts[k], 0.0)


## Fumiko: a pale woman in white (Tsukiya, see wt_tsukiya), gliding. The apparition: glimpsed,
## standing in corners, following while unseen, waiting at the end.
func _fumiko() -> Node3D:
	var ppl := node3d(lvl, "People")
	var f := scripted(Node3D.new(), "res://addons/jhorror_core/npc/npc_actor.gd", {"idle_anim": &"Oidle", "walk_anim": &"Owalk", "walk_speed": 0.7,
		"step_volume_db": -20.0}) as Node3D
	f.position = Vector3(0.0, -20.0, 30.0)
	add(ppl, f, "Fumiko")
	f.add_to_group(&"watch_door_opener", true)  # sliding doors open by themselves for her
	var fm := wt_tsukiya(f, 0.13)
	# from the flood on (she hunts) she wears the Hannya mask; once her screen is open at the end, she does not
	wt_hannya_on(f, fm, ["watch_ge5"], ["watch_her_open"])
	return f


## Her body (round 3, user's download): Tsukiya / Ohaguro Bettari from Roblox "The Mimic" (AyoMaX, CC BY, fan
## copy), re-saved in Blender with plain bone names and her arms lowered into the rest pose
## (build/tmp/blender/tsukiya_rest.py). She has no clips: core JHGhostGlide moves her (she glides, leans into her
## travel, sways, her head hangs tilted and jerks now and then). `glow`: a faint cold light added over her own
## textures so she reads in the dark.
const WT_TSUKIYA := "res://game/assets/sketchfab/tsukiya/tsukiya.glb"
const WT_TSUKIYA_H := 1.6


func wt_tsukiya(person: Node3D, glow: float) -> Node3D:
	var m := instance(person, WT_TSUKIYA, "Model", Vector3.ZERO, 0.0)
	lvl.set_editable_instance(m, true)
	m.scale = Vector3.ONE * (WT_TSUKIYA_H / 1.65)  # the file is 1.65 m, feet at its origin
	var ov := StandardMaterial3D.new()
	ov.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ov.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ov.albedo_color = Color(0.5, 0.53, 0.6) * glow
	var shared := mat2("m_w_fumiko_glow_%d" % int(glow * 100), ov)
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_overlay = shared
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var gg := scripted(SkeletonModifier3D.new(), "res://addons/jhorror_core/npc/ghost_glide.gd", {}) as SkeletonModifier3D
	add(sk, gg, "GhostGlide")
	setp(gg, "facing_node", gg.get_path_to(person))
	return m


## Her kill (core JHKillStyle), made from the shared one (tools/build_kill_styles.gd, watch_fumiko.tres): she
## rises from the floor in front of him as before, but her wide sleeves would cover her face if her arms rose
## to his face, so they reach lower, she stops a little further off, and her head hangs further over.
const WT_KILL := "res://game/data/kills/watch_tsukiya.tres"


func wt_kill_style() -> void:
	var src := load("res://game/data/kills/watch_fumiko.tres") as Resource
	var k := src.duplicate(true)
	var steps: Array = (k.get("steps") as Array).duplicate(true)
	var poses := 0
	for st: Dictionary in steps:
		if String(st.get("do", "")) == "pose":
			poses += 1
			if poses == 2:
				st["turns"] = {"@arm_l": Vector3(-68, 0, -18), "@arm_r": Vector3(-68, 0, 18),
					"@forearm_l": Vector3(-30, 0, -8), "@forearm_r": Vector3(-30, 0, 8), "@head": Vector3(-14, 0, 30)}
		elif String(st.get("do", "")) == "approach":
			st["to"] = 0.56
	k.set("steps", steps)
	k.resource_path = ""
	var err := ResourceSaver.save(k, WT_KILL)
	print("kill style watch_tsukiya -> ", error_string(err))


## Loop 4: she walks the house (core JHNoiseHunter on the waypoints; the level plays her walk and run).
func _hunter() -> Node3D:
	var ppl := lvl.get_node("People") as Node3D
	var h := node3d(ppl, "FumikoHunter", Vector3(2.4, 0.0, -6.9), 90.0)
	h.add_to_group(&"watch_door_opener", true)
	var hm2 := wt_tsukiya(h, 0.08)
	wt_hannya_on(h, hm2, [], [])
	var steps: Array[AudioStream] = []
	for i in 5:
		steps.append(sfx(KN + "impact_sounds/Audio/footstep_wood_00%d.ogg" % i))
	scripted(h, "res://addons/jhorror_core/npc/noise_hunter.gd", {"waypoints_root": h.get_path_to(waypoints), "step_sounds": steps,
		"step_interval": 0.75, "chase_sound": load("res://game/assets/itch/threshold/STING/STING_05.wav"),
		"breath_loop": load(CREEPY + "sleeping breathe.wav"), "alert_sound": load("res://game/assets/itch/threshold/VOC/VOC_03.wav"),
		"eye_height": 1.4, "patrol_speed": 0.6, "investigate_speed": 1.0, "chase_speed": 1.8, "hearing_range": 9.0,
		"sight_range": 9.0, "sight_angle_deg": 55.0, "catch_distance": 1.0, "link_distance": 7.0})
	return h


func _zones_w() -> void:
	var z := node3d(lvl, "Zones")
	zone2(z, "w_corr_mid", Vector3(-0.85, 0, 1.0), Vector3(0.85, 2.2, 3.4))
	zone2(z, "w_fdoor", Vector3(-0.85, 0, -8.6), Vector3(0.85, 2.2, -5.2))
	zone2(z, "w_north", Vector3(-0.85, 0, -10.0), Vector3(0.85, 2.2, -6.0))
	zone2(z, "w_living", Vector3(-5.9, 0, -3.9), Vector3(-1.0, 2.2, 2.9))
	zone2(z, "w_study", Vector3(1.0, 0, -3.9), Vector3(5.9, 2.2, 1.9))
	zone2(z, "w_bedroom", Vector3(1.0, 0, 2.1), Vector3(5.9, 2.2, 8.9))
	zone2(z, "w_kitchen", Vector3(-5.9, 0, 3.1), Vector3(-1.0, 2.2, 8.9))
	zone2(z, "w_store", Vector3(-5.9, 0, -9.9), Vector3(-1.0, 2.2, -4.1))
	zone2(z, "w_fumiko", Vector3(1.0, 0, -9.9), Vector3(5.9, 2.2, -4.1))
	zone2(z, "w_herdoor", Vector3(0.95, 0, -7.7), Vector3(2.6, 2.2, -6.2))
	zone2(z, "w_genkan", Vector3(-1.75, 0, 9.0), Vector3(1.75, 2.2, 11.9))
	zone2(z, "w_ext1", Vector3(-0.85, 0, -15.0), Vector3(0.85, 2.2, -14.0))
	zone2(z, "w_ext2", Vector3(-0.85, 0, -19.0), Vector3(0.85, 2.2, -18.0))
	zone2(z, "w_ext3", Vector3(-0.85, 0, -23.0), Vector3(0.85, 2.2, -22.0))
	zone2(z, "w_alcove", Vector3(1.1, 0, WT_ALCOVE.x - 0.8), Vector3(2.5, 2.2, WT_ALCOVE.y + 0.8))
	zone2(z, "w_gap", Vector3(1.5, 0, -6.75), Vector3(2.7, 2.2, -5.9))


func _systems_w(fumiko: Node3D, hunter: Node3D) -> void:
	var start := markers.get_node("Start") as Node3D
	var player := instance(lvl, "res://addons/jhorror_core/player/fp_player.tscn", "Player", start.position, 0.0)
	player.rotation = start.rotation
	lvl.set_editable_instance(player, true)
	player_cfg = {"phone_light_flag": &"watch_no_light", "walk_speed": 1.3, "stamina_seconds": 3.0}
	var st := res_new("res://addons/jhorror_core/audio/footstep_set.gd")
	# round 4: steps cut from the user's recordings (wooden floor; tatami on the tatami rooms)
	var arr: Array[AudioStream] = []
	var tat: Array[AudioStream] = []
	for i in range(1, 7):
		arr.append(load(WT_FS + "536770_wooden_floor_footsteps/step_wood_0%d.ogg" % i))
		tat.append(load(WT_FS + "213299_walking_on_tatami/step_tatami_0%d.ogg" % i))
	st.set("surfaces", {&"wood": arr, &"tatami": tat})
	st.set("default_surface", &"wood")
	st.set("volume_db", -14.0)
	player_steps = save_res(st, DATA_W + "footsteps.tres")
	var ui_font: Font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	var hud := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/hud.gd", {"ui_font": ui_font, "jp_font": ui_font,
		"hand_font": load("res://game/assets/googlefonts/caveat/Caveat-wght.ttf"), "hint_search_root": NodePath("../Interactables")}), "HUD")
	var menus := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/menus.gd", {"ui_font": ui_font, "title_font": load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"),
		"title_key": &"dream_watch_title", "gallery_scene": "res://game/levels/gallery/asset_gallery.tscn"}), "Menus")
	var hum := load("res://game/assets/made_here/murmurs/sonoda/sonoda_hum_01.wav")
	var entries := {
		&"calendar": {"title": "watch_lore_calendar_t", "body": "watch_lore_calendar_b"},
		&"diary": {"title": "watch_lore_diary_t", "body": "watch_lore_diary_b"},
		&"doctor": {"title": "watch_lore_doctor_t", "body": "watch_lore_doctor_b"},
		&"neighbour": {"title": "watch_lore_neighbour_t", "body": "watch_lore_neighbour_b"},
		&"letter": {"title": "watch_lore_letter_t", "body": "watch_lore_letter_b"},
		&"old": {"title": "watch_lore_old_t", "body": "watch_lore_old_b"},
		&"tape": {"title": "watch_rec_tape_t", "body": "watch_rec_tape_b", "recording": true, "sound": hum},
		&"machine1": {"title": "watch_rec_machine1_t", "body": "watch_rec_machine1_b", "recording": true,
			"sound": load("res://game/assets/made_here/murmurs/customer_f/customer_f_mumble_02.wav")},
		&"machine2": {"title": "watch_rec_machine2_t", "body": "watch_rec_machine2_b", "recording": true,
			"sound": load("res://game/assets/itch/threshold/VOC/VOC_03.wav")},
		&"machine3": {"title": "watch_rec_machine3_t", "body": "watch_rec_machine3_b", "recording": true,
			"sound": load("res://game/assets/made_here/murmurs/kuroda/kuroda_mumble_04.wav")},
		&"newspapers": {"title": "watch_lore_news_t", "body": "watch_lore_news_b"},
		&"receipt": {"title": "watch_lore_receipt_t", "body": "watch_lore_receipt_b"},
		&"sonoda": {"title": "watch_lore_sonoda_t", "body": "watch_lore_sonoda_b"},
		&"kept": {"title": "watch_lore_kept_t", "body": "watch_lore_kept_b"},
	}
	var lore := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/lore_reader.gd", {"entries": entries, "ui_font": ui_font,
		"hand_font": load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"), "page_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg"),
		"static_sound": load(PSX_AMB + "AMBIENCE WHITE NOISE.wav"), "counter_key": &"watch_lore_counter"}), "LoreReader")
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
	level_cfg["hunters"] = [lvl.get_path_to(hunter)] as Array[NodePath]
	level_cfg["first_objective"] = &""
	level_cfg["retry_thought"] = &"watch_t_retry"
	level_cfg["sprint_speed"] = 2.0
	level_cfg["catch_sounds"] = [load("res://game/assets/made_here/death/death_hit.wav")] as Array[AudioStream]  # the death sound the user chose
	level_cfg["lore_path"] = lvl.get_path_to(lore)
	level_cfg["fumiko_path"] = lvl.get_path_to(fumiko)
	level_cfg["hunter_path"] = lvl.get_path_to(hunter)
	level_cfg["spots_root"] = lvl.get_path_to(spots)
	level_cfg["her_watch"] = lvl.get_node("Props/FumikoRoom/HerWatch")
	for k: String in ["her_watch", "clock_path", "cassette_path", "phone_path", "front_door", "tea_cup_path", "study_light", "floaters", "lost_door",
			"alcove_light", "custodian_glimpse", "custodian_keeper"]:
		level_cfg[k] = lvl.get_path_to(level_cfg[k])
	level_cfg["clock_face"] = lvl.get_path_to(markers.get_node("ClockFace"))
	var hl: Array[NodePath] = []
	for l: Node3D in house_lights:
		hl.append(lvl.get_path_to(l))
	level_cfg["lights"] = hl
	level_cfg["light_levels"] = light_levels
	var el: Array[NodePath] = []
	for l: Node3D in ext_lights:
		el.append(lvl.get_path_to(l))
	level_cfg["ext_lights"] = el
	level_cfg["tick_sound"] = load("res://game/assets/freesound/323626_clock_tick/tick.ogg")
	level_cfg["tock_sound"] = load("res://game/assets/freesound/323626_clock_tick/tock.ogg")
	# round 5: a real grandfather clock's strike (one stroke cut from the recording) in place of a wall clock's bell
	level_cfg["bell_sound"] = load(WT_FS + "69976_clock_strike/strike_one.ogg")
	level_cfg["creak_sound"] = load("res://game/assets/freesound/124289_floor_creak/creak_2.ogg")
	level_cfg["step_sound"] = sfx(KN + "impact_sounds/Audio/footstep_wood_002.ogg")
	level_cfg["knock_sound"] = load(CREEPY + "knock door.wav")
	level_cfg["whisper"] = load("res://game/assets/itch/threshold/VOC/VOC_03.wav")
	level_cfg["crying"] = load("res://game/assets/itch/threshold/VOC/VOC_05.wav")
	level_cfg["sting"] = load("res://game/assets/itch/threshold/STING/STING_03.wav")
	level_cfg["sting_soft"] = load("res://game/assets/itch/threshold/STING/STING_01.wav")
	level_cfg["slam"] = load(CREEPY + "slamming door.wav")
	level_cfg["switch_sound"] = sfx(KN + "interface_sounds/Audio/switch_006.ogg")
	level_cfg["ring_sound"] = load(OBJ + "CALLING PHONE SFX.wav")
	level_cfg["hum_sound"] = hum
	level_cfg["mumble_sound"] = load("res://game/assets/made_here/murmurs/sonoda/sonoda_mumble_03.wav")
	level_cfg["water_sound"] = fs("219372_water_in_pipes")
	level_cfg["cat_sound"] = fs("110011_cat_meow")
	level_cfg["kuroda_voice"] = load("res://game/assets/made_here/murmurs/kuroda/kuroda_mumble_02.wav")
	level_cfg["isao_grumble"] = load("res://game/assets/made_here/murmurs/customer_m/customer_m_mumble_01.wav")
	level_cfg["pop_sound"] = sfx(KN + "impact_sounds/Audio/impactGlass_light_002.ogg")
	level_cfg["big_sting"] = load("res://game/assets/itch/threshold/HIT/HIT_06.wav")
	level_cfg["flash_sounds"] = [load(CREEPY + "scary impact.wav"), load("res://game/assets/itch/threshold/STING/STING_06.wav")] as Array[AudioStream]
	level_cfg["slide_sound"] = load(CREEPY + "open door.wav")
	level_cfg["heart_sound"] = load(CREEPY + "strong breathe person.wav")
	level_cfg["phone_ring_far"] = load(OBJ + "CALLING PHONE SFX.wav")
	level_cfg["markers_root"] = lvl.get_path_to(markers)
	level_cfg["mirror_sounds"] = [load(CREEPY + "scary impact.wav"), load("res://game/assets/itch/threshold/STING/STING_08.wav")] as Array[AudioStream]


## The clock's imported glass renders near-black and hides the dial: give it a faint clear glass.
func _clear_glass(model: Node) -> void:
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.85, 0.88, 0.9, 0.1)
	g.roughness = 0.08
	g.metallic_specular = 0.6
	var shared := mat2("m_w_clock_glass", g)
	for c: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i: int in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m != null and m.resource_name.contains("glass"):
				mi.set_surface_override_material(i, shared)


# ------------------------------------------------------------------------------------------------ round 2

## A paper tag (預かり札) hanging by a string from a nail: the note() paper plus a thin string above it.
func wt_tag(parent: Node3D, nm: String, at: Vector3, yaw: float, key: StringName, tilt: float = 0.0, big: bool = false) -> Node3D:
	var sz := Vector2(0.075, 0.13) if big else Vector2(0.06, 0.1)
	var t := note(parent, nm, at, yaw, sz, key, 9 if big else 11, tilt)
	var f := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var top := at + Vector3(0, sz.y * 0.5, 0)
	var string_len := 0.14
	var a := top + f * Vector3(0, 0, 0.003)
	slab(parent, nm + "String", a + Vector3(-0.002, 0.0, -0.002), a + Vector3(0.002, string_len, 0.002), mats["wt_string"], false)
	return t


## Loop 3: the long corridor ends at a door that is not this house's: the Lost Property door of a convenience
## store's back corridor, with the staff notice beside it.
func wt_lost_door() -> void:
	mats["wt_string"] = flat2("m_w_string", Color(0.62, 0.12, 0.1), 0.9)
	var e := lvl.get_node("Extension") as Node3D
	var door := against(e, SF + "house_entrance_door/scene.gltf", "LostDoor", Vector3(0.0, 0.0, -26.0 - 0.115), Vector3(0, 0, 1), 2.12, 1, "", true, -90.0)
	_rusty_door(door)  # the very door from the shop's back corridor: rusted steel, grimy window
	var db := aabb_of(door)
	print("lost property door box ", db)
	var du := use_body(it_root, "LostDoorUse", db.get_center() + Vector3(0, 0, 0.12), Vector3(0.9, 1.9, 0.2))
	interact(du, "Door", {"prompt_key": &"watch_prompt_lp", "require_flags": PackedStringArray(["watch_L3"]), "emit_event": &"watch_lp_door",
		"use_sound": load(CREEPY + "door key.wav")})
	# the sign on it, printed and taped
	note(e, "Note_lp", Vector3(0.0, 1.62, db.end.z + 0.004), 0.0, Vector2(0.3, 0.12), &"watch_paper_lp", 60, 0.0)
	# the staff notice on the wall beside it
	var rn := note(e, "Note_rules", Vector3(0.9 - WT * 0.5 - 0.002, 1.45, -24.7), -90.0, Vector2(0.26, 0.36), &"watch_paper_rules", 17, 1.5)
	var ru := use_body(it_root, "RulesUse", rn.position, Vector3(0.1, 0.42, 0.32))
	interact(ru, "Read", {"prompt_key": &"watch_prompt_read", "require_flags": PackedStringArray(["watch_L3"]), "translation_key": &"watch_paper_rules",
		"use_sound": sfx(KN + "rpg_audio/Audio/bookFlip3.ogg")})
	_marker(markers, "LostDoorFace", db.get_center() + Vector3(0, 0.3, 0.2), 0.0)
	level_cfg["lost_door"] = door


## Loop 3: the hidden alcove behind the panel beside the fourth photograph. The tag hangs there, among others.
func wt_alcove() -> void:
	var e := lvl.get_node("Extension") as Node3D
	var x0 := 0.9 + WT * 0.5
	var x1 := 2.6
	var z0 := WT_ALCOVE.x - 0.9
	var z1 := WT_ALCOVE.y + 0.9
	# the panel that slides away (a plain piece of the wall until the photograph is looked at)
	var shut := gate(e, "AlcoveShut", [], ["watch_alcove"])
	_box(shut, "Panel", false, 0.9, WT_ALCOVE.x + 0.05, WT_ALCOVE.y - 0.05, 0.0, W_DOOR_TOP, WT, wm["woodwall"], true)
	var a := node3d(e, "Alcove")
	slab(a, "Floor", Vector3(0.83, -0.1, z0), Vector3(x1, 0.0, z1), wm["tatami"])
	slab(a, "Ceil", Vector3(0.9, WH, z0 - 0.07), Vector3(x1 + 0.07, WH + 0.12, z1 + 0.07), wm["ceiling"], false)
	ww(a, "AlcN", true, z0, x0, x1 + 0.07, wm["earth"])
	ww(a, "AlcS", true, z1, x0, x1 + 0.07, wm["earth"])
	ww(a, "AlcE", false, x1, z0 + 0.07, z1 - 0.07, wm["earth"])
	var ns := against(a, PH + "painted_wooden_nightstand/painted_wooden_nightstand.gltf", "Stand", Vector3(x1 - WT * 0.5, 0.0, (z0 + z1) * 0.5), Vector3(-1, 0, 0), 0.5, 1)
	var nb := aabb_of(ns)
	fit(a, PH + "wooden_candlestick/wooden_candlestick.gltf", "Candle", Vector3(nb.get_center().x, nb.end.y, nb.get_center().z - 0.12), 0.2, 0.0, 1)
	var cl := omni2(a, "CandleLight", Vector3(nb.get_center().x - 0.15, nb.end.y + 0.3, nb.get_center().z - 0.12), Color(1.0, 0.58, 0.3), 0.35, 2.8, true)
	level_cfg["alcove_light"] = cl
	# tags on the back wall, every one tied to a nail: faded ones, an unfinished one, and his
	var wx := x1 - WT * 0.5 - 0.002
	var zc := (z0 + z1) * 0.5
	var spots := [[-0.55, 1.62, &"watch_tag_faded"], [-0.36, 1.48, &"watch_tag_faded"], [0.38, 1.66, &"watch_tag_faded"], [0.56, 1.5, &"watch_tag_unfinished"],
		[-0.62, 1.32, &"watch_tag_faded"], [0.5, 1.3, &"watch_tag_faded"]]
	for i in spots.size():
		var sp: Array = spots[i]
		wt_tag(a, "Tag%d" % i, Vector3(wx, sp[1], zc + sp[0]), -90.0, sp[2], float(i % 3) * 4.0 - 4.0)
	var kt := wt_tag(a, "KeptTag", Vector3(wx, 1.42, zc + 0.02), -90.0, &"watch_tag_kept", 2.0, true)
	var ku := use_body(it_root, "KeptTagUse", kt.position, Vector3(0.12, 0.22, 0.2))
	interact(ku, "Read", {"prompt_key": &"watch_prompt_tag", "require_flags": PackedStringArray(["watch_L3", "watch_alcove"]), "emit_event": &"lore:kept",
		"set_flags": PackedStringArray(["run_kept_watch"]), "use_sound": sfx(KN + "rpg_audio/Audio/cloth2.ogg")})


## New papers and things to find (round 2): the newspapers in the genkan, his Yoake Mart receipt, Mrs Sonoda's
## letter (dropped on the tatami by his futon), the black cat in the garden.
func wt_lore_extra() -> void:
	# newspapers piled inside the door since the 7th (not thirteen years ago)
	var g := gate(props, "Newspapers", [], ["watch_L4"])
	tp_flat_paper(g, "Paper", Vector3(-1.15, 0.0, 11.3), -6.0, Vector2(0.3, 0.4), &"watch_lore_news_b")
	var nu := use_body(g, "NewsUse", Vector3(-1.15, 0.1, 11.3), Vector3(0.5, 0.25, 0.45))
	interact(nu, "Read", {"prompt_key": &"watch_prompt_read", "emit_event": &"lore:newspapers", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	# the receipt on the living-room table, by the tea things
	var table := lvl.find_child("Table", true, false) as Node3D
	var tb := aabb_of(table)
	var rg := gate(props, "Receipt", [], ["watch_L4"])
	var rc := tp_flat_paper(rg, "Receipt", Vector3(tb.get_center().x - 0.24, tb.end.y, tb.get_center().z + 0.2), 74.0, Vector2(0.07, 0.16), &"watch_lore_receipt_b")
	var ru := use_body(rg, "ReceiptUse", rc.position + Vector3(0, 0.03, 0), Vector3(0.3, 0.14, 0.3))
	interact(ru, "Read", {"prompt_key": &"watch_prompt_read", "emit_event": &"lore:receipt", "use_sound": sfx(KN + "rpg_audio/Audio/cloth1.ogg")})
	# Mrs Sonoda's letter on his futon, by the pillow (he reads it at night)
	var fut := lvl.get_node("Props/Bedroom/Futon") as Node3D
	var fb := aabb_of(fut)
	var sg := gate(props, "SonodaLetter", [], ["watch_L4"])
	var lt := tp_flat_paper(sg, "Letter", Vector3(fb.end.x + 0.12, 0.0, fb.position.z - 0.35), 100.0, Vector2(0.16, 0.22), &"watch_lore_sonoda_b")
	var lu := use_body(sg, "SonodaUse", lt.position + Vector3(0, 0.03, 0), Vector3(0.38, 0.16, 0.38))
	interact(lu, "Read", {"prompt_key": &"watch_prompt_read", "emit_event": &"lore:sonoda", "use_sound": sfx(KN + "rpg_audio/Audio/bookOpen.ogg")})
	# loop 1: a black cat in the garden, looking in
	var cg := gate(lvl.get_node("Garden"), "Cat", ["watch_L1"])
	var cat := instance(cg, SF + "black_cat_psx/scene.gltf", "CatModel", Vector3(0.45, -0.02, -10.7), 180.0)
	omni2(cg, "CatMoon", Vector3(0.3, 1.2, -11.4), Color(0.6, 0.68, 0.95), 0.8, 2.0)
	var _unused := cat  # natural size (its mesh boxes ignore the skeleton)


## Loop 4 (her side of the screen, thirteen years ago): her letter and her watch on her nightstand, her bag, and
## the place by the screen where she calls him.
func wt_her_view() -> void:
	var top: Vector3 = wt_stand_top
	var p := lvl.get_node("Props/FumikoRoom") as Node3D
	var g := gate(p, "HerNight", ["watch_L4"])
	var lg := gate(g, "LetterOnStand", [], ["watch_f_letter"])
	var lt := tp_flat_paper(lg, "Letter", Vector3(top.x - 0.143, top.y, top.z + 0.07), 10.0, Vector2(0.12, 0.17), &"watch_lore_letter_b")
	var lu := use_body(lg, "LetterUse", lt.position + Vector3(0, 0.03, 0), Vector3(0.32, 0.16, 0.32))
	interact(lu, "Take", {"prompt_key": &"watch_prompt_her_letter", "require_flags": PackedStringArray(["watch_L4"]), "forbid_flags": PackedStringArray(["watch_f_letter"]),
		"set_flags": PackedStringArray(["watch_f_letter"]), "emit_event": &"watch_f_letter", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg")})
	# (the letter lies in front of the clock, clear of it and of her watch)
	# her watch: outside the gate, the level shows it in loop 4 and at the true ending (one model for both:
	# a third copy of this model leaks an object at the builder's exit)
	var w := fit(p, PH + "vintage_pocket_watch/vintage_pocket_watch.gltf", "HerWatch", Vector3(top.x - 0.13, top.y, top.z - 0.1), 0.08, 30.0, -1, null, "", Vector3(-90, 0, 0))
	var wb := aabb_of(w)
	var wu := use_body(g, "HerWatchUse", wb.get_center(), wb.size + Vector3(0.2, 0.16, 0.2))
	interact(wu, "Time", {"prompt_key": &"watch_prompt_her_time", "require_flags": PackedStringArray(["watch_L4", "watch_f_seen"]), "emit_event": &"watch_f_time"})
	var bag := lvl.get_node("Props/FumikoRoom/Bag") as Node3D
	var bb := aabb_of(bag)
	var bu := use_body(g, "BagUse", bb.get_center(), bb.size + Vector3(0.2, 0.2, 0.2))
	interact(bu, "Pack", {"prompt_key": &"watch_prompt_her_pack", "require_flags": PackedStringArray(["watch_L4", "watch_f_letter"]), "forbid_flags": PackedStringArray(["watch_f_packed"]),
		"set_flags": PackedStringArray(["watch_f_packed"]), "emit_event": &"watch_f_packed", "use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	# by the screen, on her side
	var cu := use_body(g, "CallUse", Vector3(1.62, 1.0, -6.95), Vector3(0.22, 1.9, 1.4))
	interact(cu, "Call", {"prompt_key": &"watch_prompt_her_call", "require_flags": PackedStringArray(["watch_L4", "watch_f_packed"]), "forbid_flags": PackedStringArray(["watch_f_called2"]),
		"emit_event": &"watch_f_call"})
	interact(cu, "Open", {"prompt_key": &"watch_prompt_open", "require_flags": PackedStringArray(["watch_L4", "watch_f_called2"]), "forbid_flags": PackedStringArray(["watch_ajar"]),
		"emit_event": &"watch_f_open"})
	_marker(markers, "GapLook", Vector3(-0.35, 1.7, -6.4), 0.0)
	_marker(cps, "Loop4", Vector3(3.2, 0.05, -6.2), -100.0)


## The doorway in the east wall of her room, walled up until the true ending; a dark little space behind it.
func wt_true_wall() -> void:
	var s := lvl.get_node("Shell") as Node3D
	var shut := gate(s, "HerWallShut", [], ["watch_true"])
	_box(shut, "Filler", false, 6.0, WT_HER_DOOR.x + 0.05, WT_HER_DOOR.y - 0.05, 0.0, W_DOOR_TOP, WT, wm["plaster"], true)
	_box(shut, "FillerSkirt", false, 6.0, WT_HER_DOOR.x + 0.06, WT_HER_DOOR.y - 0.06, 0.0, 0.07, WT + 0.024, wm["post"])
	var b := node3d(s, "Beyond")
	slab(b, "Floor", Vector3(6.07, -0.1, -8.4), Vector3(8.4, 0.0, -5.1), wm["earth"])
	slab(b, "Ceil", Vector3(6.0, WH, -8.5), Vector3(8.5, WH + 0.12, -5.0), wm["ceiling"], false)
	ww(b, "BeyN", true, -8.4, 6.07, 8.47, wm["earth"])
	ww(b, "BeyS", true, -5.1, 6.07, 8.47, wm["earth"])
	ww(b, "BeyE", false, 8.4, -8.33, -5.17, wm["earth"])
	# his watch on her nightstand at the very end, its tag tied on
	var top: Vector3 = wt_stand_top
	var tg := gate(lvl.get_node("Props/FumikoRoom"), "TrueTag", ["watch_true"])
	var tag := note(tg, "Tag", Vector3(top.x - 0.12, top.y + 0.003, top.z + 0.05), 0.0, Vector2(0.075, 0.13), &"watch_tag_kept", 9, 0.0)
	tag.rotation_degrees = Vector3(-90, -90, 0)
	tag.position = Vector3(top.x - 0.12, top.y + 0.0025, top.z + 0.05)
	slab(tg, "TagString", Vector3(top.x - 0.124, top.y + 0.001, top.z - 0.08), Vector3(top.x - 0.12, top.y + 0.004, top.z - 0.012), mats["wt_string"], false)
	_marker(markers, "TrueLook", Vector3(top.x - 0.12, top.y, top.z - 0.02), 0.0)
	_marker(markers, "TrueStand", Vector3(top.x - 0.75, 0.05, top.z + 0.1), -90.0)


## The Custodian, twice: glimpsed through the gap of her screen thirteen years ago (standing in the corridor,
## waiting already), and in the doorway behind her at the true ending. The Wrapped (night walk's
## _custodian_body), its watchful idle = a clerk waiting, hands behind its back.
func wt_custodians() -> void:
	var ppl := lvl.get_node("People") as Node3D
	var made: Array[Node3D] = []
	for e: Array in [["CustodianGlimpse", Vector3(-0.42, 0.0, -6.42), 90.0], ["CustodianKeeper", Vector3(7.0, 0.0, -6.75), -90.0]]:
		var c := node3d(ppl, e[0], Vector3(0, -30, 0), 0.0)
		# The Wrapped (core JHCreatureAnimator): its own watchful idle is the waiting, hands held before it
		_custodian_body(c)
		var fl := omni2(c, "FaceLight", Vector3(0, 2.2, 0.7), Color(0.7, 0.76, 0.9), 0.7, 2.2)
		fl.shadow_enabled = false
		omni2(c, "BackLight", Vector3(0.0, 2.3, -0.7), Color(0.55, 0.62, 0.85), 0.9, 2.6, true)
		# paper tags hang from its hands, held behind its back in its idle (shown once it has stood a moment)
		var tg := node3d(c, "Tags")
		tg.position = WT_TAGS_AT
		for i in 4:
			var tz := (i % 2) * 0.02
			var tx := -0.09 + i * 0.06
			var ty := -(i % 3) * 0.06
			note(tg, "Tag%d" % i, Vector3(tx, ty, tz), 0.0, Vector2(0.05, 0.085), &"watch_tag_faded", 10, float(i * 7 - 10))
			slab(tg, "String%d" % i, Vector3(tx - 0.002, ty + 0.042, tz - 0.002), Vector3(tx + 0.002, 0.42, tz + 0.002), mats["wt_string"], false)
		tg.visible = false
		_marker(markers, e[0] + "At", e[1], e[2])
		made.append(c)
	level_cfg["custodian_glimpse"] = made[0]
	level_cfg["custodian_keeper"] = made[1]


## Which way the rotary phone's model faces (turned so its dial looks into the study).
const WT_PHONE_YAW := 135.0
## Under its hands, held behind its back in its watchful idle (the hands are at about 1.42 m, 0.24 m behind
## its middle): the tags hang from there on long strings, in its own space.
const WT_TAGS_AT := Vector3(-0.03, 1.0, -0.27)


# ------------------------------------------------------------------------------------------------ round 3

## Sliding-door materials. The leaves move, so their textures are mapped in the leaf's own space (not the
## world's) or the paper would swim as the door slides. All from sourced Poly Haven textures.
func wt_door_mats() -> void:
	var defs := {
		# fusuma paper: plaster texture, warm cream / faded grey-green / her pale faded one
		"fus_cream": [PH + "white_stucco_02/", "white_stucco_02", 3.0, Color(0.84, 0.77, 0.6)],
		"fus_green": [PH + "white_stucco_02/", "white_stucco_02", 3.0, Color(0.66, 0.7, 0.56)],
		"fus_her": [PH + "white_stucco_02/", "white_stucco_02", 2.6, Color(0.82, 0.8, 0.74)],
		# shoji paper: fine white stucco, ivory
		"shoji_paper": [PH + "white_stucco_02/", "white_stucco_02", 3.4, Color(0.92, 0.9, 0.82)],
		# lacquered fusuma edges, plain hinoki for shoji, old boards for the wooden doors
		"lacquer": [PH + "hinoki_planks/", "hinoki_planks", 1.4, Color(0.13, 0.085, 0.06)],
		"hinoki": [PH + "hinoki_planks/", "hinoki_planks", 1.2, Color(0.66, 0.54, 0.4)],
		"boards": [PH + "japanese_wooden_wall/", "japanese_wooden_wall", 0.8, Color(0.62, 0.52, 0.42)],
		"boards_old": [PH + "japanese_wooden_wall/", "japanese_wooden_wall", 0.8, Color(0.42, 0.36, 0.3)],
		"stile": [PH + "hinoki_planks/", "hinoki_planks", 1.2, Color(0.34, 0.25, 0.18)],
	}
	for k: String in defs:
		var d: Array = defs[k]
		var m := pbr2("m_w_door_" + k, d[0], d[1], d[2], d[3])
		m.uv1_world_triplanar = false
		if k.begins_with("fus") or k.begins_with("shoji"):
			m.normal_scale = 0.18  # paper: barely any grain
		wm["d_" + k] = mat2("m_w_door_" + k, m)
	var hk := StandardMaterial3D.new()
	hk.albedo_color = Color(0.05, 0.045, 0.04)
	hk.metallic = 0.5
	hk.roughness = 0.45
	wm["d_hikite"] = mat2("m_w_door_hikite", hk)
	# the genkan's frosted glass: moonlight behind it
	var fg := StandardMaterial3D.new()
	fg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fg.albedo_color = Color(0.5, 0.56, 0.64, 0.86)
	fg.roughness = 0.7
	fg.emission_enabled = true
	fg.emission = Color(0.16, 0.2, 0.28)
	wm["d_frosted"] = mat2("m_w_door_frosted", fg)


## One sliding leaf, built in its own space: x from x0 to x1 along the track, y 0..h, centred on z = 0.
## `style`: fusuma (paper on a lacquered edge, round pulls), shoji (paper on a lattice, a board at the foot),
## itado (wooden boards, battens), genkan (frosted glass behind thin horizontal bars, a board at the foot).
## `pull_at`: where along x the pulls (hikite) go; NAN = none. Room-shell work: thin boxes, sourced textures.
func wt_leaf(leaf: Node3D, style: String, x0: float, x1: float, h: float, paper: String, pull_at: float) -> void:
	var t := 0.03  # leaf thickness
	var y0 := 0.006
	var fw := 0.03  # edge width
	# round 4: fusuma and shoji are sourced models now (the fusuma's paper tinted per room; its own round pulls)
	if style == "fusuma" or style == "shoji":
		if style == "fusuma":
			# the model is a pair: the left leaf has its pull at its left end, the right one at its right end
			var right := is_nan(pull_at) or absf(pull_at - x1) < absf(pull_at - x0)
			var tint: Color = (wm["d_" + paper] as StandardMaterial3D).albedo_color * 0.8  # aged paper, not fresh white
			tint.a = 1.0
			wt_leaf_model(leaf, WT_FUSUMA, "R" if right else "L", 0.0, x0, x1, h, t * 0.8, tint, paper)
		else:
			wt_leaf_model(leaf, WT_SET, "Object_59|Object_61", 90.0, x0, x1, h, t, Color(0.95, 0.93, 0.86), "shoji")
		box_body(leaf, "Col", Vector3((x0 + x1) * 0.5, h * 0.5, 0.0), Vector3(x1 - x0, h, t), L_WALL)
		return
	match style:
		"fusuma", "itado":
			var face: Material = wm["d_" + paper]
			var edge: Material = wm["d_lacquer"] if style == "fusuma" else wm["d_stile"]
			slab(leaf, "Face", Vector3(x0 + 0.01, y0 + 0.01, -t * 0.4), Vector3(x1 - 0.01, h - 0.01, t * 0.4), face, false)
			_wt_frame(leaf, x0, x1, y0, h, fw, t, edge)
			if style == "itado":
				for i in 3:
					var yy := y0 + 0.35 + i * (h - 0.7) * 0.5
					slab(leaf, "Batten%d" % i, Vector3(x0 + fw, yy - 0.02, -t * 0.5 - 0.004), Vector3(x1 - fw, yy + 0.02, t * 0.5 + 0.004), edge, false)
		"shoji", "genkan":
			var foot := 0.34 if style == "shoji" else 0.3
			var wood: Material = wm["d_hinoki"] if style == "shoji" else wm["d_stile"]
			var pane: Material = wm["d_shoji_paper"] if style == "shoji" else wm["d_frosted"]
			slab(leaf, "Foot", Vector3(x0 + 0.01, y0 + 0.01, -t * 0.4), Vector3(x1 - 0.01, y0 + foot, t * 0.4), wm["d_boards"] if style == "shoji" else wood, false)
			slab(leaf, "Pane", Vector3(x0 + 0.01, y0 + foot, -0.006), Vector3(x1 - 0.01, h - 0.01, 0.006), pane, false)
			_wt_frame(leaf, x0, x1, y0, h, fw, t, wood)
			slab(leaf, "Rail", Vector3(x0 + fw, y0 + foot - 0.015, -t * 0.5), Vector3(x1 - fw, y0 + foot + 0.015, t * 0.5), wood, false)
			var s := 0.014  # bar width
			var bt := t * 0.8
			if style == "shoji":
				# kumiko: two uprights and a row of cross bars every ~25 cm
				for i in 2:
					var xx := lerpf(x0, x1, (i + 1) / 3.0)
					slab(leaf, "KumikoV%d" % i, Vector3(xx - s * 0.5, y0 + foot + 0.015, -bt * 0.5), Vector3(xx + s * 0.5, h - fw, bt * 0.5), wood, false)
				var rows := int((h - fw - foot) / 0.25)
				for i in range(1, rows + 1):
					var yy := y0 + foot + i * (h - fw - foot - y0) / float(rows + 1)
					slab(leaf, "KumikoH%d" % i, Vector3(x0 + fw, yy - s * 0.5, -bt * 0.5 + 0.001), Vector3(x1 - fw, yy + s * 0.5, bt * 0.5 - 0.001), wood, false)
			else:
				# yokoshige: thin horizontal bars close together over the glass, one upright down the middle
				var xm := (x0 + x1) * 0.5
				slab(leaf, "Upright", Vector3(xm - 0.012, y0 + foot + 0.015, -bt * 0.5), Vector3(xm + 0.012, h - fw, bt * 0.5), wood, false)
				var n := int((h - fw - foot) / 0.11)
				for i in range(1, n):
					var yy := y0 + foot + i * (h - fw - foot - y0) / float(n)
					slab(leaf, "Bar%d" % i, Vector3(x0 + fw, yy - 0.008, -bt * 0.5 + 0.001), Vector3(x1 - fw, yy + 0.008, bt * 0.5 - 0.001), wood, false)
	if not is_nan(pull_at):
		# a recessed pull on both faces (proud of the face, not of the edge: the leaves pass each other)
		for side: float in [-1.0, 1.0]:
			var zf := side * (t * 0.4 + 0.003)
			slab(leaf, "Pull%d" % int(side), Vector3(pull_at - 0.025, 0.86, zf - 0.002), Vector3(pull_at + 0.025, 0.94, zf + 0.002), wm["d_hikite"], false)
	# one collision box for the whole leaf
	box_body(leaf, "Col", Vector3((x0 + x1) * 0.5, h * 0.5, 0.0), Vector3(x1 - x0, h, t), L_WALL)


## A sliding leaf from a sourced model: only the meshes named in `parts` ("a|b"; "L"/"R" = the left or right leaf
## of a two-leaf model), turned `turn` degrees, stretched to fill x0..x1 and 0.006..h, `depth` thick round z 0.
## Each tint gets its own copy of the model's material (shared by every leaf of that tint).
func wt_leaf_model(leaf: Node3D, path: String, parts: String, turn: float, x0: float, x1: float, h: float, depth: float, tint: Color, tint_key: String) -> void:
	var fitn := node3d(leaf, "Fit")
	var m := instance(fitn, path, "Model", Vector3.ZERO, turn)
	lvl.set_editable_instance(m, true)
	var inv := fitn.global_transform.affine_inverse()
	var meshes: Array[MeshInstance3D] = []
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		meshes.append(c as MeshInstance3D)
	var keep: Array[MeshInstance3D] = []
	if parts == "L" or parts == "R":
		# the leaf whose centre lies on that side
		for mi: MeshInstance3D in meshes:
			var cx := (inv * mi.global_transform * mi.mesh.get_aabb()).get_center().x
			if (cx > 0.0) == (parts == "R"):
				keep.append(mi)
				break
	else:
		for mi: MeshInstance3D in meshes:
			if String(mi.name) in parts.split("|"):
				keep.append(mi)
	var b := AABB()
	var first := true
	for mi: MeshInstance3D in meshes:
		mi.visible = mi in keep
		if not mi.visible:
			continue
		var bb := inv * mi.global_transform * mi.mesh.get_aabb()
		b = bb if first else b.merge(bb)
		first = false
		var src := mi.mesh.surface_get_material(0) as StandardMaterial3D
		var key := "m_w_leaf_%s_%s" % [tint_key, src.resource_name.to_lower().replace(" ", "_").replace(".", "_")]
		if not wm.has(key):
			var dm := src.duplicate() as StandardMaterial3D
			dm.albedo_color = tint
			wm[key] = mat2(key, dm)
		mi.material_override = wm[key]
	var y0 := 0.006
	var s := Vector3((x1 - x0) / b.size.x, (h - y0) / b.size.y, depth / b.size.z)
	fitn.scale = s
	fitn.position = Vector3(x0 - b.position.x * s.x, y0 - b.position.y * s.y, -(b.position.z + b.size.z * 0.5) * s.z)


func _wt_frame(leaf: Node3D, x0: float, x1: float, y0: float, h: float, fw: float, t: float, m: Material) -> void:
	slab(leaf, "EdgeL", Vector3(x0, y0, -t * 0.5), Vector3(x0 + fw, h, t * 0.5), m, false)
	slab(leaf, "EdgeR", Vector3(x1 - fw, y0, -t * 0.5), Vector3(x1, h, t * 0.5), m, false)
	slab(leaf, "EdgeT", Vector3(x0 + fw, h - fw, -t * 0.5 + 0.001), Vector3(x1 - fw, h, t * 0.5 - 0.001), m, false)
	slab(leaf, "EdgeB", Vector3(x0 + fw, y0, -t * 0.5 + 0.001), Vector3(x1 - fw, y0 + fw, t * 0.5 - 0.001), m, false)


## A pair of sliding leaves across a doorway in a corridor wall at x = `wall_x`, from z `a` to `b`: they meet
## in the middle when shut and slide into the wall either side when open (a pocket, so the doorway stays as
## wide as it was; a hand's breadth of each leaf stays out at the jamb, with its pull). Returns the root
## (a dream_watch_slider.gd). `cfg` goes to the slider (rest, interactive, open_on_show, hold_source, travel).
func wt_slider(parent: Node3D, nm: String, wall_x: float, a: float, b: float, style: String, paper: String, cfg: Dictionary) -> Node3D:
	var root := node3d(parent, nm, Vector3(wall_x, 0.0, (a + b) * 0.5), 90.0)
	# local +x runs towards -z (north); the two tracks sit 2.2 cm either side of the wall's middle
	var w := b - a
	var half := w * 0.5
	var h := W_DOOR_TOP - 0.006
	var la := node3d(root, "LeafA", Vector3(0, 0, -0.022), 0.0)  # north half, shut position
	wt_leaf(la, style, -0.015, half, h, paper, half - 0.07)
	var lb := node3d(root, "LeafB", Vector3(0, 0, 0.022), 0.0)  # south half
	wt_leaf(lb, style, -half, 0.015, h, paper, -half + 0.07)
	var keep := 0.1  # what stays out at the jamb when open
	var travel: Array[Vector3] = [Vector3(half - keep + 0.015, 0, 0), Vector3(-(half - keep + 0.015), 0, 0)]
	if cfg.has("travel"):
		travel = cfg["travel"]
	var leaves: Array[NodePath] = [root.get_path_to(la), root.get_path_to(lb)]
	# the study's shoji: a light paper door's own slide (round 5); the heavier doors the wooden one
	var snd := WT_FS + ("843263_shoji_sliding/shoji_slide.ogg" if style == "shoji" else "346776_sliding_door_wood/slide_slow.ogg")
	var sc := {"leaves": leaves, "travel": travel, "slide_sound": load(snd)}
	for k: String in cfg:
		if k != "travel":
			sc[k] = cfg[k]
	if bool(cfg.get("interactive", false)):
		# the pull at the free edge of the north leaf: there shut and open
		var u := use_body(la, "Use", Vector3(half - 0.08, 1.0, 0.0), Vector3(0.22, 1.8, 0.32))
		interact(u, "Slide", {"prompt_key": &"watch_prompt_slide"})
	scripted(root, "res://game/scripts/dream_watch_slider.gd", sc)
	return root


## Round 3 (user, 27 Dec): every room off the corridor has a Japanese sliding door now, each kind its own:
## fusuma (living room, his room, her room), shoji (the study), wooden itado (kitchen, storeroom).
## They start open (his room shut: he wakes behind it), slide when used, and open by themselves when Fumiko
## or the one who walks the house comes up to them.
func wt_room_doors() -> void:
	var d := node3d(lvl, "SlidingDoors")
	wt_slider(d, "Living", -0.9, -2.8, -1.0, "fusuma", "fus_cream", {"rest": 0.5, "interactive": true})
	wt_slider(d, "Kitchen", -0.9, 5.0, 6.4, "itado", "boards", {"rest": 1.0, "interactive": true})
	wt_slider(d, "Study", 0.9, -2.6, -1.0, "shoji", "shoji_paper", {"rest": 0.5, "interactive": true})
	wt_slider(d, "Bedroom", 0.9, 3.0, 4.4, "fusuma", "fus_green", {"rest": 0.0, "interactive": true})


## The genkan: an old two-leaf sliding door of frosted glass behind thin wooden bars (shut; it does not open).
func wt_genkan_door() -> Node3D:
	var root := node3d(props.get_node("Genkan"), "FrontDoor", Vector3(0.0, 0.0, 12.0), 0.0)
	var h := 2.12 - 0.006
	var la := node3d(root, "LeafA", Vector3(0, 0, -0.022), 0.0)
	wt_leaf(la, "genkan", -0.9, 0.015, h, "", -0.07)
	var lb := node3d(root, "LeafB", Vector3(0, 0, 0.022), 0.0)
	wt_leaf(lb, "genkan", -0.015, 0.9, h, "", 0.07)
	# the track in the floor (dark wood, just proud of the earth floor)
	slab(root, "Sill", Vector3(-0.9, 0.0, -0.06), Vector3(0.9, 0.012, 0.06), wm["d_stile"], false)
	return root


## Loop 6: "あけて" (open it) written in blood across her fusuma, on the corridor side, when the cold one comes;
## it runs when it shows (blood_words; the level calls run()). Child of the north leaf, so it slides with the
## door. The leaf's corridor face is at local z -0.015.
func wt_her_blood(shut: Node3D) -> void:
	var leaf := shut.get_node("LeafA") as Node3D
	var g := gate(leaf, "Blood", ["watch_gauntlet"])
	var l := blood_words(g, "Words", &"watch_blood_open", Vector3(0.36, 1.45, -0.015), 180.0, 90 * 0.0022, 1, true)
	l.visible = true  # the gate shows and hides it


## The tansu model's rest pose has its drawers pulled out; its clip starts with them shut. Hold it on that first
## frame (the clip autoplays at speed 0). Without this the drawers stand open (used in the later loops).
func wt_freeze(n: Node3D) -> void:
	lvl.set_editable_instance(n, true)
	for c: Node in n.find_children("*", "AnimationPlayer", true, false):
		var ap := c as AnimationPlayer
		ap.speed_scale = 0.0
		wt_frozen.append(ap)  # autoplay is set once the level is out of the tree (Godot warns otherwise)


## The ko-omote mask (rigged: its mesh box is not where it shows), 21 cm tall, its back flat on a wall.
## `at` = the point on the wall face at the mask's middle height; `yaw` = the way it looks (90 = +x).
## Measured with an orthographic probe: at 1/1144 scale it spans x -0.3..0.3, y -0.475..0.525, z -0.083..0.29.
func wt_mask(parent: Node3D, nm: String, at: Vector3, yaw: float) -> Node3D:
	var s := 0.21
	var m := instance(parent, WT_MASK, nm, Vector3.ZERO, yaw, s / 1144.0)
	var fwd := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)) * Vector3(0, 0, 1)
	m.global_position = at + fwd * (0.083 * s + 0.004) - Vector3(0, 0.025 * s, 0)
	return m


## Darken a model's own materials (texture kept, multiplied by `tint`): one shared copy per surface.
func wt_stain(n: Node3D, nm: String, tint: Color) -> void:
	lvl.set_editable_instance(n, true)
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src == null:
				continue
			var key := "%s_%d" % [nm, i]
			if not wm.has(key):
				var dm := src.duplicate() as BaseMaterial3D
				dm.albedo_color = src.albedo_color * tint
				wm[key] = mat2(key, dm)
			mi.set_surface_override_material(i, wm[key])


## A table model made low (its height squashed to `height`), standing on the floor, solid.
func wt_low(parent: Node3D, path: String, nm: String, at: Vector3, size_m: float, yaw: float, axis: int, height: float) -> Node3D:
	var n := fit(parent, path, nm, at, size_m, yaw, axis)
	var b := aabb_of(n)
	n.scale.y *= height / b.size.y
	b = aabb_of(n)
	n.global_position.y += at.y - b.position.y
	b = aabb_of(n)
	box_body(parent, nm + "_Body", b.get_center(), b.size, L_WALL)
	return n


# ------------------------------------------------------------------------------------------------ round 5
# (user, 28 Dec: their downloads used; the rooms lived-in, not empty; every route, hiding place and beat kept)

const WT_HANNYA_W := 0.27  # the mask's width on her face (metres)
const WT_HANNYA_UP := 0.13  # its middle above the head bone
const WT_HANNYA_FWD := 0.07  # and forward of it


## The Hannya mask (tadeomosconi, CC BY) on her face: a BoneAttachment3D on her head bone, so
## it moves with her walk; shown by a flag gate (`need` all set, none of `never`). The mask faces -x in its model.
func wt_hannya_on(person: Node3D, model: Node3D, need: Array, never: Array) -> void:
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bn := "head" if sk.find_bone("head") >= 0 else "Head"
	var hb := sk.find_bone(bn)
	var ba := BoneAttachment3D.new()
	ba.bone_name = bn
	add(sk, ba, "HannyaBone")
	var bone_g := sk.global_transform * sk.get_bone_global_pose(hb)
	ba.global_transform = bone_g
	var g := gate(ba, "Hannya", need, never)
	var m := instance(g, WT_HANNYA, "Mask", Vector3.ZERO, 0.0)
	lvl.set_editable_instance(m, true)
	var fwd := person.global_basis.z.normalized()
	var face := Basis(Vector3.UP, atan2(fwd.x, fwd.z) + PI * 0.5)  # its -x turned to look where she looks
	m.global_transform = Transform3D(face, bone_g.origin)
	var b := aabb_of(m)
	var s := WT_HANNYA_W / maxf(minf(b.size.x, b.size.z), 0.001)
	m.global_transform = Transform3D(face.scaled(Vector3.ONE * s), bone_g.origin)
	b = aabb_of(m)
	var target := bone_g.origin + Vector3(0, WT_HANNYA_UP, 0) + fwd * WT_HANNYA_FWD
	m.global_position += target - b.get_center()
	_hannya_skin(m)


## A prop against a wall with its back on it (no body): wall decoration.
func wt_wall(parent: Node3D, path: String, nm: String, at: Vector3, nrm: Vector3, size_m: float, axis: int = -1) -> Node3D:
	return against(parent, path, nm, at, nrm, size_m, axis, "", false)


func wt_dress() -> void:
	var PHV := WT_VIL
	# --- the living room: a tokonoma in the south wall (a raised board, a post), the hanging scroll in it, a
	# vase on the board; a paper floor lamp (andon) in the south-east corner, lit low
	var lv := lvl.get_node("Props/Living") as Node3D
	var tz := 3.0 - WT * 0.5
	slab(lv, "TokoBoard", Vector3(-3.65, 0.0, tz - 0.5), Vector3(-2.35, 0.13, tz), wm["post"])
	slab(lv, "TokoPost", Vector3(-3.72, 0.0, tz - 0.5), Vector3(-3.62, WH, tz - 0.4), wm["post"], false)
	slab(lv, "TokoHead", Vector3(-3.72, 2.0, tz - 0.06), Vector3(-2.3, 2.08, tz), wm["post"], false)
	wt_wall(lv, PHV + "09_House_Furniture/hanging_scroll.fbx", "Scroll", Vector3(-3.0, 0.5, tz), Vector3(0, 0, -1), 1.32, 1)
	fit(lv, PH + "antique_ceramic_vase_01/antique_ceramic_vase_01.gltf", "TokoVase", Vector3(-2.62, 0.13, tz - 0.25), 0.34, 0.0, 1)
	standing(lv, PHV + "16_Lamps_And_Signs/lamp_paper_stand.fbx", "Andon", Vector3(-1.32, 0.0, 2.55), 0.8, 20.0, 1)
	_lit(omni2(lv, "AndonLight", Vector3(-1.32, 0.55, 2.55), Color(1.0, 0.72, 0.42), 0.3, 2.6), [0.3, 0.25, 0.0, 0.3, 0.12, 0.3])
	wt_wall(lv, PH + "hanging_picture_frame_01/hanging_picture_frame_01.gltf", "Frame", Vector3(-1.75, 1.45, -4.0 + WT * 0.5), Vector3(0, 0, 1), 0.5, 1)

	# --- the kitchen: a real old one. The clay stove (kamado) against the west wall, firewood beside it, a water
	# jar; the stone sink against the south wall; the kitchen shelf on the north wall; a rice barrel and a
	# pickle tub on the floor; the iron kettle on the stove. (Her route K1-K2 and the closet stay clear.)
	var kt := lvl.get_node("Props/Kitchen") as Node3D
	var kb := kt.get_node("Bucket") as Node3D
	kb.global_position += Vector3(-1.35 - (-5.5), 0, 0)  # the old bucket moves to the doorway side
	var st := against(kt, PHV + "10_Kitchen_And_Hearth/stove_clay_double.fbx", "Kamado", Vector3(-6.0 + WT * 0.5, 0.0, 4.35), Vector3(1, 0, 0), 1.55, 2)
	var stb := aabb_of(st)
	fit(kt, PHV + "10_Kitchen_And_Hearth/firewood_stack.fbx", "Firewood", Vector3(-5.35, 0.0, 3.0 + WT * 0.5 + 0.13), 0.95, 0.0, 0)
	standing(kt, PHV + "10_Kitchen_And_Hearth/water_jar.fbx", "WaterJar", Vector3(-5.6, 0.0, stb.end.z + 0.36), 0.5, 15.0, 0)
	against(kt, PHV + "10_Kitchen_And_Hearth/sink_stone.fbx", "Sink", Vector3(-5.05, 0.0, 9.0 - WT * 0.5), Vector3(0, 0, -1), 1.1, 0)
	against(kt, PHV + "10_Kitchen_And_Hearth/shelf_kitchen.fbx", "KitchenShelf", Vector3(-4.0, 0.0, 3.0 + WT * 0.5), Vector3(0, 0, 1), 1.15, 0)
	standing(kt, PHV + "10_Kitchen_And_Hearth/rice_barrel.fbx", "RiceBarrel", Vector3(-2.45, 0.0, 8.62), 0.4, 10.0, 0)
	standing(kt, PHV + "10_Kitchen_And_Hearth/pickle_tub.fbx", "PickleTub", Vector3(-1.45, 0.0, 8.6), 0.4, 0.0, 0)

	# --- the storeroom: her things put away. A wide old drawer chest with her folded futon on it and a tansu
	# along the south wall, a bucket and a folding stool, pots and the brass candlesticks on the shelves
	var sr := lvl.get_node("Props/Store") as Node3D
	var dr := against(sr, PH + "vintage_wooden_drawer_01/vintage_wooden_drawer_01.gltf", "DrawerChest", Vector3(-4.65, 0.0, -4.0 - WT * 0.5), Vector3(0, 0, -1), 1.25, 0)
	var drb := aabb_of(dr)
	fit(sr, PHV + "09_House_Furniture/futon_folded.fbx", "FutonFolded", Vector3(drb.get_center().x + 0.1, drb.end.y, drb.get_center().z + 0.04), 0.8, 180.0, 0)
	against(sr, PHV + "09_House_Furniture/tansu_chest.fbx", "Tansu", Vector3(-2.35, 0.0, -4.0 - WT * 0.5), Vector3(0, 0, -1), 0.9, 0)
	standing(sr, PH + "wooden_bucket_02/wooden_bucket_02.gltf", "Bucket2", Vector3(-5.55, 0.0, -5.35), 0.5, 0.0, 0)
	standing(sr, PH + "folding_wooden_stool/folding_wooden_stool.gltf", "Stool", Vector3(-4.65, 0.0, -8.35), 0.45, 25.0, 0)
	var shl := sr.get_node("Shelves") as Node3D
	var shb := aabb_of(shl)
	fit(sr, PH + "ceramic_pot/ceramic_pot.gltf", "Pot", Vector3(shb.get_center().x, shb.end.y, shb.get_center().z + 0.02), minf(0.3, shb.size.x - 0.04), 20.0, 0)
	var tsb := aabb_of(sr.get_node("Tansu") as Node3D)
	fit(sr, PH + "brass_candleholders/brass_candleholders.gltf", "Candlesticks", Vector3(tsb.get_center().x, tsb.end.y, tsb.get_center().z), minf(0.7, tsb.size.x - 0.1), 0.0, 0)

	# --- the study: their photograph on his desk, a print on the north wall
	var sd := lvl.get_node("Props/Study") as Node3D
	var dsk := aabb_of(sd.get_node("Desk") as Node3D)
	fit(sd, PH + "standing_picture_frame_02/standing_picture_frame_02.gltf", "DeskPhoto", Vector3(dsk.get_center().x + 0.18, dsk.end.y, -0.82), 0.2, 180.0, 1)  # (its face looks +x)
	wt_wall(sd, PH + "hanging_picture_frame_01/hanging_picture_frame_01.gltf", "Frame", Vector3(2.85, 1.35, -4.0 + WT * 0.5), Vector3(0, 0, 1), 0.55, 1)
	standing(sd, PH + "wooden_stool_01/wooden_stool_01.gltf", "Stool", Vector3(5.55, 0.0, 1.45), 0.42, 10.0, 1)
	fit(sd, PH + "ceramic_vase_03/ceramic_vase_03.gltf", "Vase", Vector3(5.55, 0.42, 1.45), 0.3, 0.0, 1)

	# --- her room: the little tea table (Poly Haven) by her futon with her tea tray on it, a framed photo on her
	# dressing desk; on her night (thirteen years ago) the Hannya mask lies on that desk
	var fr := lvl.get_node("Props/FumikoRoom") as Node3D
	var tray := fr.get_node("TeaTray") as Node3D
	var tt := standing(fr, PH + "chinese_tea_table/chinese_tea_table.gltf", "TeaTable", Vector3(2.75, 0.0, -8.55), 0.55, 75.0, 0)
	tray.global_position.y += aabb_of(tt).end.y - aabb_of(tray).position.y
	var hd := aabb_of(fr.get_node("HerDesk") as Node3D)
	var hg := gate(fr, "HannyaDesk", ["watch_L4"])
	var dm := fit(hg, WT_HANNYA, "Hannya", Vector3(hd.get_center().x - 0.18, hd.end.y, hd.get_center().z), 0.28, 15.0, -1, null, "", Vector3(0, 0, -90))
	_hannya_skin(dm)
	fit(fr, PH + "standing_picture_frame_01/standing_picture_frame_01.gltf", "DeskPhoto", Vector3(hd.get_center().x + 0.05, hd.end.y, hd.get_center().z - 0.05), 0.2, -90.0, 1)

	# --- the corridor: two old photographs on the walls; a potted plant by the garden glass
	var cr := lvl.get_node("Props/Corridor") as Node3D
	wt_wall(cr, PH + "hanging_picture_frame_01/hanging_picture_frame_01.gltf", "FrameE", Vector3(0.9 - WT * 0.5, 1.45, -3.3), Vector3(-1, 0, 0), 0.42, 1)
	wt_wall(cr, PH + "hanging_picture_frame_01/hanging_picture_frame_01.gltf", "FrameW", Vector3(-0.9 + WT * 0.5, 1.45, -5.2), Vector3(1, 0, 0), 0.42, 1)
	standing(cr, PH + "potted_plant_01/potted_plant_01.gltf", "Plant", Vector3(-0.55, 0.0, -9.55), 0.9, 30.0, 1)

	# --- the genkan: a broom by the door
	var gk := lvl.get_node("Props/Genkan") as Node3D
	fit(gk, PH + "wooden_broom/wooden_broom.gltf", "Broom", Vector3(1.6, 0.0, 11.6), 1.3, 90.0, 1)


## The mask's own plain red made a deep lacquer red that faintly reads in the dark (like her pallor); its black
## outline shell (its own material) is kept.
func _hannya_skin(m: Node3D) -> void:
	lvl.set_editable_instance(m, true)
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var mat := mi.mesh.surface_get_material(0)
		if mat != null and not mat.resource_name.begins_with("Outline"):
			mi.material_override = _hannya_mat()


func _hannya_mat() -> Material:
	if not wm.has("hannya"):
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color(0.48, 0.06, 0.05)
		hm.roughness = 0.45
		hm.emission_enabled = true
		hm.emission = Color(0.4, 0.04, 0.03)
		hm.emission_energy_multiplier = 0.22
		wm["hannya"] = mat2("m_w_hannya", hm)
	return wm["hannya"]


# ------------------------------------------------------------------------------------------------ round 6
# (user, 28 Dec: her room, the study and his bedroom still felt empty. More of their things, all sourced:
# the village pack's furniture, Poly Haven props. Fumiko's routes, every closet's way out, the screen, the
# walled-up doorway and the end marks are kept clear.)

## Where the boards of the worn bookshelf (Poly Haven) are, as a share of its height (measured from its mesh).
const WT_SHELF_BOARDS: Array[float] = [0.054, 0.19, 0.326, 0.466, 0.621, 0.806]


func wt_dress_rooms() -> void:
	var PHV := WT_VIL
	var HF := PHV + "09_House_Furniture/"
	# --- her room: her kyodai (low dressing mirror) and a cushion before it, her chest of drawers with the hina
	# dolls on it and her kimono stand along the north wall; her sewing machine by the door; a hanging scroll
	# over her bed; a paper lamp at its head
	var fr := lvl.get_node("Props/FumikoRoom") as Node3D
	var nz := -4.0 - WT * 0.5
	against(fr, HF + "dressing_mirror_low.fbx", "Kyodai", Vector3(1.45, 0.0, nz), Vector3(0, 0, -1), 1.0, 1)
	fit(fr, WT_ZABUTON, "KyodaiZabuton", Vector3(1.45, 0.0, -4.95), 0.48, 4.0)
	var tch := against(fr, HF + "tansu_chest.fbx", "HerTansu", Vector3(2.6, 0.0, nz), Vector3(0, 0, -1), 0.95, 0)
	var tcb := aabb_of(tch)
	fit(fr, PHV + "13_Festival_And_Dolls/doll_emperor.fbx", "HinaEmperor", Vector3(tcb.get_center().x - 0.17, tcb.end.y, tcb.get_center().z), 0.26, 190.0, 1)
	fit(fr, PHV + "13_Festival_And_Dolls/doll_empress.fbx", "HinaEmpress", Vector3(tcb.get_center().x + 0.17, tcb.end.y, tcb.get_center().z), 0.23, 170.0, 1)
	against(fr, HF + "futon_hung.fbx", "KimonoStand", Vector3(3.85, 0.0, nz), Vector3(0, 0, -1), 1.3, 0)
	against(fr, HF + "sewing_machine.fbx", "SewingMachine", Vector3(0.9 + WT * 0.5, 0.0, -8.75), Vector3(1, 0, 0), 0.92, 1)
	wt_wall(fr, HF + "hanging_scroll.fbx", "Scroll", Vector3(6.0 - WT * 0.5, 0.75, -8.4), Vector3(-1, 0, 0), 1.2, 1)
	standing(fr, PHV + "16_Lamps_And_Signs/lamp_paper_stand.fbx", "Andon", Vector3(5.6, 0.0, -8.85), 0.7, 15.0, 1)

	# --- the study: a cabinet and the electric fan, a chest of drawers under the print, a hanging scroll over
	# his desk, his abacus on it; the bookshelf filled with his ledgers, papers, bottles and boxes
	var sd := lvl.get_node("Props/Study") as Node3D
	against(sd, HF + "tansu_chest.fbx", "Chest", Vector3(2.6, 0.0, -4.0 + WT * 0.5), Vector3(0, 0, 1), 0.95, 0)
	var chb := aabb_of(sd.get_node("Chest") as Node3D)
	fit(sd, PHV + "11_School_And_Bath/register_crossed_out.fbx", "OpenLedger", Vector3(chb.get_center().x - 0.12, chb.end.y, chb.get_center().z + 0.02), 0.34, 8.0, 0)
	fit(sd, PHV + "10_Kitchen_And_Hearth/sake_bottle.fbx", "Sake", Vector3(chb.get_center().x + 0.3, chb.end.y, chb.get_center().z - 0.02), 0.3, -20.0, 1)
	against(sd, HF + "tansu_wide_open.fbx", "Cabinet", Vector3(1.95, 0.0, 2.0 - WT * 0.5), Vector3(0, 0, -1), 1.5, 1)
	standing(sd, HF + "electric_fan.fbx", "Fan", Vector3(5.62, 0.0, -3.55), 0.55, -40.0, 1)
	wt_wall(sd, HF + "hanging_scroll.fbx", "Scroll", Vector3(6.0 - WT * 0.5, 0.78, -1.0), Vector3(-1, 0, 0), 1.2, 1)
	var dsk := aabb_of(sd.get_node("Desk") as Node3D)
	fit(sd, PHV + "11_School_And_Bath/abacus.fbx", "Abacus", Vector3(5.05, dsk.end.y, -1.5), 0.3, 90.0, -1)
	var bs := aabb_of(sd.get_node("Books") as Node3D)
	var bx := bs.get_center().x
	var bz := bs.get_center().z
	var by := func(i: int) -> float: return bs.position.y + WT_SHELF_BOARDS[i] * bs.size.y + 0.002
	fit(sd, PH + "wicker_basket_02/wicker_basket_02.gltf", "ShelfBasket", Vector3(bx - 0.32, by.call(0), bz), 0.42, 0.0, 0)
	fit(sd, PH + "ceramic_pot/ceramic_pot.gltf", "ShelfPot", Vector3(bx + 0.36, by.call(0), bz), 0.22, 0.0, 1)
	fit(sd, PHV + "11_School_And_Bath/register_crossed_out.fbx", "ShelfLedger", Vector3(bx - 0.3, by.call(1), bz), 0.36, 180.0, 0)
	wt_stack(sd, "ShelfBinders", Vector3(bx + 0.3, by.call(1), bz), 3, 0.28)
	fit(sd, PHV + "10_Kitchen_And_Hearth/sake_bottle.fbx", "ShelfSake", Vector3(bx - 0.38, by.call(2), bz), 0.22, 160.0, 1)
	fit(sd, PH + "wooden_bowl_01/wooden_bowl_01.gltf", "ShelfBowl", Vector3(bx + 0.02, by.call(2), bz), 0.2, 0.0, 0)
	fit(sd, PHV + "10_Kitchen_And_Hearth/teapot.fbx", "ShelfTeapot", Vector3(bx + 0.38, by.call(2), bz), 0.18, 200.0, 0)
	fit(sd, PH + "ceramic_vase_03/ceramic_vase_03.gltf", "ShelfVase", Vector3(bx - 0.35, by.call(3), bz), 0.22, 0.0, 1)
	fit(sd, PH + "standing_picture_frame_01/standing_picture_frame_01.gltf", "ShelfPhoto", Vector3(bx + 0.25, by.call(3), bz), 0.18, 90.0, 1)
	wt_stack(sd, "ShelfBinders2", Vector3(bx - 0.25, by.call(4), bz), 4, 0.26)
	fit(sd, PH + "alarm_clock_01/alarm_clock_01.gltf", "ShelfClock", Vector3(bx + 0.33, by.call(4), bz), 0.14, 180.0, 1)
	fit(sd, WT_JUBAKO, "ShelfJubako", Vector3(bx - 0.2, by.call(5), bz), 0.2, 10.0)
	fit(sd, PH + "wooden_lantern_01/wooden_lantern_01.gltf", "ShelfLantern", Vector3(bx + 0.3, by.call(5), bz), 0.24, 0.0, 1)

	# --- his bedroom: the futons folded away in the corner, a tall cabinet, the tea tray by his pillow, a basket
	# of clothes, a paper lamp by the door and a hanging scroll on the west wall
	var bd := lvl.get_node("Props/Bedroom") as Node3D
	var f0 := fit(bd, HF + "futon_folded.fbx", "FoldedFuton0", Vector3(5.38, 0.0, 8.55), 0.95, 0.0, 0)
	var f1 := fit(bd, HF + "futon_folded.fbx", "FoldedFuton1", Vector3(5.36, 0.0, 8.55), 0.92, 6.0, 0)
	f1.global_position.y += aabb_of(f0).end.y - 0.01 - aabb_of(f1).position.y
	var fb := aabb_of(f0).merge(aabb_of(f1))
	box_body(bd, "FoldedFutons_Body", fb.get_center(), fb.size, L_WALL)
	against(bd, HF + "tansu_wide_open.fbx", "Cabinet", Vector3(6.0 - WT * 0.5, 0.0, 3.8), Vector3(-1, 0, 0), 1.5, 1)
	fit(bd, PHV + "10_Kitchen_And_Hearth/tray_tea_set.fbx", "TeaTray", Vector3(4.95, 0.0, 7.62), 0.36, 20.0, 0)
	fit(bd, PHV + "11_School_And_Bath/basket_clothes.fbx", "ClothesBasket", Vector3(3.45, 0.0, 2.4), 0.48, 5.0, 0)
	standing(bd, PHV + "16_Lamps_And_Signs/lamp_paper_stand.fbx", "Andon", Vector3(1.3, 0.0, 2.42), 0.7, -10.0, 1)
	wt_wall(bd, HF + "hanging_scroll.fbx", "Scroll", Vector3(0.9 + WT * 0.5, 0.75, 6.7), Vector3(1, 0, 0), 1.2, 1)


## A stack of `n` closed binders lying flat (his ledgers), each a little turned; bottom-centre at `at`.
func wt_stack(parent: Node3D, nm: String, at: Vector3, n: int, size_m: float) -> void:
	var y := at.y
	for i in n:
		var b := fit(parent, PH + "binder_notebook/binder_notebook.gltf", "%s%d" % [nm, i], Vector3(at.x, y, at.z), size_m, 90.0 + float(i * 13 % 11) - 5.0, -1, null, "binder_notebook_closed")
		y = aabb_of(b).end.y - 0.002
