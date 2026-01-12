class_name JHGalleryEntry
extends Resource
## One asset shown in the asset gallery: a model (scene) or a sound.

@export var display_name: String = ""
@export var author: String = ""
@export var licence: String = ""
@export var ai_evidence: String = ""
@export_file("*.tscn", "*.gltf", "*.glb", "*.scn") var scene_path: String = ""
@export var sound: AudioStream
## Scale applied in the gallery so the model shows at real size (e.g. 0.01 for centimetres).
@export var scale: float = 1.0
@export var rotation_deg: Vector3 = Vector3.ZERO
