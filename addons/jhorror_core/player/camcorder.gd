class_name JHCamcorder
extends Node
## A handheld camcorder with night vision, held up to the eye (child of a JHPlayer).
##
## Press the camcorder button (right mouse / C / left shoulder) to raise or lower it. Raised, the view is
## the viewfinder: REC and a running timecode, the battery, and green night vision that lights up the
## dark (an infrared lamp on the camera and a boosted picture). Night vision drains the battery; when it
## is empty the picture goes dim and noisy until a battery is added (add_battery). The mouse wheel zooms.
##
## Things on `tape_layer` are only seen through the camera: the player's camera shows that render layer
## only while the camcorder is up. Scares can ask is_seeing(point) and listen to raised_changed or the
## EventBus events "camcorder_up" / "camcorder_down".

signal raised_changed(up: bool)
signal battery_changed(level: float)

## The camcorder can only be raised while this story flag is set (empty = always).
@export var owned_flag: StringName = &""
## Render layer (1-20) seen only through the camcorder.
@export_range(1, 20) var tape_layer: int = 16
## Seconds of night vision a full battery gives.
@export var battery_seconds: float = 150.0
@export_range(0.0, 1.0) var battery: float = 1.0
## Brightness lift of the environment while night vision is on (multiplies the tonemap exposure).
@export var exposure_boost: float = 2.4
## The camera's infrared lamp (seen only in night vision).
@export var ir_energy: float = 1.3
@export var ir_range: float = 10.0
## Field of view while raised, as a share of the normal one; the wheel zooms between these.
@export var fov_scale: float = 0.86
@export var zoom_min_scale: float = 0.4
@export_group("Sounds")
@export var raise_sound: AudioStream
@export var lower_sound: AudioStream
@export var low_battery_sound: AudioStream
@export var zoom_sound: AudioStream

var raised: bool = false
var player: JHPlayer
var _ui: CanvasLayer
var _screen: ColorRect
var _frame: Control
var _rec: Label
var _time: Label
var _mode: Label
var _zoom_label: Label
var _low: Label
var _ir: OmniLight3D
var _env: Environment
var _base_exposure: float = 1.0
var _tape_time: float = 0.0
var _zoom: float = 1.0
var _blink: float = 0.0
var _low_warned: bool = false
var _sfx: AudioStreamPlayer
var _glitch: float = 0.0


func _ready() -> void:
	player = get_parent() as JHPlayer
	if InputMap.has_action(&"camcorder") == false:
		JHInputDefaults.ensure_actions()
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = &"SFX"
	add_child(_sfx)
	_build_ui()
	if player != null:
		await player.ready
		player.camera.set_cull_mask_value(tape_layer, false)
		_ir = OmniLight3D.new()
		_ir.name = "CamcorderIR"
		_ir.light_color = Color(0.9, 1.0, 0.92)
		_ir.light_energy = ir_energy
		_ir.omni_range = ir_range
		_ir.omni_attenuation = 1.2
		_ir.shadow_enabled = false
		_ir.light_cull_mask = 0xFFFFF
		_ir.visible = false
		player.camera.add_child(_ir)


func can_raise() -> bool:
	return owned_flag == &"" or Story.has(owned_flag)


func is_raised() -> bool:
	return raised


func night_vision_on() -> bool:
	return raised and battery > 0.0


func add_battery(amount: float = 1.0) -> void:
	battery = clampf(battery + amount, 0.0, 1.0)
	_low_warned = battery < 0.2
	battery_changed.emit(battery)
	_apply()


## A burst of interference on the picture (0..1), fading over `seconds`.
func interference(amount: float, seconds: float = 0.6) -> void:
	_glitch = maxf(_glitch, amount)
	var t := create_tween()
	t.tween_property(self, "_glitch", 0.0, seconds)


func raise() -> void:
	if raised or player == null:
		return
	raised = true
	_play(raise_sound)
	_apply()
	raised_changed.emit(true)
	EventBus.event.emit(&"camcorder_up", {})


func lower() -> void:
	if not raised:
		return
	raised = false
	_play(lower_sound)
	_apply()
	raised_changed.emit(false)
	EventBus.event.emit(&"camcorder_down", {})


## True when the camcorder is up and `point` is on its screen, within `max_dist` and not behind a wall.
func is_seeing(point: Vector3, max_dist: float = 30.0) -> bool:
	if not raised or player == null:
		return false
	var cam := player.camera
	if not cam.is_position_in_frustum(point) or cam.global_position.distance_to(point) > max_dist:
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, point, 1)
	q.exclude = [player.get_rid()]
	return cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _input(event: InputEvent) -> void:
	if player == null or get_tree().paused:
		return
	if event.is_action_pressed(&"camcorder") and not event.is_echo():
		# the right mouse button also puts back a carried thing: leave that to the interactor
		if event is InputEventMouseButton and (player.interactor.carried != null or player.interactor.is_holding()):
			return
		if not player.controls_enabled or not can_raise():
			return
		if raised:
			lower()
		else:
			raise()
		get_viewport().set_input_as_handled()
	elif raised and event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var b := (event as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_WHEEL_UP or b == MOUSE_BUTTON_WHEEL_DOWN:
			var old := _zoom
			_zoom = clampf(_zoom + (0.12 if b == MOUSE_BUTTON_WHEEL_UP else -0.12), 1.0, fov_scale / zoom_min_scale)
			if not is_equal_approx(old, _zoom):
				_play(zoom_sound, -10.0)
			_apply_fov()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not raised:
		return
	_tape_time += delta
	_blink += delta
	if battery > 0.0:
		battery = maxf(battery - delta / maxf(battery_seconds, 1.0), 0.0)
		battery_changed.emit(battery)
		if battery < 0.2 and not _low_warned:
			_low_warned = true
			_play(low_battery_sound, -6.0)
		if battery <= 0.0:
			_apply()
	_rec.visible = fmod(_blink, 1.0) < 0.6
	var s := int(_tape_time)
	_time.text = "%02d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	_low.visible = battery < 0.2 and fmod(_blink, 0.8) < 0.5
	(_screen.material as ShaderMaterial).set_shader_parameter(&"glitch", _glitch)
	_frame.queue_redraw()


func _apply() -> void:
	if player == null:
		return
	var nv := night_vision_on()
	_ui.visible = raised
	player.camera.set_cull_mask_value(tape_layer, raised)
	if _ir != null:
		_ir.visible = nv
	(_screen.material as ShaderMaterial).set_shader_parameter(&"night_vision", 1.0 if nv else 0.0)
	_mode.text = tr(&"cam_night_vision") if nv else tr(&"cam_no_battery")
	_set_exposure(nv)
	_apply_fov()


func _apply_fov() -> void:
	if player == null:
		return
	var base := float(Settings.get_value(&"fov"))
	player.camera.fov = base * fov_scale / _zoom if raised else base
	_zoom_label.text = "x%.1f" % _zoom


func _set_exposure(on: bool) -> void:
	if _env == null:
		var we := get_tree().root.find_children("*", "WorldEnvironment", true, false)
		if we.is_empty() or (we[0] as WorldEnvironment).environment == null:
			return
		_env = (we[0] as WorldEnvironment).environment
		_base_exposure = _env.tonemap_exposure
	_env.tonemap_exposure = _base_exposure * (exposure_boost if on else 1.0)


func _exit_tree() -> void:
	if _env != null:
		_env.tonemap_exposure = _base_exposure


func _play(s: AudioStream, db: float = -4.0) -> void:
	if s == null:
		return
	_sfx.stream = s
	_sfx.volume_db = db
	_sfx.play()


# --- the viewfinder ---------------------------------------------------------------------------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.name = "CamcorderView"
	_ui.layer = 2
	_ui.visible = false
	add_child(_ui)
	_screen = ColorRect.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://addons/jhorror_core/player/night_vision.gdshader")
	_screen.material = sm
	_ui.add_child(_screen)
	_frame = Control.new()
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	_ui.add_child(_frame)
	_rec = _label("REC", Color(1.0, 0.22, 0.2), Vector2(0.08, 0.16), 30)
	_time = _label("00:00:00", Color(0.92, 0.95, 0.92), Vector2(0.08, 0.21), 22)
	_mode = _label("", Color(0.92, 0.95, 0.92), Vector2(0.08, 0.86), 20)
	_zoom_label = _label("x1.0", Color(0.92, 0.95, 0.92), Vector2(0.86, 0.86), 20)
	_low = _label("", Color(1.0, 0.3, 0.25), Vector2(0.42, 0.86), 22)
	_low.text = tr(&"cam_battery_low")


func _label(text: String, c: Color, at: Vector2, px: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override(&"font_color", c)
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.6))
	l.anchor_left = at.x
	l.anchor_right = at.x
	l.anchor_top = at.y
	l.anchor_bottom = at.y
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(l)
	return l


func _draw_frame() -> void:
	var sz := _frame.size
	var c := Color(0.92, 0.95, 0.92, 0.85)
	var m := Vector2(sz.x * 0.05, sz.y * 0.06)
	var arm := sz.y * 0.07
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var p := Vector2(lerpf(m.x, sz.x - m.x, corner.x), lerpf(m.y, sz.y - m.y, corner.y))
		var dx := arm if corner.x == 0 else -arm
		var dy := arm if corner.y == 0 else -arm
		_frame.draw_line(p, p + Vector2(dx, 0), c, 3.0)
		_frame.draw_line(p, p + Vector2(0, dy), c, 3.0)
	# centre mark
	var ctr := sz * 0.5
	_frame.draw_line(ctr - Vector2(14, 0), ctr + Vector2(14, 0), Color(c, 0.5), 2.0)
	_frame.draw_line(ctr - Vector2(0, 14), ctr + Vector2(0, 14), Color(c, 0.5), 2.0)
	# the red recording dot next to REC
	if _rec.visible:
		_frame.draw_circle(_rec.position + Vector2(-18, _rec.size.y * 0.5), 9.0, Color(1.0, 0.2, 0.18))
	# battery: an outline with four bars
	var bw := sz.y * 0.075
	var bh := bw * 0.45
	var bp := Vector2(sz.x - m.x - bw - 20, m.y + 18)
	_frame.draw_rect(Rect2(bp, Vector2(bw, bh)), c, false, 2.5)
	_frame.draw_rect(Rect2(bp + Vector2(bw, bh * 0.3), Vector2(5, bh * 0.4)), c)
	var bars := ceili(battery * 4.0)
	var bc := c if battery >= 0.2 else Color(1.0, 0.3, 0.25)
	for i in bars:
		_frame.draw_rect(Rect2(bp + Vector2(4 + i * (bw - 8) / 4.0, 4), Vector2((bw - 8) / 4.0 - 3, bh - 8)), bc)
