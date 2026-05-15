class_name JHCameraConsole
extends CanvasLayer
## Full-screen security-camera viewer. open() shows a list of camera feeds (each a SubViewport with
## a Camera3D); Left/Right (A/D, or a click) switch, Esc or right click closes. Only the feed on
## screen renders. Emits feed_shown(index) on each switch so the story can react to what is seen.

signal feed_shown(index: int)
signal closed
## The "act" key (F or Space) was pressed while a feed is on screen (a dream lights the camera's area).
signal acted(index: int)

@export var ui_font: Font
## Label keys shown in the corner for each feed ("CAM 1  入口").
@export var label_keys: Array[StringName] = []

var feeds: Array[SubViewport] = []
var index: int = 0
var _open: bool = false
var _view: TextureRect
var _label: Label
var _rec: Label
var _time: Label
var _hint: Label
var _noise: ColorRect
var _status: Label


func _ready() -> void:
	layer = 25
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	_view = TextureRect.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.modulate = Color(0.82, 0.92, 0.84)
	bg.add_child(_view)
	_noise = ColorRect.new()
	_noise.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type canvas_item;
uniform float strength = 0.12;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 px = floor(UV * vec2(480.0, 270.0));
	float n = h(px + floor(TIME * 24.0));
	float scan = 0.5 + 0.5 * sin(UV.y * 540.0);
	COLOR = vec4(vec3(n), strength * (0.6 + 0.4 * scan));
}
"""
	_noise.material = m
	bg.add_child(_noise)
	_label = _text(bg, Vector2(48, 36), 34)
	_rec = _text(bg, Vector2(48, 84), 28)
	_rec.text = "● REC"
	_rec.add_theme_color_override(&"font_color", Color(0.9, 0.15, 0.12))
	_time = _text(bg, Vector2(1500, 36), 34)
	_hint = _text(bg, Vector2(48, 990), 24)
	_status = _text(bg, Vector2(48, 130), 26)
	bg.gui_input.connect(_on_click)
	bg.visible = false
	set_meta(&"bg", bg)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _text(parent: Control, at: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = at
	l.add_theme_font_size_override(&"font_size", size)
	if ui_font != null:
		l.add_theme_font_override(&"font", ui_font)
	l.add_theme_color_override(&"font_color", Color(0.85, 0.95, 0.85))
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	l.add_theme_constant_override(&"outline_size", 6)
	parent.add_child(l)
	return l


func is_open() -> bool:
	return _open


func open(start_index: int = 0) -> void:
	if feeds.is_empty():
		return
	_open = true
	(get_meta(&"bg") as Control).visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hint.text = tr(&"cams_hint")
	show_feed(start_index)


func close() -> void:
	if not _open:
		return
	_open = false
	(get_meta(&"bg") as Control).visible = false
	for f: SubViewport in feeds:
		f.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func show_feed(i: int) -> void:
	index = posmod(i, feeds.size())
	for k in feeds.size():
		feeds[k].render_target_update_mode = SubViewport.UPDATE_ALWAYS if k == index else SubViewport.UPDATE_DISABLED
	_view.texture = feeds[index].get_texture()
	_label.text = tr(label_keys[index]) if index < label_keys.size() else "CAM %d" % (index + 1)
	feed_shown.emit(index)


## A line under REC (e.g. "LIGHT READY"), in `color`; empty hides it.
func set_status(text: String, color: Color = Color(0.85, 0.95, 0.85)) -> void:
	_status.text = text
	_status.add_theme_color_override(&"font_color", color)


## Replace the hint line at the bottom (open() sets the default one).
func set_hint(text: String) -> void:
	_hint.text = text


## How hard the static is (0.12 is the resting level).
func set_static(strength: float) -> void:
	(_noise.material as ShaderMaterial).set_shader_parameter(&"strength", strength)


## A burst of heavy static (a cut, a scare).
func burst(seconds: float = 0.4) -> void:
	var m := _noise.material as ShaderMaterial
	m.set_shader_parameter(&"strength", 0.95)
	await get_tree().create_timer(seconds, true).timeout
	m.set_shader_parameter(&"strength", 0.12)


func _process(_d: float) -> void:
	if not _open:
		return
	var clock: Variant = Story.get_flag(&"clock_min")
	_time.text = JHShiftClock.format(int(clock)) if clock != null else ""
	_rec.visible = fmod(Time.get_ticks_msec() * 0.001, 1.2) < 0.7


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed(&"pause") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_right"):
		get_viewport().set_input_as_handled()
		show_feed(index + 1)
	elif event.is_action_pressed(&"move_left") or event.is_action_pressed(&"ui_left"):
		get_viewport().set_input_as_handled()
		show_feed(index - 1)
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode in [KEY_F, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		acted.emit(index)


func _on_click(event: InputEvent) -> void:
	if _open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		show_feed(index + 1)
