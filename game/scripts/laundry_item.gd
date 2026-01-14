class_name LPLaundryItem
extends JHCarryable
## A piece of laundry: hangs on the balcony pole, and is shown folded once it is put in the basket.

## Shown while hanging or carried.
@export var hanging_nodes: Array[NodePath] = []
## Shown once it lies in the basket.
@export var folded_node: NodePath


func _ready() -> void:
	super._ready()
	placed.connect(func(_s: Node) -> void: _fold(true))
	picked_up.connect(func() -> void: _fold(false))
	returned.connect(func() -> void: _fold(false))
	_fold.call_deferred(current_spot != null)


func _fold(folded: bool) -> void:
	for p: NodePath in hanging_nodes:
		var n := get_node_or_null(p) as Node3D
		if n != null:
			n.visible = not folded
	var f := get_node_or_null(folded_node) as Node3D
	if f != null:
		f.visible = folded


func _load_extra(_d: Dictionary) -> void:
	_fold.call_deferred(current_spot != null)
