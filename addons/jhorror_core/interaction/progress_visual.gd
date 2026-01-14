class_name JHProgressVisual
extends Node
## Makes a node grow while the player works on an interactable: broth rising while pouring,
## food piling up in a bowl, water filling a dish. While the action runs the target is shown
## and moved/scaled between the "from" and "to" values by its progress. If the action is
## cancelled or fails, the target goes back (hidden unless `keep_flag` is set).
## Connections are made once in _ready, so the target may later be carried around.

@export var interactable: NodePath
@export var target: NodePath
@export var scale_from: Vector3 = Vector3(1, 0.05, 1)
@export var scale_to: Vector3 = Vector3.ONE
@export var offset_from: Vector3 = Vector3.ZERO
@export var offset_to: Vector3 = Vector3.ZERO
## When this flag is set the target stays at full size (the action is done).
@export var keep_flag: StringName = &""

var _t: Node3D
var _base_pos: Vector3
var _base_scale: Vector3


func _ready() -> void:
	_t = get_node_or_null(target) as Node3D
	var it := get_node_or_null(interactable) as JHInteractable
	if _t == null or it == null:
		push_warning("JHProgressVisual %s: target or interactable missing" % get_path())
		return
	_base_pos = _t.position
	_base_scale = _t.scale
	it.hold_progress.connect(_on_progress)
	it.hold_cancelled.connect(_on_cancel)


func _on_progress(p: float) -> void:
	var k := clampf(p, 0.0, 1.15)
	_t.visible = true
	_t.scale = _base_scale * scale_from.lerp(scale_to, k)
	_t.position = _base_pos + offset_from.lerp(offset_to, k)


func _on_cancel() -> void:
	if keep_flag != &"" and Story.has(keep_flag):
		return
	_t.scale = _base_scale
	_t.position = _base_pos
	_t.visible = false
