class_name LPHideBones
extends SkeletonModifier3D
## Shrinks whole bone chains to nothing every frame, after the animation (Teke Teke has no legs: her thighs
## are shrunk to a point at the hips, and everything below them with them). Keys are bone names or the start
## of one ("mixamorig_LeftUpLeg").

@export var bones: PackedStringArray = []
@export var size: float = 0.001

var _ids: PackedInt32Array = []
var _found: bool = false


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if not _found:
		_found = true
		for key: String in bones:
			var b := sk.find_bone(key)
			if b < 0:
				for i in sk.get_bone_count():
					if sk.get_bone_name(i).begins_with(key):
						b = i
						break
			if b >= 0:
				_ids.append(b)
	for b: int in _ids:
		sk.set_bone_pose_scale(b, Vector3.ONE * size)
