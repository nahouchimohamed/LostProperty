class_name JHBinoculars
extends Node
## A pair of binoculars held up to the eyes (child of a JHPlayer). Hold the binoculars button (right mouse /
## C / left shoulder by default: the "camcorder" action) to look through them: the view narrows into two
## round lenses, zooms in (the mouse wheel zooms further), gathers light (the scene gets brighter and the
## fog thinner, so far things show up) and the hands shake a little. Let go to lower them.
##
## Things on `glass_layer` are only seen through the lenses: the player's camera shows that render layer only
## while the binoculars are up. Scripts ask is_raised() / is_seeing(point) and listen to raised_changed.

signal raised_changed(up: bool)

## Input action held to look through them.
@export var action: StringName = &"camcorder"
## They can only be raised while this story flag is set (empty = always) and `usable` is on.
@export var owned_flag: StringName = &""
@export var usable: bool = true
## Render layer (1-20) seen only through the lenses.
@export_range(1, 20) var glass_layer: int = 19
## Field of view through the lenses, and the closest the wheel zooms.
@export var zoom_fov: float = 24.0
@export var zoom_fov_min: float = 11.0
@export var raise_seconds: float = 0.28
## Light gathered: multiplies the environment's exposure; the fog density is multiplied by fog_scale.
@export var exposure_boost: float = 2.6
@export var fog_scale: float = 0.3
## How much the view shakes in the hands (camera offset, view units).
@export var shake: float = 0.012
@export var raise_sound: AudioStream
@export var lower_sound: AudioStream
@export var zoom_sound: AudioStream

var player: JHPlayer
var raised: bool = false
var _amount: float = 0.0  # 0 lowered .. 1 fully up
var _fov_now: float = 24.0
var _base_fov: float = 70.0
var _base_sens: float = 0.0022
var _env: Environment
var _base_exposure: float = 1.0
var _base_fog: float = 0.0
var _ui: CanvasLayer
var _lens: ColorRect
var _mat: ShaderMaterial
var _sfx: AudioStreamPlayer
var _t: float = 0.0

const LENS_SHADER := """
shader_type canvas_item;
uniform float amount = 0.0;
uniform vec2 aspect = vec2(1.777, 1.0);
void fragment() {
	vec2 p = (UV - 0.5) * aspect;
	float r = 0.47;
	float d1 = length(p - vec2(-0.29, 0.0));
	float d2 = length(p - vec2(0.29, 0.0));
	float d = min(d1, d2);
	float edge = smoothstep(r - 0.05, r, d);
	float rim = smoothstep(r - 0.16, r, d) * 0.55;
	float a = max(edge, rim);
	// a faint blue-green tint of old coated glass inside the lenses
	vec3 col = mix(vec3(0.0, 0.03, 0.04), vec3(0.0), edge);
	COLOR = vec4(col, a * amount);
}
"""


func _ready() -> void:
	player = get_parent() as JHPlayer
	if not InputMap.has_action(action):
		JHInputDefaults.ensure_actions()
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = &"SFX"
	add_child(_sfx)
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	_lens = ColorRect.new()
	_lens.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = LENS_SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_lens.material = _mat
	_lens.visible = false
	_ui.add_child(_lens)
	_fov_now = zoom_fov
	if player != null:
		await player.ready
		player.camera.set_cull_mask_value(glass_layer, false)


func can_raise() -> bool:
	return usable and (owned_flag == &"" or Story.has(owned_flag))


func is_raised() -> bool:
	return raised and _amount > 0.7


## Is `point` inside the middle of the lenses right now (within `cone_deg` of where they point)?
func is_seeing(point: Vector3, cone_deg: float = 9.0) -> bool:
	if not is_raised() or player == null:
		return false
	var cam := player.camera
	var to := (point - cam.global_position).normalized()
	return (-cam.global_basis.z).dot(to) > cos(deg_to_rad(cone_deg))


func set_raised(up: bool) -> void:
	if up and not can_raise():
		up = false
	if up == raised or player == null:
		return
	raised = up
	if up:
		if _amount <= 0.0:  # (raised again while still lowering: keep the values from before)
			_base_fov = player.camera.fov
			_base_sens = player.mouse_sensitivity
			_env = player.get_world_3d().environment if player.get_world_3d() != null else null
			if _env != null:
				_base_exposure = _env.tonemap_exposure
				_base_fog = _env.fog_density
		player.camera.set_cull_mask_value(glass_layer, true)
		_play(raise_sound)
	else:
		player.camera.set_cull_mask_value(glass_layer, false)
		_play(lower_sound)
	raised_changed.emit(up)
	EventBus.event.emit(&"binoculars_up" if up else &"binoculars_down", {})


func _unhandled_input(event: InputEvent) -> void:
	if not raised or get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var step := -3.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 3.0
			var was := _fov_now
			_fov_now = clampf(_fov_now + step, zoom_fov_min, zoom_fov)
			if was != _fov_now:
				_play(zoom_sound, -10.0)


func _process(delta: float) -> void:
	if player == null or not player.is_node_ready():
		return
	var want := Input.is_action_pressed(action) and player.controls_enabled and not get_tree().paused
	if want != raised:
		set_raised(want)
	var target := 1.0 if raised else 0.0
	var before := _amount
	_amount = move_toward(_amount, target, delta / maxf(raise_seconds, 0.01))
	if _amount <= 0.0 and before <= 0.0:
		return
	var k := smoothstep(0.0, 1.0, _amount)
	player.camera.fov = lerpf(_base_fov, _fov_now, k)
	player.mouse_sensitivity = _base_sens * lerpf(1.0, _fov_now / maxf(_base_fov, 1.0), k)
	if _env != null:
		_env.tonemap_exposure = _base_exposure * lerpf(1.0, exposure_boost, k)
		_env.fog_density = _base_fog * lerpf(1.0, fog_scale, k)
	_t += delta
	player.camera.h_offset = (sin(_t * 1.7) * 0.6 + sin(_t * 4.3) * 0.25) * shake * k
	player.camera.v_offset = (sin(_t * 1.3 + 1.0) * 0.6 + sin(_t * 3.7) * 0.25) * shake * k
	_lens.visible = _amount > 0.0
	var vs := _lens.get_viewport_rect().size
	_mat.set_shader_parameter(&"amount", k)
	_mat.set_shader_parameter(&"aspect", Vector2(vs.x / maxf(vs.y, 1.0), 1.0))
	if _amount <= 0.0:
		_restore()


func _restore() -> void:
	player.camera.fov = _base_fov
	player.mouse_sensitivity = _base_sens
	player.camera.h_offset = 0.0
	player.camera.v_offset = 0.0
	if _env != null:
		_env.tonemap_exposure = _base_exposure
		_env.fog_density = _base_fog
	_lens.visible = false


func _exit_tree() -> void:
	if _amount > 0.0 and player != null and is_instance_valid(player):
		_restore()


func _play(s: AudioStream, db: float = -6.0) -> void:
	if s == null:
		return
	_sfx.stream = s
	_sfx.volume_db = db
	_sfx.play()
