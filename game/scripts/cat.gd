class_name LPCat
extends Node3D
## Mochi. The cat has no walk animation, so she only changes place while the player is not
## looking (which also makes her feel a little uncanny). Places are Marker3D nodes.
## Reacts to story events: "cat_go_bowl", "cat_go_door", "cat_watch_end".

@export var anim_player_path: NodePath
@export var spot_idle: NodePath
@export var spot_bowl: NodePath
@export var spot_door: NodePath
@export var spot_end: NodePath
@export var eat_sound: AudioStream
@export var purr_sound: AudioStream
@export var meow_sounds: Array[AudioStream] = []

enum Place { IDLE, BOWL, DOOR, END }

var place: Place = Place.IDLE
var _wanted: Place = Place.IDLE
var _anim: AnimationPlayer
var _sfx: AudioStreamPlayer3D
var _loop: AudioStreamPlayer3D
var _t: float = 0.0
var _meow_timer: float = 25.0
var persist_id: StringName = &"cat"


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
			_go_now(Place.END)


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
	if _wanted != place and not _is_seen():
		_go_now(_wanted)
	_meow_timer -= delta
	if _meow_timer <= 0.0:
		_meow_timer = randf_range(40.0, 90.0)
		if not meow_sounds.is_empty() and place != Place.END:
			_sfx.stream = meow_sounds.pick_random()
			_sfx.pitch_scale = randf_range(0.95, 1.08)
			_sfx.play()


func _is_seen() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var p := global_position + Vector3.UP * 0.2
	if cam.is_position_behind(p):
		return false
	var screen := cam.unproject_position(p)
	var size := get_viewport().get_visible_rect().size
	var margin := 80.0
	if screen.x < -margin or screen.y < -margin or screen.x > size.x + margin or screen.y > size.y + margin:
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, p)
	var player := get_tree().get_first_node_in_group(&"player") as CollisionObject3D
	if player != null:
		q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(p) < 0.4


func _spot(p: Place) -> Node3D:
	var path: NodePath = [spot_idle, spot_bowl, spot_door, spot_end][p]
	return get_node_or_null(path) as Node3D


func _go_now(p: Place) -> void:
	var s := _spot(p)
	if s == null:
		return
	place = p
	_wanted = p
	global_transform = s.global_transform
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
		_anim.play(anim_name)
		var a := _anim.get_animation(anim_name)
		a.loop_mode = Animation.LOOP_LINEAR if anim_name == &"IdleAnim" else Animation.LOOP_NONE


func save_state() -> Dictionary:
	return {"place": int(place), "wanted": int(_wanted)}


func load_state(d: Dictionary) -> void:
	_go_now(int(d.get("place", 0)) as Place)
	_wanted = int(d.get("wanted", int(place))) as Place
