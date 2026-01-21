class_name JHAutoDoor
extends Node3D
## An automatic sliding door (shops, stations). Opens while the player or any node in the group
## "door_opener" (e.g. an NPC) is within `radius` of this node, and closes again after a short wait.
## Panels slide by their own offsets; the blocking collision is turned off while open.

@export var panels: Array[NodePath] = []
## World-space slide for each panel, in the same order as `panels`.
@export var open_offsets: Array[Vector3] = []
@export var block_shape: NodePath
@export_range(0.5, 6.0, 0.1) var radius: float = 2.2
@export_range(0.1, 3.0, 0.05) var slide_seconds: float = 0.7
@export_range(0.0, 5.0, 0.1) var close_delay: float = 1.0
## Played once each time the door opens (e.g. a shop chime).
@export var open_sound: AudioStream
@export var move_sound: AudioStream
@export_range(-30.0, 6.0, 0.5) var volume_db: float = -6.0
## While this flag is set the door stays shut (closed for the night). Empty = never locked.
@export var locked_flag: StringName = &""

var is_open: bool = false
var _closed: Dictionary = {}  # Node3D -> local position
var _wait: float = 0.0
var _sfx: AudioStreamPlayer3D
var _tween: Tween


func _ready() -> void:
	for p: NodePath in panels:
		var n := get_node_or_null(p) as Node3D
		if n != null:
			_closed[n] = n.position
	_sfx = AudioStreamPlayer3D.new()
	_sfx.bus = &"SFX"
	_sfx.volume_db = volume_db
	add_child(_sfx)


func _someone_near() -> bool:
	if locked_flag != &"" and Story.has(locked_flag):
		return false
	var list: Array[Node] = get_tree().get_nodes_in_group(&"door_opener")
	list.append_array(get_tree().get_nodes_in_group(&"player"))
	for n: Node in list:
		var n3 := n as Node3D
		if n3 != null and n3.is_visible_in_tree() and n3.global_position.distance_to(global_position) < radius:
			return true
	return false


func _process(delta: float) -> void:
	if _someone_near():
		_wait = close_delay
		if not is_open:
			_set_open(true)
	elif is_open:
		_wait -= delta
		if _wait <= 0.0:
			_set_open(false)


func _set_open(open: bool) -> void:
	is_open = open
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	var i := 0
	for p: NodePath in panels:
		var n := get_node_or_null(p) as Node3D
		if n != null and _closed.has(n):
			var off := open_offsets[i] if i < open_offsets.size() else Vector3.ZERO
			var parent := n.get_parent() as Node3D
			var local_off := off if parent == null else parent.global_basis.inverse() * off
			_tween.tween_property(n, "position", (_closed[n] as Vector3) + (local_off if open else Vector3.ZERO), slide_seconds)
		i += 1
	var shape := get_node_or_null(block_shape) as CollisionShape3D
	if shape != null:
		shape.set_deferred(&"disabled", open)
	if open and open_sound != null:
		_sfx.stream = open_sound
		_sfx.play()
	elif move_sound != null:
		_sfx.stream = move_sound
		_sfx.play()
