class_name JHLoreReader
extends CanvasLayer
## Notes and recordings found in a level. Anything that emits the event "lore:<id>" (an interactable's
## emit_event) opens entry <id>. The game pauses and the thing itself is shown in the middle, in 3D
## (JHLoreInspect): a note is its sheet of paper, written in the note's own language and hand (Japanese
## by default, `note_locale`), which the player can turn, zoom and flip over to read the back; a recording
## is the cassette player / radio it plays on, with its sound. On the right, a panel gives the text in the
## player's language: the note's translation (scrolls with the wheel, arrow keys or dragging), or the
## recording's transcript, typed out line by line as it plays. E, Esc or right click closes.
## Each entry read sets the flag "lore_<id>"; the corner shows how many of the level's entries are found.
## How each entry looks comes from `style_set` (JHLoreStyleSet); without one, plain paper and no model.

signal opened(id: StringName)
signal closed(id: StringName)

## id -> {"title": key, "body": key, "recording": bool, "sound": AudioStream (optional)}
@export var entries: Dictionary = {}
@export var ui_font: Font
## Handwriting for notes with no font in their style (optional; ui_font otherwise).
@export var hand_font: Font
@export var page_sound: AudioStream
@export var static_sound: AudioStream
## Text key for the counter, with %d of %d ("Notes found: %d / %d").
@export var counter_key: StringName = &"lore_counter"
## Papers, hands, stains, backs and recording models (optional).
@export var style_set: JHLoreStyleSet
## The language the notes are written in (what is on the paper), whatever the game language is.
@export var note_locale: String = "ja"

## Words in a bracketed aside that mark it as the narrator describing the page (not writing on it).
const ASIDE_MARKS := ["字", "紙", "筆", "インク", "墨", "鉛筆", "ペン", "下に", "裏に", "表紙", "最後の", "書", "開かれて", "一番上",
	"writing", "hand", "pencil", "ink", "paper", "back", "under"]

var _open: StringName = &""
var _root: Control
var _view: JHLoreInspect
var _panel: PanelContainer
var _kind: Label
var _title: Label
var _scroll: ScrollContainer
var _body: Label
var _back_note: Label
var _bar: ProgressBar
var _count: Label
var _hint: Label
var _player: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _reveal: float = 0.0
var _full: String = ""
var _is_tape: bool = false
var _style: Dictionary = {}
## How much plain mouse movement (no button held) turns the note or tape (0: only while a mouse button is held,
## like an orbit camera; holding a button = 1).
@export var free_turn: float = 0.0
var _drag: int = 0  # 0 none, 1 turning the thing, 2 dragging the text
var _drag_moved: float = 0.0


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	_view = JHLoreInspect.new()
	_view.anchor_left = 0.0
	_view.anchor_right = 0.6
	_view.anchor_top = 0.0
	_view.anchor_bottom = 1.0
	_root.add_child(_view)
	_view.style_set = style_set
	_view.fallback_font = hand_font if hand_font != null else ui_font
	_view.flipped.connect(_on_flipped)
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.61
	_panel.anchor_right = 0.965
	_panel.anchor_top = 0.08
	_panel.anchor_bottom = 0.87
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.04, 0.045, 0.9)
	sb.border_color = Color(0.32, 0.3, 0.27, 0.8)
	sb.border_width_left = 2
	sb.content_margin_left = 40
	sb.content_margin_right = 30
	sb.content_margin_top = 34
	sb.content_margin_bottom = 30
	_panel.add_theme_stylebox_override(&"panel", sb)
	_root.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 14)
	_panel.add_child(box)
	_kind = Label.new()
	box.add_child(_kind)
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_title)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 4)
	_bar.max_value = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.2, 0.2, 0.2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.75, 0.22, 0.18)
	_bar.add_theme_stylebox_override(&"background", bg)
	_bar.add_theme_stylebox_override(&"fill", fg)
	box.add_child(_bar)
	var sep := HSeparator.new()
	box.add_child(sep)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override(&"separation", 26)
	_scroll.add_child(inner)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(_body)
	_back_note = Label.new()
	_back_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_back_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(_back_note)
	_count = Label.new()
	_count.position = Vector2(48, 40)
	_root.add_child(_count)
	_hint = Label.new()
	_hint.anchor_left = 0.0
	_hint.anchor_right = 0.6
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -70
	_hint.offset_bottom = -36
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_hint)
	for l: Label in [_count, _hint, _kind, _title, _body, _back_note]:
		if ui_font != null:
			l.add_theme_font_override(&"font", ui_font)
	for l: Label in [_count, _hint]:
		l.add_theme_font_size_override(&"font_size", 22)
		l.add_theme_color_override(&"font_color", Color(0.72, 0.72, 0.68))
	_kind.add_theme_font_size_override(&"font_size", 18)
	_kind.add_theme_color_override(&"font_color", Color(0.62, 0.3, 0.26))
	_title.add_theme_font_size_override(&"font_size", 30)
	_title.add_theme_color_override(&"font_color", Color(0.93, 0.9, 0.82))
	_body.add_theme_font_size_override(&"font_size", 25)
	_body.add_theme_color_override(&"font_color", Color(0.84, 0.84, 0.8))
	_body.add_theme_constant_override(&"line_spacing", 6)
	_back_note.add_theme_font_size_override(&"font_size", 24)
	_back_note.add_theme_color_override(&"font_color", Color(0.8, 0.72, 0.6))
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


## Give the reader its looks after it is made (a level that keeps the style set elsewhere).
func set_style_set(s: JHLoreStyleSet) -> void:
	style_set = s
	if _view != null:
		_view.style_set = s


func _on_event(id: StringName, _d: Dictionary) -> void:
	var s := String(id)
	if s.begins_with("lore:"):
		open(StringName(s.trim_prefix("lore:")))
	elif s.begins_with("paper:"):
		open_paper(StringName(s.trim_prefix("paper:")))


## Open a loose paper that is not one of the level's entries (a notice, a card on a wall): its text key is
## both what is written on it and, translated, the panel's text. Not counted, sets no flag. The event
## "paper:<text key>" does the same.
func open_paper(body_key: StringName, title_key: StringName = &"") -> void:
	if body_key == &"" or is_open():
		return
	_show(StringName("paper:" + String(body_key)), {"title": title_key, "body": body_key}, false)


func open(id: StringName) -> void:
	var e: Dictionary = entries.get(id, entries.get(String(id), {}))
	if e.is_empty() or is_open():
		return
	_show(id, e, true)


func _show(id: StringName, e: Dictionary, counted: bool) -> void:
	_open = id
	if counted:
		Story.set_flag(StringName("lore_%s" % id), true)
	_is_tape = bool(e.get("recording", false))
	var body_key := StringName(str(e.get("body", "")))
	_style = style_set.style_for(body_key, _is_tape) if style_set != null else {}
	_view.style_set = style_set
	_kind.text = tr(&"lore_kind_tape" if _is_tape else &"lore_kind_note")
	_title.text = tr(StringName(str(e.get("title", ""))))
	_full = tr(body_key)
	_back_note.text = ""
	_back_note.visible = false
	_bar.visible = _is_tape
	_bar.value = 0.0
	_reveal = 0.0 if _is_tape else float(_full.length())
	_body.text = "" if _is_tape else _full
	_scroll.scroll_vertical = 0
	_count.text = tr(counter_key) % [found_count(), entries.size()] if entries.size() > 1 and counted else ""
	_hint.text = tr(&"lore_tape_hint" if _is_tape else &"lore_inspect_hint")
	if _is_tape:
		_view.show_model(_style)
		_view.set_playing(true)
	else:
		var pages := page_text(JHLoc.in_locale(body_key, note_locale), _style)
		var back_key := StringName(str(_style.get("back", "")))
		var back := JHLoc.in_locale(back_key, note_locale) if back_key != &"" else ""
		_view.show_note(_style, pages[0], back, pages[1])
	_root.visible = true
	if _is_tape:
		if static_sound != null:
			_player.stream = static_sound
			_player.pitch_scale = 1.0
			_player.volume_db = -20.0
			_player.play()
		var v: Variant = e.get("sound")
		if v is AudioStream:
			_voice.stream = v
			_voice.volume_db = -4.0
			_voice.play()
	elif page_sound != null:
		_player.stream = page_sound
		_player.pitch_scale = 1.0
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
	_view.set_playing(false)
	_drag = 0
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit(id)


## What is written on the page itself, in the note's language: [front, extra lines for the back].
## The style can keep only part of the text ("from"/"to"), leave words out ("cut"), move the end onto the
## back ("back_from"), switch to the aside ink from some words on ("aside_from": a later hand), and cross
## words out ("strike"). Bracketed asides where the text describes the page
## (the hand, the paper, "on the back") are not writing and are left off; an aside that quotes writing
## ("in pencil underneath: '...'") becomes that writing, in pencil. Returns BBCode.
static func page_text(full: String, st: Dictionary) -> PackedStringArray:
	var t := full.replace("\r", "")
	var from := str(st.get("from", ""))
	if from != "" and t.find(from) >= 0:
		t = t.substr(t.find(from))
	var back := ""
	var bf := str(st.get("back_from", ""))
	if bf != "" and t.find(bf) >= 0:
		back = t.substr(t.find(bf))
		t = t.substr(0, t.find(bf))
	var upto := str(st.get("to", ""))
	if upto != "" and t.find(upto) >= 0:
		t = t.substr(0, t.find(upto) + upto.length())
	var back_to := str(st.get("back_to", ""))
	if back_to != "" and back.find(back_to) >= 0:
		back = back.substr(0, back.find(back_to) + back_to.length())
	var af := str(st.get("aside_from", ""))
	if af != "" and t.find(af) >= 0:
		t = t.substr(0, t.find(af)) + "\u0001" + t.substr(t.find(af)) + "\u0002"
	for c: Variant in st.get("cut", []):
		t = t.replace(str(c), "")
		back = back.replace(str(c), "")
	var aside: Color = st.get("aside_ink", Color(0.32, 0.32, 0.34))
	var out := PackedStringArray()
	for part: String in [t, back]:
		var s := _asides(part)
		s = s.replace("[", "[lb]")
		s = s.replace("\u0001", "[color=#%s]" % aside.to_html(false)).replace("\u0002", "[/color]")
		var lines := PackedStringArray()
		var blank := 0
		for line: String in s.split("\n"):
			if line.strip_edges() == "":
				blank += 1
				if blank == 1 and not lines.is_empty():
					lines.append("")
				continue
			blank = 0
			lines.append(line.strip_edges(false, true))
		while not lines.is_empty() and lines[lines.size() - 1] == "":
			lines.remove_at(lines.size() - 1)
		out.append("\n".join(lines))
	# crossed out hard: a stroke too thin to see on the page would not read, so the words get scribbled over
	var ink: Color = st.get("ink", Color(0.12, 0.13, 0.3))
	var scribble := Color(ink, 0.82).to_html(true)
	for w: Variant in st.get("strike", []):
		var ws := str(w)
		if ws != "" and out[0].find(ws) >= 0:
			out[0] = out[0].replace(ws, "[fgcolor=#%s][s]%s[/s][/fgcolor]" % [scribble, ws])
	return out


static func _asides(s: String) -> String:
	var re := RegEx.new()
	re.compile("[（(]([^）)]*)[）)]")
	var quote := RegEx.new()
	quote.compile("[「『\"“]([^」』\"”]*)[」』\"”]")
	var out := ""
	var at := 0
	for m: RegExMatch in re.search_all(s):
		out += s.substr(at, m.get_start() - at)
		at = m.get_end()
		var inner := m.get_string(1)
		var quotes := quote.search_all(inner)
		var narr := inner.length() >= 12
		for w: String in ASIDE_MARKS:
			if inner.contains(w):
				narr = true
		if not quotes.is_empty() and (inner.contains("：") or inner.contains(":") or narr):
			var q := PackedStringArray()
			for qm: RegExMatch in quotes:
				q.append(qm.get_string(1))
			out += "\u0001" + "　".join(q) + "\u0002"
		elif not narr:
			out += m.get_string(0)
	return out + s.substr(at)


func _on_flipped(_to_back: bool) -> void:
	if page_sound != null and not _is_tape:
		_player.stream = page_sound
		_player.volume_db = -10.0
		_player.pitch_scale = 1.15
		_player.play()
	var back_key := StringName(str(_style.get("back", "")))
	if back_key != &"" and not bool(_style.get("secret", false)) and not _is_tape:
		_back_note.text = tr(&"lore_back_label") + "\n" + tr(back_key)
		_back_note.visible = true


func _process(delta: float) -> void:
	if not is_open():
		return
	var turn := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A):
		turn.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		turn.x += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		turn.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		turn.y += 1.0
	if turn != Vector2.ZERO:
		_view.rotate_by(turn * delta * 260.0)
	if _is_tape and _reveal < _full.length():
		_reveal += delta * 28.0
		_body.text = _full.substr(0, int(_reveal))
		_bar.value = _reveal / maxf(1.0, _full.length())
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
		if int(_reveal) >= _full.length():
			_tape_done()


func _tape_done() -> void:
	_bar.value = 1.0
	_view.set_playing(false)
	if _player.playing:
		var tw := create_tween()
		tw.tween_property(_player, "volume_db", -40.0, 1.5)


func _skip() -> void:
	if _is_tape and _reveal < _full.length():
		_reveal = _full.length()
		_body.text = _full
		_tape_done()


func _scroll_by(px: float) -> void:
	_scroll.scroll_vertical = int(clampf(_scroll.scroll_vertical + px, 0.0, _scroll.get_v_scroll_bar().max_value))


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var handled := true
	var mb := event as InputEventMouseButton
	var mm := event as InputEventMouseMotion
	var key := event as InputEventKey
	# only keys close it (E / Esc): mouse clicks are for turning it, even when "interact" is also a mouse button
	if key != null and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"interact")):
		if _is_tape and _reveal < _full.length():
			_skip()
		else:
			close()
	elif mb != null and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		if mb.pressed:
			var up := mb.button_index == MOUSE_BUTTON_WHEEL_UP
			if _panel.get_global_rect().has_point(mb.position):
				_scroll_by(-70.0 if up else 70.0)
			else:
				_view.zoom_by(1.0 if up else -1.0, mb.position)
	elif mb != null and mb.button_index == MOUSE_BUTTON_RIGHT:
		# right button held turns it too, never closes it
		_drag = 1 if mb.pressed else 0
		_drag_moved = 0.0
	elif mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_drag = 2 if _panel.get_global_rect().has_point(mb.position) else 1
			_drag_moved = 0.0
		else:
			if _drag != 0 and _drag_moved < 6.0:
				_skip()
			_drag = 0
	elif mm != null and _drag != 0:
		_drag_moved += mm.relative.length()
		if _drag == 1:
			_view.rotate_by(mm.relative)
		else:
			_scroll_by(-mm.relative.y)
	elif mm != null and not _panel.get_global_rect().has_point(mm.position):
		# just moving the mouse over the thing turns it too (gently); holding the button turns it fully
		_view.rotate_by(mm.relative * free_turn)
	elif key != null and key.pressed:
		match key.physical_keycode:
			KEY_F:
				if not key.echo:
					_view.flip()
			KEY_UP:
				_scroll_by(-50.0)
			KEY_DOWN:
				_scroll_by(50.0)
			KEY_PAGEUP:
				_scroll_by(-_scroll.size.y * 0.85)
			KEY_PAGEDOWN:
				_scroll_by(_scroll.size.y * 0.85)
			KEY_SPACE:
				_skip()
			_:
				handled = key.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D]
	else:
		handled = event is InputEventMouse or event is InputEventKey
	if handled:
		get_viewport().set_input_as_handled()
