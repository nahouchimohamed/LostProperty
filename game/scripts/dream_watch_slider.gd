extends Node3D
## A Japanese sliding door in the old house of "The Pocket Watch" dream (fusuma, shoji, wooden itado or the
## genkan's glass door): one or two leaves that slide sideways along their track into the wall beside the
## doorway. Built by tools/build_dream_watch.gd (the leaves are room-shell panels with sourced textures).
##  - `interactive`: an interactable under the first leaf ("Use/Slide") opens and shuts it.
##  - whoever is in the group "watch_door_opener" (Fumiko, the one who walks the house) slides it open when
##    close and it is shut: the door opens by itself.
##  - `hold_source`: an interactable whose hold progress slides it (her door in the last loop).
##  - `open_on_show`: when its flag gate shows it, it slides from shut to `rest` (her door opening a hand's
##    width by itself, the storeroom door standing open).
## The group "watch_slider" gets `reset_open()` at each loop start and retry.

@export var leaves: Array[NodePath] = []
## How far each leaf travels when fully open (local offset, metres).
@export var travel: Array[Vector3] = []
## 0 shut .. 1 open: where it rests when the dream starts or a loop starts over.
@export_range(0.0, 1.0, 0.01) var rest: float = 1.0
@export var interactive: bool = false
@export var open_on_show: bool = false
@export var hold_source: NodePath
@export var slide_sound: AudioStream
@export var opener_distance: float = 1.7

var amount: float = 1.0
var _leaf: Array[Node3D] = []
var _base: Array[Vector3] = []
var _tween: Tween
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(&"watch_slider")
	for p: NodePath in leaves:
		var n := get_node(p) as Node3D
		_leaf.append(n)
		_base.append(n.position)
	_sound = AudioStreamPlayer3D.new()
	_sound.bus = &"SFX"
	_sound.stream = slide_sound
	_sound.volume_db = -8.0
	_sound.unit_size = 3.0
	add_child(_sound)
	if not _leaf.is_empty():
		_sound.position = _leaf[0].position + Vector3(0, 1.0, 0)
	_set_amount(0.0 if open_on_show else rest)
	if interactive and not _leaf.is_empty():
		var it := _leaf[0].get_node_or_null("Use/Slide")
		if it != null:
			it.connect(&"used", func(_a: Node) -> void: toggle())
	if not hold_source.is_empty():
		var h := get_node_or_null(hold_source)
		if h != null:
			h.connect(&"hold_progress", func(p: float) -> void: _set_amount(maxf(amount, p * 0.92)))
	if open_on_show:
		visibility_changed.connect(_on_shown)
		_on_shown.call_deferred()


func _on_shown() -> void:
	if is_visible_in_tree():
		_set_amount(0.0)
		slide_to(rest, 2.2, 0.4)


func _set_amount(a: float) -> void:
	amount = clampf(a, 0.0, 1.0)
	for i in _leaf.size():
		var t: Vector3 = travel[i] if i < travel.size() else Vector3.ZERO
		_leaf[i].position = _base[i] + t * amount


func slide_to(a: float, sec: float = 0.7, delay: float = 0.0) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	_tween.tween_callback(func() -> void:
		if slide_sound != null and is_visible_in_tree():
			_sound.pitch_scale = randf_range(0.9, 1.08)
			_sound.play())
	_tween.tween_method(_set_amount, amount, a, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func toggle() -> void:
	slide_to(0.0 if amount > 0.5 else 1.0)


func reset_open() -> void:
	if _tween != null:
		_tween.kill()
	_set_amount(rest)


func _physics_process(_delta: float) -> void:
	if not interactive or amount > 0.5 or not is_visible_in_tree() or (_tween != null and _tween.is_running()):
		return
	var here := _leaf[0].global_position if not _leaf.is_empty() else global_position
	for n: Node in get_tree().get_nodes_in_group(&"watch_door_opener"):
		var o := n as Node3D
		if o != null and o.is_visible_in_tree() and Vector2(o.global_position.x - here.x, o.global_position.z - here.z).length() < opener_distance:
			slide_to(1.0, 0.45)
			return
