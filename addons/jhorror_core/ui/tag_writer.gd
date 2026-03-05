class_name JHTagWriter
extends CanvasLayer
## A paper tag the player writes on (a lost-property tag, a name label). ask() shows it and waits for
## the text: Enter or the button confirms. All labels are translation keys.
##   var name := await tag_writer.ask(&"tag_title", &"tag_field_finder", &"item_umbrella")

signal submitted(text: String)

@export var ui_font: Font
@export var hand_font: Font
## Paper colour and ink colour.
@export var paper_color: Color = Color(0.93, 0.89, 0.78)
@export var ink_color: Color = Color(0.12, 0.14, 0.32)

var _panel: Control
var _title: Label
var _item: Label
var _field: Label
var _edit: LineEdit
var _ok: Button
var _open: bool = false


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel = dim
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var paper := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = paper_color
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 48
	sb.content_margin_right = 48
	sb.content_margin_top = 36
	sb.content_margin_bottom = 36
	sb.shadow_size = 12
	sb.shadow_color = Color(0, 0, 0, 0.5)
	paper.add_theme_stylebox_override(&"panel", sb)
	paper.custom_minimum_size = Vector2(620, 0)
	paper.rotation_degrees = -1.2
	center.add_child(paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 16)
	paper.add_child(v)
	_title = _label(v, 40, ui_font)
	_item = _label(v, 28, ui_font)
	var line := ColorRect.new()
	line.color = ink_color * Color(1, 1, 1, 0.35)
	line.custom_minimum_size = Vector2(0, 2)
	v.add_child(line)
	_field = _label(v, 26, ui_font)
	_edit = LineEdit.new()
	_edit.custom_minimum_size = Vector2(0, 64)
	_edit.max_length = 32
	_edit.add_theme_font_size_override(&"font_size", 38)
	if hand_font != null:
		_edit.add_theme_font_override(&"font", hand_font)
	_edit.add_theme_color_override(&"font_color", ink_color)
	var eb := StyleBoxFlat.new()
	eb.bg_color = paper_color.darkened(0.06)
	eb.border_width_bottom = 2
	eb.border_color = ink_color * Color(1, 1, 1, 0.5)
	eb.content_margin_left = 12
	_edit.add_theme_stylebox_override(&"normal", eb)
	_edit.add_theme_stylebox_override(&"focus", eb)
	_edit.text_submitted.connect(func(_t: String) -> void: _confirm())
	v.add_child(_edit)
	_ok = Button.new()
	_ok.custom_minimum_size = Vector2(0, 52)
	if ui_font != null:
		_ok.add_theme_font_override(&"font", ui_font)
	_ok.add_theme_font_size_override(&"font_size", 26)
	_ok.pressed.connect(_confirm)
	v.add_child(_ok)
	dim.visible = false


func _label(parent: Control, size: int, font: Font) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", ink_color)
	parent.add_child(l)
	return l


func is_open() -> bool:
	return _open


## Show the tag and wait for what the player writes (trimmed; may be empty).
func ask(title_key: StringName, field_key: StringName, item_key: StringName = &"") -> String:
	_title.text = tr(title_key)
	_item.text = tr(item_key) if item_key != &"" else ""
	_item.visible = item_key != &""
	_field.text = tr(field_key)
	_ok.text = tr(&"tag_confirm")
	_edit.text = ""
	_open = true
	_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_edit.grab_focus.call_deferred()
	var text: String = await submitted
	return text


func _confirm() -> void:
	if not _open:
		return
	_open = false
	_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	submitted.emit(_edit.text.strip_edges())


## True if `text` names one of `answers` (case, spaces and dots ignored; any word order).
static func matches(text: String, answers: PackedStringArray) -> bool:
	var t := _norm(text)
	if t == "":
		return false
	for a: String in answers:
		if t == _norm(a):
			return true
	return false


static func _norm(s: String) -> String:
	var out := s.to_lower()
	for ch: String in [" ", "　", ".", "-", "・", "様", "さん", "ちゃん"]:
		out = out.replace(ch, "")
	for suffix: String in ["chan", "san"]:
		if out.length() > suffix.length() + 2 and out.ends_with(suffix):
			out = out.left(out.length() - suffix.length())
	return out
