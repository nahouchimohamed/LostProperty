class_name JHHud
extends CanvasLayer
## In-game overlay: centre dot, interaction prompt with hold progress, inner thoughts, subtitles,
## phone messages, translation pop-ups, the chore note (Tab) and screen fades.
## Fonts are set by the game (the core ships no fonts).

@export var ui_font: Font
@export var hand_font: Font  ## handwriting for the note
@export var jp_font: Font  ## Japanese text
@export var note_title_key: StringName = &"note_title"
## Where to look for the objective marker's target nodes (empty = the whole scene).
@export var hint_search_root: NodePath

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
var _card: Label
var _lines: Array[JHDialogueLine] = []
var _line_busy: bool = false
var _voice: AudioStreamPlayer
var _line_sfx: AudioStreamPlayer
var note_open: bool = false
var _hint: Control
var _current: Label
var _hint_pos: Vector2 = Vector2.ZERO
var _hint_on_screen: bool = true
var _hint_visible: bool = false
var _hint_cache: Dictionary = {}
var _mg: Control
var _mg_label: Label
var _mg_state: Dictionary = {}
var _interactor: Node
var _splash: ColorRect
var _splash_tween: Tween

const SPLASH_SHADER := """
shader_type canvas_item;
uniform float amount = 0.0;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 g = SCREEN_UV * vec2(26.0, 15.0);
	vec2 cell = floor(g);
	vec2 f = fract(g) - 0.5 + (vec2(h(cell + 1.3), h(cell + 7.1)) - 0.5) * 0.5;
	float r = 0.12 + h(cell) * 0.25;
	float drop = smoothstep(r, r - 0.07, length(f)) * step(0.5, h(cell + 3.0));
	vec2 uv = SCREEN_UV + f * drop * 0.04 * amount;
	vec3 col = textureLod(screen_tex, uv, 1.5 * amount).rgb;
	col = mix(col, col * vec3(0.85, 0.92, 1.0) + 0.06, amount * 0.5);
	COLOR = vec4(col, amount);
}
"""


func _ready() -> void:
	layer = 10
	add_to_group(&"jh_hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	EventBus.prompt_changed.connect(_on_prompt)
	EventBus.thought_requested.connect(show_thought)
	EventBus.line_requested.connect(func(l: Resource) -> void: queue_line(l as JHDialogueLine))
	EventBus.translation_requested.connect(show_translation)
	EventBus.event.connect(func(id: StringName, _d: Dictionary) -> void:
		if id == &"hud_splash":
			splash())
	EventBus.fade_requested.connect(fade_to)
	EventBus.choice_requested.connect(func(c: Resource) -> void: _on_choice_requested(c as JHChoice))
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

	_mg_label = _label(20, Color(0.85, 0.85, 0.88))
	_mg_label.set_anchors_preset(Control.PRESET_CENTER)
	_mg_label.offset_left = -400
	_mg_label.offset_right = 400
	_mg_label.offset_top = 74
	_mg_label.offset_bottom = 104
	root.add_child(_mg_label)
	_mg = Control.new()
	_mg.set_anchors_preset(Control.PRESET_CENTER)
	_mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mg.draw.connect(_draw_minigame)
	root.add_child(_mg)

	_splash = ColorRect.new()
	_splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SPLASH_SHADER
	sm.shader = sh
	_splash.material = sm
	_splash.visible = false
	root.add_child(_splash)
	root.move_child(_splash, 0)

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

	# conversations: black bars close in like a film, the replies sit in the middle of the screen
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = 0.0
		bar.offset_bottom = 0.0
		root.add_child(bar)
		root.move_child(bar, 0)  # under the subtitles
		_bars.append(bar)
	_choice_panel = _panel(Color(0.02, 0.02, 0.03, 0.78))
	_choice_panel.set_anchors_preset(Control.PRESET_CENTER)
	_choice_panel.anchor_top = 0.64  # just under the face of the person being talked to
	_choice_panel.anchor_bottom = 0.64
	_choice_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_choice_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_choice_panel.custom_minimum_size = Vector2(760, 0)
	_choice_panel.visible = false
	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override(&"separation", 8)
	_choice_panel.add_child(_choice_box)
	root.add_child(_choice_panel)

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
	_build_hint(root)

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
	# a few big lines over the black (the day between nights, an ending's name)
	_card = Label.new()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_color_override(&"font_color", Color(0.86, 0.84, 0.8))
	_card.add_theme_constant_override(&"line_spacing", 18)
	if ui_font != null:
		_card.add_theme_font_override(&"font", ui_font)
	_card.add_theme_font_size_override(&"font_size", 44)
	_card.modulate.a = 0.0
	root.add_child(_card)

	_voice = AudioStreamPlayer.new()
	_voice.bus = &"Voice"
	add_child(_voice)
	_line_sfx = AudioStreamPlayer.new()
	_line_sfx.bus = &"SFX"
	add_child(_line_sfx)


# --- objective marker -------------------------------------------------------

func _build_hint(root: Control) -> void:
	_hint = Control.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hint.draw.connect(_draw_hint)
	root.add_child(_hint)
	_current = _label(22, Color(0.92, 0.92, 0.88, 0.75), ui_font)
	_current.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_current.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_current.offset_left = 48
	_current.offset_top = 92
	_current.offset_right = 900
	root.add_child(_current)


## The task the marker is about: the first unfinished visible task, required ones first.
func current_task() -> JHTask:
	var tracker := get_tree().get_first_node_in_group(&"jh_task_tracker") as JHTaskTracker
	if tracker == null:
		return null
	var fallback: JHTask = null
	for e: Dictionary in tracker.visible_tasks():
		var t: JHTask = e["task"]
		if e["done"]:
			continue
		if not t.optional:
			return t
		if fallback == null:
			fallback = t
	return fallback


func _find_hint_node(nm: String) -> Node3D:
	var n: Node3D = _hint_cache.get(nm)
	if n != null and is_instance_valid(n) and n.is_inside_tree():
		return n
	var base := get_node_or_null(hint_search_root) if hint_search_root != NodePath() else get_tree().current_scene
	if base == null:
		return null
	n = base.find_child(nm, true, false) as Node3D
	_hint_cache[nm] = n
	return n


## World position the marker should point at, or null.
func hint_target() -> Variant:
	var t := current_task()
	if t == null:
		return null
	var interactor := get_tree().get_first_node_in_group(&"player").find_child("Interactor", true, false) if get_tree().get_first_node_in_group(&"player") != null else null
	var tag: StringName = interactor.call(&"carried_tag") if interactor != null else &""
	for entry: String in t.hint_targets:
		var parts := entry.split("|")
		var ok := true
		var allow_placed := false
		for i in range(1, parts.size()):
			var rule := parts[i]
			if rule.begins_with("hide:"):
				for f: String in rule.trim_prefix("hide:").split(","):
					if Story.has(StringName(f)):
						ok = false
			elif rule.begins_with("carry:"):
				ok = ok and tag == StringName(rule.trim_prefix("carry:"))
			elif rule == "nocarry":
				ok = ok and tag == &""
			elif rule == "any":
				allow_placed = true
		if not ok:
			continue
		var n := _find_hint_node(parts[0])
		if n == null or not n.is_visible_in_tree():
			continue
		if n is JHCarryable:
			var c := n as JHCarryable
			if c.carried or (c.current_spot != null and not allow_placed):
				continue
		return n.global_position + Vector3(0, 0.08, 0)
	return null


func _update_minigame() -> void:
	if _interactor == null or not is_instance_valid(_interactor):
		var pl := get_tree().get_first_node_in_group(&"player")
		_interactor = pl.find_child("Interactor", true, false) if pl != null else null
	_mg_state = {}
	var label := ""
	if _interactor != null and _interactor.has_method(&"minigame_state"):
		_mg_state = _interactor.call(&"minigame_state")
		var mode := -1
		if not _mg_state.is_empty():
			mode = int(_mg_state["mode"])
		else:
			var t: Variant = _interactor.get(&"target")
			if t is JHInteractable and _has_target:
				mode = (t as JHInteractable).mode
		match mode:
			JHInteractable.Mode.SCRUB:
				label = tr(&"mg_scrub")
			JHInteractable.Mode.TIMING:
				label = tr(&"mg_timing")
			JHInteractable.Mode.MASH:
				label = tr(&"mg_mash")
	if _mg_label.text != label:
		_mg_label.text = label
	_mg.queue_redraw()


func _draw_minigame() -> void:
	if _mg_state.is_empty() or int(_mg_state["mode"]) != JHInteractable.Mode.TIMING:
		return
	var w := 220.0
	var h := 12.0
	var top := 112.0
	var r := Rect2(-w * 0.5, top, w, h)
	var zone: Vector2 = _mg_state["zone"]
	var p := clampf(float(_mg_state["progress"]), 0.0, 1.0)
	_mg.draw_rect(r, Color(0, 0, 0, 0.5))
	_mg.draw_rect(Rect2(r.position.x + w * zone.x, top, w * (zone.y - zone.x), h), Color(0.35, 0.8, 0.45, 0.75))
	var in_zone := p >= zone.x and p <= zone.y
	_mg.draw_rect(Rect2(r.position, Vector2(w * p, h)), Color(1, 1, 1, 0.55) if not in_zone else Color(0.85, 1, 0.85, 0.85))
	_mg.draw_rect(Rect2(r.position.x + w * p - 1.5, top - 4, 3, h + 8), Color(1, 1, 1, 0.95))
	_mg.draw_rect(r, Color(1, 1, 1, 0.7), false, 1.5)


func _process(delta: float) -> void:
	_update_minigame()
	if not get_tree().paused:
		_process_choice(delta)
	if _hint == null:
		return
	var show := bool(Settings.get_value(&"objective_hints")) and _fade.modulate.a < 0.3 and not get_tree().paused
	var t := current_task() if show else null
	_current.text = tr(t.title_key) if t != null else ""
	var target: Variant = hint_target() if show else null
	var cam := get_viewport().get_camera_3d()
	_hint_visible = target != null and cam != null
	if _hint_visible:
		var p: Vector3 = target
		var size := _hint.size
		var behind := cam.is_position_behind(p)
		var sp := cam.unproject_position(p)
		if behind:
			sp = size - sp  # mirror so the edge arrow points the right way
		var margin := 40.0
		_hint_on_screen = not behind and sp.x > margin and sp.y > margin and sp.x < size.x - margin and sp.y < size.y - margin
		if not _hint_on_screen:
			var c := size * 0.5
			var d := sp - c
			if behind and d.length() < 1.0:
				d = Vector2(0, 1)
			var sx := (c.x - margin) / maxf(absf(d.x), 0.001)
			var sy := (c.y - margin) / maxf(absf(d.y), 0.001)
			sp = c + d * minf(sx, sy)
		_hint_pos = sp
	_hint.queue_redraw()


func _draw_hint() -> void:
	if not _hint_visible:
		return
	var col := Color(1.0, 0.93, 0.7, 0.65)
	var p := _hint_pos
	if _hint_on_screen:
		var r := 9.0
		var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0), p + Vector2(0, -r)])
		_hint.draw_polyline(pts, col, 2.0, true)
		_hint.draw_circle(p, 2.0, col)
	else:
		var dir := (p - _hint.size * 0.5).normalized()
		var side := Vector2(-dir.y, dir.x)
		_hint.draw_colored_polygon(PackedVector2Array([p + dir * 12.0, p - dir * 6.0 + side * 9.0, p - dir * 6.0 - side * 9.0]), col)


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
		# a prompt that names its own key (e.g. "[Right click]   Put it back") is shown as it is
		_prompt.text = text if text.begins_with("[") else "%s   %s" % [tr(&"hud_key_interact"), text]
	_dot.queue_redraw()


func _draw_dot() -> void:
	var r := 7.0 if _has_target else 2.5
	var col := Color(1, 1, 1, 0.9) if _has_target else Color(1, 1, 1, 0.55)
	if _has_target:
		_dot.draw_arc(Vector2.ZERO, r, 0, TAU, 24, col, 1.5, true)
	else:
		_dot.draw_circle(Vector2.ZERO, r, col)
	if _progress > 0.0 and (_mg_state.is_empty() or int(_mg_state["mode"]) != JHInteractable.Mode.TIMING):
		_dot.draw_arc(Vector2.ZERO, 14.0, -PI / 2, -PI / 2 + TAU * clampf(_progress, 0, 1), 32, Color(1, 1, 1, 0.95), 3.0, true)


## Water on the "eyes": a short wet blur, used when splashing your face.
func splash() -> void:
	var m := _splash.material as ShaderMaterial
	if _splash_tween != null:
		_splash_tween.kill()
	_splash.visible = true
	m.set_shader_parameter(&"amount", 0.9)
	_splash_tween = create_tween()
	_splash_tween.tween_method(func(v: float) -> void: m.set_shader_parameter(&"amount", v), 0.9, 0.0, 1.6)
	_splash_tween.tween_callback(func() -> void: _splash.visible = false)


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


# --- choices and conversations ----------------------------------------------

var _choices: Array[JHChoice] = []
var _choice: JHChoice = null
var _choice_left: float = 0.0
var _choice_panel: PanelContainer
var _choice_box: VBoxContainer
var _bars: Array[ColorRect] = []
var _bars_tween: Tween
## The conversation going on (its first choice), or null.
var _convo: JHChoice = null
var _convo_ending: bool = false


func is_choosing() -> bool:
	return _choice != null


## True from the first line of a conversation until its last reply has played.
func in_conversation() -> bool:
	return _convo != null


func _on_choice_requested(c: JHChoice) -> void:
	if c == null:
		return
	if c.conversation and _convo == null:
		_begin_conversation(c)
	_choices.append(c)


func _process_choice(delta: float) -> void:
	if _choice == null:
		if not _choices.is_empty() and not _line_busy and _lines.is_empty():
			_open_choice(_choices.pop_front())
		elif _convo_ending and _choices.is_empty() and not _line_busy and _lines.is_empty():
			_end_conversation()
		return
	# a pause menu may have taken the pointer away; give it back while choosing
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _choice.timeout_seconds > 0.0:
		_choice_left -= delta
		if _choice_left <= 0.0:
			choose(_choice.default_option)


func _begin_conversation(c: JHChoice) -> void:
	_convo = c
	_convo_ending = false
	EventBus.player_controls_changed.emit(false)
	_set_bars(true)
	if c.focus_group != &"":
		var who := get_tree().get_first_node_in_group(c.focus_group) as Node3D
		var player := get_tree().get_first_node_in_group(&"player")
		if who != null and player != null and player.has_method(&"look_toward"):
			var at: Vector3 = who.call(&"face_point") if who.has_method(&"face_point") else who.global_position + Vector3.UP * 1.55
			player.call(&"look_toward", at, 0.7)
	EventBus.event.emit(&"conversation_started", {"id": c.id})


func _end_conversation() -> void:
	var c := _convo
	_convo = null
	_convo_ending = false
	_set_bars(false)
	for f: String in c.end_flags:
		Story.set_flag(StringName(f), true)
	EventBus.player_controls_changed.emit(true)
	EventBus.event.emit(&"conversation_ended", {"id": c.id})


func _set_bars(on: bool) -> void:
	if _bars_tween != null:
		_bars_tween.kill()
	var h := get_viewport().get_visible_rect().size.y * 0.1 if on else 0.0
	_bars_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	_bars_tween.tween_property(_bars[0], "offset_bottom", h, 0.6)
	_bars_tween.tween_property(_bars[1], "offset_top", -h, 0.6)


func _open_choice(c: JHChoice) -> void:
	_choice = c
	_choice_left = c.timeout_seconds
	for ch: Node in _choice_box.get_children():
		ch.queue_free()
	for i in c.options.size():
		var b := Button.new()
		b.text = "%d.   %s" % [i + 1, tr(c.options[i].text_key)]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override(&"font_size", 26)
		if ui_font != null:
			b.add_theme_font_override(&"font", ui_font)
		for st: StringName in [&"normal", &"hover", &"pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, 1, 1, 0.0 if st == &"normal" else (0.12 if st == &"hover" else 0.2))
			sb.border_color = Color(0.95, 0.82, 0.55, 0.0 if st == &"normal" else 0.8)
			sb.border_width_left = 3
			sb.set_content_margin_all(10)
			b.add_theme_stylebox_override(st, sb)
		b.add_theme_color_override(&"font_color", Color(0.88, 0.88, 0.88))
		b.add_theme_color_override(&"font_hover_color", Color(1.0, 0.93, 0.75))
		b.pressed.connect(choose.bind(i))
		_choice_box.add_child(b)
	_choice_panel.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Pick option `index` of the open choice (a click or keys 1-4 do this; tests call it directly).
func choose(index: int) -> void:
	if _choice == null or index < 0 or index >= _choice.options.size():
		return
	var c := _choice
	var o := c.options[index]
	_choice = null
	_choice_panel.visible = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for f: String in o.set_flags:
		Story.set_flag(StringName(f), true)
	for l: Resource in o.lines:
		queue_line(l as JHDialogueLine)
	if o.next is JHChoice:
		_choices.append(o.next as JHChoice)
	elif _convo != null and _choices.is_empty():
		_convo_ending = true
	EventBus.choice_made.emit(c, index)


func _unhandled_key_input(event: InputEvent) -> void:
	if _choice == null:
		return
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode >= KEY_1 and k.keycode <= KEY_4:
		choose(k.keycode - KEY_1)
		get_viewport().set_input_as_handled()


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
		var rec := JHVoiceFiles.load_for(line)
		if rec != null:
			_voice.stream = rec
			_voice.volume_db = -3.0 if line.style == JHDialogueLine.Style.PHONE else 0.0
			_voice.play()
			dur = maxf(dur, rec.get_length() + 0.4)
		EventBus.line_started.emit(line, dur)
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
	var s := "[center][font_size=46]%s[/font_size][/center]\n" % tr(note_title_key)
	var clock: Variant = Story.get_flag(&"clock_min")
	if clock != null:
		s += "[center][font_size=34]%s[/font_size][/center]\n" % JHShiftClock.format(int(clock))
	s += "\n"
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


# --- cards -------------------------------------------------------------------

## Big centred text over the screen (use with fade_to(1.0) for a black card). Fades in, stays, fades
## out; await it to wait for the end.
func show_card(text: String, seconds: float = 3.0, font_size: int = 44) -> void:
	_card.text = text
	_card.add_theme_font_size_override(&"font_size", font_size)
	var t := create_tween()
	t.tween_property(_card, "modulate:a", 1.0, 1.2)
	t.tween_interval(seconds)
	t.tween_property(_card, "modulate:a", 0.0, 1.2)
	await t.finished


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
