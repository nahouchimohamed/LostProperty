class_name JHBonePose
extends SkeletonModifier3D
## Holds a character in a pose: each listed bone is turned by Euler angles (degrees) in the
## character's own space (x = tip forward/back, y = turn, z = roll sideways), after any animation.
## Use it to stand a T-posed model naturally (arms down, hands folded) or to hold a still figure.
## Keys are bone names or the start of one ("upper_arm.L" matches "upper_arm.L_06").

@export var turns: Dictionary = {}
## Bones made longer (or shorter): key -> length factor along the bone (e.g. 1.5 for arms too long).
@export var stretch: Dictionary = {}
## The node whose axes are the character's (+X right, +Y up, +Z forward); default: the skeleton's.
@export var facing_node: NodePath

var _ids: Dictionary = {}  # key -> bone index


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


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var face := get_node_or_null(facing_node) as Node3D
	var fb := face.global_basis.orthonormalized() if face != null else sk.global_basis.orthonormalized()
	var to_sk := sk.global_basis.orthonormalized().inverse()
	for key: Variant in stretch:
		var sb := _find(sk, String(key))
		if sb >= 0:
			sk.set_bone_pose_scale(sb, Vector3(1.0, float(stretch[key]), 1.0))
	# turn in the order the keys are listed (parents first gives the expected result)
	for key: Variant in turns:
		var b := _find(sk, String(key))
		if b < 0:
			continue
		var e: Vector3 = turns[key]
		var rot := Basis.from_euler(Vector3(deg_to_rad(e.x), deg_to_rad(e.y), deg_to_rad(e.z)))
		# the rotation expressed in skeleton space
		var r_sk := to_sk * fb * rot * fb.inverse() * to_sk.inverse()
		var pose := sk.get_bone_global_pose(b)
		sk.set_bone_global_pose(b, Transform3D(r_sk * pose.basis, pose.origin))
