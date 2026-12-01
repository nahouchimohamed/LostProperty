class_name LPRestFix
extends Node
## Straightens the arms of the user's Mixamo re-rig of the secretary (secretary_rigged.glb).
## Her clips were made for a T-posed skeleton but her skeleton rests in an A-pose (arms 38 degrees down,
## elbows a little bent), and the clips were stored on top of that rest: every arm ends up turned too far
## (the elbows meet behind her back, the hands cross). For the listed bones this takes the rest turn back
## out of each rotation key (key = rest^-1 * key), on copies of the clips this figure plays, so the model
## file and anything else that uses it are left as they are. Child of the figure's root.

## The bones whose clips carry the extra rest turn.
@export var bones: PackedStringArray = ["mixamorig_LeftArm", "mixamorig_RightArm", "mixamorig_LeftForeArm", "mixamorig_RightForeArm"]
## The clips to straighten (the ones this figure plays); empty = every clip.
@export var clips: PackedStringArray = []

## Fixed copies, shared by every figure: source Animation -> straightened copy.
static var _done: Dictionary = {}


func _enter_tree() -> void:
	# before the figure's animator starts its first clip
	var root := get_parent()
	var players := root.find_children("*", "AnimationPlayer", true, false)
	var skels := root.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or skels.is_empty():
		push_warning("LPRestFix: no AnimationPlayer or Skeleton3D under %s" % root.name)
		return
	var ap := players[0] as AnimationPlayer
	var sk := skels[0] as Skeleton3D
	var rest_inv: Dictionary = {}
	for b: String in bones:
		var i := sk.find_bone(b)
		if i >= 0:
			rest_inv[b] = sk.get_bone_rest(i).basis.get_rotation_quaternion().inverse()
	for lib_name: StringName in ap.get_animation_library_list():
		var lib := ap.get_animation_library(lib_name)
		var fixed := AnimationLibrary.new()
		for clip: StringName in lib.get_animation_list():
			var a := lib.get_animation(clip)
			if clips.is_empty() or clips.has(String(clip)):
				a = _fixed(a, rest_inv)
			fixed.add_animation(clip, a)
		ap.remove_animation_library(lib_name)
		ap.add_animation_library(lib_name, fixed)


func _fixed(src: Animation, rest_inv: Dictionary) -> Animation:
	if _done.has(src):
		return _done[src]
	var a := src.duplicate(true) as Animation
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(a.track_get_path(t).get_concatenated_subnames())
		if not rest_inv.has(bone):
			continue
		var r: Quaternion = rest_inv[bone]
		for k in a.track_get_key_count(t):
			a.track_set_key_value(t, k, r * (a.track_get_key_value(t, k) as Quaternion))
	_done[src] = a
	return a
