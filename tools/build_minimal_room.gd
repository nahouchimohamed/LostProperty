extends SceneTree
## Builds examples/minimal_room: one room, one chore, one line of dialogue, one scare.
## Uses only addons/jhorror_core (no game assets): proves the core works on its own.
## Run:  tools\godot.cmd --headless --path . -s res://tools/build_minimal_room.gd

const DIR := "res://examples/minimal_room/"
const CORE := "res://addons/jhorror_core/"
const W := 4.0   # room width (x)
const D := 5.0   # room depth (z)
const H := 2.5   # ceiling height

var room: Node3D


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + "data"))
	room = Node3D.new()
	room.name = "MinimalRoom"
	_environment()
	_shell()
	var light := _light()
	_switch(light)
	_scare_corner()
	_systems()
	var ps := PackedScene.new()
	ps.pack(room)
	var err := ResourceSaver.save(ps, DIR + "minimal_room.tscn")
	print("saved minimal_room.tscn err=%d" % err)
	room.free()
	# reopen to prove it saved with every node
	var back := (load(DIR + "minimal_room.tscn") as PackedScene).instantiate()
	print("reopened: %d nodes" % back.find_children("*", "", true, false).size())
	back.free()
	quit(0)


func add(parent: Node, n: Node, nm: String) -> Node:
	n.name = nm
	parent.add_child(n)
	n.owner = room
	for c: Node in n.find_children("*", "", true, false):
		if c.owner == null:
			c.owner = room
	return n


func scripted(n: Node, path: String) -> Node:
	n.set_script(load(path))
	return n


func save_res(r: Resource, nm: String) -> Resource:
	var path := DIR + "data/" + nm + ".tres"
	ResourceSaver.save(r, path)
	return load(path)


func mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.015)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.27, 0.32)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add(room, we, "WorldEnvironment")


## Plain room shell: floor, ceiling, four walls with collision (the one thing allowed in code).
func _shell() -> void:
	var shell := add(room, Node3D.new(), "Shell") as Node3D
	var wall := mat(Color(0.55, 0.55, 0.52))
	var floor_m := mat(Color(0.3, 0.26, 0.22))
	var t := 0.1
	_box(shell, "Floor", Vector3(W / 2, -t / 2, D / 2), Vector3(W, t, D), floor_m)
	_box(shell, "Ceiling", Vector3(W / 2, H + t / 2, D / 2), Vector3(W, t, D), wall)
	_box(shell, "WallNorth", Vector3(W / 2, H / 2, -t / 2), Vector3(W, H, t), wall)
	_box(shell, "WallSouth", Vector3(W / 2, H / 2, D + t / 2), Vector3(W, H, t), wall)
	_box(shell, "WallWest", Vector3(-t / 2, H / 2, D / 2), Vector3(t, H, D), wall)
	_box(shell, "WallEast", Vector3(W + t / 2, H / 2, D / 2), Vector3(t, H, D), wall)
	# a door frame on the south wall (trim): where the light switch is
	_box(shell, "DoorTrim", Vector3(0.9, 1.0, D - 0.02), Vector3(0.9, 2.0, 0.04), mat(Color(0.35, 0.3, 0.25)), false)


func _box(parent: Node, nm: String, center: Vector3, size: Vector3, m: Material, solid: bool = true) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = center
	add(parent, mi, nm)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 3
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
		add(mi, body, "Body")


func _light() -> Node3D:
	var sl := scripted(Node3D.new(), CORE + "visuals/switch_light.gd") as Node3D
	sl.position = Vector3(W / 2, H - 0.2, D / 2)
	add(room, sl, "CeilingLight")
	var omni := OmniLight3D.new()
	omni.light_energy = 1.6
	omni.omni_range = 7.0
	omni.light_color = Color(0.92, 1.0, 0.92)
	omni.shadow_enabled = true
	add(sl, omni, "Omni")
	sl.get(&"lights").append(NodePath("Omni"))
	sl.set(&"unsteady", 0.15)
	# turns on with the chore flag
	var r := scripted(Node.new(), CORE + "story/flag_reactor.gd")
	r.set(&"when_flags", PackedStringArray(["mr_light_on"]))
	r.set(&"call_method", &"set_on")
	add(sl, r, "OnWhenSwitched")
	# flickers when the scare fires
	var f := scripted(Node.new(), CORE + "story/flag_reactor.gd")
	f.set(&"on_event", &"mr_flicker")
	f.set(&"call_method", &"flicker")
	add(sl, f, "FlickerOnScare")
	return sl


## The chore: hold E on the light switch by the door.
func _switch(_light: Node3D) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.position = Vector3(1.55, 1.25, D - 0.06)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.14, 0.18, 0.08)
	cs.shape = sh
	body.add_child(cs)
	add(room, body, "Switch")
	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.08, 0.12, 0.015)
	plate.mesh = pm
	plate.material_override = mat(Color(0.85, 0.84, 0.8))
	plate.position = Vector3(0, 0, 0.04)
	add(body, plate, "Plate")
	var it := scripted(Node.new(), CORE + "interaction/interactable.gd")
	it.set(&"prompt_key", &"mr_prompt_switch")
	it.set(&"mode", 1)  # HOLD
	it.set(&"hold_time", 1.0)
	it.set(&"set_flags", PackedStringArray(["mr_light_on"]))
	it.set(&"forbid_flags", PackedStringArray(["mr_light_on"]))
	add(body, it, "Use")


## The scare: once the light is on, walking into the far corner makes the light flicker
## and Haru-like inner voice reacts. Fired once by the scare director.
func _scare_corner() -> void:
	var z := scripted(Area3D.new(), CORE + "story/zone_trigger.gd") as Area3D
	z.collision_layer = 8
	z.collision_mask = 1 | 2
	z.position = Vector3(W - 0.8, 1.0, 0.8)
	z.set(&"zone_id", &"corner")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.6, 2.0, 1.6)
	cs.shape = sh
	z.add_child(cs)
	add(room, z, "CornerZone")
	var m := Marker3D.new()
	m.position = Vector3(W - 0.3, 1.2, 0.3)
	add(room, m, "Spot_Corner")


func _systems() -> void:
	# player
	var player := (load(CORE + "player/fp_player.tscn") as PackedScene).instantiate() as Node3D
	player.position = Vector3(1.2, 0.0, D - 0.9)
	player.rotation_degrees.y = 0.0
	room.add_child(player)
	player.owner = room
	player.name = "Player"

	# the chore as data
	var task: Resource = load(CORE + "tasks/task.gd").new()
	task.id = &"mr_light"
	task.title_key = &"mr_task_light"
	task.done_flags = PackedStringArray(["mr_light_on"])
	task.hint_targets = PackedStringArray(["Switch"])
	task = save_res(task, "task_light")
	var tl: Resource = load(CORE + "tasks/task_list.gd").new()
	tl.get(&"tasks").append(task)
	tl.all_done_flag = &"mr_all_done"
	tl = save_res(tl, "task_list")
	var tracker := scripted(Node.new(), CORE + "tasks/task_tracker.gd")
	tracker.set(&"task_list", tl)
	add(room, tracker, "TaskTracker")

	# one line of dialogue, at the start
	var line: Resource = load(CORE + "dialogue/dialogue_line.gd").new()
	line.style = 0  # THOUGHT
	line.text_key = &"mr_line_start"
	line.delay_before = 1.0
	line = save_res(line, "line_start")
	var beat: Resource = load(CORE + "story/story_beat.gd").new()
	beat.id = &"mr_start"
	beat.get(&"lines").append(line)
	beat = save_res(beat, "beat_start")
	var director := scripted(Node.new(), CORE + "story/story_director.gd")
	director.get(&"beats").append(beat)
	add(room, director, "StoryDirector")

	# one scare
	var sline: Resource = load(CORE + "dialogue/dialogue_line.gd").new()
	sline.style = 0  # THOUGHT
	sline.text_key = &"mr_line_scare"
	sline.delay_before = 0.8
	sline = save_res(sline, "line_scare")
	var scare: Resource = load(CORE + "scares/scare.gd").new()
	scare.id = &"corner_flicker"
	scare.require_flags = PackedStringArray(["mr_light_on"])
	scare.trigger_event = &"zone_enter:corner"
	scare.emit_event = &"mr_flicker"
	scare.at_marker = &"Spot_Corner"
	scare.get(&"lines").append(sline)
	scare = save_res(scare, "scare_corner")
	var sd := scripted(Node.new(), CORE + "scares/scare_director.gd")
	sd.get(&"scares").append(scare)
	sd.set(&"min_quiet_seconds", 0.0)
	add(room, sd, "ScareDirector")

	# HUD and menus from the core
	var hud := scripted(CanvasLayer.new(), CORE + "ui/hud.gd")
	add(room, hud, "HUD")
	hud.set(&"hint_search_root", NodePath(".."))
	var menus := scripted(CanvasLayer.new(), CORE + "ui/menus.gd")
	add(room, menus, "Menus")
	menus.set(&"title_key", &"mr_title")
	menus.set(&"credits_file", "")
