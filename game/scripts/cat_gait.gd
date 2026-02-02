class_name LPCatGait
extends SkeletonModifier3D
## A walk cycle for Mochi's rig. The cat model ships with poses but no walk clip, so this
## swings the legs in diagonal pairs (like a real cat), bobs the spine and sways the tail on
## top of whatever the AnimationPlayer is playing. `amount` fades it in and out (0 = still).

@export var amount: float = 0.0
## Metres travelled per full step cycle.
@export var stride: float = 0.34
## Node whose +Z is "forward" for the cat (the Mochi node).
@export var body_path: NodePath

var speed: float = 0.0
var _phase: float = 0.0
var _bones: Dictionary = {}

const SWING := 0.42
const KNEE := 0.55


func _ready() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for key: String in ["frontLeg01.L", "frontLeg02.L", "frontLeg01.R", "frontLeg02.R", "hindLeg01.L", "hindLeg03.L",
			"hindLeg01.R", "hindLeg03.R", "spine02_", "neck_", "Tail01", "Tail02"]:
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).begins_with(key):
				_bones[key] = i
				break


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or amount <= 0.001 or _bones.is_empty():
		return
	_phase = fmod(_phase + speed * delta / stride * TAU, TAU)
	var body := get_node_or_null(body_path) as Node3D
	var side := Vector3.RIGHT
	var up := Vector3.UP
	if body != null:
		var inv := sk.global_basis.inverse()
		side = (inv * body.global_basis.x).normalized()
		up = (inv * body.global_basis.y).normalized()
	var a := amount
	# diagonal pairs: front-left with hind-right, front-right with hind-left
	_leg(sk, "frontLeg01.L", "frontLeg02.L", _phase, side, a, 1.0)
	_leg(sk, "hindLeg01.R", "hindLeg03.R", _phase, side, a, -1.0)
	_leg(sk, "frontLeg01.R", "frontLeg02.R", _phase + PI, side, a, 1.0)
	_leg(sk, "hindLeg01.L", "hindLeg03.L", _phase + PI, side, a, -1.0)
	_turn(sk, "spine02_", side, sin(_phase * 2.0) * 0.03 * a)
	_turn(sk, "neck_", side, -sin(_phase * 2.0) * 0.05 * a)
	_turn(sk, "Tail01", up, sin(_phase) * 0.22 * a)
	_turn(sk, "Tail02", up, sin(_phase - 0.8) * 0.3 * a)


func _leg(sk: Skeleton3D, upper: String, lower: String, phase: float, side: Vector3, a: float, knee_dir: float) -> void:
	# swing forward and back; bend the lower joint only while the paw travels forward (lifted)
	_turn(sk, upper, side, -sin(phase) * SWING * a)
	_turn(sk, lower, side, maxf(0.0, cos(phase)) * KNEE * a * knee_dir)


func _turn(sk: Skeleton3D, key: String, axis_skel: Vector3, angle: float) -> void:
	if not _bones.has(key) or absf(angle) < 0.0001:
		return
	var i: int = _bones[key]
	var parent := sk.get_bone_parent(i)
	var axis := axis_skel
	if parent >= 0:
		axis = (sk.get_bone_global_pose(parent).basis.inverse() * axis_skel).normalized()
	sk.set_bone_pose_rotation(i, Quaternion(axis, angle) * sk.get_bone_pose_rotation(i))
