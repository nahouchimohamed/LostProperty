class_name JHJobDraw
extends Node
## Picks tonight's jobs from a pool so no two nights feel the same. When start_flag is set (or at
## once if it is empty) it
## draws draw_count of the task list's pooled tasks at random and sets "job:<id>" for each.
## Objects for a job should require that flag. For jobs left out, skip_flags[id] are set so their
## mess never shows (e.g. "dirt0_clean"). If any job flag is already set (a save, a test, a story
## night that fixes its jobs) nothing is drawn.

@export var task_list: JHTaskList
@export var start_flag: StringName = &"shift_started"
@export_range(1, 12) var draw_count: int = 3
## Job id -> flags to set when that job is NOT drawn tonight.
@export var skip_flags: Dictionary = {}
## Jobs every night has, whatever is drawn.
@export var always: PackedStringArray = []
## If any of these flags is set when the draw happens, no job is drawn (a night with no chores);
## every left-out job's skip_flags are still set.
@export var skip_if_flags: PackedStringArray = []


func _ready() -> void:
	EventBus.flag_changed.connect(_on_flag)
	# no start flag: tonight's jobs are drawn as soon as the level starts
	if start_flag == &"" or Story.has(start_flag):
		draw.call_deferred()


func _on_flag(flag: StringName, value: Variant) -> void:
	if flag == start_flag and bool(value):
		draw()


func pool() -> Array[StringName]:
	var out: Array[StringName] = []
	if task_list == null:
		return out
	for t: JHTask in task_list.tasks:
		if t.pooled:
			out.append(t.id)
	return out


func drawn() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in pool():
		if Story.has(StringName("job:%s" % id)):
			out.append(id)
	return out


func draw() -> void:
	var ids := pool()
	if not drawn().is_empty() or ids.is_empty():
		return
	var picks: Array[StringName] = []
	if not Story.has_none(skip_if_flags):
		for id: StringName in ids:
			for f: String in skip_flags.get(String(id), skip_flags.get(id, PackedStringArray())):
				Story.set_flag(StringName(f), true)
		EventBus.objectives_changed.emit()
		return
	for a: String in always:
		if StringName(a) in ids:
			picks.append(StringName(a))
	var rest := ids.filter(func(i: StringName) -> bool: return not (i in picks))
	rest.shuffle()
	while picks.size() < draw_count and not rest.is_empty():
		picks.append(rest.pop_back())
	for id: StringName in ids:
		if id in picks:
			Story.set_flag(StringName("job:%s" % id), true)
		else:
			for f: String in skip_flags.get(String(id), skip_flags.get(id, PackedStringArray())):
				Story.set_flag(StringName(f), true)
	EventBus.objectives_changed.emit()
