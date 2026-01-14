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
	if p != null:
		q.exclude = [p.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return null
	var col := hit["collider"] as Object
	if col == null or not col.has_meta(&"jh_targets"):
		return null
	var tag := carried_tag()
	for t: Node in col.get_meta(&"jh_targets"):
		if is_instance_valid(t) and t.is_inside_tree() and bool(t.call(&"is_targetable", tag)):
			return t
	return null


func _process(delta: float) -> void:
	var tag := carried_tag()
	if _hold_active and _hold_target != null:
		var it := _hold_target as JHInteractable
		if it.mode == JHInteractable.Mode.SCRUB:
			var gain := minf(_scrub_motion / scrub_pixels, 2.0 * delta)
			_hold_progress += gain * (1.0 / maxf(it.hold_time, 0.1)) * 1.6
			_scrub_pulse += gain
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
		if carried != null and carried.has_method(&"on_scrub_progress") and it.mode == JHInteractable.Mode.SCRUB:
			carried.call(&"on_scrub_progress", clampf(_hold_progress, 0.0, 1.0))
		if _hold_progress >= 1.0 and it.mode != JHInteractable.Mode.TIMING:
			_finish_hold()
	# Pad look also counts as scrubbing.
	var look := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	_scrub_motion += look.length() * 900.0 * delta

	var text := ""
	var progress := -1.0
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


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseMotion and _hold_active:
		_scrub_motion += (event as InputEventMouseMotion).relative.length()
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
		elif carried != null:
			var c := carried
			carried = null
			c.return_home()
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
			_hold_progress = 0.0
			_scrub_motion = 0.0
			it.start_hold_feedback()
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
	_hold_progress += 1.0 / float(maxi(it.mash_presses, 1))
	it.pulse()


func _fail_timing() -> void:
	var it := _hold_target as JHInteractable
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


func _finish_hold() -> void:
	var it := _hold_target as JHInteractable
	_hold_active = false
	_hold_target = null
	_hold_progress = 0.0
	if it != null:
		use_interactable(it)


func _cancel_hold() -> void:
	if _hold_target != null:
		(_hold_target as JHInteractable).cancel_hold()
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
