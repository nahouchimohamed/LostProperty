class_name JHDebugOverlay
extends CanvasLayer
## Developer keys: F3 shows FPS and story state, F2 opens the asset gallery, F4 cycles the retro
## preset, F5 quick-saves, F9 quick-loads. Only active in debug builds unless always_on is set.

@export_file("*.tscn") var gallery_scene: String = ""
@export var always_on: bool = false

var _label: Label


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.position = Vector2(16, 16)
	_label.add_theme_font_size_override(&"font_size", 16)
	_label.add_theme_color_override(&"font_shadow_color", Color.BLACK)
	_label.visible = false
	add_child(_label)


func _enabled() -> bool:
	return always_on or OS.is_debug_build()


func _process(_d: float) -> void:
	if not _label.visible:
		return
	var flags: Dictionary = Story.to_dict()["flags"]
	var keys := flags.keys()
	keys.sort()
	var lines := PackedStringArray()
	for k: String in keys:
		if not k.begins_with("seen_item") and not k.begins_with("in_zone"):
			lines.append("%s = %s" % [k, flags[k]])
	_label.text = "FPS %d   draw calls %d\n%s" % [Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"\n".join(lines)]


func _unhandled_input(event: InputEvent) -> void:
	if not _enabled() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_F3:
			_label.visible = not _label.visible
		KEY_F2:
			if gallery_scene != "":
				get_tree().paused = false
				get_tree().change_scene_to_file(gallery_scene)
		KEY_F4:
			Settings.set_value(&"retro_preset", (int(Settings.get_value(&"retro_preset")) + 1) % 3)
		KEY_F5:
			SaveSystem.save_game()
		KEY_F9:
			SaveSystem.load_game()
