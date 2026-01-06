class_name JHPlayer
extends CharacterBody3D
## First-person walker: slow natural walk, mouse/gamepad look, optional head movement.
## Body origin is at the feet. The Head node holds the camera at eye height.

@export_group("Movement")
@export var walk_speed: float = 1.45
@export var acceleration: float = 9.0
@export var deceleration: float = 12.0

@export_group("Look")
@export var mouse_sensitivity: float = 0.0022
@export var pad_look_speed: float = 2.4
@export var invert_y: bool = false
@export var pitch_limit_deg: float = 85.0

@export_group("Head movement")
@export var head_bob_enabled: bool = true
@export var bob_amplitude: float = 0.018
@export var bob_frequency: float = 1.7  ## steps per metre / 2

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var controls_enabled: bool = true
var _bob_phase: float = 0.0
var _head_base_y: float = 0.0
var _gravity: float = 9.8


func _ready() -> void:
	add_to_group(&"player")
	JHInputDefaults.ensure_actions()
	_head_base_y = head.position.y
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Place the player at a transform (feet position, yaw only) and reset look.
func teleport_to(t: Transform3D) -> void:
	global_position = t.origin
	rotation = Vector3(0.0, t.basis.get_euler().y, 0.0)
	head.rotation = Vector3.ZERO
	velocity = Vector3.ZERO


func set_pitch_deg(deg: float) -> void:
	head.rotation.x = deg_to_rad(clampf(deg, -pitch_limit_deg, pitch_limit_deg))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and controls_enabled:
		var m := event as InputEventMouseMotion
		_apply_look(-m.relative.x * mouse_sensitivity, -m.relative.y * mouse_sensitivity)


func _apply_look(yaw: float, pitch: float) -> void:
	rotate_y(yaw)
	var lim := deg_to_rad(pitch_limit_deg)
	head.rotation.x = clampf(head.rotation.x + (-pitch if invert_y else pitch), -lim, lim)


func _physics_process(delta: float) -> void:
	var input_dir := Vector2.ZERO
	if controls_enabled:
		input_dir = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		var look := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		if look != Vector2.ZERO:
			_apply_look(-look.x * pad_look_speed * delta, -look.y * pad_look_speed * delta)

	var wish := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y))
	wish.y = 0.0
	wish = wish.normalized() * walk_speed * minf(input_dir.length(), 1.0)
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


func _update_head_bob(delta: float, speed: float) -> void:
	if not head_bob_enabled or speed < 0.1 or not is_on_floor():
		head.position.y = lerpf(head.position.y, _head_base_y, 8.0 * delta)
		head.position.x = lerpf(head.position.x, 0.0, 8.0 * delta)
		return
	_bob_phase += speed * bob_frequency * TAU * delta / 1.0
	head.position.y = _head_base_y + sin(_bob_phase * 2.0) * bob_amplitude
	head.position.x = cos(_bob_phase) * bob_amplitude * 0.6
