class_name JHPlaceSpot
extends Node3D
## A place where a carried item can be put down. The item snaps to this node's transform.
## Needs a CollisionObject3D child (StaticBody3D or Area3D) to be looked at.

signal item_placed(item: Node)

@export var accept_tags: PackedStringArray = []
@export var prompt_key: StringName = &"prompt_put_down"
@export var require_flags: PackedStringArray = []
@export var set_flags: PackedStringArray = []
@export var add_counter: StringName = &""
@export var emit_event: StringName = &""
@export var thought_key: StringName = &""
## Placed items can no longer be picked up (e.g. clean dishes in the rack).
@export var lock_items: bool = false
@export var place_sound: AudioStream

## Optional: register on another collider (several spots can share one, e.g. slots in a rack).
@export var target_body: NodePath

var item: Node = null


func _ready() -> void:
	var bodies := find_children("*", "CollisionObject3D", true, false)
	var extra := get_node_or_null(target_body)
	if extra != null:
		bodies.append(extra)
	for c: Node in bodies:
		var body := c as CollisionObject3D
		var list: Array = body.get_meta(&"jh_targets", [])
		list.append(self)
		body.set_meta(&"jh_targets", list)


func accepts(tag: StringName) -> bool:
	return item == null and tag != &"" and accept_tags.has(String(tag)) and Story.has_all(require_flags)


func is_targetable(carried_tag: StringName) -> bool:
	return accepts(carried_tag)


func is_available(carried_tag: StringName) -> bool:
	return accepts(carried_tag)


func prompt_text() -> String:
	return tr(prompt_key)


func place(carryable: JHCarryable) -> void:
	item = carryable
	carryable.place_on(self)
	if place_sound != null:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"SFX"
		p.stream = place_sound
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
	for f: String in set_flags:
		Story.set_flag(StringName(f), true)
	if add_counter != &"":
		Story.add_count(add_counter)
	if thought_key != &"":
		EventBus.thought_requested.emit(thought_key, 3.5)
	item_placed.emit(carryable)
	if emit_event != &"":
		EventBus.event.emit(emit_event, {"source": self, "item": carryable})


## Used when loading a save: put the item here without re-running the results.
func accept_loaded(carryable: JHCarryable) -> void:
	item = carryable
	carryable.place_on(self)


func release(carryable: Node) -> void:
	if item == carryable:
		item = null
