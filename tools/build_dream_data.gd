extends SceneTree
## Writes the LPDream resources (game/data/dreams/*.tres): one per lost thing that brings a dream.
## Run: tools\godot.cmd --headless --path . -s res://tools/build_dream_data.gd

const PH := "res://game/assets/polyhaven/"
const SF := "res://game/assets/sketchfab/"
const PROPS := "res://game/levels/props/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://game/data/dreams"))
	_build_badge()
	_build_omamori()
	_save({"id": &"tape", "name_key": &"dream_tape_name", "tag_key": &"dream_tape_tag", "take_key": &"dream_tape_take",
		"intro_key": &"dream_tape_intro", "outro_key": &"dream_tape_outro", "model": load("res://game/assets/itch/codyanka_pills_bottle/pills_bottle.glb"),
		"model_size": 0.11, "model_yaw_deg": 200.0, "scene": "res://game/levels/dreams/hospital.tscn", "first_night": 1}, "dream_tape")
	_save({"id": &"radio", "name_key": &"dream_radio_name", "tag_key": &"dream_radio_tag", "take_key": &"dream_radio_take",
		"intro_key": &"dream_radio_intro", "outro_key": &"dream_radio_outro", "model": load(PROPS + "guard_badge.tscn"),
		"model_size": 0.12, "model_yaw_deg": 165.0, "scene": "res://game/levels/dreams/booth.tscn", "first_night": 1}, "dream_radio")
	_save({"id": &"watch", "name_key": &"dream_watch_name", "tag_key": &"dream_watch_tag", "take_key": &"dream_watch_take",
		"intro_key": &"dream_watch_intro", "outro_key": &"dream_watch_outro", "model": load("res://game/assets/sketchfab/ko_omote_mask/scene.gltf"),
		"model_size": 0.21, "model_yaw_deg": 180.0, "scene": "res://game/levels/dreams/watch.tscn", "first_night": 1}, "dream_watch")
	_save({"id": &"cassette", "name_key": &"dream_cassette_name", "tag_key": &"dream_cassette_tag", "take_key": &"dream_cassette_take",
		"intro_key": &"dream_cassette_intro", "outro_key": &"dream_cassette_outro", "model": load(SF + "leather_pencil_case/scene.gltf"),
		"model_size": 0.2, "model_yaw_deg": 15.0, "scene": "res://game/levels/dreams/cassette.tscn", "first_night": 2}, "dream_cassette")
	_save({"id": &"binoculars", "name_key": &"dream_binoculars_name", "tag_key": &"dream_binoculars_tag", "take_key": &"dream_binoculars_take",
		"intro_key": &"dream_binoculars_intro", "outro_key": &"dream_binoculars_outro", "model": load(PROPS + "omamori_flat.tscn"),
		"model_size": 0.14, "model_yaw_deg": 200.0, "scene": "res://game/levels/dreams/binoculars.tscn", "first_night": 2}, "dream_binoculars")
	quit()


func _save(cfg: Dictionary, nm: String) -> void:
	var d: Resource = (load("res://game/scripts/lp_dream.gd") as GDScript).new()
	for k: String in cfg:
		d.set(k, cfg[k])
	var path := "res://game/data/dreams/%s.tres" % nm
	print(path, " ", ResourceSaver.save(d, path))


## Okabe's staff ID: the Simple Keycard slid into the ID Card Holder (both sourced; the holder is in mm), lying
## face up so it reads on a desk. Root unrotated: the dream's model_yaw_deg turns it about Y.
func _build_badge() -> void:
	var root := Node3D.new()
	root.name = "GuardBadge"
	var flat := Node3D.new()
	flat.name = "FaceUp"
	flat.rotation_degrees.x = -90.0
	_add(root, root, flat)
	var holder := (load(SF + "id_card_holder/scene.gltf") as PackedScene).instantiate() as Node3D
	holder.name = "Holder"
	holder.scale = Vector3.ONE * 0.001
	_add(root, flat, holder)
	var card := (load(SF + "simple_keycard/scene.gltf") as PackedScene).instantiate() as Node3D
	card.name = "Card"
	# the card is ~24.9 x 39.5 units; the holder's window ~52 mm wide, centred 41 mm right, 3 mm down, 25 mm back
	card.scale = Vector3.ONE * 0.00201
	card.position = Vector3(0.0412, -0.003, -0.025)
	_add(root, flat, card)
	_pack(root, PROPS + "guard_badge.tscn")


## The boy's omamori laid on its back (its front, with 御守, faces up), the cord trailing beside it.
func _build_omamori() -> void:
	var root := Node3D.new()
	root.name = "Omamori"
	var charm := (load(SF + "omamori/scene.gltf") as PackedScene).instantiate() as Node3D
	charm.name = "Charm"
	charm.rotation_degrees.x = -90.0
	charm.scale = Vector3.ONE * 0.0001
	_add(root, root, charm)
	_pack(root, PROPS + "omamori_flat.tscn")


func _add(owner_node: Node, parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = owner_node


func _pack(root: Node, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PROPS))
	var ps := PackedScene.new()
	ps.pack(root)
	print(path, " ", ResourceSaver.save(ps, path))
	root.free()
