extends SceneTree
## Builds the character viewer stage (game/levels/characters/characters.tscn): a dark round room, a worn
## concrete floor (Poly Haven, CC0), a key light, a rim light and a camera. The people and monsters are
## loaded by game/scripts/lp_character_viewer.gd from its ROSTER.
## Run: tools\godot.cmd --headless --path . -s res://tools/build_characters.gd

const OUT := "res://game/levels/characters/characters.tscn"
const OUT_PLACES := "res://game/levels/characters/places.tscn"
const TX := "res://game/assets/polyhaven/concrete_floor_worn_001/concrete_floor_worn_001_"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://game/levels/characters"))
	var root := Node3D.new()
	root.name = "Characters"
	root.set_script(load("res://game/scripts/lp_character_viewer.gd"))
	var env := WorldEnvironment.new()
	env.name = "Env"
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.015, 0.015, 0.02)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.32, 0.33, 0.36)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.03, 0.03, 0.035)
	e.fog_density = 0.06
	env.environment = e
	_add(root, env)
	var floor := MeshInstance3D.new()
	floor.name = "Floor"
	var pm := PlaneMesh.new()
	pm.size = Vector2(14, 14)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = load(TX + "diffuse_1k.jpg")
	fm.normal_enabled = true
	fm.normal_texture = load(TX + "nor_gl_1k.jpg")
	fm.roughness_texture = load(TX + "rough_1k.jpg")
	fm.albedo_color = Color(0.55, 0.55, 0.57)
	fm.uv1_scale = Vector3(4, 4, 4)
	floor.material_override = fm
	_add(root, floor)
	var stage := Node3D.new()
	stage.name = "Stage"
	_add(root, stage)
	var key := SpotLight3D.new()
	key.name = "KeyLight"
	key.light_color = Color(1.0, 0.93, 0.82)
	key.light_energy = 6.0
	key.spot_range = 9.0
	key.spot_angle = 32.0
	key.shadow_enabled = true
	_add(root, key)
	key.transform = Transform3D(Basis.IDENTITY, Vector3(1.6, 4.2, 2.6)).looking_at(Vector3(0, 0.9, 0), Vector3.UP)
	var rim := SpotLight3D.new()
	rim.name = "RimLight"
	rim.light_color = Color(0.6, 0.7, 1.0)
	rim.light_energy = 4.0
	rim.spot_range = 9.0
	rim.spot_angle = 30.0
	_add(root, rim)
	rim.transform = Transform3D(Basis.IDENTITY, Vector3(-1.8, 3.0, -2.8)).looking_at(Vector3(0, 1.0, 0), Vector3.UP)
	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.fov = 45.0
	cam.current = true
	_add(root, cam)
	cam.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.35, 4.6)).looking_at(Vector3(0, 0.95, 0), Vector3.UP)
	root.set(&"stage_path", NodePath("Stage"))
	root.set(&"camera_path", NodePath("Camera"))
	var ps := PackedScene.new()
	var err := ps.pack(root)
	err = ResourceSaver.save(ps, OUT) if err == OK else err
	print("saved ", OUT, " err=", err)
	# the same stage opening on the places (title > Places)
	root.set(&"start_in_places", true)
	var ps2 := PackedScene.new()
	err = ps2.pack(root)
	err = ResourceSaver.save(ps2, OUT_PLACES) if err == OK else err
	print("saved ", OUT_PLACES, " err=", err)
	root.free()
	quit()


func _add(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = parent if parent.owner == null else parent.owner
