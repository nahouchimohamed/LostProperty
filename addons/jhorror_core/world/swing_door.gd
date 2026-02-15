class_name JHSwingDoor
extends Node3D
## A hinged door. This node is the hinge: everything under it (the leaf's visuals, its collision
## body and its use body with a JHInteractable) turns with it. Using the door opens or closes it.
## Optional flags say whether it is open, so story beats and saves can react.

@export_range(-170.0, 170.0, 1.0) var open_angle_deg: float = -95.0
@export_range(0.1, 3.0, 0.05) var swing_seconds: float = 0.7
@export var start_open: bool = false
@export var open_prompt_key: StringName = &"prompt_open_door"
@export var close_prompt_key: StringName = &"prompt_close_door"
@export var open_sound: AudioStream
@export var close_sound: AudioStream
@export_range(-30.0, 12.0, 0.5) var volume_db: float = -4.0
## Set while the door is open (empty: none).
@export var open_flag: StringName = &""

var is_open: bool = false
var _closed_yaw: float
var _tween: Tween
var _player: AudioStreamPlayer3D
var _use: JHInteractable


func _ready() -> void:
	_closed_yaw = rotation.y
	_player = AudioStreamPlayer3D.new()
	_player.bus = &"SFX"
	_player.volume_db = volume_db
	add_child(_player)
	for c: Node in find_children("*", "", true, false):
		if c is JHInteractable:
			_use = c as JHInteractable
			_use.used.connect(func(_a: Node) -> void: toggle())
			break
	_apply(start_open, true)


func toggle() -> void:
	_apply(not is_open, false)


func set_open(open: bool) -> void:
	_apply(open, false)


func _apply(open: bool, instant: bool) -> void:
	is_open = open
	var target := _closed_yaw + (deg_to_rad(open_angle_deg) if open else 0.0)
	if _tween != null:
		_tween.kill()
	if instant:
		rotation.y = target
	else:
		_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.tween_property(self, "rotation:y", target, swing_seconds)
		var snd := open_sound if open else close_sound
		if snd != null:
			_player.stream = snd
			_player.play()
	if _use != null:
		_use.prompt_key = close_prompt_key if open else open_prompt_key
	if open_flag != &"":
		if open:
			Story.set_flag(open_flag)
		else:
			Story.clear_flag(open_flag)
