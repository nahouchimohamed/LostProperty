extends Node3D
## The tape's playback in the dream "The tape" (Shirasagi Hospital): Sora plugs his camcorder into the security
## office's old monitor and the screen fills the view. Each clip moves one camera (in the VP SubViewport)
## from marker Clips/<clip>_A to Clips/<clip>_B while the figures only the tape has on it (Figs/*, render layer
## 17) stand where they were never seen. The clips: the three shots he took (those he really took), one
## timed 03:12 that he never filmed (Kenji, in the room behind the morgue), and the last one: this office, now.
## play() is awaited by the level; it hands back when the screen goes black.

signal clip_started(id: StringName)

@export var static_sound: AudioStream
@export var whirr_sound: AudioStream
@export var click_sound: AudioStream
@export var sting_sound: AudioStream

## id, the flag the shot needs (empty: always), the timestamp key, seconds, the nodes shown (level paths),
## night vision, Kenji's lines (subtitles).
const CLIPS: Array[Dictionary] = [
	{"id": &"reception", "flag": &"tape_filmed_reception", "stamp": &"tape_pb_stamp_1", "sec": 4.2, "show": ["Playback/Figs/Reception"]},
	{"id": &"room4", "flag": &"tape_filmed_room4", "stamp": &"tape_pb_stamp_2", "sec": 4.2, "show": ["Playback/Figs/Room4", "Scares/TapeSayo"]},
	{"id": &"ward", "flag": &"tape_filmed_ward", "stamp": &"tape_pb_stamp_3", "sec": 5.5, "show": ["Playback/Figs/Ward"]},
	{"id": &"kenji", "flag": &"", "stamp": &"tape_pb_stamp_4", "sec": 8.0, "show": ["Playback/Figs/Kenji"], "nv": true,
		"lines": [&"tape_pb_kenji_1", &"tape_pb_kenji_2"]},
	{"id": &"live", "flag": &"", "stamp": &"tape_pb_stamp_5", "sec": 2.8, "show": ["Playback/Figs/LiveDoor"]},
	{"id": &"live2", "flag": &"", "stamp": &"tape_pb_stamp_5", "sec": 1.1, "show": ["Playback/Figs/LiveBehind"], "jump": true},
]

var playing: bool = false
var _vp: SubViewport
var _cam: Camera3D
var _layer: CanvasLayer
var _screen: TextureRect
var _noise: ColorRect
var _stamp: Label
var _play_label: Label
var _sfx: AudioStreamPlayer
var _hiss: AudioStreamPlayer
var _level: Node


func _ready() -> void:
	_level = get_parent()
	_vp = get_node("VP") as SubViewport
	_cam = _vp.get_node("Cam") as Camera3D
	_layer = CanvasLayer.new()
	_layer.layer = 8
	_layer.visible = false
	add_child(_layer)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(bg)
	_screen = TextureRect.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_screen.texture = _vp.get_texture()
	_layer.add_child(_screen)
	_noise = ColorRect.new()
	_noise.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noise.color = Color(0.7, 0.72, 0.7, 0.0)
	_layer.add_child(_noise)
	_play_label = _label(Vector2(90, 60), 34)
	_stamp = _label(Vector2(0, 0), 34)
	_stamp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_stamp.offset_left = -560.0
	_stamp.offset_top = -120.0
	_stamp.offset_right = -110.0
	_stamp.offset_bottom = -70.0
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = &"SFX"
	add_child(_sfx)
	_hiss = AudioStreamPlayer.new()
	_hiss.bus = &"SFX"
	_hiss.stream = static_sound
	_hiss.volume_db = -24.0
	add_child(_hiss)
	for n: Node in get_node("Figs").get_children():
		(n as Node3D).visible = false


func _label(at: Vector2, px: int) -> Label:
	var l := Label.new()
	l.position = at
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", Color(0.92, 0.95, 0.9))
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override(&"shadow_offset_x", 3)
	l.add_theme_constant_override(&"shadow_offset_y", 3)
	_layer.add_child(l)
	return l


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _play(s: AudioStream, db: float = -6.0) -> void:
	if s == null:
		return
	_sfx.stream = s
	_sfx.volume_db = db
	_sfx.play()


## Play the tape on the full screen. `hud` shows Kenji's lines over it.
func play(hud: JHHud) -> void:
	if playing:
		return
	playing = true
	_layer.visible = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_hiss.play()
	_play_label.text = tr(&"tape_pb_play")
	await _static(0.7, 0.9)
	var hidden_again: Array[Node3D] = []
	for c: Dictionary in CLIPS:
		var flag: StringName = c.get("flag", &"")
		if flag != &"" and not Story.has(flag):
			continue
		var id: StringName = c["id"]
		var a := get_node_or_null("Clips/%s_A" % id) as Node3D
		var b := get_node_or_null("Clips/%s_B" % id) as Node3D
		if a == null or b == null:
			continue
		for path: String in c.get("show", []):
			var n := _level.get_node_or_null(path) as Node3D
			if n != null:
				if not n.visible:
					hidden_again.append(n)
				n.visible = true
		var nv: bool = c.get("nv", false)
		_screen.modulate = Color(0.55, 1.0, 0.6) if nv else Color(0.92, 0.9, 0.86)
		_stamp.text = tr(c["stamp"])
		_cam.global_transform = a.global_transform
		clip_started.emit(id)
		var secs: float = c["sec"]
		var tw := create_tween()
		tw.tween_property(_cam, "global_transform", b.global_transform, secs).set_trans(Tween.TRANS_SINE)
		if c.get("jump", false):
			_play(sting_sound, -2.0)
		elif id != &"live":
			_play(click_sound, -10.0)
		for k: StringName in c.get("lines", []):
			var l := JHDialogueLine.new()
			l.style = JHDialogueLine.Style.PHONE
			l.speaker_key = &"tape_speaker_kenji"
			l.text_key = k
			l.duration = 3.2
			l.delay_before = 0.6
			hud.queue_line(l)
		# a little roll and snow on the picture while it plays
		var t := 0.0
		while t < secs:
			var step := 0.06
			_noise.color.a = randf_range(0.0, 0.06) + (0.12 if randf() < 0.04 else 0.0)
			_stamp.modulate.a = 1.0 if fmod(t, 1.0) < 0.85 else 0.6
			await _wait(step)
			t += step
		tw.kill()
		for path: String in c.get("show", []):
			var n := _level.get_node_or_null(path) as Node3D
			if n != null and n in hidden_again:
				n.visible = false
		if not c.get("jump", false) and CLIPS.find(c) < CLIPS.size() - 2:
			await _static(0.35, 0.75)
	# the end: a burst of snow and black
	await _static(0.5, 1.0)
	for n: Node3D in hidden_again:
		n.visible = false
	_hiss.stop()
	_layer.visible = false
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	playing = false


## Snow on the screen for `secs` (a jump between clips).
func _static(secs: float, amount: float) -> void:
	_play(whirr_sound, -8.0)
	_hiss.volume_db = -10.0
	var t := 0.0
	while t < secs:
		_noise.color = Color(randf_range(0.5, 0.85), randf_range(0.5, 0.85), randf_range(0.5, 0.85), amount * randf_range(0.7, 1.0))
		await _wait(0.04)
		t += 0.04
	_noise.color.a = 0.0
	_hiss.volume_db = -24.0
