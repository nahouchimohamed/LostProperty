class_name LPTrafficCar
extends AnimatableBody3D
## A car that drives along the main road now and then. It drives on the left (Japan), passes
## from `x_start` to `x_end` along `lane_z`, then waits out of sight before coming round again.
## It brakes and waits for the player (or another car) standing in its lane ahead, so it never
## runs anyone over. Its local +Z is its front. Lights and the engine sound are child nodes.

@export var lane_z: float = -18.0
@export var x_start: float = -48.0
@export var x_end: float = 48.0
@export var cruise_speed: float = 8.0
@export var first_delay: float = 4.0
@export var gap_min: float = 10.0
@export var gap_max: float = 26.0
@export var engine_path: NodePath
@export var light_nodes: Array[NodePath] = []

const LOOK_AHEAD := 13.0
const LANE_HALF := 1.7
const BRAKE := 10.0
const ACCEL := 3.0

var speed: float = 0.0
var _waiting: float = 0.0
var _driving: bool = false
var _dir: float = 1.0
var _engine: AudioStreamPlayer3D
var _layer: int = 0


func _ready() -> void:
	add_to_group(&"traffic_car")
	sync_to_physics = false
	_dir = signf(x_end - x_start)
	_engine = get_node_or_null(engine_path) as AudioStreamPlayer3D
	_layer = collision_layer
	_waiting = first_delay
	_park()


func _park() -> void:
	_driving = false
	visible = false
	collision_layer = 0
	speed = 0.0
	global_position = Vector3(x_start, 0.0, lane_z)
	rotation = Vector3(0.0, PI * 0.5 * _dir, 0.0)
	if _engine != null:
		_engine.stop()
	for np: NodePath in light_nodes:
		var l := get_node_or_null(np) as Light3D
		if l != null:
			l.visible = false


func _start() -> void:
	_driving = true
	visible = true
	collision_layer = _layer
	speed = cruise_speed
	for np: NodePath in light_nodes:
		var l := get_node_or_null(np) as Light3D
		if l != null:
			l.visible = true
	if _engine != null and _engine.stream != null:
		_engine.play()


func _physics_process(delta: float) -> void:
	if not _driving:
		_waiting -= delta
		if _waiting <= 0.0:
			_start()
		return
	var target := cruise_speed
	if _blocked():
		target = 0.0
	speed = move_toward(speed, target, (BRAKE if target < speed else ACCEL) * delta)
	global_position.x += speed * _dir * delta
	if _engine != null:
		_engine.pitch_scale = 0.75 + 0.45 * speed / maxf(cruise_speed, 0.1)
	if (global_position.x - x_end) * _dir >= 0.0:
		_waiting = randf_range(gap_min, gap_max)
		_park()


## Something in this lane just ahead: the player (seen from far enough to stop gently), or
## another car going the same way that is close in front.
func _blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and _in_lane_ahead(player.global_position, LOOK_AHEAD):
		return true
	for c: Node in get_tree().get_nodes_in_group(&"traffic_car"):
		var other := c as LPTrafficCar
		if other != self and other._driving and is_equal_approx(other.lane_z, lane_z) and _in_lane_ahead(other.global_position, 8.0):
			return true
	return false


func _in_lane_ahead(p: Vector3, reach: float) -> bool:
	var ahead := (p.x - global_position.x) * _dir
	return absf(p.z - lane_z) < LANE_HALF and ahead > 0.0 and ahead < reach
