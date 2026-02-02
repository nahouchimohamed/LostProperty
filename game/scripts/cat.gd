class_name LPCat
extends Node3D
## Mochi. She walks between her places (Marker3D nodes). The model has no walk clip, so the
## legs are moved by LPCatGait on top of the standing idle. Leaving the sofa she hops down and
## follows `sofa_exit` (floor points around the low wall) before heading to the new place.
## Reacts to story events: "cat_go_bowl", "cat_go_door", "cat_watch_end".

@export var anim_player_path: NodePath
@export var spot_idle: NodePath
@export var spot_bowl: NodePath
@export var spot_door: NodePath
@export var spot_end: NodePath
@export var eat_sound: AudioStream
@export var purr_sound: AudioStream
@export var meow_sounds: Array[AudioStream] = []
## Floor points from the sofa to the open floor, in order.
@export var sofa_exit: Array[NodePath] = []
@export var walk_speed: float = 0.5

enum Place { IDLE, BOWL, DOOR, END }

var place: Place = Place.IDLE
var _wanted: Place = Place.IDLE
var _anim: AnimationPlayer
var _sfx: AudioStreamPlayer3D
var _loop: AudioStreamPlayer3D
var _t: float = 0.0
var _meow_timer: float = 25.0
var persist_id: StringName = &"cat"
var _gait: LPCatGait
var _route: Array[Vector3] = []
var _seg_from: Vector3
var _seg_t: float = 0.0
var _walking: bool = false
var _turning_to: float = NAN


func _ready() -> void:
	add_to_group(&"jh_persist")
	_anim = get_node_or_null(anim_player_path) as AnimationPlayer
	if _anim == null:
		var found := find_children("*", "AnimationPlayer", true, false)
		if found.size() > 0:
			_anim = found[0] as AnimationPlayer
	_sfx = AudioStreamPlayer3D.new()
	_sfx.bus = &"SFX"
	_sfx.unit_size = 2.0
	add_child(_sfx)
	_loop = AudioStreamPlayer3D.new()
	_loop.bus = &"SFX"
	_loop.unit_size = 1.5
	_loop.finished.connect(func() -> void:
		if _loop.stream != null and (place == Place.BOWL and not Story.has(&"cat_done_eating") or _loop.stream == purr_sound and Story.has(&"cat_purring")):
			_loop.play())
	add_child(_loop)
	var sk := find_children("*", "Skeleton3D", true, false)
	if sk.size() > 0:
		_gait = LPCatGait.new()
		_gait.name = "Gait"
		sk[0].add_child(_gait)
		_gait.body_path = _gait.get_path_to(self)
	EventBus.event.connect(_on_event)
	EventBus.flag_changed.connect(_on_flag)
	_go_now(Place.IDLE)


func _on_event(id: StringName, _d: Dictionary) -> void:
	match id:
		&"cat_go_bowl":
			_wanted = Place.BOWL
		&"cat_go_door":
			_wanted = Place.DOOR
		&"cat_watch_end":
			_wanted = Place.END


func _on_flag(flag: StringName, _v: Variant) -> void:
	if flag == &"cat_petted":
		Story.set_flag(&"cat_purring", true)
		_loop.stream = purr_sound
		_loop.play()
		var t := get_tree().create_timer(8.0)
		t.timeout.connect(func() -> void:
			Story.clear_flag(&"cat_purring")
			_loop.stop())


func _process(delta: float) -> void:
	_t += delta
	# simple life: breathing and a little head/body sway (no clip for it)
	var body := get_child(0) as Node3D
	if body != null:
		body.scale = Vector3.ONE * (1.0 + sin(_t * 2.2) * 0.008)
	if _wanted != place and not _walking:
		_start_walk(_wanted)
	_walk(delta)
	_meow_timer -= delta
	if _meow_timer <= 0.0:
		_meow_timer = randf_range(40.0, 90.0)
		if not meow_sounds.is_empty() and place != Place.END:
			_sfx.stream = meow_sounds.pick_random()
			_sfx.pitch_scale = randf_range(0.95, 1.08)
			_sfx.play()


func _start_walk(p: Place) -> void:
	var s := _spot(p)
	if s == null:
		return
	_route.clear()
	var exits: Array[Vector3] = []
	for np: NodePath in sofa_exit:
		var n := get_node_or_null(np) as Node3D
		if n != null:
			exits.append(n.global_position)
	if place == Place.IDLE:
		_route.append_array(exits)
	if p == Place.IDLE:
		exits.reverse()
		_route.append_array(exits)
	_route.append(s.global_position)
	_walking = true
	_turning_to = NAN
	_seg_from = global_position
	_seg_t = 0.0
	_loop.stop()
	_play(&"IdleAnim")


func _walk(delta: float) -> void:
	if _gait != null:
		_gait.speed = walk_speed if _walking and is_nan(_turning_to) else 0.0
		var want := 1.0 if _walking and is_nan(_turning_to) else 0.0
		_gait.amount = move_toward(_gait.amount, want, delta * 3.0)
	if not _walking:
		return
	if not is_nan(_turning_to):
		# arrived: turn to the place's facing, then settle into the pose
		rotation.y = rotate_toward(rotation.y, _turning_to, delta * 3.0)
		if absf(angle_difference(rotation.y, _turning_to)) < 0.02:
			_walking = false
			_settle(_wanted)
		return
	var to: Vector3 = _route[0]
	var flat := Vector3(to.x - _seg_from.x, 0.0, to.z - _seg_from.z)
	var length := maxf(flat.length(), 0.01)
	var heading := atan2(flat.x, flat.z)
	var diff := absf(angle_difference(rotation.y, heading))
	rotation.y = rotate_toward(rotation.y, heading, delta * 4.0)
	# turn mostly on the spot before walking off at a sharp angle
	var pace := walk_speed * clampf(1.4 - diff, 0.0, 1.0)
	var hop := absf(to.y - _seg_from.y) > 0.1
	if hop:
		pace = walk_speed * 1.6 if diff < 0.6 else 0.0
	_seg_t = minf(1.0, _seg_t + pace * delta / length)
	var pos := _seg_from.lerp(to, _seg_t)
	if hop:
		pos.y += sin(_seg_t * PI) * 0.14
	global_position = pos
	if _seg_t >= 1.0:
		_seg_from = to
		_seg_t = 0.0
		_route.pop_front()
		if _route.is_empty():
			var s := _spot(_wanted)
			_turning_to = s.global_rotation.y if s != null else rotation.y


func _spot(p: Place) -> Node3D:
	var path: NodePath = [spot_idle, spot_bowl, spot_door, spot_end][p]
	return get_node_or_null(path) as Node3D


func _go_now(p: Place) -> void:
	var s := _spot(p)
	if s == null:
		return
	_wanted = p
	_walking = false
	_route.clear()
	global_transform = s.global_transform
	_settle(p)


func _settle(p: Place) -> void:
	var s := _spot(p)
	if s != null:
		global_transform = s.global_transform
	place = p
	_loop.stop()
	match p:
		Place.BOWL:
			_play(&"SittingPose")
			_loop.stream = eat_sound
			_loop.play()
			get_tree().create_timer(25.0).timeout.connect(func() -> void:
				Story.set_flag(&"cat_done_eating", true))
		Place.DOOR, Place.END:
			_play(&"SittingPose")
		_:
			_play(&"IdleAnim")


func _play(anim_name: StringName) -> void:
	if _anim != null and _anim.has_animation(anim_name):
		_anim.play(anim_name, 0.45)
		var a := _anim.get_animation(anim_name)
		a.loop_mode = Animation.LOOP_LINEAR if anim_name == &"IdleAnim" else Animation.LOOP_NONE


func save_state() -> Dictionary:
	return {"place": int(place), "wanted": int(_wanted)}


func load_state(d: Dictionary) -> void:
	_go_now(int(d.get("place", 0)) as Place)
	_wanted = int(d.get("wanted", int(place))) as Place
