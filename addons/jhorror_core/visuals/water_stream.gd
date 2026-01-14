class_name JHWaterStream
extends Node3D
## A thin stream of running water falling from this node's position, with a small splash where
## it lands. Visible while any flag in `when_flags` is set, or while the player is holding an
## action on `interactable` (e.g. filling a jug). An effect, not a prop: it is drawn by a shader.

@export var when_flags: PackedStringArray = []
## An interactable whose hold should also turn the water on (optional).
@export var interactable: NodePath
@export var length: float = 0.2
@export var radius: float = 0.006
@export var tint: Color = Color(0.78, 0.86, 0.95, 0.5)

const SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float s = n(vec2(UV.x * 8.0, UV.y * 14.0 - TIME * 9.0));
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = tint.rgb + s * 0.18;
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	ALPHA = clamp(tint.a * (0.55 + 0.7 * s) + fres * 0.35, 0.0, 0.92);
}
"""

var _mesh: MeshInstance3D
var _splash: GPUParticles3D
var _holding: bool = false
## Turned on from code, e.g. while a carried jug is tilted (JHCarryable.set_pouring).
var forced: bool = false:
	set(v):
		forced = v
		if is_node_ready():
			_apply()


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius * 0.75
	c.height = length
	c.radial_segments = 8
	c.rings = 1
	_mesh.mesh = c
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	m.shader = sh
	m.set_shader_parameter(&"tint", tint)
	_mesh.material_override = m
	_mesh.position = Vector3(0, -length * 0.5, 0)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)

	_splash = GPUParticles3D.new()
	_splash.amount = 24
	_splash.lifetime = 0.35
	_splash.position = Vector3(0, -length, 0)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 70.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3(0, -6.0, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	_splash.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.008, 0.008)
	var qm := StandardMaterial3D.new()
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = Color(0.85, 0.9, 1.0, 0.6)
	q.material = qm
	_splash.draw_pass_1 = q
	_splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_splash)

	EventBus.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _apply())
	EventBus.state_loaded.connect(_apply)
	var it := get_node_or_null(interactable)
	if it is JHInteractable:
		var ji := it as JHInteractable
		ji.hold_progress.connect(func(_p: float) -> void:
			if not _holding:
				_holding = true
				_apply())
		ji.hold_cancelled.connect(func() -> void:
			_holding = false
			_apply())
		ji.used.connect(func(_a: Node) -> void:
			_holding = false
			_apply())
	_apply()


func is_running() -> bool:
	return forced or _holding or (not when_flags.is_empty() and not Story.has_none(when_flags))


func _apply() -> void:
	var on := is_running()
	_mesh.visible = on
	_splash.emitting = on
	set_process(on)


func _process(_delta: float) -> void:
	# water always falls straight down, even from a tilted jug
	global_basis = Basis.IDENTITY
