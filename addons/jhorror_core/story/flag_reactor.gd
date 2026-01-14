class_name JHFlagReactor
extends Node
## Makes its parent react to a story flag, with no code: show/hide nodes, play a sound,
## start/stop an AnimationPlayer animation, or call a method. Re-applied after loading a save,
## so the room always matches the story state.

## The reaction is "on" while all these flags are set.
@export var when_flags: PackedStringArray = []
## ...and none of these are set.
@export var unless_flags: PackedStringArray = []
## Or react to an EventBus event (one-shot: plays sound / calls method, no on/off state).
@export var on_event: StringName = &""

@export_group("While on")
@export var show_nodes: Array[NodePath] = []
@export var hide_nodes: Array[NodePath] = []
## Method on the parent called with true/false when the state changes (and after load).
@export var call_method: StringName = &""

@export_group("When it turns on")
@export var sound: AudioStream
@export var sound_bus: StringName = &"SFX"
@export_range(-30.0, 12.0, 0.5) var volume_db: float = 0.0
## Loop the sound while on (stops when off).
@export var loop_while_on: bool = false

var _on: bool = false
var _first: bool = true
var _player: AudioStreamPlayer3D


func _ready() -> void:
	if sound != null:
		_player = AudioStreamPlayer3D.new()
		_player.stream = sound
		_player.bus = sound_bus
		_player.volume_db = volume_db
		_player.unit_size = 3.0
		add_child(_player)
		if loop_while_on:
			_player.finished.connect(func() -> void:
				if _on:
					_player.play())
	if when_flags.size() > 0 or unless_flags.size() > 0:
		EventBus.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _evaluate(false))
		EventBus.state_loaded.connect(func() -> void: _evaluate(true))
		_evaluate.call_deferred(true)
	if on_event != &"":
		EventBus.event.connect(_on_event)


func _on_event(id: StringName, _d: Dictionary) -> void:
	if id != on_event:
		return
	if _player != null:
		_player.play()
	if call_method != &"" and get_parent().has_method(call_method):
		get_parent().call(call_method, true)


func _evaluate(silent: bool) -> void:
	var on := Story.has_all(when_flags) and Story.has_none(unless_flags)
	if on == _on and not _first and not silent:
		return
	var turned_on := on and (not _on or _first)
	_on = on
	_first = false
	for p: NodePath in show_nodes:
		var n := get_node_or_null(p)
		if n != null:
			n.set(&"visible", on)
	for p: NodePath in hide_nodes:
		var n := get_node_or_null(p)
		if n != null:
			n.set(&"visible", not on)
	if call_method != &"" and get_parent().has_method(call_method):
		get_parent().call(call_method, on)
	if _player != null and _player.is_inside_tree():
		if on and turned_on and (not silent or loop_while_on):
			_player.play()
		elif not on and loop_while_on:
			_player.stop()
