extends CanvasLayer
## Developer shortcuts for testing fast (autoload "DevTools"). On in debug runs (the editor build, tests,
## tools/godot.cmd) and in a release build started with `-- --dev-tools`. Never shown to players.
## This is developer-only text, so it is written here and not in the strings table.
##
##   F1          show / hide this list (shown in the top-right corner while dev mode is on)
##   F6          finish what you are looking at (or the mini-game you are in) at once
##   F7          finish the next job on the note
##   F8          game speed: 1x, 2x, 4x, 8x
##   F10         fast walk on / off
##   F11         fly through walls on / off (look where you want to go; W/S to move)
##   Page Up     shift clock +30 minutes      Page Down: straight to the end of the shift
##   (F3 flags and FPS, F5 quick-save, F9 quick-load are in JHDebugOverlay.)
## A game adds its own keys with add_command(), e.g. "start night 3".

const SPEEDS: Array[float] = [1.0, 2.0, 4.0, 8.0]
const FAST_WALK := 3.5

var _speed_i: int = 0
var _fast_walk: bool = false
var _panel: PanelContainer
var _text: Label
var _toast: Label
var _toast_left: float = 0.0
## key (Key, with ctrl/shift) -> [label, Callable]
var _commands: Array[Dictionary] = []


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	# the key list sits in the top-right corner whenever dev mode is on (F1 hides it)
	var corner := Control.new()
	corner.set_anchors_preset(Control.PRESET_FULL_RECT)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.6)
	sb.set_content_margin_all(10)
	_panel.add_theme_stylebox_override(&"panel", sb)
	_text = Label.new()
	_text.add_theme_font_size_override(&"font_size", 15)
	_text.add_theme_color_override(&"font_color", Color(1, 1, 1, 0.85))
	_panel.add_child(_text)
	_panel.visible = enabled()
	corner.add_child(_panel)
	_toast = Label.new()
	_toast.add_theme_font_size_override(&"font_size", 22)
	_toast.add_theme_color_override(&"font_color", Color(1.0, 0.85, 0.3))
	_toast.add_theme_color_override(&"font_shadow_color", Color.BLACK)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-200, 70)
	_toast.custom_minimum_size = Vector2(400, 0)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_toast)
	get_tree().scene_changed.connect(_apply_walk)


func enabled() -> bool:
	return OS.is_debug_build() or OS.get_cmdline_user_args().has("--dev-tools")


## Add a game-specific key. `key` is a Key; ctrl/shift say which modifiers it needs.
func add_command(key: Key, label: String, action: Callable, ctrl: bool = false, shift: bool = false) -> void:
	_commands.append({"key": key, "ctrl": ctrl, "shift": shift, "label": label, "action": action})


func _process(delta: float) -> void:
	if not is_equal_approx(Engine.time_scale, SPEEDS[_speed_i]):
		_speed_i = maxi(SPEEDS.find(Engine.time_scale), 0)  # something else changed the speed (a scene change, a test)
	if _toast_left > 0.0:
		_toast_left -= delta / maxf(Engine.time_scale, 0.01)
		_toast.modulate.a = clampf(_toast_left, 0.0, 1.0)
	if _panel.visible:
		_text.text = _help_text()


func _input(event: InputEvent) -> void:
	if not enabled() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	for c: Dictionary in _commands:
		if k.keycode == c["key"] and k.ctrl_pressed == bool(c["ctrl"]) and k.shift_pressed == bool(c["shift"]):
			show_toast(String(c["label"]))
			(c["action"] as Callable).call()
			get_viewport().set_input_as_handled()
			return
	if k.ctrl_pressed or k.shift_pressed:
		return
	var handled := true
	match k.keycode:
		KEY_F1:
			_panel.visible = not _panel.visible
		KEY_F6:
			finish_target()
		KEY_F7:
			finish_next_job()
		KEY_F8:
			_speed_i = (_speed_i + 1) % SPEEDS.size()
			Engine.time_scale = SPEEDS[_speed_i]
			show_toast("Game speed %dx" % int(SPEEDS[_speed_i]))
		KEY_F10:
			_fast_walk = not _fast_walk
			_apply_walk()
			show_toast("Fast walk " + ("on" if _fast_walk else "off"))
		KEY_F11:
			var p := _player()
			if p != null:
				p.set(&"noclip", not bool(p.get(&"noclip")))
				show_toast("Fly through walls " + ("on" if bool(p.get(&"noclip")) else "off"))
		KEY_PAGEUP:
			clock_forward(30)
		KEY_PAGEDOWN:
			clock_forward(24 * 60)
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


func show_toast(text: String, seconds: float = 2.5) -> void:
	_toast.text = "[DEV] " + text
	_toast_left = seconds


# --- the actions --------------------------------------------------------------------

## Finish the mini-game in progress, or use what the player is looking at as if the hold were done.
func finish_target() -> void:
	var inter := _interactor()
	if inter == null:
		show_toast("Nothing to finish here")
		return
	if bool(inter.get(&"_hold_active")):
		inter.call(&"_finish_hold")
		show_toast("Mini-game finished")
		return
	var t: Variant = inter.get(&"target")
	if t is JHInteractable:
		var it := t as JHInteractable
		if it.is_available(inter.call(&"carried_tag")):
			inter.call(&"use_interactable", it)
			show_toast("Done: " + it.prompt_text())
			return
		show_toast("Can't do that yet (missing item or story step)")
		return
	show_toast("Look at something you can use first")


## Mark the first unfinished job on the note as done (sets its flags and counters).
func finish_next_job() -> void:
	var tracker := get_tree().get_first_node_in_group(&"jh_task_tracker")
	if tracker == null:
		show_toast("No jobs in this scene")
		return
	for entry: Dictionary in tracker.call(&"visible_tasks"):
		var t := entry["task"] as JHTask
		if bool(entry["done"]) or not t.is_active():
			continue
		for f: String in t.done_flags:
			Story.set_flag(StringName(f), true)
		for c: Variant in t.done_counts:
			while Story.count(StringName(str(c))) < int(t.done_counts[c]):
				Story.add_count(StringName(str(c)))
		show_toast("Job done: " + tr(t.title_key))
		return
	show_toast("All jobs on the note are done")


func clock_forward(minutes_ahead: int) -> void:
	var clocks: Array[Node] = get_tree().root.find_children("*", "Node", true, false).filter(func(n: Node) -> bool: return n is JHShiftClock)
	if clocks.is_empty():
		show_toast("No shift clock here (it starts after clocking in)")
		return
	var c := clocks[0] as JHShiftClock
	if c.minutes < 0.0:
		show_toast("Clock in first")
		return
	var m := mini(int(c.minutes) + minutes_ahead, c._to_min(c.end_time))
	c.jump_to("%02d:%02d" % [(m / 60) % 24, m % 60])
	show_toast("Clock: %02d:%02d" % [(m / 60) % 24, m % 60])


func _apply_walk() -> void:
	var p := _player()
	if p == null:
		return
	if not p.has_meta(&"dev_base_speed"):
		p.set_meta(&"dev_base_speed", p.get(&"walk_speed"))
	p.set(&"walk_speed", float(p.get_meta(&"dev_base_speed")) * (FAST_WALK if _fast_walk else 1.0))


func _player() -> Node:
	return get_tree().get_first_node_in_group(&"player")


func _interactor() -> Node:
	var p := _player()
	return p.get(&"interactor") if p != null else null


func _help_text() -> String:
	var p := _player()
	var lines := PackedStringArray([
		"DEV MODE   (F1 hides this)",
		"F6   finish what you look at / the mini-game you're in",
		"F7   finish the next job on the note",
		"F8   game speed   now %dx" % int(SPEEDS[_speed_i]),
		"F10  fast walk   %s" % ("ON" if _fast_walk else "off"),
		"F11  fly through walls   %s" % ("ON" if p != null and bool(p.get(&"noclip")) else "off"),
		"PgUp clock +30 min     PgDn end of shift",
		"F3   flags + FPS     F5 quick-save     F9 quick-load",
	])
	for c: Dictionary in _commands:
		var keyname := OS.get_keycode_string(c["key"])
		if bool(c["shift"]):
			keyname = "Shift+" + keyname
		if bool(c["ctrl"]):
			keyname = "Ctrl+" + keyname
		lines.append("%s   %s" % [keyname, c["label"]])
	return "\n".join(lines)
