class_name LPDayCard
extends CanvasLayer
## Black screen with the day between two nights ("46日目 / Day 46"), then the next scene.

var next_scene: String = ""
var text: String = ""
var seconds: float = 3.5


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text = text
	l.add_theme_font_override(&"font", load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"))
	l.add_theme_font_size_override(&"font_size", 54)
	l.add_theme_constant_override(&"line_spacing", 20)
	l.add_theme_color_override(&"font_color", Color(0.85, 0.83, 0.78))
	l.modulate.a = 0.0
	add_child(l)
	_run(l)


func _run(l: Label) -> void:
	get_tree().paused = false
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 1.5)
	t.tween_interval(seconds)
	t.tween_property(l, "modulate:a", 0.0, 1.2)
	await t.finished
	if next_scene != "":
		get_tree().change_scene_to_file(next_scene)
		await get_tree().scene_changed
	queue_free()
