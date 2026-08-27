class_name JHKillSequence
extends Node
## A monster kills the player (like Phasmophobia): the player is frozen, the view is pulled round to the
## monster, it comes at them and does what its JHKillStyle says (clips if its model has them, bone poses if
## it only has a posed skeleton), then the screen goes black and `finished` fires.
##
##   var k := JHKillSequence.start(self, player, monster, style, [hud])
##   await k.finished          # the screen is black: reset the level, make your own fade black
##   k.release()               # puts the monster, the view, the lights and the HUD back, and goes
##
## It owns the monster's place and the view while it runs (it runs after every other node each frame), so
## whatever usually moves them does not need to be stopped first.

signal finished

## Bone aliases for pose steps, so one style works on every skeleton.
const ALIASES := {
	"@hips": ["hips", "Hips", "mixamorig_Hips", "mixamorig:Hips"],
	"@spine": ["spine", "Back", "Spine", "mixamorig_Spine", "mixamorig:Spine"],
	"@chest": ["chest", "Chest", "mixamorig_Spine2", "mixamorig:Spine2", "UpperChest"],
	"@neck": ["neck", "Neck", "mixamorig_Neck", "mixamorig:Neck"],
	"@head": ["head", "Head", "mixamorig_Head", "mixamorig:Head"],
	"@arm_l": ["upper_arm.L", "upper_arm_l", "Arm_Upper.L", "mixamorig_LeftArm", "mixamorig:LeftArm", "LeftUpperArm"],
	"@arm_r": ["upper_arm.R", "upper_arm_r", "Arm_Upper.R", "mixamorig_RightArm", "mixamorig:RightArm", "RightUpperArm"],
	"@forearm_l": ["forearm.L", "forearm_l", "Arm_Lower.L", "mixamorig_LeftForeArm", "mixamorig:LeftForeArm", "LeftLowerArm"],
	"@forearm_r": ["forearm.R", "forearm_r", "Arm_Lower.R", "mixamorig_RightForeArm", "mixamorig:RightForeArm", "RightLowerArm"],
	"@hand_l": ["hand.L", "hand_l", "Hand.L", "mixamorig_LeftHand", "mixamorig:LeftHand", "LeftHand"],
	"@hand_r": ["hand.R", "hand_r", "Hand.R", "mixamorig_RightHand", "mixamorig:RightHand", "RightHand"],
}

var player: JHPlayer
var monster: Node3D
var style: JHKillStyle
var on_cue: Callable

var _hidden: Array[Node] = []
var _layer: CanvasLayer
var _tint: ColorRect
var _flash: ColorRect
var _black: ColorRect
var _light: OmniLight3D
var _skel: Skeleton3D
var _head_bone: int = -1
var _hand_bones: Array[int] = []
var _body_bones: Array[int] = []  # chest, neck: kept out of the lens too
var _bone_local: Dictionary = {}  # bone index -> its final (posed) position in skeleton space, last frame
var _pose: JHBonePose
var _pose_made: bool = false
var _turns_saved: Dictionary = {}
var _stretch_saved: Dictionary = {}
var _anim: AnimationPlayer
var _anim_saved: StringName = &""
var _anim_speed_saved: float = 1.0
var _anim_stopped: bool = false
var _creature: JHCreatureAnimator
var _creature_was: bool = true
var _proc_saved: Array[bool] = [true, true]
var _mon_xform: Transform3D
var _mon_scale: Vector3 = Vector3.ONE
var _mon_visible: bool = true
var _dir: Vector3 = Vector3.FORWARD
var _dist: float = 1.2
var _offset_y: float = 0.0
var _floor_y: float = 0.0
var _push: float = 0.0
var _yaw_from: float = 0.0
var _pitch_from: float = 0.0
var _turn_t: float = 0.0
var _turn_left: float = 0.0
var _tracking: bool = false
var _head_base: Vector3
var _roll_base: float = 0.0
var _fov_base: float = 70.0
var _shake_amt: float = 0.0
var _shake_t: float = 0.0
var _shake_left: float = 0.0
var _tracks: Array[Dictionary] = []
var _dark: Dictionary = {}  # Light3D -> energy before
var _done: bool = false
var _released: bool = false


## Starts the kill. `hide` = HUD nodes hidden while it plays; `cue` gets each {"do": "cue"} name; `from`
## (a Vector3) = the direction it comes from when it is not where it should be (a door it came through).
static func start(host: Node, p: JHPlayer, m: Node3D, s: JHKillStyle, hide: Array = [], cue: Callable = Callable(), from: Variant = null) -> JHKillSequence:
	var k := JHKillSequence.new()
	k.name = "KillSequence"
	k.player = p
	k.monster = m
	k.style = s
	k.on_cue = cue
	k.process_priority = 1000
	k.process_physics_priority = 1000
	host.add_child(k)
	k._begin(hide, from)
	k._run.call_deferred()
	return k


func is_done() -> bool:
	return _done


func _begin(hide: Array, from: Variant) -> void:
	for n: Variant in hide:
		var nd := n as Node
		if nd != null and bool(nd.get(&"visible")):
			nd.set(&"visible", false)
			_hidden.append(nd)
	# what the player holds in front of the view (a torch, a lantern) is put away
	for c: Node in player.camera.get_children():
		var n3 := c as Node3D
		if n3 != null and n3.visible and not (n3 is Light3D) and not n3.find_children("*", "MeshInstance3D", true, false).is_empty():
			n3.visible = false
			_hidden.append(n3)
	_layer = CanvasLayer.new()
	_layer.layer = 95
	add_child(_layer)
	_tint = _rect(Color(0, 0, 0, 0))
	_flash = _rect(Color(1, 1, 1, 0))
	_black = _rect(Color(0, 0, 0, 0))
	player.controls_enabled = false
	player.velocity = Vector3.ZERO
	_head_base = player.head.position
	_roll_base = player.head.rotation.z
	_fov_base = player.camera.fov
	_light = OmniLight3D.new()
	_light.light_energy = style.face_light
	_light.light_color = style.face_light_color
	_light.omni_range = style.face_light_range
	_light.omni_attenuation = 1.6
	_light.shadow_enabled = false
	_light.position = Vector3(0, 0.06, -0.05)
	player.camera.add_child(_light)
	# the monster
	_mon_xform = monster.global_transform
	_mon_scale = monster.global_basis.get_scale()
	_mon_visible = monster.visible
	monster.visible = true
	_proc_saved = [monster.is_processing(), monster.is_physics_processing()]
	if monster.get_script() != null:
		monster.set_process(false)
		monster.set_physics_process(false)
	var sks := monster.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		_skel = sks[0] as Skeleton3D
		_head_bone = _bone("@head")
		for a: String in ["@hand_l", "@hand_r"]:
			var hb := _bone(a)
			if hb >= 0:
				_hand_bones.append(hb)
		for a2: String in ["@chest", "@neck"]:
			var cb := _bone(a2)
			if cb >= 0:
				_body_bones.append(cb)
		_skel.skeleton_updated.connect(_on_skeleton_updated)
		for c: Node in _skel.get_children():
			if c is JHBonePose:
				_pose = c as JHBonePose
				break
	# its own clip player (walk/idle) stops: the kill plays its clips itself
	for c: Node in monster.get_children():
		if c is JHCreatureAnimator:
			_creature = c as JHCreatureAnimator
			_creature_was = _creature.is_processing()
			_creature.set_process(false)
	var aps := monster.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		_anim = aps[0] as AnimationPlayer
		_anim_saved = _anim.current_animation
		_anim_speed_saved = _anim.speed_scale
		_anim.speed_scale = 1.0
	# where it stands
	var pp := player.global_position
	_floor_y = pp.y
	var fwd := -player.camera.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var at: Vector3 = from if from is Vector3 else monster.global_position
	var to := at - pp
	to.y = 0.0
	match style.place:
		"front":
			_dir = fwd
			_dist = style.start_distance
		"behind":
			_dir = -fwd
			_dist = style.start_distance
		_:
			_dir = to.normalized() if to.length() > 0.05 else fwd
			_dist = clampf(to.length(), minf(0.5, style.start_distance), style.start_distance)
	_place()
	if style.place != "keep":
		_dist = maxf(_dist + _head_ahead(), 0.1)
		_place()


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = c
	_layer.add_child(r)
	return r


func _run() -> void:
	await _steps(style.steps)
	if _released:
		return
	if _black.color.a < 0.99:
		_tw(_black.color.a, 1.0, 0.15, func(v: float) -> void: _black.color.a = v, "lin", "black")
		await get_tree().create_timer(0.2).timeout
	_done = true
	finished.emit()


func _steps(list: Array) -> void:
	for st: Variant in list:
		if _released or not is_inside_tree():
			return
		var s := st as Dictionary
		if s == null:
			continue
		if String(s.get("do", "")) == "wait":
			await get_tree().create_timer(float(s.get("t", 0.5))).timeout
		elif String(s.get("do", "")) == "clip":
			if not _play_clip(s):
				await _steps(s.get("else", []) as Array)
			elif float(s.get("wait", 0.0)) > 0.0:
				await get_tree().create_timer(float(s.get("wait", 0.0))).timeout
		else:
			_step(s)


func _step(s: Dictionary) -> void:
	var t := float(s.get("t", 0.0))
	var ez := String(s.get("ease", "inout"))
	match String(s.get("do", "")):
		"turn":
			_yaw_from = player.rotation.y
			_pitch_from = player.head.rotation.x
			_turn_t = maxf(t, 0.01)
			_turn_left = _turn_t
			_tracking = true
		"track":
			_tracking = bool(s.get("on", true))
		"approach":
			# `to` is from the eyes to its face (its head may stand well ahead of or behind its feet)
			var want_d := maxf(float(s.get("to", 0.6)) + _head_ahead(), 0.05)
			_tw(_dist, want_d, t, func(v: float) -> void: _dist = v, String(s.get("ease", "in")), "dist")
		"offset":
			_tw(_offset_y, float(s.get("y", 0.0)), t, func(v: float) -> void: _offset_y = v, ez, "offset")
		"eye_level":
			var hp := _head_pos()
			var want := _offset_y + (player.camera.global_position.y + float(s.get("extra", 0.0)) - hp.y)
			_tw(_offset_y, want, t, func(v: float) -> void: _offset_y = v, ez, "offset")
		"rest":
			_rest()
		"pose":
			_pose_to(s.get("turns", {}) as Dictionary, t, ez, false)
		"stretch":
			_pose_to(s.get("bones", {}) as Dictionary, t, ez, true)
		"shake":
			_shake_amt = float(s.get("amount", 0.05))
			_shake_t = maxf(t, 0.01)
			_shake_left = _shake_t
		"fov":
			var cam := player.camera
			_tw(cam.fov, _fov_base + float(s.get("by", -10.0)), t, func(v: float) -> void: cam.fov = v, "out", "fov")
			var back := float(s.get("back", 0.0))
			if back > 0.0:
				get_tree().create_timer(t).timeout.connect(func() -> void:
					if not _released:
						_tw(cam.fov, _fov_base, back, func(v: float) -> void: cam.fov = v, "inout", "fov"))
		"tilt":
			var h := player.head
			_tw(h.rotation.z, _roll_base + deg_to_rad(float(s.get("deg", 20.0))), t, func(v: float) -> void: h.rotation.z = v, ez, "roll")
		"knock":
			var h2 := player.head
			var to := _head_base + Vector3(0.0, -float(s.get("down", 0.0)), float(s.get("back", 0.25)))
			_tw(h2.position, to, t, func(v: Vector3) -> void: h2.position = v, String(s.get("ease", "out")), "headpos")
		"fall":
			var h3 := player.head
			var to2 := Vector3(_head_base.x, float(s.get("height", 0.3)), _head_base.z + float(s.get("back", 0.2)))
			_tw(h3.position, to2, t, func(v: Vector3) -> void: h3.position = v, "in", "headpos")
			_tw(h3.rotation.z, _roll_base + deg_to_rad(float(s.get("roll", 70.0))), t * 1.1, func(v: float) -> void: h3.rotation.z = v, "in", "roll")
		"flash":
			_flash.color = s.get("color", Color(1, 1, 1, 0.9)) as Color
			var c0 := _flash.color
			_tw(c0.a, 0.0, maxf(t, 0.05), func(v: float) -> void: _flash.color.a = v, "out", "flash")
		"tint":
			var tc := s.get("color", Color(0.2, 0.4, 1.0, 0.3)) as Color
			_tw(_tint.color, tc, t, func(v: Color) -> void: _tint.color = v, ez, "tint")
		"black":
			_tw(_black.color.a, 1.0, t, func(v: float) -> void: _black.color.a = v, "lin", "black")
		"sound":
			_sound(s)
		"jumpscare":
			var arr: Array[AudioStream] = []
			for x: Variant in s.get("sounds", []) as Array:
				if x is AudioStream:
					arr.append(x as AudioStream)
			JHJumpscare.hit(get_parent(), arr, float(s.get("db", 4.0)), float(s.get("strength", 0.8)))
		"lights_out":
			_lights_out(float(s.get("radius", 14.0)), float(s.get("interval", 0.25)), bool(s.get("player", false)), s.get("sound", null) as AudioStream, float(s.get("db", -4.0)), t)
		"light":
			if s.has("color"):
				_light.light_color = s["color"] as Color
			_tw(_light.light_energy, float(s.get("energy", 0.5)), t, func(v: float) -> void: _light.light_energy = v, ez, "light")
		"hide":
			monster.visible = false
		"show":
			monster.visible = true
		"cue":
			if on_cue.is_valid():
				on_cue.call(StringName(String(s.get("name", ""))))
		_:
			push_warning("JHKillSequence: unknown step %s" % s)


# ------------------------------------------------------------------------------------------------ per frame

func _process(delta: float) -> void:
	if _released:
		return
	for i in range(_tracks.size() - 1, -1, -1):
		var trk := _tracks[i]
		trk["e"] = float(trk["e"]) + delta
		var k := clampf(float(trk["e"]) / float(trk["t"]), 0.0, 1.0)
		match String(trk["ease"]):
			"in":
				k = k * k * k
			"out":
				k = 1.0 - pow(1.0 - k, 3.0)
			"inout":
				k = smoothstep(0.0, 1.0, k)
		(trk["apply"] as Callable).call(lerp(trk["from"], trk["to"], k))
		if float(trk["e"]) >= float(trk["t"]):
			_tracks.remove_at(i)
	_place()
	_aim(delta)
	var cam := player.camera
	if _shake_left > 0.0:
		_shake_left -= delta
		var a := _shake_amt * maxf(_shake_left / _shake_t, 0.0)
		cam.h_offset = randf_range(-a, a)
		cam.v_offset = randf_range(-a, a)
		if _shake_left <= 0.0:
			cam.h_offset = 0.0
			cam.v_offset = 0.0
	for l: Variant in _dark:
		if is_instance_valid(l):
			(l as Light3D).light_energy = 0.0


## Physics frames too: some levels move their monsters there.
func _physics_process(_delta: float) -> void:
	if not _released:
		_place()


## It stands where the kill wants it, facing the player; its head never closer to the lens than min_gap.
func _place() -> void:
	var base := player.global_position
	base.y = _floor_y
	var yaw := atan2(-_dir.x, -_dir.z)
	var b := Basis(Vector3.UP, yaw).scaled(_mon_scale)
	monster.global_transform = Transform3D(b, base + _dir * (_dist + _push) + Vector3(0, _offset_y, 0))
	if _skel == null or _bone_local.is_empty():
		return
	var cam := player.camera.global_position
	var need := 0.0
	var pts: Array[int] = [_head_bone]
	pts.append_array(_hand_bones)
	pts.append_array(_body_bones)
	for bi: int in pts:
		if bi < 0 or not _bone_local.has(bi):
			continue
		var wp: Vector3 = _skel.global_transform * (_bone_local[bi] as Vector3)
		var rel := wp - cam
		var along := rel.dot(_dir)
		var side := (rel - _dir * along).length()
		var gap := style.min_gap
		if _hand_bones.has(bi):
			gap = 0.16
			if side > 0.26:
				continue
		elif _body_bones.has(bi):
			gap = style.min_gap * 0.8
			if side > 0.4:
				continue
		need = maxf(need, gap - along)
	if need > 0.0:
		_push += need
		monster.global_position += _dir * need
	elif _push > 0.0:
		_push = maxf(_push - minf(-need, 0.04), 0.0)


func _aim(delta: float) -> void:
	if not _tracking:
		return
	var target := _head_pos() + style.look_offset
	var to := target - player.head.global_position
	var yaw := atan2(-to.x, -to.z)
	var pitch := clampf(atan2(to.y, Vector2(to.x, to.z).length()), deg_to_rad(-85.0), deg_to_rad(85.0))
	if _turn_left > 0.0:
		_turn_left -= delta
		var k := smoothstep(0.0, 1.0, 1.0 - maxf(_turn_left, 0.0) / _turn_t)
		player.rotation.y = _yaw_from + wrapf(yaw - _yaw_from, -PI, PI) * k
		player.head.rotation.x = lerpf(_pitch_from, pitch, k)
		return
	var w := clampf(delta * style.track_speed, 0.0, 1.0)
	var cur := player.rotation.y
	player.rotation.y = cur + wrapf(yaw - cur, -PI, PI) * w
	player.head.rotation.x = lerpf(player.head.rotation.x, pitch, w)


## How far its head stands ahead of its feet, towards the player (negative: leaning back).
func _head_ahead() -> float:
	var h := _head_pos() - monster.global_position
	return h.dot(-_dir)


func _head_pos() -> Vector3:
	if _skel != null and _head_bone >= 0:
		if _bone_local.has(_head_bone):
			return _skel.global_transform * (_bone_local[_head_bone] as Vector3)
		return _skel.global_transform * _skel.get_bone_global_pose(_head_bone).origin
	return monster.global_position + Vector3(0, style.face_height, 0)


## After the skeleton's modifiers (poses) ran: where its head and hands really are.
func _on_skeleton_updated() -> void:
	if _skel == null:
		return
	for bi: int in [_head_bone] + _hand_bones + _body_bones:
		if bi >= 0:
			_bone_local[bi] = _skel.get_bone_global_pose(bi).origin


# ------------------------------------------------------------------------------------------------ steps

func _tw(from: Variant, to: Variant, t: float, apply: Callable, ez: String, key: String) -> void:
	for i in range(_tracks.size() - 1, -1, -1):
		if String(_tracks[i]["key"]) == key:
			_tracks.remove_at(i)
	if t <= 0.0:
		apply.call(to)
		return
	_tracks.append({"from": from, "to": to, "t": t, "e": 0.0, "apply": apply, "ease": ez, "key": key})


## Plays the first clip it has from s.names. False when it has none of them.
func _play_clip(s: Dictionary) -> bool:
	var names := s.get("names", []) as Array
	var speed := float(s.get("speed", 1.0))
	for n: Variant in names:
		var clip := StringName(String(n))
		if _anim == null or not _anim.has_animation(clip):
			continue
		_anim.play(clip, float(s.get("blend", 0.1)), speed)
		if s.has("seek"):
			_anim.seek(float(s["seek"]), true)
		_anim_stopped = false
		return true
	return false


## Its own animation stops and it stands in its rest pose, so pose steps bend it from there.
func _rest() -> void:
	if _anim != null:
		_anim.pause()
		_anim_stopped = true
	if _skel != null:
		_skel.reset_bone_poses()


func _pose_to(turns: Dictionary, t: float, ez: String, is_stretch: bool) -> void:
	if _skel == null:
		return
	if _pose == null:
		_pose = JHBonePose.new()
		_pose.name = "KillPose"
		_skel.add_child(_pose)
		_pose.facing_node = _pose.get_path_to(monster)
		_pose_made = true
	if not _pose_made and _turns_saved.is_empty() and _stretch_saved.is_empty():
		_turns_saved = _pose.turns
		_stretch_saved = _pose.stretch
		_pose.turns = _pose.turns.duplicate()
		_pose.stretch = _pose.stretch.duplicate()
	var dict := _pose.stretch if is_stretch else _pose.turns
	for key: Variant in turns:
		var bi := _bone(String(key))
		if bi < 0:
			continue
		var k := _key_for(dict, bi)
		var to: Variant = turns[key]
		var from: Variant = dict.get(k, 1.0 if is_stretch else Vector3.ZERO)
		var d := dict
		_tw(from, to, t, func(v: Variant) -> void: d[k] = v, ez, ("s:" if is_stretch else "p:") + k)


## The key to use in a JHBonePose dictionary for bone `bi`: the one already there for it, or its name.
func _key_for(dict: Dictionary, bi: int) -> String:
	for k: Variant in dict:
		if _bone(String(k)) == bi:
			return String(k)
	return _skel.get_bone_name(bi)


## A bone index from a name, the start of a name ("upper_arm.L" for "upper_arm.L_06") or an alias (@head).
func _bone(key: String) -> int:
	if _skel == null:
		return -1
	var tries: Array = ALIASES[key] if ALIASES.has(key) else [key]
	for k: Variant in tries:
		var nm := String(k)
		var b := _skel.find_bone(nm)
		if b >= 0:
			return b
		for i in _skel.get_bone_count():
			var bn := _skel.get_bone_name(i)
			if bn.begins_with(nm) and not bn.contains("end"):
				return i
	return -1


func _sound(s: Dictionary) -> void:
	var st := s.get("stream", null) as AudioStream
	if st == null:
		return
	var p: Node
	if String(s.get("at", "ui")) == "monster":
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = st
		p3.bus = &"SFX"
		p3.volume_db = float(s.get("db", 0.0))
		p3.pitch_scale = float(s.get("pitch", 1.0))
		p3.unit_size = 3.0
		add_child(p3)
		p3.global_position = _head_pos()
		p3.play()
		p3.finished.connect(p3.queue_free)
		p = p3
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = st
		p2.bus = &"SFX"
		p2.volume_db = float(s.get("db", 0.0))
		p2.pitch_scale = float(s.get("pitch", 1.0))
		# keep: it rings on over the black after the kill is released (a long death sound)
		(get_parent() if bool(s.get("keep", false)) and get_parent() != null else self).add_child(p2)
		p2.play()
		p2.finished.connect(p2.queue_free)
		p = p2
	var cut := float(s.get("cut", 0.0))
	if cut > 0.0:
		var tw := p.create_tween()
		tw.tween_interval(cut)
		tw.tween_property(p, "volume_db", -60.0, 0.8)
		tw.tween_callback(p.queue_free)


## The lights within `radius` go out one by one, the farthest first (the player's own last, if asked).
func _lights_out(radius: float, interval: float, with_player: bool, pop: AudioStream, db: float, total: float) -> void:
	var cam := player.camera.global_position
	var found: Array[Light3D] = []
	for n: Node in get_tree().root.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l == _light or l is DirectionalLight3D or not l.is_visible_in_tree() or l.light_energy <= 0.0:
			continue
		if not with_player and player.is_ancestor_of(l):
			continue
		if l.global_position.distance_to(cam) <= radius or player.is_ancestor_of(l):
			found.append(l)
	found.sort_custom(func(a: Light3D, b: Light3D) -> bool:
		var ap := 0.0 if player.is_ancestor_of(a) else a.global_position.distance_to(cam)
		var bp := 0.0 if player.is_ancestor_of(b) else b.global_position.distance_to(cam)
		return ap > bp)
	if total > 0.0:
		interval = total / maxf(float(found.size()), 1.0)
	for i in found.size():
		var l := found[i]
		if _released or not is_inside_tree():
			return
		if not _dark.has(l):
			_dark[l] = l.light_energy
			if pop != null and (interval >= 0.15 or i >= found.size() - 5):
				var p3 := AudioStreamPlayer3D.new()
				p3.stream = pop
				p3.bus = &"SFX"
				p3.volume_db = db
				p3.pitch_scale = randf_range(0.85, 1.15)
				add_child(p3)
				p3.global_position = l.global_position
				p3.play()
				p3.finished.connect(p3.queue_free)
		if interval > 0.0:
			await get_tree().create_timer(interval).timeout


# ------------------------------------------------------------------------------------------------ release

## Everything back as it was (the monster where it stood, the view, the lights, the HUD), then it goes.
## Call it once the screen is black under your own fade.
func release() -> void:
	if _released:
		return
	_released = true
	_tracks.clear()
	for n: Node in _hidden:
		if is_instance_valid(n):
			n.set(&"visible", true)
	for l: Variant in _dark:
		if is_instance_valid(l):
			(l as Light3D).light_energy = float(_dark[l])
	_dark.clear()
	if is_instance_valid(player):
		player.head.position = _head_base
		player.head.rotation.z = _roll_base
		player.camera.fov = _fov_base
		player.camera.h_offset = 0.0
		player.camera.v_offset = 0.0
	if is_instance_valid(_light):
		_light.queue_free()
	if is_instance_valid(monster):
		monster.global_transform = _mon_xform
		monster.visible = _mon_visible
		monster.set_process(_proc_saved[0])
		monster.set_physics_process(_proc_saved[1])
		if _skel != null and _skel.skeleton_updated.is_connected(_on_skeleton_updated):
			_skel.skeleton_updated.disconnect(_on_skeleton_updated)
		if _pose != null:
			if _pose_made:
				_pose.queue_free()
			elif not _turns_saved.is_empty() or not _stretch_saved.is_empty():
				_pose.turns = _turns_saved
				_pose.stretch = _stretch_saved
		if _creature != null:
			_creature.set_process(_creature_was)
		if _anim != null:
			_anim.speed_scale = _anim_speed_saved
			if _anim_saved != &"" and _anim.has_animation(_anim_saved):
				_anim.play(_anim_saved, 0.1)
			elif _anim_stopped:
				_anim.play()
	queue_free()
