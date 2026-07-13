class_name LPTapeSleeper
extends Node3D
## The woman lying in Room 4's bed ("The tape"): a posed figure (core JHBonePose under her skeleton) that is not
## quite still. She breathes, slowly and barely; and each time the dreamer looks away and back, her face has
## turned a little further towards them. Put on the figure's actor node (its +Y runs from her feet to her head,
## its +Z out of her chest).

## Degrees the chest rises and falls, and how long one breath takes.
@export var breath_deg: float = 1.6
@export var breath_seconds: float = 4.2
## How far the head may end up turned (degrees, either way) and how much it turns each time unseen.
@export var head_max_deg: float = 62.0
@export var head_step_deg: float = 14.0
## Seconds unseen before it moves.
@export var unseen_seconds: float = 1.2

var _pose: Node
var _base: Dictionary = {}
var _t: float = 0.0
var _head_extra: float = 0.0
var _unseen: float = 0.0
var _moved: bool = false


func _ready() -> void:
	var found := find_children("Pose", "", true, false)
	if found.is_empty():
		set_process(false)
		return
	_pose = found[0]
	_base = (_pose.get(&"turns") as Dictionary).duplicate()


func _process(delta: float) -> void:
	if _pose == null or not is_visible_in_tree():
		return
	_t += delta
	var turns: Dictionary = _base.duplicate()
	var b := sin(_t * TAU / breath_seconds)
	turns["chest"] = _v(turns, "chest") + Vector3(-breath_deg * b, 0, 0)
	turns["spine"] = _v(turns, "spine") + Vector3(-breath_deg * 0.4 * b, 0, 0)
	_watch(delta)
	turns["head"] = _v(turns, "head") + Vector3(0, _head_extra, 0)
	_pose.set(&"turns", turns)


func _v(d: Dictionary, k: String) -> Vector3:
	return d[k] if d.has(k) else Vector3.ZERO


## Turn the face a step towards the dreamer while they are not looking at her.
func _watch(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var head := global_transform * Vector3(0, 1.45, 0)
	var to_head := head - cam.global_position
	var seen := (-cam.global_basis.z).dot(to_head.normalized()) > cos(deg_to_rad(38.0)) and to_head.length() < 12.0
	if seen:
		_unseen = 0.0
		_moved = false
		return
	_unseen += delta
	if _moved or _unseen < unseen_seconds:
		return
	_moved = true
	# which way is the dreamer, round her body's long axis (in her own space: +X her left... turn about +Y)
	var local := global_transform.affine_inverse() * cam.global_position
	var want := rad_to_deg(atan2(local.x, local.z))  # 0 = straight up out of her chest
	var base_head: float = _v(_base, "head").y
	var target := clampf(want - base_head, -head_max_deg, head_max_deg)
	_head_extra = move_toward(_head_extra, target, head_step_deg)
