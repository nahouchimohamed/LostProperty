class_name LPTapeLockerView
extends CanvasLayer
## Hiding in a locker (core JHHideSpot) in "The tape": the view from inside. The locker model is hidden while the
## dreamer is in it, so the camera sees the corridor; over the screen lies the inside of the locker door, dark,
## with its horizontal vent slits letting a little of the outside through. The slits stay fixed to the door: turn
## your head and they slide away. Slow breathing sways the view. Hooked to every hide spot's entered/left signals.

## How strongly the dreamer breathes (camera roll in degrees, head rise in metres).
@export var sway_roll_deg: float = 0.45
@export var sway_rise: float = 0.012
## Screen share the slits slide per radian of turning (they are part of the door, not of the eye).
@export var slide_per_rad: float = 0.9
## Eyes used to the dark: the level's ambient light is multiplied by this while inside (so the corridor and
## whoever walks it can be made out through the slits), and the exposure by `adapt_exposure`.
@export var adapt_ambient: float = 6.0
@export var adapt_exposure: float = 1.8
## A faint cold light in front of the locker while inside (the eyes' adaptation, made visible): energy, range.
@export var peek_light_energy: float = 0.3
@export var peek_light_range: float = 6.0

const SHADER := """
shader_type canvas_item;
uniform vec2 offset = vec2(0.0);      // where the vent sits (screen share, from the centre)
uniform float slits = 5.0;            // how many slits
uniform vec2 area = vec2(0.72, 0.42); // the vent's size, as a share of the screen height
uniform float open_share = 0.46;      // the open part of each slit
uniform float fade = 0.0;             // 0 shown, 1 gone
uniform float aspect = 1.777;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV - vec2(0.5) - offset;
	uv.x *= aspect;
	vec2 a = abs(uv) / (area * 0.5);
	float inside = step(a.x, 1.0) * step(a.y, 1.0);
	float row = (uv.y / area.y + 0.5) * slits;
	float f = fract(row);
	float edge = 0.5 - open_share * 0.5;
	// each slit: soft-edged, a little uneven (dented sheet metal), narrower at its ends
	float wob = (h(vec2(floor(row), 3.0)) - 0.5) * 0.06;
	float taper = 1.0 - smoothstep(0.86, 1.0, a.x);
	float open = smoothstep(edge + wob, edge + wob + 0.06, f) * (1.0 - smoothstep(1.0 - edge + wob - 0.06, 1.0 - edge + wob, f)) * taper;
	// a hair of light down the door's edge, on the right
	float crack = (1.0 - smoothstep(0.0, 0.004, abs(uv.x - 0.62))) * (1.0 - smoothstep(0.2, 0.5, abs(uv.y))) * 0.55;
	float see = max(open * inside, crack);
	// the inside of the door: near black painted steel, a faint sheen
	vec3 steel = vec3(0.006, 0.007, 0.008) * (0.8 + 0.4 * h(floor(SCREEN_UV * vec2(240.0, 135.0))));
	float alpha = (1.0 - see * 0.92) * (1.0 - fade);
	COLOR = vec4(steel, alpha);
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial
var _spot: Node3D
var _player: JHPlayer
var _hidden_model: Node3D
var _yaw0: float = 0.0
var _t: float = 0.0
var _head_y: float = 0.0
var _env: Environment
var _amb0: float = 0.0
var _exp0: float = 1.0
var _adapt: Tween
var _light: OmniLight3D


func _ready() -> void:
	layer = 3  # over the camcorder's viewfinder, under the HUD's lines and prompts
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)
	for s: Node in get_tree().get_nodes_in_group(&"hide_spot"):
		_hook(s)
	get_tree().node_added.connect(func(n: Node) -> void:
		if n.is_in_group(&"hide_spot"):
			_hook(n))
	set_process(false)


func _hook(s: Node) -> void:
	if not s.has_signal(&"entered") or s.is_connected(&"entered", _on_entered):
		return
	s.connect(&"entered", _on_entered.bind(s))
	s.connect(&"left", _on_left.bind(s))


func is_inside() -> bool:
	return _spot != null


func _on_entered(s: Node) -> void:
	_spot = s as Node3D
	_player = get_tree().get_first_node_in_group(&"player") as JHPlayer
	if _player == null:
		return
	_yaw0 = _player.rotation.y
	_head_y = _player.head.position.y
	# the locker itself would fill the view: hide its model while inside (nobody outside sees it meanwhile)
	_hidden_model = _spot.get_node_or_null("Locker") as Node3D
	if _hidden_model != null:
		_hidden_model.visible = false
	var we := get_tree().current_scene.find_child("Env", false, false) as WorldEnvironment
	_env = we.environment if we != null else null
	if _env != null:
		_amb0 = _env.ambient_light_energy
		_exp0 = _env.tonemap_exposure
		_adapt = create_tween().set_parallel(true)
		_adapt.tween_property(_env, "ambient_light_energy", _amb0 * adapt_ambient, 1.5)
		_adapt.tween_property(_env, "tonemap_exposure", _exp0 * adapt_exposure, 1.5)
	if _light == null:
		_light = OmniLight3D.new()
		_light.light_color = Color(0.62, 0.7, 0.9)
		_light.shadow_enabled = false
		_light.omni_attenuation = 1.4
		get_tree().current_scene.add_child(_light)
	var out := _spot.get_node_or_null("Out") as Node3D
	var at := out.global_position if out != null else _spot.global_position
	_light.global_position = at + (-_spot.get_node("Inside").global_basis.z if _spot.has_node("Inside") else Vector3.ZERO) * 1.2 + Vector3(0, 1.9, 0)
	_light.omni_range = peek_light_range
	_light.light_energy = 0.0
	_light.visible = true
	create_tween().tween_property(_light, "light_energy", peek_light_energy, 1.5)
	_t = 0.0
	_rect.visible = true
	_mat.set_shader_parameter(&"fade", 1.0)
	create_tween().tween_method(func(v: float) -> void: _mat.set_shader_parameter(&"fade", v), 1.0, 0.0, 0.25)
	set_process(true)


func _on_left(s: Node) -> void:
	if s != _spot:
		return
	if _hidden_model != null:
		_hidden_model.visible = true
	_hidden_model = null
	_spot = null
	_rect.visible = false
	if _light != null:
		_light.visible = false
	if _adapt != null:
		_adapt.kill()
		_adapt = null
	if _env != null:
		_env.ambient_light_energy = _amb0
		_env.tonemap_exposure = _exp0
		_env = null
	if _player != null:
		_player.camera.rotation.z = 0.0
		_player.head.position.y = _head_y
	set_process(false)


func _process(delta: float) -> void:
	if _spot == null or _player == null:
		return
	_t += delta
	var vs := get_viewport().get_visible_rect().size
	_mat.set_shader_parameter(&"aspect", vs.x / maxf(vs.y, 1.0))
	# the slits belong to the door: looking away slides them off
	var dy := wrapf(_player.rotation.y - _yaw0, -PI, PI)
	var dp := _player.head.rotation.x
	_mat.set_shader_parameter(&"offset", Vector2(dy * slide_per_rad * 0.6, dp * slide_per_rad))
	# slow, held breathing
	var b := sin(_t * TAU * 0.23)
	_player.camera.rotation.z = deg_to_rad(sway_roll_deg) * sin(_t * TAU * 0.11 + 0.7)
	_player.head.position.y = _head_y + b * sway_rise
