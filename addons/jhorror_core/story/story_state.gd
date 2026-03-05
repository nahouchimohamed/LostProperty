extends Node
## Story flags and counters (autoload "Story"). Everything that must survive saving lives here.
## Flags are StringName -> Variant (usually bool or int). Setting a flag emits EventBus.flag_changed.

var _flags: Dictionary = {}
var _set_time: Dictionary = {}  # flag -> seconds (game time) when it was last set


func set_flag(flag: StringName, value: Variant = true) -> void:
	if _flags.get(flag) == value:
		return
	_flags[flag] = value
	_set_time[flag] = now()
	EventBus.flag_changed.emit(flag, value)


func clear_flag(flag: StringName) -> void:
	if not _flags.has(flag):
		return
	_flags.erase(flag)
	_set_time.erase(flag)
	EventBus.flag_changed.emit(flag, null)


func get_flag(flag: StringName, default: Variant = null) -> Variant:
	return _flags.get(flag, default)


## True if the flag exists and is truthy (non-zero, non-false).
func has(flag: StringName) -> bool:
	var v: Variant = _flags.get(flag)
	if v == null:
		return false
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	return true


func add_count(flag: StringName, amount: int = 1) -> int:
	var v := int(_flags.get(flag, 0)) + amount
	set_flag(flag, v)
	return v


func count(flag: StringName) -> int:
	return int(_flags.get(flag, 0))


## All flags in the list are truthy.
func has_all(flags: PackedStringArray) -> bool:
	for f: String in flags:
		if not has(StringName(f)):
			return false
	return true


## None of the flags in the list are truthy.
func has_none(flags: PackedStringArray) -> bool:
	for f: String in flags:
		if has(StringName(f)):
			return false
	return true


## Seconds since the flag was set, or INF if never set.
func seconds_since(flag: StringName) -> float:
	if not _set_time.has(flag):
		return INF
	return now() - float(_set_time[flag])


func now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Flags that start with this survive reset(): progress that belongs to the whole playthrough
## (which night it is, names learned, calls answered), not to one level.
const RUN_PREFIX := "run_"


## Clears the level's flags (a level calls this when it starts or restarts). Run flags are kept.
func reset() -> void:
	for k: StringName in _flags.keys():
		if not String(k).begins_with(RUN_PREFIX):
			_flags.erase(k)
			_set_time.erase(k)


## Clears everything, run flags too: a brand new playthrough.
func new_game() -> void:
	_flags.clear()
	_set_time.clear()


func to_dict() -> Dictionary:
	var ages := {}
	for k: StringName in _set_time:
		ages[String(k)] = now() - float(_set_time[k])
	var flags := {}
	for k: StringName in _flags:
		flags[String(k)] = _flags[k]
	return {"flags": flags, "ages": ages}


func from_dict(d: Dictionary) -> void:
	new_game()
	var flags: Dictionary = d.get("flags", {})
	var ages: Dictionary = d.get("ages", {})
	for k: String in flags:
		_flags[StringName(k)] = flags[k]
		_set_time[StringName(k)] = now() - float(ages.get(k, 0.0))
