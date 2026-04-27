class_name JHCreatureAnimator
extends Node
## Plays an animated creature's clips by itself (child of the creature's root node).
##
## Watches how the root moves: while it moves (or just after it jumped somewhere, as stalkers that only move
## unseen do) the walk plays, faster moves play the run, standing still plays the idle. Scripts can ask for a
## one-off clip with play_once(&"Attack_Lunge") (a lunge, a scream); the loop resumes when it ends.
## The clips come from the first AnimationPlayer under the root (an imported model's own player).

## Clip names in the model's AnimationPlayer (empty = not used).
@export var idle_clip: StringName = &"Idle"
@export var walk_clip: StringName = &"Walk"
@export var run_clip: StringName = &""
## Speed (m/s) above which it walks, and above which it runs.
@export var walk_speed: float = 0.25
@export var run_speed: float = 2.6
## After a sudden jump (more than `jump_distance` in one frame) the walk plays this long.
@export var jump_distance: float = 0.8
@export var walk_after_jump: float = 0.9
## Playback speed of the walk and run (the clip's own pace is 1).
@export var move_playback: float = 1.0
@export var blend: float = 0.25

var _player: AnimationPlayer
var _root: Node3D
var _last: Vector3
var _speed: float = 0.0
var _move_left: float = 0.0
var _once_left: float = 0.0


func _ready() -> void:
	_root = get_parent() as Node3D
	var found := _root.find_children("*", "AnimationPlayer", true, false) if _root != null else []
	if found.is_empty():
		push_warning("JHCreatureAnimator: no AnimationPlayer under %s" % _root)
		set_process(false)
		return
	_player = found[0] as AnimationPlayer
	for clip: StringName in [idle_clip, walk_clip, run_clip]:
		if clip != &"" and _player.has_animation(clip):
			_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_last = _root.global_position
	_loop(idle_clip, 1.0)


## Play `clip` once (it overrides the walk/idle until it ends). Returns its length in seconds (0 if missing).
func play_once(clip: StringName, playback: float = 1.0) -> float:
	if _player == null or not _player.has_animation(clip):
		return 0.0
	var a := _player.get_animation(clip)
	a.loop_mode = Animation.LOOP_NONE
	_player.play(clip, 0.08, playback)
	_once_left = a.length / maxf(playback, 0.01)
	return _once_left


func is_busy() -> bool:
	return _once_left > 0.0


func _process(delta: float) -> void:
	var p := _root.global_position
	var moved := Vector2(p.x - _last.x, p.z - _last.z).length()
	_last = p
	if moved > jump_distance:
		_move_left = walk_after_jump
		moved = 0.0
	_speed = lerpf(_speed, moved / maxf(delta, 0.0001), clampf(delta * 8.0, 0.0, 1.0))
	_move_left = maxf(_move_left - delta, 0.0)
	if _once_left > 0.0:
		_once_left -= delta
		if _once_left > 0.0:
			return
	if run_clip != &"" and _speed > run_speed:
		_loop(run_clip, move_playback)
	elif _speed > walk_speed or _move_left > 0.0:
		_loop(walk_clip, move_playback)
	else:
		_loop(idle_clip, 1.0)


func _loop(clip: StringName, playback: float) -> void:
	if clip == &"" or _player == null or not _player.has_animation(clip):
		return
	if _player.current_animation == clip and _player.is_playing():
		return
	_player.play(clip, blend, playback)
