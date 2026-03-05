class_name JHUseMotion
extends Node
## Moves a thing along a short path when an interactable is used, e.g. an item passed over the
## barcode scanner and put down on the other side. A light can flash and a sound play at one point of
## the path (the scanner's red line and beep). After loading a save, anything already moved is put
## straight at the end of its path.

@export var interactable: NodePath
@export var target: NodePath
## World positions, in order; the move starts from where the target is.
@export var points: PackedVector3Array = []
@export_range(0.05, 3.0, 0.05) var seconds_per_leg: float = 0.22
## Index into points where the flash and sound happen (-1 = none).
@export var flash_at: int = 0
## Shown for a moment at the flash (a red scan line, a light).
@export var flash_nodes: Array[NodePath] = []
@export var flash_sound: AudioStream
@export_range(-30.0, 12.0, 0.5) var flash_volume_db: float = -10.0
## The flag the interactable sets when used, so a loaded save knows the move already happened.
@export var done_flag: StringName = &""

var _player: AudioStreamPlayer3D
var _tween: Tween


func _ready() -> void:
	var it := get_node_or_null(interactable) as JHInteractable
	if it == null:
		push_warning("JHUseMotion %s: interactable missing" % get_path())
		return
	it.used.connect(func(_a: Node) -> void: play())
	_set_flash(false)
	if flash_sound != null:
		_player = AudioStreamPlayer3D.new()
		_player.stream = flash_sound
		_player.volume_db = flash_volume_db
		_player.bus = &"SFX"
		_player.unit_size = 3.0
		add_child(_player)
	EventBus.state_loaded.connect(_on_loaded)


func play() -> void:
	var t := get_node_or_null(target) as Node3D
	if t == null or points.is_empty():
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in points.size():
		_tween.tween_property(t, "global_position", points[i], seconds_per_leg)
		if i == flash_at:
			_tween.tween_callback(_flash)
			_tween.tween_interval(0.12)


func _flash() -> void:
	if _player != null:
		var t := get_node_or_null(target) as Node3D
		if t != null:
			_player.global_position = t.global_position
		_player.play()
	_set_flash(true)
	get_tree().create_timer(0.14).timeout.connect(_set_flash.bind(false))


func _set_flash(on: bool) -> void:
	for p: NodePath in flash_nodes:
		var n := get_node_or_null(p)
		if n != null:
			n.set(&"visible", on)


func _on_loaded() -> void:
	var t := get_node_or_null(target) as Node3D
	if t != null and done_flag != &"" and Story.has(done_flag) and not points.is_empty():
		t.global_position = points[points.size() - 1]
