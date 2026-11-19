class_name JHInteractor
extends Node3D
## Player component: finds what the camera looks at, shows the prompt, handles tap / hold /
## scrub / timing / mash input and carrying items. Put it under the Camera3D. Children: a HoldPoint Node3D
## is created automatically for carried items.

signal target_changed(target: Node)

@export var reach: float = 1.7
@export_flags_3d_physics var collision_mask: int = 1
## How much mouse movement (pixels) fills a SCRUB interaction per second of holding.
@export var scrub_pixels: float = 2600.0

var target: Node = null
var carried: JHCarryable = null
var enabled: bool = true

var _hold_target: Node = null
var _hold_progress: float = 0.0
var _hold_active: bool = false
var _scrub_motion: float = 0.0
var _hold_point: Node3D
var _last_prompt: String = "~"
var _last_progress: float = -2.0
var _scrub_pulse: float = 0.0
var _tool: Node3D
var _tool_base: Vector3
var _act_time: float = 0.0
var _wiggle: float = 0.0
var _carry_rest: Transform3D
var _carry_moved: bool = false
## Where the working tool is on the spot (WIPE / SWEEP), moved by the mouse.
var _brush: Vector2 = Vector2.ZERO
var _work_node: Node3D
var _work_scale: Vector3 = Vector3.ONE
var _work_snap: bool = false


func _ready() -> void:
	_hold_point = Node3D.new()
	_hold_point.name = "HoldPoint"
	add_child(_hold_point)


func carried_tag() -> StringName:
	return carried.item_tag if carried != null else &""


## True while the player holds the button on a SCRUB object: mouse movement scrubs instead of
## turning the camera (the player script checks this).
func is_scrubbing() -> bool:
	return _hold_active and _hold_target != null and (_hold_target as JHInteractable).mode == JHInteractable.Mode.SCRUB


func _physics_process(_delta: float) -> void:
	var new_target: Node = null
	if enabled:
		new_target = _find_target()
		# Keep a running hold even if the view drifts a little, as long as it stays close by.
		if _hold_active and _hold_target != null and new_target != _hold_target and _still_near(_hold_target):
			new_target = _hold_target
	if new_target != target:
		if _hold_active and new_target != _hold_target:
			_cancel_hold()
		target = new_target
		target_changed.emit(target)


func _still_near(t: Node) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not (t is JHInteractable):
		return false
	var p := (t as JHInteractable).world_position()
	var to := p - cam.global_position
	if to.length() > reach + 0.6:
		return false
	return (-cam.global_transform.basis.z).angle_to(to.normalized()) < deg_to_rad(35.0)


## True when the view points at the glowing spot the carried item came from (within reach).
func aiming_home() -> bool:
	if carried == null or not carried.has_method(&"has_ghost") or not carried.has_ghost():
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var b: AABB = carried.ghost_bounds()
	var to := b.get_center() - cam.global_position
	var fwd := -cam.global_transform.basis.z
	var along := to.dot(fwd)
	if along <= 0.0 or to.length() > reach + 0.9:
		return false
	var r := maxf(b.size.length() * 0.5, 0.12) + 0.05
	return (to - fwd * along).length() < r


func _find_target() -> Node:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * reach
	var q := PhysicsRayQueryParameters3D.create(from, to, collision_mask)
	q.collide_with_areas = true
	var p := owner as CollisionObject3D
	if p == null:
		p = get_tree().get_first_node_in_group(&"player") as CollisionObject3D
	var ex: Array[RID] = []
	if p != null:
		ex.append(p.get_rid())
	var tag := carried_tag()
	# A use box that has nothing to offer right now (locked by the story) and is not itself a wall lets the
	# look pass on to whatever is behind it, so two uses in the same spot (a note by a door, a bench that is
	# also where something is put back later) never hide each other.
	for _i in 4:
		q.exclude = ex
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return null
		var col := hit["collider"] as CollisionObject3D
		if col == null or not col.has_meta(&"jh_targets"):
			return null
		for t: Node in col.get_meta(&"jh_targets"):
			if is_instance_valid(t) and t.is_inside_tree() and bool(t.call(&"is_targetable", tag)):
				return t
		if col.collision_layer & 1:
			return null
		ex.append(col.get_rid())
	return null


func _process(delta: float) -> void:
	var tag := carried_tag()
	if _hold_active and _hold_target != null:
		var it := _hold_target as JHInteractable
		if it.mode == JHInteractable.Mode.SCRUB:
			var gain := minf(_scrub_motion / scrub_pixels, 2.0 * delta)
			_hold_progress += gain * (1.0 / maxf(it.hold_time, 0.1)) * 1.6
			_scrub_pulse += gain
			_wiggle = minf(_wiggle + gain * 6.0, 1.0)
			if _scrub_pulse > 0.35:
				_scrub_pulse = 0.0
				it.pulse()
			_scrub_motion = 0.0
		elif it.mode == JHInteractable.Mode.MASH:
			_hold_progress -= it.mash_decay * delta
			if _hold_progress <= 0.0:
				_cancel_hold()
				return
		else:
			_hold_progress += delta / maxf(it.hold_time, 0.1)
			if it.mode == JHInteractable.Mode.TIMING and _hold_progress > 1.0:
				_fail_timing()
				return
		it.hold_progress.emit(clampf(_hold_progress, 0.0, 1.0))
		_update_action_visuals(it, delta)
		if carried != null and carried.has_method(&"on_scrub_progress") and it.mode == JHInteractable.Mode.SCRUB:
			carried.call(&"on_scrub_progress", clampf(_hold_progress, 0.0, 1.0))
		if _hold_progress >= 1.0 and it.mode != JHInteractable.Mode.TIMING:
			_finish_hold()
	# Pad look also counts as scrubbing.
	var look := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	_scrub_motion += look.length() * 900.0 * delta
	if _work_node != null and _hold_active:
		_move_brush(look * delta * 0.9)

	var text := ""
	var progress := -1.0
	var home := carried != null and enabled and target == null and aiming_home()
	if carried != null and carried.has_method(&"set_ghost_aimed"):
		carried.set_ghost_aimed(home)
	if home:
		text = tr(&"prompt_put_back")
	if target != null and enabled:
		text = String(target.call(&"prompt_text"))
		if target is JHInteractable:
			var it := target as JHInteractable
			if not it.is_available(tag):
				text = ""  # visible but not usable; show nothing until pressed
				if not it.hide_when_unavailable:
					text = String(it.prompt_text())
			elif it.mode != JHInteractable.Mode.TAP:
				progress = _hold_progress if _hold_target == target else 0.0
	if text != _last_prompt or not is_equal_approx(progress, _last_progress):
		_last_prompt = text
		_last_progress = progress
		EventBus.prompt_changed.emit(text, progress)


## True while a hold-to-use interaction is in progress.
func is_holding() -> bool:
	return _hold_active


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseMotion and _hold_active:
		var rel := (event as InputEventMouseMotion).relative
		_scrub_motion += rel.length()
		if _work_node != null:
			_move_brush(rel * 0.0011)
	if event.is_action_pressed(&"interact"):
		if _hold_active and _hold_mode() == JHInteractable.Mode.MASH:
			_mash()
		elif _hold_active and bool(Settings.get_value(&"hold_toggle")):
			_release()
		else:
			_press()
		get_viewport().set_input_as_handled()
	elif event.is_action_released(&"interact"):
		if _hold_active and not bool(Settings.get_value(&"hold_toggle")):
			_release()
	elif event.is_action_pressed(&"cancel"):
		if _hold_active:
			_cancel_hold()
		elif carried != null and aiming_home():
			var c := carried
			carried = null
			c.return_home()
		elif carried != null:
			EventBus.thought_requested.emit(&"thought_put_back_where", 2.5)
		get_viewport().set_input_as_handled()


func _press() -> void:
	if target == null:
		return
	var tag := carried_tag()
	if target is JHInteractable:
		var it := target as JHInteractable
		if not it.is_available(tag):
			if it.unavailable_thought_key != &"":
				EventBus.thought_requested.emit(it.unavailable_thought_key, 3.0)
			return
		if it.mode == JHInteractable.Mode.TAP:
			use_interactable(it)
		else:
			_hold_target = it
			_hold_active = true
			_hold_progress = it.kept_progress if it.keep_progress else 0.0
			_scrub_motion = 0.0
			it.start_hold_feedback()
			_begin_action_visuals(it)
			if it.mode == JHInteractable.Mode.MASH:
				_mash()
	elif target is JHCarryable:
		pick_up(target as JHCarryable)
	elif target is JHPlaceSpot:
		place_on(target as JHPlaceSpot)


func _hold_mode() -> int:
	return (_hold_target as JHInteractable).mode if _hold_target != null else -1


## Letting go of the button: TIMING is judged here, MASH ignores it, the rest cancel.
func _release() -> void:
	match _hold_mode():
		JHInteractable.Mode.MASH:
			return
		JHInteractable.Mode.TIMING:
			var it := _hold_target as JHInteractable
			if _hold_progress >= it.zone_start and _hold_progress <= it.zone_end:
				_finish_hold()
			elif _hold_progress >= 0.15:
				_fail_timing()
			else:
				_cancel_hold()
		_:
			_cancel_hold()


func _mash() -> void:
	var it := _hold_target as JHInteractable
	_wiggle = 1.0
	_hold_progress += 1.0 / float(maxi(it.mash_presses, 1))
	it.pulse()


func _fail_timing() -> void:
	var it := _hold_target as JHInteractable
	_end_action_visuals()
	_hold_active = false
	_hold_target = null
	_hold_progress = 0.0
	if carried != null and carried.has_method(&"on_scrub_cancel"):
		carried.call(&"on_scrub_cancel")
	it.fail()


## For the HUD: what mini-game is running, how far along it is, and its target zone.
func minigame_state() -> Dictionary:
	if not _hold_active or _hold_target == null:
		return {}
	var it := _hold_target as JHInteractable
	return {"mode": it.mode, "progress": clampf(_hold_progress, 0.0, 1.2), "zone": Vector2(it.zone_start, it.zone_end)}


## Tests: the same as letting go of the button.
func release_interact() -> void:
	if _hold_active:
		_release()


# --- what the action looks like: tool in hand, item brought close, pouring tilt ----

func _begin_action_visuals(it: JHInteractable) -> void:
	_end_action_visuals()
	_act_time = 0.0
	_wiggle = 0.0
	if it.hand_tool != null:
		_tool = it.hand_tool.instantiate() as Node3D
		_tool.position = it.hand_tool_offset
		_tool.rotation_degrees = it.hand_tool_rotation_deg
		_tool_base = it.hand_tool_offset
		add_child(_tool)
	if carried != null and (it.focus_carried or not is_zero_approx(it.pour_tilt_deg)):
		_carry_rest = carried.transform
		_carry_moved = true
	_work_node = null
	_brush = Vector2.ZERO
	if it.work_motion != JHInteractable.WorkMotion.NONE and it.get_parent() is Node3D:
		if _tool != null:
			_work_node = _tool
		elif carried != null:
			_carry_rest = carried.transform
			_carry_moved = true
			_work_node = carried
		if _work_node != null:
			_work_scale = _work_node.global_basis.get_scale()
			_work_snap = false


func _update_action_visuals(it: JHInteractable, delta: float) -> void:
	_act_time += delta
	_wiggle = maxf(_wiggle - delta * 2.5, 0.0)
	if _work_node != null:
		_work_pose(it, delta)
		return
	if _tool != null:
		var w := 0.25 + _wiggle
		_tool.position = _tool_base + Vector3(sin(_act_time * 17.0) * 0.035, cos(_act_time * 9.0) * 0.012, 0.0) * w
	if _carry_moved and carried != null:
		var t := _carry_rest
		if it.focus_carried:
			var kf := clampf(_act_time * 4.0, 0.0, 1.0)
			t.origin = t.origin.lerp(it.focus_position, kf)
			if it.focus_rotation_deg != Vector3.ZERO:
				var goal := Basis.from_euler(it.focus_rotation_deg * (PI / 180.0)) * Basis.from_scale(_carry_rest.basis.get_scale())
				t.basis = _carry_rest.basis.slerp(goal, kf) if _carry_rest.basis.get_scale().is_equal_approx(Vector3.ONE) else goal
		if not is_zero_approx(it.pour_tilt_deg):
			_pour_pose(it, clampf(_act_time * 2.0, 0.0, 1.0))
			return
		carried.transform = t


## Move the carried item over the thing it pours into and tip it so its spout points down.
## The spout is the item's "PourStream" child (a JHWaterStream); without one the item's middle is used.
func _pour_pose(it: JHInteractable, k: float) -> void:
	var rest_g := (carried.get_parent() as Node3D).global_transform * _carry_rest
	var stream := carried.get_node_or_null(^"PourStream") as Node3D
	var spout := stream.position if stream != null else Vector3.ZERO
	var flat := Vector3(spout.x, 0.0, spout.z)
	var axis := Vector3.UP.cross(flat.normalized()) if flat.length() > 0.001 else Vector3.RIGHT
	var basis_g := rest_g.basis * Basis(axis, deg_to_rad(absf(it.pour_tilt_deg)) * k)
	var body := it.get_parent() as Node3D
	var drop := (stream as JHWaterStream).length * 0.85 if stream is JHWaterStream else 0.16
	var goal_spout := body.global_position + Vector3.UP * (drop + 0.03)
	var goal_origin := goal_spout - basis_g * spout
	carried.global_transform = Transform3D(basis_g, rest_g.origin.lerp(goal_origin, k))
	carried.set_pouring(k > 0.75)


func _move_brush(d: Vector2) -> void:
	var it := _hold_target as JHInteractable
	if it == null:
		return
	_brush = (_brush + d).clamp(-it.work_area, it.work_area)


## Put the working tool on the spot: the cloth flat on the glass, rubbing round where the mouse
## takes it; the broom's head on the floor with its handle up to the player's hand.
func _work_pose(it: JHInteractable, delta: float) -> void:
	var body := it.get_parent() as Node3D
	var eye := global_position
	var p := body.global_position
	var act := 0.3 + _wiggle
	var tip: Vector3
	var away: Vector3
	var across: Vector3
	if it.work_motion == JHInteractable.WorkMotion.WIPE:
		var n := eye - p
		n.y = 0.0
		n = n.normalized() if n.length() > 0.01 else Vector3.BACK
		across = Vector3.UP.cross(n).normalized()
		# the real surface (the glass) just behind the spot
		var surf := p
		var q := PhysicsRayQueryParameters3D.create(eye, p - n * 0.6, 1)
		if body is CollisionObject3D:
			q.exclude = [(body as CollisionObject3D).get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and (hit["position"] as Vector3).distance_to(p) < 0.6:
			surf = hit["position"]
		var swirl := Vector2(cos(_act_time * 9.0), sin(_act_time * 9.0)) * 0.04 * act
		var off := _brush + swirl
		tip = Vector3(surf.x, p.y, surf.z) + n * 0.012 + across * off.x - Vector3.UP * off.y
		away = n
	else:
		var fwd := p - eye
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
		across = fwd.cross(Vector3.UP).normalized()
		var floor_y := p.y
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN * 1.0, 1)
		if body is CollisionObject3D:
			q.exclude = [(body as CollisionObject3D).get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			floor_y = (hit["position"] as Vector3).y
		var stroke := sin(_act_time * 7.0) * 0.07 * act
		tip = Vector3(p.x, floor_y + 0.005, p.z) + across * (_brush.x + stroke) - fwd * _brush.y
		var hand := eye + global_basis * Vector3(0.14, -0.55, -0.2)
		away = (hand - tip).normalized()
	var wx := (across - away * across.dot(away)).normalized()
	var md := it.work_tool_axis.normalized()
	var mx := Vector3.RIGHT if absf(md.x) < 0.9 else Vector3.FORWARD
	mx = (mx - md * mx.dot(md)).normalized()
	var b := Basis(wx, away, wx.cross(away)) * Basis(mx, md, mx.cross(md)).inverse()
	b = b * Basis.from_scale(_work_scale)
	var goal := Transform3D(b, tip - b * it.work_tool_tip)
	if not _work_snap:
		_work_snap = true
		_work_node.global_transform = _work_node.global_transform.interpolate_with(goal, 0.35)
	else:
		_work_node.global_transform = _work_node.global_transform.interpolate_with(goal, minf(1.0, delta * 16.0))


func _end_action_visuals() -> void:
	_work_node = null
	if _tool != null:
		_tool.queue_free()
		_tool = null
	if _carry_moved and carried != null:
		carried.transform = _carry_rest
		carried.set_pouring(false)
	_carry_moved = false


func _finish_hold() -> void:
	_end_action_visuals()
	var it := _hold_target as JHInteractable
	_hold_active = false
	_hold_target = null
	_hold_progress = 0.0
	if it != null:
		use_interactable(it)


func _cancel_hold() -> void:
	_end_action_visuals()
	if _hold_target != null:
		var ht := _hold_target as JHInteractable
		if ht.keep_progress:
			ht.kept_progress = clampf(_hold_progress, 0.0, 0.99)
		ht.cancel_hold()
	if carried != null and carried.has_method(&"on_scrub_cancel"):
		carried.call(&"on_scrub_cancel")
	_hold_active = false
	_hold_target = null
	_hold_progress = 0.0


# --- actions (also used directly by automated tests) ------------------------

func use_interactable(it: JHInteractable) -> void:
	var c := carried
	if it.consume_item and c != null:
		carried = null
		c.consume()
	if c != null and it.mode == JHInteractable.Mode.SCRUB and c.has_method(&"on_scrubbed"):
		c.call(&"on_scrubbed")
	it.perform(owner if owner != null else self)


func pick_up(item: JHCarryable) -> void:
	if carried != null:
		return
	carried = item
	item.pick_up(_hold_point)


func place_on(spot: JHPlaceSpot) -> void:
	if carried == null or not spot.accepts(carried.item_tag):
		return
	var c := carried
	carried = null
	spot.place(c)


func drop_carried_home() -> void:
	if carried != null:
		var c := carried
		carried = null
		c.return_home()
