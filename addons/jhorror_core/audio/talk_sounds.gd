class_name JHTalkSounds
extends Node
## Plays a character's murmur voice (JHVoice) while their line is on screen, so people make
## a sound when they talk without any recorded or synthesised words. Lines with a human
## recording (JHVoiceFiles) are left alone. Add one to a level and list the voices.

@export var voices: Array[JHVoice] = []
@export var bus: StringName = &"Voice"

var _player: AudioStreamPlayer
var _phone_filter: int = -1
var _gen: int = 0
var _last: Dictionary = {}  # speaker -> index of the clip played last


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = bus
	add_child(_player)
	EventBus.line_started.connect(_on_line)


func voice_for(speaker: StringName) -> JHVoice:
	for v: JHVoice in voices:
		if v != null and v.speaker_key == speaker and not v.clips.is_empty():
			return v
	return null


## True while a murmur is playing (used by tests).
func is_talking() -> bool:
	return _player != null and _player.playing


func _on_line(line: Resource, duration: float) -> void:
	var l := line as JHDialogueLine
	if l == null or l.style == JHDialogueLine.Style.THOUGHT or JHVoiceFiles.has_voice(l):
		return
	var v := voice_for(l.speaker_key)
	if v == null:
		return
	_gen += 1
	_talk(v, duration * v.talk_share, _gen)


func _talk(v: JHVoice, seconds: float, gen: int) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	_player.volume_db = v.volume_db - (6.0 if v.phone else 0.0)
	while gen == _gen and Time.get_ticks_msec() < end and is_inside_tree():
		_player.stream = v.clips[_pick(v)]
		_player.pitch_scale = randf_range(v.pitch_min, v.pitch_max) * (1.08 if v.phone else 1.0)
		_player.play()
		var left := (end - Time.get_ticks_msec()) / 1000.0
		var len := _player.stream.get_length()
		await get_tree().create_timer(minf(len, maxf(left, 0.05)), false).timeout
		if gen != _gen:
			return
		if Time.get_ticks_msec() >= end:
			break
		if v.gap > 0.0:
			await get_tree().create_timer(v.gap, false).timeout
	if gen == _gen:
		# fade the last clip out instead of cutting it
		var tw := create_tween()
		tw.tween_property(_player, "volume_db", -40.0, 0.15)
		tw.tween_callback(_player.stop)


func _pick(v: JHVoice) -> int:
	var n := v.clips.size()
	if n == 1:
		return 0
	var last: int = _last.get(v.speaker_key, -1)
	var i := randi() % n
	if i == last:
		i = (i + 1) % n
	_last[v.speaker_key] = i
	return i
