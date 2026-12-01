class_name LPPaleFace
extends Node
## Keeps the pale woman's ruined face on her head. Her empty eye sockets are drawn by her material
## (game/shaders/pale_ghost_rig.gdshader) around her head bone: after every skeleton update this hands the
## material where the head is now, so the face follows her clips and any turn of her head.
## Child of the figure's root; finds the skeleton and the ShaderMaterials under it by itself.

@export var head_bone: StringName = &"mixamorig_Head"

var _sk: Skeleton3D
var _bone: int = -1
var _mats: Array[ShaderMaterial] = []


func _ready() -> void:
	var root := get_parent()
	var found := root.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		push_warning("LPPaleFace: no Skeleton3D under %s" % root.name)
		return
	_sk = found[0] as Skeleton3D
	_bone = _sk.find_bone(head_bone)
	if _bone < 0:
		push_warning("LPPaleFace: no bone %s" % head_bone)
		return
	for m: Node in root.find_children("*", "MeshInstance3D", true, false):
		var sm := (m as MeshInstance3D).material_override as ShaderMaterial
		if sm != null:
			_mats.append(sm)
	_sk.skeleton_updated.connect(_update)
	_update()


func _update() -> void:
	if _bone < 0 or not _sk.is_inside_tree() or not _sk.is_visible_in_tree():
		return
	var g := _sk.global_transform * _sk.get_bone_global_pose(_bone)
	g.basis = g.basis.orthonormalized()
	var inv := g.affine_inverse()
	for sm: ShaderMaterial in _mats:
		sm.set_shader_parameter(&"head_inv", inv)
