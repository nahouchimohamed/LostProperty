class_name JHLoreReader
extends CanvasLayer
## Notes and recordings found in a level. Anything that emits the event "lore:<id>" (an interactable's
## emit_event) opens entry <id>: a note shows as a sheet of paper; a recording plays its sound (static, a
## voice) while its lines appear one by one, like a tape. E, Esc or right click closes. The game pauses
## while reading. Each entry read sets the flag "lore_<id>"; the corner shows how many of the level's
## entries have been found.

signal opened(id: StringName)
signal closed(id: StringName)

## id -> {"title": key, "body": key, "recording": bool, "sound": AudioStream (optional)}
@export var entries: Dictionary = {}
@export var ui_font: Font
## Handwriting for notes (optional; ui_font otherwise).
@export var hand_font: Font
@export var page_sound: AudioStream
@export var static_sound: AudioStream
## Text key for the counter, with %d of %d ("Notes found: %d / %d").
@export var counter_key: StringName = &"lore_counter"

var _open: StringName = &""
var _root: Control
var _paper: PanelContainer
var _title: Label
var _body: Label
var _count: Label
var _hint: Label
var _player: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _reveal: float = 0.0
var _full: String = ""
var _is_tape: bool = false


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	_paper = PanelContainer.new()
	_paper.set_anchors_preset(Control.PRESET_CENTER)
	_paper.custom_minimum_size = Vector2(860, 760)
	_paper.position = Vector2(-430, -380)
	_root.add_child(_paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 22)
	_paper.add_child(box)
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_title)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_body)
	_count = Label.new()
	_count.position = Vector2(48, 40)
	_root.add_child(_count)
	_hint = Label.new()
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.position = Vector2(-300, -70)
	_hint.custom_minimum_size = Vector2(600, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_hint)
	for l: Label in [_count, _hint]:
		l.add_theme_font_size_override(&"font_size", 24)
		l.add_theme_color_override(&"font_color", Color(0.8, 0.8, 0.76))
		if ui_font != null:
			l.add_theme_font_override(&"font", ui_font)
	_player = AudioStreamPlayer.new()
	_player.bus = &"SFX"
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_player)
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"SFX"
	_voice.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_voice)
	EventBus.event.connect(_on_event)


func is_open() -> bool:
	return _open != &""


func found_count() -> int:
	var n := 0
	for id: Variant in entries:
		if Story.has(StringName("lore_%s" % str(id))):
			n += 1
	return n


func _on_event(id: StringName, _d: Dictionary) -> void:
	var s := String(id)
	if s.begins_with("lore:"):
		open(StringName(s.trim_prefix("lore:")))


func open(id: StringName) -> void:
	var e: Dictionary = entries.get(id, entries.get(String(id), {}))
	if e.is_empty() or is_open():
		return
	_open = id
	Story.set_flag(StringName("lore_%s" % id), true)
	_is_tape = bool(e.get("recording", false))
	_style(_is_tape)
	_title.text = tr(StringName(str(e.get("title", ""))))
	_full = tr(StringName(str(e.get("body", ""))))
	_reveal = 0.0 if _is_tape else float(_full.length())
	_body.text = "" if _is_tape else _full
	_count.text = tr(counter_key) % [found_count(), entries.size()] if entries.size() > 1 else ""
	_hint.text = tr(&"lore_close_hint")
	_root.visible = true
	if _is_tape:
		if static_sound != null:
			_player.stream = static_sound
			_player.volume_db = -20.0
			_player.play()
		var v: Variant = e.get("sound")
		if v is AudioStream:
			_voice.stream = v
			_voice.volume_db = -4.0
			_voice.play()
	elif page_sound != null:
		_player.stream = page_sound
		_player.volume_db = -6.0
		_player.play()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	opened.emit(id)


func close() -> void:
	if not is_open():
		return
	var id := _open
	_open = &""
	_root.visible = false
	_player.stop()
	_voice.stop()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit(id)


func _style(tape: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 64
	sb.content_margin_right = 64
	sb.content_margin_top = 56
	sb.content_margin_bottom = 56
	var font: Font = ui_font if tape or hand_font == null else hand_font
	if tape:
		sb.bg_color = Color(0.05, 0.06, 0.06, 0.96)
		sb.border_color = Color(0.5, 0.15, 0.12)
		sb.set_border_width_all(2)
		_title.add_theme_color_override(&"font_color", Color(0.9, 0.25, 0.2))
		_body.add_theme_color_override(&"font_color", Color(0.82, 0.88, 0.82))
	else:
		sb.bg_color = Color(0.86, 0.83, 0.74)
		sb.shadow_color = Color(0, 0, 0, 0.5)
		sb.shadow_size = 18
		_title.add_theme_color_override(&"font_color", Color(0.12, 0.12, 0.2))
		_body.add_theme_color_override(&"font_color", Color(0.14, 0.14, 0.24))
	_paper.add_theme_stylebox_override(&"panel", sb)
	for l: Label in [_title, _body]:
		if font != null:
			l.add_theme_font_override(&"font", font)
	_title.add_theme_font_size_override(&"font_size", 40 if not tape else 30)
	_body.add_theme_font_size_override(&"font_size", (34 if hand_font != null else 28) if not tape else 27)


func _process(delta: float) -> void:
	if not is_open() or not _is_tape:
		return
	if _reveal < _full.length():
		_reveal += delta * 28.0
		_body.text = _full.substr(0, int(_reveal))
		if int(_reveal) >= _full.length() and _player.playing:
			var tw := create_tween()
			tw.tween_property(_player, "volume_db", -40.0, 1.5)


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var close_it: bool = event.is_action_pressed(&"pause") or event.is_action_pressed(&"interact") \
		or (event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT)
	var skip: bool = event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if close_it:
		get_viewport().set_input_as_handled()
		if _is_tape and _reveal < _full.length():
			_reveal = _full.length()
			_body.text = _full
		else:
			close()
	elif skip:
		get_viewport().set_input_as_handled()
		_reveal = _full.length()
		_body.text = _full
