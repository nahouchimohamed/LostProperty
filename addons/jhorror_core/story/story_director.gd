class_name JHStoryDirector
extends Node
## Fires JHStoryBeat resources once each when their conditions are met. One per level.

signal beat_fired(id: StringName)

@export var beats: Array[JHStoryBeat] = []

var _pending: Dictionary = {}  # id -> fire time (game seconds)


func _ready() -> void:
	add_to_group(&"jh_story_director")
	EventBus.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _check(&""))
	EventBus.event.connect(func(id: StringName, _d: Dictionary) -> void: _check(id))
	EventBus.state_loaded.connect(func() -> void: _pending.clear(); _check(&""))
	_check.call_deferred(&"")


static func fired_flag(id: StringName) -> StringName:
	return StringName("beat:%s" % id)


func _gap_ok(b: JHStoryBeat) -> bool:
	for other: String in b.gap_after:
		if Story.seconds_since(fired_flag(StringName(other))) < b.min_gap_seconds:
			return false
	return true


func _conditions_ok(b: JHStoryBeat) -> bool:
	return not Story.has(fired_flag(b.id)) and Story.has_all(b.require_flags) and Story.has_none(b.forbid_flags)


func _check(event_id: StringName) -> void:
	for b: JHStoryBeat in beats:
		if _pending.has(b.id) or not _conditions_ok(b):
			continue
		if b.trigger_event != &"" and b.trigger_event != event_id:
			continue
		if not _gap_ok(b):
			if b.wait_for_gap and b.trigger_event == &"":
				_pending[b.id] = -1.0  # re-check every frame until the gap passes
			continue
		_pending[b.id] = Story.now() + b.delay_seconds


func _process(_delta: float) -> void:
	if _pending.is_empty():
		return
	for id: StringName in _pending.keys():
		var b := _find(id)
		if b == null or not _conditions_ok(b):
			_pending.erase(id)
			continue
		var t: float = _pending[id]
		if t < 0.0:
			if _gap_ok(b):
				_pending[id] = Story.now() + b.delay_seconds
			continue
		if Story.now() >= t:
			if not _gap_ok(b):
				_pending[id] = -1.0
				continue
			_pending.erase(id)
			fire(b)


func _find(id: StringName) -> JHStoryBeat:
	for b: JHStoryBeat in beats:
		if b.id == id:
			return b
	return null


func fire(b: JHStoryBeat) -> void:
	Story.set_flag(fired_flag(b.id), true)
	for f: String in b.set_flags:
		Story.set_flag(StringName(f), true)
	for line: Resource in b.lines:
		EventBus.line_requested.emit(line)
	for e: String in b.emit_events:
		EventBus.event.emit(StringName(e), {"beat": b.id})
	if b.choice != null:
		EventBus.choice_requested.emit(b.choice)
	beat_fired.emit(b.id)
