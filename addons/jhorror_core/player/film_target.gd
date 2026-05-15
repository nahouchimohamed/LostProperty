class_name JHFilmTarget
extends Node3D
## Something worth filming: hold the raised camcorder on it (near the middle of the frame, close enough,
## nothing in between) for `hold_seconds` and it is "filmed": sets `set_flag`, emits `filmed` and the
## EventBus event "filmed:<id>". The viewfinder shows the shot closing in while it is held.
## Only counts once (and only while `require_flags` are all set).

signal filmed

@export var id: StringName = &""
@export var label_key: StringName = &""
@export var hold_seconds: float = 2.0
@export var max_distance: float = 9.0
## How far off the centre of the frame it may be (degrees).
@export var aim_degrees: float = 9.0
@export var set_flag: StringName = &""
@export var require_flags: PackedStringArray = []
## Needs night vision on to be seen (things only the infrared shows).
@export var needs_night_vision: bool = false
@export var done_sound: AudioStream
@export_flags_3d_physics var block_mask: int = 1

var done: bool = false
var _held: float = 0.0
var _cam: JHCamcorder
var _sfx: AudioStreamPlayer


func _ready() -> void:
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = &"SFX"
	add_child(_sfx)
	if set_flag != &"" and Story.has(set_flag):
		done = true


func _process(delta: float) -> void:
	if done:
		return
	if _cam == null:
		var p := get_tree().get_first_node_in_group(&"player")
		if p == null:
			return
		_cam = p.get_node_or_null("Camcorder") as JHCamcorder
		if _cam == null:
			return
	for f: String in require_flags:
		if not Story.has(StringName(f)):
			return
	if not _in_shot():
		_held = maxf(_held - delta * 2.0, 0.0)
		return
	_held += delta
	var text := tr(label_key) if label_key != &"" else ""
	_cam.show_focus(_held / hold_seconds, text)
	if _held >= hold_seconds:
		done = true
		_cam.show_focus(1.0, text)
		if set_flag != &"":
			Story.set_flag(set_flag, true)
		if done_sound != null:
			_sfx.stream = done_sound
			_sfx.play()
		filmed.emit()
		EventBus.event.emit(StringName("filmed:%s" % id), {})


func _in_shot() -> bool:
	if not _cam.is_raised():
		return false
	if needs_night_vision and not _cam.night_vision_on():
		return false
	var cam := _cam.player.camera
	var at := global_position
	var to := at - cam.global_position
	if to.length() > max_distance:
		return false
	if to.normalized().dot(-cam.global_transform.basis.z) < cos(deg_to_rad(aim_degrees * clampf(cam.fov / 70.0, 0.4, 1.2))):
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, at, block_mask)
	q.exclude = [_cam.player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(at) < 0.4
