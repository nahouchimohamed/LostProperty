class_name JHWalkCycle
extends SkeletonModifier3D
## A simple walk for a rigged figure that has no walk clip: while the figure moves, its legs stride, its
## knees bend, its arms swing against the legs and its body bobs a little. Standing still, it does nothing.
## Put it under the Skeleton3D after any pose modifier (JHBonePose). Angles in degrees, in the figure's own
## space (+X right, +Y up, +Z forward), taken from `facing_node` (default: the skeleton).
## Bone keys are names or the start of one ("thigh.L" matches "thigh.L_015").

@export var facing_node: NodePath
## Metres per full stride (two steps).
@export var stride_length: float = 1.3
@export var leg_swing: float = 26.0
@export var knee_bend: float = 38.0
@export var arm_swing: float = 16.0
@export var bob: float = 0.025
@export var thigh_l: String = "thigh.L"
@export var thigh_r: String = "thigh.R"
@export var shin_l: String = "shin.L"
@export var shin_r: String = "shin.R"
@export var arm_l: String = "upper_arm.L"
@export var arm_r: String = "upper_arm.R"
@export var hips: String = "hips"

var _ids: Dictionary = {}
var _last: Vector3
var _have_last: bool = false
var _phase: float = 0.0
var _amount: float = 0.0  # 0 standing .. 1 walking


func _find(sk: Skeleton3D, key: String) -> int:
	if _ids.has(key):
		return _ids[key]
	var b := sk.find_bone(key)
	if b < 0:
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).begins_with(key):
				b = i
				break
	_ids[key] = b
	return b


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var face := get_node_or_null(facing_node) as Node3D
	var fb := face.global_basis.orthonormalized() if face != null else sk.global_basis.orthonormalized()
	var at := face.global_position if face != null else sk.global_position
	var moved := 0.0
	if _have_last:
		moved = Vector2(at.x - _last.x, at.z - _last.z).length()
		if moved > 1.0:  # a jump (placed somewhere new), not a step
			moved = 0.0
	_last = at
	_have_last = true
	var speed := moved / maxf(delta, 0.0001)
	_amount = move_toward(_amount, 1.0 if speed > 0.15 else 0.0, delta * 4.0)
	if _amount <= 0.0:
		return
	_phase = fmod(_phase + moved / maxf(stride_length, 0.05) * TAU, TAU)
	var s := sin(_phase)
	var to_sk := sk.global_basis.orthonormalized().inverse()
	_turn(sk, fb, to_sk, thigh_l, -s * leg_swing * _amount)
	_turn(sk, fb, to_sk, thigh_r, s * leg_swing * _amount)
	# the knee bends while that leg swings forward (through the passing position)
	_turn(sk, fb, to_sk, shin_l, maxf(0.0, cos(_phase)) * knee_bend * _amount)
	_turn(sk, fb, to_sk, shin_r, maxf(0.0, -cos(_phase)) * knee_bend * _amount)
	_turn(sk, fb, to_sk, arm_l, s * arm_swing * _amount)
	_turn(sk, fb, to_sk, arm_r, -s * arm_swing * _amount)
	var hb := _find(sk, hips)
	if hb >= 0:
		var hp := sk.get_bone_global_pose(hb)
		var up := to_sk * fb * Vector3.UP / maxf(sk.global_basis.get_scale().y, 0.0001)
		hp.origin += up * (absf(cos(_phase)) - 0.5) * bob * _amount
		sk.set_bone_global_pose(hb, hp)


## Tip a bone forward (+) or back (-) about the figure's right axis, around its own joint.
func _turn(sk: Skeleton3D, fb: Basis, to_sk: Basis, key: String, deg: float) -> void:
	var b := _find(sk, key)
	if b < 0 or is_zero_approx(deg):
		return
	var r_sk := to_sk * fb * Basis(Vector3.RIGHT, deg_to_rad(deg)) * fb.inverse() * to_sk.inverse()
	var pose := sk.get_bone_global_pose(b)
	sk.set_bone_global_pose(b, Transform3D(r_sk * pose.basis, pose.origin))
