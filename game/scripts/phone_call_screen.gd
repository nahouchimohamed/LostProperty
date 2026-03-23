class_name LPPhoneCallScreen
extends SubViewport
## The screen of Haru's phone during a call, drawn as ordinary UI into a texture that sits on the
## phone's glass: status bar, caller picture and name, and answer / decline buttons while it rings;
## a running call timer and an end button once answered. All text comes from strings.csv.

@export var font: Font
@export var caller_key: StringName = &"phone_caller_kuroda"
@export var caller_sub_key: StringName = &"phone_caller_sub"
@export var caller_initial: String = "黒"
## Shown in the status bar (the in-game time when the call comes).
@export var clock_text: String = "21:52"

var _state: Label
var _answer: Panel
var _answer_label: Label
var _decline: Panel
var _decline_label: Label
var _ringing: bool = true
var _call_start: int = 0


func _init() -> void:
	size = Vector2i(360, 720)
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	gui_disable_input = true


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	# background: deep blue fading to black
	var grad := Gradient.new()
	grad.set_color(0, Color(0.1, 0.13, 0.24))
	grad.set_color(1, Color(0.02, 0.02, 0.04))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	var bg := TextureRect.new()
	bg.texture = gt
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(bg)
	# status bar
	_text(root, clock_text, Vector2(22, 12), Vector2(140, 36), 26, Color(0.92, 0.94, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	_text(root, "4G   63%", Vector2(160, 12), Vector2(180, 36), 24, Color(0.92, 0.94, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	# caller
	_state = _text(root, "", Vector2(0, 96), Vector2(360, 46), 34, Color(0.7, 0.76, 0.88))
	var avatar := _circle(root, Vector2(105, 170), 150, Color(0.32, 0.38, 0.52))
	_text(avatar, caller_initial, Vector2.ZERO, Vector2(150, 150), 70, Color(0.95, 0.96, 1.0))
	_text(root, tr(caller_key), Vector2(0, 334), Vector2(360, 72), 60, Color(1, 1, 1))
	_text(root, tr(caller_sub_key), Vector2(0, 408), Vector2(360, 42), 30, Color(0.62, 0.67, 0.78))
	# buttons
	_decline = _circle(root, Vector2(48, 548), 104, Color(0.86, 0.22, 0.2))
	_decline_label = _text(root, tr(&"phone_ui_decline"), Vector2(10, 656), Vector2(180, 42), 31, Color(0.85, 0.87, 0.92))
	_answer = _circle(root, Vector2(208, 548), 104, Color(0.2, 0.74, 0.36))
	_answer_label = _text(root, tr(&"phone_ui_answer"), Vector2(170, 656), Vector2(180, 42), 31, Color(0.85, 0.87, 0.92))
	set_ringing(_ringing)


func set_ringing(on: bool) -> void:
	_ringing = on
	_outgoing = false
	if _state == null:
		return
	_answer.visible = on
	_answer_label.visible = on
	_decline.position.x = 48.0 if on else 128.0
	_decline_label.position.x = 20.0 if on else 100.0
	_decline_label.text = tr(&"phone_ui_decline") if on else tr(&"phone_ui_end")
	if on:
		_state.text = tr(&"phone_ui_incoming")
	else:
		_call_start = Time.get_ticks_msec()
		_update_timer()


var _outgoing: bool = false


## Haru is the one calling: "Calling..." and only the end button, until the call is picked up.
func set_outgoing(on: bool) -> void:
	_outgoing = on
	_ringing = false
	if _state == null:
		return
	_answer.visible = false
	_answer_label.visible = false
	_decline.position.x = 128.0
	_decline_label.position.x = 100.0
	_decline_label.text = tr(&"phone_ui_end")
	_state.text = tr(&"phone_ui_calling")


func _process(_delta: float) -> void:
	if _state == null:
		return
	if _outgoing:
		return
	if _ringing:
		# the answer button breathes while it rings
		var k := 1.0 + 0.07 * sin(Time.get_ticks_msec() * 0.008)
		_answer.pivot_offset = _answer.size * 0.5
		_answer.scale = Vector2(k, k)
	else:
		_update_timer()


func _update_timer() -> void:
	var s := (Time.get_ticks_msec() - _call_start) / 1000
	_state.text = "%s  %02d:%02d" % [tr(&"phone_ui_in_call"), s / 60, s % 60]


func status_text() -> String:
	return _state.text if _state != null else ""


func _text(parent: Control, t: String, pos: Vector2, sz: Vector2, px: int, c: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = t
	l.position = pos
	l.size = sz
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", c)
	parent.add_child(l)
	return l


func _circle(parent: Control, pos: Vector2, d: float, c: Color) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = Vector2(d, d)
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(d * 0.5))
	sb.anti_aliasing = true
	p.add_theme_stylebox_override(&"panel", sb)
	parent.add_child(p)
	return p
