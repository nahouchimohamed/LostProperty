class_name LPDish
extends JHCarryable
## A dirty dish. Scrubbing (hold + move the mouse at the sink) fades the dirt layer; when done it
## becomes clean_tag and can go into its own slot in the rack.

@export var clean_tag: StringName = &"dish_clean"
@export var dirt_material: Material

var clean_amount: float = 0.0
var _meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	super._ready()
	for m: Node in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m as MeshInstance3D)
	_apply_dirt()


func _apply_dirt() -> void:
	for m: MeshInstance3D in _meshes:
		if clean_amount >= 1.0 or dirt_material == null:
			m.material_overlay = null
		else:
			var mat := dirt_material.duplicate() as StandardMaterial3D
			mat.albedo_color.a = (1.0 - clean_amount) * dirt_material.get(&"albedo_color").a
			# models come in different units: size the stains to the dish, not to its raw numbers
			if m.mesh != null:
				var longest := m.mesh.get_aabb().get_longest_axis_size()
				if longest > 0.0:
					mat.uv1_scale = Vector3.ONE * (1.3 / longest)
			m.material_overlay = mat


func on_scrub_progress(p: float) -> void:
	if item_tag == clean_tag:
		return
	clean_amount = maxf(clean_amount, p * 0.95)
	_apply_dirt()


func on_scrub_cancel() -> void:
	pass


func on_scrubbed() -> void:
	clean_amount = 1.0
	item_tag = clean_tag
	_apply_dirt()
	Story.add_count(&"dishes_scrubbed")


func _save_extra() -> Dictionary:
	return {"clean": clean_amount}


func _load_extra(d: Dictionary) -> void:
	clean_amount = float(d.get("clean", 0.0))
	_apply_dirt()
