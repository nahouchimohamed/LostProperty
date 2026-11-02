class_name LPPatientReact
extends Node3D
## A hospital patient that notices you (child of a tp_patient / tp_psx_patient root, made by
## tools/build_dream_hospital.gd). Within `reach` the head follows you in small jerks (core JHBonePose after the
## animation), a close voice loop swells as you come nearer, and passing very close makes it twitch at you.
## Modes add one behaviour each:
##   rocker   rocks faster the nearer you are and bangs the bed frame
##   tv       laughs louder as you come, and stops dead (still, silent, staring) when you are close
##   corner   faces the wall; look away and back and its head has turned round to you, slowly, all the way
##   praying  stops praying and whispers while you look at it, its head turning to you
## Nothing here catches or hurts anyone.

@export_enum("follow", "rocker", "tv", "corner", "praying") var mode: String = "follow"
@export var reach: float = 6.0
## Looped while you are within reach * 1.4; louder the closer you are.
@export var close_sound: AudioStream
@export var close_db: float = -8.0
@export var close_pitch: float = 1.0
## rocker: the bang on the bed frame; praying: the whisper; corner: a breath when it has turned.
@export var react_sound: AudioStream
@export var react_db: float = -2.0
@export var twitch_sound: AudioStream
@export var twitch_dist: float = 1.5
## How far the head may turn from the body (degrees); the corner man's goes all the way round.
@export var max_turn: float = 80.0

var _pat: Node3D
var _pose: JHBonePose
var _neck: String = ""
var _head: String = ""
var _ap: AnimationPlayer
var _anim: JHCreatureAnimator
var _voice: AudioStreamPlayer3D
var _fx: AudioStreamPlayer3D
var _yaw: float = 0.0  # what the head shows now (degrees)
var _pitch: float = 0.0
var _want_yaw: float = 0.0
var _want_pitch: float = 0.0
var _jerk_t: float = 0.0
var _twitch_cd: float = 0.0
var _bang_t: float = 0.0
var _stopped: bool = false  # tv / praying: frozen
var _seen_t: float = 0.0  # corner / praying: how long looked at, how long not
var _unseen_t: float = 0.0
var _was_seen: bool = false
var _turned: bool = false  # corner: the head has come round
var _whispered: bool = false


func _ready() -> void:
	_pat = get_parent() as Node3D
	_anim = _pat.get_node_or_null(^"Anim") as JHCreatureAnimator
	var aps := _pat.find_children("*", "AnimationPlayer", true, false)
	_ap = aps[0] as AnimationPlayer if not aps.is_empty() else null
	var sks := _pat.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		var sk := sks[0] as Skeleton3D
		for i in sk.get_bone_count():
			var n := sk.get_bone_name(i)
			var low := n.to_lower()
			if _head == "" and (low.ends_with("head") or low.begins_with("head")):
				_head = n
			elif _neck == "" and low.contains("neck"):
				_neck = n
		if _head != "":
			_pose = JHBonePose.new()
			_pose.name = "Look"
			sk.add_child(_pose)
			_pose.facing_node = _pose.get_path_to(_pat)
	_voice = _player3d("Voice", close_sound, close_db, close_pitch)
	_fx = _player3d("Fx", null, react_db, 1.0)
	if _voice.stream != null:
		_voice.finished.connect(func() -> void:
			if _voice.is_inside_tree() and _in_range(1.4):
				_voice.play())


func _player3d(nm: String, s: AudioStream, db: float, pitch: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = nm
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 1.6
	p.max_distance = reach * 1.6
	p.bus = &"SFX"
	p.position = Vector3(0, 1.3, 0)
	add_child(p)
	return p


func _cam() -> Camera3D:
	return get_viewport().get_camera_3d() if is_inside_tree() else null


func _dist() -> float:
	var c := _cam()
	if c == null:
		return INF
	var d := c.global_position - _pat.global_position
	d.y = 0.0
	return d.length() if absf(c.global_position.y - _pat.global_position.y) < 3.0 else INF


func _in_range(k: float) -> bool:
	return _dist() < reach * k


## Is the camera looking at it (within `deg` of the middle of the view)?
func _looked_at(deg: float) -> bool:
	var c := _cam()
	if c == null:
		return false
	var to := (_pat.global_position + Vector3(0, 1.2, 0)) - c.global_position
	return (-c.global_basis.z).angle_to(to) < deg_to_rad(deg)


## Yaw / pitch (degrees, character space) that point the face at the camera.
func _aim() -> Vector2:
	var c := _cam()
	var head_at := _pat.global_position + Vector3(0, 1.3, 0)
	var local := _pat.global_basis.orthonormalized().inverse() * (c.global_position - head_at)
	var yaw := rad_to_deg(atan2(local.x, local.z))
	var pitch := -rad_to_deg(atan2(local.y, Vector2(local.x, local.z).length()))
	return Vector2(clampf(yaw, -max_turn, max_turn), clampf(pitch, -30.0, 30.0))


func _process(delta: float) -> void:
	if _pat == null or not _pat.is_visible_in_tree():
		return
	var d := _dist()
	var near := d < reach
	var close := clampf(1.0 - d / reach, 0.0, 1.0)
	_twitch_cd = maxf(_twitch_cd - delta, 0.0)
	# the voice: on within range, swelling as you come
	if _voice.stream != null:
		if d < reach * 1.4 and not _stopped:
			if not _voice.playing:
				_voice.play(randf() * maxf(_voice.stream.get_length() - 0.5, 0.0))
			_voice.volume_db = close_db - 12.0 + 16.0 * close
		elif _voice.playing and (d > reach * 1.5 or _stopped):
			_voice.stop()
	match mode:
		"rocker":
			_rocker(delta, near, close)
		"tv":
			_tv(d)
		"corner":
			_corner(delta, near, d)
		"praying":
			_praying(delta, near)
	# the head: jerky follow while you are near (the corner man and the stopped ones set their own aim)
	if mode != "corner":
		if near:
			_jerk_t -= delta
			if _jerk_t <= 0.0 or _stopped:
				var a := _aim()
				_want_yaw = a.x
				_want_pitch = a.y
				_jerk_t = randf_range(0.25, 0.7)
		else:
			_want_yaw = 0.0
			_want_pitch = 0.0
	var rate := 14.0
	if mode == "corner":
		_yaw = move_toward(_yaw, _want_yaw, 45.0 * delta)
		_pitch = move_toward(_pitch, _want_pitch, 20.0 * delta)
	else:
		_yaw = lerpf(_yaw, _want_yaw, clampf(rate * delta, 0.0, 1.0))
		_pitch = lerpf(_pitch, _want_pitch, clampf(rate * delta, 0.0, 1.0))
	_apply_head()
	# passing close: a sudden twitch at you
	if d < twitch_dist and _twitch_cd <= 0.0 and not _stopped:
		_twitch_cd = randf_range(5.0, 9.0)
		_twitch()


func _apply_head() -> void:
	if _pose == null:
		return
	var t := {}
	if _neck != "":
		t[_neck] = Vector3(_pitch * 0.3, _yaw * 0.35, 0.0)
		t[_head] = Vector3(_pitch * 0.7, _yaw * 0.65, 0.0)
	else:
		t[_head] = Vector3(_pitch, _yaw, 0.0)
	_pose.turns = t


func _twitch() -> void:
	var c := _cam()
	if c == null:
		return
	var to := c.global_position - _pat.global_position
	to.y = 0.0
	to = to.normalized() * 0.14
	var a := _aim()
	_yaw = a.x
	_pitch = a.y
	_want_yaw = a.x
	_want_pitch = a.y
	var p0 := _pat.position
	var tw := create_tween()
	tw.tween_property(_pat, "position", p0 + _pat.get_parent_node_3d().global_basis.inverse() * to, 0.06)
	tw.tween_property(_pat, "position", p0, 0.35).set_trans(Tween.TRANS_SINE)
	if twitch_sound != null:
		_fx.stream = twitch_sound
		_fx.volume_db = react_db
		_fx.pitch_scale = randf_range(0.85, 1.1)
		_fx.play()


func _rocker(delta: float, near: bool, close: float) -> void:
	if _ap != null:
		_ap.speed_scale = 1.0 + 1.6 * close if near else 1.0
	if not near or react_sound == null or close < 0.25:
		return
	_bang_t -= delta
	if _bang_t <= 0.0:
		_bang_t = lerpf(1.3, 0.55, close) * randf_range(0.85, 1.15)
		_fx.stream = react_sound
		_fx.volume_db = react_db - 6.0 + 8.0 * close
		_fx.pitch_scale = randf_range(0.9, 1.05)
		_fx.play()


func _tv(d: float) -> void:
	if not _stopped and d < 2.2:
		_freeze(true)
	elif _stopped and d > 3.6:
		_freeze(false)


func _freeze(on: bool) -> void:
	_stopped = on
	if _anim != null:
		_anim.set_process(not on)
	if _ap != null:
		if on:
			_ap.pause()
		else:
			_ap.play()
	if on:
		_voice.stop()
		var a := _aim()
		_yaw = a.x
		_pitch = a.y


func _corner(delta: float, near: bool, d: float) -> void:
	var seen := near and _looked_at(35.0)
	if seen:
		_seen_t += delta
		_unseen_t = 0.0
		if _seen_t > 0.4:
			_was_seen = true
	else:
		_unseen_t += delta
		_seen_t = 0.0
	# looked at, then not for a moment: the head comes round to where you are, slowly
	if _was_seen and not _turned and near and _unseen_t > 1.2:
		_turned = true
		if react_sound != null:
			_fx.stream = react_sound
			_fx.volume_db = react_db
			_fx.play()
	if _turned:
		var a := _aim()
		_want_yaw = a.x
		_want_pitch = a.y
	if _turned and d > reach * 1.6:
		_turned = false
		_was_seen = false
		_want_yaw = 0.0
		_want_pitch = 0.0


func _praying(delta: float, near: bool) -> void:
	var seen := near and _looked_at(22.0)
	if seen:
		_seen_t += delta
		_unseen_t = 0.0
	else:
		_unseen_t += delta
		_seen_t = 0.0
	if not _stopped and _seen_t > 0.5:
		_freeze(true)
		if react_sound != null and not _whispered:
			_whispered = true
			_fx.stream = react_sound
			_fx.volume_db = react_db
			_fx.play()
	elif _stopped and _unseen_t > 1.5:
		_freeze(false)
		_whispered = false
