class_name JHPlayer
extends CharacterBody3D
## First-person walker: slow natural walk, mouse/gamepad look, optional head movement,
## interaction (Interactor under the camera), footsteps and a phone light.
## Body origin is at the feet. The Head node holds the camera at eye height.

@export_group("Movement")
@export var walk_speed: float = 1.45
@export var acceleration: float = 9.0
@export var deceleration: float = 12.0
## Running (the "sprint" action, Shift): 0 = this level does not allow it. Running uses up breath
## (`stamina_seconds` of it), which comes back while walking or standing.
@export var sprint_speed: float = 0.0
@export var stamina_seconds: float = 4.0
@export var stamina_recover: float = 0.5

@export_group("Look")
@export var mouse_sensitivity: float = 0.0022
@export var pad_look_speed: float = 2.4
@export var pitch_limit_deg: float = 85.0

@export_group("Head movement")
@export var bob_amplitude: float = 0.018
@export var bob_frequency: float = 1.7

@export_group("Phone light")
## The phone light (F) only works while this story flag is set. Empty = always.
@export var phone_light_flag: StringName = &""
@export var phone_light_sound: AudioStream

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interactor: JHInteractor = $Head/Camera3D/Interactor
@onready var phone_light: SpotLight3D = $Head/Camera3D/PhoneLight

var controls_enabled: bool = true:
	set(v):
		controls_enabled = v
		if is_node_ready():
			interactor.enabled = v
			if not v:
				EventBus.prompt_changed.emit("", -1.0)
## While controls are off, still allow looking around (e.g. lying in bed at the start).
var look_only: bool = false
## Developer fly mode (DevTools F11): move where the camera looks, through walls, no gravity.
var noclip: bool = false
var _bob_phase: float = 0.0
var _head_base_y: float = 0.0
var _gravity: float = 9.8
var _sfx: AudioStreamPlayer
## 0..1: how much breath is left for running.
var stamina: float = 1.0
var _sprinting: bool = false


func _ready() -> void:
	add_to_group(&"player")
	JHInputDefaults.ensure_actions()
	_head_base_y = head.position.y
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	phone_light.visible = false
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = &"SFX"
	add_child(_sfx)
	Settings.changed.connect(func(_k: StringName) -> void: _apply_settings())
	EventBus.player_controls_changed.connect(func(on: bool) -> void: controls_enabled = on)
	_apply_settings()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _apply_settings() -> void:
	camera.fov = float(Settings.get_value(&"fov"))


## Place the player at a transform (feet position, yaw only) and reset look.
func teleport_to(t: Transform3D) -> void:
	global_position = t.origin
	rotation = Vector3(0.0, t.basis.get_euler().y, 0.0)
	head.rotation = Vector3.ZERO
	velocity = Vector3.ZERO


func set_pitch_deg(deg: float) -> void:
	head.rotation.x = deg_to_rad(clampf(deg, -pitch_limit_deg, pitch_limit_deg))


func drop_carried() -> void:
	interactor.drop_carried_home()


## Smoothly turn body and head to look at a world point (cutscenes).
func look_toward(point: Vector3, seconds: float) -> Tween:
	var to := point - head.global_position
	var yaw := atan2(-to.x, -to.z)
	var pitch := atan2(to.y, Vector2(to.x, to.z).length())
	var cur := rotation.y
	yaw = cur + wrapf(yaw - cur, -PI, PI)
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "rotation:y", yaw, seconds)
	t.tween_property(head, "rotation:x", pitch, seconds)
	return t


func set_phone_light(on: bool) -> void:
	phone_light.visible = on
	if phone_light_sound != null:
		_sfx.stream = phone_light_sound
		_sfx.play()


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and (controls_enabled or look_only) and not interactor.is_scrubbing():
		var m := event as InputEventMouseMotion
		var s := mouse_sensitivity * float(Settings.get_value(&"mouse_sensitivity"))
		_apply_look(-m.relative.x * s, -m.relative.y * s)
	elif event.is_action_pressed(&"phone_light") and controls_enabled:
		if phone_light_flag == &"" or Story.has(phone_light_flag):
			set_phone_light(not phone_light.visible)


func _apply_look(yaw: float, pitch: float) -> void:
	rotate_y(yaw)
	var lim := deg_to_rad(pitch_limit_deg)
	var inv := bool(Settings.get_value(&"invert_y"))
	head.rotation.x = clampf(head.rotation.x + (-pitch if inv else pitch), -lim, lim)


func _physics_process(delta: float) -> void:
	var input_dir := Vector2.ZERO
	if controls_enabled:
		input_dir = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	if controls_enabled or look_only:
		var look := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		if look != Vector2.ZERO:
			_apply_look(-look.x * pad_look_speed * delta, -look.y * pad_look_speed * delta)

	if noclip:
		var fly := head.global_transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
		global_position += fly.normalized() * walk_speed * 3.0 * minf(input_dir.length(), 1.0) * delta
		velocity = Vector3.ZERO
		return
	var wish := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y))
	wish.y = 0.0
	var speed := walk_speed
	_sprinting = false
	if sprint_speed > 0.0 and controls_enabled and input_dir.y < -0.3 and Input.is_action_pressed(&"sprint") and stamina > 0.0:
		_sprinting = true
		speed = sprint_speed
		stamina = maxf(stamina - delta / maxf(stamina_seconds, 0.1), 0.0)
	elif not Input.is_action_pressed(&"sprint") or input_dir == Vector2.ZERO:
		stamina = minf(stamina + delta * stamina_recover / maxf(stamina_seconds, 0.1) * 2.0, 1.0)
	wish = wish.normalized() * speed * minf(input_dir.length(), 1.0)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var rate := acceleration if wish.length() > 0.01 else deceleration
	horizontal = horizontal.move_toward(wish, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	_update_head_bob(delta, horizontal.length())


## How much noise Haru is making right now, for things that listen: 0 standing still, about 0.45 walking,
## 1 running.
func noise_level() -> float:
	var v := Vector2(velocity.x, velocity.z).length()
	if v < 0.15:
		return 0.0
	return 1.0 if _sprinting else 0.45


func is_sprinting() -> bool:
	return _sprinting


func _update_head_bob(delta: float, speed: float) -> void:
	if not controls_enabled:
		return  # cutscenes own the head position
	if not bool(Settings.get_value(&"head_bob")) or speed < 0.1 or not is_on_floor():
		head.position.y = lerpf(head.position.y, _head_base_y, 8.0 * delta)
		head.position.x = lerpf(head.position.x, 0.0, 8.0 * delta)
		return
	_bob_phase += speed * bob_frequency * TAU * delta
	head.position.y = _head_base_y + sin(_bob_phase * 2.0) * bob_amplitude
	head.position.x = cos(_bob_phase) * bob_amplitude * 0.6
