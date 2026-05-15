class_name JHNoiseHunter
extends Node3D
## A thing that hunts by sound and sight. It walks between waypoints (the Marker3D children of
## `waypoints_root`; any two that can see each other within `link_distance` are joined), comes to look
## when it hears the player (JHPlayer.noise_level(): walking is heard close by, running far off) or an
## EventBus "noise" event ({"position": Vector3, "radius": float}), runs at the player while it can see
## them, searches where it lost them, and catches them within `catch_distance`.
## It moves itself (no physics body); waypoints must be placed so straight lines between linked ones are
## clear of walls. Its model's front is +Z. Animate it with JHWalkCycle or JHCreatureAnimator.

signal caught
signal state_changed(state: int)

enum State { PATROL, INVESTIGATE, CHASE, SEARCH, IDLE }

@export var waypoints_root: NodePath
@export var link_distance: float = 9.0
@export var patrol_speed: float = 0.85
@export var investigate_speed: float = 1.35
@export var chase_speed: float = 2.45
## How far off it hears walking (noise 0.45) and running (noise 1.0): radius = noise * hearing_range.
@export var hearing_range: float = 15.0
@export var sight_range: float = 13.0
@export var sight_angle_deg: float = 60.0
## Within this it notices the player whatever way it faces.
@export var feel_distance: float = 2.2
@export var catch_distance: float = 1.05
## Height of its eyes and of the point it looks for on the player.
@export var eye_height: float = 1.6
## Seconds it looks around where it lost the player before going back to its rounds.
@export var search_seconds: float = 5.0
## Physics layers that block its sight.
@export_flags_3d_physics var sight_mask: int = 1
@export_group("Sounds")
@export var step_sounds: Array[AudioStream] = []
@export var step_interval: float = 0.62
@export var chase_sound: AudioStream
@export var breath_loop: AudioStream
@export var alert_sound: AudioStream

var state: State = State.PATROL
var active: bool = true
var _points: Array[Vector3] = []
var _astar := AStar3D.new()
var _path: PackedVector3Array = []
var _target: Vector3
var _last_seen: Vector3
var _search_left: float = 0.0
var _step_left: float = 0.0
var _chase_cooldown: float = 0.0
var _player: Node3D
var _steps: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D
var _breath: AudioStreamPlayer3D
var _home: Transform3D


func _ready() -> void:
	_home = global_transform
	_steps = _player3d(-4.0, 10.0)
	_voice = _player3d(2.0, 14.0)
	_breath = _player3d(-10.0, 4.0)
	if breath_loop != null:
		_breath.stream = breath_loop
		_breath.play()
	EventBus.event.connect(_on_event)
	_build_graph.call_deferred()


func _player3d(db: float, unit: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = &"SFX"
	p.volume_db = db
	p.unit_size = unit
	add_child(p)
	return p


func _build_graph() -> void:
	var root := get_node_or_null(waypoints_root)
	if root == null:
		push_warning("JHNoiseHunter: no waypoints")
		return
	for c: Node in root.get_children():
		if c is Node3D:
			_points.append((c as Node3D).global_position)
	for i in _points.size():
		_astar.add_point(i, _points[i])
	var space := get_world_3d().direct_space_state
	for i in _points.size():
		for j in range(i + 1, _points.size()):
			if _points[i].distance_to(_points[j]) > link_distance:
				continue
			if _clear(space, _points[i] + Vector3.UP, _points[j] + Vector3.UP):
				_astar.connect_points(i, j)
	_pick_patrol()


func _clear(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, sight_mask)
	return space.intersect_ray(q).is_empty()


## Send it back to where it started, calm (after a catch, when the player is put back at a checkpoint).
func reset_to_start() -> void:
	global_transform = _home
	state = State.PATROL
	_path.clear()
	_chase_cooldown = 3.0
	_pick_patrol()


## Make it come and look at a place (a dropped thing, a slammed door).
func hear(at: Vector3) -> void:
	if state == State.CHASE or not active:
		return
	_go_to(at, State.INVESTIGATE)


func _on_event(id: StringName, d: Dictionary) -> void:
	if id != &"noise" or not active:
		return
	var at: Vector3 = d.get("position", global_position)
	if at.distance_to(global_position) <= float(d.get("radius", 8.0)):
		hear(at)


func _physics_process(delta: float) -> void:
	if not active or _points.is_empty():
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
		if _player == null:
			return
	_chase_cooldown = maxf(_chase_cooldown - delta, 0.0)
	var pp := _player.global_position
	var flat := Vector2(pp.x - global_position.x, pp.z - global_position.z).length()
	var sees := _sees_player(pp, flat)
	if sees:
		_last_seen = pp
		if state != State.CHASE and _chase_cooldown <= 0.0:
			_set_state(State.CHASE)
			if chase_sound != null:
				_voice.stream = chase_sound
				_voice.play()
	elif state == State.CHASE:
		_go_to(_last_seen, State.SEARCH)
		_search_left = search_seconds
	elif state != State.CHASE and _player.has_method(&"noise_level") and not _player.get_meta(&"hidden", false):
		var heard := float(_player.call(&"noise_level")) * hearing_range
		if heard > 0.0 and flat < heard and (state != State.INVESTIGATE or pp.distance_to(_target) > 2.0):
			if state == State.PATROL and alert_sound != null:
				_voice.stream = alert_sound
				_voice.play()
			_go_to(pp, State.INVESTIGATE)
	if state == State.CHASE and flat < catch_distance:
		_set_state(State.IDLE)
		caught.emit()
		return
	match state:
		State.CHASE:
			if _clear(get_world_3d().direct_space_state, global_position + Vector3.UP, pp + Vector3.UP):
				_move_toward(pp, chase_speed, delta)
			else:
				if _path.is_empty() or _path[_path.size() - 1].distance_to(pp) > 1.5:
					_path = _route(pp)
				_follow(chase_speed, delta)
		State.INVESTIGATE:
			if _follow(investigate_speed, delta):
				_set_state(State.SEARCH)
				_search_left = search_seconds * 0.6
		State.SEARCH:
			if _path.is_empty() or _follow(investigate_speed, delta):
				_search_left -= delta
				rotate_y(delta * 0.9 * sin(Time.get_ticks_msec() * 0.0015))
				if _search_left <= 0.0:
					_set_state(State.PATROL)
					_pick_patrol()
		State.PATROL:
			if _follow(patrol_speed, delta):
				_pick_patrol()
		State.IDLE:
			pass


func _sees_player(pp: Vector3, flat: float) -> bool:
	if flat > sight_range:
		return false
	# hiding (JHHideSpot): unseen, unless it was already chasing and is right there
	if _player.get_meta(&"hidden", false) and not (state == State.CHASE and flat < feel_distance * 0.6):
		return false
	var eye := global_position + Vector3(0, eye_height, 0)
	var target := pp + Vector3(0, 1.3, 0)
	if flat > feel_distance:
		var fwd := global_transform.basis.z
		fwd.y = 0.0
		var to := target - eye
		to.y = 0.0
		if fwd.normalized().dot(to.normalized()) < cos(deg_to_rad(sight_angle_deg)):
			return false
	var q := PhysicsRayQueryParameters3D.create(eye, target, sight_mask)
	q.exclude = [(_player as CollisionObject3D).get_rid()] if _player is CollisionObject3D else []
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _set_state(s: State) -> void:
	if s == state:
		return
	state = s
	state_changed.emit(s)


func _go_to(at: Vector3, s: State) -> void:
	_target = at
	_path = _route(at)
	_set_state(s)


func _route(to: Vector3) -> PackedVector3Array:
	var a := _astar.get_closest_point(global_position)
	var b := _astar.get_closest_point(to)
	var path := _astar.get_point_path(a, b)
	path.append(Vector3(to.x, global_position.y, to.z))
	return path


func _pick_patrol() -> void:
	if _points.is_empty():
		return
	var i := randi() % _points.size()
	_target = _points[i]
	_path = _route(_target)


## Walks along the path; true when it has arrived at its end.
func _follow(speed: float, delta: float) -> bool:
	while not _path.is_empty():
		var p := _path[0]
		if Vector2(p.x - global_position.x, p.z - global_position.z).length() < 0.25:
			_path.remove_at(0)
			continue
		_move_toward(p, speed, delta)
		return false
	return true


func _move_toward(p: Vector3, speed: float, delta: float) -> void:
	var to := Vector3(p.x - global_position.x, 0.0, p.z - global_position.z)
	var d := to.length()
	if d < 0.01:
		return
	var step := minf(speed * delta, d)
	global_position += to / d * step
	var look := global_position + to / d
	var want := global_transform.looking_at(look, Vector3.UP, true).basis
	global_basis = global_basis.slerp(want.orthonormalized(), clampf(delta * 8.0, 0.0, 1.0)).orthonormalized()
	_step_left -= delta * (speed / patrol_speed)
	if _step_left <= 0.0 and not step_sounds.is_empty():
		_step_left = step_interval
		_steps.stream = step_sounds[randi() % step_sounds.size()]
		_steps.pitch_scale = randf_range(0.85, 1.0)
		_steps.play()
