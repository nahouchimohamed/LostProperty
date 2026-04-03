class_name JHMazeStalker
extends Node
## Something that hunts the player through a grid maze, one cell at a time, but only while nobody is
## looking at it: it never moves while it is in view, and never moves into a place the player can see.
## Turn your back and it comes closer. When it reaches the player unseen, `caught` is emitted and it
## waits (the game decides what that means, then calls `reset()`).
## The maze: `cols` x `rows` cells of `cell` metres; cell (0, 0) has its north-west corner at `origin`
## (rows run south, towards -z). `open` has one byte per cell: bit 0 north (+z), 1 east (+x), 2 south (-z),
## 3 west (-x) when that side has no wall.

signal caught
signal moved(cell: Vector2i)

@export var stalker_path: NodePath
@export var origin: Vector3 = Vector3.ZERO
@export var cell: float = 2.0
@export var cols: int = 8
@export var rows: int = 8
@export var open: PackedByteArray = PackedByteArray()
## Where it waits at the start, and goes back to after a catch.
@export var lair: Vector2i = Vector2i.ZERO
## It hunts while this flag is set and none of stop_flags are.
@export var start_flag: StringName = &"maze_hunt"
@export var stop_flags: PackedStringArray = []
## Seconds between steps; `pace` (0 to 1) moves it towards min_step_seconds.
@export var step_seconds: float = 3.6
@export var min_step_seconds: float = 1.5
@export_range(0.0, 1.0) var pace: float = 0.0
## How close (metres) it has to be, unseen, to catch the player.
@export var catch_distance: float = 1.5
## Played where it lands each step (quiet), and looped on it while it is near.
@export var step_sound: AudioStream
@export var near_sound: AudioStream
## Cells (path steps) at which `near` turns true: the game can flicker lights, breathe, etc.
@export var near_steps: int = 2

const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var current: Vector2i
var near: bool = false
var paused: bool = false
var _t: float = 0.0
var _stalker: Node3D
var _breath: AudioStreamPlayer3D


func _ready() -> void:
	_stalker = get_node_or_null(stalker_path) as Node3D
	current = lair
	if _stalker != null and near_sound != null:
		_breath = AudioStreamPlayer3D.new()
		_breath.name = "NearBreath"
		_breath.stream = near_sound
		_breath.bus = &"SFX"
		_breath.volume_db = -4.0
		_breath.unit_size = 2.0
		_breath.position = Vector3(0, 1.9, 0)
		_stalker.add_child.call_deferred(_breath)
		_breath.finished.connect(func() -> void:
			if near and _active():
				_breath.play())


func centre(c: Vector2i) -> Vector3:
	return Vector3(origin.x + (c.x + 0.5) * cell, origin.y, origin.z - (c.y + 0.5) * cell)


func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(clampi(floori((p.x - origin.x) / cell), 0, cols - 1), clampi(floori((origin.z - p.z) / cell), 0, rows - 1))


func inside(p: Vector3) -> bool:
	var cx := (p.x - origin.x) / cell
	var cz := (origin.z - p.z) / cell
	return cx >= 0.0 and cz >= 0.0 and cx < cols and cz < rows and p.y < origin.y + 3.0 and p.y > origin.y - 1.0


func is_open(c: Vector2i, d: int) -> bool:
	var i := c.y * cols + c.x
	return i >= 0 and i < open.size() and (open[i] & (1 << d)) != 0


## The cells from `a` to `b` along the corridors (both included); empty if there is no way.
func path(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var prev := {a: a}
	var q: Array[Vector2i] = [a]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		if c == b:
			break
		for d in 4:
			if not is_open(c, d):
				continue
			var o: Vector2i = c + DIRS[d]
			if o.x < 0 or o.y < 0 or o.x >= cols or o.y >= rows or prev.has(o):
				continue
			prev[o] = c
			q.append(o)
	var out: Array[Vector2i] = []
	if not prev.has(b):
		return out
	var c2 := b
	while c2 != a:
		out.push_front(c2)
		c2 = prev[c2]
	out.push_front(a)
	return out


func _active() -> bool:
	if paused or _stalker == null or not Story.has(start_flag):
		return false
	for f: String in stop_flags:
		if Story.has(StringName(f)):
			return false
	return true


func _player() -> Node3D:
	return get_tree().get_first_node_in_group(&"player") as Node3D


## True if the player's camera can see this point (in the view, and no wall in between).
func seen(point: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not cam.is_position_in_frustum(point):
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, point, 1)
	var pl := _player()
	if pl is CollisionObject3D:
		q.exclude = [(pl as CollisionObject3D).get_rid()]
	return cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _seen_at(p: Vector3) -> bool:
	return seen(p + Vector3(0, 1.0, 0)) or seen(p + Vector3(0, 1.9, 0))


## Puts it in a cell, turned to face the player.
func place(c: Vector2i) -> void:
	current = c
	if _stalker == null:
		return
	_stalker.global_position = centre(c)
	var pl := _player()
	if pl != null:
		var to := pl.global_position - _stalker.global_position
		to.y = 0.0
		if to.length() > 0.01:
			_stalker.global_rotation.y = atan2(to.x, to.z)
	_stalker.visible = true


## Back to its lair (after a catch), hunting again.
func reset() -> void:
	paused = false
	_t = 0.0
	place(lair)


## Moves it up to `steps` cells nearer at once, if it can do so unseen.
func rush(steps: int) -> void:
	for i in steps:
		_step(true)


func _process(delta: float) -> void:
	if not _active():
		if _breath != null and _breath.playing:
			_breath.stop()
		return
	if _stalker != null and not _stalker.visible:
		place(current)
	var pl := _player()
	if pl == null:
		return
	# unseen, close enough: it has her
	if _stalker.global_position.distance_to(pl.global_position) < catch_distance and inside(pl.global_position) \
			and not _seen_at(_stalker.global_position):
		paused = true
		caught.emit()
		return
	_t += delta
	if _t >= lerpf(step_seconds, min_step_seconds, pace):
		_t = 0.0
		_step(false)
	var steps_away := path(current, cell_of(pl.global_position)).size() - 1
	var was := near
	near = inside(pl.global_position) and steps_away >= 0 and steps_away <= near_steps
	if _breath != null and near and not was and not _breath.playing:
		_breath.play()


func _step(quiet: bool) -> void:
	var pl := _player()
	if pl == null or not inside(pl.global_position) or _stalker == null:
		return
	if _seen_at(_stalker.global_position):
		return  # it does not move while it is watched
	var p := path(current, cell_of(pl.global_position))
	if p.size() < 2:
		return
	var nxt: Vector2i = p[1]
	var at := centre(nxt)
	if nxt != cell_of(pl.global_position) and _seen_at(at):
		return  # and it never steps where it would be seen
	if nxt == cell_of(pl.global_position):
		# into her own cell: just behind her, out of sight
		var back := -pl.global_basis.z
		back.y = 0.0
		at = pl.global_position - back.normalized() * 0.9
		at.y = origin.y
		if _seen_at(at):
			return
	place(nxt)
	_stalker.global_position = at
	_stalker.look_at(Vector3(pl.global_position.x, at.y, pl.global_position.z), Vector3.UP, true)
	moved.emit(nxt)
	if step_sound != null and not quiet:
		var s := AudioStreamPlayer3D.new()
		s.stream = step_sound
		s.bus = &"SFX"
		s.volume_db = -6.0
		s.pitch_scale = randf_range(0.7, 0.85)
		s.unit_size = 3.0
		add_child(s)
		s.global_position = at + Vector3(0, 0.1, 0)
		s.play()
		s.finished.connect(s.queue_free)
