class_name JHHunchPose
extends SkeletonModifier3D
## Bends a character over after its animation has run: each listed bone turns forward by its angle
## around the character's own left-right axis. Use it for a stooped, hunched figure that stays
## hunched while it walks or stands. Add it as a child of the Skeleton3D.

## Bone name -> degrees forward (negative tips back, e.g. to lift the head and stare).
@export var bends: Dictionary = {}
## The node whose right (+X) axis is the bend axis; defaults to the skeleton's parent chain root.
@export var facing_node: NodePath


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var face := get_node_or_null(facing_node) as Node3D
	var right_world := face.global_basis.x if face != null else sk.global_basis.x
	var axis := (sk.global_basis.inverse() * right_world).normalized()
	for bn: Variant in bends:
		var b := sk.find_bone(String(bn))
		if b < 0:
			continue
		var pose := sk.get_bone_global_pose(b)
		var turned := Basis(axis, deg_to_rad(float(bends[bn]))) * pose.basis
		sk.set_bone_global_pose(b, Transform3D(turned, pose.origin))
