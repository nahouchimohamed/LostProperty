class_name JHScareDirector
extends Node
## Thin scare director: fires each JHScare once, never two close together
## (min_quiet_seconds between scares), and sets "scare:<id>" when one fires.

signal scare_fired(id: StringName)

@export var scares: Array[JHScare] = []
@export_range(0.0, 600.0, 1.0) var min_quiet_seconds: float = 45.0

var _last_time: float = -INF


func _ready() -> void:
	EventBus.event.connect(func(id: StringName, _d: Dictionary) -> void: _check(id))
	EventBus.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _check(&""))


func _check(event_id: StringName) -> void:
	if Story.now() - _last_time < min_quiet_seconds:
		return
	for s: JHScare in scares:
		if Story.has(StringName("scare:%s" % s.id)) or not Story.has_all(s.require_flags):
			continue
		if s.trigger_event != &"" and s.trigger_event != event_id:
			continue
		fire(s)
		return


func fire(s: JHScare) -> void:
	_last_time = Story.now()
	Story.set_flag(StringName("scare:%s" % s.id), true)
	if s.sound != null:
		var p := AudioStreamPlayer3D.new()
		p.stream = s.sound
		p.bus = &"SFX"
		p.volume_db = s.volume_db
		var where: Node3D = null
		if s.at_marker != &"":
			where = get_tree().current_scene.find_child(String(s.at_marker), true, false) as Node3D
		if where == null:
			where = get_tree().get_first_node_in_group(&"player") as Node3D
		if where != null:
			where.add_child(p)
			p.play()
			p.finished.connect(p.queue_free)
	for line: Resource in s.lines:
		EventBus.line_requested.emit(line)
	if s.emit_event != &"":
		EventBus.event.emit(s.emit_event, {"scare": s.id})
	scare_fired.emit(s.id)
