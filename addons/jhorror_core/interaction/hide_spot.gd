class_name JHHideSpot
extends Node3D
## A place to hide (a locker, under a bed). Use its interactable (a JHInteractable child, found by
## itself) to get in: the player is put at the "Inside" child marker, can only look around a little,
## and is marked hidden (meta "hidden", read by JHNoiseHunter). Use again (interact) to come out at the
## "Out" child marker. Sounds for getting in and out are optional.

signal entered
signal left

@export var look_limit_deg: float = 35.0
@export var enter_sound: AudioStream
@export var exit_sound: AudioStream

var inside: bool = false
var _player: JHPlayer
var _yaw0: float = 0.0
var _sfx: AudioStreamPlayer3D
var _cool: float = 0.0


func _ready() -> void:
	add_to_group(&"hide_spot")
	_sfx = AudioStreamPlayer3D.new()
	_sfx.bus = &"SFX"
	_sfx.unit_size = 3.0
	add_child(_sfx)
	for c: Node in find_children("*", "", true, false):
		if c is JHInteractable:
			(c as JHInteractable).used.connect(func(_a: Node) -> void: _toggle())


func _toggle() -> void:
	if _cool > 0.0:
		return
	_cool = 0.4
	if inside:
		_leave()
	else:
		_enter()


func _enter() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as JHPlayer
	var m := get_node_or_null("Inside") as Node3D
	if _player == null or m == null:
		return
	inside = true
	_player.drop_carried()
	_player.teleport_to(m.global_transform)
	_yaw0 = _player.rotation.y
	_player.controls_enabled = false
	_player.look_only = true
	_player.set_meta(&"hidden", true)
	_play(enter_sound)
	entered.emit()


## Come out (also used by a level that needs the player out, e.g. after being caught).
func _leave() -> void:
	if not inside:
		return
	inside = false
	var m := get_node_or_null("Out") as Node3D
	if m != null:
		_player.teleport_to(m.global_transform)
	_player.look_only = false
	_player.controls_enabled = true
	_player.set_meta(&"hidden", false)
	_play(exit_sound)
	left.emit()


func force_out() -> void:
	_leave()


func _play(s: AudioStream) -> void:
	if s != null:
		_sfx.stream = s
		_sfx.play()


func _process(delta: float) -> void:
	_cool = maxf(_cool - delta, 0.0)
	if not inside or _player == null:
		return
	# only a narrow look through the slats
	var lim := deg_to_rad(look_limit_deg)
	_player.rotation.y = _yaw0 + clampf(wrapf(_player.rotation.y - _yaw0, -PI, PI), -lim, lim)


func _unhandled_input(event: InputEvent) -> void:
	if inside and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		_toggle()
