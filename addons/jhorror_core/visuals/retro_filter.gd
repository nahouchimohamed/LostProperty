class_name JHRetroFilter
extends CanvasLayer
## Full-screen retro look over the 3D view. Follows the "retro_preset", "brightness" and
## "quality" settings. UI must use a CanvasLayer with a higher layer number to stay sharp.

@export var presets: Array[JHRetroPreset] = []
## Low quality multiplies the render scale (for weak computers).
@export_range(0.3, 1.0, 0.05) var low_quality_scale: float = 0.7

var _rect: ColorRect
var _mat: ShaderMaterial
var forced_preset: int = -1  # set by the asset gallery to compare clean/retro


func _ready() -> void:
	layer = 1
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://addons/jhorror_core/visuals/retro_filter.gdshader")
	_rect.material = _mat
	add_child(_rect)
	Settings.changed.connect(func(_k: StringName) -> void: apply())
	apply()


func current_index() -> int:
	return forced_preset if forced_preset >= 0 else int(Settings.get_value(&"retro_preset"))


func apply() -> void:
	if presets.is_empty():
		return
	var p := presets[clampi(current_index(), 0, presets.size() - 1)]
	var q := 1.0 if int(Settings.get_value(&"quality")) >= 1 else low_quality_scale
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = clampf(p.render_scale * q, 0.25, 1.0)
	_mat.set_shader_parameter(&"brightness", float(Settings.get_value(&"brightness")))
	_mat.set_shader_parameter(&"contrast", p.contrast)
	_mat.set_shader_parameter(&"saturation", p.saturation)
	_mat.set_shader_parameter(&"tint", Vector3(p.tint.r, p.tint.g, p.tint.b))
	_mat.set_shader_parameter(&"grain", p.grain)
	_mat.set_shader_parameter(&"dither_levels", p.dither_levels)
	_mat.set_shader_parameter(&"vignette", p.vignette)
	_mat.set_shader_parameter(&"chroma_shift", p.chroma_shift)
	_mat.set_shader_parameter(&"vhs_wobble", p.vhs_wobble)
	_mat.set_shader_parameter(&"scanlines", p.scanlines)
	_mat.set_shader_parameter(&"black_lift", p.black_lift)


func cycle_forced() -> void:
	forced_preset = (current_index() + 1) % maxi(presets.size(), 1)
	apply()
