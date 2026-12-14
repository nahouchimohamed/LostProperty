@tool
class_name JHModelDressing
extends Node
## Changes made to the insides of instanced models (hidden parts, material overrides, draw distances, shadows,
## render layers, nodes added inside them such as a pose modifier or a hat on a head bone), kept here and put
## in place when the level enters the tree. Saving such changes the usual way (an "editable children" instance)
## makes Godot copy the model's whole meshes, textures and clips into the level file; this keeps the level file
## small and the models referenced from their own files. Must be the first child of the level root: it works
## before any other node of the level enters the tree. Filled by the level builders (strip_editables() in
## tools/build_apartment.gd); not meant to be edited by hand.
## In the editor only the property changes are shown (the added nodes stay parked under this node, because the
## editor would drop them from inside a model when the scene is saved).

## Node paths, relative to this node's parent (the level root). One entry per change, in order.
@export var paths: Array[NodePath] = []
## The property changed on that node.
@export var props: PackedStringArray = PackedStringArray()
## Its value.
@export var values: Array = []
## The nodes parked under this node go, in this order, to these parents (paths relative to the level root) ...
@export var move_to: Array[NodePath] = []
## ... at this child index ...
@export var move_index: PackedInt32Array = PackedInt32Array()
## ... under this name.
@export var move_name: PackedStringArray = PackedStringArray()

var _done := false


func _enter_tree() -> void:
	apply()


## Puts every parked node and recorded change in place (once).
func apply() -> void:
	if _done:
		return
	var root := get_parent()
	if root == null:
		return
	_done = true
	var editor := Engine.is_editor_hint()
	if not editor:
		var parked := get_children()
		for i in mini(parked.size(), move_to.size()):
			var c: Node = parked[i]
			var to := root.get_node_or_null(move_to[i])
			if to == null:
				push_warning("JHModelDressing: no node %s" % move_to[i])
				continue
			var ours: Array[Node] = [c]
			for k: Node in c.find_children("*", "", true, false):
				if k.owner == root:
					ours.append(k)
			for k: Node in ours:
				k.owner = null
			remove_child(c)
			c.name = move_name[i]
			to.add_child(c)
			to.move_child(c, mini(move_index[i], to.get_child_count() - 1))
			for k: Node in ours:
				k.owner = root
	for i in mini(paths.size(), mini(props.size(), values.size())):
		var n := root.get_node_or_null(paths[i])
		if n == null:
			if not editor:
				push_warning("JHModelDressing: no node %s" % paths[i])
			continue
		n.set(props[i], values[i])

