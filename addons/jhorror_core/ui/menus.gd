class_name JHMenus
extends CanvasLayer
## Pause menu (Esc), settings, credits and the end screen. All labels are translation keys.

signal restart_requested
signal gallery_requested
## Title screen buttons (show_title()).
signal new_game_requested
signal chapter_requested(index: int)
## An entry of the title's extras list (show_title extra_keys) was picked.
signal extra_requested(index: int)

@export var ui_font: Font
@export var title_font: Font
@export_file("*.tscn") var gallery_scene: String = ""
## Plain text file shown on the credits screen.
@export_file("*.md", "*.txt") var credits_file: String = "res://CREDITS.md"
@export var title_key: StringName = &"game_title"
## Allow the pause menu (off during the end screen).
var pause_allowed: bool = true

var _root: Control
var _pause: Control
var _settings: Control
var _credits: Control
var _end: Control
var _status: Label
var _end_title: Label
var _end_buttons: VBoxContainer
var _from_end: bool = false
var _title_screen: Control
var _title_box: VBoxContainer
var _chapters: Control
var _chapter_box: VBoxContainer
var _extras: Control
var _controls: Control
## Lines of the Controls screen: pairs of string keys [key name, what it does, key name, ...].
## Empty = no Controls button.
@export var control_keys: Array[StringName] = [&"ctl_k_move", &"ctl_move", &"ctl_k_look", &"ctl_look", &"ctl_k_use", &"ctl_use",
	&"ctl_k_sprint", &"ctl_sprint", &"ctl_k_light", &"ctl_light", &"ctl_k_cam", &"ctl_cam", &"ctl_k_reload", &"ctl_reload",
	&"ctl_k_note", &"ctl_note", &"ctl_k_pause", &"ctl_pause"]
var _extra_box: VBoxContainer
## Title of the extras screen and of its button on the title screen.
@export var extras_title_key: StringName = &"menu_extras"
## Extra title buttons that open a scene (e.g. a character viewer): label keys and scene paths, in pairs.
@export var title_link_keys: Array[StringName] = []
@export var title_link_scenes: PackedStringArray = []
var _from_title: bool = false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_pause = _build_pause()
	_settings = _build_settings()
	_credits = _build_credits()
	_end = _build_end()
	_title_screen = _build_title()
	_chapters = _build_chapters()
	_extras = _build_extras()
	_controls = _build_controls()
	for c: Control in [_pause, _settings, _credits, _end, _title_screen, _chapters, _extras, _controls]:
		c.visible = false
		_root.add_child(c)


func _theme_label(l: Control, size: int) -> void:
	if ui_font != null:
		l.add_theme_font_override(&"font", ui_font)
	l.add_theme_font_size_override(&"font_size", size)


func _screen(bg_alpha: float) -> Control:
	var c := ColorRect.new()
	c.color = Color(0, 0, 0, bg_alpha)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c


func _vbox(parent: Control) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 14)
	center.add_child(v)
	return v


func _button(parent: Control, key: StringName, cb: Callable) -> Button:
	var b := Button.new()
	b.text = tr(key)
	b.custom_minimum_size = Vector2(360, 54)
	_theme_label(b, 28)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _title(parent: Control, key: StringName, size: int) -> Label:
	var l := Label.new()
	l.text = tr(key)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if title_font != null:
		l.add_theme_font_override(&"font", title_font)
	l.add_theme_font_size_override(&"font_size", size)
	parent.add_child(l)
	return l


# --- pause -------------------------------------------------------------------

func _build_pause() -> Control:
	var s := _screen(0.6)
	var v := _vbox(s)
	_title(v, &"menu_paused", 44)
	_button(v, &"menu_resume", close_pause)
	_button(v, &"menu_save", func() -> void:
		_status.text = tr(&"menu_saved") if SaveSystem.save_game() else tr(&"menu_save_failed"))
	_button(v, &"menu_load", func() -> void:
		if SaveSystem.has_save():
			close_pause()
			SaveSystem.load_game()
		else:
			_status.text = tr(&"menu_no_save"))
	_button(v, &"menu_settings", func() -> void: _show(_settings))
	if not control_keys.is_empty():
		_button(v, &"menu_controls", func() -> void: _show(_controls))
	_button(v, &"menu_quit", func() -> void: get_tree().quit())
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_theme_label(_status, 22)
	v.add_child(_status)
	return s


func open_pause() -> void:
	if not pause_allowed:
		return
	_status.text = ""
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show(_pause)


func close_pause() -> void:
	get_tree().paused = false
	_hide_all()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## True while the end screen is up.
func is_end_screen_open() -> bool:
	return _end.visible


func _show(c: Control) -> void:
	_hide_all()
	c.visible = true


func _hide_all() -> void:
	for c: Control in [_pause, _settings, _credits, _end, _title_screen, _chapters, _extras, _controls]:
		c.visible = false


func is_open() -> bool:
	return _pause.visible or _settings.visible or _credits.visible or _end.visible or _title_screen.visible \
		or _chapters.visible or _extras.visible or _controls.visible


## Where "Back" goes from settings and credits.
func _back() -> Control:
	if _from_title:
		return _title_screen
	return _end if _from_end else _pause


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	get_viewport().set_input_as_handled()
	if _settings.visible or _credits.visible or _chapters.visible or _extras.visible or _controls.visible:
		_show(_back())
	elif _pause.visible:
		close_pause()
	elif not _end.visible and not _title_screen.visible:
		open_pause()


# --- settings ----------------------------------------------------------------

func _build_settings() -> Control:
	var s := _screen(0.75)
	var v := _vbox(s)
	_title(v, &"menu_settings", 40)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 30)
	grid.add_theme_constant_override(&"v_separation", 8)
	v.add_child(grid)
	_slider(grid, &"set_mouse", &"mouse_sensitivity", 0.2, 3.0, 0.05)
	_check(grid, &"set_invert_y", &"invert_y")
	_slider(grid, &"set_fov", &"fov", 55.0, 95.0, 1.0)
	_slider(grid, &"set_brightness", &"brightness", 0.5, 1.8, 0.05)
	_slider(grid, &"set_vol_master", &"vol_master", 0.0, 1.0, 0.05)
	_slider(grid, &"set_vol_sfx", &"vol_sfx", 0.0, 1.0, 0.05)
	_slider(grid, &"set_vol_ambience", &"vol_ambience", 0.0, 1.0, 0.05)
	_slider(grid, &"set_vol_voice", &"vol_voice", 0.0, 1.0, 0.05)
	_option(grid, &"set_retro", &"retro_preset", [&"set_retro_clean", &"set_retro_retro", &"set_retro_heavy"])
	_option(grid, &"set_quality", &"quality", [&"set_quality_low", &"set_quality_high"])
	_check(grid, &"set_head_bob", &"head_bob")
	_check(grid, &"set_hints", &"objective_hints")
	_option(grid, &"set_subtitles", &"subtitle_size", [&"set_size_small", &"set_size_medium", &"set_size_large"])
	_option(grid, &"set_window", &"window_mode", [&"set_window_windowed", &"set_window_fullscreen", &"set_window_borderless"])
	_option(grid, &"set_hold", &"hold_toggle", [&"set_hold_hold", &"set_hold_toggle"])
	_button(v, &"menu_back", func() -> void: _show(_back()))
	return s


func _row_label(grid: Control, key: StringName) -> void:
	var l := Label.new()
	l.text = tr(key)
	_theme_label(l, 24)
	grid.add_child(l)


func _slider(grid: Control, key: StringName, setting: StringName, lo: float, hi: float, step: float) -> void:
	_row_label(grid, key)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = float(Settings.get_value(setting))
	sl.custom_minimum_size = Vector2(320, 32)
	sl.value_changed.connect(func(val: float) -> void: Settings.set_value(setting, val))
	grid.add_child(sl)


func _check(grid: Control, key: StringName, setting: StringName) -> void:
	_row_label(grid, key)
	var c := CheckBox.new()
	c.button_pressed = bool(Settings.get_value(setting))
	c.toggled.connect(func(on: bool) -> void: Settings.set_value(setting, on))
	grid.add_child(c)


func _option(grid: Control, key: StringName, setting: StringName, item_keys: Array) -> void:
	_row_label(grid, key)
	var o := OptionButton.new()
	for k: StringName in item_keys:
		o.add_item(tr(k))
	o.selected = clampi(int(Settings.get_value(setting)), 0, item_keys.size() - 1)
	_theme_label(o, 22)
	o.item_selected.connect(func(i: int) -> void:
		Settings.set_value(setting, bool(i) if setting == &"hold_toggle" else i))
	grid.add_child(o)


# --- credits -----------------------------------------------------------------

func _build_credits() -> Control:
	var s := _screen(0.92)
	var v := _vbox(s)
	_title(v, &"menu_credits", 40)
	var text := RichTextLabel.new()
	text.custom_minimum_size = Vector2(1300, 700)
	text.scroll_active = true
	var body := ""
	if FileAccess.file_exists(credits_file):
		body = FileAccess.get_file_as_string(credits_file)
	text.text = body
	if ui_font != null:
		text.add_theme_font_override(&"normal_font", ui_font)
	text.add_theme_font_size_override(&"normal_font_size", 20)
	v.add_child(text)
	_button(v, &"menu_back", func() -> void: _show(_back()))
	return s


func _build_controls() -> Control:
	var s := _screen(0.9)
	var v := _vbox(s)
	_title(v, &"menu_controls", 40)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 40)
	grid.add_theme_constant_override(&"v_separation", 8)
	v.add_child(grid)
	for i: int in range(0, control_keys.size() - 1, 2):
		var k := Label.new()
		k.text = control_keys[i]
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_theme_label(k, 22)
		k.add_theme_color_override(&"font_color", Color(0.95, 0.85, 0.55))
		grid.add_child(k)
		var d := Label.new()
		d.text = control_keys[i + 1]
		_theme_label(d, 22)
		grid.add_child(d)
	_button(v, &"menu_back", func() -> void: _show(_back()))
	return s


# --- end screen --------------------------------------------------------------

func _build_end() -> Control:
	var s := _screen(1.0)
	var v := _vbox(s)
	_end_title = _title(v, title_key, 72)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 50)
	v.add_child(spacer)
	_end_buttons = VBoxContainer.new()
	_end_buttons.add_theme_constant_override(&"separation", 14)
	v.add_child(_end_buttons)
	_button(_end_buttons, &"menu_restart", func() -> void:
		get_tree().paused = false
		restart_requested.emit())
	if gallery_scene != "" and ResourceLoader.exists(gallery_scene):  # a release build may leave the gallery out
		_button(_end_buttons, &"menu_gallery", func() -> void:
			get_tree().paused = false
			gallery_requested.emit()
			get_tree().change_scene_to_file(gallery_scene))
	_button(_end_buttons, &"menu_credits", func() -> void: _show(_credits))
	_button(_end_buttons, &"menu_quit", func() -> void: get_tree().quit())
	return s


## Show the title card, then the buttons after a pause.
func show_end_screen(title_seconds: float = 3.0, key: StringName = &"") -> void:
	_from_end = true
	_from_title = false
	if key != &"":
		_end_title.text = tr(key)
	pause_allowed = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show(_end)
	_end_buttons.modulate.a = 0.0
	_end_title.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_end_title, "modulate:a", 1.0, 1.5)
	t.tween_interval(title_seconds)
	t.tween_property(_end_buttons, "modulate:a", 1.0, 1.0)


# --- title screen ------------------------------------------------------------

func _build_title() -> Control:
	var s := _screen(0.0)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := _vbox(s)
	_title(v, title_key, 72)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 60)
	v.add_child(spacer)
	_title_box = VBoxContainer.new()
	_title_box.add_theme_constant_override(&"separation", 14)
	v.add_child(_title_box)
	return s


func _build_chapters() -> Control:
	var s := _screen(0.85)
	var v := _vbox(s)
	_title(v, &"menu_chapters", 40)
	_chapter_box = VBoxContainer.new()
	_chapter_box.add_theme_constant_override(&"separation", 10)
	v.add_child(_chapter_box)
	_button(v, &"menu_back", func() -> void: _show(_title_screen))
	return s


func _build_extras() -> Control:
	var s := _screen(0.85)
	var v := _vbox(s)
	_title(v, extras_title_key, 40)
	_extra_box = VBoxContainer.new()
	_extra_box.add_theme_constant_override(&"separation", 10)
	v.add_child(_extra_box)
	_button(v, &"menu_back", func() -> void: _show(_title_screen))
	return s


## The title screen. chapter_keys: one label key per chapter; unlocked: how many can be picked.
## extra_keys / extra_open: an optional extras list (e.g. scenes to replay) and which entries are open
## (a closed one shows as a disabled button); the button appears once any entry is open.
func show_title(chapter_keys: Array[StringName] = [], unlocked: int = 0, extra_keys: Array[StringName] = [], extra_open: Array[bool] = []) -> void:
	_from_title = true
	pause_allowed = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for c: Node in _title_box.get_children():
		c.queue_free()
	if SaveSystem.has_save():
		_button(_title_box, &"menu_continue", func() -> void:
			_hide_all()
			SaveSystem.load_game())
	_button(_title_box, &"menu_new_game", func() -> void:
		_hide_all()
		new_game_requested.emit())
	if not chapter_keys.is_empty() and unlocked > 1:
		_button(_title_box, &"menu_chapters", func() -> void: _show(_chapters))
	if extra_open.has(true):
		_button(_title_box, extras_title_key, func() -> void: _show(_extras))
	for c: Node in _extra_box.get_children():
		c.queue_free()
	for i: int in extra_keys.size():
		var open := i < extra_open.size() and extra_open[i]
		var eb := _button(_extra_box, extra_keys[i] if open else &"menu_extra_locked", func() -> void:
			_hide_all()
			extra_requested.emit(i))
		eb.disabled = not open
	for i: int in mini(title_link_keys.size(), title_link_scenes.size()):
		var path := title_link_scenes[i]
		if ResourceLoader.exists(path):
			_button(_title_box, title_link_keys[i], func() -> void:
				_hide_all()
				get_tree().change_scene_to_file(path))
	_button(_title_box, &"menu_settings", func() -> void: _show(_settings))
	if not control_keys.is_empty():
		_button(_title_box, &"menu_controls", func() -> void: _show(_controls))
	_button(_title_box, &"menu_credits", func() -> void: _show(_credits))
	_button(_title_box, &"menu_quit", func() -> void: get_tree().quit())
	for c: Node in _chapter_box.get_children():
		c.queue_free()
	for i: int in chapter_keys.size():
		var b := _button(_chapter_box, chapter_keys[i], func() -> void:
			_hide_all()
			chapter_requested.emit(i))
		b.disabled = i >= unlocked
	_show(_title_screen)
	_title_screen.modulate.a = 0.0
	create_tween().tween_property(_title_screen, "modulate:a", 1.0, 2.0)

