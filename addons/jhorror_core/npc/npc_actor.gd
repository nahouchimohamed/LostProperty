class_name JHNpcActor
extends Node3D
## A simple non-player character: walks along points on the ground, turns to face things and plays
## its model's animations. Levels drive it with await-able calls (walk_path, face, play_once).
## The model is any child scene with an AnimationPlayer; animation names are set per model.

signal arrived

@export var idle_anim: StringName = &"Idle"
@export var walk_anim: StringName = &"Walk"
## Optional extra animations for models that ship without their own (for example motion files that
## share the model's skeleton). Added to the model's AnimationPlayer as the library "npc".
@export var animation_library: AnimationLibrary
@export_range(0.3, 4.0, 0.05) var walk_speed: float = 1.15  ## metres per second
@export_range(30.0, 720.0, 10.0) var turn_speed_deg: float = 240.0
## Footstep sounds played while walking (one picked at random per step).
@export var step_sounds: Array[AudioStream] = []
@export_range(0.2, 1.5, 0.05) var step_interval: float = 0.55
@export_range(-30.0, 6.0, 0.5) var step_volume_db: float = -12.0

var anim: AnimationPlayer
var _walking: bool = false
var _step_t: float = 0.0
var _steps: AudioStreamPlayer3D


func _ready() -> void:
	var found := find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		anim = found[0] as AnimationPlayer
		if animation_library != null and not anim.has_animation_library(&"npc"):
			anim.add_animation_library(&"npc", animation_library)
		for a: StringName in [idle_anim, walk_anim]:
			var full := _full_name(a)
			if full != &"" and anim.has_animation(full):
				anim.get_animation(full).loop_mode = Animation.LOOP_LINEAR
	_steps = AudioStreamPlayer3D.new()
	_steps.bus = &"SFX"
	_steps.volume_db = step_volume_db
	_steps.position = Vector3(0, 0.05, 0)
	add_child(_steps)
	play_loop(idle_anim)


## The model's own name for an animation: exact, or ending with "|<name>" (Blender exports).
func _full_name(a: StringName) -> StringName:
	if anim == null or a == &"":
		return &""
	if anim.has_animation(a):
		return a
	if anim.has_animation(StringName("npc/" + String(a))):
		return StringName("npc/" + String(a))
	for n: StringName in anim.get_animation_list():
		if String(n).ends_with("|" + String(a)) or String(n).ends_with("_" + String(a)):
			return n
	return &""


func play_loop(a: StringName, blend: float = 0.25) -> void:
	var full := _full_name(a)
	if full != &"":
		anim.play(full, blend)


## Play an animation once, then go back to idle. Awaits the end.
func play_once(a: StringName, blend: float = 0.2) -> void:
	var full := _full_name(a)
	if full == &"":
		return
	anim.get_animation(full).loop_mode = Animation.LOOP_NONE
	anim.play(full, blend)
	await anim.animation_finished
	if is_inside_tree():
		play_loop(idle_anim)


## Turn on the spot to face a world point. Awaits the end.
func face(point: Vector3) -> void:
	var d := point - global_position
	d.y = 0.0
	if d.length() < 0.01:
		return
	var target := atan2(d.x, d.z)
	var diff := wrapf(target - rotation.y, -PI, PI)
	var secs := absf(rad_to_deg(diff)) / turn_speed_deg
	if secs < 0.02:
		rotation.y = target
		return
	var t := create_tween()
	t.tween_property(self, "rotation:y", rotation.y + diff, secs).set_trans(Tween.TRANS_SINE)
	await t.finished


## Walk through the points in order (y is ignored; the actor keeps its height), then idle.
func walk_path(points: Array[Vector3]) -> void:
	for p: Vector3 in points:
		var goal := Vector3(p.x, global_position.y, p.z)
		await face(goal)
		if not is_inside_tree():
			return
		play_loop(walk_anim, 0.2)
		_walking = true
		var dist := global_position.distance_to(goal)
		var t := create_tween()
		t.tween_property(self, "global_position", goal, dist / walk_speed)
		await t.finished
		_walking = false
	if is_inside_tree():
		play_loop(idle_anim)
		arrived.emit()


func _process(delta: float) -> void:
	if not _walking or step_sounds.is_empty():
		return
	_step_t -= delta
	if _step_t <= 0.0:
		_step_t = step_interval
		_steps.stream = step_sounds.pick_random()
		_steps.pitch_scale = randf_range(0.93, 1.07)
		_steps.play()


## Where the face is, for looking someone in the eye: the head bone if the model has one.
func face_point() -> Vector3:
	for sk: Node in find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D
		for i in s.get_bone_count():
			if s.get_bone_name(i).to_lower().ends_with("head"):
				return s.global_transform * s.get_bone_global_pose(i).origin + Vector3.UP * 0.06
	return global_position + Vector3.UP * 1.55
