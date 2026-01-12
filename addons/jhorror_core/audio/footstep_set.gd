class_name JHFootstepSet
extends Resource
## Footstep sounds per surface. A floor collider says its surface with the metadata
## "surface" (e.g. "wood"), or by being in a group "surface_wood".

@export var surfaces: Dictionary = {}  # StringName surface -> Array[AudioStream]
@export var default_surface: StringName = &"wood"
@export_range(-30.0, 12.0, 0.5) var volume_db: float = -6.0


func get_streams(surface: StringName) -> Array:
	var a: Variant = surfaces.get(surface)
	if a == null or (a as Array).is_empty():
		a = surfaces.get(default_surface, [])
	return a
