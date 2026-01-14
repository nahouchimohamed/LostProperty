class_name JHFlagTimer
extends Node
## "When flag A is set, wait N seconds, then set flag B" (kettle boils, noodles are ready).
## Optionally shows a thought and plays a sound when it finishes. Survives save/load: if A is
## set and B is not, the wait starts again after loading.

@export var start_flag: StringName = &""
@export var done_flag: StringName = &""
@export_range(0.5, 600.0, 0.5) var seconds: float = 10.0
@export var thought_key: StringName = &""
@export var done_sound: AudioStream

var _remaining: float = -1.0
var _sfx: AudioStreamPlayer3D


func _ready() -> void:
	EventBus.flag_changed.connect(_on_flag)
	EventBus.state_loaded.connect(_check)
	if done_sound != null:
		_sfx = AudioStreamPlayer3D.new()
		_sfx.stream = done_sound
		_sfx.bus = &"SFX"
		add_child(_sfx)
	_check.call_deferred()


func _on_flag(flag: StringName, _v: Variant) -> void:
	if flag == start_flag:
		_check()


func _check() -> void:
	if Story.has(start_flag) and not Story.has(done_flag):
		if _remaining < 0.0:
			_remaining = seconds
	else:
		_remaining = -1.0


func _process(delta: float) -> void:
	if _remaining < 0.0:
		return
	_remaining -= delta
	if _remaining <= 0.0:
		_remaining = -1.0
		finish()


func finish() -> void:
	Story.set_flag(done_flag, true)
	if thought_key != &"":
		EventBus.thought_requested.emit(thought_key, 3.0)
	if _sfx != null:
		_sfx.play()
