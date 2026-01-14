class_name JHCarryable
extends Node3D
## An item the player can pick up, carry in front of the camera and put down on a JHPlaceSpot.
## Put this script on the item's root Node3D. The item needs a CollisionObject3D child
## (usually a StaticBody3D with a CollisionShape3D) so it can be looked at.
## Right click (cancel) puts it back where it came from.

signal picked_up
signal placed(spot: Node)
signal returned

@export var item_tag: StringName = &"item"
@export var prompt_key: StringName = &"prompt_pick_up"
## Stable id for saving. Defaults to the node name, so keep names unique.
@export var persist_id: StringName = &""
@export var require_flags: PackedStringArray = []
@export var forbid_flags: PackedStringArray = []
## Flags set the first time it is picked up.
@export var pickup_flags: PackedStringArray = []
## Thought shown the first time it is picked up (e.g. "I don't remember using this one.").
@export var first_pickup_thought_key: StringName = &""
@export var hold_position: Vector3 = Vector3(0.12, -0.16, -0.42)
@export var hold_rotation_deg: Vector3 = Vector3.ZERO
@export var pickup_sound: AudioStream
@export var place_sound: AudioStream

var carried: bool = false
var current_spot: Node = null
var _home_parent: Node
var _home_transform: Transform3D
var _bodies: Array[CollisionObject3D] = []
var _layers: Array[int] = []
var _sfx: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(&"jh_persist")
	add_to_group(&"jh_carryable")
	if persist_id == &"":
		persist_id = name
	_home_parent = get_parent()
	_home_transform = transform
	for c: Node in find_children("*", "CollisionObject3D", true, false):
		var body := c as CollisionObject3D
		_bodies.append(body)
		_layers.append(body.collision_layer)
		var list: Array = body.get_meta(&"jh_targets", [])
		list.append(self)
		body.set_meta(&"jh_targets", list)
	_sfx = AudioStreamPlayer3D.new()
	_sfx.bus = &"SFX"
	_sfx.unit_size = 2.0
	add_child(_sfx)


func is_targetable(carried_tag: StringName) -> bool:
	return not carried and carried_tag == &"" and Story.has_all(require_flags) and Story.has_none(forbid_flags) \
		and (current_spot == null or not bool(current_spot.get(&"lock_items")))


func is_available(carried_tag: StringName) -> bool:
	return is_targetable(carried_tag)


func prompt_text() -> String:
	return tr(prompt_key)


func _play(s: AudioStream) -> void:
	if s != null:
		_sfx.stream = s
		_sfx.play()


func pick_up(hold_parent: Node3D) -> void:
	if current_spot != null and current_spot.has_method(&"release"):
		current_spot.call(&"release", self)
	current_spot = null
	carried = true
	_set_collision(false)
	reparent(hold_parent, false)
	position = hold_position
	rotation_degrees = hold_rotation_deg
	_play(pickup_sound)
	var first := false
	for f: String in pickup_flags:
		if not Story.has(StringName(f)):
			first = true
		Story.set_flag(StringName(f), true)
	var seen := StringName("seen_item:%s" % persist_id)
	if not Story.has(seen):
		Story.set_flag(seen, true)
		if first_pickup_thought_key != &"":
			EventBus.thought_requested.emit(first_pickup_thought_key, 3.5)
	picked_up.emit()


func place_on(spot: Node3D) -> void:
	carried = false
	current_spot = spot
	reparent(spot, false)
	transform = Transform3D.IDENTITY
	_set_collision(true)
	_play(place_sound)
	placed.emit(spot)


## Pouring: run (or stop) the item's water streams.
func set_pouring(on: bool) -> void:
	for c: Node in find_children("*", "Node3D", true, false):
		if c is JHWaterStream:
			(c as JHWaterStream).forced = on


func return_home() -> void:
	carried = false
	current_spot = null
	if get_parent() != _home_parent:
		reparent(_home_parent, false)
	transform = _home_transform
	_set_collision(true)
	_play(place_sound)
	returned.emit()


## Hide the item for good (used up, e.g. poured into a bowl).
func consume() -> void:
	carried = false
	if get_parent() != _home_parent:
		reparent(_home_parent, false)
	transform = _home_transform
	visible = false
	_set_collision(false)
	Story.set_flag(StringName("consumed:%s" % persist_id), true)


func _set_collision(on: bool) -> void:
	for i in _bodies.size():
		_bodies[i].collision_layer = _layers[i] if on else 0


# --- saving -----------------------------------------------------------------

func save_state() -> Dictionary:
	var spot_path := ""
	if current_spot != null:
		spot_path = String(get_tree().current_scene.get_path_to(current_spot))
	return {"id": String(persist_id), "spot": spot_path, "tag": String(item_tag), "carried": carried,
		"visible": visible, "extra": _save_extra()}


func load_state(d: Dictionary) -> void:
	item_tag = StringName(d.get("tag", item_tag))
	visible = bool(d.get("visible", true))
	var spot_path := String(d.get("spot", ""))
	if spot_path != "":
		var spot := get_tree().current_scene.get_node_or_null(spot_path) as Node3D
		if spot != null and spot.has_method(&"accept_loaded"):
			spot.call(&"accept_loaded", self)
		elif spot != null:
			place_on(spot)
	else:
		return_home()
	if not visible:
		_set_collision(false)
	_load_extra(d.get("extra", {}))


## Override in subclasses to save item-specific state (e.g. how clean a dish is).
func _save_extra() -> Dictionary:
	return {}


func _load_extra(_d: Dictionary) -> void:
	pass
