extends Node
## Player settings (autoload "Settings"). Saved to user://settings.cfg.

signal changed(key: StringName)

const PATH := "user://settings.cfg"
const DEFAULTS := {
	&"mouse_sensitivity": 1.0,
	&"invert_y": false,
	&"fov": 70.0,
	&"brightness": 1.0,
	&"vol_master": 0.9,
	&"vol_sfx": 1.0,
	&"vol_ambience": 1.0,
	&"vol_voice": 1.0,
	&"vol_ui": 0.8,
	&"retro_preset": 1,  # 0 Clean, 1 Retro, 2 Heavy VHS
	&"quality": 1,  # 0 Low, 1 High
	&"head_bob": true,
	&"objective_hints": true,
	&"subtitle_size": 1,  # 0 small, 1 medium, 2 large
	&"window_mode": 0,  # 0 windowed, 1 fullscreen, 2 borderless
	&"hold_toggle": false,  # false = hold, true = toggle (press once to start/stop holding)
}

var _values: Dictionary = {}


func _ready() -> void:
	# the default keys exist from the first frame, so menus work before any player is spawned
	JHInputDefaults.ensure_actions()
	_values = DEFAULTS.duplicate()
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for k: StringName in DEFAULTS:
			_values[k] = cf.get_value("settings", String(k), DEFAULTS[k])
	apply_all()


func get_value(key: StringName) -> Variant:
	return _values.get(key, DEFAULTS.get(key))


func set_value(key: StringName, value: Variant) -> void:
	_values[key] = value
	_apply(key)
	changed.emit(key)
	save()


func save() -> void:
	var cf := ConfigFile.new()
	for k: StringName in _values:
		cf.set_value("settings", String(k), _values[k])
	cf.save(PATH)


func apply_all() -> void:
	for k: StringName in _values:
		_apply(k)


func _apply(key: StringName) -> void:
	match key:
		&"vol_master":
			_set_bus("Master", get_value(key))
		&"vol_sfx":
			_set_bus("SFX", get_value(key))
		&"vol_ambience":
			_set_bus("Ambience", get_value(key))
		&"vol_voice":
			_set_bus("Voice", get_value(key))
		&"vol_ui":
			_set_bus("UI", get_value(key))
		&"window_mode":
			if DisplayServer.get_name() == "headless":
				return
			match int(get_value(key)):
				1:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
				2:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
				_:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _set_bus(bus_name: String, linear: float) -> void:
	var i := AudioServer.get_bus_index(bus_name)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(float(linear), 0.0001)))
	AudioServer.set_bus_mute(i, float(linear) <= 0.001)
