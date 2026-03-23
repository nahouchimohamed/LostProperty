class_name LPKonbiniCustomers
extends Node
## Night-shift customers at Yoake Mart. Once the shift starts, each customer in turn walks in, browses,
## and waits at the till ("custN_waiting") until Haru has scanned their things and taken payment
## ("custN_paid"), then leaves ("custN_gone"). Their lines, the scanning and the payment are data
## (story beats and interactables); this script only walks the people.

@export var customers: Array[NodePath] = []
## One node per customer; its Marker3D children are the points walked from outside to the till, in order.
## A child whose name starts with "Browse" is a stop: the customer looks the way it faces for a while.
@export var routes_in: Array[NodePath] = []
## Points from the till out of the shop and away (Marker3D children, in order).
@export var route_out: NodePath
## What a waiting customer faces (the till).
@export var face_point: NodePath
@export var start_flag: StringName = &"shift_started"
@export_range(0.0, 120.0, 0.5) var first_delay: float = 14.0
@export_range(0.0, 300.0, 0.5) var gap: float = 30.0
@export_range(0.5, 20.0, 0.5) var browse_seconds: float = 4.0
## Per customer (same order): a flag that must be set before they come in (empty = no wait), so a
## customer can come at a set time of night. Others come in the meantime.
@export var wait_flags: Array[StringName] = []

var _running: bool = false
var _gen: int = 0  # bumped on load, so walks started before it stop


func _ready() -> void:
	for p: NodePath in customers:
		(get_node(p) as Node3D).visible = false
	EventBus.flag_changed.connect(_on_flag)
	EventBus.state_loaded.connect(_on_loaded)


func _on_flag(flag: StringName, value: Variant) -> void:
	if flag == start_flag and bool(value):
		_start()


## After loading a save: anyone who had not paid yet comes in again from the start.
func _on_loaded() -> void:
	_gen += 1
	_running = false
	for i in customers.size():
		var c := get_node(customers[i]) as Node3D
		c.visible = false
		c.remove_from_group(&"door_opener")
		if not Story.has(_flag(i, "paid")):
			Story.clear_flag(_flag(i, "waiting"))
	if Story.has(start_flag):
		_start()


func _start() -> void:
	if _running:
		return
	_running = true
	_gen += 1
	_run(_gen)


func _flag(i: int, what: String) -> StringName:
	return StringName("cust%d_%s" % [i + 1, what])


func _ready_to_come(i: int) -> bool:
	if Story.has(_flag(i, "gone")) or Story.has(_flag(i, "skip")):
		return false
	var w: StringName = wait_flags[i] if i < wait_flags.size() else &""
	return w == &"" or Story.has(w)


func _run(gen: int) -> void:
	await get_tree().create_timer(first_delay).timeout
	var first := true
	while is_inside_tree() and gen == _gen:
		var left := false
		var next := -1
		for i in customers.size():
			if not Story.has(_flag(i, "gone")) and not Story.has(_flag(i, "skip")):
				left = true
				if next < 0 and _ready_to_come(i):
					next = i
		if not left:
			break
		if next < 0:
			await get_tree().create_timer(1.0).timeout
			continue
		if not first:
			await get_tree().create_timer(gap).timeout
			if gen != _gen or not is_inside_tree():
				return
		first = false
		await _visit(next, gen)
	_running = false


func _visit(i: int, gen: int) -> void:
	var c := get_node(customers[i]) as JHNpcActor
	var route := get_node(routes_in[i])
	var stops := route.get_children()
	c.global_position = (stops[0] as Node3D).global_position
	c.visible = true
	c.add_to_group(&"door_opener", true)
	var leg: Array[Vector3] = []
	for k in range(1, stops.size()):
		var m := stops[k] as Node3D
		leg.append(m.global_position)
		if String(m.name).begins_with("Browse"):
			await c.walk_path(leg)
			leg = []
			if gen != _gen:
				return
			await c.face(m.global_position - m.global_basis.z)
			await get_tree().create_timer(browse_seconds).timeout
			if gen != _gen:
				return
	if not leg.is_empty():
		await c.walk_path(leg)
	if gen != _gen:
		return
	var till := get_node_or_null(face_point) as Node3D
	if till != null:
		await c.face(till.global_position)
	c.add_to_group(&"customer_at_till")  # who Haru turns to when they talk
	Story.set_flag(_flag(i, "waiting"), true)
	while not Story.has(_flag(i, "paid")):
		await get_tree().create_timer(0.25).timeout
		if gen != _gen or not is_inside_tree():
			return
	await get_tree().create_timer(2.8).timeout  # their thank-you line plays
	c.remove_from_group(&"customer_at_till")
	if gen != _gen:
		return
	var out: Array[Vector3] = []
	for m: Node in get_node(route_out).get_children():
		out.append((m as Node3D).global_position)
	await c.walk_path(out)
	if gen != _gen:
		return
	c.visible = false
	c.remove_from_group(&"door_opener")
	Story.set_flag(_flag(i, "gone"), true)
