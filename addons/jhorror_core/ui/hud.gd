class_name JHHud
extends CanvasLayer
## In-game overlay: centre dot, interaction prompt with hold progress, inner thoughts, subtitles,
## phone messages, translation pop-ups, the chore note (Tab) and screen fades.
## Fonts are set by the game (the core ships no fonts).

@export var ui_font: Font
@export var hand_font: Font  ## handwriting for the note
@export var jp_font: Font  ## Japanese text
@export var note_title_key: StringName = &"note_title"

const PAPER := Color(0.93, 0.9, 0.82)
const INK := Color(0.16, 0.15, 0.2)

var _dot: Control
var _prompt: Label
var _progress: float = -1.0
var _has_target: bool = false
var _thought: Label
var _thought_tween: Tween
var _sub_panel: PanelContainer
var _sub_speaker: Label
var _sub_ja: Label
var _sub_en: Label
var _phone: PanelContainer
var _phone_from: Label
var _phone_ja: Label
var _phone_en: Label
var _trans: PanelContainer
var _trans_ja: Label
var _trans_en: Label
var _trans_tween: Tween
var _objective: Label
var _note: PanelContainer
var _note_text: RichTextLabel
var _fade: ColorRect
var _fade_tween: Tween
var _lines: Array[JHDialogueLine] = []
var _line_busy: bool = false
var _voice: AudioStreamPlayer
var _line_sfx: AudioStreamPlayer
var note_open: bool = false


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	EventBus.prompt_changed.connect(_on_prompt)
	EventBus.thought_requested.connect(show_thought)
	EventBus.line_requested.connect(func(l: Resource) -> void: queue_line(l as JHDialogueLine))
	EventBus.translation_requested.connect(show_translation)
	EventBus.fade_requested.connect(fade_to)
	EventBus.objectives_changed.connect(_refresh_note)
	Settings.changed.connect(func(k: StringName) -> void:
		if k == &"subtitle_size":
			_apply_sub_size())
	_apply_sub_size()


func _label(size: int, color: Color = Color.WHITE, font: Font = null) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override(&"shadow_offset_x", 1)
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	var f := font if font != null else ui_font
	if f != null:
		l.add_theme_font_override(&"font", f)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _panel(bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override(&"panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_dot = Control.new()
	_dot.set_anchors_preset(Control.PRESET_CENTER)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.draw.connect(_draw_dot)
	root.add_child(_dot)

	_prompt = _label(26)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.offset_left = -400
	_prompt.offset_right = 400
	_prompt.offset_top = 34
	_prompt.offset_bottom = 80
	root.add_child(_prompt)

	_thought = _label(30, Color(0.92, 0.92, 0.95))
	_thought.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_thought.offset_left = -700
	_thought.offset_right = 700
	_thought.offset_top = -260
	_thought.offset_bottom = -200
	_thought.modulate.a = 0.0
	root.add_child(_thought)

	_sub_panel = _panel(Color(0, 0, 0, 0.55))
	_sub_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sub_panel.offset_bottom = -70
	_sub_panel.custom_minimum_size = Vector2(900, 0)
	_sub_panel.offset_left = -450
	_sub_panel.offset_right = 450
	_sub_panel.visible = false
	var sv := VBoxContainer.new()
	_sub_speaker = _label(22, Color(0.95, 0.82, 0.55))
	_sub_ja = _label(30, Color.WHITE, jp_font)
	_sub_en = _label(26)
	sv.add_child(_sub_speaker)
	sv.add_child(_sub_ja)
	sv.add_child(_sub_en)
	_sub_panel.add_child(sv)
	root.add_child(_sub_panel)

	_phone = _panel(Color(0.05, 0.07, 0.1, 0.92))
	_phone.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_phone.offset_left = -520
	_phone.offset_right = -40
	_phone.offset_top = 60
	_phone.visible = false
	var pv := VBoxContainer.new()
	_phone_from = _label(22, Color(0.6, 0.8, 1.0))
	_phone_from.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_phone_ja = _label(30, Color.WHITE, jp_font)
	_phone_ja.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_phone_en = _label(22, Color(0.75, 0.75, 0.8))
	_phone_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	pv.add_child(_phone_from)
	pv.add_child(_phone_ja)
	pv.add_child(_phone_en)
	_phone.add_child(pv)
	root.add_child(_phone)

	_trans = _panel(Color(0, 0, 0, 0.7))
	_trans.set_anchors_preset(Control.PRESET_CENTER)
	_trans.offset_left = -300
	_trans.offset_right = 300
	_trans.offset_top = 90
	_trans.modulate.a = 0.0
	var tv := VBoxContainer.new()
	_trans_ja = _label(28, Color.WHITE, jp_font)
	_trans_en = _label(22, Color(0.8, 0.8, 0.8))
	tv.add_child(_trans_ja)
	tv.add_child(_trans_en)
	_trans.add_child(tv)
	root.add_child(_trans)

	_objective = _label(28, Color(0.95, 0.95, 0.95))
	_objective.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_objective.offset_left = 48
	_objective.offset_top = 40
	_objective.offset_right = 900
	_objective.modulate.a = 0.0
	root.add_child(_objective)

	_note = PanelContainer.new()
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = PAPER
	nsb.content_margin_left = 48
	nsb.content_margin_right = 48
	nsb.content_margin_top = 36
	nsb.content_margin_bottom = 36
	nsb.shadow_color = Color(0, 0, 0, 0.5)
	nsb.shadow_size = 12
	_note.add_theme_stylebox_override(&"panel", nsb)
	_note.set_anchors_preset(Control.PRESET_CENTER)
	_note.offset_left = -330
	_note.offset_right = 330
	_note.offset_top = -380
	_note.offset_bottom = 380
	_note.rotation_degrees = -1.5
	_note.pivot_offset = Vector2(330, 380)
	_note.visible = false
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_text = RichTextLabel.new()
	_note_text.bbcode_enabled = true
	_note_text.fit_content = true
	_note_text.scroll_active = false
	_note_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_text.add_theme_color_override(&"default_color", INK)
	_note_text.add_theme_font_size_override(&"normal_font_size", 40)
	if hand_font != null:
		_note_text.add_theme_font_override(&"normal_font", hand_font)
	_note.add_child(_note_text)
	root.add_child(_note)

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	root.add_child(_fade)

	_voice = AudioStreamPlayer.new()
	_voice.bus = &"Voice"
	add_child(_voice)
	_line_sfx = AudioStreamPlayer.new()
	_line_sfx.bus = &"SFX"
	add_child(_line_sfx)


func _apply_sub_size() -> void:
	var s := [0.8, 1.0, 1.3][clampi(int(Settings.get_value(&"subtitle_size")), 0, 2)] as float
	_sub_ja.add_theme_font_size_override(&"font_size", int(30 * s))
	_sub_en.add_theme_font_size_override(&"font_size", int(26 * s))
	_thought.add_theme_font_size_override(&"font_size", int(30 * s))
	_phone_ja.add_theme_font_size_override(&"font_size", int(30 * s))
	_phone_en.add_theme_font_size_override(&"font_size", int(22 * s))


# --- prompt and dot ----------------------------------------------------------

func _on_prompt(text: String, progress: float) -> void:
	_has_target = text != ""
	_progress = progress
	if text == "":
		_prompt.text = ""
	else:
		_prompt.text = "%s   %s" % [tr(&"hud_key_interact"), text]
	_dot.queue_redraw()


func _draw_dot() -> void:
	var r := 7.0 if _has_target else 2.5
	var col := Color(1, 1, 1, 0.9) if _has_target else Color(1, 1, 1, 0.55)
	if _has_target:
		_dot.draw_arc(Vector2.ZERO, r, 0, TAU, 24, col, 1.5, true)
	else:
		_dot.draw_circle(Vector2.ZERO, r, col)
	if _progress > 0.0:
		_dot.draw_arc(Vector2.ZERO, 14.0, -PI / 2, -PI / 2 + TAU * clampf(_progress, 0, 1), 32, Color(1, 1, 1, 0.95), 3.0, true)


# --- thoughts, translations, objectives -------------------------------------

func show_thought(key: StringName, seconds: float = 3.5) -> void:
	_thought.text = tr(key)
	if _thought_tween != null:
		_thought_tween.kill()
	_thought_tween = create_tween()
	_thought_tween.tween_property(_thought, "modulate:a", 1.0, 0.35)
	_thought_tween.tween_interval(seconds)
	_thought_tween.tween_property(_thought, "modulate:a", 0.0, 0.8)


func show_translation(ja_key: StringName) -> void:
	_trans_ja.text = JHLoc.ja(ja_key)
	_trans_en.text = JHLoc.en(ja_key)
	if _trans_tween != null:
		_trans_tween.kill()
	_trans_tween = create_tween()
	_trans_tween.tween_property(_trans, "modulate:a", 1.0, 0.25)
	_trans_tween.tween_interval(4.0)
	_trans_tween.tween_property(_trans, "modulate:a", 0.0, 0.6)


func show_objective(key: StringName) -> void:
	_objective.text = tr(key)
	var t := create_tween()
	t.tween_property(_objective, "modulate:a", 1.0, 0.8)
	t.tween_interval(5.0)
	t.tween_property(_objective, "modulate:a", 0.0, 1.5)


# --- dialogue lines ----------------------------------------------------------

func queue_line(line: JHDialogueLine) -> void:
	if line == null:
		return
	_lines.append(line)
	if not _line_busy:
		_play_lines()


func is_busy() -> bool:
	return _line_busy


func _play_lines() -> void:
	_line_busy = true
	while not _lines.is_empty():
		var line: JHDialogueLine = _lines.pop_front()
		if line.delay_before > 0.0:
			await get_tree().create_timer(line.delay_before, false).timeout
		if line.sound != null:
			_line_sfx.stream = line.sound
			_line_sfx.play()
		var dur := line.duration
		if line.voice_file != "" and ResourceLoader.exists(line.voice_file):
			_voice.stream = load(line.voice_file)
			_voice.play()
			dur = maxf(dur, _voice.stream.get_length())
		match line.style:
			JHDialogueLine.Style.THOUGHT:
				show_thought(line.text_key, dur)
				await get_tree().create_timer(dur + 1.0, false).timeout
			JHDialogueLine.Style.PHONE:
				_phone_from.text = tr(line.speaker_key)
				_phone_ja.text = JHLoc.ja(line.text_key) if line.show_japanese else tr(line.text_key)
				_phone_en.text = JHLoc.en(line.text_key) if line.show_japanese else ""
				_phone_en.visible = line.show_japanese
				_phone.visible = true
				await get_tree().create_timer(dur, false).timeout
				_phone.visible = false
			_:
				_sub_speaker.text = tr(line.speaker_key)
				_sub_speaker.visible = line.speaker_key != &""
				_sub_ja.text = JHLoc.ja(line.text_key)
				_sub_ja.visible = line.show_japanese
				_sub_en.text = JHLoc.en(line.text_key)
				_sub_panel.visible = true
				await get_tree().create_timer(dur, false).timeout
				_sub_panel.visible = false
	_line_busy = false


# --- note --------------------------------------------------------------------

func toggle_note() -> void:
	note_open = not note_open
	_note.visible = note_open
	if note_open:
		_refresh_note()


func _refresh_note() -> void:
	if not note_open:
		return
	var tracker := get_tree().get_first_node_in_group(&"jh_task_tracker") as JHTaskTracker
	var s := "[center][font_size=46]%s[/font_size][/center]\n\n" % tr(note_title_key)
	if tracker != null:
		for e: Dictionary in tracker.visible_tasks():
			var t: JHTask = e["task"]
			var line := tr(t.title_key)
			var prog := t.progress_text()
			if prog != "" and not e["done"]:
				line += "  (%s)" % prog
			if e["done"]:
				s += "[color=#5a5560][s]%s[/s][/color]\n" % line
			else:
				s += "• %s\n" % line
	_note_text.text = s


# --- fades -------------------------------------------------------------------

func fade_to(alpha: float, seconds: float) -> void:
	if _fade_tween != null:
		_fade_tween.kill()
	if seconds <= 0.0:
		_fade.modulate.a = alpha
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "modulate:a", alpha, seconds)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"open_note") and not get_tree().paused:
		toggle_note()
		get_viewport().set_input_as_handled()
