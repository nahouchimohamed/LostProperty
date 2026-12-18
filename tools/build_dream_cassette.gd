extends "res://tools/build_dream_hospital.gd"
## Builds the dream "The Cassette" (game/levels/dreams/cassette.tscn): the night of 16 December, the 49th
## day after her friend Yui Fujimura vanished, when Mio Kanzaki (16) went back into Minami High after dark
## for the four tapes Yui hid. The school is dark; Mio has a small plastic torch whose batteries run down.
## Act 1-2: the one who is It (Inoue Sachiko, the girl who hid in 1987) moves only while no light is on her;
## four tapes (2-B, the music room, the library, the nurse's office), the last one over the PA. Act 3: the
## front doors stay shut; the emergency exit opens onto the covered walkway and the gym, where Sachiko
## plays hide-and-seek properly (she counts on the stage: move; she asks "mou ii kai?": hide, light off, keep
## still). Two keys open the gym's back door. Secret: knock back on the locked girls' toilet and it opens
## (the kept tag hangs in the third stall). True ending: the Custodian keeps her.
## Room shell (walls, floor, ceiling, trim, glass) from sourced textures; every prop is a sourced model
## (Poly Haven CC0, Sketchfab door and locker, poly.pizza batteries/keys/books, the user's Mixamo secretary as It (Teke Teke),
## Katcho female as Yui, The Wrapped as the Custodian, Sketchfab black cat). Round 4 (27 Dec): the user's
## downloads: Japanese desks and chairs, getabako and duckboards, the wall blackboard, lectern and cubbies, an
## upright piano, squat toilets, old lockers; the gym's room tone, chalk, crickets, a real basketball and chime.
## Run: tools\godot.cmd --headless --path . -s res://tools/build_dream_cassette.gd

const OUT_C := "res://game/levels/dreams/cassette.tscn"
const DIR_C := "res://game/levels/dreams/cassette/"
const DATA_C := "res://game/data/dreams/cassette/"
const PZ := "res://game/assets/polypizza/"
const DOOR := "res://game/assets/sketchfab/house_entrance_door/scene.gltf"
const DOOR_W := 0.94  # door leaf (and its gap in the wall)
const DTOP := 2.13
const WAY_TOP := 2.2  # top of open doorways
## The way the school desk and chair models face (yaw that turns them to face -x, the blackboard).
const DESK_YAW := 90.0
const CHAIR_YAW := -90.0
## Round 4 (27 Dec): the user's downloads. Japanese school desk and chair (Sketchfab, yuuuusukeeee), both made
## facing +z (the pupil looks along +z), so yaw -90 turns them to the blackboard on the west wall.
const CS_DESK := "res://game/assets/sketchfab/school_desk/school_desk_lite.glb"
const CS_CHAIR := "res://game/assets/sketchfab/school_chair/scene.gltf"
const CS_J_YAW := -90.0
const CS_PIANO := "res://game/assets/sketchfab/vintage_upright_piano/scene.gltf"
const CS_PIANO_PARTS := "Main_Body_Main_Body_Piano_0|Main_Body_Legs_Main_Body_Piano_0|Cube2_Main_Body_Piano_0|Cube1_Main_Body_Piano_0|Cube_Main_Body_Piano_0|Stool_Legs_Bench_0|Stool_Body_Bench_0|Side_Trimming_Decorative_0|Under_Trimming_Decorative_0|Trimming_Decorative_0|Keys_Backboard_Decorative_0|Cylinder_Decorative_0|Holder_Decorative_0|Pedals_Decorative_0|White_Keys_Piano_Keys_0|Black_Keys_Piano_Keys_0|Side_KEys_Piano_Keys_0"
const CS_SQUAT := "res://game/assets/sketchfab/japanese_squat_toilet/scene.gltf"
const CS_SQUAT_PART := "Cube_076_Cube_001_Material_001_0"
const CS_FS := "res://game/assets/freesound/"
## The stair hall (28 Dec, the user: "like the stairs in the school"): one flight up to a landing where the
## fire shutter is down. Steps are room shell (the downloaded stairwell is one 3-floor mesh that cannot be cut).
const CS_HS := 4.6        # stair hall ceiling
const CS_LAND := 2.1      # landing height
const CS_RISE_N := 12     # steps of 17.5 cm
const CS_FZ0 := -6.0      # foot of the flight
const CS_FZ1 := -9.12     # its top edge (26 cm treads)
const CS_FW := 1.6        # half width of the flight

var rooms_root: Node3D
var it_points: Node3D
var stage: Node3D  # where staged scares put things
var chalk_font: Font


func _build() -> void:
	mat_dir = DIR_C
	data_dir = DATA_C
	for d: String in [DIR_C + "materials", DATA_C]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	lvl = Node3D.new()
	lvl.name = "DreamCassette"
	get_root().add_child(lvl)
	placeholder_mat = load(DIR + "materials/m_placeholder.tres")
	chalk_font = load("res://game/assets/googlefonts/yomogi/Yomogi-Regular.ttf")
	markers = node3d(lvl, "Markers")
	it_root = node3d(lvl, "Interactables")
	props = node3d(lvl, "Props")
	cps = node3d(lvl, "Checkpoints")
	rooms_root = node3d(lvl, "Rooms")
	it_points = node3d(lvl, "ItPoints")
	stage = node3d(lvl, "Stage")
	_cmats()
	cs_make_pieces()
	_c_shell()
	_genkan()
	_corridor()
	_classrooms()
	_stairs()
	_music_room()
	_broadcast_room()
	_nurse_office()
	_c_staff_room()
	_west_wing()
	_library()
	_courtyard()
	cs_toilet_room()
	cs_walkway()
	cs_gym()
	cs_extras()
	_c_lights()
	_c_sounds()
	_it_graph()
	var it := _it()
	var yui := _yui()
	cs_custodian()
	cs_gym_points()
	_c_zones()
	_c_systems(it, yui)

	# notes lying in the level look like the note in the hand (paper, hand, ink: the lore styles)
	lore_papers({"Props/Toilet/KeptTag": "cassette_kept", "Props/Library/Note_paper1987": "news", "Props/Staff/Note_lostfound": "lostfound",
		"Props/Broadcast/Note_bcastlog": "bcastlog", "Props/Stairs/Note_notice": "notice",
		"Props/Class2B/PassedNote": "passed", "Props/Genkan/Note_mio_diary": "diary"})

	get_root().remove_child(lvl)
	for a: Node in cs_autoplay:
		a.set(&"autoplay", true)
	for e: Array in pending:
		var n: Node = e[0]
		n.set_script(load(e[1]))
		for k: String in e[2]:
			typed_assign(n, k, e[2][k])
	lvl.set_script(load("res://game/scripts/dream_cassette.gd"))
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
	err = ResourceSaver.save(ps, OUT_C)
	print("saved ", OUT_C, " err=", err)
	print("placeholders: ", ", ".join(made_placeholders))
	lvl.free()
	quit()


func _cmats() -> void:
	hm["wall"] = pbr2("m_c_wall", PH + "plastered_wall_02/", "plastered_wall_02", 0.5, Color(0.74, 0.72, 0.64))
	hm["wall_dark"] = pbr2("m_c_wall_dark", PH + "grey_plaster/", "grey_plaster", 0.5, Color(0.5, 0.52, 0.5))
	hm["trim"] = flat2("m_c_trim", Color(0.3, 0.27, 0.22), 0.8)
	hm["wood"] = pbr2("m_c_floor_wood", PH + "old_wood_floor/", "old_wood_floor", 0.5, Color(0.62, 0.54, 0.44))
	hm["lino"] = pbr2("m_c_floor_lino", PH + "old_linoleum_flooring_01/", "old_linoleum_flooring_01", 0.4, Color(0.64, 0.66, 0.62))
	hm["tile"] = pbr2("m_c_floor_tile", PH + "interior_tiles/", "interior_tiles", 0.6, Color(0.6, 0.6, 0.58))
	hm["white"] = pbr2("m_c_floor_white", PH + "long_white_tiles/", "long_white_tiles", 0.5, Color(0.7, 0.72, 0.72))
	hm["ceiling"] = pbr2("m_c_ceiling", PH + "grey_plaster/", "grey_plaster", 0.6, Color(0.55, 0.55, 0.52))
	hm["ground"] = pbr2("m_c_ground", PH + "concrete_floor_worn_001/", "concrete_floor_worn_001", 0.4, Color(0.42, 0.42, 0.4))
	hm["outer"] = pbr2("m_c_outer", PH + "painted_concrete/", "painted_concrete", 0.35, Color(0.5, 0.52, 0.5))
	hm["plate"] = flat2("m_c_switch", Color(0.82, 0.8, 0.74), 0.6)
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.5, 0.6, 0.66, 0.16)
	g.roughness = 0.06
	g.metallic = 0.5
	hm["glass"] = mat2("m_c_glass", g)
	mats["paper"] = flat2("m_c_paper", Color(0.82, 0.8, 0.72), 0.95)


# ------------------------------------------------------------------------------------------------ shell
# Plan (metres; x east, z south): the main corridor x -33..22, z -3..0. North of it (z -11..-3): classrooms
# 2-A (x -30..-21), 2-B (-21..-12), 2-C (-12..-3), the stair hall (-3..3), the music room (3..14), the
# broadcast room (14..22). South of it: windows onto the courtyard (x -30..-3), the genkan (-3..3, front
# doors at z 9), the nurse's office (3..10), the staff room (10..22). West wing: corridor x -33..-30 down to
# z 17, the library (x -30..-16, z 9..17) off it, a toilet door at its end.

## A wall along x at z, from x0 to x1, with gaps [[a, b, top], ...] (a header from top to the ceiling).
func _wall_x(nm: String, x0: float, x1: float, z: float, gaps: Array = [], m: Material = null) -> void:
	var cur := x0
	var i := 0
	for gp: Array in gaps:
		if gp[0] > cur:
			hwall("%s_%d" % [nm, i], cur, z, gp[0], z, m)
		slab(lvl.get_node("Shell"), "%s_Head%d" % [nm, i], Vector3(gp[0], gp[2], z - T * 0.5), Vector3(gp[1], H, z + T * 0.5), m if m != null else hm["wall"])
		cur = gp[1]
		i += 1
	if cur < x1:
		hwall("%s_%d" % [nm, i], cur, z, x1, z, m)


## A wall along z at x, from z0 to z1 (z0 < z1), with gaps [[a, b, top], ...].
func _wall_z(nm: String, z0: float, z1: float, x: float, gaps: Array = [], m: Material = null) -> void:
	var cur := z0
	var i := 0
	for gp: Array in gaps:
		if gp[0] > cur:
			hwall("%s_%d" % [nm, i], x, cur, x, gp[0], m)
		slab(lvl.get_node("Shell"), "%s_Head%d" % [nm, i], Vector3(x - T * 0.5, gp[2], gp[0]), Vector3(x + T * 0.5, H, gp[1]), m if m != null else hm["wall"])
		cur = gp[1]
		i += 1
	if cur < z1:
		hwall("%s_%d" % [nm, i], x, cur, x, z1, m)


## A wall of windows from a0 to a1 (along x at `fixed` z, or along z at `fixed` x): low wall, glass, header,
## a frame post every ~2.3 m.
func _window_wall(nm: String, a0: float, a1: float, fixed: float, along_x: bool) -> void:
	var s := lvl.get_node("Shell")
	var lo := func(a: float, y: float, b: float) -> Vector3: return Vector3(a, y, fixed + b) if along_x else Vector3(fixed + b, y, a)
	slab(s, nm + "Low", lo.call(a0, 0.0, -T * 0.5), lo.call(a1, 0.9, T * 0.5), hm["wall"])
	slab(s, nm + "Head", lo.call(a0, 2.3, -T * 0.5), lo.call(a1, H, T * 0.5), hm["wall"])
	slab(s, nm + "Sill", lo.call(a0, 0.9, -T * 0.5 - 0.03), lo.call(a1, 0.93, T * 0.5 + 0.03), hm["trim"], false)
	slab(s, nm + "Glass", lo.call(a0, 0.93, -0.01), lo.call(a1, 2.3, 0.01), hm["glass"], false)
	var gl := lvl.get_node("Shell/" + nm + "Glass") as GeometryInstance3D
	gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c: Vector3 = (lo.call(a0, 1.6, 0.0) + lo.call(a1, 1.6, 0.0)) * 0.5
	var sz := Vector3(absf(a1 - a0), 1.4, T) if along_x else Vector3(T, 1.4, absf(a1 - a0))
	box_body(s, nm + "GlassCol", c, sz, L_WALL)
	var n := maxi(1, int(round(absf(a1 - a0) / 2.3)))
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		var w := 0.06
		slab(s, "%sPost%d" % [nm, i], lo.call(clampf(a - w, minf(a0, a1), maxf(a0, a1)), 0.93, -T * 0.5 + 0.02), lo.call(clampf(a + w, minf(a0, a1), maxf(a0, a1)), 2.3, T * 0.5 - 0.02), hm["trim"], false)


func _c_shell() -> void:
	var s := node3d(lvl, "Shell")
	# floors (side by side, never overlapping)
	slab(s, "FloorCorr", Vector3(-33.2, -0.1, -3.0), Vector3(22.2, 0.0, 0.0), hm["lino"])
	slab(s, "FloorWest", Vector3(-33.2, -0.1, 0.0), Vector3(-30.0, 0.0, 17.2), hm["lino"])
	slab(s, "FloorClass", Vector3(-30.0, -0.1, -11.2), Vector3(-3.0, 0.0, -3.0), hm["wood"])
	slab(s, "FloorStair", Vector3(-3.0, -0.1, -11.2), Vector3(3.0, 0.0, -3.0), hm["lino"])
	slab(s, "FloorMusic", Vector3(3.0, -0.1, -11.2), Vector3(14.0, 0.0, -3.0), hm["wood"])
	slab(s, "FloorBcast", Vector3(14.0, -0.1, -11.2), Vector3(22.2, 0.0, -3.0), hm["lino"])
	slab(s, "FloorGenkan", Vector3(-3.0, -0.1, 0.0), Vector3(3.0, 0.0, 9.2), hm["tile"])
	slab(s, "FloorNurse", Vector3(3.0, -0.1, 0.0), Vector3(10.0, 0.0, 9.2), hm["white"])
	slab(s, "FloorStaff", Vector3(10.0, -0.1, 0.0), Vector3(22.2, 0.0, 9.2), hm["lino"])
	slab(s, "FloorLib", Vector3(-30.0, -0.1, 9.0), Vector3(-15.8, 0.0, 17.2), hm["wood"])
	slab(s, "FloorYard", Vector3(-30.0, -0.1, 0.0), Vector3(-3.0, 0.0, 9.0), hm["ground"])
	# ceilings (none over the courtyard)
	# the stair hall (x -3..3, z -11..-3) rises to CS_HS over the flight; the rest of the block stays at H
	slab(s, "CeilMain", Vector3(-33.2, H, -11.2), Vector3(-3.0, H + 0.15, 0.0), hm["ceiling"], false)
	slab(s, "CeilMainE", Vector3(3.0, H, -11.2), Vector3(22.2, H + 0.15, 0.0), hm["ceiling"], false)
	slab(s, "CeilMainMid", Vector3(-3.0, H, -3.0 + T * 0.5), Vector3(3.0, H + 0.15, 0.0), hm["ceiling"], false)
	slab(s, "CeilStair", Vector3(-3.0, CS_HS, -11.2), Vector3(3.0, CS_HS + 0.15, -3.0 + T * 0.5), hm["ceiling"], false)
	slab(s, "StairHighN", Vector3(-3.0, H, -11.0 - T * 0.5), Vector3(3.0, CS_HS, -11.0 + T * 0.5), hm["wall"], false)
	slab(s, "StairHighS", Vector3(-3.0, H, -3.0 - T * 0.5), Vector3(3.0, CS_HS, -3.0 + T * 0.5), hm["wall"], false)
	slab(s, "StairHighW", Vector3(-3.0 - T * 0.5, H, -11.0), Vector3(-3.0 + T * 0.5, CS_HS, -3.0), hm["wall"], false)
	slab(s, "StairHighE", Vector3(3.0 - T * 0.5, H, -11.0), Vector3(3.0 + T * 0.5, CS_HS, -3.0), hm["wall"], false)
	slab(s, "CeilWest", Vector3(-33.2, H, 0.0), Vector3(-30.0, H + 0.15, 17.2), hm["ceiling"], false)
	slab(s, "CeilLib", Vector3(-30.0, H, 9.0), Vector3(-15.8, H + 0.15, 17.2), hm["ceiling"], false)
	slab(s, "CeilSouth", Vector3(-3.0, H, 0.0), Vector3(22.2, H + 0.15, 9.2), hm["ceiling"], false)
	var dw := DOOR_W * 0.5
	# corridor, north side: the classroom doorways, the stair hall, the music room, the broadcast room door
	_wall_x("CorrN", -33.0, 22.0, -3.0, [[-24.0, -22.8, WAY_TOP], [-15.0, -13.8, WAY_TOP], [-6.0, -4.8, WAY_TOP],
		[-2.0, 2.0, 2.45], [5.0, 6.4, WAY_TOP], [16.6 - dw, 16.6 + dw, DTOP]])
	hwall("OuterN", -30.0, -11.0, 22.0, -11.0)
	for x: float in [-30.0, -21.0, -12.0, -3.0, 3.0, 14.0]:
		hwall("Div_%d" % int(x), x, -11.0, x, -3.0)
	# corridor, south side: windows, the genkan, the nurse's door, the staff room doorways
	_window_wall("YardWinN", -30.0, -3.0, 0.0, true)
	_wall_x("CorrS", -3.0, 22.0, 0.0, [[-2.0, 2.0, 2.45], [5.7 - dw, 5.7 + dw, DTOP], [12.0, 13.2, WAY_TOP], [19.0, 20.2, WAY_TOP]])
	_wall_z("East", -11.0, 9.0, 22.0, [[-1.5 - dw, -1.5 + dw, DTOP]])
	_wall_z("West", -3.0, 17.0, -33.0)
	hwall("CorrWEnd", -33.0, -3.0, -30.0, -3.0)
	# genkan, nurse, staff
	_wall_z("GenkanW", 0.0, 9.0, -3.0)
	_wall_z("GenkanE", 0.0, 9.0, 3.0)
	_wall_x("Front", -3.0, 3.0, 9.0, [[-DOOR_W, DOOR_W, DTOP]])
	hwall("SouthBlock", 3.0, 9.0, 22.0, 9.0)
	_wall_z("NurseStaff", 0.0, 9.0, 10.0)
	# west wing: windows onto the courtyard, then the library wall with its door; the toilet door at the end
	_window_wall("YardWinW", 0.0, 9.0, -30.0, false)
	_wall_z("LibW", 9.0, 17.0, -30.0, [[12.6 - dw, 12.6 + dw, DTOP]])
	_wall_x("WestEnd", -33.0, -15.8, 17.0, [[-31.5 - dw, -31.5 + dw, DTOP]])
	hwall("LibN", -30.0, 9.0, -3.0, 9.0)
	_wall_z("LibE", 9.0, 17.0, -16.0)
	# the courtyard side of its walls is outside: the genkan's west wall seen from the yard
	_paint(s, "ExitSign", "非常口", Vector3(21.89, 2.35, -1.5), -90.0, 50)


## A hinged door (Sketchfab house door) centred in its gap at (cx, cz): on a wall along x (`along_x`) or along z.
## It turns on a hinge at one edge; `open_deg` is the turn that opens it into the room. Returns the hinge.
## `style` picks its paint (cs_door_mats): every door in the school is a little different.
func _door(parent: Node3D, nm: String, cx: float, cz: float, along_x: bool, open_deg: float, start_open: bool = false, from_plus: bool = false, style: String = "green") -> Node3D:
	# the model's good side faces the way it is seen from: -z or -x by default, +z or +x with from_plus
	var yaw := (90.0 if from_plus else 270.0) if along_x else (180.0 if from_plus else 0.0)
	var m := fit(parent, DOOR, nm + "Model", Vector3(cx, 0.0, cz), DOOR_W, yaw, 0 if along_x else 2)
	# the model is clean black mirror metal: repaint it with worn, scratched textures (round 3: "too clean")
	lvl.set_editable_instance(m, true)
	var dm := cs_door_mats(style)
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		var cn := String(c.name)
		(c as MeshInstance3D).material_override = dm[2] if cn == "Object_7" else (dm[0] if cn == "Object_12" else dm[1])
	var b := aabb_of(m)
	m.global_position += Vector3(cx - b.get_center().x, -b.position.y, cz - b.get_center().z)
	b = aabb_of(m)
	var hinge_at := Vector3(b.position.x, 0.0, cz) if along_x else Vector3(cx, 0.0, b.position.z)
	var hinge := node3d(parent, nm, hinge_at, 0.0)
	var gt := m.global_transform
	parent.remove_child(m)
	hinge.add_child(m)
	m.global_transform = gt
	own(m)
	box_body(hinge, "Body", b.get_center() - hinge_at, b.size, L_WALL)
	hinge.set_meta(&"open_deg", open_deg)
	if start_open:
		hinge.rotation_degrees.y = open_deg
	return hinge


## Leaf, frame and window materials for a door style, from sourced Poly Haven textures (CC0):
## rust = the Lost Property look (rusty steel, green rusted frame), green = old painted steel gone to rust,
## grey = peeling grey-blue paint, pink = the girls' toilet (peeling pink paint), stall = peeling blue-grey.
func cs_door_mats(style: String) -> Array:
	var key := "door_" + style
	if hm.has(key):
		return hm[key]
	if not hm.has("door_grime"):
		var g := StandardMaterial3D.new()
		g.albedo_texture = tex(PH + "rusty_metal_02/rusty_metal_02_diffuse_1k.jpg")
		g.albedo_color = Color(0.13, 0.12, 0.1, 0.88)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.roughness = 0.9
		hm["door_grime"] = mat2("m_c_door_grime", g)
		hm["door_rustframe"] = pbr2("m_c_door_rustframe", PH + "rusty_metal_02/", "rusty_metal_02", 1.2, Color(0.46, 0.42, 0.38))
	var leaf: Material
	var frame: Material = hm["door_rustframe"]
	match style:
		"rust":
			leaf = pbr2("m_c_door_rust", PH + "rusty_metal_02/", "rusty_metal_02", 0.9, Color(0.78, 0.7, 0.62))
			frame = pbr2("m_c_door_rust_frame", PH + "green_metal_rust/", "green_metal_rust", 1.4, Color(0.6, 0.62, 0.55))
		"grey":
			leaf = pbr2("m_c_door_grey", PH + "peeling_painted_wall/", "peeling_painted_wall", 0.8, Color(0.62, 0.68, 0.7))
		"pink":
			leaf = pbr2("m_c_door_pink", PH + "peeling_painted_wall/", "peeling_painted_wall", 0.8, Color(0.86, 0.62, 0.62))
		"stall":
			leaf = pbr2("m_c_door_stall", PH + "peeling_painted_wall/", "peeling_painted_wall", 0.9, Color(0.6, 0.68, 0.72))
		_:
			leaf = pbr2("m_c_door_green", PH + "green_metal_rust/", "green_metal_rust", 0.8, Color(0.66, 0.74, 0.64))
	hm[key] = [leaf, frame, hm["door_grime"]]
	return hm[key]


## A copy of a Poly Haven material whose texture is fixed to the object (not the world), for parts that slide.
func cs_local_mat(nm: String, folder: String, base: String, scale: float, tint: Color) -> Material:
	var m := pbr2(nm, folder, base, scale, tint)
	m.uv1_world_triplanar = false
	ResourceSaver.save(m, m.resource_path)
	return m


## A sliding door, Japanese school style (round 3). There is no sourced sliding-door model, so it is built as
## part of the room shell from sourced textures only: kind "wood" = a wooden classroom door (hinoki planks frame,
## a painted plywood lower panel, a glass window above, a recessed finger pull); "glass" = the entrance's
## aluminium-framed glass doors; "steel" = the gym's heavy rusted steel door. It runs in a track on the face
## of the wall on `side` (+1/-1 along the wall's normal) and opens by sliding along the wall towards `slide`
## (+1/-1). `open_frac` is how far it starts open. Returns the leaf (metas: "closed" position, "slide" offset).
func cs_slide_door(parent: Node3D, nm: String, cx: float, cz: float, along_x: bool, side: float, slide: float, w: float, top: float,
		open_frac: float = 0.0, kind: String = "wood", layer: float = 0.0, track: bool = true, track_extra: float = 0.0) -> Node3D:
	cs_door_mats("green")  # makes the shared grimy window glass too
	if not hm.has("slide_wood"):
		hm["slide_wood"] = cs_local_mat("m_c_slide_wood", PH + "hinoki_planks/", "hinoki_planks", 1.2, Color(0.5, 0.38, 0.27))
		hm["slide_panel"] = cs_local_mat("m_c_slide_panel", PH + "peeling_painted_wall/", "peeling_painted_wall", 0.9, Color(0.7, 0.64, 0.52))
		hm["slide_steel"] = cs_local_mat("m_c_slide_steel", PH + "rusty_metal_02/", "rusty_metal_02", 0.8, Color(0.62, 0.58, 0.52))
		hm["slide_rib"] = cs_local_mat("m_c_slide_rib", PH + "green_metal_rust/", "green_metal_rust", 1.0, Color(0.5, 0.54, 0.48))
		hm["slide_alu"] = flat2("m_c_slide_alu", Color(0.56, 0.57, 0.56), 0.45, 0.2)
		hm["slide_pull"] = flat2("m_c_slide_pull", Color(0.08, 0.08, 0.08), 0.6, 0.3)
		hm["slide_track"] = flat2("m_c_slide_track", Color(0.22, 0.2, 0.18), 0.7, 0.2)
	var lw := w + 0.06
	var lh := top + 0.03
	var th := 0.04
	var face := T * 0.5 + 0.006 + th * 0.5 + layer
	var closed := Vector3(cx, 0.0, cz + side * face) if along_x else Vector3(cx + side * face, 0.0, cz)
	var leaf := node3d(parent, nm, closed, 0.0 if along_x else 90.0)
	var ls := slide if along_x else -slide  # the slide direction in the leaf's own x
	var hx := lw * 0.5
	var parts: Array = []  # [name, from, to, material]
	if kind == "glass":
		var a: Material = hm["slide_alu"]
		parts = [["StileL", Vector3(-hx, 0, -th * 0.5), Vector3(-hx + 0.06, lh, th * 0.5), a], ["StileR", Vector3(hx - 0.06, 0, -th * 0.5), Vector3(hx, lh, th * 0.5), a],
			["RailB", Vector3(-hx + 0.06, 0, -th * 0.5), Vector3(hx - 0.06, 0.12, th * 0.5), a], ["RailT", Vector3(-hx + 0.06, lh - 0.07, -th * 0.5), Vector3(hx - 0.06, lh, th * 0.5), a],
			["Bar", Vector3(-hx + 0.06, 0.95, -th * 0.5 - 0.01), Vector3(hx - 0.06, 1.0, th * 0.5 + 0.01), a],
			["Glass", Vector3(-hx + 0.06, 0.12, -0.004), Vector3(hx - 0.06, lh - 0.07, 0.004), hm["door_grime"]]]
	elif kind == "steel":
		var st: Material = hm["slide_steel"]
		parts = [["Leaf", Vector3(-hx, 0, -th * 0.5), Vector3(hx, lh, th * 0.5), st]]
		for i in 3:
			var y := 0.45 + i * 0.6
			parts.append(["RibA%d" % i, Vector3(-hx + 0.05, y, th * 0.5), Vector3(hx - 0.05, y + 0.07, th * 0.5 + 0.008), hm["slide_rib"]])
			parts.append(["RibB%d" % i, Vector3(-hx + 0.05, y, -th * 0.5 - 0.008), Vector3(hx - 0.05, y + 0.07, -th * 0.5), hm["slide_rib"]])
	else:
		var wd: Material = hm["slide_wood"]
		parts = [["StileL", Vector3(-hx, 0, -th * 0.5), Vector3(-hx + 0.07, lh, th * 0.5), wd], ["StileR", Vector3(hx - 0.07, 0, -th * 0.5), Vector3(hx, lh, th * 0.5), wd],
			["RailB", Vector3(-hx + 0.07, 0, -th * 0.5), Vector3(hx - 0.07, 0.2, th * 0.5), wd], ["RailM", Vector3(-hx + 0.07, 0.95, -th * 0.5), Vector3(hx - 0.07, 1.03, th * 0.5), wd],
			["RailT", Vector3(-hx + 0.07, lh - 0.08, -th * 0.5), Vector3(hx - 0.07, lh, th * 0.5), wd],
			["RailG", Vector3(-hx + 0.07, 1.62, -th * 0.3), Vector3(hx - 0.07, 1.66, th * 0.3), wd],
			["Panel", Vector3(-hx + 0.07, 0.2, -0.011), Vector3(hx - 0.07, 0.95, 0.011), hm["slide_panel"]],
			["Glass", Vector3(-hx + 0.07, 1.03, -0.004), Vector3(hx - 0.07, lh - 0.08, 0.004), hm["glass"]]]
	# the finger pulls, on both faces near the edge that leads out of the open doorway
	var px := -ls * (hx - (0.035 if kind == "wood" else 0.12))
	for f: float in [1.0, -1.0]:
		parts.append(["Pull%d" % int(f + 1.0), Vector3(px - 0.016, 0.9, f * th * 0.5 - 0.001), Vector3(px + 0.016, 1.04, f * (th * 0.5 + 0.003)), hm["slide_pull"]])
	for e: Array in parts:
		var a0: Vector3 = e[1]
		var a1: Vector3 = e[2]
		slab(leaf, e[0], a0.min(a1), a0.max(a1), e[3], false)
	if leaf.has_node("Glass"):
		(leaf.get_node("Glass") as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box_body(leaf, "Body", Vector3(0, lh * 0.5, 0), Vector3(lw, lh, th + 0.01), L_WALL)
	# the track: a rail over the doorway and a low sill, both as long as the door runs (room-shell trim)
	var sv := Vector3(slide * w, 0, 0) if along_x else Vector3(0, 0, slide * w)
	if track:
		var d0 := T * 0.5 + 0.002
		var d1 := face + th * 0.5 + 0.012 + track_extra
		var c0 := cx if along_x else cz
		var lo := minf(c0 - hx, c0 - hx + slide * w)
		var hi := maxf(c0 + hx, c0 + hx + slide * w)
		var wall := cz if along_x else cx
		var n0 := wall + side * d0
		var n1 := wall + side * d1
		for e: Array in [["Top", lh, lh + 0.06], ["Sill", 0.0, 0.012]]:
			var f0 := Vector3(lo, e[1], minf(n0, n1)) if along_x else Vector3(minf(n0, n1), e[1], lo)
			var f1 := Vector3(hi, e[2], maxf(n0, n1)) if along_x else Vector3(maxf(n0, n1), e[2], hi)
			slab(parent, nm + "Track" + e[0], f0, f1, hm["slide_track"], false)
	leaf.set_meta(&"closed", closed)
	leaf.set_meta(&"slide", sv)
	leaf.position = closed + sv * open_frac
	return leaf


## A class plate over a doorway (room-shell trim: a cream board with the room's name painted on it).
func cs_plate(parent: Node3D, nm: String, text: String, at: Vector3, yaw: float, w: float = 0.62) -> void:
	if not hm.has("plate_board"):
		hm["plate_board"] = flat2("m_c_plate_board", Color(0.8, 0.79, 0.74), 0.7)
	var n := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, 0.17, 0.014)
	board.mesh = bm
	board.material_override = hm["plate_board"]
	board.position = at + n * 0.007
	board.rotation_degrees.y = yaw
	add(parent, board, nm + "Board")
	_paint(parent, nm, text, at + n * 0.0155, yaw, 34, Color(0.12, 0.12, 0.14, 0.95))


## Text keys of the Japanese painted on the walls (round 3): looking at it shows the English (core JHLookReader
## reads the node's meta "read_key").
const CS_READ := {"2年A組": "cassette_sign_2a", "2年B組": "cassette_sign_2b", "2年C組": "cassette_sign_2c", "音楽室": "cassette_sign_music",
	"放送室": "cassette_sign_bcast", "保健室": "cassette_sign_nurse", "職員室": "cassette_sign_staff", "図書室": "cassette_sign_lib",
	"女子トイレ": "cassette_sign_toilet", "体育館": "cassette_sign_gym", "体育倉庫": "cassette_sign_store", "非常口": "cassette_sign_exit",
	"影原市立南高等学校": "cassette_sign_school", "落とし物": "cassette_sign_lostbox", "もういいよ": "cassette_blood_ready", "もういいかい": "cassette_blood_ready_q"}


## Stencilled or chalked letters (Label3D, not a prop).
func _paint(parent: Node3D, nm: String, text: String, at: Vector3, yaw: float, px: int, col: Color = Color(0.3, 0.95, 0.45, 0.9)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	l.font_size = px
	l.pixel_size = 0.004
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.shaded = false
	l.position = at
	l.rotation_degrees = Vector3(0, yaw, 0)
	if CS_READ.has(text):
		l.set_meta(&"read_key", CS_READ[text])
	return add(parent, l, nm) as Label3D


## Chalk writing (text from strings.csv, always shown in Japanese as it is written on the board).
func _chalk(parent: Node3D, nm: String, key: StringName, at: Vector3, yaw: float, px: int, tilt: float = 0.0, width_m: float = 0.0) -> Label3D:
	var l := label3d(parent, nm, key, at, yaw, px, Color(0.92, 0.92, 0.86, 0.92), chalk_font, false)
	l.rotation_degrees.x = tilt
	# kept inside the board: wrapped to its width
	if width_m > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		l.width = width_m / l.pixel_size
	return l


## A light switch plate beside a doorway (trim), and its interactable: the room's lights come on for a while.
func _switch(room: String, at: Vector3, yaw: float) -> void:
	var s := lvl.get_node("Shell")
	var n := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.08, 0.12, 0.012)
	plate.mesh = bm
	plate.material_override = hm["plate"]
	plate.position = at + n * 0.006
	plate.rotation_degrees.y = yaw
	add(s, plate, "Switch_" + room)
	var u := use_body(it_root, "SwitchUse_" + room, at + n * 0.05, Vector3(0.3, 0.3, 0.3))
	interact(u, "Switch", {"prompt_key": &"cassette_prompt_switch", "emit_event": StringName("cassette_switch:" + room),
		"use_sound": load("res://game/assets/freesound/348224_light_switch_click/348224__tbrook__switch-light-06.wav")})


## A room the lights can be switched on in: its box (the lit area: nothing that hates light comes in while
## they are on) and its ceiling tubes (models) with their lights, off at the start.
func _room(id: String, x0: float, z0: float, x1: float, z1: float, tubes: Array) -> Node3D:
	var r := node3d(rooms_root, id)
	r.set_meta(&"box", AABB(Vector3(x0, 0, z0), Vector3(x1 - x0, H, z1 - z0)))
	for i in tubes.size():
		var at: Vector2 = tubes[i]
		var tube := fit(props, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "Tube_%s%d" % [id, i], Vector3(at.x, H - 0.12, at.y), 1.2, 0.0, -1)
		tube.position.y = H - aabb_of(tube).size.y - 0.01
		var l := omni2(r, "Light%d" % i, Vector3(at.x, H - 0.35, at.y), Color(0.86, 0.94, 0.92), 0.0, 6.5, i == 0)
		l.set_meta(&"on_energy", 1.15)
	return r


# ------------------------------------------------------------------------------------------------ genkan

func _genkan() -> void:
	var p := node3d(props, "Genkan")
	# the entrance: two aluminium-framed glass doors in one track (shell-built; they never open tonight)
	var f0 := cs_slide_door(p, "FrontDoorL", -DOOR_W * 0.5, 9.0, true, -1.0, 1.0, DOOR_W, DTOP, 0.0, "glass", 0.0, true, 0.05)
	var f1 := cs_slide_door(p, "FrontDoorR", DOOR_W * 0.5, 9.0, true, -1.0, -1.0, DOOR_W, DTOP, 0.0, "glass", 0.05, false)
	var fu := use_body(it_root, "FrontDoorUse", Vector3(0, 1.1, 8.85), Vector3(1.9, 2.0, 0.2))
	interact(fu, "Front", {"prompt_key": &"cassette_prompt_front", "emit_event": &"cassette_front", "use_sound": load(CREEPY + "door key.wav")})
	level_cfg["front_doors"] = [lvl.get_path_to(f0), lvl.get_path_to(f1)] as Array[NodePath]
	# shoe lockers along both walls (getabako: the wooden cubby units from the entrance kit, 1.2 m each), the
	# duckboards (sunoko) on the floor between them
	var gface := 0.0
	for side: Array in [[-3.0, Vector3(1, 0, 0)], [3.0, Vector3(-1, 0, 0)]]:
		for i in 4:
			var g := against(p, cs_pieces["getabako"], "ShoeLocker_%d_%d" % [int(side[0]), i], Vector3(side[0] + side[1].x * T * 0.5, 0, 1.4 + i * 1.22), side[1], 1.6, 1)
			gface = aabb_of(g).end.x if side[0] < 0.0 else gface
	for i in 4:
		fit(p, cs_pieces["sunoko"], "Sunoko%d" % i, Vector3(0, 0.0, 2.4 + i * 0.65), 3.6, 0.0, -1)
	# Mio's own locker: her name slip on the front of her cubby, and her diary page lying in the cubby under it
	# (seen: the box is the page's, inside the cubby; its shelf is 1.06 m up, the cubby 0.32 m deep, z 3.56-3.84)
	note(p, "Note_mio_locker", Vector3(gface + 0.004, 1.3, 3.64), 90.0, Vector2(0.12, 0.05), &"cassette_paper_name_mio", 40, 0.0)
	tp_flat_paper(p, "Note_mio_diary", Vector3(gface - 0.13, 1.062, 3.70), 98.0, Vector2(0.14, 0.19), &"cassette_lore_diary_b")
	var ml := use_body(it_root, "MioLockerUse", Vector3(gface - 0.1, 1.11, 3.70), Vector3(0.26, 0.12, 0.24))
	interact(ml, "Read", {"prompt_key": &"cassette_prompt_read", "emit_event": &"lore:diary", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg")})
	# the shelf by the door with indoor slippers, and her cassette player left on it
	var sh := against(p, PH + "painted_wooden_shelves/painted_wooden_shelves.gltf", "SlipperShelf", Vector3(-1.8, 0, 9.0 - T * 0.5), Vector3(0, 0, -1), 1.1, 1)
	var sb := aabb_of(sh)
	fit(p, PZ + "slippers/slippers.glb", "Slippers", Vector3(-1.8, sb.position.y + 0.02, sb.get_center().z), 0.26, 10.0)
	var cp := gate(p, "PlayerGate", [], ["cassette_player"])
	fit(cp, PH + "portable_cassette_player/portable_cassette_player.gltf", "CassettePlayer", Vector3(-1.8, sb.end.y, sb.get_center().z), 0.17, 160.0, -1, null, "", Vector3(-90, 0, 0))
	var cu := use_body(it_root, "CassettePlayerUse", Vector3(-1.8, sb.end.y + 0.08, sb.get_center().z), Vector3(0.35, 0.25, 0.3))
	interact(cu, "Take", {"prompt_key": &"cassette_prompt_player", "forbid_flags": PackedStringArray(["cassette_player"]),
		"set_flags": PackedStringArray(["cassette_player"]), "emit_event": &"cassette_took_player", "use_sound": sfx(KN + "rpg_audio/Audio/handleSmallLeather.ogg")})
	# the notice by the shoe lockers (written by the student council)
	note(p, "Note_shoes", Vector3(-3.0 + T * 0.5, 1.5, 6.0), 90.0, Vector2(0.36, 0.5), &"cassette_poster_shoes", 40, 1.0)
	fit(p, PZ + "shoes/shoes.glb", "Shoes", Vector3(1.2, 0, 7.6), 0.28, -70.0)
	fit(p, PH + "potted_plant_02/potted_plant_02.gltf", "Plant", Vector3(2.4, 0, 8.4), 1.0, 0.0)
	_marker(markers, "Start", Vector3(0, 0, 7.3), 0.0)
	_marker(cps, "Start", Vector3(0, 0, 7.3), 0.0)
	_marker(markers, "Shot_Genkan", Vector3(0, 0, 8.3), 0.0)
	_marker(markers, "Shot_GenkanBack", Vector3(0, 0, 2.0), 180.0)


# ------------------------------------------------------------------------------------------------ corridor

func _corridor() -> void:
	var p := node3d(props, "Corridor")
	# class plates over the doorways (paint on the wall)
	for e: Array in [[-23.4, "2A", "2年A組"], [-14.4, "2B", "2年B組"], [-5.4, "2C", "2年C組"], [5.7, "music", "音楽室"], [16.6, "bcast", "放送室"]]:
		cs_plate(p, "Plate_" + e[1], e[2], Vector3(e[0], 2.5, -3.0 + T * 0.5), 0.0)
	for e: Array in [[5.7, "nurse", "保健室"], [12.6, "staff", "職員室"]]:
		cs_plate(p, "Plate_" + e[1], e[2], Vector3(e[0], 2.5, -T * 0.5), 180.0)
	cs_plate(p, "Plate_lib", "図書室", Vector3(-30.0 - T * 0.5, 2.4, 12.6), -90.0)
	# a few things along the walls, never in the walking line
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "Bin1", Vector3(-17.0, 0, -2.6), 0.6, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	# banks of old steel lockers between the classroom doors (the user's download; one door hangs open)
	# (their meshes' stored bounds are too big: placed by their real vertices, flush to the wall, one solid box each)
	for e: Array in [["LockersA", -20.4], ["LockersB", -11.9], ["LockersC", 11.0]]:
		cs_flush(p, cs_pieces["locker"], e[0], Vector3(e[1], 0, -3.0 + T * 0.5), Vector3(0, 0, 1), 2.07, 90.0)
	# notices on the corridor walls
	note(p, "Note_run", Vector3(-18.0, 1.5, -3.0 + T * 0.5), 0.0, Vector2(0.36, 0.5), &"cassette_poster_run", 40, -1.0)
	note(p, "Note_lostposter", Vector3(8.6, 1.5, -T * 0.5), 180.0, Vector2(0.36, 0.5), &"cassette_poster_lost", 40, 1.5)
	# sliding doors (shell-built): the classrooms and the music room stand open, 2-C only part way
	for e: Array in [["2A", -23.4, 1.2, 1.0], ["2B", -14.4, 1.2, 1.0], ["2C", -5.4, 1.2, 0.72], ["Music", 5.7, 1.4, 0.92]]:
		cs_slide_door(p, "SlideDoor" + e[0], e[1], -3.0, true, 1.0, -1.0, e[2], WAY_TOP, e[3])
	for e: Array in [["Staff1", 12.6], ["Staff2", 19.6]]:
		cs_slide_door(p, "SlideDoor" + e[0], e[1], 0.0, true, -1.0, -1.0, 1.2, WAY_TOP, 1.0)
	# (by the windows, in the gaps between the locker banks: the way past stays at least 1.2 m wide)
	for i in 3:
		standing(p, PH + "potted_plant_02/potted_plant_02.gltf", "WinPlant%d" % i, Vector3([-27.0, -16.2, -8.6][i], 0, -0.45), 0.9, 30.0 * i, 1)
	against(p, PH + "fire_alarm/fire_alarm.gltf", "Alarm", Vector3(-9.9, 1.4, -3.0 + T * 0.5), Vector3(0, 0, 1), 0.14, 1, "", false)
	var clock := fit(p, PH + "wall_clock/wall_clock.gltf", "Clock", Vector3(0, 2.3, -3.0 + T * 0.5 + 0.03), 0.34, 0.0, -1)
	clock.global_position.z = -3.0 + T * 0.5 + 0.01
	# the emergency door at the east end, chained
	var ed := _door(p, "ExitDoor", 22.0, -1.5, false, 95.0, false, false, "rust")
	level_cfg["exit_door"] = lvl.get_path_to(ed)
	var eu := use_body(it_root, "ExitDoorUse", Vector3(21.8, 1.1, -1.5), Vector3(0.2, 2.0, 1.0))
	interact(eu, "Exit", {"prompt_key": &"cassette_prompt_door", "thought_key": &"cassette_thought_chained", "forbid_flags": PackedStringArray(["cassette_exit_open"]),
		"use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	omni2(p, "ExitGlow", Vector3(21.6, 2.3, -1.5), Color(0.3, 1.0, 0.45), 0.35, 2.6)
	_marker(markers, "Shot_CorrW", Vector3(-1.0, 0, -1.5), 90.0)
	_marker(markers, "Shot_CorrE", Vector3(1.0, 0, -1.5), -90.0)
	_marker(cps, "Corridor", Vector3(0, 0, -1.5), 90.0)


# ------------------------------------------------------------------------------------------------ classrooms

## One classroom: x0..x1 (front = the west wall), z -11..-3, doorway at door_x. Japanese desks and chairs in
## five lanes, four deep (round 4: the user's downloads); the wall blackboard, the lectern, the cubbies at the back.
func _classroom(id: String, x0: float, x1: float, door_x: float, lanes: int, deep: int, chairs_up: bool) -> Node3D:
	var p := node3d(props, "Class" + id)
	p.set_meta(&"board", cs_wall_board(p, x0))
	standing(p, cs_pieces["lectern"], "Lectern", Vector3(x0 + 0.85, 0, -7.0), 0.88, 90.0, 1)
	var td := standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "TeacherDesk", Vector3(x0 + 1.9, 0, -9.6), 0.76, 90.0, 1)
	p.set_meta(&"teacher_top", aabb_of(td).end.y)
	for li in lanes:
		for di in deep:
			var z := -10.0 + li * 1.2
			var x := x0 + 3.2 + di * 1.2
			var nm := "%d_%d" % [li, di]
			var d := standing(p, CS_DESK, "Desk" + nm, Vector3(x, 0, z), 0.73, CS_J_YAW, 1)
			var top := aabb_of(d).end.y
			if chairs_up:
				# upside down on the desk, seat on the top, the back hanging over the pupil's edge
				fit(p, CS_CHAIR, "Chair" + nm, Vector3(x + 0.04, top - 0.36, z), 0.78, CS_J_YAW, 1, null, "", Vector3(0, 0, 180))
			else:
				standing(p, CS_CHAIR, "Chair" + nm, Vector3(x + 0.42, 0, z), 0.78, CS_J_YAW + float((li * 7 + di * 3) % 9) - 4.0, 1)
	against(p, cs_pieces["cubbies"], "Cubbies", Vector3(x1 - T * 0.5, 0, -6.8), Vector3(-1, 0, 0), 1.07, 1)
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "Bin", Vector3(x1 - 0.5, 0, -10.6), 0.55, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	var clock := fit(p, PH + "wall_clock/wall_clock.gltf", "Clock", Vector3(x0 + 0.13, 2.3, -6.0), 0.3, 90.0, -1)
	clock.global_position.x = x0 + T * 0.5 + 0.01
	_switch(id, Vector3(door_x + 0.85, 1.25, -3.0 - T * 0.5), 180.0)
	_room(id, x0, -11.0, x1, -3.0, [Vector2(x0 + 2.8, -7.0), Vector2(x1 - 2.8, -7.0)])
	return p


## The classroom kit's wall blackboard (4 m, chalk tray) on the west wall at x0, centred on z -7. Returns the
## box of its green writing surface (chalk goes just in front of it).
func cs_wall_board(p: Node3D, x0: float, zc: float = -7.0, nm: String = "Board") -> AABB:
	var b := against(p, cs_pieces["blackboard"], nm, Vector3(x0 + T * 0.5, 0.83, zc), Vector3(1, 0, 0), 1.27, 1, "", false, 180.0)
	return aabb_of(b.get_node("P_157_59"))


## Chalk on a wall blackboard (its green surface box `g`), wrapped to `frac` of its width.
func cs_board_chalk(p: Node3D, nm: String, key: StringName, g: AABB, px: int, frac: float) -> Label3D:
	return _chalk(p, nm, key, Vector3(g.end.x + 0.004, g.position.y + g.size.y * 0.6, g.get_center().z), 90.0, px, 0.0, g.size.z * frac)


func _classrooms() -> void:
	# 2-A: chairs up on the desks; the board asks the question
	var a := _classroom("2A", -30.0, -21.0, -23.4, 5, 4, true)
	var lab := cs_board_chalk(a, "Chalk", &"cassette_chalk_ready", a.get_meta(&"board"), 80, 0.6)
	level_cfg["chalk_path"] = lvl.get_path_to(lab)
	_battery_c(a, "Bat2A", Vector3(-28.1, float(a.get_meta(&"teacher_top")), -9.6))
	a.remove_meta(&"board")
	a.remove_meta(&"teacher_top")
	# 2-B: Yui's class. Flowers on her desk; the tape inside it; the register on the teacher's desk
	var b := _classroom("2B", -21.0, -12.0, -14.4, 5, 4, false)
	var bt: float = b.get_meta(&"teacher_top")
	cs_board_chalk(b, "Chalk", &"cassette_chalk_duty", b.get_meta(&"board"), 48, 0.75)
	b.remove_meta(&"board")
	b.remove_meta(&"teacher_top")
	fit(b, PH + "binder_notebook/binder_notebook.gltf", "Register", Vector3(-19.1, bt, -9.3), 0.3, 80.0)
	var ru := use_body(it_root, "RegisterUse", Vector3(-19.1, bt + 0.05, -9.3), Vector3(0.4, 0.2, 0.4))
	interact(ru, "Read", {"prompt_key": &"cassette_prompt_read", "emit_event": &"lore:register", "use_sound": sfx(KN + "rpg_audio/Audio/bookOpen.ogg")})
	# Yui's desk: lane 0 (by the outer wall), second from the front
	var ad := b.get_node("Desk0_1") as Node3D
	var adb := aabb_of(ad)
	fit(b, PH + "ceramic_vase_01/ceramic_vase_01.gltf", "Flowers", Vector3(adb.get_center().x, adb.end.y, adb.get_center().z - 0.1), 0.32, 0.0)
	_tape(b, 1, Vector3(adb.get_center().x + 0.1, adb.end.y, adb.get_center().z + 0.12), &"cassette_prompt_desk")
	# Mio's desk next to it: the note Yui passed her
	var md := b.get_node("Desk1_1") as Node3D
	var mdb := aabb_of(md)
	tp_flat_paper(b, "PassedNote", Vector3(mdb.get_center().x, mdb.end.y, mdb.get_center().z), 30.0, Vector2(0.11, 0.14), &"cassette_lore_passed_b")
	var nu := use_body(it_root, "PassedNoteUse", Vector3(mdb.get_center().x, mdb.end.y + 0.05, mdb.get_center().z), Vector3(0.35, 0.2, 0.35))
	interact(nu, "Read", {"prompt_key": &"cassette_prompt_read", "emit_event": &"lore:passed", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg")})
	fit(b, PZ + "backpack/backpack.glb", "Bag", Vector3(-12.75, 0, -9.6), 0.42, 200.0)
	# 2-C: a store room now: desks pushed to the back, one chair in the middle
	var c := node3d(props, "Class2C")
	cs_wall_board(c, -12.0)
	# the spare desks pushed to the back, one upside down on each; a few chairs by them
	for i in 6:
		var x := -4.2 - (i % 3) * 0.8
		var z := -10.3 + (i / 3) * 0.85
		var d := standing(c, CS_DESK, "Stack%d" % i, Vector3(x, 0, z), 0.73, CS_J_YAW + 4.0 * i, 1)
		fit(c, CS_DESK, "StackTop%d" % i, Vector3(x, aabb_of(d).end.y, z), 0.73, CS_J_YAW - 3.0 * i, 1, null, "", Vector3(180, 0, 0))
	for i in 3:
		standing(c, CS_CHAIR, "StackChair%d" % i, Vector3(-6.7, 0, -10.4 + i * 0.55), 0.78, CS_J_YAW + 180.0 + 9.0 * i, 1)
	# two stacks of two boxes: each upper box sits on the real top of the one under it
	var box_tops: Array[float] = [0.0, 0.0]
	for i in 4:
		var bx := fit(c, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % i, Vector3(-10.6 + (i % 2) * 0.55, box_tops[i % 2], -10.5), 0.45, 15.0 * i)
		box_tops[i % 2] = cs_vbox(bx).end.y
	# the lone chair: a pivot the script turns (its -z towards her), the chair inside it turned round to face that way
	var cm := standing(c, CS_CHAIR, "LoneChairModel", Vector3(-7.5, 0, -7.0), 0.78, CS_J_YAW, 1)
	var chair := node3d(c, "LoneChair", Vector3(-7.5, 0, -7.0), CS_J_YAW + 180.0)
	var cgt := cm.global_transform
	c.remove_child(cm)
	chair.add_child(cm)
	cm.global_transform = cgt
	cm.name = "Model"
	own(cm)
	level_cfg["lone_chair"] = lvl.get_path_to(chair)
	_battery_c(c, "Bat2C", Vector3(-10.6, box_tops[0], -10.5))
	# written on the side wall of the store room, long ago, and never dry
	blood_words(c, "Scrawl2C", &"cassette_blood_ready_q", Vector3(-3.0 - T * 0.5, 1.75, -7.4), -90.0, 60 * 0.004)
	_switch("2C", Vector3(-5.4 + 0.85, 1.25, -3.0 - T * 0.5), 180.0)
	_room("2C", -12.0, -11.0, -3.0, -3.0, [Vector2(-7.5, -7.0)])
	_marker(markers, "Shot_2A", Vector3(-22.0, 0, -4.0), 125.0)
	_marker(markers, "Shot_2B", Vector3(-13.0, 0, -4.0), 125.0)
	_marker(markers, "Shot_2C", Vector3(-4.0, 0, -4.0), 125.0)
	_marker(markers, "Shot_2ABoard", Vector3(-26.5, 0, -7.2), 90.0)


func _stairs() -> void:
	var p := node3d(props, "Stairs")
	var sh_s := lvl.get_node("Shell") as Node3D
	# one flight of 12 steps up the middle of the hall to a landing at CS_LAND; the fire shutter is down
	# across the landing, so the way up ends there (room shell: steps, landing, parapets; tiled textures)
	var tread := pbr2("m_c_stair_tread", PH + "granite_tile_02/", "granite_tile_02", 0.9, Color(0.74, 0.74, 0.72))
	var rise := CS_LAND / CS_RISE_N
	var run := (CS_FZ0 - CS_FZ1) / CS_RISE_N
	for i in CS_RISE_N:
		var z0 := CS_FZ0 - i * run
		var top := (i + 1) * rise
		slab(sh_s, "Step%d" % i, Vector3(-CS_FW, 0.0, z0 - run), Vector3(CS_FW, top - 0.02, z0), hm["outer"], false)
		slab(sh_s, "Tread%d" % i, Vector3(-CS_FW, top - 0.02, z0 - run), Vector3(CS_FW, top, z0 + 0.015), tread, false)
		slab(sh_s, "Nosing%d" % i, Vector3(-CS_FW + 0.02, top - 0.004, z0 - 0.04), Vector3(CS_FW - 0.02, top + 0.003, z0 + 0.012), hm["trim"], false)
	# the slope's box runs 10 cm past both ends: aim it so its top end meets the landing's edge exactly (no lip)
	var rp := atan2(CS_LAND - 0.02, CS_FZ0 + 0.05 - CS_FZ1)
	cs_slope(sh_s, "StairRamp", Vector3(0, 0.0, CS_FZ0 + 0.05), Vector3(0, CS_LAND - 0.02 - 0.1 * sin(rp), CS_FZ1 + 0.1 * cos(rp)), CS_FW * 2.0)
	# the landing: solid to the floor, its front a plain wall either side of the flight
	slab(sh_s, "Landing", Vector3(-3.0 + T * 0.5, 0.0, -11.0 + T * 0.5), Vector3(3.0 - T * 0.5, CS_LAND - 0.02, CS_FZ1), hm["wall"])
	slab(sh_s, "LandingTop", Vector3(-3.0 + T * 0.5, CS_LAND - 0.02, -11.0 + T * 0.5), Vector3(3.0 - T * 0.5, CS_LAND, CS_FZ1 + 0.015), tread, false)
	slab(sh_s, "LandingSkirtW", Vector3(-3.0 + T * 0.5, 0.0, CS_FZ1 - 0.01), Vector3(-CS_FW - 0.13, 0.12, CS_FZ1 + 0.012), hm["trim"], false)
	slab(sh_s, "LandingSkirtE", Vector3(CS_FW + 0.13, 0.0, CS_FZ1 - 0.01), Vector3(3.0 - T * 0.5, 0.12, CS_FZ1 + 0.012), hm["trim"], false)
	# parapets: a solid painted wall up each side of the flight with a wooden rail on top, and along the
	# landing's edge either side of the flight
	var pitch := atan2(CS_LAND, CS_FZ0 - CS_FZ1)
	var slope_len := Vector2(CS_FZ0 - CS_FZ1, CS_LAND).length()
	var mid := Vector3(0, CS_LAND * 0.5, (CS_FZ0 + CS_FZ1) * 0.5)
	for sd: float in [-1.0, 1.0]:
		var x := sd * (CS_FW + 0.065)
		var nm := "ParapetW" if sd < 0.0 else "ParapetE"
		# the wall rises 0.85 above the nosing line and hangs 0.4 below it (the step sides show under it)
		var vh := 1.25 / cos(pitch)
		cs_rbox(sh_s, nm, Vector3(x, mid.y + rise * 0.5 + 0.85 - vh * 0.5, mid.z), Vector3(0.13, 1.25, slope_len + 0.2), pitch, hm["wall"])
		cs_rbox(sh_s, nm + "Rail", Vector3(x, mid.y + rise * 0.5 + 0.85 + 0.025 / cos(pitch), mid.z), Vector3(0.17, 0.05, slope_len + 0.2), pitch, hm["trim"])
		box_body(sh_s, nm + "_Col", Vector3(x, 1.6, mid.z), Vector3(0.13, 3.2, CS_FZ0 - CS_FZ1 + 0.2), L_WALL)
		var lx0 := -3.0 + T * 0.5 if sd < 0.0 else CS_FW
		var lx1 := -CS_FW if sd < 0.0 else 3.0 - T * 0.5
		slab(sh_s, nm + "Land", Vector3(lx0, CS_LAND, CS_FZ1 - 0.13), Vector3(lx1, CS_LAND + 0.85, CS_FZ1), hm["wall"])
		slab(sh_s, nm + "LandRail", Vector3(lx0, CS_LAND + 0.85, CS_FZ1 - 0.15), Vector3(lx1, CS_LAND + 0.9, CS_FZ1 + 0.02), hm["trim"], false)
	# the fire shutter is down across the landing
	var sh := against(p, PH + "rollershutter_door/rollershutter_door.gltf", "Shutter", Vector3(0, CS_LAND, -11.0 + T * 0.5), Vector3(0, 0, 1), 2.4, 1, "rollershutter_door", true, 180.0)
	var shb := aabb_of(sh)
	# its own material is full metal and shows black without reflections: the same textures, painted steel
	lvl.set_editable_instance(sh, true)
	var shm := StandardMaterial3D.new()
	var sht := PH + "rollershutter_door/textures/rollershutter_door_"
	shm.albedo_texture = load(sht + "diff_1k.jpg")
	shm.albedo_color = Color(0.8, 0.8, 0.78)
	shm.normal_enabled = true
	shm.normal_texture = load(sht + "nor_gl_1k.jpg")
	shm.roughness = 0.6
	shm.metallic = 0.25
	var shmat := mat2("m_c_shutter", shm)
	for c: Node in sh.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_override = shmat
	# spare desks stored under the landing either side of the flight, a chair upside down on one
	for i in 4:
		var sx := (-2.3 if i < 2 else 2.3)
		standing(p, CS_DESK, "Pile%d" % i, Vector3(sx, 0, -8.4 + (i % 2) * 1.0), 0.73, CS_J_YAW + 8.0 * i, 1)
	fit(p, CS_CHAIR, "PileChair", Vector3(2.3, 0.73, -8.4), 0.78, 40.0, 1, null, "", Vector3(0, 0, 100))
	# the vice principal's notice, taped to the side wall
	note(p, "Note_notice", Vector3(-3.0 + T * 0.5, 1.5, -6.5), 90.0, Vector2(0.42, 0.56), &"cassette_paper_notice", 40, 0.0)
	var nu := use_body(it_root, "NoticeUse", Vector3(-2.75, 1.5, -6.5), Vector3(0.3, 0.6, 0.5))
	interact(nu, "Read", {"prompt_key": &"cassette_prompt_read", "emit_event": &"lore:notice", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	# one tube still alive over the landing (cold, unsteady): the shutter is the brightest thing in the hall
	var tube := fit(p, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "LandingTube", Vector3(0, CS_HS - 0.12, -10.2), 1.2, 0.0, -1)
	tube.position.y = CS_HS - aabb_of(tube).size.y - 0.01
	var ll := omni2(p, "LandingLight", Vector3(0, CS_HS - 0.4, -10.0), Color(0.8, 0.92, 0.88), 0.9, 5.5, true)
	scripted(ll, "res://addons/jhorror_core/visuals/flicker_light.gd", {"base_energy": 0.9, "gap_min": 3.0, "gap_max": 9.0})
	# what is written on the shutter at the end (shown by the script)
	# kept inside the shutter's width, 4 mm off its ribs
	# still wet: it runs down the shutter from the moment it appears (the script calls run())
	var found := blood_words(p, "ShutterWriting", &"cassette_chalk_found", Vector3(shb.get_center().x, CS_LAND + 1.45, shb.end.z + 0.002), 0.0, 130 * 0.002, 1, true)
	level_cfg["shutter_writing"] = lvl.get_path_to(found)
	_marker(markers, "Shot_Stairs", Vector3(0, 0, -3.6), 0.0)
	_marker(markers, "Shot_Landing", Vector3(0, CS_LAND, -9.5), 0.0)


## A box turned `pitch` about x (rising towards -z), room shell, no collision.
func cs_rbox(parent: Node3D, nm: String, centre: Vector3, size: Vector3, pitch: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.transform = Transform3D(Basis(Vector3.RIGHT, pitch), centre)
	add(parent, mi, nm)


## An invisible slope to walk up steps: from `lo` (bottom, top surface point) to `hi`, `w` wide.
func cs_slope(parent: Node3D, nm: String, lo: Vector3, hi: Vector3, w: float) -> void:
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


# ------------------------------------------------------------------------------------------------ music, broadcast

func _music_room() -> void:
	var p := node3d(props, "Music")
	var mg := cs_wall_board(p, 3.0)
	for i in 10:
		var row := i / 5
		var x := 9.4 + row * 1.6
		var z := -9.4 + (i % 5) * 1.05
		standing(p, CS_CHAIR, "Chair%d" % i, Vector3(x, 0, z), 0.78, CS_J_YAW + randf_range(-12, 12), 1)
	# the old upright piano against the north wall, its lid up, the bench pushed out (the user's download)
	var pi := against(p, CS_PIANO, "Piano", Vector3(5.8, 0, -11.0 + T * 0.5), Vector3(0, 0, 1), 1.36, 1, CS_PIANO_PARTS, true, 90.0)
	var pib := aabb_of(pi)
	against(p, PH + "wooden_bookshelf_worn/wooden_bookshelf_worn.gltf", "Shelf", Vector3(14.0 - T * 0.5, 0, -6.0), Vector3(-1, 0, 0), 2.0, 1)
	var tb := standing(p, PH + "side_table_01/side_table_01.gltf", "BoomboxTable", Vector3(13.2, 0, -10.2), 0.55, 0.0, 1)
	var top := aabb_of(tb).end.y
	var bx := fit(p, PH + "boombox/boombox.gltf", "Boombox", Vector3(13.2, top, -10.2), 0.5, -40.0)
	level_cfg["music_boombox"] = lvl.get_path_to(bx)
	_tape(p, 2, Vector3(13.0, top, -9.95), &"cassette_prompt_boombox")
	fit(p, PZ + "book_stack/book_stack.glb", "Books", Vector3(pib.get_center().x + 0.55, pib.end.y, pib.position.z + 0.22), 0.3, 20.0)
	_battery_c(p, "BatMusic", Vector3(13.45, top, -10.45))
	against(p, PH + "painted_wooden_cabinet/painted_wooden_cabinet.gltf", "InstrumentCabinet", Vector3(8.5, 0, -11.0 + T * 0.5), Vector3(0, 0, 1), 1.2, 0)
	against(p, PH + "drawer_cabinet/drawer_cabinet.gltf", "ScoreCabinet", Vector3(3.0 + T * 0.5, 0, -10.3), Vector3(1, 0, 0), 1.6, 1)
	standing(p, PH + "potted_plant_02/potted_plant_02.gltf", "Plant", Vector3(13.4, 0, -3.6), 0.9, 0.0, 1)
	var mclock := fit(p, PH + "wall_clock/wall_clock.gltf", "Clock", Vector3(8.5, 2.35, -10.8), 0.3, 0.0, -1)
	mclock.global_position.z = -11.0 + T * 0.5 + 0.01
	cs_board_chalk(p, "Staff", &"cassette_chalk_music", mg, 52, 0.6)
	_switch("Music", Vector3(5.7 + 1.0, 1.25, -3.0 - T * 0.5), 180.0)
	_room("Music", 3.0, -11.0, 14.0, -3.0, [Vector2(6.0, -7.0), Vector2(11.0, -7.0)])
	_marker(markers, "Shot_Music", Vector3(4.5, 0, -4.0), -125.0)


func _broadcast_room() -> void:
	var p := node3d(props, "Broadcast")
	var d := _door(p, "Door", 16.6, -3.0, true, 95.0, false, true, "grey")
	level_cfg["bcast_door"] = lvl.get_path_to(d)
	var du := use_body(it_root, "BcastDoorUse", Vector3(16.6, 1.1, -2.85), Vector3(1.0, 2.0, 0.2))
	interact(du, "Door", {"prompt_key": &"cassette_prompt_door", "emit_event": &"cassette_door:bcast", "forbid_flags": PackedStringArray(["cassette_bcast_open"]),
		"use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	var desk := against(p, PH + "metal_office_desk/metal_office_desk.gltf", "Desk", Vector3(18.4, 0, -11.0 + T * 0.5), Vector3(0, 0, 1), 0.76, 1)
	var db := aabb_of(desk)
	var top := db.end.y
	var deck := fit(p, PH + "boombox/boombox.gltf", "Deck", Vector3(18.0, top, db.get_center().z - 0.1), 0.55, 0.0)
	fit(p, PH + "vintage_radio_transceiver/vintage_radio_transceiver.gltf", "Mixer", Vector3(18.95, top, db.get_center().z), 0.32, 0.0, -1)
	var pu := use_body(it_root, "PAUse", aabb_of(deck).get_center(), aabb_of(deck).size + Vector3(0.3, 0.2, 0.3))
	interact(pu, "PA", {"prompt_key": &"cassette_prompt_pa", "mode": 1, "hold_time": 2.0, "emit_event": &"cassette_pa",
		"require_flags": PackedStringArray(["cassette_tape_1", "cassette_tape_2", "cassette_tape_3", "cassette_tape_4"]),
		"forbid_flags": PackedStringArray(["cassette_pa_on"]), "hide_when_unavailable": false, "unavailable_thought_key": &"cassette_thought_pa_not_yet",
		"use_sound": sfx(KN + "interface_sounds/Audio/switch_006.ogg")})
	standing(p, PH + "metal_stool_01/metal_stool_01.gltf", "Stool", Vector3(18.0, 0, -9.3), 0.55, 20.0, 1)
	fit(p, PH + "desk_lamp_arm_01/desk_lamp_arm_01.gltf", "Lamp", Vector3(db.position.x + 0.3, top, db.get_center().z), 0.4, 160.0, 1)
	fit(p, PH + "binder_notebook/binder_notebook.gltf", "Scripts", Vector3(19.4, top, db.get_center().z + 0.2), 0.28, 15.0)
	against(p, PH + "steel_frame_shelves_01/steel_frame_shelves_01.gltf", "Shelf2", Vector3(22.0 - T * 0.5, 0, -9.6), Vector3(-1, 0, 0), 1.9, 1)
	standing(p, CS_CHAIR, "Chair", Vector3(20.6, 0, -4.2), 0.78, 20.0, 1)
	for i in 2:
		standing(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "FloorBox%d" % i, Vector3(15.0 + i * 0.6, 0, -4.0), 0.42, 30.0 * i, 1)
	against(p, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "Shelf", Vector3(22.0 - T * 0.5, 0, -6.5), Vector3(-1, 0, 0), 1.8, 1)
	var btop := 0.0
	for i in 2:
		var bx := fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % i, Vector3(14.7, btop, -10.3), 0.42, 20.0 * i)
		btop = cs_vbox(bx).end.y
	var clock := fit(p, PH + "wall_clock/wall_clock.gltf", "Clock", Vector3(15.0, 2.2, -10.8), 0.3, 0.0, -1)
	clock.global_position.z = -11.0 + T * 0.5 + 0.01
	note(p, "Note_bcastlog", Vector3(14.0 + T * 0.5, 1.5, -8.6), 90.0, Vector2(0.3, 0.42), &"cassette_paper_bcastlog", 40, 2.0)
	var lu := use_body(it_root, "BcastLogUse", Vector3(14.25, 1.5, -8.6), Vector3(0.3, 0.5, 0.4))
	interact(lu, "Read", {"prompt_key": &"cassette_prompt_read", "emit_event": &"lore:bcastlog", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	_switch("Bcast", Vector3(16.6 + 0.8, 1.25, -3.0 - T * 0.5), 180.0)
	_room("Bcast", 14.0, -11.0, 22.0, -3.0, [Vector2(18.0, -7.0)])
	_marker(cps, "Broadcast", Vector3(18.0, 0, -6.0), 180.0)
	_marker(markers, "Shot_Bcast", Vector3(16.6, 0, -4.0), -20.0)


# ------------------------------------------------------------------------------------------------ nurse, staff

func _nurse_office() -> void:
	var p := node3d(props, "Nurse")
	var d := cs_slide_door(p, "Door", 5.7, 0.0, true, -1.0, -1.0, DOOR_W, DTOP)
	level_cfg["nurse_door"] = lvl.get_path_to(d)
	var du := use_body(it_root, "NurseDoorUse", Vector3(5.7, 1.1, -0.15), Vector3(1.0, 2.0, 0.2))
	interact(du, "Door", {"prompt_key": &"cassette_prompt_door", "emit_event": &"cassette_door:nurse", "forbid_flags": PackedStringArray(["cassette_nurse_open"]),
		"use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	for i in 2:
		var bd := standing(p, PH + "old_bed_frame/old_bed_frame.gltf", "Bed%d" % i, Vector3(8.9, 0, 3.4 + i * 3.0), 2.0, 0.0, -1)
		# its solid box stops at the springs (the frame's head and foot rails are thin): what lies on the bed
		# stays above it, so the use ray reaches the tape and the key
		var bdb := aabb_of(bd)
		var spring := cs_top_at(bd, bdb.get_center().x, bdb.get_center().z, 0.2, 0.8)
		var body := p.get_node("Bed%d_Body" % i) as StaticBody3D
		var shp := (body.get_node("Shape") as CollisionShape3D).shape as BoxShape3D
		shp.size.y = spring - bdb.position.y
		body.position.y = bdb.position.y + shp.size.y * 0.5
	var desk := against(p, PH + "metal_office_desk/metal_office_desk.gltf", "Desk", Vector3(3.0 + T * 0.5, 0, 5.0), Vector3(1, 0, 0), 0.76, 1)
	var top := aabb_of(desk).end.y
	fit(p, PH + "clipboard/clipboard.gltf", "Log", Vector3(3.75, top, 5.3), 0.3, 80.0)
	var lu := use_body(it_root, "NurseLogUse", Vector3(3.75, top + 0.05, 5.3), Vector3(0.4, 0.2, 0.4))
	interact(lu, "Read", {"prompt_key": &"cassette_prompt_read", "emit_event": &"lore:nurselog", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip3.ogg")})
	fit(p, PH + "medical_box/medical_box.gltf", "MedBox", Vector3(3.7, top, 4.3), 0.35, 10.0)
	standing(p, PH + "metal_stool_01/metal_stool_01.gltf", "Stool", Vector3(4.6, 0, 5.6), 0.55, 0.0, 1)
	against(p, PH + "drawer_cabinet/drawer_cabinet.gltf", "Cabinet", Vector3(5.2, 0, 9.0 - T * 0.5), Vector3(0, 0, -1), 1.6, 1)
	standing(p, CS_CHAIR, "Chair", Vector3(7.4, 0, 7.8), 0.78, -30.0, 1)
	# the last tape on the far bed, with the broadcast room key
	var bed := p.get_node("Bed1") as Node3D
	var bb := aabb_of(bed)
	# on the bed's springs: the highest part of the bed under each (measured from its vertices, below the head rail)
	var t4 := Vector3(bb.get_center().x, 0, bb.get_center().z - 0.4)
	_tape(p, 4, Vector3(t4.x, cs_top_at(bed, t4.x, t4.z, 0.08, 0.8), t4.z), &"cassette_prompt_bed")
	var k4 := Vector3(bb.get_center().x + 0.15, 0, bb.get_center().z - 0.25)
	fit(p, PZ + "key/key.glb", "BcastKey", Vector3(k4.x, cs_top_at(bed, k4.x, k4.z, 0.06, 0.8), k4.z), 0.08, 30.0)
	_battery_c(p, "BatNurse", Vector3(3.7, top, 6.2))
	_switch("Nurse", Vector3(5.7 + 0.8, 1.25, T * 0.5), 0.0)
	_room("Nurse", 3.0, 0.0, 10.0, 9.0, [Vector2(6.5, 4.5)])
	_marker(markers, "Shot_Nurse", Vector3(5.7, 0, 0.9), 200.0)


func _c_staff_room() -> void:
	var p := node3d(props, "Staff")
	for i in 4:
		var x := 15.0 + (i % 2) * 2.0
		var front := i < 2
		standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "Desk%d" % i, Vector3(x, 0, 4.0 if front else 5.0), 0.76, 0.0 if front else 180.0, 1)
		standing(p, CS_CHAIR, "Chair%d" % i, Vector3(x, 0, 2.9 if front else 6.1), 0.78, 0.0 if front else 180.0, 1)
	var top := aabb_of(p.get_node("Desk0")).end.y
	fit(p, PH + "desk_lamp_arm_01/desk_lamp_arm_01.gltf", "Lamp", Vector3(14.4, top, 4.3), 0.42, 150.0, 1)
	# the nurse's keys on the head of year's desk
	var kg := gate(p, "KeyGate", [], ["cassette_nurse_key"])
	fit(kg, PZ + "key/key.glb", "NurseKey", Vector3(17.4, top, 4.1), 0.08, 70.0)
	var ku := use_body(it_root, "NurseKeyUse", Vector3(17.4, top + 0.04, 4.1), Vector3(0.3, 0.15, 0.3))
	interact(ku, "Take", {"prompt_key": &"cassette_prompt_key", "forbid_flags": PackedStringArray(["cassette_nurse_key"]), "set_flags": PackedStringArray(["cassette_nurse_key"]),
		"emit_event": &"cassette_key", "use_sound": sfx(KN + "rpg_audio/Audio/handleCoins.ogg")})
	for i in 3:
		against(p, PH + "drawer_cabinet/drawer_cabinet.gltf", "Cabinet%d" % i, Vector3(22.0 - T * 0.5, 0, 2.2 + i * 1.2), Vector3(-1, 0, 0), 1.6, 1)
	var sh := against(p, PH + "steel_frame_shelves_01/steel_frame_shelves_01.gltf", "Shelf", Vector3(13.0, 0, 9.0 - T * 0.5), Vector3(0, 0, -1), 1.9, 1)
	var shb := aabb_of(sh)
	# a box of spare batteries on the shelf: there is always one more in it when the torch is nearly dead
	fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "BatteryBox", Vector3(13.0, shb.position.y + shb.size.y * 0.06, shb.get_center().z), 0.4, 10.0)
	fit(p, PZ + "aa_batteries/aa_batteries.glb", "BoxBatteries", Vector3(13.0, shb.position.y + shb.size.y * 0.06 + 0.3, shb.get_center().z), 0.09, 30.0)
	var bu := use_body(it_root, "BatteryBoxUse", Vector3(13.0, shb.position.y + shb.size.y * 0.06 + 0.25, shb.get_center().z), Vector3(0.5, 0.4, 0.5))
	interact(bu, "Box", {"prompt_key": &"cassette_prompt_battery_box", "emit_event": &"cassette_battery_box", "use_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg")})
	# the lost-and-found list on the wall; the phone that rings
	note(p, "Note_lostfound", Vector3(10.0 + T * 0.5, 1.5, 3.2), 90.0, Vector2(0.4, 0.55), &"cassette_paper_lostfound", 40, -1.5)
	var lfu := use_body(it_root, "LostFoundUse", Vector3(10.25, 1.5, 3.2), Vector3(0.3, 0.6, 0.5))
	interact(lfu, "Read", {"prompt_key": &"cassette_prompt_read", "emit_event": &"lore:lostfound", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	cs_lost_box(p, top)
	var ph := against(p, PH + "vintage_telephone_wall_clock/vintage_telephone_wall_clock.gltf", "Phone", Vector3(10.0 + T * 0.5, 1.2, 6.2), Vector3(1, 0, 0), 0.5, 1, "", false)
	var phb := aabb_of(ph)
	level_cfg["phone_path"] = lvl.get_path_to(ph)
	var pu := use_body(it_root, "PhoneUse", phb.get_center(), phb.size + Vector3(0.2, 0.2, 0.2))
	interact(pu, "Phone", {"prompt_key": &"cassette_prompt_phone", "emit_event": &"cassette_phone", "require_flags": PackedStringArray(["cassette_phone_ringing"])})
	_battery_c(p, "BatStaff", Vector3(15.5, top, 5.4))
	_switch("Staff", Vector3(12.6 + 0.9, 1.25, T * 0.5), 0.0)
	_room("Staff", 10.0, 0.0, 22.0, 9.0, [Vector2(13.5, 4.5), Vector2(18.5, 4.5)])
	_marker(cps, "Staff", Vector3(12.6, 0, 1.6), 180.0)
	_marker(markers, "Shot_Staff", Vector3(12.6, 0, 0.8), 210.0)


# ------------------------------------------------------------------------------------------------ west wing, library

func _west_wing() -> void:
	var p := node3d(props, "West")
	var td := _door(p, "ToiletDoor", -31.5, 17.0, true, -95.0, false, false, "pink")
	level_cfg["toilet_door"] = lvl.get_path_to(td)
	var tu := use_body(it_root, "ToiletDoorUse", Vector3(-31.5, 1.1, 16.85), Vector3(1.0, 2.0, 0.2))
	interact(tu, "Door", {"prompt_key": &"cassette_prompt_door", "emit_event": &"cassette_toilet", "forbid_flags": PackedStringArray(["cassette_toilet_open"]),
		"use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	cs_plate(p, "ToiletSign", "女子トイレ", Vector3(-31.5, 2.4, 17.0 - T * 0.5), 180.0)
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "Bin", Vector3(-32.5, 0, 16.4), 0.55, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	_battery_c(p, "BatWest", Vector3(-32.6, 0.0, 6.0))
	standing(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box", Vector3(-32.55, 0, 5.4), 0.45, 25.0, 1)
	_marker(cps, "West", Vector3(-31.5, 0, 1.0), 180.0)
	_marker(markers, "Shot_West", Vector3(-31.5, 0, -1.5), 180.0)
	_marker(markers, "Shot_Toilet", Vector3(-31.5, 0, 13.5), 180.0)


func _library() -> void:
	var p := node3d(props, "Library")
	var d := cs_slide_door(p, "Door", -30.0, 12.6, false, -1.0, -1.0, DOOR_W, DTOP, 1.0)
	level_cfg["lib_door"] = lvl.get_path_to(d)
	var du := use_body(it_root, "LibDoorUse", Vector3(-30.15, 1.1, 12.6), Vector3(0.2, 2.0, 1.0))
	interact(du, "Door", {"prompt_key": &"cassette_prompt_door", "emit_event": &"cassette_door:lib", "require_flags": PackedStringArray(["cassette_lib_shut"]),
		"forbid_flags": PackedStringArray(["cassette_lib_open"]), "use_sound": sfx(KN + "rpg_audio/Audio/doorOpen_1.ogg")})
	# shelves along the north and south walls and two standing free; reading table between
	for i in 4:
		against(p, PH + "wooden_bookshelf_worn/wooden_bookshelf_worn.gltf", "ShelfN%d" % i, Vector3(-27.2 + i * 2.6, 0, 9.0 + T * 0.5), Vector3(0, 0, 1), 2.0, 1)
		against(p, PH + "wooden_bookshelf_worn/wooden_bookshelf_worn.gltf", "ShelfS%d" % i, Vector3(-27.2 + i * 2.6, 0, 17.0 - T * 0.5), Vector3(0, 0, -1), 2.0, 1)
	for x: float in [-26.0, -21.5]:
		standing(p, PH + "wooden_bookshelf_worn/wooden_bookshelf_worn.gltf", "ShelfMid%d" % int(-x), Vector3(x, 0, 12.6), 2.0, 90.0, 1)
	_shelf_books(p)
	var tb := standing(p, PH + "painted_wooden_table/painted_wooden_table.gltf", "Table", Vector3(-24.0, 0, 12.6), 2.2, 0.0, 0)
	var top := aabb_of(tb).end.y
	for i in 4:
		standing(p, PH + "painted_wooden_chair_01/painted_wooden_chair_01.gltf", "TChair%d" % i, Vector3(-24.8 + (i % 2) * 1.6, 0, 11.5 if i < 2 else 13.7), 0.9, 0.0 if i < 2 else 180.0, 1)
	fit(p, PZ + "book_stack/book_stack.glb", "Books", Vector3(-23.3, top, 12.5), 0.3, 40.0)
	# the librarian's counter at the far end, the tape on it
	var desk := against(p, PH + "metal_office_desk/metal_office_desk.gltf", "Counter", Vector3(-16.0 - T * 0.5, 0, 12.6), Vector3(-1, 0, 0), 0.76, 1)
	var dt := aabb_of(desk).end.y
	_tape(p, 3, Vector3(-16.6, dt, 12.3), &"cassette_prompt_counter")
	fit(p, PH + "desk_lamp_arm_01/desk_lamp_arm_01.gltf", "Lamp", Vector3(-16.6, dt, 13.3), 0.4, -60.0, 1)
	# the school paper from 1987, pinned on the board
	note(p, "Note_paper1987", Vector3(-16.0 - T * 0.5, 1.6, 10.4), -90.0, Vector2(0.46, 0.6), &"cassette_paper_news", 40, 1.0)
	var nu := use_body(it_root, "NewsUse", Vector3(-16.25, 1.6, 10.4), Vector3(0.3, 0.6, 0.6))
	interact(nu, "Read", {"prompt_key": &"cassette_prompt_read", "emit_event": &"lore:news", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	_battery_c(p, "BatLib", Vector3(-23.6, top, 13.0))
	_switch("Lib", Vector3(-30.0 + T * 0.5, 1.25, 13.6), 90.0)
	_room("Lib", -30.0, 9.0, -16.0, 17.0, [Vector2(-25.0, 13.0), Vector2(-19.0, 13.0)])
	_marker(markers, "Shot_Lib", Vector3(-29.0, 0, 12.6), -90.0)
	_marker(markers, "Shot_LibDoor", Vector3(-31.5, 0, 10.0), 180.0)


## Book stacks on the library shelves (a few levels left bare, as if some were taken away). Shelf board heights
## are measured from the model: fractions of its height.
func _shelf_books(p: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1987
	var levels: Array[float] = [0.029, 0.17, 0.305, 0.446, 0.596, 0.785]
	var k := 0
	for sh: Node in p.get_children():
		if not String(sh.name).begins_with("Shelf") or sh.name.ends_with("_Body") or not sh is Node3D:
			continue
		var b := aabb_of(sh as Node3D)
		var along_x := b.size.x > b.size.z
		var long := b.size.x if along_x else b.size.z
		for f: float in levels:
			if rng.randf() < 0.3:
				continue
			var y := b.position.y + f * b.size.y
			for j in rng.randi_range(2, 4):
				var t := rng.randf_range(-0.36, 0.36) * long
				var at := b.get_center() + (Vector3(t, 0, 0) if along_x else Vector3(0, 0, t))
				at.y = y
				fit(p, PZ + "book_stack/book_stack.glb", "ShelfBooks%d" % k, at, 0.3, rng.randf_range(-20, 20) + (0.0 if along_x else 90.0))
				k += 1
	for i in 5:
		fit(p, PZ + "book_stack/book_stack.glb", "FloorBooks%d" % i, Vector3(-28.4 + i * 2.7, 0, 10.0 + (i % 2) * 5.6), 0.28, rng.randf_range(0, 180))


func _courtyard() -> void:
	var p := node3d(props, "Yard")
	standing(p, PH + "dead_tree_trunk/dead_tree_trunk.gltf", "Log", Vector3(-16.0, 0, 5.0), 3.0, 30.0, 0)
	standing(p, PH + "boulder_01/boulder_01.gltf", "Rock", Vector3(-22.0, 0, 6.5), 1.1, 0.0, -1)
	for i in 3:
		standing(p, PH + "planter_pot_clay/planter_pot_clay.gltf", "Pot%d" % i, Vector3(-9.0 + i * 1.1, 0, 8.3), 0.5, 20.0 * i, -1)
	omni2(p, "Moon", Vector3(-16.0, 6.0, 4.5), Color(0.5, 0.6, 0.9), 0.9, 16.0, true)


# ------------------------------------------------------------------------------------------------ pickups

## One of Yui's tapes (the cassette from the player model, alone) and its interactable.
func _tape(p: Node3D, n: int, at: Vector3, prompt: StringName) -> void:
	var flag := "cassette_tape_%d" % n
	var g := gate(p, "Tape%d" % n, [], [flag])
	fit(g, PH + "portable_cassette_player/portable_cassette_player.gltf", "Model", at, 0.1, 25.0 * n, -1, null, "portable_cassette_player_casette", Vector3(-90, 0, 0))
	var u := use_body(it_root, "Tape%dUse" % n, at + Vector3(0, 0.05, 0), Vector3(0.35, 0.22, 0.35))
	interact(u, "Take", {"prompt_key": prompt, "forbid_flags": PackedStringArray([flag]), "set_flags": PackedStringArray([flag]),
		"emit_event": StringName("cassette_tape:%d" % n), "use_sound": sfx(KN + "rpg_audio/Audio/handleSmallLeather2.ogg")})


func _battery_c(p: Node3D, nm: String, at: Vector3) -> void:
	var flag := "cassette_" + nm.to_lower()
	var g := gate(p, nm, [], [flag])
	fit(g, PZ + "aa_batteries/aa_batteries.glb", "Model", at, 0.09, 30.0, -1)
	var u := use_body(it_root, nm + "Use", at + Vector3(0, 0.05, 0), Vector3(0.3, 0.2, 0.3))
	interact(u, "Take", {"prompt_key": &"prompt_take_battery", "forbid_flags": PackedStringArray([flag]),
		"set_flags": PackedStringArray([flag]), "emit_event": &"cassette_battery", "use_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg")})


# ------------------------------------------------------------------------------------------------ light, sound

func _c_lights() -> void:
	var l := node3d(lvl, "Lights")
	# corridor tubes: most dead, a few still flickering (they die when she wakes)
	var live := [-26.0, 9.0, 19.0]
	for i in 12:
		var x := -31.0 + i * 4.75
		var tube := fit(l, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "CorrTube%d" % i, Vector3(x, H - 0.12, -1.5), 1.2, 90.0, -1)
		tube.position.y = H - aabb_of(tube).size.y - 0.01
	for i in live.size():
		var o := omni2(l, "CorrLight%d" % i, Vector3(live[i], H - 0.3, -1.5), Color(0.8, 0.92, 0.86), 0.7, 6.0, i == 1)
		scripted(o, "res://addons/jhorror_core/visuals/flicker_light.gd", {"base_energy": 0.7, "gap_min": 2.5, "gap_max": 8.0})
		o.add_to_group(&"cassette_corr_light", true)
	# moonlight through the corridor windows (weak, cold)
	for i in 4:
		omni2(l, "MoonCorr%d" % i, Vector3(-27.0 + i * 7.5, 2.0, -0.6), Color(0.45, 0.55, 0.85), 0.22, 4.5)
	omni2(l, "MoonWest", Vector3(-30.6, 2.0, 4.5), Color(0.45, 0.55, 0.85), 0.22, 4.5)
	# the genkan: the street light through the door glass
	omni2(l, "Genkan", Vector3(0, 2.4, 8.2), Color(0.85, 0.7, 0.5), 0.35, 5.0, true)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.005, 0.007, 0.012)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.34, 0.45)
	env.ambient_light_energy = 0.05
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.015, 0.02, 0.03)
	env.fog_density = 0.035
	we.environment = env
	add(lvl, we, "Env")


func _c_sounds() -> void:
	var s := node3d(lvl, "Sounds")
	var amb := AudioStreamPlayer.new()
	amb.stream = load("res://game/assets/itch/threshold/AMB/AMB_04.wav")
	amb.volume_db = -15.0
	cs_autoplay.append(amb)  # autoplay is switched on once the level has left the tree (a playing stream leaks)
	amb.bus = &"SFX"
	add(s, amb, "Ambience")
	var wind := AudioStreamPlayer3D.new()
	wind.stream = load(PSX_AMB + "AMBIENCE WIND.wav")
	wind.volume_db = -12.0
	wind.unit_size = 6.0
	cs_autoplay.append(wind)
	wind.position = Vector3(-16.0, 1.5, 4.0)
	add(s, wind, "YardWind")
	# crying behind the toilet door (the script stops it when she comes close)
	var cry := AudioStreamPlayer3D.new()
	cry.stream = load("res://game/assets/itch/threshold/VOC/VOC_05.wav")
	cry.volume_db = -10.0
	cry.unit_size = 2.5
	cry.pitch_scale = 1.15
	cry.position = Vector3(-31.5, 1.3, 17.6)
	add(s, cry, "Crying")
	# the boombox in the music room, playing to nobody
	var song := AudioStreamPlayer3D.new()
	song.stream = load("res://game/assets/itch/threshold/VOC/VOC_02.wav")
	song.volume_db = -12.0
	song.unit_size = 3.0
	song.position = Vector3(13.2, 0.9, -10.2)
	add(s, song, "MusicBoombox")
	# round 4 (the user's downloads): chalk scratching on the board in empty 2-A, crickets outside the windows,
	# the big hollow room tone of the gym, and a ball dribbling in there (the script plays it before it dies away)
	cs_loop(s, "Chalk2A", CS_FS + "378400_chalk_on_blackboard/chalk_on_blackboard.wav", Vector3(-29.6, 1.5, -7.0), -13.0, 1.6, 11.0)
	cs_loop(s, "CricketsYardW", CS_FS + "400097_crickets_tokyo/crickets_loop.ogg", Vector3(-24.0, 0.3, 6.5), -17.0, 3.0, 16.0)
	cs_loop(s, "CricketsYardE", CS_FS + "400097_crickets_tokyo/crickets_loop.ogg", Vector3(-8.0, 0.3, 5.0), -19.0, 3.0, 16.0, 0.93)
	cs_loop(s, "CricketsField", CS_FS + "400097_crickets_tokyo/crickets_loop.ogg", Vector3(27.0, 0.2, 6.0), -16.0, 3.0, 18.0, 1.06)
	cs_loop(s, "GymTone", CS_FS + "192576_gym_room_tone/gym_room_tone.ogg", Vector3(45.0, 3.0, -1.5), -9.0, 14.0, 26.0)
	var ball := AudioStreamPlayer3D.new()
	ball.stream = load(CS_FS + "262507_ball_bouncing/ball_dribble.ogg")
	ball.volume_db = -3.0
	ball.unit_size = 5.0
	ball.bus = &"SFX"
	ball.position = Vector3(42.0, 0.2, -1.0)
	add(s, ball, "GymBall")


## A looping 3D sound that starts with the level (quiet; heard only near `at`, gone past `far` metres).
func cs_loop(s: Node3D, nm: String, path: String, at: Vector3, db: float, unit: float, far: float, pitch: float = 1.0) -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = load(path)
	a.volume_db = db
	a.unit_size = unit
	a.max_distance = far
	a.pitch_scale = pitch
	a.bus = &"SFX"
	a.position = at
	cs_autoplay.append(a)
	add(s, a, nm)


# ------------------------------------------------------------------------------------------------ It

## The ways It walks: points with links (and the flag that opens a door on that link).
func _it_graph() -> void:
	var pts := {
		"C0": Vector2(-31.5, -1.5), "C1": Vector2(-27.0, -1.5), "C2": Vector2(-23.4, -1.5), "C3": Vector2(-18.9, -1.5), "C4": Vector2(-14.4, -1.5),
		"C5": Vector2(-9.9, -1.5), "C6": Vector2(-5.4, -1.5), "C7": Vector2(0.0, -1.5), "C8": Vector2(5.7, -1.5), "C9": Vector2(9.2, -1.5),
		"C10": Vector2(12.6, -1.5), "C11": Vector2(16.6, -1.5), "C12": Vector2(19.6, -1.5), "C13": Vector2(21.2, -1.5),
		"A1": Vector2(-23.4, -4.4), "A2": Vector2(-28.4, -4.4), "A3": Vector2(-28.4, -8.0), "A4": Vector2(-21.6, -4.4), "A5": Vector2(-21.6, -10.4),
		"B1": Vector2(-14.4, -4.4), "B2": Vector2(-19.4, -4.4), "B3": Vector2(-19.4, -8.0), "B4": Vector2(-12.6, -4.4), "B5": Vector2(-12.6, -10.4),
		"D1": Vector2(-5.4, -4.4), "D2": Vector2(-7.5, -5.6), "D3": Vector2(-9.5, -8.6),
		"S1": Vector2(0.0, -5.5),
		"M1": Vector2(5.7, -4.4), "M2": Vector2(7.0, -7.4), "M3": Vector2(7.0, -10.0), "M4": Vector2(12.6, -10.4),
		"R1": Vector2(16.6, -4.4), "R2": Vector2(18.2, -7.8),
		"G1": Vector2(0.0, 2.0), "G2": Vector2(0.0, 6.0),
		"N1": Vector2(5.7, 1.6), "N2": Vector2(6.5, 5.5),
		"T1": Vector2(12.6, 1.6), "T4": Vector2(12.6, 7.4), "T2": Vector2(16.0, 7.4), "T3": Vector2(19.6, 1.6), "T5": Vector2(20.6, 7.4),
		"W0": Vector2(-31.5, 1.5), "W1": Vector2(-31.5, 7.0), "W2": Vector2(-31.5, 12.6), "W3": Vector2(-31.5, 15.6),
		"L1": Vector2(-28.4, 12.6), "L2": Vector2(-25.0, 15.6), "L3": Vector2(-25.0, 10.2), "L4": Vector2(-18.4, 12.6),
	}
	var links := [["A1", "C2"], ["A1", "A2"], ["A2", "A3"], ["A1", "A4"], ["A4", "A5"], ["B1", "C4"], ["B1", "B2"], ["B2", "B3"], ["B1", "B4"], ["B4", "B5"],
		["D1", "C6"], ["D1", "D2"], ["D2", "D3"], ["S1", "C7"], ["M1", "C8"], ["M1", "M2"], ["M2", "M3"], ["M3", "M4"],
		["R1", "C11", "cassette_bcast_open"], ["R1", "R2"], ["G1", "C7"], ["G1", "G2"], ["N1", "C8", "cassette_nurse_open"], ["N1", "N2"],
		["T1", "C10"], ["T1", "T4"], ["T4", "T2"], ["T3", "C12"], ["T3", "T5"], ["T5", "T2"],
		["W0", "C0"], ["W0", "W1"], ["W1", "W2"], ["W2", "W3"], ["L1", "W2"], ["L1", "L2"], ["L1", "L3"], ["L2", "L4"], ["L3", "L4"]]
	for i in 13:
		links.append(["C%d" % i, "C%d" % (i + 1)])
	var made := {}
	for k: String in pts:
		var v: Vector2 = pts[k]
		made[k] = _marker(it_points, k, Vector3(v.x, 0, v.y), 0.0)
		(made[k] as Node).set_meta(&"links", PackedStringArray())
		(made[k] as Node).set_meta(&"gates", PackedStringArray())
	for e: Array in links:
		for pair: Array in [[e[0], e[1]], [e[1], e[0]]]:
			var m := made[pair[0]] as Node
			var ls: PackedStringArray = m.get_meta(&"links")
			var gs: PackedStringArray = m.get_meta(&"gates")
			ls.append(pair[1])
			gs.append(e[2] if e.size() > 2 else "")
			m.set_meta(&"links", ls)
			m.set_meta(&"gates", gs)


## The one who is It: the girl who hid in 1987, come back as Teke Teke, a schoolgirl with nothing below the
## waist who drags herself along the floor on her hands, fast ("teke teke" is the sound of it). Body: the
## user's Mixamo re-rig of vinrax's secretary, recoloured into a navy uniform (tools/make_teketeke_texture.py),
## her legs shrunk away at the hips (LPHideBones); her own Mixamo crawls: "Zombie Crawl" (dragging, lifted
## so her chest lies on the floor) and "Running Crawl" (fast, on her hands).
const TK_RIG := "res://game/assets/sketchfab/secretary_psx/rigged/secretary_rigged.glb"
const TK_TEX := "res://game/assets/sketchfab/secretary_psx/textures/secretary_teketeke_baseColor.png"
## How far each crawl lifts her model (the Mixamo drag sinks her chest into the floor; the run does not).
const TK_LIFT := {"Zombie Crawl": 0.26, "Running Crawl": 0.0}


func _it() -> Node3D:
	var ppl := node3d(lvl, "People")
	var it := node3d(ppl, "It", Vector3(21.0, 0, -1.5), -90.0)
	var m := instance(it, TK_RIG, "Model", Vector3(0, float(TK_LIFT["Zombie Crawl"]), 0))
	lvl.set_editable_instance(m, true)
	var nm := StandardMaterial3D.new()
	nm.albedo_texture = load(TK_TEX)
	nm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	nm.roughness = 1.0
	nm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	# a faint rim in her own colours: the pale arms and face catch the torch at a distance, the navy stays dark
	nm.rim_enabled = true
	nm.rim = 0.55
	nm.rim_tint = 0.85
	var mat := mat2("m_teketeke", nm)
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_override = mat
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	add(sk, scripted(SkeletonModifier3D.new(), "res://game/scripts/lp_hide_bones.gd", {
		"bones": PackedStringArray(["mixamorig_LeftUpLeg", "mixamorig_RightUpLeg"])}), "NoLegs")
	# her clips turn the arms too far for her A-pose skeleton: LPRestFix straightens the crawls she plays
	add(it, scripted(Node.new(), "res://game/scripts/lp_rest_fix.gd", {"clips": PackedStringArray(["Zombie Crawl", "Running Crawl"])}), "RestFix")
	add(it, scripted(Node.new(), "res://addons/jhorror_core/npc/creature_animator.gd", {
		"idle_clip": &"Zombie Crawl", "walk_clip": &"Zombie Crawl", "run_clip": &"Running Crawl",
		"walk_speed": 0.2, "run_speed": 1.9, "move_playback": 1.6}), "Animator")
	it.set_meta(&"clip_lift", TK_LIFT)
	var breath := AudioStreamPlayer3D.new()
	breath.stream = load(CREEPY + "demon breathing.wav")
	breath.volume_db = -8.0
	breath.unit_size = 2.5
	breath.position = Vector3(0, 0.45, 0)
	add(it, breath, "Breath")
	return it


## Yui, lost in the game: seen for a moment at the end of a corridor, round a door, outside a window
## (Katcho female, pale and dim). Never hostile; the script moves her from scare to scare.
func _yui() -> Node3D:
	var a := node3d(lvl.get_node("People"), "Yui", Vector3(-31.5, -20.0, -1.5), 90.0)
	kc_person(a, "female/female_z.glb", "female/female_base_003.png", 1.58, ["zf_head_02"], Color(0.62, 0.66, 0.74))
	return a


func _c_zones() -> void:
	var z := node3d(lvl, "Zones")
	zone2(z, "cp_Corridor", Vector3(-2, 0, -3), Vector3(2, 2.5, 0))
	zone2(z, "cp_West", Vector3(-33, 0, 0), Vector3(-30, 2.5, 3))
	zone2(z, "cp_Staff", Vector3(10.5, 0, 0.2), Vector3(14.5, 2.5, 3))
	zone2(z, "cassette_corr", Vector3(-33, 0, -3), Vector3(22, 2.5, 0))
	zone2(z, "cassette_corr_west", Vector3(-30, 0, -3), Vector3(-20, 2.5, 0))
	zone2(z, "cassette_corr_east", Vector3(3, 0, -3), Vector3(14, 2.5, 0))
	zone2(z, "cassette_corr_mid", Vector3(-12, 0, -3), Vector3(-3, 2.5, 0))
	zone2(z, "cassette_west_wing", Vector3(-33, 0, 8.0), Vector3(-30, 2.5, 10.8))
	zone2(z, "cassette_toilet_near", Vector3(-33, 0, 14.0), Vector3(-30, 2.5, 17))
	zone2(z, "cassette_in_2b", Vector3(-21, 0, -11), Vector3(-12, 2.5, -3))
	zone2(z, "cassette_in_2c", Vector3(-12, 0, -11), Vector3(-3, 2.5, -3))
	zone2(z, "cassette_in_nurse", Vector3(3, 0, 0.3), Vector3(10, 2.5, 9))
	zone2(z, "cassette_in_lib", Vector3(-30, 0, 9), Vector3(-16, 2.5, 17))
	zone2(z, "cassette_genkan", Vector3(-3, 0, 0.5), Vector3(3, 2.5, 9))
	# round 2: the toilet, the walkway, the gym
	zone2(z, "cassette_toilet_in", Vector3(-33, 0, 17.3), Vector3(-28, 2.5, 22))
	zone2(z, "cassette_stall", Vector3(-29.7, 0, 20.6), Vector3(-28.1, 2.5, 21.9))
	zone2(z, "cp_Walkway", Vector3(22.2, 0, -2.7), Vector3(25.0, 2.5, -0.3))
	zone2(z, "cassette_walkway", Vector3(22.2, 0, -2.7), Vector3(34.0, 2.5, -0.3))
	zone2(z, "cassette_walk_mid", Vector3(27.5, 0, -2.7), Vector3(34.0, 2.5, -0.3))
	zone2(z, "cassette_gym", Vector3(35.3, 0, -6.8), Vector3(50.0, 3.0, 8.8))
	zone2(z, "cp_Gym", Vector3(34.6, 0, -4.0), Vector3(37.0, 3.0, 1.0))
	zone2(z, "cp_GymStore", Vector3(34.2, 0, -11.8), Vector3(39.8, 2.8, -7.2))
	zone2(z, "cassette_store", Vector3(34.2, 0, -11.8), Vector3(39.8, 2.8, -7.2))
	zone2(z, "cassette_stage", Vector3(50.0, 0.8, -9.0), Vector3(56.0, 3.5, 6.0))


# ------------------------------------------------------------------------------------------------ systems

func _c_systems(it: Node3D, yui: Node3D) -> void:
	var start := markers.get_node("Start") as Node3D
	var player := instance(lvl, "res://addons/jhorror_core/player/fp_player.tscn", "Player", start.position, 0.0)
	player.rotation = start.rotation
	lvl.set_editable_instance(player, true)
	player_cfg = {"phone_light_flag": &"", "phone_light_sound": load("res://game/assets/freesound/348224_light_switch_click/348224__tbrook__switch-light-06.wav")}
	# Mio's small plastic torch, in her hand (the player's light shines from its end)
	var cam := player.get_node("Head/Camera3D") as Node3D
	var torch := instance(cam, PH + "small_plastic_torch/small_plastic_torch.gltf", "TorchModel", Vector3(0.2, -0.21, -0.45), 0.0, 0.55)
	torch.rotation_degrees = Vector3(4, 182, 0)
	var st := res_new("res://addons/jhorror_core/audio/footstep_set.gd")
	var arr: Array[AudioStream] = []
	for i in 5:
		arr.append(sfx(KN + "impact_sounds/Audio/footstep_wood_00%d.ogg" % i))
	st.set("surfaces", {&"wood": arr})
	st.set("default_surface", &"wood")
	st.set("volume_db", -13.0)
	player_steps = save_res(st, DATA_C + "footsteps.tres")
	var ui_font: Font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	var hand: Font = load("res://game/assets/googlefonts/caveat/Caveat-wght.ttf")
	var hud := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/hud.gd", {"ui_font": ui_font, "jp_font": ui_font,
		"hand_font": hand, "hint_search_root": NodePath("../Interactables")}), "HUD")
	var menus := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/menus.gd", {"ui_font": ui_font, "title_font": load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"),
		"title_key": &"dream_cassette_title", "gallery_scene": "res://game/levels/gallery/asset_gallery.tscn"}), "Menus")
	var yui_v: Array[AudioStream] = []
	for i in 3:
		yui_v.append(load("res://game/assets/made_here/murmurs/customer_f/customer_f_hum_0%d.wav" % i))
	var entries := {
		"mio": {"title": "cassette_lore_mio_t", "body": "cassette_lore_mio_b", "recording": true, "sound": yui_v[2]},
		"tape1": {"title": "cassette_lore_tape1_t", "body": "cassette_lore_tape1_b", "recording": true, "sound": yui_v[0]},
		"tape2": {"title": "cassette_lore_tape2_t", "body": "cassette_lore_tape2_b", "recording": true, "sound": load("res://game/assets/itch/threshold/VOC/VOC_06.wav")},
		"tape3": {"title": "cassette_lore_tape3_t", "body": "cassette_lore_tape3_b", "recording": true, "sound": yui_v[1]},
		"tape4": {"title": "cassette_lore_tape4_t", "body": "cassette_lore_tape4_b", "recording": true, "sound": yui_v[0]},
		"diary": {"title": "cassette_lore_diary_t", "body": "cassette_lore_diary_b"},
		"passed": {"title": "cassette_lore_passed_t", "body": "cassette_lore_passed_b"},
		"register": {"title": "cassette_lore_register_t", "body": "cassette_lore_register_b"},
		"notice": {"title": "cassette_lore_notice_t", "body": "cassette_lore_notice_b"},
		"news": {"title": "cassette_lore_news_t", "body": "cassette_lore_news_b"},
		"lostfound": {"title": "cassette_lore_lostfound_t", "body": "cassette_lore_lostfound_b"},
		"nurselog": {"title": "cassette_lore_nurselog_t", "body": "cassette_lore_nurselog_b"},
		"bcastlog": {"title": "cassette_lore_bcastlog_t", "body": "cassette_lore_bcastlog_b"},
		"cassette_kept": {"title": "cassette_lore_kept_t", "body": "cassette_lore_kept_b"},
	}
	var lore := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/lore_reader.gd", {"entries": entries, "ui_font": ui_font,
		"hand_font": hand, "page_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg"), "static_sound": load(PSX_AMB + "AMBIENCE WHITE NOISE.wav"),
		"counter_key": &"cassette_lore_counter"}), "Lore")
	var presets: Array = []
	for nm: String in ["clean", "retro", "heavy_vhs"]:
		presets.append(load(DATA + "retro_%s.tres" % nm))
	add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/visuals/retro_filter.gd", {"presets": presets}), "RetroFilter")
	add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/debug/debug_overlay.gd"), "DebugOverlay")
	level_cfg["ui_font"] = ui_font
	level_cfg["player_path"] = lvl.get_path_to(player)
	level_cfg["hud_path"] = lvl.get_path_to(hud)
	level_cfg["menus_path"] = lvl.get_path_to(menus)
	level_cfg["start_marker"] = lvl.get_path_to(start)
	level_cfg["checkpoints_root"] = lvl.get_path_to(cps)
	level_cfg["first_objective"] = &"cassette_obj_player"
	level_cfg["retry_thought"] = &"cassette_thought_retry"
	level_cfg["catch_sounds"] = [load("res://game/assets/made_here/death/death_hit.wav")] as Array[AudioStream]  # the death sound the user chose
	level_cfg["lore_path"] = lvl.get_path_to(lore)
	level_cfg["it_path"] = lvl.get_path_to(it)
	level_cfg["yui_path"] = lvl.get_path_to(yui)
	level_cfg["points_root"] = lvl.get_path_to(it_points)
	level_cfg["rooms_root"] = lvl.get_path_to(rooms_root)
	var steps: Array[AudioStream] = []
	for i in 4:
		steps.append(load("res://game/assets/itch/threshold/STEP/STEP_0%d.wav" % (i + 1)))
	level_cfg["step_sounds"] = steps
	level_cfg["sting"] = load("res://game/assets/itch/threshold/STING/STING_03.wav")
	level_cfg["sting_big"] = load("res://game/assets/itch/threshold/STING/STING_08.wav")
	level_cfg["whisper"] = load("res://game/assets/itch/threshold/VOC/VOC_03.wav")
	level_cfg["scream"] = load(CREEPY + "strong breathe person.wav")
	level_cfg["slam_sound"] = load(CREEPY + "slamming door.wav")
	level_cfg["knock_sound"] = load(CREEPY + "knock door.wav")
	level_cfg["creak_sound"] = sfx(KN + "rpg_audio/Audio/creak1.ogg")
	level_cfg["scrape_sound"] = sfx(KN + "rpg_audio/Audio/creak3.ogg")
	level_cfg["teke_start"] = sfx(CS_FS + "346776_sliding_door_wood/slide_slow.ogg")
	level_cfg["book_sound"] = sfx(KN + "rpg_audio/Audio/bookPlace3.ogg")
	level_cfg["note_sound"] = sfx(KN + "impact_sounds/Audio/impactBell_heavy_002.ogg")
	level_cfg["chime_sound"] = load(CS_FS + "370178_westminster_chime/westminster_chime.wav")  # the real 4-tone school chime (round 4)
	level_cfg["static_sound"] = load(PSX_AMB + "AMBIENCE WHITE NOISE.wav")
	level_cfg["ring_sound"] = load("res://game/assets/itch/psx_horror_pack/sfx/Objects & Interaction/CALLING PHONE SFX.wav")
	level_cfg["click_sound"] = sfx(KN + "interface_sounds/Audio/switch_006.ogg")
	level_cfg["buzz_sound"] = load("res://game/assets/freesound/574100_switch_fluorescent_start/574100__trp__light-switch-fluorescent-flickering-electric-bulb-banff-190107.wav")
	level_cfg["door_sound"] = load("res://game/assets/freesound/346776_sliding_door_wood/slide_shut.ogg")
	level_cfg["door_close_sound"] = load(CREEPY + "closing wood door.wav")
	level_cfg["it_step"] = sfx(KN + "impact_sounds/Audio/footstep_wood_003.ogg")
	# Teke Teke: two quick knocks of her hands (elbows) on the wooden floor, and her body dragged after them
	var taps: Array[AudioStream] = []
	for i in 5:
		taps.append(sfx(KN + "impact_sounds/Audio/impactWood_light_00%d.ogg" % i))
	level_cfg["teke_taps"] = taps
	var drag: Array[AudioStream] = []
	for i in 4:
		drag.append(sfx(KN + "rpg_audio/Audio/cloth%d.ogg" % (i + 1)))
	level_cfg["teke_drag"] = drag
	# round 2
	var girl: Array[AudioStream] = []
	for i in 8:
		girl.append(load("res://game/assets/made_here/murmurs/customer_f/customer_f_mumble_0%d.wav" % i))
	level_cfg["count_voice"] = girl
	var kv: Array[AudioStream] = []
	for i in 6:
		kv.append(load("res://game/assets/made_here/murmurs/kuroda/kuroda_mumble_0%d.wav" % i))
	level_cfg["kuroda_voice"] = kv
	level_cfg["meow_sounds"] = [load("res://game/assets/freesound/110011_cat_meow/110011__tuberatanka__cat-meow.wav"),
		load("res://game/assets/freesound/508686_cat_high_meows/508686__megrez7274__snd_cathighmeows.wav")] as Array[AudioStream]
	level_cfg["bounce_sound"] = load(CS_FS + "262507_ball_bouncing/ball_bounce_one.ogg")  # one bounce of a real basketball
	level_cfg["chain_sound"] = sfx(KN + "rpg_audio/Audio/metalPot2.ogg")
	level_cfg["giggle"] = load(CS_FS + "652992_creepy_girl_laugh/creepy_girl_laugh_cut.ogg")
	level_cfg["roof_steps"] = sfx(KN + "impact_sounds/Audio/footstep_concrete_002.ogg")
	level_cfg["low_sting"] = load("res://game/assets/itch/threshold/STING/STING_05.wav")
	level_cfg["bell_sound"] = sfx(KN + "impact_sounds/Audio/impactBell_heavy_000.ogg")
	level_cfg["school_bell"] = load(CS_FS + "370181_electronic_school_bell/electronic_school_bell.wav")
	level_cfg["piano_gliss"] = load(CS_FS + "155843_piano_strings_gliss/piano_strings_gliss.wav")
	level_cfg["hit_big"] = [load("res://game/assets/itch/threshold/HIT/HIT_03.wav"), load(CREEPY + "scary impact.wav"),
		load("res://game/assets/itch/threshold/STING/STING_09.wav")] as Array[AudioStream]


# ================================================================================================ round 2
# The secret toilet, the covered walkway, the gym (act 3), the Easter eggs, the Custodian.
# Plan: girls' toilet x -33..-28, z 17..22 (behind the west wing's end door). Walkway x 22..34, z -2.7..-0.3
# (out of the emergency exit). Gym x 34..56, z -12..9, 6 m high; the stage x 50..56, z -9..6, 1 m up, It
# counts on it; the PE store x 34..40, z -12..-7; the back door (two padlocks) in the south wall at x 46.

const CS_GH := 6.0  # gym height
const CS_STAGE := 1.0  # stage top
const CS_COUNT_AT := Vector3(53.6, 1.0, -1.5)  # where It counts, face to the back wall

var cs_gym_root: Node3D
var cs_hide: Array[Node3D] = []
var cs_autoplay: Array[Node] = []


## A wall from (x0, z0) to (x1, z1) from height y0 to y1 (one of x or z equal), thickness T.
func cs_wall(nm: String, x0: float, z0: float, x1: float, z1: float, y0: float, y1: float, m: Material, collide: bool = true) -> void:
	var p := lvl.get_node("Shell") as Node3D
	if is_equal_approx(z0, z1):
		slab(p, nm, Vector3(minf(x0, x1), y0, z0 - T * 0.5), Vector3(maxf(x0, x1), y1, z0 + T * 0.5), m, collide)
	else:
		slab(p, nm, Vector3(x0 - T * 0.5, y0, minf(z0, z1)), Vector3(x0 + T * 0.5, y1, maxf(z0, z1)), m, collide)


## A paper tag hanging on a string from (top) down to the tag (paper: note()), facing `yaw`.
func cs_hung_tag(parent: Node3D, nm: String, top: Vector3, drop: float, yaw: float, key: StringName, size: Vector2 = Vector2(0.075, 0.12), px: int = 14) -> Node3D:
	if not hm.has("string"):
		hm["string"] = flat2("m_c_string", Color(0.55, 0.5, 0.4), 0.9)
	var n := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	var s := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.004, drop, 0.004)
	s.mesh = bm
	s.material_override = hm["string"]
	s.position = top - Vector3(0, drop * 0.5, 0) + n * 0.004
	add(parent, s, nm + "String")
	return note(parent, nm, top - Vector3(0, drop + size.y * 0.5 - 0.01, 0), yaw, size, key, px, 0.0)


## A door leaf only (the house door model's leaf and handles, no frame) hung at the low end of a 0.94 m gap
## centred on (cx, cz) in a wall along x. Returns its hinge.
func cs_leaf_door(parent: Node3D, nm: String, cx: float, cz: float, open_deg: float, start_deg: float = 0.0) -> Node3D:
	var hinge := node3d(parent, nm, Vector3(cx - 0.46, 0.0, cz), 0.0)
	var leaf := _fit_parts(hinge, DOOR, "Leaf", Vector3(cx, 0.01, cz), 2.0, 90.0, 1, "Object_12|Object_7|Object_14|Object_16")
	var dm := cs_door_mats("stall")
	for c: Node in leaf.find_children("*", "MeshInstance3D", true, false):
		var cn := String(c.name)
		(c as MeshInstance3D).material_override = dm[2] if cn == "Object_7" else (dm[0] if cn == "Object_12" else dm[1])
	var b := aabb_of(leaf)
	box_body(hinge, "Body", b.get_center() - hinge.position, b.size, L_WALL)
	hinge.set_meta(&"open_deg", open_deg)
	hinge.rotation_degrees.y = start_deg
	return hinge


## A ramp from x_lo (floor) up to x_hi (height h), between z0 and z1: four steps to look at, a slope to walk.
func cs_ramp(nm: String, x_lo: float, x_hi: float, z0: float, z1: float, h: float, m: Material) -> void:
	var p := lvl.get_node("Shell") as Node3D
	for k in 4:
		var a := lerpf(x_lo, x_hi, k / 4.0)
		var b := lerpf(x_lo, x_hi, (k + 1) / 4.0)
		slab(p, "%sStep%d" % [nm, k], Vector3(a, 0.0, z0), Vector3(b, h * (k + 1) / 4.0, z1), m, false)
	var run := x_hi - x_lo
	var ang := atan2(h, run)
	var body := StaticBody3D.new()
	body.collision_layer = L_WALL
	body.collision_mask = 0
	body.position = Vector3((x_lo + x_hi) * 0.5, h * 0.5 - 0.05, (z0 + z1) * 0.5)
	body.rotation.z = ang
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(sqrt(run * run + h * h) + 0.1, 0.1, absf(z1 - z0))
	cs.shape = bs
	cs.name = "Shape"
	body.add_child(cs)
	add(p, body, nm + "Slope")


## One locker to hide in (JHHideSpot), back to the wall at `at`, facing `nrm`; its use box only (no body).
func cs_hide_locker(p: Node3D, nm: String, at: Vector3, nrm: Vector3) -> Node3D:
	var hs := node3d(p, nm)
	var lk := against(hs, SF + "metal_locker/scene.gltf", "Locker", at, nrm, 1.9, 1)
	var b := aabb_of(lk)
	var yaw := rad_to_deg(atan2(nrm.x, nrm.z))
	var inside := b.get_center()
	inside.y = at.y + 0.05
	# the player's yaw convention looks along -Z: face out of the locker
	_marker(hs, "Inside", inside, yaw + 180.0)
	_marker(hs, "Out", inside + nrm * 0.95, yaw + 180.0)
	var u := use_body(hs, "Use", b.get_center() + nrm * 0.05, b.size + Vector3(0.06, 0, 0.06))
	interact(u, "Hide", {"prompt_key": &"cassette_prompt_hide"})
	scripted(hs, "res://addons/jhorror_core/interaction/hide_spot.gd", {"enter_sound": load(CREEPY + "closing wood door.wav"),
		"exit_sound": load(CREEPY + "open door.wav"), "look_limit_deg": 40.0})
	var col := hs.get_node_or_null("Locker_Body")
	if col != null:
		col.free()
	cs_hide.append(hs)
	return hs


# ------------------------------------------------------------------------------------------------ the toilet

func cs_toilet_room() -> void:
	var s := lvl.get_node("Shell") as Node3D
	var p := node3d(props, "Toilet")
	hm["toilet"] = pbr2("m_c_toilet_wall", PH + "dirty_tiles/", "dirty_tiles", 0.6, Color(0.72, 0.8, 0.8))
	slab(s, "FloorToilet", Vector3(-33.2, -0.1, 17.2), Vector3(-27.8, 0.0, 22.2), hm["white"])
	slab(s, "CeilToilet", Vector3(-33.2, H, 17.2), Vector3(-27.8, H + 0.15, 22.2), hm["ceiling"], false)
	hwall("ToiletW", -33.0, 17.0, -33.0, 22.0, hm["toilet"])
	hwall("ToiletE", -28.0, 17.0, -28.0, 22.0, hm["toilet"])
	hwall("ToiletS", -33.0, 22.0, -28.0, 22.0, hm["toilet"])
	# three stalls along the far wall: partitions, front panels, leaf doors (the third ajar)
	var fz := 20.5
	if not hm.has("stall"):
		hm["stall"] = pbr2("m_c_stall", PH + "peeling_painted_wall/", "peeling_painted_wall", 0.9, Color(0.56, 0.63, 0.67))
	for x: float in [-31.3, -29.7]:
		slab(s, "StallPart%d" % int(-x * 10), Vector3(x - 0.02, 0.12, fz), Vector3(x + 0.02, 2.15, 21.9), hm["stall"])
	var doors: Array[Node3D] = []
	for i in 3:
		var a := -32.9 + i * 1.6
		var c := a + 0.8
		slab(s, "StallFrontA%d" % i, Vector3(a, 0.0, fz - 0.02), Vector3(c - 0.47, 2.15, fz + 0.02), hm["stall"])
		slab(s, "StallFrontB%d" % i, Vector3(c + 0.47, 0.0, fz - 0.02), Vector3(a + 1.6, 2.15, fz + 0.02), hm["stall"])
		doors.append(cs_leaf_door(p, "StallDoor%d" % i, c, fz, 0.0, 62.0 if i == 2 else 0.0))
	level_cfg["stall_door"] = lvl.get_path_to(doors[1])
	# a Japanese squat toilet in every stall (the user's download), set in a low tiled step as in old schools:
	# the step (room shell) leaves a hole the pan sits in, its rim just above the tiles, the hood to the wall
	for i in 3:
		cs_squat_stall(s, p, i, -32.9 + i * 1.6, fz)
	# the third stall: the tag on a string from a nail above the toilet
	var tag := cs_hung_tag(p, "KeptTag", Vector3(-28.9, 1.95, 22.0 - T * 0.5 - 0.004), 0.3, 180.0, &"cassette_paper_kept", Vector2(0.085, 0.14), 16)
	var tu := use_body(it_root, "KeptTagUse", tag.position + Vector3(0, 0, -0.08), Vector3(0.35, 0.4, 0.2))
	interact(tu, "Read", {"prompt_key": &"cassette_prompt_tag", "emit_event": &"lore:cassette_kept", "set_flags": PackedStringArray(["run_kept_cassette"]),
		"use_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg")})
	# the rest of the room
	fit(p, PP + "soap_dispenser/soap_dispenser.glb", "Soap", Vector3(-32.88, 1.15, 18.4), 0.2, 90.0)
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "Bin", Vector3(-28.5, 0, 17.6), 0.5, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	fit(p, PP + "toilet_paper/toilet_paper.glb", "Roll", Vector3(-30.6, 0, 19.6), 0.12, 40.0, -1, null, "", Vector3(0, 0, 90))
	standing(p, PH + "wooden_bucket_01/wooden_bucket_01.gltf", "Bucket", Vector3(-32.4, 0, 19.9), 0.32, 0.0, 1)
	# on the middle stall's door (it moves with the door): just off its face
	var lb := aabb_of(doors[1])
	blood_words(doors[1], "Scrawl", &"cassette_blood_ready", Vector3(-30.5, 1.75, lb.position.z - 0.001) - doors[1].position, 180.0, 34 * 0.004)
	var l := omni2(p, "Bulb", Vector3(-30.5, H - 0.3, 18.5), Color(0.8, 0.9, 0.85), 0.0, 5.5, true)
	level_cfg["toilet_light"] = lvl.get_path_to(l)
	_marker(markers, "Shot_ToiletIn", Vector3(-31.5, 0, 17.6), 180.0)
	_marker(markers, "Shot_Stall", Vector3(-28.9, 0, 19.6), 180.0)


## One stall's squat toilet: a 0.12 m tiled step over the back of the stall (no collision: it is walked over)
## with a hole for the pan; the pan (0.62 m long) sits in it, rim 5 mm over the tiles.
func cs_squat_stall(s: Node3D, p: Node3D, i: int, a: float, fz: float) -> void:
	var c := a + 0.8
	var top := 0.12
	var z0 := fz + 0.45
	var z1 := 21.9
	var pz := 21.4
	var hx := 0.115
	var h0 := pz - 0.28
	var h1 := pz + 0.28
	if not hm.has("step_tile"):
		hm["step_tile"] = pbr2("m_c_step_tile", PH + "dirty_tiles/", "dirty_tiles", 0.35, Color(0.66, 0.72, 0.7))
	var m: Material = hm["step_tile"]
	slab(s, "SquatStepL%d" % i, Vector3(a + 0.02, 0.0, z0), Vector3(c - hx, top, z1), m, false)
	slab(s, "SquatStepR%d" % i, Vector3(c + hx, 0.0, z0), Vector3(a + 1.58, top, z1), m, false)
	slab(s, "SquatStepF%d" % i, Vector3(c - hx, 0.0, z0), Vector3(c + hx, top, h0), m, false)
	slab(s, "SquatStepB%d" % i, Vector3(c - hx, 0.0, h1), Vector3(c + hx, top, z1), m, false)
	# the model's rim is 25.4 of its units over its lowest point; 0.62 m long = 95.8 units
	var sc := 0.62 / 95.81
	_fit_parts(p, CS_SQUAT, "SquatToilet%d" % i, Vector3(c, top + 0.005 - 25.4 * sc, pz), 0.62, -90.0, -1, CS_SQUAT_PART)


# ------------------------------------------------------------------------------------------------ the walkway

func cs_walkway() -> void:
	var s := lvl.get_node("Shell") as Node3D
	var p := node3d(props, "Walkway")
	slab(s, "FloorWalk", Vector3(22.1, -0.1, -2.7), Vector3(34.0, 0.0, -0.3), hm["ground"])
	if not hm.has("grass"):
		hm["grass"] = pbr2("m_c_field", PH + "forest_ground_04/", "forest_ground_04", 0.25, Color(0.36, 0.38, 0.32))
	slab(s, "Field", Vector3(22.1, -0.2, -16.0), Vector3(34.0, -0.06, 13.0), hm["grass"])
	slab(s, "WalkRoof", Vector3(22.1, 2.55, -2.95), Vector3(33.9, 2.67, -0.05), hm["outer"], false)
	for i in 4:
		var x := 24.5 + i * 3.0
		for z: float in [-2.85, -0.15]:
			slab(s, "WalkPost%d_%d" % [i, int(z * -10)], Vector3(x - 0.07, 0.0, z - 0.07), Vector3(x + 0.07, 2.55, z + 0.07), hm["trim"])
	box_body(s, "WalkRailN", Vector3(28.0, 1.0, -2.8), Vector3(12.0, 2.0, 0.1), L_WALL)
	box_body(s, "WalkRailS", Vector3(28.0, 1.0, -0.2), Vector3(12.0, 2.0, 0.1), L_WALL)
	# the field either side: a few dead trees and shrubs, a street light far off by the back gate
	standing(p, PH + "dead_tree_trunk_02/dead_tree_trunk_02.gltf", "DeadTree", Vector3(25.5, -0.06, -9.5), 3.2, 20.0, 1)
	standing(p, PH + "shrub_01/shrub_01.gltf", "Shrub1", Vector3(31.0, -0.06, 3.0), 1.2, 0.0, -1)
	standing(p, PH + "shrub_02/shrub_02.gltf", "Shrub2", Vector3(24.0, -0.06, 4.5), 1.0, 40.0, -1)
	standing(p, PH + "shrub_01/shrub_01.gltf", "Shrub3", Vector3(32.5, -0.06, -6.5), 1.1, 70.0, -1)
	fit(p, PP + "street_light/street_light.glb", "StreetLight", Vector3(29.0, -0.06, 11.5), 4.5, 180.0, 1)
	omni2(p, "StreetGlow", Vector3(29.0, 4.2, 11.0), Color(0.95, 0.75, 0.45), 0.6, 9.0)
	omni2(p, "WalkMoon", Vector3(28.0, 4.0, -6.0), Color(0.45, 0.55, 0.85), 0.35, 14.0)
	cs_plate(p, "GymPlate", "体育館", Vector3(34.0 - T * 0.5, 2.45, -1.5), -90.0, 0.5)
	_paint(p, "WalkExit", "非常口", Vector3(22.0 + T * 0.5 + 0.01, 2.35, -1.5), 90.0, 50)
	omni2(p, "WalkExitGlow", Vector3(22.4, 2.3, -1.5), Color(0.3, 1.0, 0.45), 0.25, 2.4)
	_marker(markers, "Shot_Walk", Vector3(22.8, 0, -1.5), -90.0)
	_marker(markers, "Shot_WalkField", Vector3(27.0, 0, -2.2), 150.0)
	_marker(cps, "Walkway", Vector3(23.0, 0, -1.5), -90.0)


# ------------------------------------------------------------------------------------------------ the gym

func cs_gym() -> void:
	var s := lvl.get_node("Shell") as Node3D
	cs_gym_root = node3d(props, "Gym")
	var p := cs_gym_root
	hm["gym_floor"] = pbr2("m_c_gym_floor", PH + "laminate_floor_02/", "laminate_floor_02", 0.35, Color(0.78, 0.66, 0.5))
	hm["stage"] = pbr2("m_c_stage", PH + "hinoki_planks/", "hinoki_planks", 0.5, Color(0.5, 0.42, 0.34))
	hm["stage_back"] = pbr2("m_c_stage_back", PH + "grey_plaster/", "grey_plaster", 0.5, Color(0.16, 0.12, 0.13))
	slab(s, "FloorGym", Vector3(34.0, -0.1, -12.2), Vector3(56.2, 0.0, 9.2), hm["gym_floor"])
	slab(s, "CeilGym", Vector3(33.9, CS_GH, -12.2), Vector3(56.2, CS_GH + 0.15, 9.2), hm["ceiling"], false)
	var dw := DOOR_W * 0.5
	# west wall with the door from the walkway
	cs_wall("GymW0", 34.0, -12.0, 34.0, -1.5 - dw, 0.0, CS_GH, hm["wall"])
	cs_wall("GymW1", 34.0, -1.5 + dw, 34.0, 9.0, 0.0, CS_GH, hm["wall"])
	cs_wall("GymWHead", 34.0, -1.5 - dw, 34.0, -1.5 + dw, DTOP, CS_GH, hm["wall"])
	# north and south walls: plaster to 4.2, a band of high windows, plaster to the roof
	for e: Array in [["N", -12.0], ["S", 9.0]]:
		var z: float = e[1]
		if e[0] == "S":
			cs_wall("GymS0", 34.0, z, 46.0 - dw, z, 0.0, 4.2, hm["wall"])
			cs_wall("GymS1", 46.0 + dw, z, 56.0, z, 0.0, 4.2, hm["wall"])
			cs_wall("GymSHead", 46.0 - dw, z, 46.0 + dw, z, DTOP, 4.2, hm["wall"])
		else:
			cs_wall("GymN0", 34.0, z, 56.0, z, 0.0, 4.2, hm["wall"])
		cs_wall("Gym%sTop" % e[0], 34.0, z, 56.0, z, 5.4, CS_GH, hm["wall"])
		slab(s, "Gym%sGlass" % e[0], Vector3(34.0, 4.2, z - 0.01), Vector3(56.0, 5.4, z + 0.01), hm["glass"], false)
		(s.get_node("Gym%sGlass" % e[0]) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		box_body(s, "Gym%sGlassCol" % e[0], Vector3(45.0, 4.8, z), Vector3(22.0, 1.2, T), L_WALL)
		for i in 9:
			var x := 34.0 + i * 2.75
			slab(s, "Gym%sPost%d" % [e[0], i], Vector3(clampf(x - 0.08, 34.0, 56.0), 4.2, z - T * 0.5 + 0.02), Vector3(clampf(x + 0.08, 34.0, 56.0), 5.4, z + T * 0.5 - 0.02), hm["trim"], false)
		var sk := Vector3(0, 0, -T * 0.5 - 0.012) if e[0] == "S" else Vector3(0, 0, T * 0.5 + 0.012)
		slab(s, "Gym%sSkirt" % e[0], Vector3(34.1, 0.0, z) + sk.min(Vector3.ZERO), Vector3(55.9, 0.15, z) + sk.max(Vector3.ZERO), hm["trim"], false)
	cs_wall("GymE", 56.0, -12.0, 56.0, 9.0, 0.0, CS_GH, hm["stage_back"])
	# the stage: its front, the proscenium wall above and either side, the ramps up at both ends
	slab(s, "Stage", Vector3(50.0, 0.0, -9.0), Vector3(55.9, CS_STAGE, 6.0), hm["stage"])
	slab(s, "StageFront", Vector3(49.95, 0.0, -9.0), Vector3(50.0, CS_STAGE, 6.0), hm["trim"], false)
	cs_wall("Proscenium", 50.0, -12.0, 50.0, 9.0, 4.4, CS_GH, hm["wall"])
	cs_wall("WingN", 50.0, -12.0, 50.0, -9.0, 0.0, 4.4, hm["wall"])
	cs_wall("WingS", 50.0, 6.0, 50.0, 9.0, 0.0, 4.4, hm["wall"])
	slab(s, "StageEdgeTrim", Vector3(49.9, 4.3, -9.0), Vector3(50.1, 4.4, 6.0), hm["trim"], false)
	cs_ramp("RampN", 47.8, 50.0, -9.0, -7.8, CS_STAGE, hm["stage"])
	cs_ramp("RampS", 47.8, 50.0, 4.8, 6.0, CS_STAGE, hm["stage"])
	# the doors: in from the walkway (open; it slams behind her), out the back (two padlocks)
	var gd := cs_slide_door(p, "GymDoor", 34.0, -1.5, false, -1.0, 1.0, DOOR_W, DTOP, 1.0, "steel")
	level_cfg["gym_door"] = lvl.get_path_to(gd)
	var xd := _door(p, "BackDoor", 46.0, 9.0, true, -95.0, false, false, "green")
	level_cfg["back_door"] = lvl.get_path_to(xd)
	var xu := use_body(it_root, "BackDoorUse", Vector3(46.0, 1.1, 8.85), Vector3(1.0, 2.0, 0.2))
	interact(xu, "Door", {"prompt_key": &"cassette_prompt_back_door", "emit_event": &"cassette_back_door", "use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	_paint(p, "BackExit", "非常口", Vector3(46.0, 2.45, 9.0 - T * 0.5 - 0.01), 180.0, 50)
	omni2(p, "BackExitGlow", Vector3(46.0, 2.4, 8.5), Color(0.3, 1.0, 0.45), 0.4, 3.2)
	# the PE store in the north-west corner
	cs_wall("StoreS0", 34.0, -7.0, 38.2, -7.0, 0.0, CS_GH, hm["wall"])
	cs_wall("StoreS1", 39.4, -7.0, 40.0, -7.0, 0.0, CS_GH, hm["wall"])
	cs_wall("StoreSHead", 38.2, -7.0, 39.4, -7.0, WAY_TOP, CS_GH, hm["wall"])
	cs_wall("StoreE", 40.0, -12.0, 40.0, -7.0, 0.0, CS_GH, hm["wall"])
	slab(s, "StoreCeil", Vector3(34.0, 2.9, -12.0), Vector3(40.0, 3.0, -7.0), hm["ceiling"], false)
	cs_plate(p, "StorePlate", "体育倉庫", Vector3(38.8, 2.45, -7.0 + T * 0.5), 0.0, 0.56)
	_cs_store(p)
	_cs_gym_props(p)
	_cs_stage_props(p)
	_cs_gym_lights(p)
	_marker(cps, "Gym", Vector3(35.4, 0, -1.5), -90.0)
	_marker(cps, "GymStore", Vector3(37.0, 0, -8.6), 180.0)
	_marker(markers, "Shot_Gym", Vector3(35.0, 0, -1.5), -90.0)
	_marker(markers, "Shot_GymBack", Vector3(49.0, 0, -1.5), 90.0)
	_marker(markers, "Shot_Stage", Vector3(46.0, 0, -1.5), -90.0)
	_marker(markers, "Shot_Store", Vector3(38.8, 0, -6.0), 180.0)


func _cs_store(p: Node3D) -> void:
	against(p, PH + "steel_frame_shelves_01/steel_frame_shelves_01.gltf", "StoreShelf1", Vector3(36.0, 0, -12.0 + T * 0.5), Vector3(0, 0, 1), 1.9, 1)
	var sh := against(p, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "StoreShelf2", Vector3(38.5, 0, -12.0 + T * 0.5), Vector3(0, 0, 1), 1.8, 1)
	var shb := aabb_of(sh)
	for i in 3:
		fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "StoreBox%d" % i, Vector3(35.4 + i * 0.6, 0, -10.9), 0.45, 20.0 * i)
	standing(p, PH + "plastic_crate_02/plastic_crate_02.gltf", "StoreCrate", Vector3(39.3, 0, -9.8), 0.5, 10.0, -1)
	standing(p, PH + "wooden_crate_01/wooden_crate_01.gltf", "StoreWCrate", Vector3(36.5, 0, -7.8), 0.7, 30.0, -1)
	cs_hide_locker(p, "HideStore", Vector3(34.0 + T * 0.5, 0, -9.6), Vector3(1, 0, 0))
	# the key ring on the shelf
	var kg := gate(p, "Key1Gate", [], ["cassette_gym_key1"])
	var ky := shb.position.y + shb.size.y * 0.47
	fit(kg, PZ + "key/key.glb", "Key1", Vector3(shb.get_center().x, ky, shb.get_center().z + 0.05), 0.09, 60.0)
	var ku := use_body(it_root, "Key1Use", Vector3(shb.get_center().x, ky + 0.05, shb.get_center().z + 0.1), Vector3(0.4, 0.25, 0.4))
	interact(ku, "Take", {"prompt_key": &"cassette_prompt_key", "forbid_flags": PackedStringArray(["cassette_gym_key1"]), "set_flags": PackedStringArray(["cassette_gym_key1"]),
		"emit_event": &"cassette_gym_key:1", "use_sound": sfx(KN + "rpg_audio/Audio/handleCoins.ogg")})
	# the wall phone (the store's line to the staff room)
	var ph := against(p, PH + "vintage_telephone_wall_clock/vintage_telephone_wall_clock.gltf", "StorePhone", Vector3(40.0 - T * 0.5, 1.2, -10.4), Vector3(-1, 0, 0), 0.5, 1, "", false)
	var phb := aabb_of(ph)
	level_cfg["store_phone"] = lvl.get_path_to(ph)
	var pu := use_body(it_root, "StorePhoneUse", phb.get_center(), phb.size + Vector3(0.2, 0.2, 0.2))
	interact(pu, "Phone", {"prompt_key": &"cassette_prompt_phone", "emit_event": &"cassette_store_phone", "require_flags": PackedStringArray(["cassette_store_ringing"])})
	fit(p, PH + "pull_chain_light_socket/pull_chain_light_socket.gltf", "StoreSocket", Vector3(37.0, 2.9 - 0.14, -9.5), 0.12, 0.0, 1)
	omni2(p, "StoreBulb", Vector3(37.0, 2.5, -9.5), Color(1.0, 0.75, 0.45), 0.35, 4.5, true)


func _cs_gym_props(p: Node3D) -> void:
	# chairs set out in rows for the closing ceremony, facing the stage
	for r in 3:
		for i in 7:
			standing(p, CS_CHAIR, "Seat%d_%d" % [r, i], Vector3(40.6 + r * 1.5, 0, -4.6 + i * 0.78), 0.78, 90.0 + (7.0 if (r + i) % 3 == 0 else 0.0), 1)
	# lockers along the walls (some to hide in)
	cs_hide_locker(p, "HideN1", Vector3(43.0, 0, -12.0 + T * 0.5), Vector3(0, 0, 1))
	against(p, SF + "metal_locker/scene.gltf", "LockerN1b", Vector3(43.62, 0, -12.0 + T * 0.5), Vector3(0, 0, 1), 1.9, 1)
	cs_hide_locker(p, "HideN2", Vector3(47.0, 0, -12.0 + T * 0.5), Vector3(0, 0, 1))
	cs_hide_locker(p, "HideS1", Vector3(38.6, 0, 9.0 - T * 0.5), Vector3(0, 0, -1))
	against(p, SF + "metal_locker/scene.gltf", "LockerS1b", Vector3(37.98, 0, 9.0 - T * 0.5), Vector3(0, 0, -1), 1.9, 1)
	cs_hide_locker(p, "HideS2", Vector3(42.2, 0, 9.0 - T * 0.5), Vector3(0, 0, -1))
	# cover (tall enough to hide behind): folding screens, steel shelves, a stack of crates; a trolley and
	# stacked chairs that are too low to hide behind
	# the screens are turned to face the stage, so there is room to hide behind them
	for e: Array in [["ScreenA", Vector3(47.6, 0, -4.6)], ["ScreenB", Vector3(36.0, 0, 3.6)], ["ScreenC", Vector3(41.6, 0, -8.8)], ["ScreenD", Vector3(44.4, 0, 4.4)]]:
		var at: Vector3 = e[1]
		standing(p, PH + "chinese_screen_panels/chinese_screen_panels.gltf", e[0], at, 1.8, rad_to_deg(atan2(CS_COUNT_AT.x - at.x, CS_COUNT_AT.z - at.z)), 1)
	standing(p, PH + "steel_frame_shelves_01/steel_frame_shelves_01.gltf", "GymShelfW", Vector3(36.0, 0, -5.4), 1.9, 90.0, 1)
	standing(p, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "GymShelfS", Vector3(43.6, 0, 6.2), 1.8, 0.0, 1)
	standing(p, PH + "industrial_storage_cart/industrial_storage_cart.gltf", "Cart", Vector3(38.6, 0, -2.9), 1.1, 15.0, -1)
	for i in 4:
		standing(p, PH + "wooden_crate_01/wooden_crate_01.gltf", "Crate%d" % i, Vector3(45.4 + (i % 2) * 0.85, 0, 4.9 + (i / 2) * 0.85), 0.8, 8.0 * i, -1)
	for i in 2:
		fit(p, PH + "wooden_crate_01/wooden_crate_01.gltf", "CrateTop%d" % i, Vector3(45.6 + i * 0.6, 0.8, 5.3), 0.75, 20.0 + 25.0 * i)
	for i in 3:
		standing(p, CS_CHAIR, "Stack%d" % i, Vector3(34.75 + (i % 2) * 0.1, 0, 7.0 + i * 0.55), 0.78, -90.0 + 14.0 * i, 1)
	standing(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "GymBox", Vector3(48.6, 0, 7.8), 0.5, 20.0, -1)
	var clock := fit(p, PH + "wall_clock/wall_clock.gltf", "Clock", Vector3(45.0, 3.4, 9.0 - T * 0.5 - 0.03), 0.45, 180.0, -1)
	clock.global_position.z = 9.0 - T * 0.5 - 0.01
	against(p, PH + "fire_alarm/fire_alarm.gltf", "Alarm", Vector3(34.0 + T * 0.5, 1.4, 3.0), Vector3(1, 0, 0), 0.14, 1, "", false)


func _cs_stage_props(p: Node3D) -> void:
	var y := CS_STAGE
	var lec := standing(p, PH + "painted_wooden_nightstand/painted_wooden_nightstand.gltf", "Lectern", Vector3(51.0, y, 2.3), 1.05, -90.0, 1)
	var lt := aabb_of(lec).end.y
	fit(p, PH + "ceramic_vase_01/ceramic_vase_01.gltf", "LecternFlowers", Vector3(51.0, lt, 2.05), 0.3, 0.0)
	var kg := gate(p, "Key2Gate", [], ["cassette_gym_key2"])
	fit(kg, PZ + "key/key.glb", "Key2", Vector3(51.0, lt, 2.5), 0.08, 120.0)
	var ku := use_body(it_root, "Key2Use", Vector3(51.0, lt + 0.05, 2.5), Vector3(0.4, 0.25, 0.4))
	interact(ku, "Take", {"prompt_key": &"cassette_prompt_key2", "forbid_flags": PackedStringArray(["cassette_gym_key2"]), "set_flags": PackedStringArray(["cassette_gym_key2"]),
		"emit_event": &"cassette_gym_key:2", "use_sound": sfx(KN + "rpg_audio/Audio/handleCoins.ogg")})
	standing(p, PH + "chinese_screen_panels/chinese_screen_panels.gltf", "StageScreen", Vector3(51.6, y, 3.8), 1.8, 0.0, 1)
	var cb := standing(p, PH + "standing_chalkboard_01/standing_chalkboard_01.gltf", "StageBoard", Vector3(55.2, y, 3.0), 1.55, -90.0, 1)
	var bb := aabb_of(cb)
	_chalk(p, "StageChalk", &"cassette_chalk_ceremony", Vector3(bb.position.x - 0.02, bb.position.y + bb.size.y * 0.62, bb.get_center().z), -90.0, 56, -12.0, bb.size.z * 0.75)
	for i in 4:
		standing(p, CS_CHAIR, "StageChair%d" % i, Vector3(54.8, y, -7.6 + i * 0.8), 0.78, 90.0, 1)
	_marker(markers, "Shot_Lectern", Vector3(49.0, 0, 3.6), -60.0)


func _cs_gym_lights(p: Node3D) -> void:
	for i in 6:
		var at := Vector3(37.5 + (i % 3) * 5.5, CS_GH, -6.0 if i < 3 else 3.0)
		var lamp := fit(p, PH + "caged_hanging_light/caged_hanging_light.gltf", "GymLamp%d" % i, at, 0.5, 0.0, 1)
		lamp.position.y = CS_GH - aabb_of(lamp).size.y
	var flick := omni2(p, "GymLampLight", Vector3(43.0, CS_GH - 0.8, 3.0), Color(0.9, 0.95, 0.9), 0.5, 9.0, true)
	scripted(flick, "res://addons/jhorror_core/visuals/flicker_light.gd", {"base_energy": 0.5, "gap_min": 3.0, "gap_max": 9.0})
	# moonlight through the high windows
	for i in 3:
		omni2(p, "GymMoonN%d" % i, Vector3(37.5 + i * 6.0, 4.6, -11.0), Color(0.45, 0.55, 0.85), 0.35, 8.0)
		omni2(p, "GymMoonS%d" % i, Vector3(37.5 + i * 6.0, 4.6, 8.0), Color(0.45, 0.55, 0.85), 0.3, 8.0)
	# the one stage light left on, on the spot where It counts
	var sp := SpotLight3D.new()
	sp.light_color = Color(1.0, 0.82, 0.6)
	sp.light_energy = 2.2
	sp.spot_range = 9.0
	sp.spot_angle = 20.0
	sp.shadow_enabled = true
	add(p, sp, "StageSpot")
	sp.look_at_from_position(Vector3(50.6, 4.3, -1.5), CS_COUNT_AT + Vector3(0, 0.8, 0), Vector3.UP)
	omni2(p, "StageFill", Vector3(52.5, 3.0, -1.5), Color(0.8, 0.6, 0.5), 0.25, 6.0)


# ------------------------------------------------------------------------------------------------ eggs

## The Easter eggs: the bus timetable and the school's name in the genkan, the Yoake Mart flyer in the staff
## room, the cat and its bowl in the courtyard.
func cs_extras() -> void:
	var g := props.get_node("Genkan") as Node3D
	note(g, "Note_bus", Vector3(3.0 - T * 0.5, 1.5, 6.8), -90.0, Vector2(0.36, 0.48), &"cassette_paper_bus", 40, 0.5)
	var bu := use_body(it_root, "BusUse", Vector3(2.75, 1.5, 6.8), Vector3(0.3, 0.6, 0.5))
	interact(bu, "Read", {"prompt_key": &"cassette_prompt_read", "emit_event": &"cassette_bus", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	_paint(g, "SchoolName", "影原市立南高等学校", Vector3(0, 2.5, 9.0 - T * 0.5 - 0.01), 180.0, 34, Color(0.75, 0.7, 0.55, 0.9))
	var st := props.get_node("Staff") as Node3D
	note(st, "Note_flyer", Vector3(16.2, 1.5, T * 0.5), 0.0, Vector2(0.3, 0.42), &"cassette_paper_flyer", 40, -2.5)
	var fu := use_body(it_root, "FlyerUse", Vector3(16.2, 1.5, 0.25), Vector3(0.5, 0.6, 0.3))
	interact(fu, "Read", {"prompt_key": &"cassette_prompt_read", "emit_event": &"cassette_flyer", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg")})
	# the courtyard: a black cat, and a bowl someone keeps filling
	var y := props.get_node("Yard") as Node3D
	var cat := node3d(y, "Cat", Vector3(-11.5, 0, 6.2), 200.0)
	instance(cat, SF + "black_cat_psx/scene.gltf", "Model", Vector3.ZERO)
	level_cfg["cat_path"] = lvl.get_path_to(cat)
	fit(y, PZ + "pet_bowl_food/pet_bowl_food.glb", "Bowl", Vector3(-10.8, 0, 6.9), 0.18, 0.0)
	var bn := note(y, "BowlName", Vector3(-10.5, 0.003, 7.15), 20.0, Vector2(0.09, 0.06), &"cassette_paper_bowl", 30, 0.0)
	bn.rotation_degrees.x = -90.0


## The lost-and-found box on the head of year's desk: the pocket watch, a camcorder tape, a receipt.
func cs_lost_box(p: Node3D, top: float) -> void:
	fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "LostBox", Vector3(17.2, top, 5.25), 0.36, 15.0)
	fit(p, PH + "vintage_pocket_watch/vintage_pocket_watch.gltf", "LostWatch", Vector3(16.75, top, 5.0), 0.07, 40.0)
	fit(p, PH + "portable_cassette_player/portable_cassette_player.gltf", "LostTape", Vector3(16.65, top, 5.35), 0.1, -20.0, -1, null, "portable_cassette_player_casette", Vector3(-90, 0, 0))
	var lbl := _paint(p, "LostBoxLabel", "落とし物", Vector3(17.2, top + 0.1, 5.25 - 0.21), 180.0, 12, Color(0.15, 0.15, 0.2, 0.9))
	lbl.shaded = true
	var u := use_body(it_root, "LostBoxUse", Vector3(17.0, top + 0.15, 5.2), Vector3(0.7, 0.35, 0.5))
	interact(u, "Look", {"prompt_key": &"cassette_prompt_lostbox", "emit_event": &"lore:lostfound", "use_sound": sfx(KN + "rpg_audio/Audio/handleSmallLeather.ogg")})


# ------------------------------------------------------------------------------------------------ the Custodian

## The tall one that keeps things: The Wrapped (the same Custodian as everywhere), standing like a clerk with
## its hands together; paper tags hang from its hands on strings. Moved by the script (walkway, stage, the end).
## Also the cassette player on the floor with her tag, for the true ending.
func cs_custodian() -> void:
	var ppl := lvl.get_node("People") as Node3D
	var c := node3d(ppl, "Custodian", Vector3(28.5, -0.06, -8.5), 0.0)
	var m := _custodian_body(c)
	# it is put in place all at once (never walks here): its watchful idle, no walk after the jump
	setp(c.get_node("Animator"), "walk_after_jump", 0.0)
	# (its watchful idle holds its hands together in front, like a clerk: the tags hang from both hands)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for side: String in ["L", "R"]:
		var ba := BoneAttachment3D.new()
		ba.bone_name = "hand." + side
		add(sk, ba, "TagHand" + side)
		for i in (3 if side == "L" else 2):
			var a := (i - 1.0) * 0.045
			cs_hung_tag(ba, "Tag%d" % i, Vector3(a, -0.02, 0.03), 0.1 + (i % 2) * 0.12, 0.0, &"cassette_paper_tag_blank", Vector2(0.06, 0.1), 10)
	level_cfg["custodian_path"] = lvl.get_path_to(c)
	var e := node3d(ppl, "EndPlayer", Vector3.ZERO, 0.0)  # built at the origin (fit() works in world space), then put away
	fit(e, PH + "portable_cassette_player/portable_cassette_player.gltf", "Player", Vector3.ZERO, 0.17, 20.0, -1, null, "", Vector3(-90, 0, 0))
	var tg := note(e, "Tag", Vector3(0.1, 0.012, 0.12), 25.0, Vector2(0.075, 0.12), &"cassette_paper_kept_short", 12, 0.0)
	tg.rotation_degrees.x = -90.0
	if not hm.has("string"):
		hm["string"] = flat2("m_c_string", Color(0.55, 0.5, 0.4), 0.9)
	var s := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.004, 0.004, 0.12)
	s.mesh = bm
	s.material_override = hm["string"]
	s.position = Vector3(0.05, 0.03, 0.05)
	s.rotation_degrees.y = 30.0
	add(e, s, "String")
	e.position.y = -30.0
	level_cfg["end_player"] = lvl.get_path_to(e)


## Where It walks in the gym, and its search routes (names joined by commas).
func cs_gym_points() -> void:
	var g := node3d(lvl, "GymPoints")
	var pts := {
		"GS": CS_COUNT_AT, "GNt": Vector3(50.3, CS_STAGE, -8.4), "GNb": Vector3(47.3, 0, -8.4),
		"GSt": Vector3(50.3, CS_STAGE, 5.4), "GSb": Vector3(47.3, 0, 5.4),
		"Fse": Vector3(47.2, 0, 7.4), "Fs": Vector3(42.0, 0, 7.2), "Fsw": Vector3(36.2, 0, 6.8), "Fw": Vector3(35.8, 0, -1.5),
		"Fms": Vector3(39.4, 0, 1.9), "Fmn": Vector3(42.0, 0, -6.2), "Fdoor": Vector3(38.8, 0, -6.0), "Fin": Vector3(37.6, 0, -9.0),
		"Fnl": Vector3(45.0, 0, -10.4), "Fmid": Vector3(45.0, 0, -1.5), "Fsn": Vector3(39.4, 0, -5.6), "Fsc": Vector3(44.8, 0, 1.6),
	}
	for k: String in pts:
		_marker(g, k, pts[k], 0.0)
	g.set_meta(&"routes", PackedStringArray([
		"GS,GSt,GSb,Fse,Fs,Fsw,Fms,Fsc,Fmid,GSb,GSt,GS",
		"GS,GNt,GNb,Fnl,Fmn,Fdoor,Fin,Fdoor,Fsn,Fw,Fms,Fsc,Fmid,GNb,GNt,GS",
		"GS,GSt,GSb,Fmid,Fsc,Fms,Fw,Fsn,Fmn,GNb,GNt,GS",
		"GS,GNt,GNb,Fmid,GSb,Fse,Fs,Fsw,Fw,Fsn,Fmn,Fnl,GNb,GNt,GS",
	]))
	level_cfg["gym_points"] = lvl.get_path_to(g)
	var hp: Array[NodePath] = []
	for h: Node3D in cs_hide:
		hp.append(lvl.get_path_to(h))
	level_cfg["gym_hides"] = hp


# ================================================================================================ round 4
# The user's downloads (27 Dec): Japanese desks and chairs, getabako, the classroom's wall blackboard and back
# cubbies, the upright piano, squat toilets, old lockers in the corridors, and the school's own sounds.

var cs_pieces: Dictionary = {}  # piece name -> path of its small scene


## A model with its back flush to the wall at `at` (facing `nrm`), measured by its real vertices (some files'
## stored mesh bounds are far too big), with one solid box exactly its size.
func cs_flush(p: Node3D, path: String, nm: String, at: Vector3, nrm: Vector3, height: float, turn: float) -> Node3D:
	var n := against(p, path, nm, at, nrm, height, 1, "", false, turn)
	var b := cs_vbox(n)
	var back := b.position.x if nrm.x > 0.5 else (b.end.x if nrm.x < -0.5 else (b.position.z if nrm.z > 0.5 else b.end.z))
	var wall := at.x if absf(nrm.x) > 0.5 else at.z
	var shift := wall - back + 0.01 * (1.0 if (nrm.x + nrm.z) > 0.0 else -1.0)
	if absf(nrm.x) > 0.5:
		n.global_position.x += shift
	else:
		n.global_position.z += shift
	b = cs_vbox(n)
	box_body(p, nm + "_Body", b.get_center(), b.size, L_WALL)
	return n


## The highest vertex of n's meshes within `r` of (x, z) and below `below` (where a small thing lying on it rests).
func cs_top_at(n: Node3D, x: float, z: float, r: float, below: float) -> float:
	var top := -INF
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for si in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var w := mi.global_transform * v
				if absf(w.x - x) < r and absf(w.z - z) < r and w.y < below and w.y > top:
					top = w.y
	return top if top > -INF else cs_vbox(n).end.y


## World bounds of the visible meshes under n, from their vertices.
func cs_vbox(n: Node3D) -> AABB:
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := -lo
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for si in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var w := mi.global_transform * v
				lo = lo.min(w)
				hi = hi.max(w)
	return AABB(lo, hi - lo)


## Takes some meshes out of a big sourced model (a whole entrance hall or classroom kit) into a small scene of
## their own, so only that piece is loaded and drawn. A mesh is kept when it, or one of its parents, has a name
## ending with one of `keep`; with `inside` set, only if its centre is also inside that box (model space). The
## meshes are copied unchanged (same triangles, materials, textures); only their bounds are measured again (some
## files carry wrong ones). Each part is named "P" + the suffix that kept it. The piece's origin is the bottom
## centre of what was kept. Returns the path of the saved piece.
func cs_piece(src: String, out_name: String, keep: PackedStringArray, inside: AABB = AABB()) -> String:
	var dir := DIR_C + "pieces/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path := dir + out_name + ".scn"
	var n := (load(src) as PackedScene).instantiate() as Node3D
	get_root().add_child(n)
	var picked: Array = []  # [MeshInstance3D, suffix]
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var hit := ""
		var p: Node = c
		while p != null and p != n and hit == "":
			for k: String in keep:
				if String(p.name).ends_with(k):
					hit = k
			p = p.get_parent()
		if hit == "":
			continue
		var mi := c as MeshInstance3D
		if inside.has_volume() and not inside.has_point((mi.global_transform * mi.mesh.get_aabb()).get_center()):
			continue
		picked.append([mi, hit])
	# measured bounds of the kept vertices
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := -lo
	for e: Array in picked:
		var mi: MeshInstance3D = e[0]
		for si in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var w := mi.global_transform * v
				lo = lo.min(w)
				hi = hi.max(w)
	var origin := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
	var root := Node3D.new()
	root.name = out_name
	for e: Array in picked:
		var mi: MeshInstance3D = e[0]
		var src_mesh := mi.mesh as ArrayMesh
		var am := ArrayMesh.new()
		for si in src_mesh.get_surface_count():
			am.add_surface_from_arrays(src_mesh.surface_get_primitive_type(si), src_mesh.surface_get_arrays(si))
			var mat := mi.get_active_material(si)
			# a full-metal surface shows black here (no reflections in the dark school): the same colour, not metal
			if mat is BaseMaterial3D and (mat as BaseMaterial3D).metallic > 0.5:
				mat = mat.duplicate()
				(mat as BaseMaterial3D).metallic = 0.0
			am.surface_set_material(si, mat)
		var m := MeshInstance3D.new()
		m.mesh = am
		var nm := "P" + String(e[1])
		var k := 1
		while root.has_node(NodePath(nm)):
			nm = "P%s_%d" % [e[1], k]
			k += 1
		m.name = nm
		m.transform = Transform3D(Basis.IDENTITY, -origin) * mi.global_transform
		root.add_child(m)
		m.owner = root
	n.free()
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, path)
	if err != OK:
		push_error("piece save failed %s %d" % [path, err])
	root.free()
	return path


func cs_make_pieces() -> void:
	var S := "res://game/assets/sketchfab/"
	# one getabako (shoe locker unit, 1.2 x 1.6 m) and a strip of the duckboards (sunoko) from the entrance kit
	cs_pieces["getabako"] = cs_piece(S + "school_entrance/scene.gltf", "getabako", PackedStringArray(["_215_350", "_216_351"]))
	cs_pieces["sunoko"] = cs_piece(S + "school_entrance/scene.gltf", "sunoko", PackedStringArray(["C-brown_242"]),
		AABB(Vector3(-6.0, -1.0, 0.3), Vector3(4.4, 2.0, 0.7)))
	# from the classroom kit (571k triangles whole: only these pieces are taken): the wall blackboard with its
	# chalk tray, the teacher's lectern, the pupils' cubby shelf at the back of the room
	cs_pieces["blackboard"] = cs_piece(S + "school_classroom/scene.gltf", "blackboard", PackedStringArray(["_110_20", "_157_59", "_115_21", "_116_22", "_117_23", "_118_24"]))
	cs_pieces["lectern"] = cs_piece(S + "school_classroom/scene.gltf", "lectern", PackedStringArray(["_111_75", "_114_77"]))
	cs_pieces["cubbies"] = cs_piece(S + "school_classroom/scene.gltf", "cubbies", PackedStringArray(["_177_78"]))
	# the old locker bank (its file's bounds are wrong: measured again here)
	cs_pieces["locker"] = cs_piece(S + "school_locker/scene.gltf", "locker", PackedStringArray(["Object_4"]))
