extends "res://tools/build_dream_hospital.gd"
## Builds the dream "The radio" (game/levels/dreams/booth.tscn): the night guard Okabe's last shift in the
## booth of an underground car park, 02:00 to 05:00. Six cameras on two old monitors; a woman who is on a
## different camera every time he looks, coming closer; a floodlight on each camera that drives her back but
## needs time to cool; when she reaches the booth glass: lamp off, keep still. The radio talks to him all
## night. Room shell from sourced textures; props are sourced models (Poly Haven CC0, Sketchfab car pack,
## vinrax secretary as the woman).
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

var feeds_b: Array[SubViewport] = []
var floods: Array[Node3D] = []
var stages: Node3D


func _build() -> void:
	mat_dir = DIR_B
	data_dir = DATA_B
	for d: String in [DIR_B + "materials", DATA_B]:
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
	_bays_and_cars()
	_booth()
	_park_props()
	_park_lights()
	_cams()
	var woman := _woman()
	var behind := _behind_figure()
	_sounds_b()
	_systems_b(woman, behind)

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
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.55, 0.65, 0.66, 0.13)
	g.roughness = 0.08
	g.metallic = 0.4
	g.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	hm["glass"] = mat2("m_b_glass", g)
	mats["paper"] = flat2("m_b_paper", Color(0.82, 0.8, 0.72), 0.95)


# Plan (metres; x east, z south): car park x -20..20, z -30..10, ceiling 2.8. The booth x -2..2, z 3..7
# by the way out (south), its glass front looking north over the bays. Pillars on an 8 m grid. The ramp up
# at the north-west corner; the lift door in the west wall.
func _park_shell() -> void:
	var s := node3d(lvl, "Shell")
	slab(s, "Floor", Vector3(-20.2, -0.1, -36.0), Vector3(20.2, 0.0, 10.2), hm["floor"])
	slab(s, "Ceiling", Vector3(-20.2, HB, -36.0), Vector3(20.2, HB + 0.2, 10.2), hm["ceiling"], false)
	slab(s, "WallS", Vector3(-20.2, 0, 10.0), Vector3(20.2, HB, 10.2), hm["wall"])
	slab(s, "WallW", Vector3(-20.2, 0, -30.0), Vector3(-20.0, HB, 10.0), hm["wall"])
	slab(s, "WallE", Vector3(20.0, 0, -30.0), Vector3(20.2, HB, 10.0), hm["wall"])
	slab(s, "WallN1", Vector3(-20.2, 0, -30.2), Vector3(-18.0, HB, -30.0), hm["wall"])
	slab(s, "WallN2", Vector3(-14.0, 0, -30.2), Vector3(20.2, HB, -30.0), hm["wall"])
	# the ramp: a short dark way up, walled at the top (it is never reached)
	slab(s, "RampW", Vector3(-18.2, 0, -36.0), Vector3(-18.0, HB, -30.0), hm["wall"])
	slab(s, "RampE", Vector3(-14.0, 0, -36.0), Vector3(-13.8, HB, -30.0), hm["wall"])
	slab(s, "RampEnd", Vector3(-18.2, 0, -36.2), Vector3(-13.8, HB, -36.0), hm["wall"])
	# yellow band along the walls at knee height
	for w: Array in [["BandS", Vector3(-20, 0.55, 9.98), Vector3(20, 0.75, 10.0)], ["BandW", Vector3(-20.0, 0.55, -30), Vector3(-19.98, 0.75, 10)],
			["BandE", Vector3(19.98, 0.55, -30), Vector3(20.0, 0.75, 10)], ["BandN", Vector3(-14, 0.55, -30.0), Vector3(20, 0.75, -29.98)]]:
		slab(s, w[0], w[1], w[2], hm["trim"], false)
	# pillars, each with a yellow band and its grid name painted on
	for x: float in [-12.0, -4.0, 4.0, 12.0]:
		for z: float in [-22.0, -14.0, -6.0]:
			var nm := "Pillar_%d_%d" % [int(x), int(-z)]
			slab(s, nm, Vector3(x - 0.3, 0, z - 0.3), Vector3(x + 0.3, HB, z + 0.3), hm["pillar"])
			slab(s, nm + "Band", Vector3(x - 0.31, 0.9, z - 0.31), Vector3(x + 0.31, 1.25, z + 0.31), hm["trim"], false)
			var tag := "%s%d" % [["A", "B", "C", "D"][[-12.0, -4.0, 4.0, 12.0].find(x)], [-22.0, -14.0, -6.0].find(z) + 1]
			_paint(s, nm + "Name", tag, Vector3(x, 1.7, z + 0.305), 0.0, 90)
			_paint(s, nm + "NameN", tag, Vector3(x, 1.7, z - 0.305), 180.0, 90)
	_paint(s, "RampSign", "↑ EXIT  出口", Vector3(-16.0, 2.2, -29.98), 0.0, 70)
	_paint(s, "LiftSign", "LIFT  エレベーター", Vector3(-19.98, 2.25, -4.0), 90.0, 60)
	_paint(s, "LevelSign", "B2", Vector3(19.98, 1.7, -2.0), -90.0, 160)


## Paint on a wall or pillar (stencilled letters: a Label3D, not a prop).
func _paint(parent: Node3D, nm: String, text: String, at: Vector3, yaw: float, px: int) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	l.font_size = px
	l.pixel_size = 0.004
	l.modulate = Color(0.85, 0.85, 0.8, 0.85)
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.position = at
	l.rotation_degrees = Vector3(0, yaw, 0)
	add(parent, l, nm)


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
	_car(p, "CarN6", SFC + "generic_car_pack/scene.gltf", "Sedan Body", Vector3(2.3, 0, -27.4), 0.0)
	_car(p, "CarN9", SFC + "generic_car_pack/scene.gltf", "Wagon Body", Vector3(10.1, 0, -27.4), 180.0)
	_car(p, "CarE12", SFC + "generic_car_pack/scene.gltf", "Compact Body", Vector3(17.4, 0, -20.1), 90.0)
	# bay 14: empty, until a wheelchair is standing in it (the script shows it)
	standing(p, PH + "wheelchair_01/wheelchair_01.gltf", "Bay14Chair", Vector3(17.3, 0, -14.9), 0.95, -90.0, 1)
	_car(p, "CarE16", SFC + "generic_car_pack/scene.gltf", "SUV Body", Vector3(17.3, 0, -9.7), -90.0)


func _car(p: Node3D, nm: String, path: String, body: String, at: Vector3, yaw: float) -> void:
	var holder := node3d(p, nm, at, 0.0)
	var m := instance(holder, path, "Model", Vector3.ZERO, yaw, 1.0)
	if body != "":
		_only_pack_car(m, body)
	# stand the car's bottom centre on `at`
	var b := aabb_of(m)
	m.global_position += Vector3(at.x - b.get_center().x, -b.position.y, at.z - b.get_center().z)
	b = aabb_of(m)
	box_body(p, nm + "Col", b.get_center(), b.size, L_WALL)


## The booth: a low wall all round with glass above it, its own ceiling, the door at the back (locked till
## five). Inside: the desk under the front glass with two monitors, the lamp and the radio; a chair, the
## clock, a locker.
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
	var door := against(b, SF + "house_entrance_door/scene.gltf", "Door", Vector3(0, 0, z1), Vector3(0, 0, -1), 2.08, 1, "", false)
	var db := aabb_of(door)
	box_body(b, "DoorCol", db.get_center(), db.size + Vector3(0, 0, 0.05), L_WALL)
	var du := use_body(it_root, "DoorUse", db.get_center() + Vector3(0, 0, -0.1), Vector3(0.9, 1.9, 0.2))
	interact(du, "Door", {"prompt_key": &"prompt_booth_door", "emit_event": &"booth_door_try", "use_sound": load(CREEPY + "door key.wav")})
	# the desk along the front glass
	var desk := against(b, PH + "metal_office_desk/metal_office_desk.gltf", "Desk", Vector3(0, 0, z0), Vector3(0, 0, 1), 0.76, 1)
	var top := aabb_of(desk).end.y
	var tv1 := fit(b, PH + "television_02/television_02.gltf", "Monitor1", Vector3(-0.42, top, z0 + 0.32), 0.42, 8.0, -1)
	var tv2 := fit(b, PH + "television_02/television_02.gltf", "Monitor2", Vector3(0.42, top, z0 + 0.32), 0.42, -8.0, -1)
	var mb := aabb_of(tv1).merge(aabb_of(tv2))
	var mu := use_body(it_root, "MonitorsUse", mb.get_center(), mb.size + Vector3(0.05, 0.05, 0.05))
	interact(mu, "Watch", {"prompt_key": &"prompt_watch_cams", "emit_event": &"booth_cams"})
	# the screens glow
	omni2(b, "ScreenGlow", Vector3(0, top + 0.3, z0 + 0.7), Color(0.55, 0.75, 0.85), 0.25, 1.8)
	var lamp := fit(b, PH + "desk_lamp_arm_01/desk_lamp_arm_01.gltf", "Lamp", Vector3(-1.45, top, z0 + 0.4), 0.45, 150.0, 1)
	var lb := aabb_of(lamp)
	var ll := omni2(b, "LampLight", Vector3(-1.3, top + 0.42, z0 + 0.55), Color(1.0, 0.78, 0.5), 0.75, 3.6, true)
	var lu := use_body(it_root, "LampUse", lb.get_center(), lb.size + Vector3(0.1, 0.1, 0.1))
	interact(lu, "Lamp", {"prompt_key": &"prompt_booth_lamp", "emit_event": &"booth_lamp", "use_sound": sfx(KN + "interface_sounds/Audio/switch_003.ogg")})
	var radio := fit(b, PH + "vintage_radio_transceiver/vintage_radio_transceiver.gltf", "Radio", Vector3(1.4, top, z0 + 0.35), 0.3, 200.0, -1)
	var rb := aabb_of(radio)
	var ru := use_body(it_root, "RadioUse", rb.get_center(), rb.size + Vector3(0.1, 0.1, 0.1))
	interact(ru, "Radio", {"prompt_key": &"prompt_booth_radio", "emit_event": &"booth_radio_call"})
	fit(b, PH + "office_notepads/office_notepads.gltf", "Log", Vector3(0.95, top, z0 + 0.45), 0.25, 170.0)
	fit(b, PH + "vintage_flashlight/vintage_flashlight.gltf", "Torch", Vector3(-0.95, top, z0 + 0.55), 0.22, 70.0, -1, null, "", Vector3(0, 0, 90))
	standing(b, PH + "plastic_monobloc_chair_01/plastic_monobloc_chair_01.gltf", "Chair", Vector3(0.1, 0.04, z0 + 1.35), 0.8, 190.0, 1)
	var clock := fit(b, PH + "wall_clock/wall_clock.gltf", "Clock", Vector3(1.2, 1.8, z1 - 0.02), 0.3, 180.0, -1)
	clock.global_position.z = z1 - aabb_of(clock).size.z * 0.5 - 0.01
	against(b, SF + "metal_locker/scene.gltf", "Locker", Vector3(x1, 0.04, z1 - 0.45), Vector3(-1, 0, 0), 1.8, 1)
	standing(b, PH + "metal_trash_can/metal_trash_can.gltf", "Bin", Vector3(-1.6, 0.04, z1 - 0.4), 0.5, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	note(b, "Note_booth_rules", Vector3(-1.2, 1.55, z1 - 0.002), 180.0, Vector2(0.3, 0.38), &"booth_rules", 44, 1.5)
	_marker(markers, "Start", Vector3(0, 0.05, 5.4), 0.0)
	_marker(cps, "Start", Vector3(0, 0.05, 5.4), 0.0)
	_marker(markers, "Shot_Booth", Vector3(0, 0.05, 6.6), 0.0)
	_marker(markers, "Shot_Outside", Vector3(0, 0.05, -2.0), 180.0)
	level_cfg["lamp_light"] = ll


func _park_props() -> void:
	var p := node3d(props, "Clutter")
	standing(p, PH + "WetFloorSign_01/WetFloorSign_01.gltf", "WetSign", Vector3(-9.0, 0, -12.0), 0.6, 30.0, 1)
	standing(p, PH + "industrial_storage_cart/industrial_storage_cart.gltf", "Cart", Vector3(-18.6, 0, 1.5), 1.0, 90.0, 1)
	for i in 3:
		fit(p, PH + "cardboard_box_01/cardboard_box_01.gltf", "Box%d" % i, Vector3(-18.9, 0, 3.4 + i * 0.55), 0.45, 20.0 * i)
	standing(p, PH + "metal_trash_can/metal_trash_can.gltf", "BinLift", Vector3(-19.4, 0, -6.2), 0.65, 0.0, 1, "metal_trash_can|metal_trash_can_handle_left|metal_trash_can_handle_right")
	against(p, SF + "house_entrance_door/scene.gltf", "LiftDoor", Vector3(-20.0, 0, -4.0), Vector3(1, 0, 0), 2.1, 1, "", false)
	standing(p, PH + "flood_lights/flood_lights.gltf", "WorkLights", Vector3(14.0, 0, 6.5), 1.6, -140.0, 1)


func _park_lights() -> void:
	var l := node3d(lvl, "Lights")
	var spots := [Vector3(-8, 0, -24), Vector3(0, 0, -24), Vector3(8, 0, -24), Vector3(-8, 0, -16), Vector3(0, 0, -16), Vector3(8, 0, -16),
		Vector3(16, 0, -16), Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-16, 0, -4), Vector3(0, 0, -2), Vector3(8, 0, 2)]
	var dead := [1, 5, 7]  # tubes long gone
	var flick := [3, 9]
	for i in spots.size():
		var at: Vector3 = spots[i]
		var tube := fit(l, PH + "mounted_fluorescent_lights/mounted_fluorescent_lights.gltf", "Tube%d" % i, Vector3(at.x, HB - 0.12, at.z), 1.2, 0.0, -1)
		tube.position.y = HB - aabb_of(tube).size.y - 0.01
		if i in dead:
			continue
		var o := omni2(l, "TubeLight%d" % i, Vector3(at.x, HB - 0.3, at.z), Color(0.78, 0.9, 0.82), 0.85, 8.0, i in [0, 4, 10])
		if i in flick:
			scripted(o, "res://addons/jhorror_core/visuals/flicker_light.gd", {"base_energy": 0.85, "gap_min": 3.0, "gap_max": 9.0})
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


func _woman() -> Node3D:
	var ppl := node3d(lvl, "People")
	var w := node3d(ppl, "Woman", Vector3(-15.8, 0, -28.6), 0.0)
	vx_figure(w, "secretary_psx/scene.gltf", 1.68, Color(0.9, 0.92, 0.95), PALE_POSE, 1, false)
	return w


## Someone standing in the booth behind him: only the booth camera sees them (render layer 20).
func _behind_figure() -> Node3D:
	var f := node3d(lvl.get_node("People"), "Behind", Vector3(1.3, 0.04, 5.9), 200.0)
	vx_figure(f, "scientist_psx/scene.gltf", 1.95, Color(0.78, 0.78, 0.74), ARMS_DOWN, 1 << (L_CAM_ONLY - 1), false)
	return f


func _sounds_b() -> void:
	var s := node3d(lvl, "Sounds")
	var amb := AudioStreamPlayer.new()
	amb.stream = load("res://game/assets/itch/threshold/AMB/AMB_01.wav")
	amb.volume_db = -15.0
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


func _systems_b(woman: Node3D, behind: Node3D) -> void:
	var start := markers.get_node("Start") as Node3D
	var player := instance(lvl, "res://addons/jhorror_core/player/fp_player.tscn", "Player", start.position, 0.0)
	player.rotation = start.rotation
	lvl.set_editable_instance(player, true)
	player_cfg = {"phone_light_flag": &"booth_no_phone"}
	var st := res_new("res://addons/jhorror_core/audio/footstep_set.gd")
	var arr: Array[AudioStream] = []
	for i in 5:
		arr.append(sfx(KN + "impact_sounds/Audio/footstep_concrete_00%d.ogg" % i))
	st.set("surfaces", {&"concrete": arr})
	st.set("default_surface", &"concrete")
	st.set("volume_db", -12.0)
	player_steps = save_res(st, DATA_B + "footsteps.tres")
	var rs := sfx(KN + "interface_sounds/Audio/error_002.ogg")
	var radio := func(id: String, key: String, delay: float = 0.3, dur: float = 4.5) -> Resource:
		return beat2(id, {"trigger_event": StringName(id), "lines": [_line(2, key, "speaker_base", false, delay, rs, dur)]})
	var beats: Array = [
		radio.call("booth_r_start", "booth_radio_start", 2.5),
		beat2("booth_r_start2", {"trigger_event": &"booth_r_start2", "lines": [_line(0, "booth_line_start", "", false, 0.2, null, 3.5)]}),
		radio.call("booth_r_light", "booth_radio_light"),
		radio.call("booth_r_bay14", "booth_radio_bay14"),
		radio.call("booth_r_bay14b", "booth_radio_bay14b"),
		radio.call("booth_r_behind", "booth_radio_behind", 0.6),
		radio.call("booth_r_0400", "booth_radio_0400"),
		radio.call("booth_r_wrong", "booth_radio_wrong", 0.3, 5.0),
		radio.call("booth_r_end", "booth_radio_end", 0.5, 5.0),
	]
	add(lvl, scripted(Node.new(), "res://addons/jhorror_core/story/story_director.gd", {"beats": beats}), "StoryDirector")
	var ui_font: Font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	var hud := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/hud.gd", {"ui_font": ui_font, "jp_font": ui_font,
		"hand_font": load("res://game/assets/googlefonts/caveat/Caveat-wght.ttf"), "hint_search_root": NodePath("../Interactables")}), "HUD")
	var menus := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/menus.gd", {"ui_font": ui_font, "title_font": load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"),
		"title_key": &"dream_radio_title", "gallery_scene": "res://game/levels/gallery/asset_gallery.tscn"}), "Menus")
	var keys: Array[StringName] = [&"booth_cam_0", &"booth_cam_1", &"booth_cam_2", &"booth_cam_3", &"booth_cam_4", &"booth_cam_5"]
	var cams := add(lvl, scripted(CanvasLayer.new(), "res://addons/jhorror_core/ui/camera_console.gd", {"ui_font": ui_font, "label_keys": keys}), "CameraConsole")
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
	level_cfg["catch_sounds"] = [load(CREEPY + "scary impact.wav"), load("res://game/assets/itch/threshold/HIT/HIT_06.wav"),
		load("res://game/assets/itch/threshold/STING/STING_08.wav")] as Array[AudioStream]
	level_cfg["console_path"] = lvl.get_path_to(cams)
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
	level_cfg["lamp_light"] = lvl.get_path_to(level_cfg["lamp_light"])
	level_cfg["wheelchair_path"] = lvl.get_path_to(lvl.get_node("Props/Cars/Bay14Chair"))
	level_cfg["radio_sound"] = rs
	level_cfg["static_sound"] = load(PSX_AMB + "AMBIENCE WHITE NOISE.wav")
	level_cfg["flood_sound"] = sfx(KN + "impact_sounds/Audio/impactMetal_heavy_001.ogg")
	level_cfg["shriek"] = load("res://game/assets/itch/threshold/STING/STING_08.wav")
	level_cfg["knock_sound"] = load(CREEPY + "knock door.wav")
	level_cfg["whisper"] = load("res://game/assets/itch/threshold/VOC/VOC_03.wav")
	level_cfg["sting"] = load("res://game/assets/itch/threshold/STING/STING_03.wav")
