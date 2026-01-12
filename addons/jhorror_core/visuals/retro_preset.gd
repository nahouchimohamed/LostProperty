class_name JHRetroPreset
extends Resource
## Settings for one look of the retro filter (Clean, Retro, Heavy VHS).

@export var name_key: StringName = &""
@export_range(0.25, 1.0, 0.05) var render_scale: float = 1.0
@export var contrast: float = 1.0
@export var saturation: float = 1.0
@export var tint: Color = Color.WHITE
@export var grain: float = 0.0
@export var dither_levels: float = 0.0
@export var vignette: float = 0.0
@export var chroma_shift: float = 0.0
@export var vhs_wobble: float = 0.0
@export var scanlines: float = 0.0
@export var black_lift: float = 0.0
