class_name JHTvChannel
extends SubViewport
## What an old TV shows: a looping video, cut now and then by a burst of static (with a hiss), and
## sometimes by a few seconds of a security-camera feed. Point a screen material at this viewport's
## texture. glitch() and show_feed() let a story beat force either one.

@export var videos: Array[VideoStream] = []
## Another viewport to cut to after some static bursts (e.g. the shop's camera feed). Optional.
@export var feed_viewport: NodePath
@export var feed_chance: float = 0.3
@export var static_sound: AudioStream
## An AudioStreamPlayer3D at the TV, used for the hiss.
@export var sound_player: NodePath
@export var static_every: Vector2 = Vector2(25.0, 70.0)
@export var static_length: Vector2 = Vector2(0.5, 2.2)

const NOISE := """shader_type canvas_item;
uniform float strength = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 px = floor(UV * vec2(160.0, 120.0));
	float n = h(px + floor(TIME * 30.0) * 1.37);
	float band = smoothstep(0.0, 0.08, abs(fract(UV.y * 1.5 - TIME * 0.7) - 0.5));
	COLOR = vec4(vec3(n * (0.55 + 0.45 * band)), strength);
}
"""

var _video: VideoStreamPlayer
var _noise: ColorRect
var _feed: TextureRect
var _sound: AudioStreamPlayer3D
var _next: float = 0.0
var _busy: bool = false
var _index: int = 0


func _ready() -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var full := func(c: Control) -> void:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(c)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	full.call(bg)
	_video = VideoStreamPlayer.new()
	_video.expand = true
	_video.volume_db = -80.0
	_video.finished.connect(_next_video)
	full.call(_video)
	_feed = TextureRect.new()
	_feed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_feed.stretch_mode = TextureRect.STRETCH_SCALE
	_feed.visible = false
	full.call(_feed)
	_noise = ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = NOISE
	_noise.material = m
	_noise.visible = false
	full.call(_noise)
	if not feed_viewport.is_empty():
		var vp := get_node_or_null(feed_viewport) as Viewport
		if vp != null:
			_feed.texture = vp.get_texture()
	_sound = get_node_or_null(sound_player) as AudioStreamPlayer3D
	if not videos.is_empty():
		_index = randi() % videos.size()
		_play_video()
	_schedule()


func _play_video() -> void:
	_video.stream = videos[_index]
	_video.play()


func _next_video() -> void:
	_index = (_index + 1) % videos.size()
	_play_video()


func _schedule() -> void:
	_next = randf_range(static_every.x, static_every.y)


func _process(delta: float) -> void:
	if _busy:
		return
	_next -= delta
	if _next <= 0.0:
		var to_feed := _feed.texture != null and randf() < feed_chance
		await glitch(randf_range(static_length.x, static_length.y))
		if to_feed:
			await show_feed(randf_range(4.0, 8.0))
			await glitch(randf_range(0.3, 0.8))
		_schedule()


## Static for this long (seconds), with the hiss.
func glitch(seconds: float) -> void:
	_busy = true
	_noise.visible = true
	if _sound != null and static_sound != null:
		_sound.stream = static_sound
		_sound.play()
	await get_tree().create_timer(seconds, false).timeout
	_noise.visible = false
	if _sound != null:
		_sound.stop()
	_busy = false


## The camera feed for this long instead of the video (nothing happens without a feed_viewport).
func show_feed(seconds: float) -> void:
	if _feed.texture == null:
		return
	_busy = true
	_feed.visible = true
	await get_tree().create_timer(seconds, false).timeout
	_feed.visible = false
	_busy = false


## True while static is showing (tests).
func is_static() -> bool:
	return _noise != null and _noise.visible
