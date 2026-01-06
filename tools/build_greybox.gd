extends SceneTree
## Generates the grey-box apartment shell and the player scene as editable .tscn files.
## Run:  tools\godot.cmd --headless --path . -s res://tools/build_greybox.gd
##
## Coordinates (metres): x = west->east, z = front door->balcony, y = up. Floor of the rooms is y = 0.
## Interior is 2.7 m wide. Front block (genkan, kitchen corridor, unit bath, laundry alcove) z 0..3.0,
## main room z 3.1..6.7 (2.7 x 3.6 = about six tatami), balcony z 6.85..7.75.
## Only the room shell is modelled here. Furniture are grey PLACEHOLDER_* blocks until real assets arrive.

const H := 2.4            # ceiling height
const PLAYER_PATH := "res://addons/jhorror_core/player/fp_player.tscn"
const SCENE_PATH := "res://game/levels/apartment/apartment.tscn"
const MAT_DIR := "res://game/levels/apartment/materials/"

var apt: Node3D
var mats: Dictionary = {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAT_DIR))
	_build_player()
	_build_apartment()
	_verify()
	quit(0)


# ---------------------------------------------------------------- player

func _build_player() -> void:
	var p := CharacterBody3D.new()
	p.name = "Player"
	p.set_script(load("res://addons/jhorror_core/player/fp_player.gd"))
	p.floor_max_angle = deg_to_rad(46.0)
	p.floor_snap_length = 0.25
	var col := CollisionShape3D.new()
	col.name = "Collision"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.22
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	p.add_child(col)
	var head := Node3D.new()
	head.name = "Head"
	head.position.y = 1.5
	p.add_child(head)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 70.0
	cam.near = 0.03
	cam.current = true
	head.add_child(cam)
	_save(p, PLAYER_PATH)


# ---------------------------------------------------------------- apartment

func _build_apartment() -> void:
	apt = Node3D.new()
	apt.name = "Apartment"
	_make_materials()

	var shell := _group(apt, "Shell")
	var floors := _group(shell, "Floors")
	var walls := _group(shell, "Walls")
	var ramps := _group(shell, "StepRamps")
	var props := _group(apt, "Placeholders")
	var lights := _group(apt, "Lights")
	var markers := _group(apt, "Markers")

	# --- floors (top surface heights)
	_box(floors, "Floor_Genkan", Vector3(0, -0.25, 0), Vector3(1.5, -0.15, 0.9), "genkan")
	_box(floors, "Floor_Corridor", Vector3(0, -0.1, 0.9), Vector3(1.5, 0.0, 3.0), "kitchen_floor")
	_box(floors, "Floor_Bath", Vector3(1.5, 0.0, 0.0), Vector3(2.7, 0.1, 1.6), "bath")
	_box(floors, "Floor_Alcove", Vector3(1.5, -0.1, 1.6), Vector3(2.7, 0.0, 3.0), "kitchen_floor")
	_box(floors, "Floor_Doorway", Vector3(0, -0.1, 3.0), Vector3(2.7, 0.0, 3.1), "room_floor")
	_box(floors, "Floor_MainRoom", Vector3(0, -0.1, 3.1), Vector3(2.7, 0.0, 6.85), "room_floor")
	_box(floors, "Floor_Balcony", Vector3(-0.15, -0.3, 6.85), Vector3(2.85, -0.1, 7.85), "concrete")
	_box(floors, "Ceiling", Vector3(-0.15, H, -0.15), Vector3(2.85, H + 0.1, 6.85), "ceiling")
	_box(floors, "Ceiling_Balcony", Vector3(-0.25, 2.45, 6.85), Vector3(2.95, 2.6, 7.85), "concrete")

	# --- exterior walls
	_box(walls, "Wall_West", Vector3(-0.15, -0.3, -0.15), Vector3(0.0, H, 6.85), "wall")
	_box(walls, "Wall_East", Vector3(2.7, -0.3, -0.15), Vector3(2.85, H, 6.85), "wall")
	# front wall with the steel door opening x 0.15..1.0
	_box(walls, "Wall_Front_A", Vector3(-0.15, -0.3, -0.15), Vector3(0.15, H, 0.0), "wall")
	_box(walls, "Wall_Front_B", Vector3(1.0, -0.3, -0.15), Vector3(2.85, H, 0.0), "wall")
	_box(walls, "Wall_Front_Header", Vector3(0.15, 1.85, -0.15), Vector3(1.0, H, 0.0), "wall")
	# balcony wall with sliding glass door opening x 0.1..1.7
	_box(walls, "Wall_Balcony_A", Vector3(-0.15, -0.1, 6.7), Vector3(0.1, H, 6.85), "wall")
	_box(walls, "Wall_Balcony_B", Vector3(1.7, -0.1, 6.7), Vector3(2.85, H, 6.85), "wall")
	_box(walls, "Wall_Balcony_Header", Vector3(0.1, 1.95, 6.7), Vector3(1.7, H, 6.85), "wall")

	# --- interior: corridor / bathroom / alcove partition at x 1.5..1.6
	_box(walls, "Wall_Bath_Genkan", Vector3(1.5, -0.25, 0.0), Vector3(1.6, H, 0.95), "wall")
	_box(walls, "Wall_Bath_DoorHeader", Vector3(1.5, 1.9, 0.95), Vector3(1.6, H, 1.6), "wall")
	_box(walls, "Wall_Bath_Alcove", Vector3(1.5, -0.1, 1.6), Vector3(1.6, H, 2.0), "wall")
	_box(walls, "Wall_Alcove_Header", Vector3(1.5, 2.0, 2.0), Vector3(1.6, H, 2.9), "wall")
	_box(walls, "Wall_Alcove_End", Vector3(1.5, -0.1, 2.9), Vector3(1.6, H, 3.0), "wall")
	_box(walls, "Wall_BathBack", Vector3(1.6, -0.1, 1.6), Vector3(2.7, H, 1.7), "bath")
	# --- kitchen / main room partition z 3.0..3.1, door x 0.3..1.1
	_box(walls, "Wall_Partition_A", Vector3(0.0, -0.1, 3.0), Vector3(0.3, H, 3.1), "wall")
	_box(walls, "Wall_Partition_Header", Vector3(0.3, 2.0, 3.0), Vector3(1.1, H, 3.1), "wall")
	_box(walls, "Wall_Partition_B", Vector3(1.1, -0.1, 3.0), Vector3(2.7, H, 3.1), "wall")
	# --- closet in the north-east corner of the main room (x 1.6..2.7, z 3.1..3.85)
	_box(walls, "Closet_Side", Vector3(1.5, 0.0, 3.1), Vector3(1.6, H, 3.9), "wall")
	_box(walls, "Closet_Header", Vector3(1.6, 2.0, 3.85), Vector3(2.7, H, 3.9), "wall")
	_box(walls, "Closet_Shelf", Vector3(1.6, 0.95, 3.1), Vector3(2.7, 1.0, 3.85), "trim")
	# --- balcony parapet and side partitions
	_box(walls, "Balcony_Parapet", Vector3(-0.25, -0.3, 7.75), Vector3(2.95, 1.1, 7.9), "concrete")
	_box(walls, "Balcony_Side_W", Vector3(-0.3, -0.3, 6.85), Vector3(-0.15, 2.45, 7.75), "concrete")
	_box(walls, "Balcony_Side_E", Vector3(2.85, -0.3, 6.85), Vector3(3.0, 2.45, 7.75), "concrete")
	_blocker(walls, "Balcony_Blocker", Vector3(-0.25, 1.1, 7.75), Vector3(2.95, 2.45, 7.9))
	# --- skirting trim in the main room
	_box(walls, "Skirting_W", Vector3(0.0, 0.0, 3.1), Vector3(0.012, 0.06, 6.7), "trim", false)
	_box(walls, "Skirting_E", Vector3(2.688, 0.0, 3.9), Vector3(2.7, 0.06, 6.7), "trim", false)

	# --- invisible step ramps so the player walks over the small level changes
	_ramp_z(ramps, "Ramp_Genkan", 0.0, 1.5, 0.62, 0.9, -0.15, 0.0)
	_ramp_x(ramps, "Ramp_Bath", 0.95, 1.6, 1.28, 1.5, 0.0, 0.1)
	_ramp_z(ramps, "Ramp_Balcony", 0.1, 1.7, 7.15, 6.85, -0.1, 0.0)

	# --- grey placeholders (replaced by real assets after checkpoint A)
	_box(props, "PLACEHOLDER_FrontDoor", Vector3(0.15, -0.15, -0.06), Vector3(1.0, 1.85, -0.02), "placeholder")
	_box(props, "PLACEHOLDER_ShoeCabinet", Vector3(1.15, -0.15, 0.05), Vector3(1.5, 0.75, 0.85), "placeholder")
	_box(props, "PLACEHOLDER_KitchenCounter", Vector3(0.0, 0.0, 1.0), Vector3(0.55, 0.85, 2.2), "placeholder")
	_box(props, "PLACEHOLDER_Fridge", Vector3(0.0, 0.0, 2.3), Vector3(0.55, 1.1, 2.85), "placeholder")
	_box(props, "PLACEHOLDER_WashingMachine", Vector3(2.05, 0.0, 2.35), Vector3(2.65, 0.9, 2.95), "placeholder")
	_box(props, "PLACEHOLDER_Bathtub", Vector3(1.6, 0.1, 0.0), Vector3(2.7, 0.65, 0.7), "placeholder")
	_box(props, "PLACEHOLDER_BathSink", Vector3(2.3, 0.7, 0.75), Vector3(2.7, 0.85, 1.1), "placeholder")
	_box(props, "PLACEHOLDER_Toilet", Vector3(2.15, 0.1, 1.12), Vector3(2.7, 0.5, 1.55), "placeholder")
	_box(props, "PLACEHOLDER_ClosetDoor_L", Vector3(1.6, 0.0, 3.86), Vector3(2.17, 2.0, 3.88), "placeholder")
	_box(props, "PLACEHOLDER_ClosetDoor_R", Vector3(2.13, 0.0, 3.88), Vector3(2.7, 2.0, 3.9), "placeholder")
	_box(props, "PLACEHOLDER_Bed", Vector3(1.75, 0.0, 4.6), Vector3(2.7, 0.42, 6.65), "placeholder")
	_box(props, "PLACEHOLDER_LowTable", Vector3(0.55, 0.0, 4.75), Vector3(1.3, 0.36, 5.3), "placeholder")
	_box(props, "PLACEHOLDER_TVRack", Vector3(0.0, 0.0, 4.4), Vector3(0.38, 0.75, 5.4), "placeholder")
	_box(props, "PLACEHOLDER_Shelf", Vector3(0.0, 0.0, 5.9), Vector3(0.3, 0.9, 6.65), "placeholder")

	# --- grey-room lighting (neutral, for judging proportions; the night mood comes later)
	_omni(lights, "Light_MainRoom", Vector3(1.35, 2.3, 4.9), Color(1.0, 0.97, 0.92), 1.4, 5.0)
	_omni(lights, "Light_Kitchen", Vector3(0.8, 2.3, 1.9), Color(1.0, 0.97, 0.92), 0.9, 3.5)
	_omni(lights, "Light_Bath", Vector3(2.15, 2.1, 0.8), Color(1.0, 0.97, 0.92), 0.8, 2.5)
	_omni(lights, "Light_Genkan", Vector3(0.6, 2.2, 0.45), Color(1.0, 0.97, 0.92), 0.5, 2.5)
	_omni(lights, "Light_Street", Vector3(1.0, 1.5, 11.0), Color(1.0, 0.62, 0.3), 3.0, 14.0)
	var env := WorldEnvironment.new()
	env.name = "WorldEnvironment"
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.035, 0.05)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.57, 0.62)
	e.ambient_light_energy = 0.25
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	env.environment = e
	lights.add_child(env)
	# dark ground plane two floors below, so the balcony view is not a void
	_box(apt, "Street_Ground", Vector3(-20, -5.6, -10), Vector3(25, -5.5, 40), "concrete", false)

	# --- markers: spawns and fixed screenshot viewpoints (yaw 0 = facing the front door)
	_marker(markers, "Spawn_Start", Vector3(1.0, 0.0, 4.2), 180.0)
	_marker(markers, "Spawn_Bed", Vector3(1.45, 0.0, 6.0), 0.0)
	_marker(markers, "View_MainRoom", Vector3(0.35, 0.0, 3.4), -162.0)
	_marker(markers, "View_FromBalcony", Vector3(1.0, 0.0, 6.6), 10.0)
	_marker(markers, "View_Kitchen", Vector3(1.0, 0.0, 2.85), 10.0)
	_marker(markers, "View_FromGenkan", Vector3(0.7, -0.15, 0.4), 180.0)
	_marker(markers, "View_Bathroom", Vector3(1.2, 0.0, 1.35), -105.0)
	_marker(markers, "View_Balcony", Vector3(0.4, -0.1, 7.3), -100.0)

	var player := (load(PLAYER_PATH) as PackedScene).instantiate()
	player.name = "Player"
	apt.add_child(player)
	(player as Node3D).transform = (markers.get_node("Spawn_Start") as Node3D).transform
	player.owner = apt

	_save(apt, SCENE_PATH)


# ---------------------------------------------------------------- helpers

func _make_materials() -> void:
	var defs := {
		"wall": Color(0.80, 0.79, 0.76),
		"ceiling": Color(0.86, 0.86, 0.84),
		"room_floor": Color(0.52, 0.42, 0.32),
		"kitchen_floor": Color(0.62, 0.60, 0.55),
		"genkan": Color(0.38, 0.38, 0.38),
		"bath": Color(0.88, 0.88, 0.86),
		"concrete": Color(0.45, 0.45, 0.44),
		"trim": Color(0.55, 0.47, 0.38),
		"placeholder": Color(0.5, 0.5, 0.5),
	}
	for key: String in defs:
		var path: String = MAT_DIR + "m_%s.tres" % key
		var m: StandardMaterial3D
		if ResourceLoader.exists(path):
			m = load(path)   # keep any texture already assigned in the editor
		else:
			m = StandardMaterial3D.new()
			m.albedo_color = defs[key]
			m.roughness = 0.85
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			ResourceSaver.save(m, path)
			m = load(path)
		mats[key] = m


func _group(parent: Node, n: String) -> Node3D:
	var g := Node3D.new()
	g.name = n
	parent.add_child(g)
	return g


func _box(parent: Node, n: String, a: Vector3, b: Vector3, mat: String, collide: bool = true) -> void:
	var size := (b - a).abs()
	var center := (a + b) * 0.5
	var body: Node3D
	if collide:
		body = StaticBody3D.new()
		var col := CollisionShape3D.new()
		col.name = "Collision"
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
	else:
		body = Node3D.new()
	body.name = n
	body.position = center
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mats[mat]
	body.add_child(mi)
	parent.add_child(body)


func _blocker(parent: Node, n: String, a: Vector3, b: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = n
	body.position = (a + b) * 0.5
	var col := CollisionShape3D.new()
	col.name = "Collision"
	var shape := BoxShape3D.new()
	shape.size = (b - a).abs()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


## Wedge rising along z: from (z_lo, y_lo) to (z_hi, y_hi), spanning x0..x1.
func _ramp_z(parent: Node, n: String, x0: float, x1: float, z_lo: float, z_hi: float, y_lo: float, y_hi: float) -> void:
	var pts := PackedVector3Array([
		Vector3(x0, y_lo, z_lo), Vector3(x1, y_lo, z_lo),
		Vector3(x0, y_lo, z_hi), Vector3(x1, y_lo, z_hi),
		Vector3(x0, y_hi, z_hi), Vector3(x1, y_hi, z_hi)])
	_wedge(parent, n, pts)


func _ramp_x(parent: Node, n: String, z0: float, z1: float, x_lo: float, x_hi: float, y_lo: float, y_hi: float) -> void:
	var pts := PackedVector3Array([
		Vector3(x_lo, y_lo, z0), Vector3(x_lo, y_lo, z1),
		Vector3(x_hi, y_lo, z0), Vector3(x_hi, y_lo, z1),
		Vector3(x_hi, y_hi, z0), Vector3(x_hi, y_hi, z1)])
	_wedge(parent, n, pts)


func _wedge(parent: Node, n: String, pts: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	body.name = n
	var col := CollisionShape3D.new()
	col.name = "Collision"
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


func _omni(parent: Node, n: String, pos: Vector3, color: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.name = n
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = true
	parent.add_child(l)


func _marker(parent: Node, n: String, pos: Vector3, yaw_deg: float) -> void:
	var m := Marker3D.new()
	m.name = n
	m.position = pos
	m.rotation.y = deg_to_rad(yaw_deg)
	parent.add_child(m)


func _set_owner_recursive(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		if c.owner == null:
			c.owner = owner_node
		if c.scene_file_path.is_empty():
			_set_owner_recursive(c, owner_node)


func _save(node: Node, path: String) -> void:
	_set_owner_recursive(node, node)
	var ps := PackedScene.new()
	var err := ps.pack(node)
	assert(err == OK)
	err = ResourceSaver.save(ps, path)
	if err != OK:
		push_error("Save failed %s: %s" % [path, error_string(err)])
	else:
		print("Saved ", path)
	node.free()


func _verify() -> void:
	for path: String in [PLAYER_PATH, SCENE_PATH]:
		var inst := (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
		var count := _count(inst)
		print("Verified %s: %d nodes after reload" % [path, count])
		inst.free()


func _count(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count(ch)
	return c
