class_name LPBoothRadio
extends CanvasLayer
## The guard's two-way radio in "The radio", held up close: a dial from 40.0 to 50.0 MHz. A / D (held) or the
## mouse wheel turn it; static fades as a station comes in and the signal bars fill; a station locked for a
## moment emits `tuned(id)` once (the dream decides what plays). F or Space on a station emits `acted(id)`
## (calling Base). Esc or right click puts it down. The dream lists the stations (id -> MHz) and their labels.

signal tuned(id: StringName)
signal acted(id: StringName)
signal closed

@export var ui_font: Font
@export var static_sound: AudioStream
@export var click_sound: AudioStream
## Station id -> frequency in MHz.
@export var stations: Dictionary = {}
## Station id -> label key shown once it is locked ("" = show the unknown label).
@export var labels: Dictionary = {}
@export var min_mhz: float = 40.0
@export var max_mhz: float = 50.0
## How close (MHz) counts as locked, and how far away a station starts to come through the static.
@export var lock_width: float = 0.12
@export var reach: float = 0.7

var mhz: float = 46.5
var _open: bool = false
var _locked: StringName = &""
var _lock_time: float = 0.0
var _sent: StringName = &""
var _root: Control
var _freq: Label
var _name: Label
var _hint: Label
var _bar: ColorRect
var _needle: ColorRect
var _signal: Array[ColorRect] = []
var _static: AudioStreamPlayer
var _click: AudioStreamPlayer
var _last_tenth: int = -1


func _ready() -> void:
	layer = 26
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	# the set's face: a dark panel low in the middle of the screen
	var face := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.075, 0.07, 0.96)
	sb.border_color = Color(0.32, 0.3, 0.26)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(10)
	face.add_theme_stylebox_override(&"panel", sb)
	face.anchor_left = 0.5
	face.anchor_right = 0.5
	face.anchor_top = 1.0
	face.anchor_bottom = 1.0
	face.offset_left = -520
	face.offset_right = 520
	face.offset_top = -420
	face.offset_bottom = -110
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(face)
	var title := _label(face, Vector2(36, 22), 24, Color(0.62, 0.6, 0.52))
	title.text = tr(&"radio_tuner_title")
	_freq = _label(face, Vector2(36, 56), 64, Color(1.0, 0.62, 0.22))
	_name = _label(face, Vector2(520, 76), 34, Color(0.85, 0.82, 0.7))
	# the dial: a strip with a tick every MHz and the needle
	_bar = ColorRect.new()
	_bar.color = Color(0.16, 0.15, 0.12)
	_bar.position = Vector2(36, 170)
	_bar.size = Vector2(968, 44)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(_bar)
	var steps := int(round((max_mhz - min_mhz) * 2.0))
	for i in steps + 1:
		var t := ColorRect.new()
		var major := i % 2 == 0
		t.color = Color(0.7, 0.66, 0.55) if major else Color(0.45, 0.42, 0.36)
		t.size = Vector2(2, 22 if major else 12)
		t.position = Vector2(i * _bar.size.x / steps - 1.0, 0)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar.add_child(t)
		if major:
			var n := _label(_bar, Vector2(i * _bar.size.x / steps - 14.0, 22), 16, Color(0.6, 0.57, 0.48))
			n.text = str(int(min_mhz) + i / 2)
	_needle = ColorRect.new()
	_needle.color = Color(1.0, 0.3, 0.15)
	_needle.size = Vector2(4, 44)
	_needle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_needle)
	var sig := _label(face, Vector2(36, 228), 18, Color(0.6, 0.57, 0.48))
	sig.text = tr(&"radio_tuner_signal")
	for i in 8:
		var r := ColorRect.new()
		r.size = Vector2(22, 10 + i * 3)
		r.position = Vector2(130 + i * 28, 250 - (10 + i * 3))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(r)
		_signal.append(r)
	_hint = _label(face, Vector2(36, 264), 18, Color(0.7, 0.7, 0.64))
	_hint.text = tr(&"radio_tuner_hint")
	_static = AudioStreamPlayer.new()
	_static.stream = static_sound
	_static.bus = &"SFX"
	_static.volume_db = -60.0
	_static.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_static)
	_click = AudioStreamPlayer.new()
	_click.stream = click_sound
	_click.bus = &"SFX"
	_click.volume_db = -14.0
	add_child(_click)


func _label(parent: Control, at: Vector2, size: int, col: Color) -> Label:
	var l := Label.new()
	l.position = at
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", col)
	if ui_font != null:
		l.add_theme_font_override(&"font", ui_font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func is_open() -> bool:
	return _open


func open() -> void:
	if _open:
		return
	_open = true
	_root.visible = true
	_hint.text = tr(&"radio_tuner_hint")
	_sent = &""
	_lock_time = 0.0
	_static.volume_db = -60.0
	_static.play()
	_refresh(true)


func close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	_static.stop()
	closed.emit()


## The station the dial is on (locked), or "".
func locked() -> StringName:
	return _locked


## 0..1: how strongly the nearest station comes through.
func strength() -> float:
	var best := 0.0
	for id: Variant in stations:
		var d := absf(mhz - float(stations[id]))
		best = maxf(best, clampf(1.0 - (d - lock_width) / reach, 0.0, 1.0))
	return best


## Turn the dial to `f` (MHz) straight away (a dream event can do it).
func set_mhz(f: float) -> void:
	mhz = clampf(f, min_mhz, max_mhz)
	_refresh(true)


func _process(delta: float) -> void:
	if not _open:
		return
	var dir := 0.0
	if Input.is_action_pressed(&"move_right") or Input.is_action_pressed(&"ui_right"):
		dir += 1.0
	if Input.is_action_pressed(&"move_left") or Input.is_action_pressed(&"ui_left"):
		dir -= 1.0
	if dir != 0.0:
		mhz = clampf(mhz + dir * delta * 0.9, min_mhz, max_mhz)
		_refresh(false)
	if _locked != &"":
		_lock_time += delta
		if _lock_time > 0.6 and _sent != _locked:
			_sent = _locked
			tuned.emit(_locked)
	else:
		_lock_time = 0.0
		_sent = &""


func _refresh(snap: bool) -> void:
	var tenth := int(round(mhz * 10.0))
	if tenth != _last_tenth and not snap and _click.stream != null:
		_click.play()
	_last_tenth = tenth
	_freq.text = tr(&"radio_tuner_mhz") % (tenth / 10.0)
	_needle.position.x = (mhz - min_mhz) / (max_mhz - min_mhz) * _bar.size.x - 2.0
	var near: StringName = &""
	for id: Variant in stations:
		if absf(mhz - float(stations[id])) <= lock_width:
			near = StringName(str(id))
	if near != _locked:
		_locked = near
		_lock_time = 0.0
	var k := strength()
	_static.volume_db = lerpf(-12.0, -40.0, k)
	for i in _signal.size():
		_signal[i].color = Color(0.95, 0.62, 0.2) if k * _signal.size() > i + 0.2 else Color(0.22, 0.2, 0.17)
	if _locked != &"":
		var key := str(labels.get(_locked, labels.get(String(_locked), "")))
		_name.text = tr(StringName(key)) if key != "" else tr(&"radio_st_unknown")
	else:
		_name.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed(&"pause") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		get_viewport().set_input_as_handled()
		mhz = clampf(mhz + (0.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.1), min_mhz, max_mhz)
		mhz = roundf(mhz * 10.0) / 10.0
		_refresh(false)
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode in [KEY_F, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		acted.emit(_locked)
	elif event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		close()
