class_name LPTelevision
extends Node3D
## The flat TV in the main room. When the flag `on_flag` is set, the screen shows a late local
## news programme (all text from strings.csv, Japanese with English under it), lights the room
## with a cold flicker and hums. On the third story it glitches once (a line that should not be
## there) and sets "beat:tv_glitch". No voices: the news is text and a broadcast hum.

@export var on_flag: StringName = &"tv_on"
@export var screen_size: Vector2 = Vector2(0.84, 0.46)
@export var story_keys: PackedStringArray = ["tv_news_1", "tv_news_2", "tv_news_3"]
@export var glitch_key: StringName = &"tv_glitch"
@export var ticker_key: StringName = &"tv_ticker"
@export var channel_key: StringName = &"tv_channel"
@export var seconds_per_story: float = 9.0
@export var jp_font: Font
@export var hum_sound: AudioStream
@export var glitch_sound: AudioStream
## Also used for the computer screen: colours and whether the one-time glitch can happen.
@export var glitch_enabled: bool = true
@export var bg_color: Color = Color(0.03, 0.06, 0.16)
@export var bar_color: Color = Color(0.55, 0.05, 0.06)
@export var light_color: Color = Color(0.55, 0.65, 1.0)
@export var light_strength: float = 0.9
@export var ticker_enabled: bool = true
## Footage behind the news (looped, silent). With footage the headline sits in a lower third, and the
## picture cuts to static now and then, like the TV in the konbini.
@export var videos: Array[VideoStream] = []
@export var static_every: Vector2 = Vector2(14.0, 28.0)

var _vp: SubViewport
var _screen: MeshInstance3D
var _light: OmniLight3D
var _hum: AudioStreamPlayer3D
var _sting: AudioStreamPlayer3D
var _head_ja: Label
var _head_en: Label
var _ticker: Label
var _noise: ColorRect
var _t: float = 0.0
var _story: int = -1
var _glitch_left: float = 0.0
var _video: VideoStreamPlayer
var _video_i: int = 0
var _static_in: float = 20.0
var _static_left: float = 0.0


func _ready() -> void:
	_build_screen()
	EventBus.flag_changed.connect(func(f: StringName, _v: Variant) -> void:
		if f == on_flag:
			_apply())
	EventBus.state_loaded.connect(_apply)
	_apply()


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", col)
	if jp_font != null:
		l.add_theme_font_override(&"font", jp_font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build_screen() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(640, 352)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var bg := ColorRect.new()
	bg.color = bg_color
	bg.size = Vector2(640, 352)
	_vp.add_child(bg)
	if not videos.is_empty():
		_video = VideoStreamPlayer.new()
		_video.size = Vector2(640, 352)
		_video.expand = true
		_video.volume_db = -80.0
		_video.stream = videos[0]
		_video.finished.connect(_next_video)
		_vp.add_child(_video)
		var third := ColorRect.new()
		third.color = Color(bg_color, 0.86)
		third.position = Vector2(0, 196)
		third.size = Vector2(640, 116)
		_vp.add_child(third)
	var bar := ColorRect.new()
	bar.color = bar_color
	bar.position = Vector2(0, 18)
	bar.size = Vector2(250, 40)
	_vp.add_child(bar)
	var ch := _label(24, Color.WHITE)
	ch.text = tr(channel_key)
	ch.position = Vector2(14, 22)
	ch.size = Vector2(240, 34)
	_vp.add_child(ch)
	var foot := _video != null
	_head_ja = _label(22 if foot else 34, Color(0.97, 0.97, 0.95))
	_head_ja.position = Vector2(22, 202) if foot else Vector2(28, 92)
	_head_ja.size = Vector2(596, 66) if foot else Vector2(584, 130)
	_vp.add_child(_head_ja)
	_head_en = _label(13 if foot else 20, Color(0.75, 0.8, 0.88))
	_head_en.position = Vector2(22, 262) if foot else Vector2(28, 228)
	_head_en.size = Vector2(596, 42) if foot else Vector2(584, 70)
	_vp.add_child(_head_en)
	var strip := ColorRect.new()
	strip.color = Color(0.9, 0.9, 0.86)
	strip.visible = ticker_enabled
	strip.position = Vector2(0, 312)
	strip.size = Vector2(640, 40)
	_vp.add_child(strip)
	_ticker = _label(22, Color(0.08, 0.08, 0.1))
	_ticker.autowrap_mode = TextServer.AUTOWRAP_OFF
	_ticker.position = Vector2(640, 316)
	_ticker.text = tr(ticker_key)
	_ticker.visible = ticker_enabled
	_vp.add_child(_ticker)
	_noise = ColorRect.new()
	_noise.size = Vector2(640, 352)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform float amount = 0.0;\nfloat h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}\nvoid fragment(){float n=h(floor(UV*vec2(160.0,88.0))+fract(TIME*37.0));COLOR=vec4(vec3(n),amount*0.9);}"
	mat.shader = sh
	_noise.material = mat
	_vp.add_child(_noise)

	_screen = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = screen_size
	_screen.mesh = q
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = _vp.get_texture()
	sm.emission_enabled = true
	sm.emission_texture = _vp.get_texture()
	sm.emission_energy_multiplier = 0.6
	_screen.material_override = sm
	add_child(_screen)
	_light = OmniLight3D.new()
	_light.light_color = light_color
	_light.omni_range = 3.2
	_light.light_energy = 0.0
	_light.position = Vector3(0, 0, 0.5)
	_light.shadow_enabled = true
	add_child(_light)
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = hum_sound
	_hum.bus = &"Ambience"
	_hum.volume_db = -20.0
	_hum.unit_size = 2.0
	_hum.finished.connect(func() -> void:
		if Story.has(on_flag):
			_hum.play())
	add_child(_hum)
	_sting = AudioStreamPlayer3D.new()
	_sting.stream = glitch_sound
	_sting.bus = &"SFX"
	_sting.volume_db = -6.0
	add_child(_sting)


func _apply() -> void:
	var on := Story.has(on_flag)
	_screen.visible = on
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	set_process(on)
	if _video != null:
		if on:
			_video.play()
		else:
			_video.stop()
	if on:
		_t = 0.0
		_story = -1
		_static_in = randf_range(static_every.x, static_every.y) * 0.5
		_next_story()
		if hum_sound != null and not _hum.playing:
			_hum.play()
	else:
		_light.light_energy = 0.0
		_hum.stop()


func _next_video() -> void:
	_video_i = (_video_i + 1) % videos.size()
	_video.stream = videos[_video_i]
	_video.play()


func _next_story() -> void:
	_story = (_story + 1) % story_keys.size()
	_head_ja.text = JHLoc.ja(StringName(story_keys[_story]))
	_head_en.text = JHLoc.en(StringName(story_keys[_story]))
	# once, during the third story, the broadcast slips
	if glitch_enabled and _story == 2 and not Story.has(&"beat:tv_glitch"):
		_glitch_left = -3.0  # starts 3 s into the story


func _process(delta: float) -> void:
	_t += delta
	_ticker.position.x -= 70.0 * delta
	if _ticker.position.x < -_ticker.size.x:
		_ticker.position.x = 640.0
	var flicker := 0.75 + 0.25 * sin(_t * 7.0) * sin(_t * 2.3) + randf() * 0.08
	_light.light_energy = light_strength * flicker
	var noise := 0.04
	if _glitch_left < 0.0:
		_glitch_left = minf(_glitch_left + delta, 0.0)
		if is_zero_approx(_glitch_left):
			_glitch_left = 1.4
			Story.set_flag(&"beat:tv_glitch", true)
			_head_ja.text = JHLoc.ja(glitch_key)
			_head_en.text = JHLoc.en(glitch_key)
			if glitch_sound != null:
				_sting.play()
	elif _glitch_left > 0.0:
		_glitch_left -= delta
		noise = 0.35 + randf() * 0.4
		_light.light_energy = randf() * 1.4
		if _glitch_left <= 0.0:
			_glitch_left = 0.0
			_head_ja.text = JHLoc.ja(StringName(story_keys[_story]))
			_head_en.text = JHLoc.en(StringName(story_keys[_story]))
	# now and then the picture breaks up into static for a moment
	if _video != null and _glitch_left == 0.0:
		if _static_left > 0.0:
			_static_left -= delta
			noise = 0.95
			_hum.volume_db = -8.0
			if _static_left <= 0.0:
				_hum.volume_db = -20.0
				_static_in = randf_range(static_every.x, static_every.y)
		else:
			_static_in -= delta
			if _static_in <= 0.0:
				_static_left = randf_range(0.4, 1.6)
	(_noise.material as ShaderMaterial).set_shader_parameter(&"amount", noise)
	if _t >= seconds_per_story:
		_t = 0.0
		_next_story()
