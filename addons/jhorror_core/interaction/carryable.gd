class_name JHCarryable
extends Node3D
## An item the player can pick up, carry in front of the camera and put down on a JHPlaceSpot.
## Put this script on the item's root Node3D. The item needs a CollisionObject3D child
## (usually a StaticBody3D with a CollisionShape3D) so it can be looked at.
## While carried, a faint copy of it glows where it came from; looking at that and pressing right
## click (cancel) puts it back there.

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
var _ghost: Node3D
var _ghost_mat: StandardMaterial3D
var _ghost_aimed: bool = false
var _ghost_t: float = 0.0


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
	_make_ghost()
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
	_clear_ghost()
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
	_clear_ghost()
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
	_clear_ghost()
	carried = false
	if get_parent() != _home_parent:
		reparent(_home_parent, false)
	transform = _home_transform
	visible = false
	_set_collision(false)
	Story.set_flag(StringName("consumed:%s" % persist_id), true)


## The put-back ghost: a see-through copy of the item at its home spot, shown while it is carried.
func _make_ghost() -> void:
	_clear_ghost()
	if not (_home_parent is Node3D):
		return
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost_mat.no_depth_test = false
	_ghost_mat.albedo_color = Color(0.75, 0.95, 1.0, 0.2)
	_ghost = Node3D.new()
	_ghost.name = "PutBackGhost"
	_home_parent.add_child(_ghost)
	_ghost.transform = _home_transform
	var inv := global_transform.affine_inverse()
	for c: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var g := MeshInstance3D.new()
		g.mesh = mi.mesh
		g.transform = inv * mi.global_transform
		g.material_override = _ghost_mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ghost.add_child(g)
	set_process(true)


func _clear_ghost() -> void:
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
	_ghost_aimed = false


func has_ghost() -> bool:
	return _ghost != null and is_instance_valid(_ghost)


## Where the ghost is and how big, so the player can aim at it.
func ghost_bounds() -> AABB:
	var out := AABB()
	var first := true
	if not has_ghost():
		return out
	for c: Node in _ghost.get_children():
		var mi := c as MeshInstance3D
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


func set_ghost_aimed(on: bool) -> void:
	_ghost_aimed = on


func _process(delta: float) -> void:
	if not has_ghost():
		set_process(false)
		return
	_ghost_t += delta
	var a := 0.42 if _ghost_aimed else 0.16 + 0.07 * sin(_ghost_t * 3.0)
	_ghost_mat.albedo_color.a = lerpf(_ghost_mat.albedo_color.a, a, minf(delta * 10.0, 1.0))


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
