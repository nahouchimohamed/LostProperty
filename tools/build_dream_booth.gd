extends "res://tools/build_dream_hospital.gd"
## Builds the dream "The radio" (game/levels/dreams/booth.tscn): the night guard Okabe's last shift in the
## booth of an underground car park, 02:00 to 05:00. Six cameras on two old monitors; a woman who is on a
## different camera every time he looks, coming closer; a floodlight on each camera that drives her back but
## needs time to cool; when she reaches the booth glass: lamp off, keep still. At 03:20 the power goes: out
## with the torch to the breaker by the lift (and a spare fuse from the maintenance locker on the far side)
## while she moves through the dark whenever he isn't looking. After that the cameras die one by one. At five
## the shutter at the top of the ramp opens and he has to walk out, looking back. The radio talks to him all
## night; the papers in the booth and on the level tell who it really is. Room shell from sourced textures;
## props are sourced models (Poly Haven CC0, Sketchfab car pack and locker, the Mixamo Zombiegirl as the woman).
## Run: tools\godot.cmd --headless --path . -s res://tools/build_dream_booth.gd

const OUT_B := "res://game/levels/dreams/booth.tscn"
const DIR_B := "res://game/levels/dreams/booth/"
const DATA_B := "res://game/data/dreams/booth/"
const HB := 2.8  # car park ceiling
const BOOTH_X0 := -2.0
const BOOTH_X1 := 2.0
const BOOTH_Z0 := 3.0  # its glass front, facing the car park (north)
const BOOTH_Z1 := 7.0
const BOOTH_H := 2.5
const L_CAM_ONLY := 20  # render layer seen only by the security cameras
const L_CAM_MODELS := 18  # the camera models: eyes only
const RAMP_END := -42.0  # the street end of the ramp, behind the shutter
const SHUTTER_Z := -36.0
const LIFT_Z := -4.0
const FONT_JP := "res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf"
const FONT_HAND := "res://game/assets/googlefonts/yomogi/Yomogi-Regular.ttf"
const B3Y := -3.2  # the floor of B3, the store under the car park
const B3C := -0.45  # its ceiling
const L_B3 := 11  # render layer of everything down there (the car park lights leave it alone)
const STAIR_X := 16.75  # the stair door in the south wall (1 m wide)
const RD_DOOR_M := "res://game/assets/sketchfab/house_entrance_door/scene.gltf"
const RD_LEAF := "Object_12|Object_7|Object_14|Object_16"  # the door model's leaf and handles, without its frame
## Facings of the models down in B3 (degrees of yaw; checked in screenshots).
const CHAIR_W := -90.0  # a wheelchair facing west (the model faces +Z)
const CHAIR_N := 180.0  # facing north
const BED_YAW := 90.0  # head against the west wall
const DESK_YAW := 0.0
const KEEPER_FACE_S := 0.0  # the Custodian facing south
const KEEPER_FACE_N := 180.0

var feeds_b: Array[SubViewport] = []
var floods: Array[Node3D] = []
var stages: Node3D
var rd_fonts: Dictionary = {}


func _build() -> void:
	rd_load_strings()
	mat_dir = DIR_B
	data_dir = DATA_B
	for d: String in [DIR_B + "materials", DIR_B + "sfx", DATA_B]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	lvl = Node3D.new()
	lvl.name = "DreamBooth"
	get_root().add_child(lvl)
	placeholder_mat = load(DIR + "materials/m_placeholder.tres")
	markers = node3d(lvl, "Markers")
	it_root = node3d(lvl, "Interactables")
	props = node3d(lvl, "Props")
	cps = node3d(lvl, "Checkpoints")
	stages = node3d(lvl, "Stages")
	_bmats()
	_park_shell()
	_lift()
	_ramp()
	_bays_and_cars()
	_booth()
	_park_props()
	_far_side()
	rd_japan()
	rd_assets()
	_park_lights()
	_cams()
	rd_stairs()
	rd_b3()
	rd_keeper()
	var woman := _woman()
	var behind := _behind_figure()
	var other := _other_figure()
	_sounds_b()
	_zones_b()
	_systems_b(woman, behind, other)
	rd_light_masks()
	rd_read_keys()

	# notes lying in the level look like the note in the hand (paper, hand, ink: the lore styles)
	lore_papers({"B3/Stock/Nook/KeptTag/Paper": "radio_kept", "Props/Clutter/Note_notice": "radio_notice",
		"Props/Clutter/Note_clipping": "radio_news", "Booth/Note_booth_rules": "radio_rules",
		"Booth/Log": "radio_log", "Booth/Note_letter": "radio_letter"})

	get_root().remove_child(lvl)
	for e: Array in pending:
		var n: Node = e[0]
		n.set_script(load(e[1]))
		for k: String in e[2]:
			typed_assign(n, k, e[2][k])
	lvl.set_script(load("res://game/scripts/dream_booth.gd"))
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
	err = ResourceSaver.save(ps, OUT_B)
	print("saved ", OUT_B, " err=", err)
	print("placeholders: ", ", ".join(made_placeholders))
	lvl.free()
	quit()


func _bmats() -> void:
	hm["floor"] = pbr2("m_b_floor", PH + "garage_floor/", "garage_floor", 0.3, Color(0.62, 0.62, 0.6))
	hm["wall"] = pbr2("m_b_wall", PH + "painted_concrete/", "painted_concrete", 0.35, Color(0.66, 0.68, 0.64))
	hm["pillar"] = pbr2("m_b_pillar", PH + "rough_concrete/", "rough_concrete", 0.5, Color(0.6, 0.6, 0.58))
	hm["ceiling"] = pbr2("m_b_ceiling", PH + "rough_concrete/", "rough_concrete", 0.4, Color(0.36, 0.36, 0.35))
	hm["trim"] = flat2("m_b_stripe", Color(0.78, 0.66, 0.16), 0.7)  # the yellow band on pillars and walls
	hm["paint"] = flat2("m_b_paint", Color(0.82, 0.82, 0.78), 0.8)  # bay lines
	hm["booth"] = pbr2("m_b_booth", PH + "painted_concrete/", "painted_concrete", 0.6, Color(0.5, 0.56, 0.6))
	hm["lift"] = pbr2("m_b_lift", PH + "rusty_metal_02/", "rusty_metal_02", 0.7, Color(0.62, 0.6, 0.56))
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.55, 0.65, 0.66, 0.13)
	g.roughness = 0.35  # rough enough that lamps do not show as floating dots on it
	g.metallic = 0.1
	hm["glass"] = mat2("m_b_glass", g)
	mats["paper"] = flat2("m_b_paper", Color(0.82, 0.8, 0.72), 0.95)


# Plan (metres; x east, z south): car park x -20..20, z -30..10, ceiling 2.8. The booth x -2..2, z 3..7
# by the way out (south), its glass front looking north over the bays. Pillars on an 8 m grid. The ramp up
# at the north-west corner (shutter at z -36); the lift door in the west wall.
func _park_shell() -> void:
	var s := node3d(lvl, "Shell")
	slab(s, "Floor", Vector3(-20.2, -0.1, RAMP_END - 0.2), Vector3(20.2, 0.0, 10.2), hm["floor"])
	slab(s, "Ceiling", Vector3(-20.2, HB, SHUTTER_Z - 0.2), Vector3(20.2, HB + 0.2, 10.2), hm["ceiling"], false)
	slab(s, "WallS", Vector3(-20.2, 0, 10.0), Vector3(STAIR_X - 0.5, HB, 10.2), hm["wall"])
	slab(s, "WallS2", Vector3(STAIR_X + 0.5, 0, 10.0), Vector3(20.2, HB, 10.2), hm["wall"])
	slab(s, "WallSHead", Vector3(STAIR_X - 0.5, 2.1, 10.0), Vector3(STAIR_X + 0.5, HB, 10.2), hm["wall"])
	slab(s, "WallE", Vector3(20.0, 0, -30.0), Vector3(20.2, HB, 10.0), hm["wall"])
	slab(s, "WallN1", Vector3(-20.2, 0, -30.2), Vector3(-18.0, HB, -30.0), hm["wall"])
	slab(s, "WallN2", Vector3(-14.0, 0, -30.2), Vector3(20.2, HB, -30.0), hm["wall"])
	# yellow band along the walls at knee height (the west one is split round the lift in _lift)
	for w: Array in [["BandS", Vector3(-20, 0.55, 9.98), Vector3(STAIR_X - 0.56, 0.75, 10.0)], ["BandS2", Vector3(STAIR_X + 0.56, 0.55, 9.98), Vector3(20, 0.75, 10.0)],
			["BandE", Vector3(19.98, 0.55, -30), Vector3(20.0, 0.75, 10)], ["BandN", Vector3(-14, 0.55, -30.0), Vector3(20, 0.75, -29.98)]]:
		slab(s, w[0], w[1], w[2], hm["trim"], false)
	# pillars, each with a yellow band and its grid name painted on
	for x: float in [-12.0, -4.0, 4.0, 12.0]:
		for z: float in [-22.0, -14.0, -6.0]:
			var nm := "Pillar_%d_%d" % [int(x), int(-z)]
			# a column from the parking garage piece (stained foot, chamfered head), 0.6 m square, floor to ceiling
			rd_post(s, nm, Vector3(x, 0, z), Vector3(0.6, HB, 0.6))
			slab(s, nm + "Band", Vector3(x - 0.31, 0.9, z - 0.31), Vector3(x + 0.31, 1.25, z + 0.31), hm["trim"], false)
			var tag := "%s%d" % [["A", "B", "C", "D"][[-12.0, -4.0, 4.0, 12.0].find(x)], [-22.0, -14.0, -6.0].find(z) + 1]
			_paint(s, nm + "Name", tag, Vector3(x, 1.7, z + 0.305), 0.0, 90)
			_paint(s, nm + "NameN", tag, Vector3(x, 1.7, z - 0.305), 180.0, 90)
	_paint(s, "RampSign", "↑ EXIT  出口", Vector3(-16.0, 2.2, -29.98), 0.0, 70)
	_paint(s, "LevelSign", "B2", Vector3(19.98, 1.7, -2.0), -90.0, 160)
	_paint(s, "HospitalSign", "影原総合病院　地下駐車場", Vector3(19.98, 2.25, -2.0), -90.0, 44)
	_paint(s, "HospitalSignN", "影原総合病院　地下駐車場　B2", Vector3(-1.0, 2.3, -29.98), 0.0, 52)
	_paint(s, "StairSign", "非常階段　B3 ↓", Vector3(STAIR_X, 2.3, 9.98), 180.0, 46)


## Paint on a wall or pillar (stencilled letters: a Label3D, not a prop).
func _paint(parent: Node3D, nm: String, text: String, at: Vector3, yaw: float, px: int) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load(FONT_JP)
	l.font_size = px
	l.pixel_size = 0.004
	l.modulate = Color(0.85, 0.85, 0.8, 0.85)
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.position = at
	l.rotation_degrees = Vector3(0, yaw, 0)
	add(parent, l, nm)
	return l


## A door model put under a pivot at its hinge edge, so the script can swing it (rotation.y of the pivot).
## `hinge_low`: the hinge is on the door's low-x (or low-z) end.
func _hinge(parent: Node3D, nm: String, door: Node3D, body: Node3D, along_x: bool, hinge_low: bool) -> Node3D:
	var b := aabb_of(door)
	var hx := (b.position.x if hinge_low else b.end.x) if along_x else b.get_center().x
	var hz := b.get_center().z if along_x else (b.position.z if hinge_low else b.end.z)
	var pv := node3d(parent, nm, Vector3(hx, 0, hz), 0.0)
	door.reparent(pv, true)
	own(door)
	if body != null:
		body.reparent(pv, true)
		own(body)
	return pv


## The lift: a door in the west wall with a small lit car behind it (it opens by itself).
func _lift() -> void:
	var s := lvl.get_node("Shell") as Node3D
	var p := node3d(props, "Lift")
	# the frame fills the opening in the 0.2 m wall (flush with both faces); only the leaf swings
	var dd := door_in_gap(p, "LiftDoor", Vector3(-20.1, 0, LIFT_Z), Vector3(1, 0, 0), Vector3(0.96, 2.1, 0.2))
	var door := dd[1]
	var db := aabb_of(dd[0])
	var z0 := db.position.z
	var z1 := db.end.z
	var top := db.end.y
	var lb := aabb_of(door)
	var col := box_body(p, "LiftDoorCol", lb.get_center(), lb.size, L_WALL)
	# an old goods lift's swing door: ribbed steel gone dull, a rusted green frame
	for n: Node3D in dd:
		rd_skin_door(n, "lift", ["worn_corrugated_iron", 0.9, Color(0.5, 0.5, 0.47)], ["green_metal_rust", 1.2, Color(0.42, 0.46, 0.4)])
	_hinge(p, "LiftPivot", door, col, false, true)
	# the west wall round the opening, and the yellow band
	slab(s, "WallW1", Vector3(-20.2, 0, -30.0), Vector3(-20.0, HB, z0), hm["wall"])
	slab(s, "WallW2", Vector3(-20.2, 0, z1), Vector3(-20.0, HB, 10.0), hm["wall"])
	slab(s, "WallWHead", Vector3(-20.2, top, z0), Vector3(-20.0, HB, z1), hm["wall"])
	slab(s, "BandW1", Vector3(-20.0, 0.55, -30.0), Vector3(-19.98, 0.75, z0 - 0.02), hm["trim"], false)
	slab(s, "BandW2", Vector3(-20.0, 0.55, z1 + 0.02), Vector3(-19.98, 0.75, 10.0), hm["trim"], false)
	# the lift car: rusted metal box behind the door
	var cz0 := z0 - 0.35
	var cz1 := z1 + 0.35
	slab(s, "LiftFloor", Vector3(-22.4, -0.1, cz0), Vector3(-20.2, 0.0, cz1), hm["lift"])
	slab(s, "LiftCeil", Vector3(-22.4, 2.4, cz0), Vector3(-20.2, 2.5, cz1), hm["lift"], false)
	slab(s, "LiftBack", Vector3(-22.6, 0, cz0), Vector3(-22.4, 2.5, cz1), hm["lift"])
	slab(s, "LiftSideN", Vector3(-22.4, 0, cz0 - 0.2), Vector3(-20.2, 2.5, cz0), hm["lift"])
	slab(s, "LiftSideS", Vector3(-22.4, 0, cz1), Vector3(-20.2, 2.5, cz1 + 0.2), hm["lift"])
	omni2(p, "LiftLight", Vector3(-21.3, 2.2, LIFT_Z), Color(0.95, 0.9, 0.75), 0.0, 4.0)
	_paint(s, "LiftSign", "荷物用エレベーター", Vector3(-19.98, 2.45, LIFT_Z), 90.0, 50)
	level_cfg["lift_pivot"] = "Props/Lift/LiftPivot"
	level_cfg["lift_light"] = "Props/Lift/LiftLight"


## The ramp up to the street: a short walled run, the roller shutter across it (the user's "Rolling Shutter"
## download, rusted over), and behind it the street at grey dawn: road, guard rail, a lamp post still on,
## utility poles, a road mirror, a drinks machine, the hills in the mist (all from the PSX Japanese village kit).
## (user, 28 Dec: "why is the way out of the car park a white wall")
func _ramp() -> void:
	var s := lvl.get_node("Shell") as Node3D
	slab(s, "RampW", Vector3(-18.2, 0, RAMP_END), Vector3(-18.0, HB, -30.0), hm["wall"])
	slab(s, "RampE", Vector3(-14.0, 0, RAMP_END), Vector3(-13.8, HB, -30.0), hm["wall"])
	# the ramp's own roof runs on past the shutter as a short covered mouth, then the open sky
	slab(s, "RampRoof", Vector3(-18.2, HB, SHUTTER_Z - 2.2), Vector3(-13.8, HB + 0.2, SHUTTER_Z - 0.2), hm["ceiling"], false)
	slab(s, "RampBandW", Vector3(-18.0, 0.55, SHUTTER_Z + 0.1), Vector3(-17.98, 0.75, -30.0), hm["trim"], false)
	slab(s, "RampBandE", Vector3(-14.02, 0.55, SHUTTER_Z + 0.1), Vector3(-14.0, 0.75, -30.0), hm["trim"], false)
	var p := node3d(props, "Ramp")
	# the shutter: one model, curtain and its housing; it fills the 4 m mouth and the script lifts the whole
	# "Shutter" node up into the wall above
	var sh := node3d(p, "Shutter")
	var leaf := fit(sh, RD_SHUTTER, "RollingShutter", Vector3(-16.0, 0, SHUTTER_Z), 4.3, 0.0, 0)
	var lb := aabb_of(leaf)
	leaf.global_position += Vector3(-16.0 - lb.get_center().x, -lb.position.y, SHUTTER_Z - lb.get_center().z)
	var top := aabb_of(leaf).end.y
	rd_rust_shutter(sh)
	var sb := aabb_of(sh)
	print("shutter box ", sb)
	slab(s, "RampHead", Vector3(-18.0, minf(top, HB) - 0.62, SHUTTER_Z - 0.32), Vector3(-14.0, HB, SHUTTER_Z + 0.32), hm["wall"])
	box_body(p, "ShutterCol", Vector3(-16.0, 1.3, SHUTTER_Z), Vector3(4.0, 2.6, maxf(sb.size.z, 0.15)), L_WALL)
	# so the way out reads in the dark before five (user, 28 Dec): a green exit sign on the head wall above the
	# shutter (it runs on its battery when the power goes) and a dim amber lamp washing down over the slats
	rd_exit_sign(s, "ExitShutter", Vector3(-16.0, minf(top, HB) - 0.3, SHUTTER_Z + 0.33), 0.0)
	var sl := omni2(p, "ShutterLamp", Vector3(-16.0, minf(top, HB) - 0.75, SHUTTER_Z + 1.1), Color(1.0, 0.72, 0.42), 0.45, 4.2)
	sl.shadow_enabled = false
	var sg := omni2(p, "ShutterSignGlow", Vector3(-16.0, minf(top, HB) - 0.3, SHUTTER_Z + 0.55), Color(0.2, 0.9, 0.45), 0.25, 1.6)
	sg.shadow_enabled = false
	rd_street(p, s)
	var ml := omni2(p, "MorningLight", Vector3(-16.0, 4.5, RAMP_END - 2.5), Color(0.74, 0.8, 0.9), 0.0, 22.0)
	ml.omni_attenuation = 0.7
	level_cfg["shutter_path"] = "Props/Ramp/Shutter"
	level_cfg["shutter_col"] = "Props/Ramp/ShutterCol"
	level_cfg["morning_light"] = "Props/Ramp/MorningLight"
	_marker(markers, "Shot_Ramp", Vector3(-16.0, 0.05, -29.0), 0.0)


func _bays_and_cars() -> void:
	var p := node3d(props, "Cars")
	var lines := node3d(lvl.get_node("Shell"), "BayLines")
	# north row: bays 1-10 nose to the north wall; east row: bays 11-17 nose to the east wall
	for i in 11:
		var x := -12.0 + i * 2.6
		slab(lines, "LineN%d" % i, Vector3(x - 0.05, 0.002, -30.0), Vector3(x + 0.05, 0.006, -25.0), hm["paint"], false)
	for i in 8:
		var z := -24.0 + i * 2.6
		slab(lines, "LineE%d" % i, Vector3(15.0, 0.002, z - 0.05), Vector3(20.0, 0.006, z + 0.05), hm["paint"], false)
	for i in 10:
		_paint(p, "BayNo%d" % (i + 1), str(i + 1), Vector3(-10.7 + i * 2.6, 1.0, -29.97), 0.0, 120)
	for i in 7:
		_paint(p, "BayNo%d" % (i + 11), str(i + 11), Vector3(19.97, 1.0, -22.7 + i * 2.6), -90.0, 120)
	var SFC := "res://game/assets/sketchfab/"
	# a few cars left overnight; bay 14 stays empty (something is parked there later)
	_car(p, "CarN2", SFC + "generic_car_pack/scene.gltf", "Hatchback Body", Vector3(-8.1, 0, -27.4), 0.0)
	_car(p, "CarN3", SFC + "generic_kei_car/scene.gltf", "", Vector3(-5.5, 0, -27.6), 180.0)
	var n6 := _car(p, "CarN6", SFC + "generic_car_pack/scene.gltf", "Sedan Body", Vector3(2.3, 0, -27.4), 0.0)
	var n9 := _car(p, "CarN9", SFC + "generic_car_pack/scene.gltf", "Wagon Body", Vector3(10.1, 0, -27.4), 180.0)
	_car(p, "CarE12", SFC + "generic_car_pack/scene.gltf", "Compact Body", Vector3(17.4, 0, -20.1), 90.0)
	# bay 7: the Yoake Mart staff bay, and the manager's little car that has not moved in a year
	var kc := _car(p, "CarN7", SFC + "generic_kei_car/scene.gltf", "", Vector3(4.9, 0, -27.6), 180.0)
	var kb := aabb_of(kc)
	var ku := use_body(it_root, "KurodaCarUse", kb.get_center(), kb.size + Vector3(0.3, 0.2, 0.3))
	interact(ku, "Look", {"prompt_key": &"radio_prompt_car", "emit_event": &"rd_car"})
	rd_label(p, "StaffSign", &"radio_staff_sign", Vector3(4.9, 1.95, -29.97), 0.0, 64, Color(0.9, 0.62, 0.2, 0.9))
	# bay 14: empty, until a wheelchair is standing in it (the script shows it), a slip clipped to it
	var wc := standing(p, PH + "wheelchair_01/wheelchair_01.gltf", "Bay14Chair", Vector3(17.3, 0, -14.9), 0.95, -90.0, 1)
	var wb := aabb_of(wc)
	var slip := node3d(p, "Bay14Slip")
	var cb := fit(slip, PH + "clipboard/clipboard.gltf", "Clipboard", Vector3(wb.get_center().x + 0.05, wb.position.y + wb.size.y * 0.5, wb.get_center().z), 0.26, 80.0, -1, null, "", Vector3(-12, 0, 0))
	var su := use_body(it_root, "SlipUse", aabb_of(cb).get_center(), Vector3(0.5, 0.4, 0.5))
	interact(su, "Slip", {"prompt_key": &"booth_prompt_slip", "emit_event": &"lore:radio_slip", "require_flags": PackedStringArray(["booth_bay14"])})
	_car(p, "CarE16", SFC + "generic_car_pack/scene.gltf", "SUV Body", Vector3(17.3, 0, -9.7), -90.0)
	# the empty car whose headlights come on: two spots at its south end, aimed down the aisle at the booth
	var hb := aabb_of(n6)
	for k in 2:
		var sp := SpotLight3D.new()
		sp.light_color = Color(1.0, 0.95, 0.82)
		sp.light_energy = 0.0
		sp.spot_range = 26.0
		sp.spot_angle = 24.0
		sp.shadow_enabled = k == 0
		add(p, sp, "Headlight%d" % k)
		var at := Vector3(hb.get_center().x + (k - 0.5) * hb.size.x * 0.62, hb.position.y + 0.62, hb.end.z + 0.05)
		sp.look_at_from_position(at, at + Vector3(0, -0.12, 1.0), Vector3.UP)
	# the wagon whose alarm goes off: orange flashers at both ends
	var ab := aabb_of(n9)
	for k in 2:
		omni2(p, "Flasher%d" % k, Vector3(ab.get_center().x, ab.position.y + 0.7, ab.position.z - 0.15 if k == 0 else ab.end.z + 0.15), Color(1.0, 0.55, 0.1), 0.0, 4.5)
	level_cfg["headlights"] = ["Props/Cars/Headlight0", "Props/Cars/Headlight1"]
	level_cfg["flashers"] = ["Props/Cars/Flasher0", "Props/Cars/Flasher1"]
	level_cfg["alarm_car"] = "Props/Cars/CarN9"


func _car(p: Node3D, nm: String, path: String, body: String, at: Vector3, yaw: float) -> Node3D:
	var holder := node3d(p, nm, at, 0.0)
	var m := instance(holder, path, "Model", Vector3.ZERO, yaw, 1.0)
	if body != "":
		_only_pack_car(m, body)
	# stand the car's bottom centre on `at`
	var b := aabb_of(m)
	m.global_position += Vector3(at.x - b.get_center().x, -b.position.y, at.z - b.get_center().z)
	b = aabb_of(m)
	box_body(p, nm + "Col", b.get_center(), b.size, L_WALL)
	return m


## The booth: a low wall all round with glass above it, its own ceiling, the door at the back (locked till
## five, or till the power goes). Inside: the desk under the front glass with two monitors, the lamp, the
## radio, the log, the torch and Okabe's phone; a chair, the clock, the wall phone, the old guard's locker.
func _booth() -> void:
	var b := node3d(lvl, "Booth")
	var x0 := BOOTH_X0
	var x1 := BOOTH_X1
	var z0 := BOOTH_Z0
	var z1 := BOOTH_Z1
	var t := 0.12
	slab(b, "BoothFloor", Vector3(x0, 0.0, z0), Vector3(x1, 0.04, z1), hm["floor"], false)
	slab(b, "BoothCeil", Vector3(x0 - t, BOOTH_H, z0 - t), Vector3(x1 + t, BOOTH_H + 0.12, z1 + t), hm["booth"])
	# front (north): low wall, glass, header
	slab(b, "FrontLow", Vector3(x0 - t, 0, z0 - t), Vector3(x1 + t, 1.0, z0), hm["booth"])
	slab(b, "FrontGlass", Vector3(x0, 1.0, z0 - 0.07), Vector3(x1, 2.3, z0 - 0.05), hm["glass"])
	slab(b, "FrontHead", Vector3(x0 - t, 2.3, z0 - t), Vector3(x1 + t, BOOTH_H, z0), hm["booth"])
	# sides: low wall and glass
	for side: Array in [["W", x0 - t, x0], ["E", x1, x1 + t]]:
		slab(b, "Low" + side[0], Vector3(side[1], 0, z0), Vector3(side[2], 1.0, z1), hm["booth"])
		slab(b, "Glass" + side[0], Vector3((side[1] + side[2]) * 0.5 - 0.01, 1.0, z0), Vector3((side[1] + side[2]) * 0.5 + 0.01, 2.3, z1), hm["glass"])
		slab(b, "Head" + side[0], Vector3(side[1], 2.3, z0), Vector3(side[2], BOOTH_H, z1), hm["booth"])
		# the glass panes must stop the player too
		box_body(b, "GlassCol" + side[0], Vector3((side[1] + side[2]) * 0.5, 1.65, (z0 + z1) * 0.5), Vector3(t, 1.3, z1 - z0), L_WALL)
	box_body(b, "GlassColN", Vector3(0, 1.65, z0 - 0.06), Vector3(x1 - x0, 1.3, t), L_WALL)
	# back (south): solid, with the door
	slab(b, "BackL", Vector3(x0 - t, 0, z1), Vector3(-0.5, BOOTH_H, z1 + t), hm["booth"])
	slab(b, "BackR", Vector3(0.5, 0, z1), Vector3(x1 + t, BOOTH_H, z1 + t), hm["booth"])
	slab(b, "BackHead", Vector3(-0.5, 2.1, z1), Vector3(0.5, BOOTH_H, z1 + t), hm["booth"])
	# the door's frame fills the opening in the back wall (flush with both faces); only the leaf swings
	var dd := door_in_gap(b, "Door", Vector3(0, 0, z1 + t * 0.5), Vector3(0, 0, -1), Vector3(1.0, 2.1, t))
	var door := dd[1]
	var db := aabb_of(door)
	var dcol := box_body(b, "DoorCol", db.get_center(), db.size + Vector3(0, 0, 0.03), L_WALL)
	# the guard room's door: steel painted a pale institutional blue, flaking to rust, a filmed little window
	for n: Node3D in dd:
		rd_skin_door(n, "booth", ["peeling_painted_wall", 1.1, Color(0.56, 0.64, 0.68)], ["rusty_metal_02", 0.9, Color(0.6, 0.55, 0.5)])
	var du := use_body(it_root, "DoorUse", db.get_center() + Vector3(0, 0, -0.1), Vector3(0.9, 1.9, 0.2))
	interact(du, "Door", {"prompt_key": &"prompt_booth_door", "emit_event": &"booth_door_try", "use_sound": load(CREEPY + "door key.wav")})
	_hinge(b, "DoorPivot", door, dcol, true, true)
	level_cfg["door_pivot"] = "Booth/DoorPivot"
	# the desk along the front glass
	var desk := against(b, PH + "metal_office_desk/metal_office_desk.gltf", "Desk", Vector3(0, 0, z0), Vector3(0, 0, 1), 0.76, 1)
	var dbb := aabb_of(desk)
	var top := dbb.end.y
	var dl := dbb.position.x  # the desk's ends: everything on it stays between these
	var dr := dbb.end.x
	var tv1 := fit(b, PH + "television_02/television_02.gltf", "Monitor1", Vector3(lerpf(dl, dr, 0.36), top, z0 + 0.32), 0.42, 8.0, -1)
	var tv2 := fit(b, PH + "television_02/television_02.gltf", "Monitor2", Vector3(lerpf(dl, dr, 0.64), top, z0 + 0.32), 0.42, -8.0, -1)
	var mb := aabb_of(tv1).merge(aabb_of(tv2))
	var mu := use_body(it_root, "MonitorsUse", mb.get_center(), mb.size + Vector3(0.05, 0.05, 0.05))
	interact(mu, "Watch", {"prompt_key": &"prompt_watch_cams", "emit_event": &"booth_cams"})
	# the screens glow
	omni2(b, "ScreenGlow", Vector3(0, top + 0.3, z0 + 0.7), Color(0.55, 0.75, 0.85), 0.25, 1.8)
	var lamp := fit(b, PH + "desk_lamp_arm_01/desk_lamp_arm_01.gltf", "Lamp", Vector3(dl + 0.14, top, z0 + 0.3), 0.42, 150.0, 1)
	var lb := aabb_of(lamp)
	var ll := omni2(b, "LampLight", Vector3(dl + 0.25, top + 0.4, z0 + 0.45), Color(1.0, 0.78, 0.5), 0.75, 3.6, true)
	var lu := use_body(it_root, "LampUse", lb.get_center(), lb.size + Vector3(0.1, 0.1, 0.1))
	interact(lu, "Lamp", {"prompt_key": &"prompt_booth_lamp", "emit_event": &"booth_lamp", "use_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg")})
	var radio := fit(b, PH + "vintage_radio_transceiver/vintage_radio_transceiver.gltf", "Radio", Vector3(dr - 0.14, top, z0 + 0.3), 0.26, 200.0, -1)
	var rb := aabb_of(radio)
	var ru := use_body(it_root, "RadioUse", rb.get_center(), rb.size + Vector3(0.1, 0.1, 0.1))
	interact(ru, "Radio", {"prompt_key": &"radio_prompt_radio", "emit_event": &"rd_tuner"})
	# the tag tied to it at the very end (true ending): hidden till then
	var rt := rd_tag(b, "RadioTag", &"radio_tag_face", Vector3(rb.get_center().x - 0.02, rb.end.y + 0.005, rb.position.z - 0.01), 180.0, 0.12)
	rt.visible = false
	level_cfg["radio_tag"] = "Booth/RadioTag"
	# the channel card taped on the back wall by the phone
	# (left of the locker, whose use box covered it where it was; read in the reader like every paper)
	note(b, "Note_card", Vector3(1.32, 1.45, z1 - 0.002), 180.0, Vector2(0.2, 0.16), &"radio_card", 40, 2.0)
	var cu := use_body(it_root, "CardUse", Vector3(1.32, 1.45, z1 - 0.05), Vector3(0.26, 0.22, 0.1))
	interact(cu, "Read", {"prompt_key": &"radio_prompt_card", "emit_event": &"paper:radio_card", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	# the lost property book on a little table in the corner
	var st := standing(b, PH + "side_table_01/side_table_01.gltf", "SideTable", Vector3(-1.62, 0.04, 4.6), 0.5, 0.0, 1)
	var stb := aabb_of(st)
	var bk := fit(b, PH + "binder_notebook/binder_notebook.gltf", "Ledger", Vector3(stb.get_center().x, stb.end.y, stb.get_center().z), 0.26, 75.0, -1)
	var bkb := aabb_of(bk)
	fit(b, SF + "coffee_machine/scene.gltf", "CoffeeMaker", Vector3(stb.get_center().x, stb.end.y, stb.position.z + 0.1), 0.26, 90.0, 1)
	var bku := use_body(it_root, "LedgerUse", bkb.get_center(), bkb.size + Vector3(0.12, 0.12, 0.12))
	interact(bku, "Read", {"prompt_key": &"radio_prompt_ledger", "emit_event": &"lore:radio_ledger", "use_sound": sfx(KN + "rpg_audio/Audio/bookOpen.ogg")})
	# the handover log (a lore note)
	var lg := tp_flat_paper(b, "Log", Vector3(lerpf(dl, dr, 0.84), top, z0 + 0.5), 170.0, Vector2(0.17, 0.24), &"booth_lore_log_b")
	var lgu := use_body(it_root, "LogUse", lg.position + Vector3(0, 0.03, 0), Vector3(0.3, 0.1, 0.3))
	interact(lgu, "Log", {"prompt_key": &"booth_prompt_log", "emit_event": &"lore:radio_log", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	# the torch: taken when the power goes (before that it is only looked at)
	var tg := gate(b, "TorchGate", [], ["booth_torch"])
	var torch := fit(tg, PH + "vintage_flashlight/vintage_flashlight.gltf", "Torch", Vector3(lerpf(dl, dr, 0.16), top, z0 + 0.55), 0.22, 70.0, -1, null, "", Vector3(0, 0, 90))
	var tb := aabb_of(torch)
	var tu := use_body(it_root, "TorchUse", tb.get_center(), tb.size + Vector3(0.12, 0.12, 0.12))
	interact(tu, "Take", {"prompt_key": &"booth_prompt_torch", "require_flags": PackedStringArray(["booth_power_out"]),
		"forbid_flags": PackedStringArray(["booth_torch"]), "set_flags": PackedStringArray(["booth_torch"]), "emit_event": &"booth_torch_taken",
		"use_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg")})
	interact(tu, "Look", {"prompt_key": &"booth_prompt_torch_look", "forbid_flags": PackedStringArray(["booth_power_out", "booth_torch"]),
		"thought_key": &"booth_line_torch_early"})
	# Okabe's own phone, face down by the monitors
	var mob := fit(b, PP + "cell_phone/cell_phone.glb", "Mobile", Vector3(lerpf(dl, dr, 0.5), top, z0 + 0.62), 0.14, 100.0, -1)
	var mob_b := aabb_of(mob)
	mob.global_position.y += top - mob_b.position.y
	var mobu := use_body(it_root, "MobileUse", aabb_of(mob).get_center(), Vector3(0.22, 0.12, 0.22))
	interact(mobu, "Memo", {"prompt_key": &"booth_prompt_memo", "require_flags": PackedStringArray(["booth_memo"]), "emit_event": &"lore:radio_memo"})
	interact(mobu, "Look", {"prompt_key": &"booth_prompt_mobile", "forbid_flags": PackedStringArray(["booth_memo"]), "thought_key": &"booth_line_mobile"})
	standing(b, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "Chair", Vector3(0.1, 0.04, z0 + 1.35), 0.8, 190.0, 1)
	# the back wall: clock high on the right, the wall phone under it, the rules on the left
	var clock := fit(b, PH + "wall_clock/wall_clock.gltf", "Clock", Vector3(1.2, 1.85, z1 - 0.02), 0.3, 180.0, -1)
	clock.global_position.z = z1 - aabb_of(clock).size.z * 0.5 - 0.01
	var ph := against(b, PH + "vintage_telephone_wall_clock/vintage_telephone_wall_clock.gltf", "Phone", Vector3(0.95, 1.05, z1), Vector3(0, 0, -1), 0.5, 1, "", false)
	var phb := aabb_of(ph)
	var phu := use_body(it_root, "PhoneUse", phb.get_center(), phb.size + Vector3(0.1, 0.1, 0.12))
	interact(phu, "Answer", {"prompt_key": &"booth_prompt_phone", "require_flags": PackedStringArray(["booth_ringing"]), "emit_event": &"booth_phone_answer",
		"use_sound": sfx(KN + "interface_sounds/Audio/click_002.ogg")})
	interact(phu, "Idle", {"prompt_key": &"booth_prompt_phone_idle", "forbid_flags": PackedStringArray(["booth_ringing"]), "emit_event": &"booth_phone_idle"})
	level_cfg["phone_path"] = "Booth/Phone"
	# the old guard's locker (Sakamoto's letter inside)
	var lk := against(b, SF + "metal_locker/scene.gltf", "Locker", Vector3(x1, 0.04, z1 - 0.45), Vector3(-1, 0, 0), 1.8, 1)
	var lkb := aabb_of(lk)
	# Sakamoto's letter taped to the locker door (a note is always a paper you can see: the box is the paper's)
	# (the door is 8 cm behind the front of the model's box: its handle and bottom lip stick out)
	var lt_at := Vector3(lkb.position.x + 0.08, 1.3, lkb.get_center().z)
	note(b, "Note_letter", lt_at, -90.0, Vector2(0.17, 0.23), &"booth_lore_letter_b", 40, -2.0)
	var lku := use_body(it_root, "LockerUse", lt_at + Vector3(-0.04, 0, 0), Vector3(0.1, 0.3, 0.24))
	interact(lku, "Read", {"prompt_key": &"prompt_read", "emit_event": &"lore:radio_letter", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	standing(b, PH + "metal_trash_can/metal_trash_can.gltf", "Bin", Vector3(-1.6, 0.04, z1 - 0.4), 0.5, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	note(b, "Note_booth_rules", Vector3(-1.2, 1.55, z1 - 0.002), 180.0, Vector2(0.3, 0.38), &"booth_rules", 44, 1.5)
	var nu := use_body(it_root, "RulesUse", Vector3(-1.2, 1.55, z1 - 0.06), Vector3(0.4, 0.48, 0.12))
	interact(nu, "Read", {"prompt_key": &"booth_prompt_rules", "emit_event": &"lore:radio_rules", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg")})
	# what she writes on the glass, from the inside (hidden until the script shows it)
	# (the glass's inner face is at z0 - 0.05 and x0 - t * 0.5 + 0.01: the writing sits 4 mm off it, the drips 2 mm)
	_blood(b, "Blood1", &"booth_blood_1", Vector3(-0.55, 1.95, z0 - 0.046), 0.0, 150, 0.6, 1.0)
	_blood(b, "Blood2", &"booth_blood_2", Vector3(1.05, 1.5, z0 - 0.046), 0.0, 90, 0.36, 2.0)
	_blood(b, "Blood3", &"booth_blood_3", Vector3(x0 - t * 0.5 + 0.014, 1.7, 4.9), 90.0, 130, 0.5, 3.0)
	_marker(markers, "Start", Vector3(0, 0.05, 5.4), 0.0)
	for c: String in ["Start", "H3", "Cut", "H330", "H4", "H5"]:
		_marker(cps, c, Vector3(0, 0.05, 5.4), 0.0)
	_marker(markers, "Shot_Booth", Vector3(0, 0.05, 6.6), 0.0)
	_marker(markers, "Shot_Outside", Vector3(0, 0.05, -2.0), 180.0)
	level_cfg["lamp_light"] = ll


## Writing on the glass in blood, from the inside, still wet (blood_words, in the game's language): hidden until
## the script runs it. `px`: its old label size (letters px * 2.2 mm high); `drip_h` and `seed_v` are no longer
## used (the drips are in the image).
func _blood(parent: Node3D, nm: String, key: StringName, at: Vector3, yaw: float, px: int, _drip_h: float, _seed_v: float) -> void:
	var l := blood_words(parent, nm, key, at - Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)) * Vector3(0, 0, 0.002), yaw, px * 0.0022, 1, false, true)
	l.visible = false


func _park_props() -> void:
	var p := node3d(props, "Clutter")
	standing(p, PH + "WetFloorSign_01/WetFloorSign_01.gltf", "WetSign", Vector3(-9.0, 0, -12.0), 0.6, 30.0, 1)
	var cart := standing(p, PH + "industrial_storage_cart/industrial_storage_cart.gltf", "Cart", Vector3(-18.6, 0, 1.5), 1.0, 90.0, 1)
	for i in 3:
		fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % i, Vector3(-18.9, 0, 3.4 + i * 0.55), 0.45, 20.0 * i)
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "BinLift", Vector3(-19.4, 0, -6.6), 0.65, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	standing(p, PH + "flood_lights/flood_lights.gltf", "WorkLights", Vector3(14.0, 0, 6.5), 1.6, -140.0, 1)
	# an old tape player on the cart by the lift: Sakamoto's cassette of the radio traffic (it plays by itself)
	var cb := aabb_of(cart)
	var bx := fit(p, PH + "boombox/boombox.gltf", "TapePlayer", Vector3(cb.get_center().x, cb.end.y, cb.get_center().z), 0.42, 90.0, 0)
	var bxb := aabb_of(bx)
	var bu := use_body(it_root, "TapeUse", bxb.get_center(), bxb.size + Vector3(0.1, 0.1, 0.1))
	interact(bu, "Play", {"prompt_key": &"booth_prompt_cassette", "emit_event": &"lore:radio_lastcall", "use_sound": load("res://game/assets/freesound/98329_cassette_buttons/play_click.ogg")})
	level_cfg["tape_player"] = "Props/Clutter/TapePlayer"
	# the breaker box on the west wall north of the lift, the clipping taped beside it, a notice by the lift
	var pb := against(p, PH + "power_box_01/power_box_01.gltf", "Breaker", Vector3(-20.0, 1.0, -9.0), Vector3(1, 0, 0), 0.7, 1)
	var pbb := aabb_of(pb)
	var pu := use_body(it_root, "BreakerUse", pbb.get_center() + Vector3(0.05, 0, 0), pbb.size + Vector3(0.12, 0.1, 0.1))
	interact(pu, "Look", {"prompt_key": &"booth_prompt_breaker", "require_flags": PackedStringArray(["booth_power_out"]),
		"forbid_flags": PackedStringArray(["booth_fuse"]), "emit_event": &"booth_breaker_look", "use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	interact(pu, "Fit", {"prompt_key": &"booth_prompt_fit", "require_flags": PackedStringArray(["booth_power_out", "booth_fuse"]),
		"mode": 1, "hold_time": 2.4, "emit_event": &"booth_breaker_fit", "use_sound": sfx(KN + "impact_sounds/Audio/impactMetal_heavy_002.ogg")})
	level_cfg["breaker_path"] = "Props/Clutter/Breaker"
	note(p, "Note_clipping", Vector3(-20.0, 1.45, -10.1), 90.0, Vector2(0.26, 0.32), &"booth_paper_news", 40, -3.0)
	var cu := use_body(it_root, "ClippingUse", Vector3(-19.95, 1.45, -10.1), Vector3(0.12, 0.42, 0.36))
	interact(cu, "Read", {"prompt_key": &"booth_prompt_clipping", "emit_event": &"lore:radio_news", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip3.ogg")})
	note(p, "Note_notice", Vector3(-20.0, 1.5, -1.9), 90.0, Vector2(0.3, 0.4), &"booth_paper_notice", 44, 0.0)
	var ncu := use_body(it_root, "NoticeUse", Vector3(-19.95, 1.5, -1.9), Vector3(0.12, 0.5, 0.4))
	interact(ncu, "Read", {"prompt_key": &"booth_prompt_notice", "emit_event": &"lore:radio_notice", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip1.ogg")})
	_marker(markers, "Shot_Lift", Vector3(-15.5, 0.05, -6.0), 90.0)


## The far (east) side: the maintenance locker with the spare fuses and the incident report.
func _far_side() -> void:
	var p := node3d(props, "Maintenance")
	var lk := against(p, SF + "metal_locker/scene.gltf", "MLocker", Vector3(20.0, 0, 2.4), Vector3(-1, 0, 0), 1.85, 1)
	var lb := aabb_of(lk)
	var u := use_body(it_root, "MLockerUse", lb.get_center() + Vector3(-0.05, 0, 0), lb.size + Vector3(0.08, 0, 0.04))
	interact(u, "Open", {"prompt_key": &"booth_prompt_mlocker", "emit_event": &"booth_mlocker", "use_sound": load(CREEPY + "open door.wav")})
	# the notice board by the lift is the tenants' list too (Kuroda's name on it); B3's door is in the corner
	standing(p, PH + "plastic_crate_02/plastic_crate_02.gltf", "Crate", Vector3(19.4, 0, 3.6), 0.5, 15.0, 1)
	_marker(markers, "Shot_Maint", Vector3(16.5, 0.05, 2.4), -90.0)


func _park_lights() -> void:
	var l := node3d(lvl, "Lights")
	var spots := [Vector3(-8, 0, -24), Vector3(0, 0, -24), Vector3(8, 0, -24), Vector3(-8, 0, -16), Vector3(0, 0, -16), Vector3(8, 0, -16),
		Vector3(16, 0, -16), Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-16, 0, -4), Vector3(0, 0, -2), Vector3(8, 0, 2), Vector3(16, 0, 2)]
	var dead := [1, 5, 7]  # tubes long gone
	var flick := [3, 9]
	var park: Array = []
	for i in spots.size():
		var at: Vector3 = spots[i]
		var tube := fit(l, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "Tube%d" % i, Vector3(at.x, HB - 0.12, at.z), 1.2, 0.0, -1)
		tube.position.y = HB - aabb_of(tube).size.y - 0.01
		if i in dead:
			continue
		var o := omni2(l, "TubeLight%d" % i, Vector3(at.x, HB - 0.3, at.z), Color(0.78, 0.9, 0.82), 0.85, 8.0, i in [0, 4, 10])
		park.append("Lights/TubeLight%d" % i)
		if i in flick:
			scripted(o, "res://addons/jhorror_core/visuals/flicker_light.gd", {"base_energy": 0.85, "gap_min": 3.0, "gap_max": 9.0})
	# emergency lamps (dim red, battery): on only when the power is out
	var em := node3d(lvl, "Emergency")
	var eml: Array = []
	var list := [["Ramp", Vector3(-13.3, 2.3, -30.0), Vector3(0, 0, 1)], ["Lift", Vector3(-20.0, 2.3, -7.0), Vector3(1, 0, 0)],
		["East", Vector3(20.0, 2.3, 2.4), Vector3(-1, 0, 0)], ["Booth", Vector3(-1.2, 2.2, BOOTH_Z1 + 0.12), Vector3(0, 0, 1)],
		["North", Vector3(4.0, 2.35, -30.0), Vector3(0, 0, 1)]]
	for e: Array in list:
		var nrm: Vector3 = e[2]
		against(em, PH + "security_light/security_light.gltf", "Lamp" + e[0], e[1], nrm, 0.3, -1, "", false)
		var o := omni2(em, "Light" + e[0], e[1] + nrm * 0.4 + Vector3(0, -0.15, 0), Color(1.0, 0.16, 0.1), 0.0, 9.0)
		o.omni_attenuation = 1.1
		eml.append("Emergency/Light" + e[0])
	level_cfg["park_lights"] = park
	level_cfg["emergency_lights"] = eml
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.36, 0.4)
	env.ambient_light_energy = 0.16
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.02, 0.025, 0.025)
	env.fog_density = 0.025
	we.environment = env
	add(lvl, we, "Env")


## Six security cameras: a model under the ceiling, a SubViewport that films, and a floodlight beside it
## (off until he fires it from the console).
func _cams() -> void:
	var c := node3d(lvl, "Cameras")
	# the cameras see in a cheap, high-gain way: flat, bright, grey-green (their own environment)
	var cenv := Environment.new()
	cenv.background_mode = Environment.BG_COLOR
	cenv.background_color = Color(0, 0, 0)
	cenv.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cenv.ambient_light_color = Color(0.55, 0.6, 0.55)
	cenv.ambient_light_energy = 0.55
	cenv.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	cenv.tonemap_exposure = 1.7
	cenv.adjustment_enabled = true
	cenv.adjustment_saturation = 0.25
	cenv.adjustment_contrast = 1.15
	var list := [
		["Ramp", Vector3(-11.0, 0, -25.0), Vector3(-16.0, 0.9, -30.5), Vector3(-14.4, 0, -27.6)],
		["North", Vector3(12.0, 0, -19.0), Vector3(5.5, 0.9, -27.0), Vector3(8.6, 0, -23.4)],
		["Bay14", Vector3(11.0, 0, -7.0), Vector3(16.5, 0.6, -14.8), Vector3(13.7, 0, -12.4)],
		["Lift", Vector3(-12.0, 0, 1.5), Vector3(-19.5, 1.0, -4.5), Vector3(-16.6, 0, -3.0)],
		["Pillars", Vector3(1.5, 0, -1.0), Vector3(-4.4, 0.9, -7.0), Vector3(-3.55, 0, -6.95)],
		["Booth", Vector3(7.5, 0, -1.5), Vector3(0.0, 1.2, 5.0), Vector3(3.1, 0, 1.7)],
	]
	for i in list.size():
		var e: Array = list[i]
		var at: Vector3 = e[1]
		at.y = HB - 0.14
		var look: Vector3 = e[2]
		var vp := SubViewport.new()
		vp.size = Vector2i(640, 360)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add(c, vp, "Feed_" + e[0])
		var cam := Camera3D.new()
		cam.fov = 80.0
		cam.environment = cenv
		add(vp, cam, "Camera")
		cam.set_cull_mask_value(L_CAM_MODELS, false)
		cam.look_at_from_position(at, look, Vector3.UP)
		feeds_b.append(vp)
		var model := fit(c, PH + "security_camera_02/security_camera_02.gltf", "Cam_" + e[0], Vector3(at.x, HB - 0.24, at.z), 0.28,
			rad_to_deg(atan2(look.x - at.x, look.z - at.z)), -1)
		lvl.set_editable_instance(model, true)
		for m: Node in model.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).layers = 1 << (L_CAM_MODELS - 1)
		var sp := SpotLight3D.new()
		sp.light_color = Color(1.0, 0.96, 0.88)
		sp.light_energy = 0.0
		sp.spot_range = 22.0
		sp.spot_angle = 34.0
		sp.shadow_enabled = true
		add(c, sp, "Flood_" + e[0])
		sp.look_at_from_position(at + Vector3(0, -0.1, 0), look, Vector3.UP)
		floods.append(sp)
		# where the woman stands when she is on this camera, facing it
		var st := _marker(stages, "Stage%d" % i, e[3], rad_to_deg(atan2(at.x - e[3].x, at.z - e[3].z)))
		st.set_meta(&"cam", i)
	# stage 6: at the booth glass, looking in
	_marker(stages, "Stage6", Vector3(0.2, 0, BOOTH_Z0 - 0.75), 0.0)
	# small scares: where someone peeks round pillar B3 (CAM 5), where a figure stands in bay 14 (CAM 3)
	var sc := node3d(lvl, "ScareSpots")
	_marker(sc, "Peek", Vector3(-4.0 + 0.42, 0, -6.0 - 0.42), 30.0)
	_marker(sc, "Bay14", Vector3(17.6, 0, -14.6), -90.0)


func _woman() -> Node3D:
	var ppl := node3d(lvl, "People")
	var w := node3d(ppl, "Woman", Vector3(-15.8, 0, -28.6), 0.0)
	rd_zombiegirl(w)
	return w


## The Mixamo Zombiegirl with her own Mixamo clips (user, 27 Dec; the pale konbini woman is never used here).
func rd_zombiegirl(actor: Node3D, height: float = 1.66) -> void:
	var m := instance(actor, "res://game/assets/mixamo/zombiegirl/zombiegirl.glb", "Model", Vector3.ZERO, 0.0)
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
	add(actor, scripted(Node.new(), "res://addons/jhorror_core/npc/creature_animator.gd", {
		"idle_clip": &"Zombie Idle", "walk_clip": &"Zombie Walk", "run_clip": &"Zombie Run", "walk_speed": 0.2, "walk_after_jump": 0.0}), "Animator")


## Someone standing in the booth behind him: only the booth camera sees them (render layer 20).
func _behind_figure() -> Node3D:
	var f := node3d(lvl.get_node("People"), "Behind", Vector3(1.25, 0.04, 6.1), 200.0)
	var m := _custodian_body(f)
	m.scale *= 0.88  # stooped under the booth's ceiling
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).layers = 1 << (L_CAM_ONLY - 1)
	return f


## Her again, for the small scares (standing in bay 14, peeking round a pillar, a face on a monitor).
func _other_figure() -> Node3D:
	var f := node3d(lvl.get_node("People"), "Other", Vector3(17.6, 0, -14.6), -90.0)
	rd_zombiegirl(f)
	return f


func _sounds_b() -> void:
	var s := node3d(lvl, "Sounds")
	var amb := AudioStreamPlayer.new()
	amb.stream = load(FS + "144043_car_park_tone/car_park_tone_loop.ogg")  # a big underground car park's room tone
	amb.volume_db = -2.0
	amb.autoplay = true
	amb.bus = &"SFX"
	add(s, amb, "Ambience")
	var hum := AudioStreamPlayer3D.new()
	hum.stream = load("res://game/assets/itch/threshold/ATM/ATM_04.wav")
	hum.volume_db = -12.0
	hum.unit_size = 6.0
	hum.autoplay = true
	hum.position = Vector3(-16.0, 1.5, -30.0)
	add(s, hum, "RampDraft")
	# somewhere up the ramp, on the level above: a car being parked (heard once, far off, as the dream begins)
	var upper := AudioStreamPlayer3D.new()
	upper.stream = load(FS + "444767_car_parking_underground/car_parking_underground.ogg")
	upper.volume_db = -4.0
	upper.unit_size = 7.0
	upper.max_distance = 60.0
	upper.autoplay = true
	upper.bus = &"SFX"
	upper.position = Vector3(-16.0, 2.4, SHUTTER_Z - 2.0)
	add(s, upper, "UpperLevelCar")
	# the building's ventilation (it stops when the power goes: the script stops "PowerHum")
	var tubes := AudioStreamPlayer.new()
	tubes.stream = load(FS + "510475_garage_ventilation/garage_ventilation.wav")
	tubes.volume_db = -11.0
	tubes.autoplay = true
	tubes.bus = &"SFX"
	add(s, tubes, "PowerHum")
	# a deep underground drone under everything
	var drone := AudioStreamPlayer.new()
	drone.stream = load(FS + "253396_night_parking_garage/night_parking_garage.ogg")
	drone.volume_db = 3.0
	drone.autoplay = true
	drone.bus = &"SFX"
	add(s, drone, "GarageDrone")
	# the radio on the desk hisses softly all night
	var hiss := AudioStreamPlayer3D.new()
	hiss.stream = load(FS + "154654_walkie_talkie_static/walkie_talkie_static.ogg")
	hiss.volume_db = -30.0
	hiss.unit_size = 1.0
	hiss.max_distance = 7.0
	hiss.autoplay = true
	hiss.bus = &"SFX"
	hiss.position = (lvl.get_node("Booth/Radio") as Node3D).position + Vector3(0, 0.12, 0)
	add(s, hiss, "RadioHiss")
	# the car park itself: a big empty concrete room tone
	var park := AudioStreamPlayer.new()
	park.stream = load("res://game/assets/freesound/452287_car_park_empty/car_park_empty.ogg")
	park.volume_db = -13.0
	park.autoplay = true
	park.bus = &"SFX"
	add(s, park, "CarPark")
	level_cfg["power_hum"] = "Sounds/PowerHum"


func _zones_b() -> void:
	var z := lvl.get_node("Zones") if lvl.has_node("Zones") else node3d(lvl, "Zones")
	zone2(z, "booth_inside", Vector3(BOOTH_X0, 0, BOOTH_Z0), Vector3(BOOTH_X1, 2.4, BOOTH_Z1 - 0.15))
	zone2(z, "booth_daylight", Vector3(-18.0, 0, RAMP_END), Vector3(-14.0, 2.6, SHUTTER_Z - 1.2))
	zone2(z, "booth_near_lift", Vector3(-20.0, 0, -12.0), Vector3(-11.0, 2.6, 4.0))


## A car alarm made in code (two tones swapping, like the cheap ones): a tool-made sound, not a recording.
func _alarm_wav() -> AudioStream:
	var path := "res://game/assets/made_here/car_alarm/car_alarm.tres"
	var rate := 22050
	var n := int(rate * 2.0)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var f := 1320.0 if fmod(t, 0.5) < 0.25 else 880.0
		f += sin(TAU * 6.0 * t) * 40.0
		ph += TAU * f / rate
		var v := (sin(ph) + 0.35 * signf(sin(ph))) * 0.32
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return save_res(w, path)


func _systems_b(woman: Node3D, behind: Node3D, other: Node3D) -> void:
	var start := markers.get_node("Start") as Node3D
	var player := instance(lvl, "res://addons/jhorror_core/player/fp_player.tscn", "Player", start.position, 0.0)
	player.rotation = start.rotation
	lvl.set_editable_instance(player, true)
	player_cfg = {"phone_light_flag": &"booth_torch"}
	var st := res_new("res://addons/jhorror_core/audio/footstep_set.gd")
	var arr: Array[AudioStream] = []
	# steps cut from a recording made walking through an underground car park (its own echo in them)
	for i in 10:
		arr.append(load(FS + "442136_car_park_footsteps/steps/step_%02d.ogg" % i) as AudioStream)
	st.set("surfaces", {&"concrete": arr})
	st.set("default_surface", &"concrete")
	st.set("volume_db", -8.0)
	player_steps = save_res(st, DATA_B + "footsteps.tres")
	var ui_font: Font = load(FONT_JP)
	var hud := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/hud.gd", {"ui_font": ui_font, "jp_font": ui_font,
		"hand_font": load("res://game/assets/googlefonts/caveat/Caveat-wght.ttf"), "hint_search_root": NodePath("../Interactables")}), "HUD")
	var menus := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/menus.gd", {"ui_font": ui_font, "title_font": load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"),
		"title_key": &"dream_radio_title", "gallery_scene": "res://game/levels/gallery/asset_gallery.tscn"}), "Menus")
	var keys: Array[StringName] = [&"booth_cam_0", &"booth_cam_1", &"booth_cam_2", &"booth_cam_3", &"booth_cam_4", &"booth_cam_5"]
	var cams := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/camera_console.gd", {"ui_font": ui_font, "label_keys": keys}), "CameraConsole")
	# the papers and tapes (core JHLoreReader): notes on paper, recordings typed out over static
	var MM := "res://game/assets/made_here/murmurs/"
	# 14 entries: 9 papers, 4 recordings (one of them a radio station), the kept tag
	var entries := {
		&"radio_rules": {"title": "booth_lore_rules_t", "body": "booth_lore_rules_b"},
		&"radio_log": {"title": "booth_lore_log_t", "body": "booth_lore_log_b"},
		&"radio_letter": {"title": "booth_lore_letter_t", "body": "booth_lore_letter_b"},
		&"radio_ledger": {"title": "booth_lore_ledger_t", "body": "booth_lore_ledger_b"},
		&"radio_notice": {"title": "booth_lore_notice_t", "body": "booth_lore_notice_b"},
		&"radio_news": {"title": "booth_lore_news_t", "body": "booth_lore_news_b"},
		&"radio_report": {"title": "booth_lore_report_t", "body": "booth_lore_report_b"},
		&"radio_slip": {"title": "booth_lore_slip_t", "body": "booth_lore_slip_b"},
		&"radio_manifest": {"title": "booth_lore_manifest_t", "body": "booth_lore_manifest_b"},
		&"radio_kept": {"title": "booth_lore_kept_t", "body": "booth_lore_kept_b"},
		&"radio_lastcall": {"title": "booth_lore_lastcall_t", "body": "booth_lore_lastcall_b", "recording": true, "sound": load(MM + "customer_m/customer_m_mumble_03.wav")},
		&"radio_memo": {"title": "booth_lore_memo_t", "body": "booth_lore_memo_b", "recording": true, "sound": load(MM + "customer_m/customer_m_mumble_06.wav")},
		&"radio_call": {"title": "booth_lore_call_t", "body": "booth_lore_call_b", "recording": true, "sound": load(MM + "customer_f/customer_f_mumble_02.wav")},
		&"radio_rollcall": {"title": "booth_lore_rollcall_t", "body": "booth_lore_rollcall_b", "recording": true, "sound": load(MM + "kuroda/kuroda_hum_01.wav")},
	}
	var lr := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/lore_reader.gd", {"entries": entries, "ui_font": ui_font, "counter_key": &"radio_lore_counter",
		"hand_font": load(FONT_HAND), "page_sound": sfx(KN + "rpg_audio/Audio/bookOpen.ogg"), "static_sound": load(PSX_AMB + "AMBIENCE WHITE NOISE.wav")}), "LoreReader")
	var tuner := add(lvl, scripted(CanvasLayer.new(), "res://game/scripts/dream_booth_radio.gd", {"ui_font": ui_font,
		"static_sound": load(FS + "552160_radio_tuning_static/radio_tuning_static.wav"), "click_sound": sfx(KN + "interface_sounds/Audio/click_002.ogg")}), "Tuner")
	level_cfg["tuner_path"] = lvl.get_path_to(tuner)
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
	level_cfg["first_objective"] = &"obj_booth_watch"
	level_cfg["sprint_speed"] = 0.0
	level_cfg["catch_sounds"] = [load("res://game/assets/made_here/death/death_hit.wav")] as Array[AudioStream]  # the death sound the user chose
	level_cfg["console_path"] = lvl.get_path_to(cams)
	level_cfg["lore_path"] = lvl.get_path_to(lr)
	var fp: Array[NodePath] = []
	for f: SubViewport in feeds_b:
		fp.append(lvl.get_path_to(f))
	level_cfg["feeds"] = fp
	var fl: Array[NodePath] = []
	for f: Node3D in floods:
		fl.append(lvl.get_path_to(f))
	level_cfg["floods"] = fl
	level_cfg["stages_root"] = lvl.get_path_to(stages)
	level_cfg["woman_path"] = lvl.get_path_to(woman)
	level_cfg["behind_path"] = lvl.get_path_to(behind)
	level_cfg["other_path"] = lvl.get_path_to(other)
	level_cfg["lamp_light"] = lvl.get_path_to(level_cfg["lamp_light"])
	level_cfg["wheelchair_path"] = lvl.get_path_to(lvl.get_node("Props/Cars/Bay14Chair"))
	level_cfg["slip_path"] = lvl.get_path_to(lvl.get_node("Props/Cars/Bay14Slip"))
	# string paths collected above become NodePaths here
	for k: String in ["lift_pivot", "lift_light", "shutter_path", "shutter_col", "morning_light", "door_pivot", "phone_path", "tape_player",
			"breaker_path", "alarm_car", "power_hum", "radio_tag", "stair_pivot", "keeper_path", "keeper_light", "rush_chair", "glimpse_path",
			"tags_root", "nook_light", "chair49"]:
		level_cfg[k] = NodePath(level_cfg[k])
	for k: String in ["headlights", "flashers", "park_lights", "emergency_lights", "b3_lights"]:
		var a: Array[NodePath] = []
		for s: String in level_cfg[k]:
			a.append(NodePath(s))
		level_cfg[k] = a
	level_cfg["radio_sound"] = load(FS + "321906_walkie_roger_beep/walkie_roger_beep.ogg")  # a roger beep on every radio line
	level_cfg["static_sound"] = load(PSX_AMB + "AMBIENCE WHITE NOISE.wav")
	level_cfg["flood_sound"] = sfx(KN + "impact_sounds/Audio/impactMetal_heavy_001.ogg")
	level_cfg["shriek"] = load("res://game/assets/itch/threshold/STING/STING_08.wav")
	level_cfg["knock_sound"] = load(CREEPY + "knock door.wav")
	level_cfg["whisper"] = load("res://game/assets/itch/threshold/VOC/VOC_03.wav")
	level_cfg["sting"] = load("res://game/assets/itch/threshold/STING/STING_03.wav")
	level_cfg["soft_sting"] = load("res://game/assets/itch/threshold/STING/STING_05.wav")
	# a real car alarm that runs a few seconds, then chokes and dies (cut from the recording's start and end)
	var alarm_cut := FS + "165257_car_alarm_dying/car_alarm_dying_cut.ogg"
	level_cfg["alarm_sound"] = load(alarm_cut) if ResourceLoader.exists(alarm_cut) else _alarm_wav()
	level_cfg["ring_sound"] = load("res://game/assets/itch/psx_horror_pack/sfx/Objects & Interaction/CALLING PHONE SFX.wav")
	level_cfg["breath_sound"] = load(CREEPY + "strong breathe person.wav")
	level_cfg["near_breath"] = load(CREEPY + "demon breathing.wav")
	level_cfg["step_sounds"] = arr
	level_cfg["power_down_sound"] = load("res://game/assets/itch/threshold/HIT/HIT_03.wav")
	level_cfg["power_up_sound"] = load(FS + "574100_switch_fluorescent_start/574100__trp__light-switch-fluorescent-flickering-electric-bulb-banff-190107.wav")
	level_cfg["lift_sound"] = load(FS + "62611_elevator_ding/elevator_ding_cut.ogg")  # the lift's ding, its doors
	level_cfg["door_sound"] = load("res://game/assets/freesound/125310_door_creak_slow/creak_open.ogg")
	level_cfg["slam_sound"] = load(CREEPY + "slamming door.wav")
	level_cfg["shutter_sound"] = load("res://game/assets/itch/threshold/ATM/ATM_05.wav")
	level_cfg["metal_door_sound"] = load(FS + "758862_car_park_metal_door/metal_door_cut.ogg")
	level_cfg["her_voice"] = load("res://game/assets/itch/threshold/VOC/VOC_01.wav")
	level_cfg["tape_voice"] = load(MM + "customer_m/customer_m_mumble_01.wav")
	level_cfg["glass_sound"] = sfx(KN + "impact_sounds/Audio/impactGlass_light_002.ogg")
	level_cfg["creak_sounds"] = [sfx(KN + "rpg_audio/Audio/creak1.ogg"), sfx(KN + "rpg_audio/Audio/creak2.ogg"), sfx(KN + "rpg_audio/Audio/creak3.ogg")] as Array[AudioStream]
	level_cfg["cat_sound"] = load(FS + "110011_cat_meow/110011__tuberatanka__cat-meow.wav")
	level_cfg["kuroda_voice"] = load(MM + "kuroda/kuroda_mumble_02.wav")
	level_cfg["porter_voice"] = load(MM + "customer_m/customer_m_mumble_04.wav")
	level_cfg["shop_voice"] = load(MM + "customer_f/customer_f_mumble_05.wav")
	level_cfg["pound_sound"] = load("res://game/assets/itch/threshold/HIT/HIT_04.wav")
	level_cfg["big_scare"] = [load(CREEPY + "scary impact.wav"), load("res://game/assets/itch/threshold/STING/STING_01.wav")] as Array[AudioStream]
	level_cfg["cloth_sound"] = sfx(KN + "rpg_audio/Audio/cloth2.ogg")


# ------------------------------------------------------------------------------------------------ round 2 (rd_*)

## Stencilled text from strings.csv (always the Japanese, as painted) on a wall: a Label3D, not a prop.
func rd_label(parent: Node3D, nm: String, key: StringName, at: Vector3, yaw: float, px: int, col: Color) -> Label3D:
	var l := scripted(Label3D.new(), "res://addons/jhorror_core/ui/locale_label_3d.gd", {"key": key, "locale": "ja"}) as Label3D
	l.font = load(FONT_JP)
	l.font_size = px
	l.pixel_size = 0.004
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.position = at
	l.rotation_degrees = Vector3(0, yaw, 0)
	add(parent, l, nm)
	return l


## A paper luggage tag (預かり札) hanging on a short string from `top`: the paper is the note() quad with
## its Japanese writing; the string a thin strip. `yaw` turns its face; returns the holder (at the origin).
func rd_tag(parent: Node3D, nm: String, key: StringName, top: Vector3, yaw: float, string_len: float, size: Vector2 = Vector2(0.075, 0.14)) -> Node3D:
	if not hm.has("string"):
		hm["string"] = flat2("m_b_string", Color(0.72, 0.66, 0.55), 0.95)
	var h := node3d(parent, nm)
	var face := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)) * Vector3(0, 0, 1)
	var st := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.004, string_len, 0.004)
	st.mesh = bm
	st.material_override = hm["string"]
	st.position = top + Vector3(0, -string_len * 0.5, 0) + face * 0.002
	add(h, st, "String")
	var centre := top + Vector3(0, -string_len - size.y * 0.5, 0)
	note(h, "Paper", centre, yaw, size, key, 30, 0.0)
	return h


## A door leaf (the entrance door model's leaf and handles, no frame) in a 1 m gap centred on (cx, cz) of a
## wall along x; the returned hinge node turns it. Solid while shut.
func rd_swing_door(parent: Node3D, nm: String, cx: float, cz: float, base: float) -> Node3D:
	var hinge := Vector3(cx - 0.47, base, cz)  # positive yaw swings it towards -z
	var pv := node3d(parent, nm, hinge, 0.0)
	var leaf := _fit_parts(pv, RD_DOOR_M, "Leaf", Vector3(cx, base + 0.01, cz), 2.02, 90.0, 1, RD_LEAF)
	var b := aabb_of(leaf)
	box_body(pv, "LeafBody", b.get_center() - hinge, b.size, L_WALL)
	return pv


## One straight flight of steps from (z_a, y_a) to (z_b, y_b) between x0 and x1 (solid steps down to
## `base`), a yellow nosing on each, and one smooth slope under them to walk on.
func rd_flight(s: Node3D, nm: String, x0: float, x1: float, z_a: float, y_a: float, z_b: float, y_b: float, steps: int, base: float) -> void:
	var run := (z_b - z_a) / steps
	var rise := (y_b - y_a) / steps
	for i in steps:
		var za := z_a + run * i
		var zb := za + run
		var top := y_a + rise * (i + 1) if rise < 0.0 else y_a + rise * i
		var lo := minf(za, zb)
		var hi := maxf(za, zb)
		slab(s, "%sStep%02d" % [nm, i], Vector3(x0, base, lo), Vector3(x1, top, hi), hm["pillar"], false)
		# a yellow strip along the edge you step down from
		var e0 := zb - signf(run) * 0.05
		slab(s, "%sNose%02d" % [nm, i], Vector3(x0 + 0.04, top - 0.03, minf(e0, zb)), Vector3(x1 - 0.04, top + 0.006, maxf(e0, zb)), hm["trim"], false)
	var a := Vector3((x0 + x1) * 0.5, y_a, z_a)
	var c := Vector3((x0 + x1) * 0.5, y_b, z_b)
	var rb := StaticBody3D.new()
	rb.collision_layer = L_WALL
	rb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(x1 - x0, 0.1, a.distance_to(c))
	cs.shape = bs
	cs.name = "Shape"
	rb.add_child(cs)
	rb.position = (a + c) * 0.5 + Vector3(0, -0.05, 0)
	rb.look_at_from_position(rb.position, c + Vector3(0, -0.05, 0), Vector3.UP)
	add(s, rb, nm + "Ramp")


## The stair door in the south wall (locked: the key is in the maintenance locker) and the stairwell down to
## B3: a landing, ten steps south, a half landing, ten steps north, under the car park into B3.
func rd_stairs() -> void:
	var s := node3d(lvl, "Stairs")
	var w: Material = hm["wall"]
	slab(s, "WellW", Vector3(14.2, B3Y, 10.2), Vector3(14.4, HB, 15.0), w)
	slab(s, "WellE", Vector3(17.6, B3Y, 10.2), Vector3(17.8, HB, 15.0), w)
	slab(s, "WellS", Vector3(14.2, B3Y, 14.8), Vector3(17.8, HB, 15.0), w)
	slab(s, "WellCeil", Vector3(14.2, HB, 10.2), Vector3(17.8, HB + 0.2, 15.0), hm["ceiling"], false)
	slab(s, "WellDivide", Vector3(15.9, B3Y, 10.2), Vector3(16.1, HB, 13.55), w)
	# the top landing (car park level) and the half landing
	slab(s, "LandTop", Vector3(16.1, -0.2, 10.2), Vector3(17.6, 0.0, 10.65), hm["floor"])
	slab(s, "LandMid", Vector3(14.4, B3Y, 13.55), Vector3(17.6, -1.6, 14.8), hm["floor"])
	rd_flight(s, "FlightA", 16.1, 17.6, 10.65, 0.0, 13.55, -1.6, 10, -1.6 - 0.02)
	rd_flight(s, "FlightB", 14.4, 15.9, 13.55, -1.6, 10.65, B3Y, 10, B3Y)
	slab(s, "LandLow", Vector3(14.4, B3Y - 0.1, 10.2), Vector3(15.9, B3Y, 10.65), hm["floor"])
	# under the top landing down to B3's ceiling, and the header over the way into B3
	slab(s, "UnderLand", Vector3(15.9, B3C, 10.2), Vector3(17.8, -0.2, 10.4), w)
	slab(s, "B3Header", Vector3(14.2, B3Y + 2.2, 10.2), Vector3(15.9, 0.0, 10.4), w)
	_paint(s, "WellSign", "B3", Vector3(16.85, -0.9, 14.78), 180.0, 120)
	_paint(s, "WellSign2", "B2 ↑", Vector3(15.15, -0.4, 14.78), 180.0, 70)
	# the door: a leaf hung in the 1 m gap, a plain frame round it
	var p := node3d(props, "StairDoor")
	var pv := rd_swing_door(p, "Pivot", STAIR_X, 10.1, 0.0)
	# a fire-stair door: grey-green steel, rust coming through, a stencil on it
	rd_skin_door(pv.get_node("Leaf") as Node3D, "stair", ["green_metal_rust", 0.8, Color(0.46, 0.5, 0.46)], ["rusty_metal_02", 0.6, Color(0.45, 0.42, 0.4)])
	var lfb := aabb_of(pv.get_node("Leaf").find_child("Object_12", true, false) as Node3D)  # the leaf itself, not its handles
	rd_label(pv, "Stencil", &"radio_sign_stairdoor", Vector3(STAIR_X, 1.62, lfb.position.z - 0.004) - pv.position, 180.0, 26, Color(0.86, 0.84, 0.78, 0.8))
	rd_exit_sign(s, "ExitStair", Vector3(STAIR_X, 2.58, 9.996), 180.0)
	var t := 0.116
	slab(s, "JambA", Vector3(STAIR_X - 0.5, 0, 10.1 - t), Vector3(STAIR_X - 0.45, 2.1, 10.1 + t), hm["trim"], false)
	slab(s, "JambB", Vector3(STAIR_X + 0.45, 0, 10.1 - t), Vector3(STAIR_X + 0.5, 2.1, 10.1 + t), hm["trim"], false)
	slab(s, "JambHead", Vector3(STAIR_X - 0.45, 2.05, 10.1 - t), Vector3(STAIR_X + 0.45, 2.1, 10.1 + t), hm["trim"], false)
	var u := use_body(it_root, "StairDoorUse", Vector3(STAIR_X, 1.0, 9.92), Vector3(0.9, 1.9, 0.2))
	interact(u, "Open", {"prompt_key": &"radio_prompt_stairdoor", "emit_event": &"rd_stairdoor", "use_sound": load(CREEPY + "door key.wav")})
	level_cfg["stair_pivot"] = lvl.get_path_to(pv)
	var o1 := omni2(s, "WellLight", Vector3(16.0, 2.2, 14.2), Color(1.0, 0.2, 0.12), 0.35, 5.0)
	o1.omni_attenuation = 1.2
	var o2 := omni2(s, "WellLightLow", Vector3(15.2, -1.0, 14.2), Color(1.0, 0.2, 0.12), 0.35, 5.0)
	o2.omni_attenuation = 1.2
	_marker(cps, "StairTop", Vector3(STAIR_X, 0.05, 9.2), 0.0)
	_marker(markers, "Shot_StairDoor", Vector3(STAIR_X - 1.2, 0.05, 6.0), 160.0)
	_marker(markers, "Shot_Well", Vector3(16.85, 0.05, 10.4), 180.0)
	_marker(markers, "Shot_WellLow", Vector3(15.15, -1.6 + 0.05, 13.9), 0.0)


## B3: the store under the car park where the old Shirasagi Hospital stock went (rows of wheelchairs, the ward
## beds and screens, the nurses' desk), the electrical room with the spare fuses and an old house phone, and
## behind the shelves a corner nobody should have: a counter, paper tags on a string, and chair No. 49.
func rd_b3() -> void:
	var b3 := node3d(lvl, "B3")
	var s := node3d(b3, "Shell")
	var w: Material = hm["wall"]
	slab(s, "Floor", Vector3(3.8, B3Y - 0.1, -14.2), Vector3(20.2, B3Y, 10.2), hm["floor"])
	slab(s, "Ceiling", Vector3(3.8, B3C, -14.2), Vector3(20.2, B3C + 0.15, 10.2), hm["ceiling"], false)
	slab(s, "WallW", Vector3(3.8, B3Y, -14.2), Vector3(4.0, B3C, 10.4), w)
	slab(s, "WallE", Vector3(20.0, B3Y, -14.2), Vector3(20.2, B3C, 10.4), w)
	slab(s, "WallN", Vector3(4.0, B3Y, -14.2), Vector3(20.0, B3C, -14.0), w)
	slab(s, "WallS1", Vector3(4.0, B3Y, 10.2), Vector3(14.4, B3C, 10.4), w)
	slab(s, "WallS2", Vector3(15.9, B3Y, 10.2), Vector3(20.0, B3C, 10.4), w)
	for e: Array in [["BandW", Vector3(4.0, B3Y + 0.55, -14.0), Vector3(4.02, B3Y + 0.75, 4.4)], ["BandN", Vector3(4.0, B3Y + 0.55, -14.0), Vector3(14.9, B3Y + 0.75, -13.98)],
			["BandE", Vector3(19.98, B3Y + 0.55, -7.9), Vector3(20.0, B3Y + 0.75, 10.2)], ["BandS", Vector3(8.1, B3Y + 0.55, 10.18), Vector3(14.4, B3Y + 0.75, 10.2)]]:
		slab(s, e[0], e[1], e[2], hm["trim"], false)
	for z: float in [-6.0, 2.0]:
		var nm := "Pillar_%d" % int(z)
		rd_post(s, nm, Vector3(12.0, B3Y, z), Vector3(0.6, B3C - B3Y, 0.6))
		slab(s, nm + "Band", Vector3(11.69, B3Y + 0.9, z - 0.31), Vector3(12.31, B3Y + 1.25, z + 0.31), hm["trim"], false)
		_paint(s, nm + "Name", "B3", Vector3(12.0, B3Y + 1.7, z + 0.305), 0.0, 90)
	# the electrical room (north-east): a doorway in its west wall
	slab(s, "ElecW1", Vector3(14.9, B3Y, -14.0), Vector3(15.1, B3C, -11.0), w)
	slab(s, "ElecW2", Vector3(14.9, B3Y, -10.0), Vector3(15.1, B3C, -7.9), w)
	slab(s, "ElecHead", Vector3(14.9, B3Y + 2.1, -11.0), Vector3(15.1, B3C, -10.0), w)
	slab(s, "ElecS", Vector3(15.1, B3Y, -8.1), Vector3(20.0, B3C, -7.9), w)
	for e: Array in [["ElecJA", Vector3(14.884, B3Y, -11.0), Vector3(15.116, B3Y + 2.1, -10.95)], ["ElecJB", Vector3(14.884, B3Y, -10.05), Vector3(15.116, B3Y + 2.1, -10.0)],
			["ElecJH", Vector3(14.884, B3Y + 2.05, -10.95), Vector3(15.116, B3Y + 2.1, -10.05)]]:
		slab(s, e[0], e[1], e[2], hm["trim"], false)
	_paint(s, "ElecSign", "電気室", Vector3(14.88, B3Y + 2.3, -10.5), -90.0, 50)
	# the corner behind the shelves (south-west): walls with one narrow gap
	slab(s, "NookN", Vector3(4.0, B3Y, 4.4), Vector3(8.1, B3C, 4.6), w)
	slab(s, "NookE1", Vector3(7.9, B3Y, 4.6), Vector3(8.1, B3C, 8.9), w)
	slab(s, "NookE2", Vector3(7.9, B3Y, 9.7), Vector3(8.1, B3C, 10.2), w)
	slab(s, "NookHead", Vector3(7.9, B3Y + 2.0, 8.9), Vector3(8.1, B3C, 9.7), w)
	rd_label(s, "StoreSign", &"radio_sign_store", Vector3(11.0, B3Y + 2.05, -13.98), 0.0, 70, Color(0.85, 0.85, 0.8, 0.85))
	rd_label(s, "KeepOut", &"radio_sign_b3", Vector3(11.5, B3Y + 2.0, 10.18), 180.0, 50, Color(0.9, 0.3, 0.2, 0.85))
	var p := node3d(b3, "Stock")
	var WC := PH + "wheelchair_01/wheelchair_01.gltf"
	# two rows of wheelchairs, all facing the same way (west, at the corner behind the shelves)
	var k := 0
	for z: float in [-5.4, -4.2, -3.0, -1.8, -0.6, 0.6, 3.0, 4.2, 5.4]:
		standing(p, WC, "Chair%02d" % k, Vector3(10.0, B3Y, z), 0.95, CHAIR_W + randf_range(-5.0, 5.0), 1)
		k += 1
	for z: float in [-4.8, -3.6, -2.4, -0.0, 3.6, 4.8]:
		standing(p, WC, "Chair%02d" % k, Vector3(13.6, B3Y, z), 0.95, CHAIR_W + randf_range(-5.0, 5.0), 1)
		k += 1
	# shelves along the east wall, boxes on the floor
	var zs := [-5.6, -3.2, -0.8, 1.6, 4.0]
	for i in zs.size():
		var file := "steel_frame_shelves_01/steel_frame_shelves_01.gltf" if i % 2 == 0 else "steel_frame_shelves_02/steel_frame_shelves_02.gltf"
		against(p, PH + file, "Shelf%d" % i, Vector3(20.0, B3Y, zs[i]), Vector3(-1, 0, 0), 1.9, 1)
	for e: Array in [[Vector3(18.5, B3Y, -4.4), 0.5, 10.0], [Vector3(18.6, B3Y, -2.0), 0.45, -20.0], [Vector3(18.4, B3Y, 2.8), 0.55, 35.0],
			[Vector3(17.9, B3Y, 7.6), 0.5, 5.0], [Vector3(18.6, B3Y, 7.9), 0.45, 60.0], [Vector3(9.0, B3Y, -1.2), 0.45, 15.0]]:
		standing(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % k, e[0], e[1], e[2], -1)
		k += 1
	standing(p, PH + "barrel_03/barrel_03.gltf", "Barrel", Vector3(19.3, B3Y, 9.4), 0.9, 0.0, 1)
	standing(p, PH + "trashbag/trashbag.gltf", "Bag", Vector3(4.6, B3Y, 0.8), 0.6, 30.0, -1)
	standing(p, PH + "vintage_crutches_01/vintage_crutches_01.gltf", "Crutches", Vector3(12.0, B3Y, 2.55), 1.3, 0.0, 1)
	# the shelf in front of the gap into the corner (the manifest says the chair is "behind the shelves")
	standing(p, PH + "steel_frame_shelves_02/steel_frame_shelves_02.gltf", "ShelfGap", Vector3(9.3, B3Y, 7.4), 1.9, 90.0, 1)
	# the manifest, clipped to a crate by the foot of the stairs
	var c1 := standing(p, PH + "plastic_crate_02/plastic_crate_02.gltf", "Crate1", Vector3(16.6, B3Y, 7.2), 0.55, 10.0, -1)
	var c1b := aabb_of(c1)
	var c2 := fit(p, PH + "plastic_crate_02/plastic_crate_02.gltf", "Crate2", Vector3(c1b.get_center().x, c1b.end.y, c1b.get_center().z), 0.55, -5.0, -1)
	var c2b := aabb_of(c2)
	var cb := fit(p, PH + "clipboard/clipboard.gltf", "Manifest", Vector3(c2b.get_center().x, c2b.end.y, c2b.get_center().z), 0.3, 200.0, -1)
	var mu := use_body(it_root, "ManifestUse", aabb_of(cb).get_center(), Vector3(0.45, 0.3, 0.45))
	interact(mu, "Read", {"prompt_key": &"radio_prompt_manifest", "emit_event": &"lore:radio_manifest", "use_sound": sfx(KN + "rpg_audio/Audio/bookFlip2.ogg")})
	# the ward: four beds against the west wall, screens between, the nurses' desk at the north end
	for i in 4:
		standing(p, PH + "old_bed_frame/old_bed_frame.gltf", "Bed%d" % i, Vector3(5.2, B3Y, -12.0 + i * 2.6), 2.0, BED_YAW, -1)
	for i in 3:
		standing(p, PH + "chinese_screen_panels/chinese_screen_panels.gltf", "Screen%d" % i, Vector3(5.5, B3Y, -10.7 + i * 2.6), 1.65, 0.0, 1)
	var nd := standing(p, PH + "metal_office_desk/metal_office_desk.gltf", "NurseDesk", Vector3(8.2, B3Y, -12.3), 0.76, DESK_YAW, 1)
	var ndb := aabb_of(nd)
	fit(p, PH + "medical_box/medical_box.gltf", "MedBox", Vector3(ndb.get_center().x - 0.35, ndb.end.y, ndb.get_center().z), 0.3, 20.0, -1)
	# who stands behind that desk for a moment (the Custodian, hands folded like a clerk)
	var gl := node3d(p, "Glimpse", Vector3(8.2, B3Y, -13.45), KEEPER_FACE_S)
	_custodian_body(gl)
	level_cfg["glimpse_path"] = lvl.get_path_to(gl)
	# the chair that comes for him (no body: it rolls)
	var rc := fit(p, WC, "RushChair", Vector3(9.0, B3Y + 0.01, -10.2), 0.95, CHAIR_W + 60.0, 1)
	level_cfg["rush_chair"] = lvl.get_path_to(rc)
	# the electrical room: the fuse cabinet, a junction box, the old house phone
	var fb := against(p, PH + "power_box_01/power_box_01.gltf", "FuseBox", Vector3(20.0, B3Y + 1.0, -11.2), Vector3(-1, 0, 0), 0.75, 1)
	var fbb := aabb_of(fb)
	var fu := use_body(it_root, "FuseUse", fbb.get_center() + Vector3(-0.05, 0, 0), fbb.size + Vector3(0.12, 0.1, 0.1))
	interact(fu, "Take", {"prompt_key": &"radio_prompt_fusebox", "require_flags": PackedStringArray(["booth_power_out"]), "forbid_flags": PackedStringArray(["booth_fuse"]),
		"mode": 1, "hold_time": 2.0, "set_flags": PackedStringArray(["booth_fuse"]), "emit_event": &"rd_fuse", "use_sound": sfx(KN + "rpg_audio/Audio/metalLatch.ogg")})
	against(p, PH + "utility_box_01/utility_box_01.gltf", "Junction", Vector3(20.0, B3Y + 0.9, -13.0), Vector3(-1, 0, 0), 0.55, 1)
	var ph := against(p, PH + "vintage_telephone_wall_clock/vintage_telephone_wall_clock.gltf", "HousePhone", Vector3(17.6, B3Y + 1.05, -14.0), Vector3(0, 0, 1), 0.5, 1, "", false)
	var phb := aabb_of(ph)
	var phu := use_body(it_root, "HousePhoneUse", phb.get_center(), phb.size + Vector3(0.12, 0.1, 0.12))
	interact(phu, "Answer", {"prompt_key": &"radio_prompt_b3phone", "require_flags": PackedStringArray(["rd_b3_ring"]), "emit_event": &"rd_b3_phone",
		"use_sound": sfx(KN + "interface_sounds/Audio/click_002.ogg")})
	interact(phu, "Idle", {"prompt_key": &"radio_prompt_b3phone_idle", "forbid_flags": PackedStringArray(["rd_b3_ring"]), "thought_key": &"radio_line_b3phone_idle"})
	level_cfg["house_phone"] = lvl.get_path_to(ph)
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "ElecBin", Vector3(15.6, B3Y, -13.4), 0.6, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	# the corner: a counter, paper tags on a string, chair No. 49 waiting in front of it, one bulb
	var n := node3d(p, "Nook")
	var desk := against(n, PH + "metal_office_desk/metal_office_desk.gltf", "Counter", Vector3(6.0, B3Y, 4.6), Vector3(0, 0, 1), 0.76, 1)
	var dkb := aabb_of(desk)
	fit(n, PH + "vintage_stapler/vintage_stapler.gltf", "CounterStapler", Vector3(dkb.get_center().x + 0.3, dkb.end.y, dkb.get_center().z + 0.05), 0.16, 30.0, -1)
	var cu := use_body(it_root, "CounterUse", dkb.get_center(), dkb.size + Vector3(0.1, 0.1, 0.1))
	interact(cu, "Look", {"prompt_key": &"radio_prompt_counter", "thought_key": &"radio_line_counter"})
	slab(n, "TagString", Vector3(4.5, B3Y + 1.948, 4.604), Vector3(7.5, B3Y + 1.954, 4.61), hm["paint"], false)
	var tags := node3d(n, "Tags")
	for i in 5:
		rd_tag(tags, "Tag%d" % (i + 1), StringName("radio_tags_%d" % (i + 1)), Vector3(4.9 + i * 0.58, B3Y + 1.948, 4.62), 0.0, 0.05 + 0.03 * (i % 2), Vector2(0.09, 0.17))
	var tu := use_body(it_root, "TagsUse", Vector3(6.05, B3Y + 1.75, 4.75), Vector3(3.0, 0.4, 0.25))
	interact(tu, "Look", {"prompt_key": &"radio_prompt_tags", "emit_event": &"rd_tags"})
	level_cfg["tags_root"] = lvl.get_path_to(tags)
	var c49 := standing(n, WC, "Chair49", Vector3(6.0, B3Y, 6.0), 0.95, CHAIR_N, 1)
	level_cfg["chair49"] = lvl.get_path_to(c49)
	var c49b := aabb_of(c49)
	# the kept tag on its push handle (the handles are the chair's back, top)
	var hp := Vector3(c49b.get_center().x + 0.18, c49b.end.y - 0.02, c49b.end.z - 0.03)
	rd_tag(n, "KeptTag", &"radio_tag_face", hp, 0.0, 0.06)
	var ku := use_body(it_root, "KeptTagUse", hp + Vector3(0, -0.12, 0.02), Vector3(0.3, 0.32, 0.3))
	interact(ku, "Read", {"prompt_key": &"radio_prompt_tag", "emit_event": &"lore:radio_kept", "set_flags": PackedStringArray(["run_kept_radio"]),
		"use_sound": sfx(KN + "rpg_audio/Audio/cloth1.ogg")})
	fit(n, PH + "lightbulb_01/lightbulb_01.gltf", "Bulb", Vector3(6.0, B3C - 0.13, 6.4), 0.12, 0.0, 1)
	var nl := omni2(n, "BulbLight", Vector3(6.0, B3C - 0.25, 6.4), Color(1.0, 0.72, 0.42), 0.55, 4.5, true)
	level_cfg["nook_light"] = lvl.get_path_to(nl)
	# battery lamps (dim red) on the walls: they die when the fuse comes out
	var lights: Array = []
	for e: Array in [["Stair", Vector3(15.15, B3Y + 2.3, 10.2), Vector3(0, 0, -1)], ["West", Vector3(4.0, B3Y + 2.3, -2.0), Vector3(1, 0, 0)],
			["East", Vector3(20.0, B3Y + 2.3, 7.4), Vector3(-1, 0, 0)], ["Ward", Vector3(10.6, B3Y + 2.3, -14.0), Vector3(0, 0, 1)],
			["Elec", Vector3(17.6, B3Y + 2.3, -8.1), Vector3(0, 0, -1)]]:
		var nrm: Vector3 = e[2]
		against(p, PH + "security_light/security_light.gltf", "Lamp" + e[0], e[1], nrm, 0.3, -1, "", false)
		var o := omni2(p, "B3Light" + e[0], e[1] + nrm * 0.4 + Vector3(0, -0.15, 0), Color(1.0, 0.18, 0.1), 0.5, 7.5)
		o.omni_attenuation = 1.1
		lights.append(lvl.get_path_to(o))
	level_cfg["b3_lights"] = lights
	# zones and the checkpoint at the foot of the stairs
	var z := lvl.get_node("Zones") if lvl.has_node("Zones") else node3d(lvl, "Zones")
	zone2(z, "rd_b3", Vector3(3.8, B3Y - 0.2, -14.2), Vector3(20.2, B3C, 10.6))
	zone2(z, "cp_B3", Vector3(14.4, B3Y - 0.2, 8.6), Vector3(15.9, B3Y + 1.6, 10.6))
	zone2(z, "cp_StairTop", Vector3(16.1, -0.3, 10.2), Vector3(17.6, 2.2, 10.65))
	zone2(z, "rd_elec", Vector3(15.1, B3Y - 0.2, -14.0), Vector3(20.0, B3C, -8.1))
	zone2(z, "rd_elec_out", Vector3(11.0, B3Y - 0.2, -13.6), Vector3(14.9, B3C, -7.0))
	zone2(z, "rd_nook", Vector3(4.0, B3Y - 0.2, 4.6), Vector3(7.9, B3C, 10.2))
	zone2(z, "rd_nook_gap", Vector3(8.1, B3Y - 0.2, 8.4), Vector3(9.0, B3C, 10.2))
	_marker(cps, "B3", Vector3(15.15, B3Y + 0.05, 9.4), 0.0)
	for e: Array in [["Shot_B3Arrive", Vector3(15.15, B3Y + 0.05, 9.6), 0.0], ["Shot_B3Hall", Vector3(16.5, B3Y + 0.05, 0.0), 60.0],
			["Shot_B3Ward", Vector3(11.0, B3Y + 0.05, -6.0), 50.0], ["Shot_B3Desk", Vector3(9.5, B3Y + 0.05, -9.0), 20.0],
			["Shot_B3Elec", Vector3(15.8, B3Y + 0.05, -9.0), -60.0], ["Shot_B3Nook", Vector3(7.3, B3Y + 0.05, 9.2), 30.0],
			["Shot_B3Chair", Vector3(6.4, B3Y + 0.05, 8.2), 0.0], ["Shot_B3Rows", Vector3(16.0, B3Y + 0.05, 6.0), 70.0]]:
		_marker(markers, e[0], e[1], e[2])


## The Custodian at the booth door at five (true ending only): hands folded, paper tags hanging from them.
func rd_keeper() -> void:
	var k := node3d(lvl, "Keeper", Vector3(0.15, 0.0, 8.35), KEEPER_FACE_N)
	var m := _custodian_body(k)
	# (its watchful idle already holds its hands together in front, like a clerk)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for side: String in ["L", "R"]:
		var ba := BoneAttachment3D.new()
		ba.bone_name = "hand." + side
		add(sk, ba, "TagHand" + side)
		for i in 2:
			rd_tag(ba, "Tag%d" % i, &"radio_tags_5", Vector3((i - 0.5) * 0.05, -0.02, 0.03), 0.0, 0.08 + i * 0.05, Vector2(0.07, 0.13))
	var kl := omni2(lvl, "KeeperLight", Vector3(0.0, 2.25, 7.55), Color(0.7, 0.76, 0.9), 0.0, 4.0)
	kl.shadow_enabled = true
	level_cfg["keeper_path"] = "Keeper"
	level_cfg["keeper_light"] = "KeeperLight"


# ------------------------------------------------------------------------------------------------ round 3 (doors, Japan)

## A Poly Haven texture set as a material whose texture is fixed to the model (object-space triplanar), so it
## does not slide over a door while the door swings. `tile_m`: metres per repeat; `unit_m`: metres per model unit.
func rd_local_pbr(nm: String, base: String, tile_m: float, tint: Color, unit_m: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var f := PH + base + "/" + base
	m.albedo_texture = tex(f + "_diffuse_1k.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = tex(f + "_nor_gl_1k.jpg")
	m.normal_scale = 0.8
	m.roughness_texture = tex(f + "_rough_1k.jpg")
	m.roughness = 1.0
	m.ao_enabled = ResourceLoader.exists(f + "_ao_1k.jpg")
	if m.ao_enabled:
		m.ao_texture = tex(f + "_ao_1k.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = Vector3.ONE * (unit_m / tile_m)
	return mat2(nm, m) as StandardMaterial3D


## Gives one of the sourced door models (house_entrance_door) its own worn look: `leaf` and `frame` are
## [texture set, metres per repeat, tint]; its little window gets a film of grime. Same model, three doors that
## do not look alike (the Lost Property door in the shop is done the same way).
func rd_skin_door(door: Node3D, key: String, leaf: Array, frame: Array) -> void:
	lvl.set_editable_instance(door, true)  # or the material changes inside the model are not saved
	var meshes := door.find_children("*", "MeshInstance3D", true, false)
	var unit := (meshes[0] as Node3D).global_transform.basis.get_scale().y  # (y: a door fitted to a gap is stretched across)
	var lm := rd_local_pbr("m_door_%s_leaf" % key, leaf[0], leaf[1], leaf[2], unit)
	var fm := rd_local_pbr("m_door_%s_frame" % key, frame[0], frame[1], frame[2], unit)
	if not hm.has("door_grime"):
		var g := StandardMaterial3D.new()
		g.albedo_texture = tex(PH + "rusty_metal_02/rusty_metal_02_diffuse_1k.jpg")
		g.albedo_color = Color(0.17, 0.14, 0.11, 0.86)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.roughness = 0.9
		hm["door_grime"] = mat2("m_door_grime", g)
	for c: Node in meshes:
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var on := m.resource_name if m != null else ""
			mi.set_surface_override_material(i, hm["door_grime"] if on.contains("glass") else (lm if on == "metal-DarkGrey" else fm))


## Noto Sans JP at a heavier weight (it is a variable font): painted and printed signs are bold.
func rd_bold(weight: int) -> Font:
	if not rd_fonts.has(weight):
		var fv := FontVariation.new()
		fv.base_font = load(FONT_JP)
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		rd_fonts[weight] = fv
	return rd_fonts[weight]


## A green emergency-exit sign (非常口) on a wall: a thin lit plate (trim) with the words on it. It stays lit
## on its battery when the power goes, like the real ones. `at`: the wall point; `yaw`: which way it faces.
func rd_exit_sign(parent: Node3D, nm: String, at: Vector3, yaw: float) -> void:
	if not hm.has("exit_green"):
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(0.1, 0.62, 0.32)
		g.emission_enabled = true
		g.emission = Color(0.12, 0.8, 0.4)
		g.emission_energy_multiplier = 0.9
		g.roughness = 0.5
		hm["exit_green"] = mat2("m_b_exit_green", g)
	var h := node3d(parent, nm, at, yaw)
	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.4, 0.15, 0.02)
	plate.mesh = bm
	plate.material_override = hm["exit_green"]
	plate.position = Vector3(0, 0, 0.01)
	add(h, plate, "Plate")
	var l := rd_label(h, "Words", &"radio_sign_exit", Vector3(0, 0, 0.0225), 0.0, 22, Color(0.97, 1.0, 0.97, 1.0))
	l.font = rd_bold(700)
	l.shaded = false


## Paint on the floor (止まれ, 徐行, arrows): Japanese, lying flat, its top towards `yaw`'s forward (yaw 0 = north).
func rd_floor_mark(parent: Node3D, nm: String, key: StringName, at: Vector3, yaw: float, px: int) -> void:
	var l := rd_label(parent, nm, key, at + Vector3(0, 0.004, 0), 0.0, px, Color(0.86, 0.86, 0.8, 0.8))
	l.rotation_degrees = Vector3(-90.0, yaw, 0)
	l.pixel_size = 0.006
	l.font = rd_bold(800)


## A printed notice board (white plate with dark Japanese print), flat on a wall.
func rd_plate(parent: Node3D, nm: String, key: StringName, at: Vector3, yaw: float, size: Vector2, px: int, ink: Color = Color(0.12, 0.12, 0.14)) -> void:
	if not hm.has("plate"):
		hm["plate"] = flat2("m_b_plate", Color(0.78, 0.78, 0.74), 0.8)
	var h := node3d(parent, nm, at, yaw)
	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.006)
	plate.mesh = bm
	plate.material_override = hm["plate"]
	plate.position = Vector3(0, 0, 0.003)
	add(h, plate, "Plate")
	var l := rd_label(h, "Words", key, Vector3(0, 0, 0.0075), 0.0, px, ink)
	l.pixel_size = 0.0015
	l.font = rd_bold(500)
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	l.width = size.x * 0.88 / l.pixel_size


## What makes the car park read as a Japanese one: green exit signs, 止まれ and 徐行 painted on the floor,
## the guard-room plate over the booth glass, the usual "we accept no responsibility" board, the speed limit,
## no smoking in the booth, the headroom bar at the foot of the ramp.
func rd_japan() -> void:
	var s := lvl.get_node("Shell") as Node3D
	var j := node3d(lvl, "Japan")
	# the headroom beam across the mouth of the ramp (the exit sign used to hang in the air there)
	slab(s, "RampBeam", Vector3(-18.0, 2.35, -30.2), Vector3(-14.0, HB, -30.0), hm["trim"])
	var rs := s.get_node("RampSign") as Label3D
	rs.position = Vector3(-16.0, 2.58, -29.996)
	rs.modulate = Color(0.1, 0.1, 0.1, 0.9)
	rs.font_size = 46
	rs.font = rd_bold(700)
	var hr := rd_label(j, "Headroom", &"radio_sign_height", Vector3(-16.0, 2.43, -29.996), 0.0, 26, Color(0.1, 0.1, 0.1, 0.9))
	hr.font = rd_bold(700)
	rd_exit_sign(j, "ExitRamp", Vector3(-18.6, 2.45, -29.998), 0.0)
	# the floor
	rd_floor_mark(j, "Stop", &"radio_floor_stop", Vector3(-16.0, 0, -27.3), 0.0, 80)
	rd_floor_mark(j, "SlowN", &"radio_floor_slow", Vector3(0.0, 0, -20.0), 90.0, 80)
	rd_floor_mark(j, "SlowE", &"radio_floor_slow", Vector3(12.8, 0, -2.0), 0.0, 80)
	rd_floor_mark(j, "ExitArrow", &"radio_floor_exit", Vector3(-8.0, 0, -19.5), 0.0, 70)
	rd_floor_mark(j, "ExitArrow2", &"radio_floor_exit_n", Vector3(-16.0, 0, -22.0), 0.0, 70)
	# the guard room's plate, over its glass, outside
	rd_label(j, "GuardPlate", &"radio_sign_guard", Vector3(0, 2.4, BOOTH_Z0 - 0.12 - 0.004), 180.0, 36, Color(0.92, 0.92, 0.88, 0.9))
	# boards on the walls
	rd_plate(j, "Liability", &"radio_notice_liability", Vector3(-20.0 + 0.002, 1.55, 2.6), 90.0, Vector2(0.6, 0.42), 21)
	rd_plate(j, "Speed", &"radio_notice_speed", Vector3(-4.0, 1.75, -30.0 + 0.002), 0.0, Vector2(0.55, 0.3), 36, Color(0.65, 0.08, 0.06))
	rd_plate(j, "SpeedE", &"radio_notice_speed", Vector3(20.0 - 0.002, 1.75, -4.6), -90.0, Vector2(0.55, 0.3), 36, Color(0.65, 0.08, 0.06))
	rd_plate(j, "NoSmoking", &"radio_notice_nosmoking", Vector3(-1.2, 2.05, BOOTH_Z1 - 0.002), 180.0, Vector2(0.24, 0.12), 44, Color(0.7, 0.06, 0.05))
	rd_plate(j, "Arrears", &"radio_notice_monthly", Vector3(-20.0 + 0.002, 1.55, 5.6), 90.0, Vector2(0.5, 0.36), 21)


## The signs painted as plain Japanese text get the text key they say (meta "read_key"), so a glance at them
## shows the English (core JHLookReader). The long boards get a "Read" that shows the English as a thought.
func rd_read_keys() -> void:
	for e: Array in [["Shell/HospitalSign", "radio_sign_hospital"], ["Shell/HospitalSignN", "radio_sign_hospital_b2"],
			["Shell/StairSign", "radio_sign_stairs"], ["Shell/RampSign", "radio_sign_ramp"], ["Shell/LiftSign", "radio_sign_lift"],
			["B3/Shell/ElecSign", "radio_sign_elec"]]:
		lvl.get_node(e[0]).set_meta(&"read_key", e[1])
	for e: Array in [["Liability", &"radio_notice_liability"], ["Arrears", &"radio_notice_monthly"]]:
		var h := lvl.get_node("Japan/" + e[0]) as Node3D
		var face := h.global_basis.z
		var u := use_body(it_root, e[0] + "Use", h.global_position + face * 0.04, Vector3(0.6, 0.45, 0.6))
		interact(u, "Read", {"prompt_key": &"radio_prompt_board", "thought_key": e[1], "thought_seconds": 7.0})


## Light layers: B3's lamps light only B3 (render layer L_B3); the car park's lamps leave B3 alone.
func rd_light_masks() -> void:
	var bit := 1 << (L_B3 - 1)
	var b3 := lvl.get_node("B3")
	for g: Node in b3.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).layers = bit
	var pl := lvl.get_node("Player")
	for l: Node in lvl.find_children("*", "Light3D", true, false):
		var li := l as Light3D
		if pl.is_ancestor_of(li):
			continue  # the torch lights everything
		if b3.is_ancestor_of(li):
			li.light_cull_mask = bit
		else:
			li.light_cull_mask = li.light_cull_mask & ~bit


## The notes size their writing to the Japanese text; read strings.csv straight away so lines added since the
## last import are measured too.
func rd_load_strings() -> void:
	var f := FileAccess.open("res://game/data/text/strings.csv", FileAccess.READ)
	if f == null:
		return
	var ja := Translation.new()
	ja.locale = "ja"
	var en := Translation.new()
	en.locale = "en"
	f.get_csv_line()
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < 3 or row[0] == "":
			continue
		en.add_message(StringName(row[0]), row[1])
		ja.add_message(StringName(row[0]), row[2])
	TranslationServer.add_translation(en)
	TranslationServer.add_translation(ja)


# ------------------------------------------------------------------------------------------------ round 4 (new assets, 27 Dec)

## The rusty double door (photo scan, Sketchfab "old rusty garage door"): the scan stands tilted in its file, so its
## meshes get a fixed turn (worked out once from its vertices) that stands it upright, front to +Z, bottom at 0.
const RD_RUST_R := [Vector3(-0.14570173, 0.92792151, 0.34312195), Vector3(0.9890771, 0.14444264, 0.02937386), Vector3(-0.02230481, 0.34365388, -0.93883146)]
const RD_RUST_C := Vector3(0.0573296, 0.02528736, -0.00254874)
const RD_RUST_W := 19.16  # its width, in mesh units (the height is 0.815 of it)
const RD_RUST_BOTTOM := 7.1
const RD_PACK := "barrier_traffic_cone_pack/scene.gltf"


## Stands the rusty door with its face plane on `at` (bottom centre), turned `yaw`, `width` metres wide.
## The parts that stick out behind it go into the wall. Returns its holder.
func rd_rusty_door(parent: Node3D, nm: String, at: Vector3, yaw: float, width: float) -> Node3D:
	var h := node3d(parent, nm, at, yaw)
	var m := instance(h, SF + "old_rusty_garage_door/scene.gltf", "Model", Vector3.ZERO, 0.0)
	lvl.set_editable_instance(m, true)
	var s := width / RD_RUST_W
	var r: Vector3 = RD_RUST_R[0]
	var a: Vector3 = RD_RUST_R[1]
	var f: Vector3 = RD_RUST_R[2]
	var bs := Basis(Vector3(r.x, a.x, f.x), Vector3(r.y, a.y, f.y), Vector3(r.z, a.z, f.z)).scaled(Vector3.ONE * s)
	var xf := Transform3D(bs, -(bs * RD_RUST_C) + Vector3(0, RD_RUST_BOTTOM * s, 0))
	for c: Node in m.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).global_transform = h.global_transform * xf
	return h


## One piece of the barrier and cone pack (Object_3 cone, Object_7 yellow barrier, Object_10 post, Object_13 drum,
## Object_17 short striped barrier). `solid`: gets a box body (the big ones in walking areas).
func rd_pack(parent: Node3D, part: String, nm: String, at: Vector3, size_m: float, yaw: float, solid: bool, axis: int = -1) -> Node3D:
	if solid:
		return standing(parent, SF + RD_PACK, nm, at + Vector3(0, -0.03, 0), size_m, yaw, axis, part)
	return _fit_parts(parent, SF + RD_PACK, nm, at, size_m, yaw, axis, part)


## The new car-park props: the ticket machine and its bollards at the foot of the exit ramp, a closed bay behind a
## striped barrier, the rusty storeroom door in the south wall with a barrier and cones in front, a knocked-over cone.
## Every spot keeps the woman's stage marks, the cameras' views, the lane up the ramp and the booth clear.
func rd_assets() -> void:
	var p := node3d(props, "Parking")
	# the exit: a Japanese ticket machine on the driver's (east) side just inside the ramp, a dome bollard in front
	# of it, a striped post behind; the lane (x -18 .. -14.6) stays open for the walk out at five
	standing(p, SF + "japanese_parking_machine/scene.gltf", "TicketMachine", Vector3(-14.34, -0.03, -31.3), 1.5, -90.0, 1)
	standing(p, SF + "parking_barrier/scene.gltf", "Bollard", Vector3(-14.4, -0.03, -30.6), 0.5, 0.0, 1)
	# the barrier arm across the way out, just past the machine (it lifts when the shutter goes up at five)
	rd_exit_barrier(p, Vector3(-14.42, 0, -32.05))
	rd_pack(p, "Object_10", "RampPostW", Vector3(-17.65, 0, -30.5), 0.8, 0.0, false, 1)
	fit(p, SF + "worn_traffic_cone/scene.gltf", "RampCone", Vector3(-17.55, 0, -29.4), 0.6, 20.0, 1)
	# bay 4: closed off (a striped barrier across its mouth, cones, a drum by the wall)
	rd_pack(p, "Object_17", "BayBarrier", Vector3(-2.9, 0, -25.45), 2.0, 90.0, true)
	rd_pack(p, "Object_3", "BayCone0", Vector3(-3.9, 0, -26.5), 0.7, 15.0, false, 1)
	rd_pack(p, "Object_3", "BayCone1", Vector3(-2.0, 0, -27.6), 0.7, -30.0, false, 1)
	fit(p, SF + "worn_traffic_cone/scene.gltf", "BayCone2", Vector3(-3.4, 0, -28.6), 0.6, 70.0, 1)
	rd_pack(p, "Object_13", "BayDrum", Vector3(-2.2, 0, -29.45), 0.85, 40.0, true, 1)
	# the storeroom in the south wall, east of the booth: the old rusty double door, a barrier and cones before it
	var dw := 2.8
	rd_rusty_door(p, "StoreDoor", Vector3(8.5, 0, 9.965), 180.0, dw)
	box_body(p, "StoreDoorCol", Vector3(8.5, dw * 0.41, 9.9), Vector3(dw, dw * 0.82, 0.16), L_WALL)
	rd_pack(p, "Object_7", "StoreBarrier", Vector3(8.0, 0, 9.25), 1.6, 172.0, true)
	rd_pack(p, "Object_3", "StoreCone", Vector3(9.75, 0, 9.3), 0.7, 0.0, false, 1)
	fit(p, SF + "worn_traffic_cone/scene.gltf", "StoreCone2", Vector3(6.85, 0, 9.4), 0.6, -40.0, 1)
	# a cone knocked over by pillar B2
	fit(p, SF + "worn_traffic_cone/scene.gltf", "FallenCone", Vector3(-3.25, 0, -12.9), 0.6, 35.0, -1, null, "", Vector3(0, 0, 90))
	_marker(markers, "Shot_Exit", Vector3(-16.5, 0.05, -26.0), -20.0)
	_marker(markers, "Shot_Store", Vector3(8.0, 0.05, 5.0), 180.0)
	_marker(markers, "Shot_Bay4", Vector3(-2.0, 0.05, -21.0), 10.0)


const RD_GARAGE := "res://game/assets/sketchfab/parking_garage_piece/scene.gltf"
var rd_post_mesh: ArrayMesh


## One column of the parking garage piece (Idmenthal, CC BY): the piece is a single mesh (a floor with ten
## columns standing on it), so the triangles of one column are copied out of it into their own mesh (saved
## beside the level, origin at its foot centre, 1 unit = 1 m). Nothing is modelled: every triangle is the model's.
func rd_garage_post() -> ArrayMesh:
	if rd_post_mesh != null:
		return rd_post_mesh
	var sc := (load(RD_GARAGE) as PackedScene).instantiate() as Node3D
	var mi := sc.find_child("Object_2", true, false) as MeshInstance3D
	var xf := Transform3D.IDENTITY
	var n: Node = mi
	while n != null and n is Node3D:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	var src := mi.mesh
	var arr := src.surface_get_arrays(0)
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var tan: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT] if arr[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	# the column whose foot is at about x -3.9, z +6.1 (all ten are the same)
	var box := AABB(Vector3(-4.3, -0.1, 5.8), Vector3(0.9, 4.2, 0.6))
	var sel: Array[int] = []
	for attempt in 2:
		if attempt == 1:
			if not sel.is_empty():
				break
			box.position.z = -6.4
		for t in range(0, idx.size(), 3):
			var inside := true
			for k in 3:
				inside = inside and box.has_point(xf * pos[idx[t + k]])
			if inside:
				sel.append(t)
	var bb := AABB()
	var first := true
	for t: int in sel:
		for k in 3:
			var v := xf * pos[idx[t + k]]
			bb = AABB(v, Vector3.ZERO) if first else bb.expand(v)
			first = false
	var foot := Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
	var basis_n := xf.basis.inverse().transposed()
	var np := PackedVector3Array()
	var nn := PackedVector3Array()
	var nu := PackedVector2Array()
	var nt := PackedFloat32Array()
	var ni := PackedInt32Array()
	var remap := {}
	for t: int in sel:
		for k in 3:
			var o := idx[t + k]
			if not remap.has(o):
				remap[o] = np.size()
				np.append(xf * pos[o] - foot)
				nn.append((basis_n * nrm[o]).normalized())
				nu.append(uv[o])
				if tan.size() > 0:
					var tv := (xf.basis * Vector3(tan[o * 4], tan[o * 4 + 1], tan[o * 4 + 2])).normalized()
					nt.append_array(PackedFloat32Array([tv.x, tv.y, tv.z, tan[o * 4 + 3]]))
			ni.append(remap[o])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = np
	out[Mesh.ARRAY_NORMAL] = nn
	out[Mesh.ARRAY_TEX_UV] = nu
	if nt.size() > 0:
		out[Mesh.ARRAY_TANGENT] = nt
	out[Mesh.ARRAY_INDEX] = ni
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	var gm := StandardMaterial3D.new()
	var GT := "res://game/assets/sketchfab/parking_garage_piece/textures/Mat.1_"
	gm.albedo_texture = load(GT + "baseColor.png")
	gm.albedo_color = Color(0.86, 0.86, 0.84)
	gm.normal_enabled = true
	gm.normal_texture = load(GT + "normal.png")
	gm.roughness = 0.92
	m.surface_set_material(0, mat2("m_b_garage_post", gm))
	print("garage post: ", sel.size(), " triangles, size ", bb.size)
	sc.free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_B + "pieces"))
	rd_post_mesh = save_res(m, DIR_B + "pieces/garage_post.res") as ArrayMesh
	return rd_post_mesh


## A garage column standing on `foot`, scaled to `size` (metres), solid.
func rd_post(parent: Node3D, nm: String, foot: Vector3, size: Vector3) -> void:
	var m := rd_garage_post()
	var ab := m.get_aabb()
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = foot
	mi.scale = Vector3(size.x / ab.size.x, size.y / ab.size.y, size.z / ab.size.z)
	add(parent, mi, nm)
	box_body(parent, nm + "_Col", foot + Vector3(0, size.y * 0.5, 0), size, L_WALL)


const RD_BARRIER := "res://game/assets/sketchfab/low_poly_vehicle_barrier/scene.gltf"
const RD_ARM_LEN := 3.1
const RD_ARM_OPEN := 36.0  # degrees: the low ceiling over the ramp stops it going higher


## The exit barrier (Leandro Dotta, CC BY): its post and hub as they come; its arm's meshes are bound to the
## skeleton in a way that throws them far off (a broken export), so they are hung on a pivot of ours at the hub
## instead (the model's own triangles, sized to a 3.1 m arm) and the script turns the pivot. Arm points west.
func rd_exit_barrier(parent: Node3D, foot: Vector3) -> void:
	var h := node3d(parent, "ExitBarrier", foot, 180.0)
	var m := instance(h, RD_BARRIER, "Model", Vector3.ZERO, 0.0, 1.0)
	lvl.set_editable_instance(m, true)
	var base := m.find_child("Base_orange_0", true, false) as MeshInstance3D
	var bb := aabb_of(base)
	m.global_position += Vector3(foot.x - bb.get_center().x, foot.y - bb.position.y, foot.z - bb.get_center().z)
	var hub_mi := m.find_child("Object_10", true, false) as MeshInstance3D
	hub_mi.extra_cull_margin = 16.0  # its box is reckoned from the unskinned mesh, 10 m off
	# the hub sits on the post's face, 0.9 m up (skinned: placed from the bone at rest)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var hub := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bone_00")).origin
	var pv := node3d(h, "ArmPivot", h.to_local(hub), 0.0)
	var raw_len := 531.96
	var bs := Basis(Vector3(RD_ARM_LEN / raw_len, 0, 0), Vector3(0, 0.11 / 58.04, 0), Vector3(0, 0, 0.05 / 12.0))
	var xf := Transform3D(bs, -(bs * Vector3(0.0, -1044.74, 18.2)))
	for part: String in ["Object_12", "Object_13"]:
		var src := m.find_child(part, true, false) as MeshInstance3D
		src.visible = false
		var mi := MeshInstance3D.new()
		mi.mesh = src.mesh
		mi.transform = xf
		add(pv, mi, "Arm_" + part)
	var col := box_body(h, "ArmCol", h.to_local(hub) + Vector3(RD_ARM_LEN * 0.5, 0, 0), Vector3(RD_ARM_LEN, 0.4, 0.3), L_WALL)
	level_cfg["exit_arm"] = lvl.get_path_to(pv)
	level_cfg["exit_arm_col"] = lvl.get_path_to(col)
	level_cfg["exit_arm_open"] = RD_ARM_OPEN


## The roller shutter (Poly Haven) gone rusty: its own slats and paint, with rust laid over them (a second pass
## that multiplies the Poly Haven rusty-metal photo texture onto it, mapped in world space so the leaves join up).
const RD_SHUTTER := "res://game/assets/sketchfab/rolling_shutter/scene.gltf"
const RD_VIL := "res://game/assets/itch/psx_japanese_village/FBX/"


## The street past the shutter at grey dawn (village kit pieces only; the ground and sky are the shell).
func rd_street(p: Node3D, s: Node3D) -> void:
	var st := node3d(p, "Street")
	var z0 := RAMP_END  # the kerb line
	# the road across the mouth of the ramp, 2 m tiles, two lanes; the pavement on our side is the ramp floor
	for k in 18:
		var x := -33.0 + k * 2.0
		fit(st, RD_VIL + "07_Kit_Lane_And_Ground/road_cracked_2m.fbx" if k % 5 == 2 else RD_VIL + "07_Kit_Lane_And_Ground/road_2m.fbx",
			"Road%da" % k, Vector3(x, 0.0, z0 - 1.0), 2.0, 0.0, 0)
		fit(st, RD_VIL + "07_Kit_Lane_And_Ground/road_2m.fbx", "Road%db" % k, Vector3(x, 0.0, z0 - 3.0), 2.0, 0.0, 0)
		fit(st, RD_VIL + "07_Kit_Lane_And_Ground/road_edge_grass_2m.fbx", "Verge%d" % k, Vector3(x, 0.0, z0 - 5.0), 2.0, 180.0, 0)
		fit(st, RD_VIL + "07_Kit_Lane_And_Ground/ground_grass_2m.fbx", "Field%d" % k, Vector3(x, 0.0, z0 - 7.0), 2.0, 0.0, 0)
		fit(st, RD_VIL + "07_Kit_Lane_And_Ground/guard_rail_2m.fbx", "Rail%d" % k, Vector3(x, 0.0, z0 - 5.4), 2.0, 0.0, 0)
	# the pavement on either side of the ramp mouth (the car park's own concrete)
	slab(s, "PavementW", Vector3(-33.0, -0.1, z0), Vector3(-18.2, 0.0, z0 + 2.0), hm["floor"])
	slab(s, "PavementE", Vector3(-13.8, -0.1, z0), Vector3(3.0, 0.0, z0 + 2.0), hm["floor"])
	slab(s, "StreetFrontW", Vector3(-33.0, 0, z0 + 2.0), Vector3(-18.2, 3.6, z0 + 2.2), hm["wall"])
	slab(s, "StreetFrontE", Vector3(-13.8, 0, z0 + 2.0), Vector3(3.0, 3.6, z0 + 2.2), hm["wall"])
	slab(s, "StreetFrontTop", Vector3(-18.2, HB + 0.2, z0 + 2.0), Vector3(-13.8, 3.6, z0 + 2.2), hm["wall"])
	# poles, a lamp still lit in the grey, the curve mirror, a drinks machine by the ramp
	standing(st, RD_VIL + "12_Shop_And_Street/utility_pole.fbx", "PoleW", Vector3(-19.2, 0, z0 - 5.9), 8.0, 0.0, 1)
	standing(st, RD_VIL + "12_Shop_And_Street/utility_pole_transformer.fbx", "PoleE", Vector3(-4.0, 0, z0 - 5.9), 8.0, 0.0, 1)
	standing(st, RD_VIL + "12_Shop_And_Street/street_lamp_pole.fbx", "Lamp", Vector3(-14.6, 0, z0 - 6.0), 4.5, 0.0, 1)
	var lamp := omni2(st, "LampLight", Vector3(-14.6, 4.0, z0 - 5.0), Color(0.9, 0.85, 0.7), 0.9, 7.0)
	lamp.omni_attenuation = 1.2
	standing(st, RD_VIL + "12_Shop_And_Street/road_mirror.fbx", "Mirror", Vector3(-19.6, 0, z0 + 0.5), 2.6, 160.0, 1)
	standing(st, RD_VIL + "12_Shop_And_Street/drinks_machine.fbx", "Machine", Vector3(-21.6, 0, z0 + 1.4), 1.8, 180.0, 1)
	# fields running back from the rail into the mist
	for r in 5:
		for k in 18:
			fit(st, RD_VIL + "07_Kit_Lane_And_Ground/" + ("rice_stubble_2m.fbx" if (k + r) % 3 == 0 else "ground_grass_2m.fbx"),
				"Field%d_%d" % [r, k], Vector3(-33.0 + k * 2.0, 0.0, z0 - 9.0 - r * 2.0), 2.0, 0.0, 0)
	# the sky: the kit's far-view dome (hills in the mist under a grey-violet dawn), round the ramp mouth,
	# unlit and out of the fog
	var dome := fit(st, RD_VIL + "17_Far_View/sky_evening_ridges.fbx", "SkyDome", Vector3(-16.0, -80.0, SHUTTER_Z), 220.0, 0.0, 0)
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_texture = tex(RD_VIL + "17_Far_View/sky_evening_ridges_0.png")
	sky.albedo_color = Color(1.0, 1.0, 1.05)
	sky.disable_fog = true
	sky.cull_mode = BaseMaterial3D.CULL_DISABLED
	var skym := mat2("m_b_dawn_sky", sky)
	for c: Node in dome.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_override = skym
		(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func rd_rust_shutter(sh: Node3D) -> void:
	var rust := StandardMaterial3D.new()
	rust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rust.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	rust.albedo_texture = tex(PH + "rusty_metal_02/rusty_metal_02_diffuse_1k.jpg")
	rust.albedo_color = Color(1.45, 1.3, 1.15)
	rust.uv1_triplanar = true
	rust.uv1_world_triplanar = true
	rust.uv1_scale = Vector3.ONE * (1.0 / 1.6)
	rust.render_priority = 1
	var rm := mat2("m_b_shutter_rust", rust)
	var made := {}
	for c: Node in sh.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not mi.visible:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src == null:
				continue
			var key := src.resource_name
			if not made.has(key):
				var m := src.duplicate() as Material
				m.next_pass = rm
				made[key] = mat2("m_b_shutter_%s" % key.to_snake_case().replace(" ", "_"), m)
			mi.set_surface_override_material(i, made[key])
