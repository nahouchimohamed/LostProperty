class_name JHTaskTracker
extends Node
## Watches story flags and marks tasks complete. Sets "task:<id>" when a task is done and
## task_list.all_done_flag when all required tasks are done. Add one per level.

@export var task_list: JHTaskList

var _done: Dictionary = {}


func _ready() -> void:
	add_to_group(&"jh_task_tracker")
	EventBus.flag_changed.connect(_on_flag_changed)
	EventBus.state_loaded.connect(refresh)
	refresh.call_deferred()


func _on_flag_changed(flag: StringName, _v: Variant) -> void:
	if String(flag).begins_with("task:"):
		return
	refresh()


func refresh() -> void:
	if task_list == null:
		return
	var changed := false
	var all_done := true
	for t: JHTask in task_list.tasks:
		var done := t.is_done()
		if done and not _done.get(t.id, false):
			_done[t.id] = true
			changed = true
			if not Story.has(StringName("task:%s" % t.id)):
				Story.set_flag(StringName("task:%s" % t.id), true)
				EventBus.task_completed.emit(t.id)
		elif not done and _done.get(t.id, false):
			_done[t.id] = false
			changed = true
		if not done and not t.optional and t.is_active():
			all_done = false
	if all_done and not Story.has(task_list.all_done_flag):
		Story.set_flag(task_list.all_done_flag, true)
	if changed:
		EventBus.objectives_changed.emit()


## Visible tasks in order, for the note UI: [{task, done}]
func visible_tasks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if task_list == null:
		return out
	var list := task_list.tasks.duplicate()
	list.sort_custom(func(a: JHTask, b: JHTask) -> bool: return a.order < b.order)
	for t: JHTask in list:
		if t.is_visible_now():
			out.append({"task": t, "done": t.is_done()})
	return out
