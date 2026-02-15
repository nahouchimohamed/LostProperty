class_name JHRadio
extends Node3D
## A radio the player can switch on and off. It plays its tracks one after another with a moment of
## static between them. Later a story beat can cut in with something else (a news bulletin): call
## interrupt(), or send EventBus.event(&"radio_interrupt", {"stream": AudioStream}). The music comes
## back afterwards. Put a JHInteractable somewhere under it: using it switches the radio on or off.

signal switched(on: bool)

@export var tracks: Array[AudioStream] = []
## Played between tracks and around an interruption.
@export var static_sound: AudioStream
@export var start_on: bool = false
@export_range(-40.0, 12.0, 0.5) var volume_db: float = -8.0
@export var unit_size: float = 3.0
## Flag kept equal to "the radio is on".
@export var on_flag: StringName = &"radio_on"
@export var on_prompt_key: StringName = &"prompt_radio_off"
@export var off_prompt_key: StringName = &"prompt_radio_on"
@export var switch_sound: AudioStream

var is_on: bool = false
var _player: AudioStreamPlayer3D
var _fx: AudioStreamPlayer3D
var _track: int = 0
var _resume_at: float = 0.0
var _interrupting: bool = false
var _queue: Array[AudioStream] = []
var _use: JHInteractable


func _ready() -> void:
	_player = _make("Music")
	_fx = _make("Static")
	_fx.volume_db = volume_db - 6.0
	_player.finished.connect(_on_finished)
	for c: Node in find_children("*", "JHInteractable", true, false):
		_use = c as JHInteractable
		_use.used.connect(func(_a: Node) -> void: toggle())
		break
	EventBus.event.connect(_on_event)
	_track = randi() % maxi(tracks.size(), 1)
	if start_on:
		set_on(true)
	else:
		_update_prompt()


func _make(nm: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = nm
	p.volume_db = volume_db
	p.unit_size = unit_size
	p.max_distance = 30.0
	p.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	add_child(p)
	return p


func toggle() -> void:
	set_on(not is_on)


func set_on(on: bool) -> void:
	if on == is_on:
		return
	is_on = on
	if switch_sound != null:
		_fx.stream = switch_sound
		_fx.play()
	if on:
		_play_static_then(_next_stream())
	else:
		_player.stop()
		_queue.clear()
		_interrupting = false
	if on_flag != &"":
		if on:
			Story.set_flag(on_flag, true)
		else:
			Story.clear_flag(on_flag)
	_update_prompt()
	switched.emit(on)


## Cut into the music with `stream` (news, a voice). If the radio is off it switches on for it.
func interrupt(stream: AudioStream) -> void:
	if stream == null:
		return
	if not is_on:
		set_on(true)
	if not _interrupting and _player.playing:
		_resume_at = _player.get_playback_position()
	_interrupting = true
	_player.stop()
	_play_static_then(stream)


func now_playing() -> AudioStream:
	return _player.stream if _player.playing else null


func _next_stream() -> AudioStream:
	if tracks.is_empty():
		return null
	var s := tracks[_track % tracks.size()]
	return s


func _play_static_then(s: AudioStream) -> void:
	if static_sound != null:
		_fx.stream = static_sound
		_fx.play()
		get_tree().create_timer(0.7).timeout.connect(func() -> void:
			_fx.stop()
			_start(s))
	else:
		_start(s)


func _start(s: AudioStream) -> void:
	if not is_on or s == null:
		return
	_player.stream = s
	var from := 0.0
	if not _interrupting and _resume_at > 0.0 and s == _next_stream():
		from = _resume_at
		_resume_at = 0.0
	_player.play(from)


func _on_finished() -> void:
	if not is_on:
		return
	if _interrupting:
		_interrupting = false
		_play_static_then(_next_stream())  # back to the song that was cut off
		return
	_track += 1
	_resume_at = 0.0
	_play_static_then(_next_stream())


func _on_event(id: StringName, data: Dictionary) -> void:
	if id == &"radio_interrupt" and data.get("stream") is AudioStream:
		interrupt(data["stream"])


func _update_prompt() -> void:
	if _use != null:
		_use.prompt_key = on_prompt_key if is_on else off_prompt_key

