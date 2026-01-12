class_name JHTaskList
extends Resource
## A set of chores for one level, plus the flag set when all required ones are done.

@export var title_key: StringName = &""
@export var tasks: Array[JHTask] = []
@export var all_done_flag: StringName = &"all_tasks_done"
