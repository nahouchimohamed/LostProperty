class_name JHInstancedProps
extends MultiMeshInstance3D
## Many copies of one mesh (stock on shelves, cans in a fridge) drawn in a single call.
## The copies' transforms are stored as plain data and the MultiMesh is built when the scene
## loads, because a MultiMesh made by a headless tool script loses its transforms on save.

@export var mesh: Mesh
@export var transforms: Array[Transform3D] = []


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	multimesh = mm
