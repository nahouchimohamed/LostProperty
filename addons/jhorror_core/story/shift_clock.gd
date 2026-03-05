class_name JHShiftClock
extends Node
## A work shift's clock in game minutes (e.g. 22:00 to 06:00). It starts when start_flag is set and
## runs at minutes_per_second. At each time in `marks` it sets that flag (story beats wait for them);
## at each time in `holds` it stops until that flag is set, so the night cannot run out before the
## player has done what it needs. The time is kept in the story flag "clock_min" (minutes after
## midnight of the first day, so 01:30 is 1530) and shown on the task note by the HUD.

@export var start_flag: StringName = &"clocked_in"
@export var start_time: String = "22:00"
@export var end_time: String = "06:00"
@export_range(0.05, 30.0, 0.05) var minutes_per_second: float = 0.55
## "HH:MM" -> flag set when the clock reaches it.
@export var marks: Dictionary = {}
## "HH:MM" -> flag needed to go past it.
@export var holds: Dictionary = {}
## Set when end_time is reached.
@export var end_flag: StringName = &"shift_over"

var minutes: float = -1.0


static func parse(hhmm: String, after: int = 0) -> int:
	var p := hhmm.split(":")
	var m := int(p[0]) * 60 + int(p[1])
	while m < after:
		m += 1440
	return m


static func format(total: int) -> String:
	var m := total % 1440
	return "%02d:%02d" % [m / 60, m % 60]


func _ready() -> void:
	EventBus.state_loaded.connect(_on_loaded)


func _on_loaded() -> void:
	minutes = float(Story.get_flag(&"clock_min", -1))


func _start_min() -> int:
	return parse(start_time)


func _to_min(hhmm: String) -> int:
	return parse(hhmm, _start_min())


func _process(delta: float) -> void:
	if minutes < 0.0:
		if not Story.has(start_flag):
			return
		minutes = float(Story.get_flag(&"clock_min", _start_min()))
	var end := _to_min(end_time)
	if minutes >= end:
		return
	var next := minutes + delta * minutes_per_second
	# stop at a hold whose flag is not set yet
	for k: Variant in holds:
		var h := _to_min(str(k))
		if minutes <= h and next > h and not Story.has(StringName(str(holds[k]))):
			next = float(h)
	var before := int(minutes)
	minutes = minf(next, float(end))
	if int(minutes) != before:
		Story.set_flag(&"clock_min", int(minutes))
		for k: Variant in marks:
			var t := _to_min(str(k))
			if before < t and int(minutes) >= t:
				Story.set_flag(StringName(str(marks[k])), true)
		if int(minutes) >= end and end_flag != &"":
			Story.set_flag(end_flag, true)


## Jump straight to a time (tests, debug, story skips). Marks passed on the way are set.
func jump_to(hhmm: String) -> void:
	if minutes < 0.0:
		minutes = float(_start_min())
	var target := _to_min(hhmm)
	var before := int(minutes)
	minutes = float(target)
	Story.set_flag(&"clock_min", target)
	for k: Variant in marks:
		var t := _to_min(str(k))
		if before < t and target >= t:
			Story.set_flag(StringName(str(marks[k])), true)
	if target >= _to_min(end_time) and end_flag != &"":
		Story.set_flag(end_flag, true)
