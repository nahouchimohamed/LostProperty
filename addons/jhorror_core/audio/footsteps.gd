class_name JHFootsteps
extends AudioStreamPlayer3D
## Player component: plays a footstep every step_length metres walked, picking the sound set from
## the surface under the player. Never repeats the same sample twice in a row.

@export var footstep_set: JHFootstepSet
@export var step_length: float = 0.62
@export_range(0.0, 0.3, 0.01) var pitch_variation: float = 0.07

var _distance: float = 0.0
var _last_pos: Vector3
var _last_stream: AudioStream
var _body: CharacterBody3D


func _ready() -> void:
	_body = get_parent() as CharacterBody3D
	bus = &"SFX"
	if _body != null:
		_last_pos = _body.global_position


func _physics_process(_delta: float) -> void:
	if _body == null or footstep_set == null:
		return
	var p := _body.global_position
	var moved := Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length()
	_last_pos = p
	if not _body.is_on_floor() or moved > 0.5:
		return
	_distance += moved
	if _distance >= step_length:
		_distance = 0.0
		step()


func surface_under() -> StringName:
	var space := _body.get_world_3d().direct_space_state
	var from := _body.global_position + Vector3.UP * 0.2
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.6)
	q.exclude = [_body.get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return footstep_set.default_surface
	var col := hit["collider"] as Node
	if col.has_meta(&"surface"):
		return StringName(col.get_meta(&"surface"))
	for g: StringName in col.get_groups():
		if String(g).begins_with("surface_"):
			return StringName(String(g).trim_prefix("surface_"))
	return footstep_set.default_surface


func step() -> void:
	var streams := footstep_set.get_streams(surface_under())
	if streams.is_empty():
		return
	var s: AudioStream = streams.pick_random()
	if s == _last_stream and streams.size() > 1:
		s = streams[(streams.find(s) + 1) % streams.size()]
	_last_stream = s
	stream = s
	volume_db = footstep_set.volume_db
	pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	play()
