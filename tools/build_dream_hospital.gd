extends "res://tools/build_night_walk.gd"
## Builds the dream "The tape" (game/levels/dreams/hospital.tscn): the last night of Sora Ishida, the urban
## explorer whose camcorder Haru took home. Shirasagi Hospital, closed in 1999, pitch dark. Sora films the
## reception, Room 4 and the ward while the thing in the doctor's coat (Dr. Kagami) walks the corridors; the
## back door is chained, and his friend Kenji, who had the bolt cutters, has gone down to a basement that is on
## no plan. The prayer room's wall (only on tape), the director's clock, the B1 stairs, a dead basement with a
## morgue, a boiler room and an operating theatre, the lift that brings the doctor down, Kenji's bag, and the
## run back up through the fire door. Room shell (walls, floor, ceiling, stairs, trim) from sourced textures;
## every prop is a sourced model (Poly Haven CC0, Sketchfab, Poly Pizza, vinrax and Katcho figures).
## Run: tools\godot.cmd --headless --path . -s res://tools/build_dream_hospital.gd

const OUT_H := "res://game/levels/dreams/hospital.tscn"
const DIR_H := "res://game/levels/dreams/hospital/"
const DATA_H := "res://game/data/dreams/hospital/"
const H := 2.9  # ceiling height
const T := 0.2  # wall thickness
const TP_BY := -3.2  # basement floor
const TP_BH := 2.6  # basement ceiling height
const TP_DOOR_M := "res://game/assets/sketchfab/house_entrance_door/scene.gltf"
const TP_DOOR_H := 2.132  # a whole door model (frame without its sill) set in a wall gap: its height
const TP_LEAF := "Object_12|Object_7|Object_14|Object_16"  # the door model's leaf and handles, without its frame
const TP_VOC := "res://game/assets/itch/threshold/VOC/"
const TP_OBJ_S := "res://game/assets/itch/psx_horror_pack/sfx/Objects & Interaction/"
const TP_INK := Color(0.42, 0.05, 0.04)
## The woman in Room 4's bed: where her feet are (she lies on her back, head towards -X).
const TP_SAYO_AT := Vector3(12.65, 0.66, -7.4)

var hm: Dictionary = {}  # materials
var props: Node3D
var hunt_points: Node3D
var cps: Node3D
var tp_below_points: Node3D
var tp_scares: Node3D
var tp_doors: Node3D
var tp_lore: Dictionary = {}  # JHLoreReader entries


func _build() -> void:
	mat_dir = DIR_H
	data_dir = DATA_H
	for d: String in [DIR_H + "materials", DATA_H]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	lvl = Node3D.new()
	lvl.name = "DreamHospital"
	get_root().add_child(lvl)
	placeholder_mat = load(DIR + "materials/m_placeholder.tres")
	markers = node3d(lvl, "Markers")
	it_root = node3d(lvl, "Interactables")
	props = node3d(lvl, "Props")
	hunt_points = node3d(lvl, "HuntPoints")
	tp_below_points = node3d(lvl, "HuntPointsBelow")
	cps = node3d(lvl, "Checkpoints")
	tp_scares = node3d(lvl, "Scares")
	tp_doors = node3d(lvl, "Doors")
	_hmats()
	tp_tape_mats()
	_shell()
	_lobby()
	_rooms()
	_nurse_station()
	_ward_and_records()
	_back_corridor_exit()
	_lockers()
	tp_tape_central()
	tp_tape_security()
	tp_tape_stairs()
	tp_tape_basement()
	tp_tape_kept_room()
	tp_tape_doorways()
	tp_tape_writings()
	tp_tape_scare_props()
	tp_tape_doors_r3()
	tp_tape_japan()
	tp_tape_assets()
	_lights_env()
	tp_tape_lights()
	_sounds_h()
	_waypoints()
	tp_tape_waypoints_below()
	var doctor := _doctor()
	var below := tp_make_nurse("DoctorBelow", Vector3(7.9, TP_BY, -30.2), -90.0, tp_below_points)
	_zones_h()
	tp_tape_zones()
	_systems_h(doctor)
	tp_tape_systems(doctor, below)
	tp_tape_playback()

	# notes lying in the level look like the note in the hand (paper, hand, ink: the lore styles)
	lore_papers({"Props/Lobby/Note_lore_closure": "tape_closure", "Props/Lobby/Note_lore_shotlist": "tape_shotlist",
		"Props/Chapel/Note_lore_prayer": "tape_prayer", "Props/Treatment/Note_lore_rounds": "tape_rounds", "Props/KeptRoom/Tag_sora": "tape_kept",
		"Props/Office/Letter": "tape_director"})

	get_root().remove_child(lvl)
	for e: Array in pending:
		var n: Node = e[0]
		n.set_script(load(e[1]))
		for k: String in e[2]:
			typed_assign(n, k, e[2][k])
	lvl.set_script(load("res://game/scripts/dream_hospital.gd"))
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
	err = ResourceSaver.save(ps, OUT_H)
	print("saved ", OUT_H, " err=", err)
	print("placeholders: ", ", ".join(made_placeholders))
	lvl.free()
	quit()


func _hmats() -> void:
	hm["wall"] = pbr2("m_h_wall", PH + "peeling_painted_wall/", "peeling_painted_wall", 0.5, Color(0.72, 0.76, 0.72))
	hm["floor"] = pbr2("m_h_floor", PH + "worn_tile_floor/", "worn_tile_floor", 0.45, Color(0.62, 0.64, 0.6))
	hm["tiles"] = pbr2("m_h_tiles", PH + "dirty_tiles/", "dirty_tiles", 0.6, Color(0.7, 0.74, 0.72))
	hm["ceiling"] = pbr2("m_h_ceiling", PH + "ceiling_interior/", "ceiling_interior", 0.9, Color(0.5, 0.52, 0.5))
	hm["trim"] = flat2("m_h_trim", Color(0.24, 0.3, 0.28), 0.8)
	mats["paper"] = flat2("m_h_paper", Color(0.82, 0.8, 0.72), 0.95)


## The new wing's and the basement's finishes.
func tp_tape_mats() -> void:
	hm["stair"] = bloody_mat("m_h_stair_wall", PH + "concrete_wall_006/", "concrete_wall_006", 0.45, Color(0.6, 0.6, 0.56), TP_BY, 0.45)
	hm["base_wall"] = bloody_mat("m_h_base_wall", PH + "concrete_wall_006/", "concrete_wall_006", 0.45, Color(0.5, 0.5, 0.47), TP_BY, 0.7)
	hm["morgue"] = bloody_mat("m_h_morgue_wall", PH + "dirty_tiles/", "dirty_tiles", 0.6, Color(0.58, 0.64, 0.62), TP_BY, 0.6)
	hm["theatre"] = bloody_mat("m_h_theatre_wall", PH + "long_white_tiles/", "long_white_tiles", 0.5, Color(0.6, 0.66, 0.64), TP_BY, 0.95)
	hm["base_floor"] = pbr2("m_h_base_floor", PH + "concrete_floor_worn_001/", "concrete_floor_worn_001", 0.4, Color(0.5, 0.5, 0.48))
	hm["base_ceiling"] = pbr2("m_h_base_ceiling", PH + "concrete_wall_006/", "concrete_wall_006", 0.4, Color(0.3, 0.3, 0.3))
	hm["wood_floor"] = pbr2("m_h_wood_floor", PH + "old_wood_floor/", "old_wood_floor", 0.5, Color(0.5, 0.46, 0.42))
	hm["lino"] = pbr2("m_h_lino", PH + "old_linoleum_flooring_01/", "old_linoleum_flooring_01", 0.5, Color(0.6, 0.62, 0.58))
	hm["lift"] = pbr2("m_h_lift", PH + "rusty_metal_02/", "rusty_metal_02", 0.6, Color(0.62, 0.62, 0.6))
	hm["debris"] = pbr2("m_h_debris", PH + "ceiling_interior/", "ceiling_interior", 0.9, Color(0.42, 0.43, 0.41))


## A wall from (x0, z0) to (x1, z1) (one of them equal), centred on that line, floor to ceiling, with a dark
## skirting strip along its foot on both sides.
func hwall(nm: String, x0: float, z0: float, x1: float, z1: float, m: Material = null) -> void:
	var mat: Material = m if m != null else hm["wall"]
	var p := lvl.get_node("Shell") as Node3D
	if is_equal_approx(z0, z1):
		slab(p, nm, Vector3(minf(x0, x1), 0, z0 - T * 0.5), Vector3(maxf(x0, x1), H, z0 + T * 0.5), mat)
		slab(p, nm + "Skirt", Vector3(minf(x0, x1) + 0.01, 0, z0 - T * 0.5 - 0.012), Vector3(maxf(x0, x1) - 0.01, 0.12, z0 + T * 0.5 + 0.012), hm["trim"], false)
	else:
		slab(p, nm, Vector3(x0 - T * 0.5, 0, minf(z0, z1)), Vector3(x0 + T * 0.5, H, maxf(z0, z1)), mat)
		slab(p, nm + "Skirt", Vector3(x0 - T * 0.5 - 0.012, 0, minf(z0, z1) + 0.01), Vector3(x0 + T * 0.5 + 0.012, 0.12, maxf(z0, z1) - 0.01), hm["trim"], false)


## A basement wall (the same as hwall, from the basement floor to its ceiling).
func tp_bwall(nm: String, x0: float, z0: float, x1: float, z1: float, m: Material = null) -> void:
	var mat: Material = m if m != null else hm["base_wall"]
	var p := lvl.get_node("Shell") as Node3D
	if is_equal_approx(z0, z1):
		slab(p, nm, Vector3(minf(x0, x1), TP_BY, z0 - T * 0.5), Vector3(maxf(x0, x1), TP_BY + TP_BH, z0 + T * 0.5), mat)
	else:
		slab(p, nm, Vector3(x0 - T * 0.5, TP_BY, minf(z0, z1)), Vector3(x0 + T * 0.5, TP_BY + TP_BH, maxf(z0, z1)), mat)


## The wall over a doorway gap (from `top` up to the ceiling) and a plain frame round the opening.
func tp_lintel(nm: String, x0: float, z0: float, x1: float, z1: float, base: float = 0.0, ceil_h: float = H, top: float = 2.2, m: Material = null) -> void:
	var mat: Material = m if m != null else (hm["wall"] if base >= 0.0 else hm["base_wall"])
	var p := lvl.get_node("Shell") as Node3D
	var d := T * 0.5 + 0.001  # flush with both faces of the wall (1 mm over, so no seam shows)
	var w := 0.05
	if is_equal_approx(z0, z1):
		var a := minf(x0, x1)
		var b := maxf(x0, x1)
		slab(p, nm, Vector3(a, base + top, z0 - T * 0.5), Vector3(b, base + ceil_h, z0 + T * 0.5), mat)
		slab(p, nm + "JambA", Vector3(a, base, z0 - d), Vector3(a + w, base + top, z0 + d), hm["trim"], false)
		slab(p, nm + "JambB", Vector3(b - w, base, z0 - d), Vector3(b, base + top, z0 + d), hm["trim"], false)
		slab(p, nm + "Head", Vector3(a + w, base + top - w, z0 - d), Vector3(b - w, base + top, z0 + d), hm["trim"], false)
	else:
		var a := minf(z0, z1)
		var b := maxf(z0, z1)
		slab(p, nm, Vector3(x0 - T * 0.5, base + top, a), Vector3(x0 + T * 0.5, base + ceil_h, b), mat)
		slab(p, nm + "JambA", Vector3(x0 - d, base, a), Vector3(x0 + d, base + top, a + w), hm["trim"], false)
		slab(p, nm + "JambB", Vector3(x0 - d, base, b - w), Vector3(x0 + d, base + top, b), hm["trim"], false)
		slab(p, nm + "Head", Vector3(x0 - d, base + top - w, a + w), Vector3(x0 + d, base + top, b - w), hm["trim"], false)


# Plan (metres; x east, z south; the explorer comes in at the south):
#   lobby x -6..6, z 0..9 | corridor A x -15..18, z -3..0 | rooms 1-4 and the nurse station north of it
#   (z -8.5..-3) | corridor B x 15..18, z -29..-3 | ward x 7..15, z -18..-10 | records x 7..15, z -26..-20
#   | back corridor C x -15..18, z -29..-26, the back door at its west end | corridor D x -15..15, z -20..-18
#   (collapsed at x -1..1) with the director's office, the prayer room and the B1 stairwell north of it and the
#   treatment room, the day room and the store room south of it | basement (y -3.2) under the north-west.
func _shell() -> void:
	var s := node3d(lvl, "Shell")
	# the floor, with the stairwell's hole (x -14.9..-12.9, z -25.9..-21) left open
	slab(s, "Floor", Vector3(-15.2, -0.1, -21.0), Vector3(18.2, 0.0, 9.2), hm["floor"])
	slab(s, "FloorN", Vector3(-12.9, -0.1, -29.2), Vector3(18.2, 0.0, -21.0), hm["floor"])
	slab(s, "FloorNW", Vector3(-15.2, -0.1, -29.2), Vector3(-14.9, 0.0, -21.0), hm["floor"])
	slab(s, "FloorNN", Vector3(-14.9, -0.1, -29.2), Vector3(-12.9, 0.0, -25.9), hm["floor"])
	slab(s, "Ceiling", Vector3(-15.2, H, -29.2), Vector3(18.2, H + 0.15, 9.2), hm["ceiling"], false)
	# lobby
	hwall("LobbyS1", -6, 9, -0.96, 9)  # the front doors fill the gap (tp_wall_door)
	hwall("LobbyS2", 0.96, 9, 6, 9)
	slab(s, "LobbySHead", Vector3(-0.96, TP_DOOR_H, 9 - T * 0.5), Vector3(0.96, H, 9 + T * 0.5), hm["wall"])
	hwall("LobbyW", -6, 0, -6, 9)
	hwall("LobbyE", 6, 0, 6, 4.0)
	hwall("LobbyE2", 6, 5.0, 6, 9)
	# corridor A
	hwall("CorrAS1", -15, 0, -6, 0)
	hwall("CorrAS2", -6, 0, -2, 0)
	hwall("CorrAS3", 2, 0, 6, 0)
	hwall("CorrAS4", 6, 0, 18, 0)
	hwall("CorrAW", -15, -8.5, -15, 0)
	for seg: Array in [[-15, -13], [-12, -8], [-7, -4], [4, 7], [8, 12], [13, 15]]:
		hwall("CorrAN_%d" % int(seg[0]), seg[0], -3, seg[1], -3)
	# rooms and nurse station: back wall and the walls between them
	hwall("RoomsBack", -15, -8.5, 15, -8.5)
	for x: float in [-10.1, -5.0, 5.0, 10.1]:
		hwall("RoomDiv_%d" % int(x * 10), x, -8.5, x, -3)
	# corridor B (tp_doors to the ward, corridor D and records in its west wall)
	hwall("CorrBW1", 15, -11.5, 15, -3)
	hwall("CorrBW2", 15, -18, 15, -13)
	hwall("CorrBW2b", 15, -22.5, 15, -20)
	hwall("CorrBW3", 15, -26, 15, -24)
	hwall("CorrBE", 18, -29, 18, 0)
	# ward
	hwall("WardN", 7, -18, 15, -18, hm["tiles"])
	hwall("WardS", 7, -10, 15, -10, hm["tiles"])
	hwall("WardW", 7, -18, 7, -10, hm["tiles"])
	# records
	hwall("RecN", 7, -20, 15, -20)
	hwall("RecW", 7, -26, 7, -20)
	# back corridor C: a fire door into the stairwell and a door into the director's office in its south wall
	hwall("CorrCS1", -15, -26, -10.5, -26)
	hwall("CorrCS2", -9.5, -26, 3.4, -26)
	hwall("CorrCS3", 4.6, -26, 15, -26)
	hwall("CorrCN", -15, -29, 18, -29)
	hwall("CorrCW1", -15, -29, -15, -27.98)  # the back door fills the gap (tp_wall_door)
	hwall("CorrCW2", -15, -27.02, -15, -26)
	slab(s, "CorrCWHead", Vector3(-15 - T * 0.5, TP_DOOR_H, -27.98), Vector3(-15 + T * 0.5, H, -27.02), hm["wall"])


func _lobby() -> void:
	var p := node3d(props, "Lobby")
	# the way in: the front tp_doors, chained shut behind the explorer
	for e: Array in [["FrontDoorL", -0.48], ["FrontDoorR", 0.48]]:
		tp_wall_door(p, e[0], Vector3(e[1], 0, 9), Vector3(0, 0, -1), "entrance")
	tp_porch("FrontPorch", Vector3(-1.6, 0, 9.2), Vector3(1.6, 2.6, 10.7), Vector3(0, 0, -1))
	# reception desk, a shelf of files behind it, papers left on it
	var desk := standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "Reception", Vector3(-3.4, 0, 2.6), 0.76, 180.0, 1)
	var top := aabb_of(desk).end.y
	fit(p, PH + "clipboard/clipboard.gltf", "Clipboard", Vector3(-3.8, top, 2.7), 0.32, -35.0)
	fit(p, PH + "binder_notebook/binder_notebook.gltf", "Binder", Vector3(-3.5, top, 2.35), 0.3, 70.0)
	against(p, PH + "steel_frame_shelves_01/steel_frame_shelves_01.gltf", "FileShelf", Vector3(-6 + T * 0.5, 0, 1.4), Vector3(1, 0, 0), 1.9, 1)
	for i in 3:
		fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "FileBox%d" % i, Vector3(-5.6, 0.02 + i * 0.0, 0.7 + i * 0.5), 0.4, 15.0 * i)
	# waiting chairs, some knocked over; a wheelchair left in the middle
	for i in 5:
		var tipped := i == 1 or i == 4
		var c := fit(p, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "Chair%d" % i, Vector3(3.2 + (i % 3) * 0.75, 0, 4.2 + (i / 3) * 1.6), 0.8,
			190.0 + i * 7.0, 1, null, "", Vector3(0, 0, 85.0) if tipped else Vector3.ZERO)
		var cb := aabb_of(c)
		box_body(p, "Chair%dCol" % i, cb.get_center(), cb.size, L_WALL)
	standing(p, PH + "wheelchair_01/wheelchair_01.gltf", "Wheelchair", Vector3(1.4, 0, 5.6), 0.95, 35.0, 1)
	standing(p, PH + "WetFloorSign_01/WetFloorSign_01.gltf", "WetSign", Vector3(-0.6, 0, 0.9), 0.6, 20.0, 1)
	standing(p, PH + "potted_plant_02/potted_plant_02.gltf", "DeadPlant", Vector3(5.4, 0, 8.4), 1.0, 0.0, 1)
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "Bin", Vector3(-5.5, 0, 8.4), 0.65, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	# the closure notice by the reception, and Kenji's copy of the shot list on the east wall
	tp_wall_lore(p, "closure", Vector3(-6 + T * 0.5, 1.45, 3.9), 90.0, Vector2(0.3, 0.4), -2.0)
	# Kagehara General's flyer pinned under the notice (read with it)
	note(p, "Note_flyer", Vector3(-6 + T * 0.5, 1.0, 4.05), 90.0, Vector2(0.21, 0.28), &"tape_paper_flyer", 26, 4.0)
	var fu := use_body(it_root, "Lore_closure_flyer", Vector3(-6 + T * 0.5 + 0.06, 1.0, 4.05), Vector3(0.3, 0.38, 0.3))
	interact(fu, "Read", {"prompt_key": &"prompt_read", "emit_event": &"lore:tape_closure", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	# Sora's own bag, dropped by the doors to travel light: his student card, a receipt, spare tapes
	var sb := fit(p, PP + "backpack/backpack.glb", "SoraBag", Vector3(-2.3, 0, 7.4), 0.5, 160.0, -1)
	box_body(p, "SoraBagCol", aabb_of(sb).get_center(), aabb_of(sb).size, L_WALL)
	tp_lore_use(aabb_of(sb).get_center(), aabb_of(sb).size + Vector3(0.2, 0.2, 0.2), "sorabag", false, &"tape_prompt_sorabag")
	tp_wall_lore(p, "shotlist", Vector3(6 - T * 0.5, 1.4, 2.2), -90.0, Vector2(0.22, 0.3), 5.0)
	# the first shot: the reception, as it was left
	_film(p, "reception", Vector3(-3.4, 1.05, 2.6), &"film_tape_reception", &"tape_filmed_reception", 7.0)
	_marker(markers, "Start", Vector3(0, 0, 7.6), 180.0)
	_marker(cps, "Start", Vector3(0, 0, 7.6), 180.0)
	_marker(markers, "Shot_Lobby", Vector3(0, 0, 8.0), 180.0)


func _rooms() -> void:
	var p := node3d(props, "Rooms")
	var rooms := {1: [-15.0, -10.1], 2: [-10.1, -5.0], 3: [5.0, 10.1], 4: [10.1, 15.0]}
	for n: int in rooms:
		var x0: float = rooms[n][0]
		var x1: float = rooms[n][1]
		var cx := (x0 + x1) * 0.5
		var r := node3d(p, "Room%d" % n)
		# a room plate by the door, on the corridor side
		tp_sign(r, "Plate_room_%d" % n, Vector3(cx + 0.85, 1.75, -3 + T * 0.5), 0.0, Vector2(0.24, 0.1), StringName("room_plate_%d" % n), "plate")
		# the iron bed against the back wall (head to the west), a cabinet beside it
		tp_bed(r, "Bed", Vector3(cx - 0.6, 0, -7.4), Vector3(-1, 0, 0), {1: "sheet", 2: "blanket", 3: "blanket", 4: "bare"}[n])
		against(r, PH + "drawer_cabinet/drawer_cabinet.gltf", "Cabinet", Vector3(x1 - T * 0.5 - 0.02, 0, -7.6), Vector3(-1, 0, 0), 0.8, 1)
	# what is left in each
	standing(lvl.get_node("Props/Rooms/Room1"), PH + "metal_stool_01/metal_stool_01.gltf", "Stool", Vector3(-11.6, 0, -5.4), 0.55, 30.0, 1)
	standing(lvl.get_node("Props/Rooms/Room2"), PH + "vintage_crutches_01/vintage_crutches_01.gltf", "Crutches", Vector3(-6.2, 0, -4.6), 1.3, 80.0, 1)
	fit(lvl.get_node("Props/Rooms/Room2"), PH + "medical_box/medical_box.gltf", "MedBox", Vector3(-8.6, 0, -4.2), 0.4, 15.0)
	standing(lvl.get_node("Props/Rooms/Room3"), PH + "wheelchair_01/wheelchair_01.gltf", "Wheelchair", Vector3(8.8, 0, -4.4), 0.95, 200.0, 1)
	# Room 4: a chair set facing the bed, as if someone sat watching it; the second shot
	var r4 := lvl.get_node("Props/Rooms/Room4") as Node3D
	standing(r4, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "WatchChair", Vector3(12.0, 0, -5.0), 0.8, 180.0, 1)
	fit(r4, PH + "medical_tape/medical_tape.gltf", "Tape", Vector3(11.9, 0.0, -6.4), 0.12, 40.0)
	note(r4, "Note_room4_wall", Vector3(14.9 - T * 0.5, 1.5, -6.6), -90.0, Vector2(0.3, 0.22), &"room4_scrawl", 64, -6.0)
	_film(r4, "room4", Vector3(11.9, 0.7, -7.4), &"film_tape_room4", &"tape_filmed_room4", 6.0)


func _nurse_station() -> void:
	var p := node3d(props, "NurseStation")
	var c1 := standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "Counter1", Vector3(-1.2, 0, -3.9), 0.76, 0.0, 1)
	standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "Counter2", Vector3(1.2, 0, -3.9), 0.76, 0.0, 1)
	against(p, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "Shelf", Vector3(-2.5, 0, -8.5 + T * 0.5), Vector3(0, 0, 1), 1.8, 1)
	against(p, PH + "drawer_cabinet/drawer_cabinet.gltf", "Cabinet", Vector3(2.6, 0, -8.5 + T * 0.5), Vector3(0, 0, 1), 0.8, 1)
	# the old glass medicine cabinet on the west wall, at eye height (James Penman, CC BY; red cross on it)
	against(p, "res://game/assets/sketchfab/old_medicine_cabinet/scene.gltf", "MedicineCabinet", Vector3(-5.0 + T * 0.5, 1.2, -6.2), Vector3(1, 0, 0), 0.62, 1, "", false)
	fit(p, PH + "chemistry_set/chemistry_set.gltf", "Bottles", Vector3(1.4, 0.76, -3.9), 0.4, 10.0)
	fit(p, PH + "medical_box/medical_box.gltf", "MedBox", Vector3(-1.0, 0.76, -3.8), 0.35, -20.0)
	tp_cart(p, "Cart", Vector3(3.6, 0, -6.4), 70.0)
	standing(p, PH + "metal_stool_01/metal_stool_01.gltf", "Stool", Vector3(-0.6, 0, -5.0), 0.55, 0.0, 1)
	_battery(p, "Battery0", Vector3(-2.5, 0.92, -8.05))
	_marker(cps, "Nurse", Vector3(0, 0, -1.5), 90.0)
	# the night nurse's log on the counter
	var top := aabb_of(c1).end.y
	fit(p, PH + "clipboard/clipboard.gltf", "NightLog", Vector3(-1.7, top, -3.95), 0.32, 15.0)
	tp_lore_use(Vector3(-1.7, top + 0.05, -3.95), Vector3(0.4, 0.15, 0.4), "nurselog", false)
	# the wall phone behind the counter (it rings once the reception is filmed)
	against(p, PH + "vintage_telephone_wall_clock/vintage_telephone_wall_clock.gltf", "WallPhone", Vector3(0.8, 1.15, -8.5 + T * 0.5), Vector3(0, 0, 1), 0.5, 1, "", false)
	var u := use_body(it_root, "WallPhoneUse", Vector3(0.8, 1.4, -8.25), Vector3(0.45, 0.6, 0.3))
	interact(u, "Answer", {"prompt_key": &"tape_prompt_answer", "require_flags": PackedStringArray(["tape_phone_ringing"]),
		"clear_flags": PackedStringArray(["tape_phone_ringing"]), "emit_event": &"tape_phone_answer"})
	_marker(markers, "Shot_Nurse", Vector3(0, 0, -1.2), 0.0)


func _ward_and_records() -> void:
	var p := node3d(props, "Ward")
	# two rows of iron beds, heads to the walls (tp_tape_assets curtains the north-east one and seats a patient)
	var kinds := ["sheet", "blanket", "bare", "bare", "sheet", "bare"]
	for i in 6:
		var row := i / 3
		var x := 8.4 + (i % 3) * 2.4
		var half := 1.125 if kinds[i] == "blanket" else 1.0  # the blanket hangs past the frame
		tp_bed(p, "WardBed%d" % i, Vector3(x, 0, -17.88 + half if row == 0 else -10.12 - half), Vector3(0, 0, -1 if row == 0 else 1), kinds[i])
	var ct := tp_cart(p, "Cart", Vector3(13.6, 0, -14.6), 10.0)
	_battery(p, "Battery1", Vector3(13.6, ct, -14.6))
	_film(p, "ward", Vector3(10.8, 1.0, -14.0), &"film_tape_ward", &"tape_filmed_ward", 9.0)
	# Kenji's recorder, left on the floor between the beds to catch voices
	tp_recorder(p, "EVPRecorder", Vector3(9.7, 0.0, -15.6), 70.0, "evp")
	var r := node3d(props, "Records")
	for i in 3:
		standing(r, PH + "steel_frame_shelves_01/steel_frame_shelves_01.gltf", "RecShelf%d" % i, Vector3(8.6 + i * 2.0, 0, -24.6), 1.9, 0.0, 1)
		fit(r, PH + "cardboard_box_01/cardboard_box_01.gltf", "RecBox%d" % i, Vector3(9.2 + i * 2.0, 0, -21.0), 0.42, 25.0 * i)
	standing(r, PH + "metal_office_desk/metal_office_desk.gltf", "RecDesk", Vector3(13.2, 0, -21.4), 0.76, 90.0, 1)
	fit(r, PH + "binder_notebook/binder_notebook.gltf", "File", Vector3(13.1, 0.76, -21.4), 0.3, 10.0)
	# Room 4's file (a lore page)
	tp_lore_use(Vector3(13.1, 0.85, -21.4), Vector3(0.45, 0.2, 0.4), "file", false, &"prompt_read_file")
	_marker(cps, "CorridorB", Vector3(16.5, 0, -6.0), 180.0)


func _back_corridor_exit() -> void:
	var p := node3d(props, "Back")
	# the back door at the west end, a green exit glow over it; chained from outside
	tp_wall_door(p, "BackDoor", Vector3(-15, 0, -27.5), Vector3(1, 0, 0), "steel")
	tp_porch("BackPorch", Vector3(-16.7, 0, -28.4), Vector3(-15.2, 2.6, -26.6), Vector3(1, 0, 0))
	omni2(p, "ExitGlow", Vector3(-14.6, 2.5, -27.5), Color(0.3, 1.0, 0.45), 0.5, 3.0, true)
	var bd := use_body(it_root, "BackDoorUse", Vector3(-14.82, 1.05, -27.5), Vector3(0.2, 2.0, 0.95))
	interact(bd, "Try", {"prompt_key": &"tape_prompt_door", "forbid_flags": PackedStringArray(["tape_bag"]), "emit_event": &"tape_door_try",
		"use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	interact(bd, "Cut", {"prompt_key": &"tape_prompt_cut", "require_flags": PackedStringArray(["tape_bag"]), "mode": 1, "hold_time": 3.0,
		"emit_event": &"tape_cut", "hold_loop_sound": sfx(KN + "rpg_audio/Audio/metalPot2.ogg"), "use_sound": sfx(KN + "rpg_audio/Audio/metalClick.ogg")})
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "Bin", Vector3(2.0, 0, -28.4), 0.65, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	for i in 2:
		fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % i, Vector3(6.0 + i * 0.6, 0, -28.5), 0.45, 30.0 * i)
	# Kenji's recorder on a box by the door: the message he left for Sora
	var kb := standing(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "KenjiBox", Vector3(-14.2, 0, -28.4), 0.5, 10.0, -1)
	tp_recorder(p, "KenjiRecorder", Vector3(-14.2, aabb_of(kb).end.y, -28.4), -20.0, "kenji")
	# the fire door's plate on the corridor side
	tp_sign(p, "Plate_b1_c", Vector3(-11.0, 1.75, -26 - T * 0.5), 180.0, Vector2(0.26, 0.1), &"tape_plate_b1", "plate")
	_marker(cps, "Records", Vector3(16.5, 0, -24.0), 180.0)
	_marker(markers, "Shot_Back", Vector3(-12.0, 0, -27.5), -90.0)


## Lockers to hide in (JHHideSpot): along corridor A and B and the back corridor.
func _lockers() -> void:
	var p := node3d(props, "Lockers")
	var spots := [[Vector3(-9.0, 0, -T * 0.5), Vector3(0, 0, -1)], [Vector3(9.5, 0, -T * 0.5), Vector3(0, 0, -1)],
		[Vector3(18 - T * 0.5, 0, -15.5), Vector3(-1, 0, 0)], [Vector3(3.0, 0, -29 + T * 0.5), Vector3(0, 0, 1)]]
	for i in spots.size():
		tp_hide_locker(p, "HideLocker%d" % i, spots[i][0], spots[i][1])


## One locker to hide in (JHHideSpot) standing with its back to the wall at `at`, facing `nrm`.
func tp_hide_locker(p: Node3D, nm: String, at: Vector3, nrm: Vector3) -> Node3D:
	var hs := node3d(p, nm)
	var lk := against(hs, SF + "metal_locker/scene.gltf", "Locker", at, nrm, 1.9, 1)
	var b := aabb_of(lk)
	# the player looks along its -Z: turned this way it faces out of the locker's door
	var yaw := rad_to_deg(atan2(nrm.x, nrm.z)) + 180.0
	# inside: in the locker, looking out through its door; out: just in front of it
	var inside := b.get_center()
	inside.y = at.y + 0.05
	_marker(hs, "Inside", inside, yaw)
	_marker(hs, "Out", inside + nrm * 0.9, yaw)
	var u := use_body(hs, "Use", b.get_center() + nrm * 0.05, b.size + Vector3(0.06, 0, 0.06))
	interact(u, "Hide", {"prompt_key": &"prompt_hide_locker"})
	scripted(hs, "res://addons/jhorror_core/interaction/hide_spot.gd", {"enter_sound": load(CREEPY + "closing wood door.wav"),
		"exit_sound": load(CREEPY + "open door.wav")})
	# the locker's own collision would trap the player inside: keep only its use box
	var col := hs.get_node_or_null("Locker_Body")
	if col != null:
		col.free()
	return hs


func _film(p: Node3D, id: String, at: Vector3, label: StringName, flag: StringName, dist: float) -> Node3D:
	var f := Node3D.new()
	f.position = at
	return add(p, scripted(f, "res://addons/jhorror_core/player/film_target.gd", {"id": StringName(id), "label_key": label, "set_flag": flag,
		"max_distance": dist, "hold_seconds": 2.2, "done_sound": sfx(KN + "interface_sounds/Audio/confirmation_002.ogg")}), "Film_" + id) as Node3D


func _battery(p: Node3D, nm: String, at: Vector3) -> void:
	var g := gate(p, nm, [], ["tape_" + nm.to_lower()])
	fit(g, "res://game/assets/polypizza/aa_batteries/aa_batteries.glb", "Model", at, 0.09, 30.0, -1)
	var u := use_body(it_root, nm + "Use", at + Vector3(0, 0.05, 0), Vector3(0.3, 0.2, 0.3))
	interact(u, "Take", {"prompt_key": &"prompt_take_battery", "forbid_flags": PackedStringArray(["tape_" + nm.to_lower()]),
		"set_flags": PackedStringArray(["tape_" + nm.to_lower()]), "emit_event": &"tape_battery", "use_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg")})


# ------------------------------------------------------------------------------------------------ lore

## A tp_lore page pinned to a wall (paper with its Japanese title on it); reading it opens lore entry tape_<id>.
func tp_wall_lore(p: Node3D, id: String, at: Vector3, yaw: float, size: Vector2, tilt: float) -> void:
	note(p, "Note_lore_" + id, at, yaw, size, StringName("tape_paper_" + id), 64, tilt)
	var nrm := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)) * Vector3(0, 0, 1)
	tp_lore_use(at + nrm * 0.06, Vector3(size.x + 0.1, size.y + 0.1, size.x + 0.1), id, false)


## The use box that opens lore entry tape_<id> (a page, or a recording on a cassette player).
func tp_lore_use(at: Vector3, size: Vector3, id: String, recording: bool, prompt: StringName = &"", flags: PackedStringArray = PackedStringArray()) -> void:
	var u := use_body(it_root, "Lore_" + id, at, size)
	var key := prompt if prompt != &"" else (&"tape_prompt_play" if recording else &"prompt_read")
	interact(u, "Read", {"prompt_key": key, "emit_event": StringName("lore:tape_" + id), "set_flags": flags,
		"use_sound": sfx(KN + ("interface_sounds/Audio/switch_006.ogg" if recording else "rpg_audio/Audio/bookFlip2.ogg"))})
	var e := {"title": StringName("tape_lore_%s_t" % id), "body": StringName("tape_lore_%s_b" % id), "recording": recording}
	tp_lore["tape_" + id] = e


## A cassette player lying at `at` with a recording on it (lore entry tape_<id>).
func tp_recorder(p: Node3D, nm: String, at: Vector3, yaw: float, id: String) -> void:
	fit(p, PH + "portable_cassette_player/portable_cassette_player.gltf", nm, at, 0.17, yaw, -1)
	tp_lore_use(at + Vector3(0, 0.06, 0), Vector3(0.35, 0.2, 0.35), id, true)


# ------------------------------------------------------------------------------------------------ the new wing

## A door leaf hung in a 1 m doorway centred on (cx, cz) whose wall runs along x (`along_x`) or z; its hinge is
## at the low end of the gap. Returns the hinge node: turn it to open (+yaw swings a door in an x wall towards
## -z). Solid while shut (its body turns with it). `kind` picks the finish (tp_door_skin).
func tp_swing_door(nm: String, cx: float, cz: float, along_x: bool, base: float = 0.0, kind: String = "fire") -> Node3D:
	var hinge := Vector3(cx - 0.45, base, cz) if along_x else Vector3(cx, base, cz - 0.45)
	return tp_leaf(nm, hinge, Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1), 0.92, 2.12 if base >= 0.0 else 2.08, kind)


## Corridor D and the six rooms off it.
func tp_tape_central() -> void:
	# corridor D: north side (stairwell door, prayer room, office), south side (store room, day room, treatment)
	for seg: Array in [[-15, -11.0], [-10.0, -3.6], [-2.4, 3.4], [4.6, 7]]:
		hwall("CorrDN_%d" % int(seg[0] * 10), seg[0], -20, seg[1], -20)
	for seg: Array in [[-15, -11.6], [-10.4, -5.6], [-4.4, 3.4], [4.6, 7]]:
		hwall("CorrDS_%d" % int(seg[0] * 10), seg[0], -18, seg[1], -18)
	hwall("WestWall", -15, -26, -15, -11)
	hwall("OfficeW", 1, -26, 1, -20)
	hwall("ChapelW", -7, -26, -7, -20)
	hwall("SouthBack", -15, -11, 7, -11)
	hwall("TreatW1", 1, -18, 1, -15)
	hwall("TreatW2", 1, -14, 1, -11)
	hwall("DayW", -7, -18, -7, -11)
	# wooden floors in the office and the prayer room, linoleum in the day room (a hair over the tiles)
	var s := lvl.get_node("Shell") as Node3D
	slab(s, "OfficeFloor", Vector3(1.1, 0.0, -25.9), Vector3(6.9, 0.01, -20.1), hm["wood_floor"], false)
	slab(s, "ChapelFloor", Vector3(-6.9, 0.0, -25.9), Vector3(0.9, 0.01, -20.1), hm["wood_floor"], false)
	slab(s, "DayFloor", Vector3(-6.9, 0.0, -17.9), Vector3(0.9, 0.01, -11.1), hm["lino"], false)
	tp_collapse()
	tp_office()
	tp_chapel()
	tp_treatment()
	tp_day_room()
	tp_store_room()
	# the stairwell: its door from corridor D (locked: the director's key) and the fire door to corridor C
	var sw := node3d(props, "Stairwell")
	tp_sign(sw, "Plate_b1", Vector3(-11.6, 1.75, -20 + T * 0.5), 0.0, Vector2(0.26, 0.1), &"tape_plate_b1", "plate")
	var sd := tp_swing_door("StairDoor", -10.5, -20, true, 0.0, "fire")
	var su := use_body(it_root, "StairDoorUse", Vector3(-10.5, 1.05, -19.8), Vector3(0.95, 2.0, 0.25))
	interact(su, "Locked", {"prompt_key": &"tape_prompt_door", "forbid_flags": PackedStringArray(["tape_key"]), "thought_key": &"tape_thought_stair_locked",
		"use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	interact(su, "Unlock", {"prompt_key": &"tape_prompt_unlock", "require_flags": PackedStringArray(["tape_key"]), "forbid_flags": PackedStringArray(["tape_stairs_open"]),
		"set_flags": PackedStringArray(["tape_stairs_open"]), "emit_event": &"tape_stairs_open", "use_sound": load(CREEPY + "door key.wav")})
	var fd := tp_swing_door("FireDoor", -10.0, -26, true, 0.0, "fire")
	var fu := use_body(it_root, "FireDoorUse", Vector3(-10.0, 1.05, -25.75), Vector3(0.95, 2.0, 0.2))
	interact(fu, "Push", {"prompt_key": &"tape_prompt_push", "forbid_flags": PackedStringArray(["tape_firedoor_open"]),
		"set_flags": PackedStringArray(["tape_firedoor_open"]), "emit_event": &"tape_firedoor",
		"use_sound": load("res://game/assets/freesound/475312_fire_door_push_bar/fire_door_push_bar.ogg")})
	var fc := use_body(it_root, "FireDoorBack", Vector3(-10.0, 1.05, -26.25), Vector3(0.95, 2.0, 0.2))
	interact(fc, "NoHandle", {"prompt_key": &"tape_prompt_door", "forbid_flags": PackedStringArray(["tape_firedoor_open"]), "thought_key": &"tape_thought_no_handle"})
	level_cfg["stair_door_path"] = NodePath("Doors/" + sd.name)
	level_cfg["fire_door_path"] = NodePath("Doors/" + fd.name)
	_marker(cps, "Stairwell", Vector3(-9.0, 0, -22.5), 90.0)
	_marker(markers, "Shot_Stairwell", Vector3(-8.0, 0, -21.0), 120.0)
	_marker(markers, "Shot_CorrD", Vector3(12.0, 0, -19.0), 90.0)


## Corridor D has come down at x -1..1: ceiling panels on the floor, a light hanging by its wires; the way
## round is through the treatment room and the day room.
func tp_collapse() -> void:
	var p := node3d(props, "Collapse")
	box_body(p, "Block", Vector3(0, H * 0.5, -19.0), Vector3(2.0, H, 2.0), L_WALL)
	tp_tilted(p, "Panel0", Vector3(-0.3, 0.55, -19.2), Vector3(2.1, 0.07, 1.1), Vector3(0, 12, 31), hm["debris"])
	tp_tilted(p, "Panel1", Vector3(0.45, 0.85, -18.7), Vector3(1.8, 0.07, 1.0), Vector3(-14, -20, -38), hm["debris"])
	tp_tilted(p, "Panel2", Vector3(0.0, 0.2, -19.5), Vector3(1.6, 0.07, 1.2), Vector3(6, 40, 8), hm["debris"])
	tp_tilted(p, "Beam", Vector3(0.1, 1.5, -19.0), Vector3(2.3, 0.18, 0.22), Vector3(0, 70, 34), hm["trim"])
	fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box0", Vector3(-0.85, 0, -18.45), 0.45, 25.0)
	fit(p, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "Chair", Vector3(0.8, 0, -19.6), 0.8, 60.0, 1, null, "", Vector3(70, 0, 20))
	fit(p, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "FallenTube", Vector3(-0.5, 1.15, -19.1), 1.2, 75.0, -1, null, "", Vector3(0, 0, 38))


## A plain box of the room shell turned in space (fallen ceiling panels).
func tp_tilted(p: Node3D, nm: String, at: Vector3, size: Vector3, rot: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	mi.rotation_degrees = rot
	add(p, mi, nm)


## The director's office (x 1..7, z -26..-20): his desk, the lamp still on, the long-case clock with the B1 key.
func tp_office() -> void:
	var p := node3d(props, "Office")
	var desk := standing(p, PH + "painted_wooden_table/painted_wooden_table.gltf", "Desk", Vector3(5.7, 0.01, -23.2), 1.8, 90.0, -1)
	var top := aabb_of(desk).end.y
	standing(p, PH + "painted_wooden_chair_01/painted_wooden_chair_01.gltf", "Chair", Vector3(6.5, 0.01, -23.0), 0.95, -90.0, 1)
	fit(p, PH + "desk_lamp_arm_01/desk_lamp_arm_01.gltf", "Lamp", Vector3(5.6, top, -22.5), 0.5, 200.0, 1)
	tp_flat_paper(p, "Letter", Vector3(5.5, top, -23.5), 80.0, Vector2(0.21, 0.28), &"tape_lore_director_b")
	fit(p, PH + "vintage_stapler/vintage_stapler.gltf", "Stapler", Vector3(5.8, top, -24.1), 0.16, 30.0)
	tp_lore_use(Vector3(5.5, top + 0.05, -23.5), Vector3(0.4, 0.15, 0.4), "director", false)
	against(p, PH + "vintage_grandfather_clock_01/vintage_grandfather_clock_01.gltf", "Clock", Vector3(1 + T * 0.5, 0.01, -24.6), Vector3(1, 0, 0), 2.1, 1)
	var cu := use_body(it_root, "ClockUse", Vector3(1.45, 1.1, -24.6), Vector3(0.5, 1.4, 0.7))
	interact(cu, "Look", {"prompt_key": &"tape_prompt_clock", "forbid_flags": PackedStringArray(["tape_filmed_writing"]), "thought_key": &"tape_thought_clock"})
	interact(cu, "Open", {"prompt_key": &"tape_prompt_clock_open", "require_flags": PackedStringArray(["tape_filmed_writing"]), "forbid_flags": PackedStringArray(["tape_key"]),
		"set_flags": PackedStringArray(["tape_key"]), "emit_event": &"tape_key", "use_sound": sfx(KN + "rpg_audio/Audio/metalClick.ogg")})
	against(p, PH + "vintage_cabinet_01/vintage_cabinet_01.gltf", "Cabinet", Vector3(1 + T * 0.5, 0.01, -21.3), Vector3(1, 0, 0), 1.1, 1)
	against(p, PH + "wooden_bookshelf_worn/wooden_bookshelf_worn.gltf", "Books", Vector3(6.0, 0.01, -26 + T * 0.5), Vector3(0, 0, 1), 1.9, 1)
	_battery(p, "Battery2", Vector3(1.55, 1.12, -21.3))
	_marker(cps, "Office", Vector3(4.0, 0, -22.0), 0.0)
	_marker(markers, "Shot_Office", Vector3(3.0, 0, -21.0), -150.0)


## The prayer room (x -7..1): rows of chairs, an altar table with candles someone has lit; the west wall is
## covered in writing that only the camcorder sees (the fourth shot, in night vision).
func tp_chapel() -> void:
	var p := node3d(props, "Chapel")
	var altar := standing(p, PH + "painted_wooden_table/painted_wooden_table.gltf", "Altar", Vector3(-3.0, 0.01, -25.3), 1.9, 0.0, -1)
	var top := aabb_of(altar).end.y
	fit(p, PH + "wooden_candlestick/wooden_candlestick.gltf", "CandleL", Vector3(-3.7, top, -25.3), 0.3, 0.0, 1)
	fit(p, PH + "wooden_candlestick/wooden_candlestick.gltf", "CandleR", Vector3(-2.3, top, -25.3), 0.3, 40.0, 1)
	fit(p, PH + "ceramic_vase_01/ceramic_vase_01.gltf", "Vase", Vector3(-3.0, top, -25.45), 0.3, 0.0, 1)
	fit(p, PH + "vintage_oil_lamp/vintage_oil_lamp.gltf", "OilLamp", Vector3(-3.6, top, -25.05), 0.28, 20.0, 1)
	standing(p, PH + "chinese_screen_panels/chinese_screen_panels.gltf", "ScreenL", Vector3(-6.2, 0.01, -25.2), 1.6, 40.0, 1)
	standing(p, PH + "wooden_lantern_01/wooden_lantern_01.gltf", "Lantern", Vector3(0.3, 0.01, -25.4), 0.6, 0.0, 1)
	for row in 2:
		for i in 4:
			var x: float = [-5.4, -4.5, -1.5, -0.6][i]
			standing(p, PH + "painted_wooden_chair_01/painted_wooden_chair_01.gltf", "Chair%d_%d" % [row, i], Vector3(x, 0.01, -23.4 + row * 1.3), 0.9, (row * 2 - 1) * (i * 3.0), 1)
	tp_wall_lore(p, "prayer", Vector3(-1.2, 1.4, -26 + T * 0.5), 0.0, Vector2(0.18, 0.26), 3.0)
	# the shot: the writing on the west wall (on tape only), filmed in night vision
	var f := _film(p, "writing", Vector3(-7 + T * 0.5 + 0.05, 1.5, -23.0), &"tape_film_writing", &"tape_filmed_writing", 7.0)
	setp(f, "needs_night_vision", true)
	setp(f, "aim_degrees", 14.0)
	setp(f, "require_flags", PackedStringArray(["tape_played_back"]))
	_marker(markers, "Shot_Chapel", Vector3(-3.0, 0, -20.6), 0.0)
	_marker(markers, "Shot_ChapelWall", Vector3(-3.5, 0, -23.0), 90.0)


## The treatment room (x 1..7, z -18..-11): an examination bed behind a folding screen, Kagami's rounds sheet.
func tp_treatment() -> void:
	var p := node3d(props, "Treatment")
	tp_bed(p, "Bed", Vector3(5.4, 0, -12.45), Vector3(1, 0, 0), "sheet")
	standing(p, PH + "chinese_screen_panels/chinese_screen_panels.gltf", "Screen", Vector3(3.6, 0, -12.9), 1.6, 70.0, 1)
	# the doctors' glass cabinet against the east wall (its front is the model's +X)
	tp_far(against(p, TP_KIT, "Cabinet", Vector3(7 - T * 0.5, 0, -16.6), Vector3(-1, 0, 0), 1.63, 1, tp_kit_parts("cabinet"), true, -90.0), TP_FAR)
	standing(p, PH + "metal_stool_02/metal_stool_02.gltf", "Stool", Vector3(4.5, 0, -14.4), 0.55, 20.0, 1)
	var ct := tp_cart(p, "Cart", Vector3(6.2, 0, -14.6), 85.0)
	fit(p, PH + "medical_box/medical_box.gltf", "MedBox", Vector3(6.2, ct, -14.75), 0.32, 15.0)
	tp_wall_lore(p, "rounds", Vector3(7 - T * 0.5, 1.45, -13.2), -90.0, Vector2(0.24, 0.32), -4.0)
	_marker(markers, "Shot_Treatment", Vector3(4.0, 0, -17.2), 180.0)


## The day room (x -7..1): a table and chairs, a television that comes on by itself.
func tp_day_room() -> void:
	var p := node3d(props, "DayRoom")
	standing(p, PH + "painted_wooden_table/painted_wooden_table.gltf", "Table", Vector3(-3.2, 0.01, -14.3), 1.8, 0.0, -1)
	var chairs := [[-4.2, -15.2, 10.0], [-2.3, -15.3, -15.0], [-4.0, -13.3, 175.0], [-2.1, -13.2, 200.0]]
	for i in chairs.size():
		standing(p, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "Chair%d" % i, Vector3(chairs[i][0], 0.01, chairs[i][1]), 0.8, chairs[i][2], 1)
	var st := against(p, PH + "side_table_01/side_table_01.gltf", "TVTable", Vector3(-7 + T * 0.5, 0.01, -12.6), Vector3(1, 0, 0), 0.6, 1)
	fit(p, PH + "television_02/television_02.gltf", "TV", Vector3(-6.62, aabb_of(st).end.y, -12.6), 0.42, 90.0, 1)
	standing(p, PH + "potted_plant_02/potted_plant_02.gltf", "Plant", Vector3(0.3, 0.01, -11.7), 1.0, 30.0, 1)
	standing(p, PH + "wheelchair_01/wheelchair_01.gltf", "Wheelchair", Vector3(-6.0, 0.01, -16.8), 0.95, 120.0, 1)
	standing(p, PH + "SchoolChair_01/SchoolChair_01.gltf", "SchoolChair", Vector3(-0.4, 0.01, -16.9), 0.85, -30.0, 1)
	_marker(markers, "Shot_DayRoom", Vector3(0.2, 0, -14.5), 90.0)


## The store room (x -15..-7): shelves, boxes, a locker to hide in, a battery.
func tp_store_room() -> void:
	var p := node3d(props, "Store")
	against(p, PH + "steel_frame_shelves_01/steel_frame_shelves_01.gltf", "Shelf0", Vector3(-12.6, 0, -11 - T * 0.5), Vector3(0, 0, -1), 1.9, 1)
	against(p, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "Shelf1", Vector3(-15 + T * 0.5, 0, -15.0), Vector3(1, 0, 0), 1.8, 1)
	for i in 4:
		fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % i, Vector3(-9.0 + (i % 2) * 0.5, 0, -12.0 - (i / 2) * 0.55), 0.45, 20.0 * i)
	standing(p, PH + "plastic_crate_02/plastic_crate_02.gltf", "Crate", Vector3(-8.0, 0, -16.8), 0.5, 15.0, 1)
	standing(p, PH + "WetFloorSign_01/WetFloorSign_01.gltf", "Sign", Vector3(-13.8, 0, -17.2), 0.6, 60.0, 1)
	tp_hide_locker(p, "HideLocker4", Vector3(-7 - T * 0.5, 0, -14.0), Vector3(-1, 0, 0))
	_battery(p, "Battery3", Vector3(-12.6, 0.98, -11.45))
	_marker(markers, "Shot_Store", Vector3(-11.0, 0, -17.4), 160.0)


## The stairs down to B1 along the stairwell's west wall: 15 steps north from the landing to the basement.
func tp_tape_stairs() -> void:
	var s := lvl.get_node("Shell") as Node3D
	var x0 := -14.9
	var x1 := -12.9
	var zt := -21.0
	var steps := 16
	var run := 0.3
	var rise := -TP_BY / steps
	var edge := flat2("m_h_step_edge", Color(0.45, 0.38, 0.16), 0.8)
	for i in steps - 1:
		var z_s := zt - i * run
		var sy := -rise * (i + 1)
		slab(s, "Step%02d" % i, Vector3(x0, TP_BY, z_s - run), Vector3(x1, sy, z_s), hm["base_floor"], false)
		slab(s, "Nosing%02d" % i, Vector3(x0 + 0.05, sy - 0.04, z_s - 0.04), Vector3(x1 - 0.05, sy + 0.008, z_s + 0.012), edge, false)
	# one smooth slope under the steps to walk on
	var top := Vector3((x0 + x1) * 0.5, 0.0, zt)
	var bottom := Vector3((x0 + x1) * 0.5, TP_BY, zt - run * steps)
	var rb := StaticBody3D.new()
	rb.collision_layer = L_WALL
	rb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(x1 - x0, 0.1, top.distance_to(bottom))
	cs.shape = bs
	cs.name = "Shape"
	rb.add_child(cs)
	rb.position = (top + bottom) * 0.5 + Vector3(0, -0.05, 0)
	rb.look_at_from_position(rb.position, top + Vector3(0, -0.05, 0), Vector3.UP)
	add(s, rb, "StairRamp")
	# the shaft: its west face below the floor, the parapet on the east side, the header where it meets B1
	slab(s, "ShaftW", Vector3(-15.1, TP_BY, -25.9), Vector3(-14.9, 0.0, -21.0), hm["stair"])
	slab(s, "Parapet", Vector3(-12.9, TP_BY, -25.9), Vector3(-12.7, 1.0, -21.0), hm["stair"])
	slab(s, "ParapetCap", Vector3(-12.94, 1.0, -25.9), Vector3(-12.66, 1.05, -21.0), hm["trim"], false)
	slab(s, "ShaftHead", Vector3(-14.9, TP_BY + TP_BH, -26.0), Vector3(-12.9, 0.0, -25.9), hm["stair"])


## B1 (y -3.2): the corridor from the stairs' foot to the lift; the morgue, the boiler room and the operating
## theatre north of it.
func tp_tape_basement() -> void:
	var s := lvl.get_node("Shell") as Node3D
	slab(s, "BFloor", Vector3(-15.2, TP_BY - 0.1, -38.2), Vector3(9.2, TP_BY, -25.4), hm["base_floor"])
	slab(s, "BCeiling", Vector3(-15.2, TP_BY + TP_BH, -38.2), Vector3(9.2, TP_BY + TP_BH + 0.15, -25.9), hm["base_ceiling"], false)
	tp_bwall("BW", -15, -38, -15, -25.9, hm["stair"])
	tp_bwall("BFootE", -12.8, -29, -12.8, -25.9, hm["stair"])
	tp_bwall("BCorrS", -12.8, -29, 9, -29)
	tp_bwall("BCorrN1", -15, -31.4, -9.6, -31.4)
	tp_bwall("BCorrN2", -8.4, -31.4, -1.6, -31.4)
	tp_bwall("BCorrN3", -0.4, -31.4, 3.1, -31.4)
	tp_bwall("BCorrN4", 4.1, -31.4, 9, -31.4)
	tp_bwall("BE", 9, -38, 9, -29)
	tp_bwall("BBackM", -15, -38, -4, -38, hm["morgue"])
	tp_bwall("BBackB", -4, -38, 2, -38)
	tp_bwall("BBackT", 2, -38, 9, -38, hm["theatre"])
	tp_bwall("BDiv1", -4, -38, -4, -31.4, hm["morgue"])
	tp_bwall("BDiv2", 2, -38, 2, -31.4, hm["theatre"])
	# the service lift at the corridor's east end: two steel tp_doors in a frame
	slab(s, "LiftDoorL", Vector3(8.855, TP_BY, -30.95), Vector3(8.885, TP_BY + 2.1, -30.21), hm["lift"], false)
	slab(s, "LiftDoorR", Vector3(8.855, TP_BY, -30.19), Vector3(8.885, TP_BY + 2.1, -29.45), hm["lift"], false)
	slab(s, "LiftJambA", Vector3(8.82, TP_BY, -31.03), Vector3(8.9, TP_BY + 2.18, -30.95), hm["trim"], false)
	slab(s, "LiftJambB", Vector3(8.82, TP_BY, -29.45), Vector3(8.9, TP_BY + 2.18, -29.37), hm["trim"], false)
	slab(s, "LiftHead", Vector3(8.82, TP_BY + 2.1, -30.95), Vector3(8.9, TP_BY + 2.18, -29.45), hm["trim"], false)
	var p := node3d(props, "Basement")
	tp_morgue(p)
	tp_boiler(p)
	tp_theatre(p)
	tp_hide_locker(p, "HideLocker5", Vector3(-6.5, TP_BY, -29 - T * 0.5), Vector3(0, 0, -1))
	tp_hide_locker(p, "HideLocker6", Vector3(1.0, TP_BY, -29 - T * 0.5), Vector3(0, 0, -1))
	standing(p, PH + "wheelchair_01/wheelchair_01.gltf", "Wheelchair", Vector3(-11.0, TP_BY, -29.8), 0.95, 80.0, 1)
	standing(p, PH + "industrial_storage_cart/industrial_storage_cart.gltf", "Cart", Vector3(6.4, TP_BY, -29.75), 1.0, 0.0, 1)
	_marker(cps, "Basement", Vector3(-13.9, TP_BY, -28.6), 180.0)
	_marker(markers, "Shot_BStairs", Vector3(-13.9, TP_BY, -29.8), 0.0)
	_marker(markers, "Shot_BCorr", Vector3(-12.0, TP_BY, -30.2), -90.0)
	_marker(markers, "Shot_BLift", Vector3(0.0, TP_BY, -30.2), -90.0)


## The morgue (x -15..-4): steel trolleys, the cold lockers (one of them knocks), the register on the desk,
## Kagami's tape, Kenji's torch on the floor, still on.
func tp_morgue(b: Node3D) -> void:
	var p := node3d(b, "Morgue")
	for i in 4:
		against(p, SF + "metal_locker/scene.gltf", "ColdLocker%d" % i, Vector3(-8.6 + i * 0.52, TP_BY, -38 + T * 0.5), Vector3(0, 0, 1), 1.9, 1)
		# they stop him but not his hand: E reaches the open and climb boxes on their doors
		(p.get_node("ColdLocker%d_Body" % i) as StaticBody3D).collision_layer = 2
	var u := use_body(it_root, "ColdLockerUse", Vector3(-7.04, TP_BY + 1.0, -37.5), Vector3(0.5, 1.9, 0.3))
	interact(u, "Open", {"prompt_key": &"tape_prompt_open", "require_flags": PackedStringArray(["tape_knocking"]), "clear_flags": PackedStringArray(["tape_knocking"]),
		"emit_event": &"tape_locker_open", "use_sound": load(CREEPY + "open door.wav")})
	# the locker the tape's arrow points at: its bottom opens into the room behind the wall
	var cu := use_body(it_root, "ClimbLockerUse", Vector3(-8.6, TP_BY + 0.5, -37.5), Vector3(0.5, 1.0, 0.3))
	interact(cu, "Climb", {"prompt_key": &"tape_prompt_climb", "require_flags": PackedStringArray(["tape_saw_arrow"]), "emit_event": &"tape_kept_enter",
		"use_sound": load(CREEPY + "open door.wav")})
	interact(cu, "ClimbBack", {"prompt_key": &"tape_prompt_climb", "require_flags": PackedStringArray(["tape_going_back"]), "forbid_flags": PackedStringArray(["tape_saw_arrow"]),
		"emit_event": &"tape_kept_enter", "use_sound": load(CREEPY + "open door.wav")})
	var desk := standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "Desk", Vector3(-5.3, TP_BY, -33.0), 0.76, -90.0, 1)
	var top := aabb_of(desk).end.y
	fit(p, PH + "binder_notebook/binder_notebook.gltf", "Register", Vector3(-5.2, top, -33.4), 0.3, 100.0)
	tp_lore_use(Vector3(-5.2, top + 0.05, -33.4), Vector3(0.4, 0.15, 0.4), "register", false)
	tp_recorder(p, "KagamiRecorder", Vector3(-5.35, top, -32.5), 160.0, "kagami")
	fit(p, PH + "desk_lamp_arm_01/desk_lamp_arm_01.gltf", "Lamp", Vector3(-5.1, top, -33.9), 0.5, 120.0, 1)
	against(p, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "Shelf", Vector3(-15 + T * 0.5, TP_BY, -33.5), Vector3(1, 0, 0), 1.8, 1)
	fit(p, PH + "small_plastic_torch/small_plastic_torch.gltf", "KenjiTorch", Vector3(-8.0, TP_BY, -34.6), 0.2, 160.0, -1, null, "", Vector3(0, 0, 90))
	_battery(p, "Battery4", Vector3(-14.55, TP_BY + 0.98, -33.5))
	_marker(markers, "Shot_Morgue", Vector3(-9.0, TP_BY, -32.0), 160.0)


## The boiler room (x -4..2): pipes, drums, the fuse board that brings the power (and the lift) back.
func tp_boiler(b: Node3D) -> void:
	var p := node3d(b, "Boiler")
	against(p, PH + "power_box_01/power_box_01.gltf", "FuseBoard", Vector3(2 - T * 0.5, TP_BY + 1.15, -34.6), Vector3(-1, 0, 0), 0.55, 1)
	var u := use_body(it_root, "FuseUse", Vector3(1.6, TP_BY + 1.4, -34.6), Vector3(0.45, 0.6, 0.6))
	interact(u, "Power", {"prompt_key": &"tape_prompt_power", "forbid_flags": PackedStringArray(["tape_power"]), "mode": 1, "hold_time": 2.5,
		"set_flags": PackedStringArray(["tape_power"]), "emit_event": &"tape_power", "hold_loop_sound": sfx(KN + "rpg_audio/Audio/metalPot1.ogg"),
		"use_sound": sfx(KN + "impact_sounds/Audio/impactMetal_heavy_000.ogg")})
	for i in 2:
		standing(p, PH + "barrel_03/barrel_03.gltf", "Drum%d" % i, Vector3(-3.3 + i * 0.75, TP_BY, -37.3), 0.95, 30.0 * i, 1)
	against(p, PH + "utility_box_01/utility_box_01.gltf", "Utility", Vector3(-1.0, TP_BY + 0.8, -38 + T * 0.5), Vector3(0, 0, 1), 0.7, 1)
	against(p, PH + "steel_frame_shelves_01/steel_frame_shelves_01.gltf", "Shelf", Vector3(-4 + T * 0.5, TP_BY, -34.0), Vector3(1, 0, 0), 1.9, 1)
	_marker(markers, "Shot_Boiler", Vector3(-1.0, TP_BY, -32.2), 180.0)


## The operating theatre (x 2..9): its door is held by an electric lock; the table under a caged lamp, Room 4's
## chair set beside it, Kenji's bag on the floor, and in the corner, only on tape, Kenji.
func tp_theatre(b: Node3D) -> void:
	var p := node3d(b, "Theatre")
	# the operating table (its lamp hangs from the ceiling: tp_tape_assets)
	tp_stand(p, TP_OPTABLE, "Table", Vector3(5.8, TP_BY, -35.2), 2.0, 90.0, 0, TP_OP_TABLE_PART)
	standing(p, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "Chair", Vector3(5.6, TP_BY, -33.4), 0.8, 180.0, 1)
	var ct := tp_cart(p, "Cart", Vector3(8.3, TP_BY, -34.0), 90.0)
	fit(p, PH + "chemistry_set/chemistry_set.gltf", "Bottles", Vector3(8.3, ct, -33.9), 0.4, 80.0)
	against(p, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "Shelf", Vector3(4.0, TP_BY, -38 + T * 0.5), Vector3(0, 0, 1), 1.8, 1)
	fit(p, PH + "medical_tape/medical_tape.gltf", "Tape", Vector3(6.6, TP_BY, -33.9), 0.12, 70.0)
	tp_hide_locker(p, "HideLocker7", Vector3(2 + T * 0.5, TP_BY, -36.6), Vector3(1, 0, 0))
	# Kenji's bag with the bolt cutters
	var g := gate(p, "KenjiBag", [], ["tape_bag"])
	fit(g, PP + "backpack/backpack.glb", "Model", Vector3(4.6, TP_BY, -35.6), 0.5, 120.0, -1)
	var u := use_body(it_root, "BagUse", Vector3(4.6, TP_BY + 0.25, -35.6), Vector3(0.6, 0.5, 0.6))
	interact(u, "Take", {"prompt_key": &"tape_prompt_bag", "forbid_flags": PackedStringArray(["tape_bag"]), "set_flags": PackedStringArray(["tape_bag"]),
		"emit_event": &"tape_bag", "use_sound": sfx(KN + "rpg_audio/Audio/cloth2.ogg")})
	# a shot nobody asked for: the corner (night vision)
	var f := _film(p, "corner", Vector3(8.2, TP_BY + 1.5, -37.3), &"tape_film_corner", &"tape_filmed_corner", 9.0)
	setp(f, "needs_night_vision", true)
	var td := tp_swing_door("TheatreDoor", 3.6, -31.4, true, TP_BY, "theatre")
	var tu := use_body(it_root, "TheatreDoorUse", Vector3(3.6, TP_BY + 1.05, -31.2), Vector3(0.95, 2.0, 0.25))
	interact(tu, "Locked", {"prompt_key": &"tape_prompt_door", "forbid_flags": PackedStringArray(["tape_power"]), "emit_event": &"tape_theatre_locked",
		"use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	level_cfg["theatre_door_path"] = NodePath("Doors/" + td.name)
	_marker(cps, "Theatre", Vector3(4.4, TP_BY, -33.0), 180.0)
	_marker(markers, "Shot_Theatre", Vector3(3.6, TP_BY, -32.0), -140.0)


## Lintels and frames over every doorway (old and new).
func tp_tape_doorways() -> void:
	for d: Array in [["LA1", -13, -3, -12, -3], ["LA2", -8, -3, -7, -3], ["LA3", 7, -3, 8, -3], ["LA4", 12, -3, 13, -3],
			["LNurse", -4, -3, 4, -3], ["LLobby", -2, 0, 2, 0], ["LWard", 15, -13, 15, -11.5], ["LRec", 15, -24, 15, -22.5],
			["LD", 15, -20, 15, -18], ["LStair", -11, -20, -10, -20], ["LChapel", -3.6, -20, -2.4, -20], ["LOffice", 3.4, -20, 4.6, -20],
			["LStore", -11.6, -18, -10.4, -18], ["LDay", -5.6, -18, -4.4, -18], ["LTreat", 3.4, -18, 4.6, -18], ["LDetour", 1, -15, 1, -14],
			["LFire", -10.5, -26, -9.5, -26], ["LOfficeC", 3.4, -26, 4.6, -26]]:
		tp_lintel(d[0], d[1], d[2], d[3], d[4])
	for d: Array in [["BLMorgue", -9.6, -31.4, -8.4, -31.4], ["BLBoiler", -1.6, -31.4, -0.4, -31.4], ["BLTheatre", 3.1, -31.4, 4.1, -31.4]]:
		tp_lintel(d[0], d[1], d[2], d[3], d[4], TP_BY, TP_BH, 2.15)


## Writing on the walls that only the camcorder's tape sees (render layer 16), in dried red.
func tp_tape_writings() -> void:
	var w := node3d(lvl, "TapeWritings")
	tp_scrawl(w, "Chapel", &"tape_scrawl_clock", Vector3(-7 + T * 0.5 + 0.012, 1.55, -23.0), 90.0, 150)
	tp_scrawl(w, "Chapel2", &"tape_scrawl_watch", Vector3(-7 + T * 0.5 + 0.012, 2.35, -24.6), 90.0, 90)
	tp_scrawl(w, "Chapel3", &"tape_scrawl_sleep", Vector3(-7 + T * 0.5 + 0.012, 0.75, -21.5), 90.0, 80)
	tp_scrawl(w, "CorrB", &"tape_scrawl_watch", Vector3(18 - T * 0.5 - 0.012, 1.6, -9.0), -90.0, 110)
	tp_scrawl(w, "Ward", &"tape_scrawl_rounds", Vector3(11.0, 1.9, -18 + T * 0.5 + 0.012), 0.0, 110)
	tp_scrawl(w, "Office", &"tape_scrawl_dontlook", Vector3(7 - T * 0.5 - 0.012, 1.6, -21.4), -90.0, 100)
	tp_scrawl(w, "CorrD", &"tape_scrawl_sleep", Vector3(-6.0, 1.5, -20 + T * 0.5 + 0.012), 0.0, 100)
	tp_scrawl(w, "Stairs", &"tape_scrawl_down", Vector3(-14.9 + 0.012, -1.0, -23.4), 90.0, 120)
	tp_scrawl(w, "Morgue", &"tape_scrawl_kenji", Vector3(-11.6, TP_BY + 1.5, -38 + T * 0.5 + 0.012), 0.0, 120)
	tp_scrawl(w, "Arrow", &"tape_scrawl_arrow", Vector3(-8.6, TP_BY + 2.22, -38 + T * 0.5 + 0.012), 0.0, 120)
	tp_scrawl(w, "Security", &"tape_scrawl_behind", Vector3(6 + T * 0.5 + 0.012, 1.7, 2.0), 90.0, 90)
	tp_scrawl(w, "Kept", &"tape_scrawl_kept", Vector3(-9.9 + 0.012, TP_BY + 1.7, -39.6), 90.0, 80)
	level_cfg["arrow_point"] = Vector3(-8.6, TP_BY + 2.15, -38 + T * 0.5 + 0.02)
	tp_scrawl(w, "Theatre", &"tape_scrawl_sleep", Vector3(9 - T * 0.5 - 0.012, TP_BY + 1.6, -35.5), -90.0, 110)


func tp_scrawl(p: Node3D, nm: String, key: StringName, at: Vector3, yaw: float, px: int) -> void:
	# (the places above are 12 mm off the wall: the writing goes back on to it)
	var nrm := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)) * Vector3(0, 0, 1)
	tp_blood_writing(p, nm, key, at - nrm * 0.012, yaw, px, 1 << 15, false)


## Sayo, the woman from Room 4 (user, 28 Dec: no pale woman in the dreams): the Kuntilanak ghost (Sketchfab,
## CC BY) - long black hair, a stained white gown like a patient's - given the 27 shared Mixamo clips
## (build/tmp/mx_combine_any.py). A "Pose" JHBonePose sits on top of her clip (Room 4's bed turns her head).
const TP_SAYO_RIG := "res://game/assets/sketchfab/kuntilanak_ghost/rigged/kuntilanak_mx.glb"
func tp_sayo(actor: Node3D, idle: StringName, layer: int = 1, height := 1.6) -> Node3D:
	var m := tp_mx_body(actor, TP_SAYO_RIG, height, Color(0.86, 0.88, 0.9))
	tp_layer(m, layer)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bp := scripted(SkeletonModifier3D.new(), "res://addons/jhorror_core/npc/bone_pose.gd", {"turns": {}})
	add(sk, bp, "Pose")
	setp(bp, "facing_node", bp.get_path_to(actor))
	add(actor, scripted(Node.new(), "res://addons/jhorror_core/npc/creature_animator.gd", {
		"idle_clip": idle, "walk_clip": &"Walking", "run_clip": &"Zombie Run", "jump_distance": 0.5, "walk_after_jump": 0.0}), "Animator")
	return m


## The figures the tp_scares show and hide.
func tp_tape_scare_props() -> void:
	# the woman from Room 4 (Sayo), peeking from Room 1's door
	var pk := node3d(tp_scares, "Peeker", Vector3(-12.32, 0, -3.45), 25.0)
	tp_sayo(pk, &"Sad Idle", 1)
	# the same woman at the far end of corridor D
	var ef := node3d(tp_scares, "EndFigure", Vector3(-14.3, 0, -19.0), 90.0)
	tp_sayo(ef, &"Standing Idle", 1)
	# and lying in Room 4's bed, only on tape
	# (flat along the bed, head at the headboard end, face turned towards the door; she breathes, and her face
	# turns towards the dreamer while unwatched: game/scripts/dream_tape_sleeper.gd)
	# (the rig's "Standing Idle" laid flat: on her back, arms by her sides, feet at TP_SAYO_AT, head towards -X)
	var ts := node3d(tp_scares, "TapeSayo", TP_SAYO_AT, 0.0)
	ts.basis = Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))
	tp_sayo(ts, &"Standing Idle", 1 << 15)
	scripted(ts, "res://game/scripts/dream_tape_sleeper.gd", {"head_key": "mixamorig_Head", "chest_key": "mixamorig_Spine2",
		"spine_key": "mixamorig_Spine", "breath_deg": 1.2})
	# at the end of the basement corridor when the lights come back
	var lf := node3d(tp_scares, "LiftFigure", Vector3(7.6, TP_BY, -30.2), -90.0)
	tp_sayo(lf, &"Standing Idle", 1)
	# Kenji, in the theatre's corner, facing the wall: only on tape
	var kj := node3d(tp_scares, "TapeKenji", Vector3(8.35, TP_BY, -37.45), 135.0 + 180.0)
	var km := kc_person(kj, "john_doe/john_doe.glb", "john_doe/paintSkin.png", 1.74, [], Color(0.55, 0.6, 0.58))
	for c: Node in km.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).layers = 1 << 15
	# the doctor who is standing behind you when you turn from the cold locker
	var ld := node3d(tp_scares, "LockerDoctor", Vector3(-7.0, TP_BY, -35.8), 0.0)
	# (the Custodian, The Wrapped, in its watchful idle; it is put there all at once, so no walk after the jump)
	_custodian_body(ld)
	setp(ld.get_node("Animator"), "walk_after_jump", 0.0)
	var ldl := omni2(ld, "FaceLight", Vector3(0, 2.25, 0.6), Color(0.75, 0.8, 0.9), 0.6, 2.4)
	ldl.shadow_enabled = false
	# the room behind the morgue: on tape, the thing behind the counter; at the very end, Kenji
	var kc := node3d(tp_scares, "KeptCustodian", Vector3(-7.5, TP_BY, -41.9), 0.0)
	_custodian_body(kc)
	tp_layer(kc, 1 << 15)
	var kf := omni2(kc, "FaceLight", Vector3(0, 2.2, 0.7), Color(0.7, 0.76, 0.9), 0.0, 1.8)
	kf.shadow_enabled = false
	var kk := node3d(tp_scares, "KeptKenji", Vector3(-9.35, TP_BY, -41.9), -135.0)
	kc_person(kk, "john_doe/john_doe.glb", "john_doe/paintSkin.png", 1.74, [], Color(0.55, 0.6, 0.58))
	# a wheelchair that rolls out of Room 3 by itself
	fit(tp_scares, PH + "wheelchair_01/wheelchair_01.gltf", "RollChair", Vector3(7.5, 0, -4.1), 0.95, 10.0, 1)


func _lights_env() -> void:
	var l := node3d(lvl, "Lights")
	# moonlight through the lobby's frosted entrance: cold and weak
	omni2(l, "MoonLobby", Vector3(0, 2.2, 7.5), Color(0.55, 0.65, 0.9), 0.5, 7.0, true)
	# the nurse station's last tube, failing
	var tube := fit(l, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "NurseTube", Vector3(0, H - 0.12, -5.6), 1.2, 90.0, -1)
	tube.position.y = H - aabb_of(tube).size.y - 0.01
	var nl := omni2(l, "NurseLight", Vector3(0, H - 0.35, -5.6), Color(0.85, 0.95, 0.9), 0.9, 5.5, true)
	scripted(nl, "res://addons/jhorror_core/visuals/flicker_light.gd", {"base_energy": 0.9})
	# a caged bulb burning in the ward, dirty red-brown
	fit(l, PH + "caged_hanging_light/caged_hanging_light.gltf", "WardBulb", Vector3(10.8, H - 0.6, -14.0), 0.6, 0.0, 1)
	omni2(l, "WardLight", Vector3(10.8, H - 0.7, -14.0), Color(1.0, 0.55, 0.35), 0.45, 6.0, true)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.34, 0.42)
	env.ambient_light_energy = 0.06
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.02, 0.025, 0.03)
	env.fog_density = 0.03
	we.environment = env
	add(lvl, we, "Env")


## Lights of the new wing and the basement.
func tp_tape_lights() -> void:
	var l := lvl.get_node("Lights") as Node3D
	# corridor D: one bulb near corridor B; a dying tube at the far west end
	fit(l, PH + "caged_hanging_light/caged_hanging_light.gltf", "CorrDBulb", Vector3(10.5, H - 0.6, -19.0), 0.6, 0.0, 1)
	omni2(l, "CorrDLight", Vector3(10.5, H - 0.7, -19.0), Color(0.9, 0.85, 0.7), 0.35, 5.0, true)
	var et := fit(l, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "CorrDEndTube", Vector3(-12.8, H - 0.12, -19.0), 1.2, 0.0, -1)
	et.position.y = H - aabb_of(et).size.y - 0.01
	var el := omni2(l, "CorrDEnd", Vector3(-12.8, H - 0.35, -19.0), Color(0.8, 0.92, 0.88), 0.55, 4.5, true)
	scripted(el, "res://addons/jhorror_core/visuals/flicker_light.gd", {"base_energy": 0.55, "blackout_chance": 0.1})
	# the director's desk lamp, still on
	omni2(l, "OfficeLamp", Vector3(5.55, 1.15, -22.6), Color(1.0, 0.78, 0.5), 0.45, 3.5, true)
	# the prayer room's candles
	for i in 2:
		var c := omni2(l, "Candle%d" % i, Vector3(-3.7 + i * 1.4, 1.35, -25.15), Color(1.0, 0.62, 0.3), 0.32, 3.2, i == 0)
		scripted(c, "res://addons/jhorror_core/visuals/flicker_light.gd", {"base_energy": 0.32, "gap_min": 0.2, "gap_max": 0.9, "blackout_chance": 0.0})
	# the day room television's glow (off until it comes on)
	omni2(l, "TVGlow", Vector3(-6.3, 1.0, -12.6), Color(0.6, 0.75, 1.0), 0.0, 3.0, true)
	# B1: dead until the power is back; a red lamp by the lift and Kenji's torch on the morgue floor
	omni2(l, "LiftRed", Vector3(8.4, TP_BY + 2.35, -30.2), Color(1.0, 0.15, 0.1), 0.35, 3.5)
	fit(l, PH + "lightbulb_01/lightbulb_01.gltf", "LiftBulb", Vector3(8.75, TP_BY + 2.32, -30.2), 0.1, 0.0, 1)
	var sp := SpotLight3D.new()
	sp.light_color = Color(1.0, 0.92, 0.75)
	sp.light_energy = 2.0
	sp.spot_range = 7.0
	sp.spot_angle = 22.0
	sp.shadow_enabled = true
	add(l, sp, "KenjiTorchLight")
	sp.look_at_from_position(Vector3(-8.0, TP_BY + 0.06, -34.6), Vector3(-7.04, TP_BY + 1.0, -37.6), Vector3.UP)
	var bl := node3d(l, "Below")
	for i in 4:
		var at := Vector3([-11.0, -4.5, 2.0, 7.0][i], TP_BY + TP_BH - 0.5, -30.2)
		fit(bl, PH + "caged_hanging_light/caged_hanging_light.gltf", "BBulb%d" % i, at, 0.5, 0.0, 1)
		omni2(bl, "BLight%d" % i, at + Vector3(0, -0.1, 0), Color(0.95, 0.8, 0.55), 0.0, 5.0, i % 2 == 0)
	omni2(bl, "OpLight", Vector3(5.8, TP_BY + TP_BH - 0.7, -35.2), Color(0.85, 0.95, 0.9), 0.0, 5.0, true)
	fit(bl, PH + "caged_hanging_light/caged_hanging_light.gltf", "MorgueBulb", Vector3(-9.5, TP_BY + TP_BH - 0.6, -35.0), 0.5, 0.0, 1)
	omni2(bl, "MorgueLight", Vector3(-9.5, TP_BY + TP_BH - 0.7, -35.0), Color(0.8, 0.95, 0.9), 0.0, 6.0)
	fit(bl, PH + "caged_hanging_light/caged_hanging_light.gltf", "BoilerBulb", Vector3(-1.0, TP_BY + TP_BH - 0.6, -35.0), 0.5, 0.0, 1)
	omni2(bl, "BoilerLight", Vector3(-1.0, TP_BY + TP_BH - 0.7, -35.0), Color(1.0, 0.6, 0.35), 0.0, 5.0)
	# the security office: one tube, failing; the monitor's glow while the tape plays
	var st := fit(l, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "SecTube", Vector3(8.8, H - 0.12, 3.0), 1.2, 90.0, -1)
	st.position.y = H - aabb_of(st).size.y - 0.01
	var sl := omni2(l, "SecLight", Vector3(8.8, H - 0.35, 3.0), Color(0.85, 0.95, 0.9), 0.5, 5.0, true)
	scripted(sl, "res://addons/jhorror_core/visuals/flicker_light.gd", {"base_energy": 0.5, "blackout_chance": 0.05})
	omni2(l, "SecTVGlow", Vector3(10.5, 1.2, 3.0), Color(0.6, 0.75, 1.0), 0.0, 3.5)
	# the room behind the morgue: a bare bulb on a pull chain, warm and low
	fit(l, PH + "pull_chain_light_socket/pull_chain_light_socket.gltf", "KeptBulb", Vector3(-7.5, TP_BY + TP_BH - 0.3, -40.2), 0.3, 0.0, 1)
	omni2(l, "KeptLight", Vector3(-7.5, TP_BY + TP_BH - 0.45, -40.2), Color(1.0, 0.72, 0.45), 0.4, 4.5, true)


func _sounds_h() -> void:
	var s := node3d(lvl, "Sounds")
	var amb := AudioStreamPlayer.new()
	amb.stream = load("res://game/assets/itch/threshold/AMB/AMB_03.wav")
	amb.volume_db = -14.0
	amb.autoplay = true
	amb.bus = &"SFX"
	add(s, amb, "Ambience")
	var drip := AudioStreamPlayer3D.new()
	drip.stream = load("res://game/assets/itch/threshold/ATM/ATM_02.wav")
	drip.volume_db = -8.0
	drip.unit_size = 5.0
	drip.autoplay = true
	drip.position = Vector3(10.8, 1.5, -14.0)
	add(s, drip, "WardDrone")
	# strip lights that still buzz, and a heart monitor still beeping in Room 4 (nobody in the bed you can see)
	for b: Array in [["BuzzLobby", Vector3(0.0, 2.6, 2.0)], ["BuzzCorrA", Vector3(-6.0, 2.6, -5.5)], ["BuzzCorrD", Vector3(-14.0, 2.6, -14.0)]]:
		var bz := AudioStreamPlayer3D.new()
		bz.stream = load("res://game/assets/freesound/125064_fluorescent_hum/hum_loop.ogg")
		bz.volume_db = -16.0
		bz.unit_size = 1.6
		bz.max_distance = 9.0
		bz.autoplay = true
		bz.position = b[1]
		bz.bus = &"SFX"
		add(s, bz, b[0])
	var hm := AudioStreamPlayer3D.new()
	hm.stream = load("res://game/assets/freesound/148897_heart_monitor/heart_monitor.ogg")
	hm.volume_db = -14.0
	hm.unit_size = 1.4
	hm.max_distance = 10.0
	hm.autoplay = true
	hm.position = Vector3(13.45, 1.26, -6.8)  # by Room 4's bed
	hm.bus = &"SFX"
	add(s, hm, "HeartMonitor")
	# patients crying in the empty rooms (they stop when someone comes in)
	for c: Array in [["CryRoom1", "VOC_03.wav", Vector3(-12.6, 1.0, -7.2), 0.72], ["CryRoom3", "VOC_04.wav", Vector3(7.6, 1.0, -7.0), 0.66],
			["CryTreat", "VOC_06.wav", Vector3(5.4, 1.0, -12.6), 0.78]]:
		var cp := AudioStreamPlayer3D.new()
		cp.stream = load(TP_VOC + String(c[1]))
		cp.volume_db = -9.0
		cp.unit_size = 2.2
		cp.max_distance = 16.0
		cp.pitch_scale = c[3]
		cp.position = c[2]
		cp.bus = &"SFX"
		add(s, cp, c[0])
	# the basement's own hum
	var bh := AudioStreamPlayer3D.new()
	bh.stream = load("res://game/assets/itch/threshold/ATM/ATM_04.wav")
	bh.volume_db = -10.0
	bh.unit_size = 6.0
	bh.max_distance = 22.0
	bh.autoplay = true
	bh.position = Vector3(-3.0, TP_BY + 1.5, -33.0)
	bh.bus = &"SFX"
	add(s, bh, "BasementDrone")


func _waypoints() -> void:
	var pts := {
		"A1": Vector3(-12.5, 0, -1.5), "A2": Vector3(-7.5, 0, -1.5), "A3": Vector3(0, 0, -1.5), "A4": Vector3(7.5, 0, -1.5),
		"A5": Vector3(12.5, 0, -1.5), "A6": Vector3(16.5, 0, -1.5),
		"R1": Vector3(-12.5, 0, -5.5), "R2": Vector3(-7.5, 0, -5.5), "R3": Vector3(7.5, 0, -5.5), "R4": Vector3(12.5, 0, -5.5),
		"N1": Vector3(0, 0, -6.0), "L1": Vector3(0, 0, 3.0), "L2": Vector3(-3.0, 0, 5.5), "L3": Vector3(3.0, 0, 6.5),
		"B1": Vector3(16.5, 0, -8.0), "B2": Vector3(16.5, 0, -12.25), "B3": Vector3(16.5, 0, -17.5), "B4": Vector3(16.5, 0, -23.25),
		"B5": Vector3(16.5, 0, -27.5), "BD": Vector3(16.5, 0, -19.0),
		"W1": Vector3(13.4, 0, -12.6), "W2": Vector3(10.8, 0, -14.0), "W3": Vector3(8.2, 0, -14.0),
		"D1": Vector3(13.4, 0, -23.25), "D2": Vector3(10.6, 0, -22.4),
		"C1": Vector3(10.0, 0, -27.5), "C2": Vector3(3.0, 0, -27.5), "C3": Vector3(-4.0, 0, -27.5),
		# the new wing
		"C25": Vector3(4.0, 0, -27.5), "C4": Vector3(-9.0, 0, -27.5), "C5": Vector3(-13.4, 0, -27.5),
		"O1": Vector3(4.0, 0, -23.0), "E1": Vector3(12.5, 0, -19.0), "E2": Vector3(8.0, 0, -19.0), "E3": Vector3(4.0, 0, -19.0),
		"T1": Vector3(4.0, 0, -15.5), "T2": Vector3(2.2, 0, -14.5), "Y1": Vector3(-0.2, 0, -14.5), "Y2": Vector3(-5.0, 0, -14.5),
		"E4": Vector3(-5.0, 0, -19.0), "E5": Vector3(-3.0, 0, -19.0), "P1": Vector3(-3.0, 0, -22.2), "E6": Vector3(-10.5, 0, -19.0),
		"E7": Vector3(-13.6, 0, -19.0), "S1": Vector3(-11.0, 0, -14.5),
		# the security office off the lobby
		"Q0": Vector3(4.8, 0, 4.5), "Q1": Vector3(8.6, 0, 4.6),
	}
	for k: String in pts:
		_marker(hunt_points, k, pts[k], 0.0)


## The doctor's rounds in B1 (he has no way onto the stairs: he comes and goes by the lift).
func tp_tape_waypoints_below() -> void:
	var pts := {
		"L0": Vector3(7.9, TP_BY, -30.2), "M1": Vector3(5.5, TP_BY, -30.2), "M2": Vector3(3.6, TP_BY, -30.2), "M3": Vector3(-1.0, TP_BY, -30.2),
		"M4": Vector3(-5.0, TP_BY, -30.2), "M5": Vector3(-9.0, TP_BY, -30.2), "M6": Vector3(-11.8, TP_BY, -30.2),
		"G1": Vector3(-9.0, TP_BY, -33.2), "G2": Vector3(-12.4, TP_BY, -33.6), "G3": Vector3(-7.0, TP_BY, -34.4),
		"K1": Vector3(-1.0, TP_BY, -33.2), "K2": Vector3(0.0, TP_BY, -35.6),
	}
	for k: String in pts:
		_marker(tp_below_points, k, pts[k], 0.0)


## The thing in the doctor's coat: too tall, its neck broken over, arms too long. It is not there until
## Room 4 has been filmed; then it walks the corridors (core JHNoiseHunter, JHWalkCycle).
func _doctor() -> Node3D:
	return tp_make_doctor("Doctor", Vector3(16.5, 0, -20.0), 180.0, hunt_points)


## The doctor's syringe (Codyanka, CC0): held in the right hand of his long stretched fingers.
const TP_SYRINGE := "res://game/assets/itch/codyanka_syringe/syringe.glb"
## His bone saw (British Bone Saw, JCarpenter_48, CC BY): in the left hand. The model is ~1 m long: shown at 0.5 m.
## (The old posed doctor in the tape's playback still holds it this way; the hunting doctor holds it with tp_mx_hold.)
const TP_BONESAW := "res://game/assets/sketchfab/british_bone_saw/scene.gltf"
const TP_SAW_SIZE := 0.5
## The two hunters (user, 28 Dec): the DOCTOR upstairs = Sophynity's "Doctor (Horror Hospital)", re-rigged by the
## user on Mixamo (with the 27 shared clips, build/tmp/mx_combine.py), 2.4 m tall with the bone saw in his right
## hand; the NURSE in B1 = Sebastian Kansik's "Nurse of Horror", Mixamo re-rig, normal size, the syringe.
const TP_DOCTOR_RIG := "res://game/assets/mixamo/doctor/doctor.glb"
const TP_DOCTOR_H := 2.4
const TP_NURSE_RIG := "res://game/assets/mixamo/nurse/nurse.glb"
const TP_NURSE_H := 1.69
## The saw in the doctor's fist: size (longest side), turn and offset in the hand bone's space.
const TP_DOC_SAW_SIZE := 0.62
const TP_DOC_SAW_ROT := Vector3(0, -90, -90)
const TP_DOC_SAW_OFF := Vector3(0.0, 0.07, 0.02)
## The syringe in the nurse's fist.
const TP_NURSE_SYR_SIZE := 0.2
const TP_NURSE_SYR_ROT := Vector3(90, 0, 0)
const TP_NURSE_SYR_OFF := Vector3(0.0, 0.08, 0.03)
## Turned so the blade runs on down the forearm (the hand bone's +Y), and moved so the grip sits in the fist.
const TP_SAW_ROT := Vector3(0, 90, -90)


## Something held in a hand (`side` "r" or "l"): it follows the hand bone (place and turn, not the bone's
## stretch), so his walk, his poses and his kill move it and it keeps its real size. By default the syringe's
## needle points down the fingers of the right hand.
func tp_hand_prop(actor: Node3D, sk: Skeleton3D, path: String, layer: int = 1, size: float = 1.5, off: float = 0.28,
		side: String = "r", rot: Vector3 = Vector3(90, 0, 0), nm: String = "Syringe", off3: Vector3 = Vector3.INF) -> void:
	var bone := ""
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).begins_with("hand_" + side):
			bone = sk.get_bone_name(i)
			break
	if bone == "":
		push_error("no %s hand on %s" % [side, actor.name])
		return
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	add(sk, att, "RightHand" if side == "r" else "LeftHand")
	var holder := node3d(actor, "HeldProp" if side == "r" else "HeldPropL")
	var prop := instance(holder, path, nm, Vector3(0.0, off, 0.0) if off3 == Vector3.INF else off3, 0.0, size)
	prop.rotation_degrees = rot
	if layer != 1:
		for c: Node in prop.find_children("*", "VisualInstance3D", true, false):
			(c as VisualInstance3D).layers = layer
	var rt := RemoteTransform3D.new()
	rt.update_scale = false
	add(att, rt, "Hold")
	rt.remote_path = rt.get_path_to(holder)


## The bone saw in the doctor's left hand.
func tp_hand_saw(actor: Node3D, sk: Skeleton3D, layer: int = 1) -> void:
	tp_hand_prop(actor, sk, TP_BONESAW, layer, TP_SAW_SIZE / 1.006, 0.0, "l", TP_SAW_ROT, "BoneSaw", Vector3.ZERO)
	var holder := actor.get_node("HeldPropL") as Node3D
	var saw := holder.get_node("BoneSaw") as Node3D
	var grip := saw.find_children("bonesaw_handle_*", "MeshInstance3D", true, false)
	if grip.is_empty():
		push_error("bone saw: no handle mesh")
		return
	# the grip: the lower part of the handle loop (in the saw model's own space, Y up), brought to the hand
	var mi := grip[0] as MeshInstance3D
	var gb := (saw.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb()
	var at := Vector3(gb.get_center().x, gb.position.y + gb.size.y * 0.3, gb.get_center().z)
	saw.position -= saw.transform * at


func tp_make_doctor(nm: String, at: Vector3, yaw: float, points: Node3D) -> Node3D:
	var ppl := lvl.get_node_or_null("People") as Node3D
	if ppl == null:
		ppl = node3d(lvl, "People")
	var d := node3d(ppl, nm, at, yaw)
	var model := tp_mx_body(d, TP_DOCTOR_RIG, TP_DOCTOR_H, Color(0.8, 0.8, 0.78))
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	tp_mx_hold(d, sk, "mixamorig_RightHand", TP_BONESAW, TP_DOC_SAW_SIZE, TP_DOC_SAW_ROT, TP_DOC_SAW_OFF, "BoneSaw", "bonesaw_handle_*")
	add(d, scripted(Node.new(), "res://addons/jhorror_core/npc/creature_animator.gd", {
		"idle_clip": &"Zombie Idle", "walk_clip": &"Zombie Walk", "run_clip": &"Zombie Run", "walk_speed": 0.2, "run_speed": 1.7,
		"move_playback": 0.85}), "Animator")
	var steps: Array[AudioStream] = []
	for i in 5:
		steps.append(sfx(KN + "impact_sounds/Audio/footstep_concrete_00%d.ogg" % i))
	scripted(d, "res://addons/jhorror_core/npc/noise_hunter.gd", {"waypoints_root": d.get_path_to(points), "step_sounds": steps,
		"step_interval": 0.8, "chase_sound": load("res://game/assets/itch/threshold/STING/STING_08.wav"),
		"breath_loop": load(CREEPY + "demon breathing.wav"), "alert_sound": load(CREEPY + "strong breathe person.wav"),
		"eye_height": 2.25, "patrol_speed": 0.8, "investigate_speed": 1.3, "chase_speed": 2.35})
	return d


## The nurse who walks B1 (she has no way onto the stairs: she comes and goes by the lift); the syringe in her
## right hand, her own kill (game/data/kills/tape_nurse.tres, the syringe in the neck).
func tp_make_nurse(nm: String, at: Vector3, yaw: float, points: Node3D) -> Node3D:
	var ppl := lvl.get_node_or_null("People") as Node3D
	if ppl == null:
		ppl = node3d(lvl, "People")
	var d := node3d(ppl, nm, at, yaw)
	var model := tp_mx_body(d, TP_NURSE_RIG, TP_NURSE_H, Color(0.82, 0.84, 0.82))
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	tp_mx_hold(d, sk, "mixamorig_RightHand", TP_SYRINGE, TP_NURSE_SYR_SIZE, TP_NURSE_SYR_ROT, TP_NURSE_SYR_OFF, "Syringe", "")
	add(d, scripted(Node.new(), "res://addons/jhorror_core/npc/creature_animator.gd", {
		"idle_clip": &"Sad Idle", "walk_clip": &"Zombie Walk", "run_clip": &"Zombie Run", "walk_speed": 0.2, "run_speed": 1.7}), "Animator")
	var steps: Array[AudioStream] = []
	for i in 5:
		steps.append(sfx(KN + "impact_sounds/Audio/footstep_concrete_00%d.ogg" % i))
	scripted(d, "res://addons/jhorror_core/npc/noise_hunter.gd", {"waypoints_root": d.get_path_to(points), "step_sounds": steps,
		"step_interval": 0.55, "chase_sound": load("res://game/assets/itch/threshold/STING/STING_08.wav"),
		"breath_loop": load("res://game/assets/freesound/369294_creepy_breathing/creepy_breathing.wav"), "alert_sound": load(CREEPY + "strong breathe person.wav"),
		"eye_height": 1.55, "patrol_speed": 0.8, "investigate_speed": 1.3, "chase_speed": 2.35})
	d.set_meta(&"kill_style", load("res://game/data/kills/tape_nurse.tres"))
	return d


## A Mixamo-rigged body (the user's re-rigs, combined with the 27 shared clips) under `actor`, `height` to the top
## of the head (from the skeleton: these meshes' boxes ignore it), its own textures darkened by `tint`, PS1 look.
func tp_mx_body(actor: Node3D, file: String, height: float, tint: Color) -> Node3D:
	var m := instance(actor, file, "Model", Vector3.ZERO, 0.0)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var chain := Transform3D.IDENTITY
	var nd: Node = sk
	while nd != m:
		chain = (nd as Node3D).transform * chain
		nd = nd.get_parent()
	var top := 0.0
	for bi in sk.get_bone_count():
		top = maxf(top, (chain * sk.get_bone_global_rest(bi)).origin.y)
	m.scale = Vector3.ONE * (height / maxf(top, 0.01))
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(si) as BaseMaterial3D
			if base == null:
				continue
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = base.albedo_texture
			mat.albedo_color = tint
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			mat.roughness = 0.95
			if base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mi.set_surface_override_material(si, mat2("m_mx_%s_%d_%d" % [file.get_file().get_basename(), mi.get_index(), si], mat))
	return m


## Something held in a Mixamo hand: it follows the bone (place and turn), keeps its real size (`size` = its longest
## side in metres), turned `rot` and moved `off` in the hand's space; `grip` = the mesh (name glob) whose middle goes
## to the hand (empty: the model's own origin).
func tp_mx_hold(actor: Node3D, sk: Skeleton3D, bone: String, path: String, size: float, rot: Vector3, off: Vector3, nm: String, grip: String) -> void:
	# the attachment lives on the actor (not inside the model: its insides are stripped before saving), and
	# follows the model's skeleton from outside
	var att := BoneAttachment3D.new()
	add(actor, att, "Hold" + nm)
	att.use_external_skeleton = true
	att.external_skeleton = att.get_path_to(sk)
	att.bone_name = bone
	var holder := node3d(actor, "Held" + nm)
	var prop := instance(holder, path, nm, Vector3.ZERO, 0.0)
	var pb := aabb_of(prop)
	prop.scale = Vector3.ONE * (size / maxf(pb.size[pb.get_longest_axis_index()], 0.001))
	prop.rotation_degrees = rot
	if grip != "":
		var g := prop.find_children(grip, "MeshInstance3D", true, false)
		if not g.is_empty():
			var mi := g[0] as MeshInstance3D
			var gb := (prop.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb()
			prop.position -= prop.transform * gb.get_center()
	prop.position += off
	var rt := RemoteTransform3D.new()
	rt.update_scale = false
	add(att, rt, "Hold")
	rt.remote_path = rt.get_path_to(holder)


func _zones_h() -> void:
	var z := node3d(lvl, "Zones")
	zone2(z, "cp_Nurse", Vector3(-4, 0, -3), Vector3(4, 2.5, 0))
	zone2(z, "cp_CorridorB", Vector3(15, 0, -9), Vector3(18, 2.5, -3))
	zone2(z, "cp_Records", Vector3(15, 0, -26), Vector3(18, 2.5, -21))
	zone2(z, "tape_exit", Vector3(-15, 0, -29), Vector3(-12.6, 2.5, -26))


func tp_tape_zones() -> void:
	var z := lvl.get_node("Zones") as Node3D
	zone2(z, "tape_corrA_w", Vector3(-11.0, 0, -3), Vector3(-5.0, 2.5, 0))
	zone2(z, "tape_corrA_e", Vector3(4.5, 0, -3), Vector3(9.5, 2.5, 0))
	zone2(z, "tape_room1", Vector3(-15, 0, -8.5), Vector3(-10.1, 2.5, -3.2))
	zone2(z, "tape_room3", Vector3(5, 0, -8.5), Vector3(10.1, 2.5, -3.2))
	zone2(z, "tape_room4", Vector3(10.1, 0, -8.5), Vector3(15, 2.5, -3.2))
	zone2(z, "tape_records", Vector3(7, 0, -26), Vector3(15, 2.5, -20))
	zone2(z, "tape_ward", Vector3(7, 0, -18), Vector3(15, 2.5, -10))
	zone2(z, "tape_corrD", Vector3(1.2, 0, -20), Vector3(15, 2.5, -18))
	zone2(z, "tape_corrD_w", Vector3(-15, 0, -20), Vector3(-1.2, 2.5, -18))
	zone2(z, "tape_collapse", Vector3(1.0, 0, -20), Vector3(3.0, 2.5, -18))
	zone2(z, "tape_treat", Vector3(1.1, 0, -18), Vector3(7, 2.5, -11))
	zone2(z, "tape_dayroom", Vector3(-7, 0, -18), Vector3(1, 2.5, -11))
	zone2(z, "tape_tv", Vector3(-7, 0, -13.8), Vector3(-5.2, 2.5, -11.4))
	zone2(z, "tape_chapel", Vector3(-7, 0, -26), Vector3(1, 2.5, -20))
	zone2(z, "cp_Office", Vector3(1, 0, -26), Vector3(7, 2.5, -20))
	zone2(z, "cp_Stairwell", Vector3(-12.6, 0, -26), Vector3(-7, 2.5, -20))
	zone2(z, "tape_above", Vector3(-15, 0, -26), Vector3(-7, 2.5, -20))
	zone2(z, "tape_shaft", Vector3(-14.9, TP_BY - 0.2, -25.6), Vector3(-12.9, 1.2, -21.4))
	zone2(z, "cp_Basement", Vector3(-14.9, TP_BY, -29.0), Vector3(-12.9, TP_BY + 2.4, -27.2))
	zone2(z, "tape_below", Vector3(-15, TP_BY, -38), Vector3(9, TP_BY + 2.4, -27.2))
	zone2(z, "tape_morgue", Vector3(-15, TP_BY, -38), Vector3(-4, TP_BY + 2.4, -31.5))
	zone2(z, "cp_Theatre", Vector3(2, TP_BY, -38), Vector3(9, TP_BY + 2.4, -31.5))
	zone2(z, "tape_lobby", Vector3(-6, 0, 0.2), Vector3(6, 2.5, 9))
	zone2(z, "cp_Security", Vector3(6.1, 0, 0.1), Vector3(11.6, 2.5, 6.2))
	zone2(z, "tape_keptroom", Vector3(-10, TP_BY, -42.6), Vector3(-5, TP_BY + 2.4, -38.1))


func _systems_h(doctor: Node3D) -> void:
	var start := markers.get_node("Start") as Node3D
	var player := instance(lvl, "res://addons/jhorror_core/player/fp_player.tscn", "Player", start.position, 0.0)
	player.rotation = start.rotation
	lvl.set_editable_instance(player, true)
	player_cfg = {"phone_light_flag": &"tape_no_phone", "stamina_seconds": 5.5, "stamina_recover": 0.6}
	# the explorer's own camcorder, always in hand here (no owned flag), more battery than Haru's
	add(player, scripted(Node.new(), "res://addons/jhorror_core/player/camcorder.gd", {"owned_flag": &"", "tape_layer": 16, "battery_seconds": 200.0,
		"raise_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg"), "lower_sound": sfx(KN + "interface_sounds/Audio/switch_006.ogg"),
		"low_battery_sound": sfx(KN + "interface_sounds/Audio/error_004.ogg"), "zoom_sound": sfx(KN + "interface_sounds/Audio/tick_001.ogg")}), "Camcorder")
	var st := res_new("res://addons/jhorror_core/audio/footstep_set.gd")
	var arr: Array[AudioStream] = []
	for i in 5:
		arr.append(sfx(KN + "impact_sounds/Audio/footstep_concrete_00%d.ogg" % i))
	st.set("surfaces", {&"concrete": arr})
	st.set("default_surface", &"concrete")
	st.set("volume_db", -12.0)
	player_steps = save_res(st, DATA_H + "footsteps.tres")
	var beats: Array = [
		beat2("tape_start", {"delay_seconds": 2.5, "lines": [_line(0, "tape_line_start", "", false, 0.0, null, 4.0), _line(0, "tape_line_start2", "", false, 0.4, null, 4.0)]}),
		beat2("tape_reception", {"trigger_event": &"filmed:reception", "lines": [_line(0, "tape_line_reception", "", false, 0.6, null, 4.0)]}),
		beat2("tape_room4", {"trigger_event": &"filmed:room4", "lines": [_line(0, "tape_line_room4", "", false, 1.6, null, 3.5)]}),
		beat2("tape_ward", {"trigger_event": &"filmed:ward", "lines": [_line(0, "tape_line_ward", "", false, 0.6, null, 4.0)]}),
		beat2("tape_chained", {"trigger_event": &"tape_chained", "lines": [_line(0, "tape_line_chained", "", false, 0.2, null, 3.5), _line(0, "tape_line_chained2", "", false, 0.3, null, 4.0)]}),
		beat2("tape_kenji_heard", {"trigger_event": &"tape_kenji_heard", "lines": [_line(0, "tape_line_kenji", "", false, 0.4, null, 4.0)]}),
		beat2("tape_collapse", {"trigger_event": &"zone_enter:tape_collapse", "lines": [_line(0, "tape_line_collapse", "", false, 0.0, null, 3.5)]}),
		beat2("tape_writing", {"trigger_event": &"filmed:writing", "lines": [_line(0, "tape_line_writing", "", false, 0.8, null, 4.5), _line(0, "tape_line_writing2", "", false, 0.3, null, 3.5)]}),
		beat2("tape_key", {"trigger_event": &"tape_key", "lines": [_line(0, "tape_line_key", "", false, 0.3, null, 4.0)]}),
		beat2("tape_below", {"trigger_event": &"zone_enter:cp_Basement", "lines": [_line(0, "tape_line_below", "", false, 0.6, null, 3.0), _line(0, "tape_line_below2", "", false, 1.4, null, 3.5)]}),
		beat2("tape_theatre_locked", {"trigger_event": &"tape_theatre_locked", "lines": [_line(0, "tape_line_locked", "", false, 0.2, null, 3.5)]}),
		beat2("tape_power", {"trigger_event": &"tape_power", "lines": [_line(0, "tape_line_power", "", false, 1.0, null, 3.0), _line(0, "tape_line_lift", "", false, 2.5, null, 3.5)]}),
		beat2("tape_chair", {"trigger_event": &"zone_enter:cp_Theatre", "require_flags": PackedStringArray(["tape_power"]), "lines": [_line(0, "tape_line_chair", "", false, 0.8, null, 4.0)]}),
		beat2("tape_corner", {"trigger_event": &"filmed:corner", "lines": [_line(0, "tape_line_corner", "", false, 0.5, null, 3.5)]}),
		beat2("tape_bag", {"trigger_event": &"tape_bag", "lines": [_line(0, "tape_line_bag", "", false, 0.2, null, 3.0), _line(0, "tape_line_run", "", false, 1.2, null, 2.0)]}),
		beat2("tape_up", {"trigger_event": &"tape_up_with_bag", "lines": [_line(0, "tape_line_up", "", false, 0.2, null, 3.0)]}),
		beat2("tape_playback_done", {"trigger_event": &"tape_playback_done", "lines": [_line(0, "tape_line_playback", "", false, 1.6, null, 4.0),
			_line(0, "tape_line_playback2", "", false, 0.4, null, 4.0)]}),
		beat2("tape_kept_first", {"trigger_event": &"tape_kept_first", "lines": [_line(0, "tape_line_kept", "", false, 1.2, null, 3.5)]}),
		beat2("tape_going_back", {"trigger_event": &"tape_going_back", "lines": [_line(0, "tape_line_goback1", "", false, 1.0, null, 3.5),
			_line(0, "tape_line_goback2", "", false, 0.5, null, 3.5), _line(0, "tape_line_goback3", "", false, 0.4, null, 3.5)]}),
	]
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/story/story_director.gd", {"beats": beats}), "StoryDirector")
	var ui_font: Font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	var hud := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/hud.gd", {"ui_font": ui_font, "jp_font": ui_font,
		"hand_font": load("res://game/assets/googlefonts/caveat/Caveat-wght.ttf"), "hint_search_root": NodePath("../Interactables")}), "HUD")
	var menus := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/menus.gd", {"ui_font": ui_font, "title_font": load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"),
		"title_key": &"dream_tape_title", "gallery_scene": "res://game/levels/gallery/asset_gallery.tscn"}), "Menus")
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
	level_cfg["hunters"] = [lvl.get_path_to(doctor)] as Array[NodePath]
	level_cfg["first_objective"] = &"obj_tape_reception"
	level_cfg["catch_sounds"] = [load("res://game/assets/made_here/death/death_hit.wav")] as Array[AudioStream]  # the death sound the user chose
	level_cfg["doctor_path"] = lvl.get_path_to(doctor)
	level_cfg["wake_sound"] = load("res://game/assets/itch/threshold/STING/STING_03.wav")


## The lore reader, the second doctor, and the sounds the dream's scares play.
func tp_tape_systems(doctor: Node3D, below: Node3D) -> void:
	var ui_font: Font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	var voice_m := load("res://game/assets/made_here/murmurs/customer_m/customer_m_mumble_03.wav") as AudioStream
	(tp_lore["tape_evp"] as Dictionary)["sound"] = load(CREEPY + "sleeping breathe.wav")
	(tp_lore["tape_kenji"] as Dictionary)["sound"] = voice_m
	(tp_lore["tape_kagami"] as Dictionary)["sound"] = load(CREEPY + "strong breathe person.wav")
	add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/lore_reader.gd", {"entries": tp_lore, "ui_font": ui_font, "counter_key": &"tape_lore_counter",
		"hand_font": load("res://game/assets/googlefonts/caveat/Caveat-wght.ttf"), "page_sound": sfx(KN + "rpg_audio/Audio/bookOpen.ogg"),
		"static_sound": load(PSX_AMB + "AMBIENCE WHITE NOISE.wav")}), "LoreReader")
	level_cfg["hunters"] = [lvl.get_path_to(doctor), lvl.get_path_to(below)] as Array[NodePath]
	level_cfg["doctor_below_path"] = lvl.get_path_to(below)
	# murmur voices for the phone (a polite man: the store manager's voice) and Kenji on the tape
	var voices: Array = []
	for e: Array in [["phone_man", &"tape_speaker_phone_man", "kuroda", -6.0, true], ["kenji_tape", &"tape_speaker_kenji", "customer_m", -9.0, true]]:
		var v: Resource = load("res://addons/jhorror_core/audio/voice.gd").new()
		v.set(&"speaker_key", e[1])
		var clips: Array[AudioStream] = []
		var folder := "res://game/assets/made_here/murmurs/%s/" % e[2]
		for f: String in DirAccess.get_files_at(folder):
			if f.ends_with(".wav"):
				clips.append(load(folder + f) as AudioStream)
		v.set(&"clips", clips)
		v.set(&"pitch_min", 0.92 if e[0] == "kenji_tape" else 0.97)
		v.set(&"pitch_max", 1.0 if e[0] == "kenji_tape" else 1.03)
		v.set(&"volume_db", e[3])
		v.set(&"gap", 0.06)
		v.set(&"talk_share", 0.75)
		v.set(&"phone", e[4])
		voices.append(save_res(v, DATA_H + "voice_%s.tres" % e[0]))
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/audio/talk_sounds.gd", {"voices": voices}), "TalkSounds")
	# the view from inside a locker: the door's vent slits over the screen (game/scripts/dream_tape_locker_view.gd)
	add(lvl, scripted(CanvasLayer.new(), "res://game/scripts/dream_tape_locker_view.gd"), "LockerView")


# ------------------------------------------------------------------------------------------------ round 2

## The security office off the lobby (x 6..11.6, z 0..6.2): the night visitors' book, the wall phone, and the
## old monitor Sora plays his tape back on (the playback, game/scripts/dream_tape_playback.gd).
func tp_tape_security() -> void:
	hwall("SecE", 11.6, 0, 11.6, 6.2)
	hwall("SecS", 6, 6.2, 11.6, 6.2)
	var s := lvl.get_node("Shell") as Node3D
	slab(s, "SecFloor", Vector3(6.1, 0.0, 0.1), Vector3(11.5, 0.01, 6.1), hm["lino"], false)
	tp_lintel("LSec", 6, 4.0, 6, 5.0)
	tp_sign(lvl.get_node("Shell"), "Plate_security", Vector3(6 - T * 0.5, 1.75, 5.45), -90.0, Vector2(0.24, 0.1), &"tape_plate_security", "plate")
	var p := node3d(props, "Security")
	# the door stands open; during the playback it shuts by itself
	var sd := tp_swing_door("SecDoor", 6, 4.5, false, 0.0, "wood")
	sd.rotation_degrees.y = 95.0
	level_cfg["sec_door_path"] = NodePath("Doors/" + sd.name)
	var du := use_body(it_root, "SecDoorUse", Vector3(6.0, 1.05, 4.5), Vector3(0.3, 2.0, 0.95))
	interact(du, "Open", {"prompt_key": &"tape_prompt_open_door", "require_flags": PackedStringArray(["tape_secdoor_shut"]),
		"clear_flags": PackedStringArray(["tape_secdoor_shut"]), "emit_event": &"tape_secdoor_open", "use_sound": load(CREEPY + "open door.wav")})
	# the desk and the monitor on it, against the east wall
	var desk := against(p, PH + "metal_office_desk/metal_office_desk.gltf", "Desk", Vector3(11.6 - T * 0.5, 0, 3.0), Vector3(-1, 0, 0), 0.76, 1)
	var top := aabb_of(desk).end.y
	var tv := fit(p, SF + "retro_tv/scene.gltf", "Monitor", Vector3(11.05, top, 3.0), 0.5, 90.0, -1)
	var tb := aabb_of(tv)
	level_cfg["sec_tv_point"] = tb.get_center()
	var tu := use_body(it_root, "MonitorUse", tb.get_center(), tb.size + Vector3(0.2, 0.2, 0.2))
	interact(tu, "Look", {"prompt_key": &"tape_prompt_monitor", "forbid_flags": PackedStringArray(["lore_tape_kenji"]), "thought_key": &"tape_thought_monitor"})
	interact(tu, "Play", {"prompt_key": &"tape_prompt_playback", "require_flags": PackedStringArray(["lore_tape_kenji"]), "forbid_flags": PackedStringArray(["tape_played_back"]),
		"emit_event": &"tape_playback", "use_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg")})
	# the visitors' book on the desk, open at the last page
	fit(p, PH + "binder_notebook/binder_notebook.gltf", "VisitorsBook", Vector3(10.95, top, 3.85), 0.3, 80.0)
	tp_lore_use(Vector3(10.95, top + 0.05, 3.85), Vector3(0.4, 0.15, 0.4), "visitors", false, &"tape_prompt_visitors")
	standing(p, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "Chair", Vector3(10.1, 0, 3.0), 0.8, 90.0, 1)
	against(p, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "Shelf", Vector3(8.4, 0, 6.2 - T * 0.5), Vector3(0, 0, -1), 1.8, 1)
	for i in 2:
		fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % i, Vector3(7.0 + i * 0.55, 0, 5.6), 0.42, 25.0 * i)
	against(p, PH + "drawer_cabinet/drawer_cabinet.gltf", "Cabinet", Vector3(11.6 - T * 0.5, 0, 5.4), Vector3(-1, 0, 0), 0.8, 1)
	# a wall clock stopped at 3:12, the wall phone (it rings after the playback)
	against(p, PH + "wall_clock/wall_clock.gltf", "Clock", Vector3(9.6, 2.1, T * 0.5), Vector3(0, 0, 1), 0.32, -1, "", false)
	against(p, PH + "vintage_telephone_wall_clock/vintage_telephone_wall_clock.gltf", "WallPhone", Vector3(7.6, 1.15, T * 0.5), Vector3(0, 0, 1), 0.5, 1, "", false)
	var pu := use_body(it_root, "SecPhoneUse", Vector3(7.6, 1.4, 0.35), Vector3(0.45, 0.6, 0.3))
	interact(pu, "Answer", {"prompt_key": &"tape_prompt_answer", "require_flags": PackedStringArray(["tape_secphone_ringing"]),
		"clear_flags": PackedStringArray(["tape_secphone_ringing"]), "emit_event": &"tape_secphone_answer"})
	level_cfg["sec_phone_point"] = Vector3(7.6, 1.4, 0.3)
	fit(p, PH + "security_camera_02/security_camera_02.gltf", "Camera", Vector3(6.4, H - 0.32, 0.4), 0.3, 135.0, -1)
	_battery(p, "Battery5", Vector3(7.05, 0.42, 5.6))
	_marker(cps, "Security", Vector3(8.2, 0, 4.4), -90.0)
	_marker(markers, "Shot_Security", Vector3(7.0, 0, 4.6), -110.0)
	_marker(markers, "Shot_SecDoor", Vector3(9.8, 0, 3.0), 80.0)
	_marker(markers, "PlaybackStand", Vector3(10.05, 0, 3.0), -90.0)


## A paper luggage tag (a note) hanging by a string from `tie` (its top centre `drop` metres below), turned `yaw`.
## Custodian brush-writing in black. Returns the tag.
func tp_tag(p: Node3D, nm: String, tie: Vector3, drop: float, yaw: float, key: StringName, tilt: float = 0.0) -> Node3D:
	var size := Vector2(0.075, 0.14)
	var centre := tie + Vector3(0, -drop - size.y * 0.5, 0)
	var tag := note(p, "Tag_" + nm, centre, yaw, size, key, 14, tilt)
	var w := tag.get_node_or_null("Writing") as Label3D
	if w != null:
		w.modulate = Color(0.04, 0.035, 0.03)
	if not mats.has("tag_string"):
		mats["tag_string"] = flat2("m_h_tag_string", Color(0.55, 0.5, 0.4), 0.9)
	var st := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.003, drop + 0.01, 0.003)
	st.mesh = bm
	st.material_override = mats["tag_string"]
	st.position = tie + Vector3(0, -drop * 0.5, 0) + Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)) * Vector3(0, 0, 0.004)
	add(p, st, "String_" + nm)
	return tag


## A sheet of paper lying flat at `at` with Japanese writing (`key`).
func tp_flat_paper(p: Node3D, nm: String, at: Vector3, yaw: float, size: Vector2, key: StringName) -> Node3D:
	var paper := note(p, nm, at + Vector3(0, 0.002, 0), 0.0, size, key, 14, 0.0)
	paper.rotation_degrees = Vector3(-90, yaw, 0)
	var w := paper.get_node_or_null("Writing") as Label3D
	if w != null:
		w.modulate = Color(0.04, 0.035, 0.03)
	paper.position = at + Vector3(0, 0.003, 0)
	return paper


## Turns world papers made by note() into the note as the lore reader shows it (core JHLoreNote): the paper,
## hand, ink and stains of its style (game/data/lore/note_styles.tres), fitted into the paper's place.
## `pairs`: node path under the level -> lore entry id (its body key is read from the LoreReader's entries).
## Call after the LoreReader is made. The node keeps its name, place, layers and the use box beside it.
## `no_pick`: paths of papers that must not open their entry when aimed at (a story item with its own use box).
func lore_papers(pairs: Dictionary, no_pick: Array = []) -> void:
	var entries: Dictionary = {}
	for e: Array in pending:
		if str(e[1]).ends_with("/lore_reader.gd"):
			entries = (e[2] as Dictionary).get("entries", {})
	var styles := load("res://game/data/lore/note_styles.tres") as JHLoreStyleSet
	for path: Variant in pairs:
		var paper := lvl.get_node_or_null(NodePath(str(path))) as MeshInstance3D
		var ent: Dictionary = entries.get(str(pairs[path]), entries.get(StringName(str(pairs[path])), {}))
		if paper == null or ent.is_empty():
			push_error("lore_papers: no paper %s or no lore entry %s" % [str(path), str(pairs[path])])
			continue
		var w := paper.get_node_or_null("Writing")
		if w != null:
			# its script is still waiting in `pending`: take it out with the label
			for i in range(pending.size() - 1, -1, -1):
				if (pending[i] as Array)[0] == w:
					pending.remove_at(i)
			cfgs.erase(w)
			paper.remove_child(w)
			w.free()
		var area := Vector2(0.2, 0.28)
		var bm := paper.mesh as BoxMesh
		if bm != null:
			area = Vector2(bm.size.x, bm.size.y)
		var cfg := {"body_key": StringName(str(ent.get("body", ""))),
			"style_set": styles, "area": area, "fallback_font": load("res://game/assets/googlefonts/yomogi/Yomogi-Regular.ttf")}
		if path in no_pick:
			cfg["pickable"] = false
		scripted(paper, "res://addons/jhorror_core/ui/lore_note.gd", cfg)


## The room behind the morgue's cold lockers (x -10..-5, z -42.6..-38): a counter like a lost property desk,
## things on it with paper tags, and a tag already written for Sora. Only on tape: who stands behind the
## counter. Reached by climbing through the bottom of the locker the tape-only arrow points at.
func tp_tape_kept_room() -> void:
	var s := lvl.get_node("Shell") as Node3D
	slab(s, "KeptFloor", Vector3(-10.2, TP_BY - 0.1, -42.8), Vector3(-4.8, TP_BY, -38.2), hm["wood_floor"])
	slab(s, "KeptCeiling", Vector3(-10.2, TP_BY + TP_BH, -42.8), Vector3(-4.8, TP_BY + TP_BH + 0.15, -38.2), hm["base_ceiling"], false)
	tp_bwall("KeptN", -10.1, -42.6, -4.9, -42.6)
	tp_bwall("KeptW", -10, -42.6, -10, -38)
	tp_bwall("KeptE", -5, -42.6, -5, -38)
	var p := node3d(props, "KeptRoom")
	# the counter, and the empty place on it with Sora's tag already tied to its edge
	var desk := standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "Counter", Vector3(-7.5, TP_BY, -41.0), 0.76, 0.0, 1)
	var cb := aabb_of(desk)
	var front := cb.end.z
	tp_tag(p, "sora", Vector3(-7.5, cb.end.y - 0.01, front + 0.01), 0.06, 0.0, &"tape_tagtext_sora", 3.0)
	tp_lore_use(Vector3(-7.5, cb.end.y - 0.15, front + 0.08), Vector3(0.35, 0.35, 0.25), "kept", false, &"tape_prompt_tag",
		PackedStringArray(["run_kept_tape"]))
	tp_flat_paper(p, "Note_tag_haru", Vector3(-7.0, cb.end.y, -40.95), 20.0, Vector2(0.075, 0.14), &"tape_tagtext_haru")
	fit(p, PH + "stationery_supplies/stationery_supplies.gltf", "Brushes", Vector3(-8.1, cb.end.y, -41.1), 0.22, 30.0)
	# boxes stacked in the corners behind it; beside it the other kept things, each with its tag
	for i in 4:
		fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % i, Vector3([-9.5, -9.0, -5.6, -6.1][i], TP_BY, -42.15), 0.4, 15.0 * i)
	var wc := against(p, PH + "vintage_cabinet_01/vintage_cabinet_01.gltf", "WestCab", Vector3(-10 + T * 0.5, TP_BY, -40.4), Vector3(1, 0, 0), 1.1, 1)
	var wt := aabb_of(wc)
	fit(p, PP + "headphones/headphones.glb", "KenjiPhones", Vector3(wt.get_center().x, wt.end.y, -40.1), 0.24, 70.0)
	tp_tag(p, "kenji", Vector3(wt.end.x + 0.01, wt.end.y - 0.01, -40.1), 0.05, 90.0, &"tape_tagtext_kenji", -4.0)
	fit(p, PH + "clipboard/clipboard.gltf", "KagamiClip", Vector3(wt.get_center().x, wt.end.y, -40.75), 0.3, 100.0)
	tp_tag(p, "kagami", Vector3(wt.end.x + 0.01, wt.end.y - 0.01, -40.75), 0.08, 90.0, &"tape_tagtext_kagami", 5.0)
	tp_lore_use(Vector3(wt.end.x + 0.1, wt.end.y - 0.15, -40.4), Vector3(0.3, 0.4, 1.0), "tags", false, &"tape_prompt_tags")
	var ec := against(p, PH + "drawer_cabinet/drawer_cabinet.gltf", "EastCab", Vector3(-5 - T * 0.5, TP_BY, -40.2), Vector3(-1, 0, 0), 0.8, 1)
	var et := aabb_of(ec)
	fit(p, PP + "pet_bowl/pet_bowl.glb", "Bowl", Vector3(et.get_center().x, et.end.y, -39.95), 0.2, 0.0)
	tp_tag(p, "aoi", Vector3(et.position.x - 0.01, et.end.y - 0.01, -39.95), 0.05, -90.0, &"tape_tagtext_aoi", 4.0)
	fit(p, PP + "key/key.glb", "StoreKey", Vector3(et.get_center().x, et.end.y, -40.5), 0.09, 40.0)
	tp_tag(p, "kuroda", Vector3(et.position.x - 0.01, et.end.y - 0.01, -40.5), 0.07, -90.0, &"tape_tagtext_kuroda", -3.0)
	var ns := standing(p, PH + "painted_wooden_nightstand/painted_wooden_nightstand.gltf", "Nightstand", Vector3(-9.3, TP_BY, -38.75), 0.6, 0.0, 1)
	var nt := aabb_of(ns)
	fit(p, PH + "ceramic_vase_01/ceramic_vase_01.gltf", "SayoVase", Vector3(nt.get_center().x, nt.end.y, nt.get_center().z), 0.22, 0.0, 1)
	tp_tag(p, "sayo", Vector3(nt.get_center().x, nt.end.y - 0.01, nt.position.z - 0.01), 0.05, 180.0, &"tape_tagtext_sayo", 2.0)
	# the way back out: the inside of the locker
	var xu := use_body(it_root, "KeptExitUse", Vector3(-8.6, TP_BY + 0.6, -38.25), Vector3(0.6, 1.2, 0.3))
	interact(xu, "Out", {"prompt_key": &"tape_prompt_climb_out", "forbid_flags": PackedStringArray(["tape_going_back"]), "emit_event": &"tape_kept_exit",
		"use_sound": load(CREEPY + "open door.wav")})
	_marker(markers, "KeptIn", Vector3(-8.6, TP_BY, -38.75), 0.0)
	_marker(markers, "KeptOut", Vector3(-8.6, TP_BY, -36.7), 180.0)
	_marker(markers, "Shot_Kept", Vector3(-6.0, TP_BY, -38.6), 30.0)
	_marker(markers, "Shot_Kept2", Vector3(-8.6, TP_BY, -38.75), 0.0)
	_marker(markers, "GoBack", Vector3(-13.6, 0, -27.5), -90.0)


## The tape's playback (game/scripts/dream_tape_playback.gd): a camera in a SubViewport that is moved through the
## clips (markers <clip>_A -> <clip>_B), and the figures only the tape has on it (render layer 17).
func tp_tape_playback() -> void:
	var pb := node3d(lvl, "Playback")
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 480)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add(pb, vp, "VP")
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.cull_mask = 0xFFFFF
	cam.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.52, 0.55)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.7
	env.fog_enabled = true
	env.fog_light_color = Color(0.02, 0.02, 0.02)
	env.fog_density = 0.04
	cam.environment = env
	add(vp, cam, "Cam")
	var c := node3d(pb, "Clips")
	var clip := func(nm: String, from: Vector3, look_a: Vector3, to: Vector3, look_b: Vector3) -> void:
		for e: Array in [["_A", from, look_a], ["_B", to, look_b]]:
			var m := Marker3D.new()
			add(c, m, nm + String(e[0]))
			m.look_at_from_position(e[1], e[2], Vector3.UP)
	clip.call("reception", Vector3(1.6, 1.5, 6.4), Vector3(-3.2, 1.0, 2.4), Vector3(1.0, 1.5, 6.1), Vector3(-3.6, 1.0, 2.0))
	clip.call("room4", Vector3(12.6, 1.55, -3.6), Vector3(11.6, 0.8, -7.0), Vector3(12.4, 1.5, -3.9), Vector3(11.9, 0.7, -7.2))
	clip.call("ward", Vector3(14.1, 1.5, -12.3), Vector3(9.0, 1.1, -13.8), Vector3(13.9, 1.5, -12.6), Vector3(8.2, 1.2, -14.6))
	clip.call("kenji", Vector3(-7.3, TP_BY + 1.45, -38.35), Vector3(-7.5, TP_BY + 1.45, -41.0), Vector3(-7.4, TP_BY + 1.45, -38.55), Vector3(-7.5, TP_BY + 1.5, -41.0))
	clip.call("live", Vector3(11.05, 1.45, 3.0), Vector3(6.2, 1.2, 4.4), Vector3(11.05, 1.45, 3.0), Vector3(6.4, 1.2, 4.3))
	clip.call("live2", Vector3(11.05, 1.45, 3.0), Vector3(9.2, 1.35, 3.1), Vector3(11.05, 1.45, 3.0), Vector3(9.2, 1.4, 3.1))
	var f := node3d(pb, "Figs")
	var pl := 1 << 16
	# the reception: the woman from Room 4 standing behind the desk, looking into the lens
	var r := node3d(f, "Reception", Vector3(-3.5, 0, 1.75), 48.0)
	tp_sayo(r, &"Standing Idle", pl)
	# Room 4: the doctor bent over the bed beside the chair
	var d := node3d(f, "Room4", Vector3(12.75, 0, -6.4), -123.0)
	var dm := tp_mx_body(d, TP_DOCTOR_RIG, TP_DOCTOR_H, Color(0.8, 0.8, 0.78))
	var dsk := dm.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	tp_mx_hold(d, dsk, "mixamorig_RightHand", TP_BONESAW, TP_DOC_SAW_SIZE, TP_DOC_SAW_ROT, TP_DOC_SAW_OFF, "BoneSaw", "bonesaw_handle_*")
	tp_layer(d, pl)
	add(d, scripted(Node.new(), "res://addons/jhorror_core/npc/creature_animator.gd", {"idle_clip": &"Zombie Biting", "walk_clip": &"Zombie Biting"}), "Animator")
	# the ward: the tall thing standing between the far beds, hands folded
	var w := node3d(f, "Ward", Vector3(7.6, 0, -15.3), 70.0)
	_custodian_body(w)
	tp_layer(w, pl)
	# 03:12: Kenji, close to the lens, in the room behind the morgue
	var k := node3d(f, "Kenji", Vector3(-7.45, TP_BY, -39.3), 0.0)
	var km := kc_person(k, "john_doe/john_doe.glb", "john_doe/paintSkin.png", 1.74, [], Color(0.55, 0.6, 0.58))
	tp_layer(km, pl)
	# now: the woman in the office doorway, and then right behind where Sora stands
	var ld := node3d(f, "LiveDoor", Vector3(6.45, 0, 4.45), 107.0)
	tp_sayo(ld, &"Sad Idle", pl)
	var lb := node3d(f, "LiveBehind", Vector3(9.25, 0, 3.05), 92.0)
	tp_sayo(lb, &"Sad Idle", pl)
	for n: Node in f.get_children():
		(n as Node3D).visible = false
	scripted(pb, "res://game/scripts/dream_tape_playback.gd", {"static_sound": load(PSX_AMB + "AMBIENCE WHITE NOISE.wav"),
		"whirr_sound": sfx(KN + "interface_sounds/Audio/glitch_002.ogg"), "click_sound": sfx(KN + "interface_sounds/Audio/switch_006.ogg"),
		"sting_sound": load("res://game/assets/itch/threshold/STING/STING_06.wav")})
	level_cfg["playback_path"] = NodePath("Playback")


## Put every mesh under `n` on render layers `mask`.
func tp_layer(n: Node, mask: int) -> void:
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).layers = mask


# ------------------------------------------------------------------------------------------------ round 3

const TP_SIGN_FONT := "res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf"


## A material from a sourced texture set, like pbr2 but with a choice of world or model-space triplanar mapping
## (model space for things that move, like door leaves), an optional glow and see-through.
func tp_tex_mat(nm: String, folder: String, base: String, scale: float, tint: Color, world: bool = true, emit: Color = Color.BLACK,
		emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(folder + base + "_diffuse_1k.jpg")
	m.albedo_color = tint
	if tint.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.normal_enabled = true
	m.normal_texture = tex(folder + base + "_nor_gl_1k.jpg")
	m.normal_scale = 0.7
	m.roughness_texture = tex(folder + base + "_rough_1k.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = world
	m.uv1_scale = Vector3.ONE * scale
	if emit_e > 0.0 or emit != Color.BLACK:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return mat2(nm, m) as StandardMaterial3D


## The door finishes: every door in the dream is the one sourced door model, repainted per place with sourced
## textures (model-space mapping: the door model's own units are millimetres, so 0.0009 is about once a metre).
func tp_door_mats() -> void:
	if hm.has("door_ward"):
		return
	var u := 0.0009
	hm["door_ward"] = tp_tex_mat("m_h_door_ward", PH + "peeling_painted_wall/", "peeling_painted_wall", u, Color(0.6, 0.78, 0.66), false)
	hm["door_steel"] = tp_tex_mat("m_h_door_steel", PH + "rusty_metal_02/", "rusty_metal_02", u, Color(0.56, 0.56, 0.54), false)
	hm["door_fire"] = tp_tex_mat("m_h_door_fire", PH + "rusty_metal_02/", "rusty_metal_02", u, Color(0.5, 0.58, 0.52), false)
	hm["door_theatre"] = tp_tex_mat("m_h_door_theatre", PH + "peeling_painted_wall/", "peeling_painted_wall", u, Color(0.86, 0.88, 0.84), false)
	hm["door_wood"] = tp_tex_mat("m_h_door_wood", PH + "old_wood_floor/", "old_wood_floor", u * 1.3, Color(0.78, 0.62, 0.48), false)
	hm["door_entrance"] = tp_tex_mat("m_h_door_entrance", PH + "rusty_metal_02/", "rusty_metal_02", u, Color(0.72, 0.73, 0.72), false)
	hm["door_frame"] = tp_tex_mat("m_h_door_frame", PH + "rusty_metal_02/", "rusty_metal_02", u, Color(0.45, 0.46, 0.44), false)
	var grime := StandardMaterial3D.new()
	grime.albedo_texture = tex(PH + "rusty_metal_02/rusty_metal_02_diffuse_1k.jpg")
	grime.albedo_color = Color(0.17, 0.15, 0.12, 0.86)
	grime.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grime.roughness = 0.9
	grime.uv1_triplanar = true
	grime.uv1_scale = Vector3.ONE * u
	hm["door_glass"] = mat2("m_h_door_glass", grime)
	var wired := grime.duplicate() as StandardMaterial3D
	wired.albedo_color = Color(0.3, 0.33, 0.32, 0.62)
	hm["door_glass_light"] = mat2("m_h_door_glass_light", wired)
	hm["door_handle"] = flat2("m_h_door_handle", Color(0.32, 0.32, 0.3), 0.55, 0.6)


## Repaint a door model (its glass, its leaf, its handles and frame) for the place it is in: "ward" (peeling pale
## green paint), "steel" (grey rusted steel), "fire" (green-grey rusted steel), "theatre" (peeling cream paint),
## "wood" (old worn wood), "entrance" (pale worn metal, lighter glass).
func tp_door_skin(door: Node3D, kind: String) -> void:
	tp_door_mats()
	lvl.set_editable_instance(door, true)  # or the material changes inside the model are not saved
	var leaf: Material = hm["door_" + kind]
	var glass: Material = hm["door_glass_light"] if kind == "entrance" else hm["door_glass"]
	for c: Node in door.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var is_handle := String(mi.name) in ["Object_14", "Object_16"]
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var on := m.resource_name if m != null else ""
			var put: Material = hm["door_frame"]
			if on.contains("glass"):
				put = glass
			elif on == "metal-DarkGrey":
				put = leaf
			elif is_handle:
				put = hm["door_handle"]
			mi.set_surface_override_material(i, put)


## A door leaf (the door model's leaf, its narrow window, and for some kinds its pull handles) `width` wide and
## `height` tall, its hinge edge at `hinge` (on the floor), reaching along `dir` from there. Returns the hinge
## node (turn it to open); solid (its body turns with it).
func tp_leaf(nm: String, hinge: Vector3, dir: Vector3, width: float, height: float, kind: String) -> Node3D:
	var pv := node3d(tp_doors, nm, hinge, 0.0)
	var holder := node3d(pv, "Holder")
	var along_x := absf(dir.x) > 0.5
	var parts := TP_LEAF if kind in ["steel", "fire", "wood"] else "Object_12|Object_7"
	var leaf := _fit_parts(holder, TP_DOOR_M, "Leaf", hinge + Vector3(0, 0.01, 0), height, 90.0 if along_x else 0.0, 1, parts)
	var b := aabb_of(leaf)
	var nat := b.size.x if along_x else b.size.z
	leaf.global_position += dir * nat * 0.5
	var f := width / maxf(nat, 0.01)
	holder.scale = Vector3(f, 1, 1) if along_x else Vector3(1, 1, f)
	tp_door_skin(leaf, kind)
	b = aabb_of(holder)
	box_body(pv, "LeafBody", b.get_center() - hinge, b.size, L_WALL)
	return pv


## The sourced door model filling a wall opening exactly: its frame (jambs and head; the sill left out) stretched
## to the opening `size` (width, height, wall thickness) so it is flush with both faces of the wall, its leaf 1 cm
## above the floor. `c` = the foot of the opening on the wall's centre line, `normal` = the side the handles face.
## Returns [frame, leaf]: two copies of the model, one showing the frame, one the leaf (window and handles too),
## so a hinged leaf can turn without its frame.
func door_in_gap(parent: Node3D, nm: String, c: Vector3, normal: Vector3, size: Vector3) -> Array[Node3D]:
	var yaw := rad_to_deg(atan2(normal.x, normal.z)) + 90.0
	var leaf_parts := ["Object_7", "Object_12", "Object_14", "Object_16"]
	var frame_parts := ["Object_22", "Object_24", "Object_26"]
	var out: Array[Node3D] = []
	for k in 2:
		var n := _fit_parts(parent, TP_DOOR_M, nm + ("Frame" if k == 0 else ""), c, size.y, yaw, 1, "|".join(PackedStringArray(leaf_parts + frame_parts)))
		# the model's own axes: x = through the wall (frame 0.2 m deep), z = across the opening (0.96 m)
		var fb := _parts_box(n, frame_parts)
		var along_x := absf(normal.z) > 0.5  # the wall runs along world x
		var deep := fb.size.z if along_x else fb.size.x
		var wide := fb.size.x if along_x else fb.size.z
		n.scale = Vector3(n.scale.x * size.z / deep, n.scale.y, n.scale.z * size.x / wide)
		fb = _parts_box(n, frame_parts)
		n.global_position += Vector3(c.x - fb.get_center().x, c.y - fb.position.y, c.z - fb.get_center().z)
		for part: String in (frame_parts if k == 1 else leaf_parts):
			(n.find_child(part, true, false) as Node3D).visible = false
		if k == 1:
			n.global_position.y += 0.01
		out.append(n)
	return out


## The world box of the named meshes inside a model.
func _parts_box(n: Node3D, names: Array) -> AABB:
	var out := AABB()
	var first := true
	for nm: String in names:
		var mi := n.find_child(nm, true, false) as MeshInstance3D
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## A shut door (frame and leaf, door_in_gap) in a 0.96 m x TP_DOOR_H gap of a hospital wall; solid.
func tp_wall_door(p: Node3D, nm: String, c: Vector3, normal: Vector3, kind: String) -> void:
	var d := door_in_gap(p, nm, c, normal, Vector3(0.96, TP_DOOR_H, T))
	for n: Node3D in d:
		tp_door_skin(n, kind)
	var b := aabb_of(d[1])
	box_body(p, nm + "_Body", b.get_center(), b.size, L_WALL)


## A dark porch outside a door with glass in it (room shell: floor, roof, walls on three sides), so the glass does
## not look out on nothing. `a`..`b` = its inside; `open` = the direction of the building (no wall that side).
func tp_porch(nm: String, a: Vector3, b: Vector3, open: Vector3) -> void:
	var s := lvl.get_node("Shell") as Node3D
	var m: Material = hm["base_wall"]
	var t := 0.1
	slab(s, nm + "Floor", Vector3(a.x, -0.1, a.z), Vector3(b.x, 0.0, b.z), hm["floor"], false)
	slab(s, nm + "Roof", Vector3(a.x - t, b.y, a.z - t), Vector3(b.x + t, b.y + 0.15, b.z + t), m, false)
	var walls := {Vector3(-1, 0, 0): [Vector3(a.x - t, 0, a.z - t), Vector3(a.x, b.y, b.z + t)],
		Vector3(1, 0, 0): [Vector3(b.x, 0, a.z - t), Vector3(b.x + t, b.y, b.z + t)],
		Vector3(0, 0, -1): [Vector3(a.x - t, 0, a.z - t), Vector3(b.x + t, b.y, a.z)],
		Vector3(0, 0, 1): [Vector3(a.x - t, 0, b.z), Vector3(b.x + t, b.y, b.z + t)]}
	for d: Vector3 in walls:
		if d.dot(open) < 0.5:
			slab(s, nm + "Wall%d%d" % [int(d.x) + 1, int(d.z) + 1], walls[d][0], walls[d][1], m, false)


## A leaf left standing open `deg` degrees towards `side` (the room it opens into).
func tp_open_leaf(nm: String, hinge: Vector3, dir: Vector3, width: float, height: float, kind: String, side: Vector3, deg: float) -> Node3D:
	var pv := tp_leaf(nm, hinge, dir, width, height, kind)
	pv.rotation_degrees.y = deg * (1.0 if dir.cross(side).y > 0.0 else -1.0)
	return pv


## Two leaves filling the gap from `a` to `b` (the inner faces of its jambs), both standing open towards `side`.
func tp_open_double(nm: String, a: Vector3, b: Vector3, height: float, kind: String, side: Vector3, deg: Vector2) -> void:
	var w := a.distance_to(b) * 0.5
	var d := (b - a).normalized()
	tp_open_leaf(nm + "L", a, d, w, height, kind, side, deg.x)
	tp_open_leaf(nm + "R", b, -d, w, height, kind, side, deg.y)


## The doors that stand open round the hospital (the patients' rooms, the ward and records, the side rooms, the
## morgue and the boiler room).
func tp_tape_doors_r3() -> void:
	var j := 0.05  # the jambs' width (tp_lintel)
	# the patients' rooms 1-4: pale green ward doors, standing open into the rooms
	var rooms := [[-13.0, 96.0], [-8.0, 104.0], [7.0, 92.0], [12.0, 100.0]]
	for i in rooms.size():
		var x0: float = rooms[i][0]
		tp_open_leaf("RoomDoor%d" % (i + 1), Vector3(x0 + j, 0, -3), Vector3(1, 0, 0), 0.9, 2.12, "ward", Vector3(0, 0, -1), rooms[i][1])
	# the big ward and records: double doors standing open
	tp_open_double("WardDoor", Vector3(15, 0, -13 + j), Vector3(15, 0, -11.5 - j), 2.12, "ward", Vector3(-1, 0, 0), Vector2(94.0, 88.0))
	tp_open_double("RecDoor", Vector3(15, 0, -24 + j), Vector3(15, 0, -22.5 - j), 2.12, "steel", Vector3(-1, 0, 0), Vector2(90.0, 97.0))
	# corridor D's side rooms (1.2 m doorways)
	tp_open_leaf("OfficeDoor", Vector3(3.4 + j, 0, -20), Vector3(1, 0, 0), 1.1, 2.12, "wood", Vector3(0, 0, -1), 95.0)
	tp_open_leaf("ChapelDoor", Vector3(-3.6 + j, 0, -20), Vector3(1, 0, 0), 1.1, 2.12, "wood", Vector3(0, 0, -1), 100.0)
	tp_open_leaf("StoreDoor", Vector3(-11.6 + j, 0, -18), Vector3(1, 0, 0), 1.1, 2.12, "steel", Vector3(0, 0, 1), 97.0)
	tp_open_leaf("DayDoor", Vector3(-4.4 - j, 0, -18), Vector3(-1, 0, 0), 1.1, 2.12, "ward", Vector3(0, 0, 1), 93.0)
	tp_open_leaf("TreatDoor", Vector3(3.4 + j, 0, -18), Vector3(1, 0, 0), 1.1, 2.12, "ward", Vector3(0, 0, 1), 99.0)
	# B1: the morgue's steel double doors, the boiler room's steel door
	tp_open_double("MorgueDoor", Vector3(-9.6 + j, TP_BY, -31.4), Vector3(-8.4 - j, TP_BY, -31.4), 2.08, "steel", Vector3(0, 0, -1), Vector2(92.0, 100.0))
	tp_open_leaf("BoilerDoor", Vector3(-1.6 + j, TP_BY, -31.4), Vector3(1, 0, 0), 1.1, 2.08, "steel", Vector3(0, 0, -1), 105.0)


## The Japanese text of a strings key (signs and writing are always in Japanese).
func tp_ja(key: StringName) -> String:
	var was := TranslationServer.get_locale()
	TranslationServer.set_locale("ja")
	var t := String(TranslationServer.translate(key))
	TranslationServer.set_locale(was)
	return "" if t == String(key) else t


## Sign plates (sourced white stucco texture under the paint): "plate" white room plate, "blue" navy lettering
## on white (the direction signs), "exit" glowing green (the emergency exit light), "notice" a printed paper notice, "lamp" the dark
## red glass of the operating lamp (lit by the level when the power is back).
func tp_sign_mat(style: String) -> Material:
	var k := "sign_" + style
	if hm.has(k):
		return hm[k]
	var f := PH + "white_stucco_02/"
	var t := "white_stucco_02"
	match style:
		"plate":
			hm[k] = tp_tex_mat("m_h_sign_plate", f, t, 3.0, Color(0.86, 0.86, 0.82))
		"blue":
			hm[k] = tp_tex_mat("m_h_sign_blue", f, t, 3.0, Color(0.8, 0.84, 0.86))
		"exit":
			hm[k] = tp_tex_mat("m_h_sign_exit", f, t, 3.0, Color(0.1, 0.55, 0.26), true, Color(0.1, 0.75, 0.32), 0.9)
		"notice":
			hm[k] = tp_tex_mat("m_h_sign_notice", f, t, 4.0, Color(0.86, 0.84, 0.76))
		"lamp":
			hm[k] = tp_tex_mat("m_h_sign_lamp", f, t, 3.0, Color(0.22, 0.03, 0.03), true, Color(1.0, 0.12, 0.08), 0.0)
	return hm[k]


## A sign on a wall at `at` (the wall's surface), facing `yaw`, `size` metres, its text the Japanese of `key`,
## printed. style: see tp_sign_mat; "paint" is lettering painted straight on the wall (no plate).
func tp_sign(p: Node, nm: String, at: Vector3, yaw: float, size: Vector2, key: StringName, style: String, tilt: float = 0.0) -> Node3D:
	var nrm := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)) * Vector3(0, 0, 1)
	var depth := 0.0 if style == "paint" else (0.002 if style == "notice" else 0.012)
	var root: Node3D
	if style == "paint":
		root = node3d(p, nm, at + nrm * 0.004, yaw)
	else:
		var plate := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(size.x, size.y, depth)
		plate.mesh = bm
		plate.material_override = tp_sign_mat(style)
		plate.position = at + nrm * (depth * 0.5 + 0.001)
		plate.rotation_degrees = Vector3(0, yaw, tilt)
		root = add(p, plate, nm) as Node3D
	var lab := scripted(Label3D.new(), "res://addons/jhorror_core/ui/locale_label_3d.gd", {"key": key, "locale": "ja"}) as Label3D
	lab.font = load(TP_SIGN_FONT)
	lab.pixel_size = 0.0005 if style != "paint" else 0.002
	var w := size.x * 0.88 / lab.pixel_size
	var h := size.y * 0.72 / lab.pixel_size
	var jt := tp_ja(key)
	if jt.contains("\n"):
		lab.font_size = _fit_font_px(lab.font, key, int(h * 0.42), w, h, 2.0)
	else:
		# one line: as big as fits the plate's height and width
		var px := int(h * 0.85)
		while px > 8 and lab.font.get_string_size(jt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
			px -= 2
		lab.font_size = px
	lab.width = w
	lab.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.outline_size = 0
	lab.double_sided = false
	lab.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	var ink := {"plate": Color(0.1, 0.12, 0.16), "blue": Color(0.06, 0.14, 0.34), "exit": Color(0.92, 1.0, 0.94),
		"notice": Color(0.06, 0.06, 0.07), "lamp": Color(0.3, 0.08, 0.06), "paint": Color(0.16, 0.17, 0.16)}
	lab.modulate = ink[style]
	lab.shaded = style != "exit"
	lab.position = Vector3(0, 0, depth * 0.5 + 0.0012)
	add(root, lab, "Text")
	return root


## Writing in blood at `at` (on the wall's surface), facing `yaw`: blood_words, its letters `px` * 4 mm high.
## `mask`: render layers (1 << 15 = only the camcorder's tape). `live`: hidden until the level runs it.
func tp_blood_writing(p: Node3D, nm: String, key: StringName, at: Vector3, yaw: float, px: int, mask: int, live: bool) -> MeshInstance3D:
	return blood_words(p, "Scrawl_" + nm, key, at, yaw, px * 0.004, mask, live)


const BLOOD_DIR := "res://game/assets/made_here/blood/"
var _blood_index: Dictionary = {}


## Writing in blood (an image from tools/make_blood_writing.py, Japanese) on a quad 3 mm off the surface at `at`
## (the middle of the words), facing `yaw`; its letters `em` metres high. Lit by the scene, wet, with drips
## (game/shaders/blood_writing.gdshader). The node is an LPBloodWriting named `nm`, its meta "read_key" = `key`
## (a glance at it shows the translation). `mask`: render layers. `live`: hidden, and run by the level later
## (LPBloodWriting.run). `by_language`: shows the English image when the game is in English (and no read_key).
func blood_words(p: Node3D, nm: String, key: StringName, at: Vector3, yaw: float, em: float, mask: int = 1, live: bool = false, by_language: bool = false) -> MeshInstance3D:
	if _blood_index.is_empty():
		_blood_index = JSON.parse_string(FileAccess.get_file_as_string(BLOOD_DIR + "blood_index.json"))
	var nrm := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)) * Vector3(0, 0, 1)
	var mi := MeshInstance3D.new()
	var ja: Array = _blood_quad(key, "ja", em, nm)
	mi.mesh = ja[0]
	mi.material_override = ja[1]
	mi.position = at + nrm * 0.003
	mi.rotation_degrees = Vector3(0, yaw, 0)
	mi.layers = mask
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cfg := {"run_seconds": clampf(em * 18.0, 5.0, 9.0)}
	if by_language:
		var en: Array = _blood_quad(key, "en", em, nm + "_en")
		cfg["en_mesh"] = en[0]
		cfg["en_material"] = en[1]
	else:
		mi.set_meta(&"read_key", String(key))
	scripted(mi, "res://game/scripts/lp_blood_writing.gd", cfg)
	if live:
		mi.visible = false
		(ja[1] as ShaderMaterial).set_shader_parameter(&"progress", 0.0)
	add(p, mi, nm)
	return mi


## [QuadMesh, ShaderMaterial] for one blood image: the quad sized so its letters are `em` high, its centre offset
## so the node's origin is the middle of the words.
func _blood_quad(key: StringName, lang: String, em: float, nm: String) -> Array:
	var id := "%s_%s" % [key, lang]
	var e: Dictionary = _blood_index[id]
	var s := em / float(e["em"])
	var w := float(e["w"])
	var h := float(e["h"])
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h) * s
	qm.center_offset = Vector3((w * 0.5 - float(e["cx"])) * s, (float(e["cy"]) - h * 0.5) * s, 0.0)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://game/shaders/blood_writing.gdshader")
	sm.set_shader_parameter(&"blood_tex", load(BLOOD_DIR + id + ".png"))
	sm.set_shader_parameter(&"data_tex", load(BLOOD_DIR + id + "_data.png"))
	sm.set_shader_parameter(&"progress", 1.0)
	sm.resource_name = "m_blood_" + nm
	return [qm, sm]


## Japan: the entrance (shoe shelf and slippers, a drinks machine), printed signs on every door, the green
## emergency exit lights, floor numbers on the stairs, notices, the operating lamp, the blood that appears.
func tp_tape_japan() -> void:
	var p := node3d(props, "Japan")
	var top: float
	# the entrance: a shoe shelf with the hospital's slippers, a few pairs left on the floor; the notice above
	var sh := against(p, PH + "painted_wooden_shelves/painted_wooden_shelves.gltf", "ShoeShelf", Vector3(-6 + T * 0.5, 0, 6.9), Vector3(1, 0, 0), 1.05, 1)
	var sb := aabb_of(sh)
	top = sb.end.y
	for i in 3:
		fit(p, PP + "slippers/slippers.glb", "SlippersTop%d" % i, Vector3(sb.get_center().x, top, sb.position.z + 0.2 + i * 0.3), 0.27, 90.0 + i * 6.0)
	for i in 4:
		var tipped := i == 2
		fit(p, PP + "slippers/slippers.glb", "SlippersFloor%d" % i, Vector3(-4.9 + i * 0.36, 0.0, 8.35 + (0.08 if i % 2 == 1 else 0.0)), 0.27,
			180.0 + randf_range(-8.0, 8.0), -1, null, "", Vector3(0, 0, 160.0) if tipped else Vector3.ZERO)
	tp_sign(p, "Notice_slippers", Vector3(-3.4, 1.45, 9 - T * 0.5), 180.0, Vector2(0.42, 0.3), &"tape_sign_slippers", "notice", 1.5)
	# a drinks machine against the lobby's south wall, dead
	var vm := against(p, PP + "vending_machine/vending_machine.glb", "Vending", Vector3(4.3, 0, 9 - T * 0.5), Vector3(0, 0, -1), 1.8, 1)
	vm.name = "Vending"
	# printed signs
	tp_sign(p, "Sign_reception", Vector3(-6 + T * 0.5, 2.42, 2.4), 90.0, Vector2(0.9, 0.22), &"tape_sign_reception", "blue")
	tp_sign(p, "Sign_rooms", Vector3(0, 2.52, T * 0.5), 0.0, Vector2(1.5, 0.22), &"tape_sign_rooms", "blue")
	tp_sign(p, "Sign_nurse", Vector3(0, 2.52, -3 + T * 0.5), 0.0, Vector2(1.5, 0.22), &"tape_sign_nurse", "blue")
	tp_sign(p, "Sign_ward", Vector3(15 + T * 0.5, 2.48, -12.25), 90.0, Vector2(0.8, 0.2), &"tape_sign_ward", "blue")
	tp_sign(p, "Sign_records", Vector3(15 + T * 0.5, 2.48, -23.25), 90.0, Vector2(0.8, 0.2), &"tape_sign_records", "blue")
	tp_sign(p, "Plate_office", Vector3(5.2, 1.75, -20 + T * 0.5), 0.0, Vector2(0.28, 0.1), &"tape_sign_office", "plate")
	tp_sign(p, "Plate_chapel", Vector3(-1.85, 1.75, -20 + T * 0.5), 0.0, Vector2(0.3, 0.1), &"tape_sign_chapel", "plate")
	tp_sign(p, "Plate_store", Vector3(-12.2, 1.75, -18 - T * 0.5), 180.0, Vector2(0.24, 0.1), &"tape_sign_store", "plate")
	tp_sign(p, "Plate_day", Vector3(-6.2, 1.75, -18 - T * 0.5), 180.0, Vector2(0.24, 0.1), &"tape_sign_day", "plate")
	tp_sign(p, "Plate_treat", Vector3(5.2, 1.75, -18 - T * 0.5), 180.0, Vector2(0.24, 0.1), &"tape_sign_treat", "plate")
	tp_sign(p, "Plate_morgue", Vector3(-10.2, TP_BY + 1.7, -31.4 + T * 0.5), 0.0, Vector2(0.26, 0.1), &"tape_sign_morgue", "plate")
	tp_sign(p, "Plate_boiler", Vector3(-2.2, TP_BY + 1.7, -31.4 + T * 0.5), 0.0, Vector2(0.28, 0.1), &"tape_sign_boiler", "plate")
	tp_sign(p, "Plate_theatre", Vector3(4.6, TP_BY + 1.7, -31.4 + T * 0.5), 0.0, Vector2(0.26, 0.1), &"tape_sign_theatre", "plate")
	# the operating lamp over the theatre door: dark until the power comes back
	tp_sign(p, "SurgeryLamp", Vector3(3.6, TP_BY + 2.36, -31.4 + T * 0.5), 0.0, Vector2(0.44, 0.16), &"tape_sign_surgery", "lamp")
	level_cfg["surgery_lamp_path"] = NodePath("Props/Japan/SurgeryLamp")
	# the green emergency exit lights (on their own battery, still glowing)
	tp_sign(p, "Exit_back", Vector3(-15 + T * 0.5, 2.42, -27.5), 90.0, Vector2(0.42, 0.15), &"tape_sign_exit", "exit")
	tp_sign(p, "Exit_stairs", Vector3(-10.0, 2.42, -26 - T * 0.5), 180.0, Vector2(0.5, 0.15), &"tape_sign_exit_stairs", "exit")
	tp_sign(p, "Exit_b1", Vector3(-13.9, TP_BY + 2.25, -31.4 + T * 0.5), 0.0, Vector2(0.42, 0.15), &"tape_sign_exit", "exit")
	var eg := omni2(p, "ExitB1Glow", Vector3(-13.9, TP_BY + 2.1, -31.0), Color(0.3, 1.0, 0.45), 0.25, 2.2)
	eg.shadow_enabled = false
	# floor numbers painted on the stairwell walls
	tp_sign(p, "Floor_1F", Vector3(-15 + T * 0.5, 1.75, -20.55), 90.0, Vector2(0.5, 0.45), &"tape_sign_1f", "paint")
	tp_sign(p, "Floor_B1", Vector3(-15 + T * 0.5, TP_BY + 1.55, -27.6), 90.0, Vector2(0.5, 0.45), &"tape_sign_b1", "paint")
	# notices
	tp_sign(p, "Notice_smoking", Vector3(-6 + T * 0.5, 1.5, 5.7), 90.0, Vector2(0.3, 0.4), &"tape_sign_nosmoking", "notice", -2.0)
	tp_sign(p, "Notice_visiting", Vector3(6 - T * 0.5, 1.5, 0.9), -90.0, Vector2(0.3, 0.4), &"tape_sign_visiting", "notice", 1.0)
	tp_sign(p, "Notice_quiet", Vector3(4.0, 1.5, -T * 0.5), 180.0, Vector2(0.3, 0.4), &"tape_sign_quiet", "notice", 2.5)
	tp_sign(p, "Notice_lightsout", Vector3(9.6, 1.5, -10 - T * 0.5), 180.0, Vector2(0.3, 0.4), &"tape_sign_lightsout", "notice", -1.5)
	tp_sign(p, "Notice_hands", Vector3(-2.4, 1.5, -8.5 + T * 0.5), 0.0, Vector2(0.28, 0.38), &"tape_sign_hands", "notice", 2.0)
	# an old rotary phone on the nurse station's counter
	var c2 := lvl.get_node_or_null("Props/NurseStation/Counter2") as Node3D
	if c2 != null:
		fit(p, SF + "rotary_telephone/scene.gltf", "NursePhone", Vector3(1.75, aabb_of(c2).end.y, -3.85), 0.24, 160.0)
	# blood that appears: on the security office wall after the playback, in B1 when the power comes back
	var w := lvl.get_node("TapeWritings") as Node3D
	tp_blood_writing(w, "SecSaw", &"tape_blood_saw", Vector3(11.6 - T * 0.5, 2.15, 2.5), -90.0, 130, 1, true)
	tp_blood_writing(w, "B1Keep", &"tape_blood_keep", Vector3(5.6, TP_BY + 1.55, -29 - T * 0.5), 180.0, 110, 1, true)
	# and some that has always been there, where the eye can see it: Room 4, over the bed
	tp_blood_writing(w, "Room4", &"tape_scrawl_sleep", Vector3(12.55, 1.85, -8.5 + T * 0.5), 0.0, 80, 1, false)


# ------------------------------------------------------------------------------------------------ round 4

## The hospital's own furniture (the user's downloads of 27 Dec: docs/NEW_ASSETS_27DEC.md "The Tape") and the
## patients still in it (scenery only: they never move from their place or hurt anyone).
const TP_BED := SF + "old_hospital_bed/scene.gltf"  # rusted iron bed, stained mattress (and a plaid blanket)
const TP_BED_PARTS := "mattress_mattress_0|bed_bed_0"  # without the blanket
const TP_BED_SHEET := SF + "old_style_hospital_bed/scene.gltf"  # iron bed in blood-stained sheets
const TP_IV := SF + "iv_stand_and_bag/scene.gltf"
const TP_CURTAIN := SF + "bed_curtain_vital_monitor/scene.gltf"
const TP_MONITOR_PARTS := "defaultMaterial|defaultMaterial2"  # the vital-signs monitor on its stand
const TP_RESTRAINT := SF + "asylum_gurney/scene.gltf"  # a restraint chair with straps
const TP_STRETCHER := SF + "hospital_stretcher/scene.gltf"
const TP_CART := SF + "rusty_medical_cart/scene.gltf"
const TP_OPTABLE := SF + "operating_table/scene.gltf"
const TP_OP_TABLE_PART := "LAMP_LP_LAMP_03_lowLAMP_03polySurface14_Table_0"
const TP_OP_LAMP_PART := "LAMP_LP_LAMP_03_lowLAMP_03polySurface14_LAmp_0"
const TP_MORGUE := SF + "morgue_room/scene.gltf"
const TP_AUTOPSY := SF + "autopsy_lab_assets/scene.gltf"
const TP_KIT := SF + "doctors_office_assets/scene.gltf"
const TP_PILLS := "res://game/assets/itch/codyanka_pills_bottle/pills_bottle.glb"
const TP_JOSH := "res://game/assets/mixamo/josh/josh.glb"
const TP_ZOMBIE := SF + "psx_zombie_xqspx/scene.gltf"
const TP_FS := "res://game/assets/freesound/"
const TP_FAR := 20.0  # the new furniture is not drawn beyond this (frame rate)


## The doctors' office pack's glass cabinet (only its meshes) and its drip stand.
func tp_kit_parts(kind: String) -> String:
	var ids: Array = []
	match kind:
		"cabinet":
			ids = range(24, 61, 2)
		"drip":
			ids = range(4, 23, 2)
		"armband":
			ids = range(106, 117, 2)
		"trays":
			ids = [70, 74, 76, 78]
	var out := PackedStringArray()
	for i: int in ids:
		out.append("Object_%d" % i)
	return "|".join(out)


## A model standing exactly on the floor at `at` (y = the floor), turned `yaw`, `size_m` along `axis` (world axis
## after turning; -1 = its longest side), only the meshes `parts` shown ("" = all). Solid unless `solid` is false.
func tp_stand(p: Node3D, path: String, nm: String, at: Vector3, size_m: float, yaw: float, axis: int = -1, parts: String = "",
		solid: bool = true) -> Node3D:
	var n := _fit_parts(p, path, nm, at + Vector3(0, 0.002, 0), size_m, yaw, axis, parts)
	if parts != "":
		# (only where the model is already opened up to hide its other parts: opening one up saves all its meshes
		# into the level file)
		tp_far(n, TP_FAR)
	if solid:
		var b := aabb_of(n)
		box_body(p, nm + "_Body", b.get_center(), b.size, L_WALL)
	return n


## A hospital bed (2 m long) centred on `at` (y = the floor), its head towards `head` (a unit vector along x or z);
## "sheet" = the bed in stained sheets, "blanket" = the iron bed with its blanket, "bare" = the iron bed with only
## its stained mattress. Solid. Returns the bed.
func tp_bed(p: Node3D, nm: String, at: Vector3, head: Vector3, kind: String) -> Node3D:
	var yaw := rad_to_deg(atan2(-head.x, -head.z))
	var axis := 2 if absf(head.z) > 0.5 else 0
	var path := TP_BED_SHEET if kind == "sheet" else TP_BED
	var parts := TP_BED_PARTS if kind == "bare" else ""
	var length := 2.0 if kind != "blanket" else 2.25
	return tp_stand(p, path, nm, at, length, yaw, axis, parts)


## The top of a bed's mattress (where someone sits).
func tp_mattress_top(bed: Node3D) -> float:
	var m := bed.find_child("mattress_mattress_0", true, false) as MeshInstance3D
	if m == null:
		return aabb_of(bed).end.y - 0.3
	return (m.global_transform * m.mesh.get_aabb()).end.y


## The rusty medical cart (1 m tall) at `at`, turned `yaw`; solid. Returns the height of its top tray.
func tp_cart(p: Node3D, nm: String, at: Vector3, yaw: float) -> float:
	var c := tp_stand(p, TP_CART, nm, at, 1.0, yaw, 1)
	var top := c.find_child("Object_2", true, false) as MeshInstance3D
	return (top.global_transform * top.mesh.get_aabb()).end.y if top != null else aabb_of(c).end.y


## Hide everything under `n` beyond `dist` metres (heavy models in rooms the player is far from).
func tp_far(n: Node3D, dist: float) -> void:
	if n.scene_file_path != "":
		lvl.set_editable_instance(n, true)
	for c: Node in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).visibility_range_end = dist
		(c as GeometryInstance3D).visibility_range_end_margin = 2.0


## The patients' looks: their own skin greyed, and the clothes made a stained linen gown (the old hospital bed's
## mattress cloth, sourced), hard texels like the other figures.
func tp_patient_mats() -> void:
	if hm.has("patient_skin"):
		return
	var j := "res://game/assets/mixamo/josh/josh_Ch10_"
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = tex(j + "1001_Diffuse.png")
	skin.albedo_color = Color(0.72, 0.74, 0.72)
	skin.normal_enabled = true
	skin.normal_texture = tex(j + "1001_Normal.png")
	skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	skin.roughness = 0.85
	hm["patient_skin"] = mat2("m_h_patient_skin", skin)
	var gown := StandardMaterial3D.new()
	gown.albedo_texture = tex(SF + "old_hospital_bed/textures/mattress_baseColor.jpeg")
	gown.albedo_color = Color(0.7, 0.76, 0.74)
	gown.uv1_scale = Vector3(0.55, 0.55, 1.0)
	gown.uv1_offset = Vector3(0.04, 0.04, 0.0)
	gown.normal_enabled = true
	gown.normal_texture = tex(j + "1002_Normal.png")
	gown.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	gown.roughness = 0.95
	hm["patient_gown"] = mat2("m_h_patient_gown", gown)
	var z := StandardMaterial3D.new()
	z.albedo_texture = tex(SF + "psx_zombie_xqspx/textures/Zombie_Material_baseColor.jpeg")
	z.albedo_color = Color(0.62, 0.64, 0.62)
	z.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	z.roughness = 0.95
	hm["patient_psx"] = mat2("m_h_patient_psx", z)


## A patient (Mixamo "Josh" in a grey gown; the model is already real size) standing at `at` (y = where its root
## goes: the floor, or lifted for sitting clips) turned `yaw`, playing `clip` over and over (core
## JHCreatureAnimator). `stump`: bones collapsed to nothing (a lost leg; core JHBonePose stretch). Solid: a box
## `body` (width, height, depth) centred on `body_at` in the patient's own space (none if `body` is zero).
func tp_patient(p: Node3D, nm: String, at: Vector3, yaw: float, clip: StringName, body: Vector3, body_at: Vector3 = Vector3.ZERO,
		stump: Array = []) -> Node3D:
	tp_patient_mats()
	var a := node3d(p, nm, at, yaw)
	instance(a, TP_JOSH, "Model", Vector3.ZERO, 0.0)
	# dressed when the level starts (LPDreamHospital._dress_patients): opening the model up here would copy its
	# mesh and all 27 clips into the level file. Five skinned 50k-triangle figures: no shadows, not drawn far off.
	a.set_meta(&"patient", {"skin": hm["patient_skin"], "gown": hm["patient_gown"], "stump": PackedStringArray(stump)})
	add(a, scripted(Node.new(), "res://addons/jhorror_core/npc/creature_animator.gd", {"idle_clip": clip, "walk_clip": &"", "blend": 0.0}), "Anim")
	if body != Vector3.ZERO:
		box_body(a, "Body", body_at, body, L_WALL)
	return a


## The PS1 zombie (xqspx) as a patient in a gown: sized by its skeleton (`height`), feet on `at`, its Idle clip.
func tp_psx_patient(p: Node3D, nm: String, at: Vector3, yaw: float, height: float) -> Node3D:
	tp_patient_mats()
	var a := node3d(p, nm, at, yaw)
	var m := instance(a, TP_ZOMBIE, "Model", Vector3.ZERO, 0.0)
	a.set_meta(&"patient", {"all": hm["patient_psx"]})  # dressed when the level starts, as tp_patient
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var chain := Transform3D.IDENTITY
	var nd: Node = sk
	while nd != m:
		chain = (nd as Node3D).transform * chain
		nd = nd.get_parent()
	var top := 0.0
	var low := 100.0
	for b in sk.get_bone_count():
		var y := (chain * sk.get_bone_global_rest(b)).origin.y
		top = maxf(top, y)
		low = minf(low, y)
	var k := height / maxf(top, 0.01)
	m.scale = Vector3.ONE * k
	m.position.y = -low * k + 0.02
	add(a, scripted(Node.new(), "res://addons/jhorror_core/npc/creature_animator.gd", {"idle_clip": &"Idle1", "walk_clip": &""}), "Anim")
	box_body(a, "Body", Vector3(0, 0.85, 0), Vector3(0.5, 1.7, 0.45), L_WALL)
	return a


## A sound that plays now and then from `at` (core JHRandomSoundEmitter).
func tp_now_and_then(p: Node3D, nm: String, at: Vector3, streams: Array[AudioStream], db: float, gap: Vector2, reach: float) -> void:
	var s := scripted(AudioStreamPlayer3D.new(), "res://addons/jhorror_core/audio/random_sound_emitter.gd", {"streams": streams,
		"interval_min": gap.x, "interval_max": gap.y, "first_delay": gap.x * 0.5, "volume_variation_db": 3.0}) as AudioStreamPlayer3D
	s.position = at
	s.volume_db = db
	s.unit_size = 1.5
	s.max_distance = reach
	s.bus = &"SFX"
	add(p, s, nm)


## A looping sound at `at`.
func tp_loop_sound(p: Node3D, nm: String, at: Vector3, stream: AudioStream, db: float, unit: float, reach: float, pitch := 1.0) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = stream
	s.pitch_scale = pitch
	s.position = at
	s.volume_db = db
	s.unit_size = unit
	s.max_distance = reach
	s.autoplay = true
	s.bus = &"SFX"
	add(p, s, nm)


## Murmur clips of one made-here voice (`kind`: "mumble" or "hum").
func tp_murmurs(voice: String, kind: String) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	var folder := "res://game/assets/made_here/murmurs/%s/" % voice
	for f: String in DirAccess.get_files_at(folder):
		if f.ends_with(".wav") and f.contains("_%s_" % kind):
			out.append(load(folder + f) as AudioStream)
	return out


## Round 4: the hospital's own things in every room (beds, carts, cabinets and the operating table are put in
## where the rooms are built), and its patients.
func tp_tape_assets() -> void:
	var p := node3d(props, "Hospital")
	var snd := node3d(lvl, "WardSounds")
	# --- the ward: a curtained bed in the north-east corner with its vital-signs monitor (a flat line), drips
	var cb := aabb_of(lvl.get_node("Props/Ward/WardBed2"))
	var parts := PackedStringArray()
	for i in range(3, 31):
		parts.append("defaultMaterial%d" % i)
	var cur := _fit_parts(p, TP_CURTAIN, "WardCurtain", Vector3(cb.get_center().x, 0.2, -16.9), 2.25, 0.0, 1, "|".join(parts))
	cur.scale.x *= 1.55
	var cbx := aabb_of(cur)
	cur.global_position += Vector3(cb.get_center().x - cbx.get_center().x, 0, (-17.88 + cbx.size.z * 0.5) - cbx.get_center().z)
	var mon := tp_stand(p, TP_CURTAIN, "WardMonitor", Vector3(cbx.position.x - 0.32, 0, -17.45), 1.45, 0.0, 1, TP_MONITOR_PARTS)
	tp_loop_sound(snd, "Flatline", aabb_of(mon).get_center() + Vector3(0, 0.4, 0), load(TP_FS + "65401_ekg_flatline/ekg_flatline.ogg"), -20.0, 1.0, 8.0)
	for e: Array in [["IV0", Vector3(9.35, 0, -17.55), 30.0], ["IV1", Vector3(11.75, 0, -10.55), 200.0]]:
		tp_stand(p, TP_IV, e[0], e[1], 1.85, e[2], 1, "", false)
	# --- Room 3: a drip by the bed; Room 4: the monitor at the bed's foot (the heartbeat Room 4 always had)
	tp_stand(p, TP_IV, "IVRoom3", Vector3(5.75, 0, -6.55), 1.85, 120.0, 1, "", false)
	tp_stand(p, TP_CURTAIN, "Room4Monitor", Vector3(13.65, 0, -6.35), 1.45, -90.0, 1, TP_MONITOR_PARTS)
	# --- the treatment room: the drip stand by the examination bed; the restraint chair along the south wall
	tp_stand(p, TP_KIT, "TreatDrip", Vector3(4.15, 0, -11.55), 1.7, 180.0, 1, tp_kit_parts("drip"), false)
	tp_stand(p, TP_RESTRAINT, "RestraintChair", Vector3(2.35, 0, -11.55), 1.85, 0.0, 0)
	# --- the director's office: a second glass cabinet by the north door, his blood-pressure cuff on the desk
	tp_far(against(p, TP_KIT, "OfficeCabinet", Vector3(2.2, 0.01, -26 + T * 0.5), Vector3(0, 0, 1), 1.63, 1, tp_kit_parts("cabinet"), true, -90.0), TP_FAR)
	var desk := lvl.get_node("Props/Office/Desk") as Node3D
	var dt := aabb_of(desk).end.y
	_fit_parts(p, TP_KIT, "OfficeCuff", Vector3(5.75, dt, -22.75), 0.3, 200.0, -1, tp_kit_parts("armband"))
	# --- pill bottles: the nurse station's counter and shelf, Room 2's cabinet, the director's desk
	var c1 := aabb_of(lvl.get_node("Props/NurseStation/Counter1")).end.y
	for e: Array in [["PillsNurse0", Vector3(-0.55, c1, -3.7), 20.0], ["PillsNurse1", Vector3(-0.38, c1, -3.95), 140.0],
			["PillsOffice", Vector3(5.95, dt, -23.75), 70.0]]:
		fit(p, TP_PILLS, e[0], e[1], 0.1, e[2], 1)
	var cab2 := aabb_of(lvl.get_node("Props/Rooms/Room2/Cabinet"))
	fit(p, TP_PILLS, "PillsRoom2", Vector3(cab2.get_center().x, cab2.end.y, cab2.get_center().z), 0.1, 10.0, 1)
	# --- corridor C: a stretcher left along the north wall, a sheet over it
	tp_stand(p, TP_STRETCHER, "Stretcher", Vector3(12.4, 0, -28.4), 2.1, 0.0, 0)
	# --- the morgue: the wall of body drawers (west), the autopsy table with a body under a sheet, the trolley
	var mg := node3d(p, "Morgue")
	var dr := against(mg, TP_MORGUE, "BodyDrawers", Vector3(-15 + T * 0.5, TP_BY, -36.15), Vector3(1, 0, 0), 2.35, 1,
		"Locker_2048_LockerWall_0|Locker_2048_LockerDoors_0")
	tp_far(dr, TP_FAR)
	tp_stand(mg, TP_MORGUE, "AutopsyTable", Vector3(-10.6, TP_BY, -36.1), 2.3, 0.0, 0,
		"AutopsyTable_Walls_Floor_AutopsyTable_0|Body_SmallGroup_0")
	tp_stand(mg, TP_MORGUE, "SurgicalTrolley", Vector3(-11.0, TP_BY, -34.75), 0.85, 90.0, 1,
		"Surgical_Trolley_LargeSet_0|Surgical_Tray_SmallGroup_0|Scissors_SmallGroup_0|Tool_SmallGroup_0")
	tp_stand(mg, TP_MORGUE, "Scales", Vector3(-12.55, TP_BY, -37.4), 0.85, 30.0, 1, "Autopsy_Scales_SmallGroup_0")
	tp_loop_sound(snd, "MorgueDrip", Vector3(-12.0, TP_BY + 2.1, -35.0), load(TP_FS + "166326_water_dripping_echo/water_dripping_echo.wav"), -12.0, 2.0, 14.0)
	# --- the theatre: the surgical lamp over the table (from the ceiling), a standing examination lamp, a drip
	var tl := _fit_parts(p, TP_OPTABLE, "OpLamp", Vector3(5.8, 0, -35.2), 1.35, 90.0, 1, TP_OP_LAMP_PART)
	var lb := aabb_of(tl)
	tl.global_position += Vector3(5.8 - lb.get_center().x, TP_BY + TP_BH - 0.01 - lb.end.y, -35.2 - lb.get_center().z)
	tp_far(tl, 26.0)
	tp_stand(p, TP_AUTOPSY, "ExamLamp", Vector3(7.4, TP_BY, -36.3), 1.6, -60.0, 1,
		"Object_18|Object_20|Object_22|Object_24|Object_26|Object_28|Object_30", false)
	tp_stand(p, TP_IV, "IVTheatre", Vector3(7.0, TP_BY, -33.9), 1.85, 45.0, 1, "", false)
	# --- sounds: the old hospital's room tone around the nurse station, a wheelchair that creaks in the day room
	tp_loop_sound(snd, "RoomTone", Vector3(0.0, 1.5, -5.0), load(TP_FS + "557013_hospital_room_tone/hospital_room_tone.ogg"), -20.0, 3.0, 18.0)
	var sq: Array[AudioStream] = [load(TP_FS + "214879_wheelchair_squeak/wheelchair_squeak.wav") as AudioStream]
	tp_now_and_then(snd, "DayChairSqueak", Vector3(-6.0, 0.5, -16.8), sq, -8.0, Vector2(25.0, 70.0), 12.0)
	tp_patients(snd)
	# the wheelchair patient's jump scare: the ward's wheelchair, facing the doors
	_marker(markers, "WheelchairScareSpot", Vector3(8.0, 0, -14.0), 90.0)
	tp_chair_patient(p, Vector3(8.0, 0, -14.0), 90.0)
	# Room 4's new bed is higher than the old frame: Sayo (on tape) lies on its mattress
	var r4 := lvl.get_node("Props/Rooms/Room4/Bed") as Node3D
	var sayo := lvl.get_node("Scares/TapeSayo") as Node3D
	sayo.position.y = tp_mattress_top(r4) + TP_SAYO_LIFT


## The PS1 horror wheelchair (Jan_Strydom, CC BY; its footrests face +Z) with a patient slumped in it (Josh,
## dressed like the others): when Sora comes close he lurches up out of it at his face, screaming, and drops
## back in (LPDreamHospital._tick_chair_patient). He does not kill.
const TP_WHEELCHAIR := "res://game/assets/sketchfab/horror_wheelchair_ps1/scene.gltf"


func tp_chair_patient(p: Node3D, at: Vector3, yaw: float) -> void:
	var ch := standing(p, TP_WHEELCHAIR, "ScareWheelchair", at, 1.05, yaw, 1)
	var seat := ch.find_child("Seat Bottom_Fabric_0", true, false) as Node3D
	var sb := aabb_of(seat) if seat != null else aabb_of(ch)
	var back := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -1)  # towards the chair's back
	var root := Vector3(sb.get_center().x, sb.end.y - TP_SIT_SEAT, sb.get_center().z) + back * 0.06
	var pat := tp_patient(lvl.get_node("Patients") as Node3D, "ChairPatient", root, yaw, &"Sitting Idle", Vector3.ZERO)
	tp_react(pat, "follow", tp_murmurs("customer_m", "mumble")[0], -8.0, 0.8)
	level_cfg["chair_patient_path"] = lvl.get_path_to(pat)
	level_cfg["chair_path"] = lvl.get_path_to(ch)


## How far above the mattress top Sayo's root lies (she lies on her back; the root is mid-body depth).
const TP_SAYO_LIFT := 0.1


## The patients: rocking on a ward bed, laughing at the day room's dead television, a man in Room 1's corner with
## his face to the wall, one praying in the prayer room, one on Room 2's bed with a leg gone below the knee, and
## the grey one standing over Room 3's bed. Sounds near them: humming, muttering, breathing.
func tp_patients(snd: Node3D) -> void:
	var p := node3d(lvl, "Patients")
	# the ward: on the edge of the south-west bed, facing the room, rocking (Sitting Idle Patient)
	var wb := lvl.get_node("Props/Ward/WardBed3") as Node3D
	var wt := tp_mattress_top(wb)
	var wbb := aabb_of(wb)
	var rocker := tp_patient(p, "Rocker", Vector3(wbb.end.x - 0.28, wt - TP_SIT_SEAT, -11.25), 90.0, &"Sitting Idle Patient",
		Vector3(0.5, 1.0, 0.6), Vector3(0, 0.55, 0.2))
	tp_now_and_then(snd, "RockerHum", rocker.position + Vector3(0, 0.9, 0), tp_murmurs("customer_m", "hum"), -15.0, Vector2(9.0, 20.0), 9.0)
	tp_react(rocker, "rocker", tp_murmurs("customer_m", "hum")[0], -6.0, 0.9, load(KN + "impact_sounds/Audio/impactMetal_heavy_001.ogg"), 0.0)
	# the day room: on a chair before the television (it shows static when it comes on), laughing
	var dp := lvl.get_node("Props/DayRoom") as Node3D
	var ch := standing(dp, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "TVChair", Vector3(-4.95, 0.01, -12.55), 0.8, -90.0, 1)
	var chb := aabb_of(ch)
	var tvp := tp_patient(p, "TVWatcher", Vector3(chb.get_center().x + 0.06, 0.01 + TP_CHAIR_ROOT, -12.55), -90.0, &"Sitting Laughing", Vector3.ZERO)
	tp_now_and_then(snd, "TVMutter", tvp.position + Vector3(0, 1.0, 0), tp_murmurs("customer_m", "mumble"), -14.0, Vector2(7.0, 16.0), 9.0)
	tp_react(tvp, "tv", load(TP_FS + "652992_creepy_girl_laugh/creepy_girl_laugh_cut.ogg"), -2.0, 0.72)
	# Room 1: standing in the corner by the door, face to the wall (behind the open door as you come in)
	var cm := tp_patient(p, "CornerMan", Vector3(-14.56, 0, -3.44), -45.0, &"Sad Idle", Vector3(0.45, 1.75, 0.45), Vector3(0, 0.88, 0))

	tp_react(cm, "corner", load(TP_VOC + "VOC_05.wav"), -10.0, 0.8, load(CREEPY + "strong breathe person.wav"), 0.0, 180.0)
	# the prayer room: kneeling before the altar
	var pr := tp_patient(p, "Praying", Vector3(-3.0, TP_KNEEL_ROOT, -24.2), 180.0, &"Praying", Vector3(0.5, 1.3, 0.7), Vector3(0, 0.65 - TP_KNEEL_ROOT, 0.1))
	tp_now_and_then(snd, "PrayerMutter", pr.position + Vector3(0, 1.1, 0), tp_murmurs("sonoda", "mumble"), -16.0, Vector2(5.0, 12.0), 8.0)
	tp_react(pr, "praying", tp_murmurs("sonoda", "mumble")[0], -6.0, 0.85, load(TP_VOC + "VOC_03.wav"), 0.0)
	# Room 2: sitting on the bed's edge, his left leg gone below the knee (the crutches lean by the door)
	var b2 := lvl.get_node("Props/Rooms/Room2/Bed") as Node3D
	var b2b := aabb_of(b2)
	var ol := tp_patient(p, "OneLeg", Vector3(b2b.get_center().x + 0.25, tp_mattress_top(b2) - TP_SIT_SEAT, b2b.end.z - 0.3), 0.0, &"Sitting Idle",
		Vector3(0.5, 1.0, 0.6), Vector3(0, 0.55, 0.2), ["mixamorig_LeftLeg", "mixamorig_LeftFoot", "mixamorig_LeftToeBase"])
	tp_react(ol, "follow", load(TP_FS + "172738_crying_woman/crying_woman.wav"), -6.0, 0.78)
	# Room 3: the grey one, standing over the bed
	var gr := tp_psx_patient(p, "Grey", Vector3(8.45, 0, -6.1), -110.0, 1.7)
	tp_react(gr, "follow", load(TP_FS + "369294_creepy_breathing/creepy_breathing.wav"), -6.0, 0.75)
	# every patient breathes, heavy and wet, loud enough to hear down the corridor before you see them; two sob
	# (the user: "breathing heavier so I can hear them from far away, some crying"). Each a little different
	# in pitch so they are told apart by ear.
	var breath := load(TP_FS + "369294_creepy_breathing/creepy_breathing.wav") as AudioStream
	var cry := load(TP_FS + "172738_crying_woman/crying_woman.wav") as AudioStream
	for b: Array in [[rocker, "RockerBreath", 1.0, breath, 0.82], [tvp, "TVBreath", 1.05, breath, 0.95], [cm, "CornerBreath", 1.55, breath, 0.74],
			[pr, "PrayerBreath", 1.0, breath, 0.88], [gr, "GreyBreath", 1.55, breath, 0.68], [ol, "OneLegSob", 1.05, cry, 0.8],
			[rocker, "RockerSob", 1.0, cry, 0.9]]:
		var who := b[0] as Node3D
		var at := who.position + Vector3(0, float(b[2]), 0)
		if b[3] == cry:  # the sobbing clip does not loop: it comes back every few seconds
			tp_now_and_then(snd, String(b[1]), at, [cry] as Array[AudioStream], -3.0, Vector2(3.0, 9.0), 24.0)
		else:
			tp_loop_sound(snd, String(b[1]), at, breath, -6.0, 3.0, 24.0, float(b[4]))


## Makes a patient notice Sora (LPPatientReact: head follows in jerks, a close loop that swells, a twitch when
## passed close, and one behaviour per `mode`).
func tp_react(pat: Node3D, mode: String, close: AudioStream, close_db: float, pitch: float, react: AudioStream = null,
		react_db: float = -2.0, max_turn: float = 80.0) -> void:
	add(pat, scripted(Node3D.new(), "res://game/scripts/lp_patient_react.gd", {"mode": mode, "close_sound": close,
		"close_db": close_db, "close_pitch": pitch, "react_sound": react, "react_db": react_db, "max_turn": max_turn,
		"twitch_sound": load(CREEPY + "strong breathe person.wav")}), "React")


## Mixamo's sitting clips: the root sits this far under the seat (the hips ride about 0.42 m over the root, the
## thighs' undersides 0.3); the feet reach 0.15 m under the root.
const TP_SIT_SEAT := 0.3
const TP_CHAIR_ROOT := 0.13
## The praying clip kneels with its toes 0.1 m under the root.
const TP_KNEEL_ROOT := 0.1
