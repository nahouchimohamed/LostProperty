extends SceneTree
## Writes the LPDream resources (game/data/dreams/*.tres): one per lost thing that brings a dream.
## Run: tools\godot.cmd --headless --path . -s res://tools/build_dream_data.gd

const PH := "res://game/assets/polyhaven/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://game/data/dreams"))
	_save({"id": &"tape", "name_key": &"dream_tape_name", "tag_key": &"dream_tape_tag", "take_key": &"dream_tape_take",
		"intro_key": &"dream_tape_intro", "outro_key": &"dream_tape_outro", "model": load(PH + "vintage_video_camera/vintage_video_camera.gltf"),
		"model_size": 0.32, "model_yaw_deg": 200.0, "scene": "res://game/levels/dreams/hospital.tscn", "first_night": 1}, "dream_tape")
	_save({"id": &"radio", "name_key": &"dream_radio_name", "tag_key": &"dream_radio_tag", "take_key": &"dream_radio_take",
		"intro_key": &"dream_radio_intro", "outro_key": &"dream_radio_outro", "model": load(PH + "vintage_radio_transceiver/vintage_radio_transceiver.gltf"),
		"model_size": 0.3, "model_yaw_deg": 160.0, "scene": "res://game/levels/dreams/booth.tscn", "first_night": 1}, "dream_radio")
	quit()


func _save(cfg: Dictionary, nm: String) -> void:
	var d: Resource = (load("res://game/scripts/lp_dream.gd") as GDScript).new()
	for k: String in cfg:
		d.set(k, cfg[k])
	var path := "res://game/data/dreams/%s.tres" % nm
	print(path, " ", ResourceSaver.save(d, path))
