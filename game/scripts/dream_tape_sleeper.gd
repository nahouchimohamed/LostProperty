class_name LPTapeSleeper
extends Node3D
## The woman lying in Room 4's bed ("The tape"): a lying figure with a "Pose" JHBonePose under her skeleton
## (on top of her clip) that is not quite still. She breathes (unless her clip already does: breath_deg 0);
## and each time the dreamer looks away and back, her face has turned a little further towards them, round
## the long axis of her body. Put on the figure's actor node.

## Degrees the chest rises and falls, and how long one breath takes (0 = the clip breathes for her).
@export var breath_deg: float = 1.6
@export var breath_seconds: float = 4.2
## How far the head may end up turned (degrees, either way) and how much it turns each time unseen.
@export var head_max_deg: float = 62.0
@export var head_step_deg: float = 14.0
## Seconds unseen before it moves.
@export var unseen_seconds: float = 1.2
## The Pose keys (bone names, or their start) of her head, chest and spine.
@export var head_key: String = "head"
@export var chest_key: String = "chest"
@export var spine_key: String = "spine"
## In the actor's space: her body's long axis (feet to head), the way her face points with no turn, and
## where her head is (for "is the dreamer looking at her").
@export var long_axis: Vector3 = Vector3.UP
@export var face_dir: Vector3 = Vector3.BACK
@export var head_offset: Vector3 = Vector3(0, 1.45, 0)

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
	if breath_deg != 0.0:
		var b := sin(_t * TAU / breath_seconds)
		turns[chest_key] = _v(turns, chest_key) + Vector3(-breath_deg * b, 0, 0)
		turns[spine_key] = _v(turns, spine_key) + Vector3(-breath_deg * 0.4 * b, 0, 0)
	_watch(delta)
	if _head_extra != 0.0 or turns.has(head_key):
		turns[head_key] = _v(turns, head_key) + long_axis.normalized() * _head_extra
	_pose.set(&"turns", turns)


func _v(d: Dictionary, k: String) -> Vector3:
	return d[k] if d.has(k) else Vector3.ZERO


## Turn the face a step towards the dreamer while they are not looking at her.
func _watch(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var head := global_transform * head_offset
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
	# which way is the dreamer, round her body's long axis (in her own space), from where her face points
	var ax := long_axis.normalized()
	var to_cam := global_transform.affine_inverse() * cam.global_position - head_offset
	var flat := to_cam - ax * to_cam.dot(ax)
	if flat.length() < 0.01:
		return
	var want := rad_to_deg(face_dir.signed_angle_to(flat, ax))
	var base_head: float = _v(_base, head_key).dot(ax)
	var target := clampf(want - base_head, -head_max_deg, head_max_deg)
	_head_extra = move_toward(_head_extra, target, head_step_deg)
