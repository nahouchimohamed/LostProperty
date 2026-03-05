class_name JHFlagGate
extends Node3D
## Shows its children only while the story flags allow it: every flag in show_if_all is set and none
## in hide_if_any. While hidden it is also disabled, so bodies and interactables inside stop working.
## Use it for things that change between nights or after a story moment (a cup that appears, a door
## that stands open). Re-checks whenever a flag changes.

@export var show_if_all: PackedStringArray = []
@export var hide_if_any: PackedStringArray = []

var _shown: bool = true


func _ready() -> void:
	EventBus.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _apply())
	EventBus.state_loaded.connect(_apply)
	_apply()
	# levels set their flags in their own _ready, after ours: check again once the frame settles
	_apply.call_deferred()


func should_show() -> bool:
	return Story.has_all(show_if_all) and Story.has_none(hide_if_any)


func _apply() -> void:
	var on := should_show()
	if on == _shown and is_inside_tree():
		if visible == on:
			return
	_shown = on
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
