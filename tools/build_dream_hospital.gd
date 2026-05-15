extends "res://tools/build_night_walk.gd"
## Builds the dream "The tape" (game/levels/dreams/hospital.tscn): the last night of the urban explorer whose
## camcorder Haru took home. An abandoned hospital, pitch dark; the explorer films three shots for a video
## (the reception, Room 4, the ward) while the thing in the doctor's coat walks the corridors; then out
## through the back door. Room shell (walls, floor, ceiling) from sourced textures; every prop is a sourced
## model (Poly Haven CC0, Sketchfab metal locker, vinrax scientist as the doctor).
## Run: tools\godot.cmd --headless --path . -s res://tools/build_dream_hospital.gd

const OUT_H := "res://game/levels/dreams/hospital.tscn"
const DIR_H := "res://game/levels/dreams/hospital/"
const DATA_H := "res://game/data/dreams/hospital/"
const H := 2.9  # ceiling height
const T := 0.2  # wall thickness

var hm: Dictionary = {}  # materials
var props: Node3D
var hunt_points: Node3D
var cps: Node3D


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
	cps = node3d(lvl, "Checkpoints")
	_hmats()
	_shell()
	_lobby()
	_rooms()
	_nurse_station()
	_ward_and_records()
	_back_corridor_exit()
	_lockers()
	_lights_env()
	_sounds_h()
	_waypoints()
	var doctor := _doctor()
	_zones_h()
	_systems_h(doctor)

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


# Plan (metres; x east, z south; the explorer comes in at the south):
#   lobby x -6..6, z 0..9 | corridor A x -15..18, z -3..0 | rooms 1-4 and the nurse station north of it
#   (z -8.5..-3) | corridor B x 15..18, z -29..-3 | ward x 7..15, z -18..-10 | records x 7..15, z -26..-20
#   | back corridor C x -6..18, z -29..-26, the back door at its west end.
func _shell() -> void:
	var s := node3d(lvl, "Shell")
	slab(s, "Floor", Vector3(-15.2, -0.1, -29.2), Vector3(18.2, 0.0, 9.2), hm["floor"])
	slab(s, "Ceiling", Vector3(-15.2, H, -29.2), Vector3(18.2, H + 0.15, 9.2), hm["ceiling"], false)
	# lobby
	hwall("LobbyS", -6, 9, 6, 9)
	hwall("LobbyW", -6, 0, -6, 9)
	hwall("LobbyE", 6, 0, 6, 9)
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
	# corridor B (doors to the ward and to records in its west wall)
	hwall("CorrBW1", 15, -11.5, 15, -3)
	hwall("CorrBW2", 15, -22.5, 15, -13)
	hwall("CorrBW3", 15, -26, 15, -24)
	hwall("CorrBE", 18, -29, 18, 0)
	# ward
	hwall("WardN", 7, -18, 15, -18, hm["tiles"])
	hwall("WardS", 7, -10, 15, -10, hm["tiles"])
	hwall("WardW", 7, -18, 7, -10, hm["tiles"])
	# records
	hwall("RecN", 7, -20, 15, -20)
	hwall("RecW", 7, -26, 7, -20)
	# back corridor C
	hwall("CorrCS", -6, -26, 15, -26)
	hwall("CorrCN", -6, -29, 18, -29)
	hwall("CorrCW", -6, -29, -6, -26)


func _lobby() -> void:
	var p := node3d(props, "Lobby")
	# the way in: the front doors, chained shut behind the explorer
	against(p, SF + "house_entrance_door/scene.gltf", "FrontDoorL", Vector3(-0.55, 0, 9 - T * 0.5), Vector3(0, 0, -1), 2.1, 1, "", false)
	against(p, SF + "house_entrance_door/scene.gltf", "FrontDoorR", Vector3(0.55, 0, 9 - T * 0.5), Vector3(0, 0, -1), 2.1, 1, "", false)
	# reception desk, a shelf of files behind it, papers left on it
	var desk := standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "Reception", Vector3(-3.4, 0, 2.6), 0.76, 180.0, 1)
	var top := aabb_of(desk).end.y
	fit(p, PH + "office_notepads/office_notepads.gltf", "Notepads", Vector3(-3.0, top, 2.5), 0.3, 20.0)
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
		note(r, "Note_room_plate_%d" % n, Vector3(cx + 0.85, 1.75, -3 + T * 0.5 + 0.002), 0.0, Vector2(0.22, 0.14), StringName("room_plate_%d" % n), 60, 0.0)
		# the bed against the back wall, a cabinet beside it
		standing(r, PH + "old_bed_frame/old_bed_frame.gltf", "Bed", Vector3(cx - 0.6, 0, -7.4), 2.0, 90.0 if n != 3 else 75.0, -1)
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
	standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "Counter1", Vector3(-1.2, 0, -3.9), 0.76, 0.0, 1)
	standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "Counter2", Vector3(1.2, 0, -3.9), 0.76, 0.0, 1)
	against(p, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "Shelf", Vector3(-2.5, 0, -8.5 + T * 0.5), Vector3(0, 0, 1), 1.8, 1)
	against(p, PH + "drawer_cabinet/drawer_cabinet.gltf", "Cabinet", Vector3(2.6, 0, -8.5 + T * 0.5), Vector3(0, 0, 1), 0.8, 1)
	fit(p, PH + "chemistry_set/chemistry_set.gltf", "Bottles", Vector3(1.4, 0.76, -3.9), 0.4, 10.0)
	fit(p, PH + "medical_box/medical_box.gltf", "MedBox", Vector3(-1.0, 0.76, -3.8), 0.35, -20.0)
	standing(p, PH + "industrial_storage_cart/industrial_storage_cart.gltf", "Cart", Vector3(3.6, 0, -6.4), 1.0, 70.0, 1)
	standing(p, PH + "metal_stool_01/metal_stool_01.gltf", "Stool", Vector3(-0.6, 0, -5.0), 0.55, 0.0, 1)
	_battery(p, "Battery0", Vector3(-2.5, 0.92, -8.05))
	_marker(cps, "Nurse", Vector3(0, 0, -1.5), 90.0)


func _ward_and_records() -> void:
	var p := node3d(props, "Ward")
	for i in 6:
		var row := i / 3
		var x := 8.4 + (i % 3) * 2.4
		standing(p, PH + "old_bed_frame/old_bed_frame.gltf", "WardBed%d" % i, Vector3(x, 0, -17.0 if row == 0 else -11.0), 2.0, 0.0, -1)
	standing(p, PH + "industrial_storage_cart/industrial_storage_cart.gltf", "Cart", Vector3(13.6, 0, -14.6), 1.0, 10.0, 1)
	standing(p, PH + "wheelchair_01/wheelchair_01.gltf", "Wheelchair", Vector3(8.0, 0, -14.0), 0.95, -60.0, 1)
	_battery(p, "Battery1", Vector3(13.6, 1.05, -14.6))
	_film(p, "ward", Vector3(10.8, 1.0, -14.0), &"film_tape_ward", &"tape_filmed_ward", 9.0)
	var r := node3d(props, "Records")
	for i in 3:
		standing(r, PH + "steel_frame_shelves_01/steel_frame_shelves_01.gltf", "RecShelf%d" % i, Vector3(8.6 + i * 2.0, 0, -24.6), 1.9, 0.0, 1)
		fit(r, PH + "cardboard_box_01/cardboard_box_01.gltf", "RecBox%d" % i, Vector3(9.2 + i * 2.0, 0, -21.0), 0.42, 25.0 * i)
	standing(r, PH + "metal_office_desk/metal_office_desk.gltf", "RecDesk", Vector3(13.2, 0, -21.4), 0.76, 90.0, 1)
	fit(r, PH + "binder_notebook/binder_notebook.gltf", "File", Vector3(13.1, 0.76, -21.4), 0.3, 10.0)
	var fu := use_body(it_root, "PatientFileUse", Vector3(13.1, 0.85, -21.4), Vector3(0.45, 0.2, 0.4))
	interact(fu, "Read", {"prompt_key": &"prompt_read_file", "thought_key": &"thought_tape_file", "thought_seconds": 5.0,
		"use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	_marker(cps, "CorridorB", Vector3(16.5, 0, -6.0), 180.0)


func _back_corridor_exit() -> void:
	var p := node3d(props, "Back")
	# the back door at the west end, a green exit glow over it
	against(p, SF + "house_entrance_door/scene.gltf", "BackDoor", Vector3(-6 + T * 0.5, 0, -27.5), Vector3(1, 0, 0), 2.1, 1, "", false)
	omni2(p, "ExitGlow", Vector3(-5.6, 2.5, -27.5), Color(0.3, 1.0, 0.45), 0.5, 3.0)
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "Bin", Vector3(2.0, 0, -28.4), 0.65, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	for i in 2:
		fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % i, Vector3(6.0 + i * 0.6, 0, -28.5), 0.45, 30.0 * i)
	_marker(cps, "Records", Vector3(16.5, 0, -24.0), 180.0)


## Lockers to hide in (JHHideSpot): along corridor A and B and the back corridor.
func _lockers() -> void:
	var p := node3d(props, "Lockers")
	var spots := [[Vector3(-9.0, 0, -T * 0.5), Vector3(0, 0, -1)], [Vector3(9.5, 0, -T * 0.5), Vector3(0, 0, -1)],
		[Vector3(18 - T * 0.5, 0, -15.5), Vector3(-1, 0, 0)], [Vector3(3.0, 0, -29 + T * 0.5), Vector3(0, 0, 1)]]
	for i in spots.size():
		var at: Vector3 = spots[i][0]
		var nrm: Vector3 = spots[i][1]
		var hs := node3d(p, "HideLocker%d" % i)
		var lk := against(hs, SF + "metal_locker/scene.gltf", "Locker", at, nrm, 1.9, 1)
		var b := aabb_of(lk)
		var yaw := rad_to_deg(atan2(nrm.x, nrm.z))
		# inside: in the locker, looking out through its door; out: just in front of it
		var inside := b.get_center()
		inside.y = 0.05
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


func _film(p: Node3D, id: String, at: Vector3, label: StringName, flag: StringName, dist: float) -> void:
	var f := Node3D.new()
	f.position = at
	add(p, scripted(f, "res://addons/jhorror_core/player/film_target.gd", {"id": StringName(id), "label_key": label, "set_flag": flag,
		"max_distance": dist, "hold_seconds": 2.2, "done_sound": sfx(KN + "interface_sounds/Audio/confirmation_002.ogg")}), "Film_" + id)


func _battery(p: Node3D, nm: String, at: Vector3) -> void:
	var g := gate(p, nm, [], ["tape_" + nm.to_lower()])
	# no battery model exists: a small old torch (Poly Haven) lies there, its batteries are what she takes
	fit(g, PH + "vintage_flashlight/vintage_flashlight.gltf", "Model", at, 0.16, 70.0, -1, null, "", Vector3(0, 0, 90))
	var u := use_body(it_root, nm + "Use", at + Vector3(0, 0.05, 0), Vector3(0.3, 0.2, 0.3))
	interact(u, "Take", {"prompt_key": &"prompt_take_battery", "forbid_flags": PackedStringArray(["tape_" + nm.to_lower()]),
		"set_flags": PackedStringArray(["tape_" + nm.to_lower()]), "emit_event": &"tape_battery", "use_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg")})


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


func _waypoints() -> void:
	var pts := {
		"A1": Vector3(-12.5, 0, -1.5), "A2": Vector3(-7.5, 0, -1.5), "A3": Vector3(0, 0, -1.5), "A4": Vector3(7.5, 0, -1.5),
		"A5": Vector3(12.5, 0, -1.5), "A6": Vector3(16.5, 0, -1.5),
		"R1": Vector3(-12.5, 0, -5.5), "R2": Vector3(-7.5, 0, -5.5), "R3": Vector3(7.5, 0, -5.5), "R4": Vector3(12.5, 0, -5.5),
		"N1": Vector3(0, 0, -6.0), "L1": Vector3(0, 0, 3.0), "L2": Vector3(-3.0, 0, 5.5), "L3": Vector3(3.0, 0, 6.5),
		"B1": Vector3(16.5, 0, -8.0), "B2": Vector3(16.5, 0, -12.25), "B3": Vector3(16.5, 0, -17.5), "B4": Vector3(16.5, 0, -23.25),
		"B5": Vector3(16.5, 0, -27.5),
		"W1": Vector3(13.4, 0, -12.25), "W2": Vector3(10.8, 0, -14.0), "W3": Vector3(8.2, 0, -14.0),
		"D1": Vector3(13.4, 0, -23.25), "D2": Vector3(10.6, 0, -22.4),
		"C1": Vector3(10.0, 0, -27.5), "C2": Vector3(3.0, 0, -27.5), "C3": Vector3(-4.0, 0, -27.5),
	}
	for k: String in pts:
		_marker(hunt_points, k, pts[k], 0.0)


## The thing in the doctor's coat: too tall, its neck broken over, arms too long. It is not there until
## Room 4 has been filmed; then it walks the corridors (core JHNoiseHunter, JHWalkCycle).
func _doctor() -> Node3D:
	var ppl := node3d(lvl, "People")
	var d := node3d(ppl, "Doctor", Vector3(16.5, 0, -20.0), 180.0)
	var model := vx_figure(d, "scientist_psx/scene.gltf", 2.15, Color(0.62, 0.62, 0.58), CUSTODIAN_POSE, 1, false, "", CUSTODIAN_STRETCH)
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var wc := scripted(SkeletonModifier3D.new(), "res://addons/jhorror_core/npc/walk_cycle.gd", {"thigh_l": "thigh_l", "thigh_r": "thigh_r",
		"shin_l": "calf_l", "shin_r": "calf_r", "arm_l": "upper_arm_l", "arm_r": "upper_arm_r", "hips": "hips", "leg_swing": 22.0,
		"knee_bend": 30.0, "arm_swing": 10.0, "stride_length": 1.6})
	add(sk, wc, "Walk")
	setp(wc, "facing_node", wc.get_path_to(d))
	var steps: Array[AudioStream] = []
	for i in 5:
		steps.append(sfx(KN + "impact_sounds/Audio/footstep_concrete_00%d.ogg" % i))
	scripted(d, "res://addons/jhorror_core/npc/noise_hunter.gd", {"waypoints_root": d.get_path_to(hunt_points), "step_sounds": steps,
		"step_interval": 0.7, "chase_sound": load("res://game/assets/itch/threshold/STING/STING_08.wav"),
		"breath_loop": load(CREEPY + "demon breathing.wav"), "alert_sound": load(CREEPY + "strong breathe person.wav"),
		"eye_height": 2.0, "patrol_speed": 0.8, "investigate_speed": 1.3, "chase_speed": 2.35})
	return d


func _zones_h() -> void:
	var z := node3d(lvl, "Zones")
	zone2(z, "cp_Nurse", Vector3(-4, 0, -3), Vector3(4, 2.5, 0))
	zone2(z, "cp_CorridorB", Vector3(15, 0, -9), Vector3(18, 2.5, -3))
	zone2(z, "cp_Records", Vector3(15, 0, -26), Vector3(18, 2.5, -21))
	zone2(z, "tape_exit", Vector3(-6, 0, -29), Vector3(-4.6, 2.5, -26))
	zone2(z, "tape_corridor_c", Vector3(-6, 0, -29), Vector3(14, 2.5, -26))


func _systems_h(doctor: Node3D) -> void:
	var start := markers.get_node("Start") as Node3D
	var player := instance(lvl, "res://addons/jhorror_core/player/fp_player.tscn", "Player", start.position, 0.0)
	player.rotation = start.rotation
	lvl.set_editable_instance(player, true)
	player_cfg = {"phone_light_flag": &"tape_no_phone"}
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
	level_cfg["catch_sounds"] = [load(CREEPY + "scary impact.wav"), load("res://game/assets/itch/threshold/HIT/HIT_06.wav"),
		load("res://game/assets/itch/threshold/STING/STING_08.wav")] as Array[AudioStream]
	level_cfg["doctor_path"] = lvl.get_path_to(doctor)
	level_cfg["wake_sound"] = load("res://game/assets/itch/threshold/STING/STING_03.wav")
