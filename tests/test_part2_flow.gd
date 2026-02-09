extends JHTestCase
## Part 2 plays from the front door to the end card with the real "interact" input:
## lock the door, Mrs. Sonoda appears and leaves, the clerk walks Haru to the time clock,
## Haru clocks in, the clerk hands over and leaves, the night list is played (customers, restocking,
## expired food, sweeping), the end card shows.
## Walking between places is done by moving the player (the walk itself is tested in test_stairs).

const SCENE := "res://game/levels/night_walk/night_walk.tscn"

var lvl: Node
var player: CharacterBody3D


func test_part2_plays_through() -> void:
	Story.reset()
	tree.change_scene_to_file(SCENE)
	await frames(3)
	lvl = tree.current_scene
	check(lvl != null and lvl.name == "NightWalk", "night walk level loaded")
	if lvl == null:
		return
	player = tree.get_first_node_in_group(&"player") as CharacterBody3D
	await _wait(func() -> bool: return bool(player.get(&"controls_enabled")), 8.0)
	check(bool(player.get(&"controls_enabled")), "controls on after the fade-in")

	# lock the door (hold E)
	await _aim_and_hold(lvl.get_node("Interactables/HaruDoor"), func() -> bool: return Story.has(&"door_locked"), 4.0)
	check(Story.has(&"door_locked"), "holding E on the door locked it")
	await _wait(func() -> bool: return (lvl.get_node("People/Sonoda") as Node3D).visible, 4.0)
	check((lvl.get_node("People/Sonoda") as Node3D).visible, "Mrs. Sonoda appears behind Haru")
	await _wait(func() -> bool: return Story.has(&"beat:sonoda_lines"), 10.0)
	check(Story.has(&"beat:sonoda_lines"), "she speaks")
	await _wait(func() -> bool: return Story.has(&"sonoda_gone"), 30.0)
	check(Story.has(&"sonoda_gone") and not (lvl.get_node("People/Sonoda") as Node3D).visible, "she goes back inside")
	check(bool(player.get(&"controls_enabled")), "controls back after the scare")

	# the walk: street zone (phone message), then the shop
	_put(Vector3(0.0, 0.05, 4.0))
	await _wait(func() -> bool: return Story.has(&"beat:kuroda_ring"), 5.0)
	check(Story.has(&"beat:kuroda_ring"), "the phone rings on the street")
	await frames(10)
	check(not Story.has(&"beat:kuroda_walk"), "Kuroda does not speak before Haru answers")
	var cam := tree.root.get_viewport().get_camera_3d()
	var held := cam.get_node_or_null("HeldPhone") as Node3D if cam != null else null
	check(held != null and held.visible, "Haru holds the phone up in view while it rings")
	var screen := held.find_children("*", "Label3D", false, false) if held != null else []
	check(screen.size() == 1 and (screen[0] as Label3D).text.length() > 3, "the phone screen shows the caller")
	Input.action_press(&"interact")
	await frames(2)
	Input.action_release(&"interact")
	await _wait(func() -> bool: return Story.has(&"beat:kuroda_walk"), 4.0)
	check(Story.has(&"beat:kuroda_walk"), "pressing E answers the phone and Kuroda speaks")
	if held != null and screen.size() == 1:
		check((screen[0] as Label3D).text == tr(&"phone_in_call").replace(" / ", "\n"), "the screen switches to the call")
	_put(Vector3(7.8, 0.05, -18.0))
	await physics_frames(5)
	_put(Vector3(7.8, 0.05, -24.0))
	await _wait(func() -> bool: return Story.has(&"arrived"), 4.0)
	check(Story.has(&"arrived"), "entering the shop counts as arriving")
	await _wait(func() -> bool: return Story.has(&"sasaki_at_clock"), 40.0)
	check(Story.has(&"sasaki_at_clock"), "the clerk walks to the time clock")

	# follow him to the back and clock in
	_put(Vector3(8.6, 0.05, -32.6))
	await _wait(func() -> bool: return Story.has(&"can_clock"), 8.0)
	check(Story.has(&"can_clock"), "the clerk explains the time clock")
	await _aim_and_hold(lvl.get_node("Interactables/PunchClockUse"), func() -> bool: return Story.has(&"clocked_in"), 4.0)
	check(Story.has(&"clocked_in"), "holding E on the time clock clocked Haru in")
	check(Story.has(&"task:clock"), "the clock-in task is ticked")

	# handover, he leaves, end card
	await _wait(func() -> bool: return Story.has(&"sasaki_gone"), 90.0)
	check(Story.has(&"sasaki_gone"), "the clerk hands over and leaves")
	check(not (lvl.get_node("People/Clerk") as Node3D).visible, "the clerk is gone from view")
	await _wait(func() -> bool: return Story.has(&"shift_started"), 12.0)
	check(Story.has(&"shift_started"), "the night shift starts once he has gone")
	check(not Story.has(&"part2_done"), "Part 2 does not end before the night list is done")

	await _night_shift()
	await _wait(func() -> bool: return Story.has(&"part2_done"), 15.0)
	check(Story.has(&"part2_done"), "Part 2 reaches its end card after the night list")
	tree.current_scene.queue_free()
	await frames(2)


## The four night jobs, played with the real "interact" key from where a player would stand.
func _night_shift() -> void:
	var it := player.get(&"interactor") as JHInteractor
	var root := lvl.get_node("Interactables")
	# restock: carry a box from the back to each empty shelf section and hold E on it
	var aisle_side: Array[Vector3] = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(1, 0, 0)]
	for i in 3:
		await _use(it, root.get_node("StockBox%d" % i), Vector3(3.4 + i * 0.6, 0.05, -33.0))
		check(it.carried_tag() == &"stock_box", "picked up stock box %d" % i)
		var gap := root.get_node("GapUse%d" % i) as Node3D
		await _use(it, gap, gap.global_position + aisle_side[i] * 0.95, 2.0)
		check(Story.has(StringName("gap%d_filled" % i)), "shelf gap %d restocked" % i)
		check((lvl.find_child("Gap%d" % i, true, false) as Node3D).visible, "gap %d now shows stock" % i)
	check(Story.has(&"task:n_restock"), "restock task ticked")
	# expired onigiri: a good one only shows its date; the three old ones go in the bin
	var good := root.get_node("OnigiriCheck0") as Node3D
	await _use(it, good, good.global_position + Vector3(0, 0, 0.8))
	check(it.carried_tag() == &"", "a good onigiri is only checked, not taken")
	for i in 3:
		var on := root.get_node("ExpiredOnigiri%d" % i) as Node3D
		await _use(it, on, on.global_position + Vector3(0, 0, 0.8))
		check(it.carried_tag() == &"expired_food", "took expired onigiri %d" % i)
		await _use(it, root.get_node("WasteBinUse"), Vector3(7.35, 0.05, -33.1))
		check(Story.count(&"expired_binned") == i + 1, "binned expired onigiri %d" % i)
	check(Story.has(&"task:n_expired"), "expired food task ticked")
	# sweep: take the broom, scrub each dirty patch
	await _use(it, root.get_node("Broom"), Vector3(6.75, 0.05, -33.1))
	check(it.carried_tag() == &"broom", "took the broom")
	for i in 3:
		var d := root.get_node("Dirt%d" % i) as Node3D
		await _use(it, d, d.global_position + Vector3(0.0, 0.0, -0.9), 2.2, true)
		check(Story.has(StringName("dirt%d_clean" % i)), "swept dirt patch %d" % i)
	check(Story.has(&"task:n_sweep"), "sweeping task ticked")
	# put the broom back where it was (right click)
	var cancel := InputEventAction.new()
	cancel.action = &"cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await frames(3)
	cancel.pressed = false
	Input.parse_input_event(cancel)
	await frames(2)
	check(it.carried_tag() == &"", "the broom is put back")
	# customers: each walks in and waits at the till; scan their things, then take payment
	for c in 2:
		var k := c + 1
		await _wait(func() -> bool: return Story.has(StringName("cust%d_waiting" % k)), 90.0)
		check(Story.has(StringName("cust%d_waiting" % k)), "customer %d comes to the till" % k)
		var n := 3 if k == 1 else 2
		for i in n:
			var sc := root.get_node("Scan%d_%d" % [k, i]) as Node3D
			await _use(it, sc, Vector3(3.0, 0.05, sc.global_position.z))
			check(Story.has(StringName("cust%d_item%d" % [k, i])), "scanned item %d for customer %d" % [i, k])
		await _use(it, root.get_node("TillUse"), Vector3(3.0, 0.05, -23.7), 1.2)
		check(Story.has(StringName("cust%d_paid" % k)), "customer %d paid" % k)
		await _wait(func() -> bool: return Story.has(StringName("cust%d_gone" % k)), 30.0)
		check(Story.has(StringName("cust%d_gone" % k)), "customer %d leaves" % k)
	check(Story.has(&"task:n_customers"), "customers task ticked")


## Stand at `stand`, look at `body`, check the dot is on something, then press E (or hold, or hold and scrub).
func _use(it: JHInteractor, body: Node, stand: Vector3, hold: float = 0.0, scrub: bool = false) -> void:
	var b := body as Node3D
	_put(Vector3(stand.x, 0.05, stand.z))
	await physics_frames(3)
	var head := player.get(&"head") as Node3D
	var aim := b.global_position
	if b is JHCarryable:
		aim += Vector3(0, 0.05, 0)
	var to := aim - head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await _wait(func() -> bool: return it.target != null, 1.0)
	check(it.target != null, "something to use when looking at " + String(b.name))
	var down := InputEventAction.new()
	down.action = &"interact"
	down.pressed = true
	Input.parse_input_event(down)
	await tree.process_frame
	var end := Time.get_ticks_msec() + int((hold * (2.2 if scrub else 1.0) + 0.4) * 1000.0)
	while hold > 0.0 and Time.get_ticks_msec() < end:
		if scrub:
			var mm := InputEventMouseMotion.new()
			mm.relative = Vector2(60, 25) if (Time.get_ticks_msec() / 150) % 2 == 0 else Vector2(-60, -25)
			Input.parse_input_event(mm)
		await tree.process_frame
	var up := InputEventAction.new()
	up.action = &"interact"
	up.pressed = false
	Input.parse_input_event(up)
	await frames(3)


func test_shop_door_opens_from_the_glass_edges() -> void:
	# approaches that used to bump the closed glass: from the left edge and the right edge of the door
	for x: float in [7.2, 8.4]:
		Story.reset()
		tree.change_scene_to_file(SCENE)
		await frames(3)
		lvl = tree.current_scene
		player = tree.get_first_node_in_group(&"player") as CharacterBody3D
		await _wait(func() -> bool: return bool(player.get(&"controls_enabled")), 8.0)
		_put(Vector3(x, 0.05, -18.6))
		await physics_frames(5)
		await _walk_to(Vector3(x, 0, -24.5), 7.0)
		check(player.global_position.z < -23.5, "walked in at x %.1f past the closed-looking door (z %.2f)" % [x, player.global_position.z])
		tree.current_scene.queue_free()
		await frames(2)


func test_stairs_and_route_walkable() -> void:
	Story.reset()
	tree.change_scene_to_file(SCENE)
	await frames(3)
	lvl = tree.current_scene
	player = tree.get_first_node_in_group(&"player") as CharacterBody3D
	await _wait(func() -> bool: return bool(player.get(&"controls_enabled")), 8.0)
	# walk from the front door along the corridor to the stairs (no teleporting), then down them
	await _walk_to(Vector3(-7.45, 0, 24.3), 12.0)
	check(player.global_position.x < -7.0, "walked along the corridor to the stairs (x %.2f)" % player.global_position.x)
	var y0 := player.global_position.y
	await _walk_to(Vector3(-7.45, 0, 29.6), 8.0)
	check(y0 > 3.0 and player.global_position.y < 0.6, "walked down the stairs (from %.2f to %.2f)" % [y0, player.global_position.y])
	# and back up
	await _walk_to(Vector3(-7.45, 0, 25.3), 8.0)
	check(player.global_position.y > 3.0, "walked back up the stairs (now %.2f)" % player.global_position.y)
	# the shop door opens for the player and the doorway can be walked through
	_put(Vector3(7.8, 0.05, -20.8))
	await physics_frames(5)
	await _walk_to(Vector3(7.8, 0, -24.5), 6.0)
	check(player.global_position.z < -23.5, "walked in through the automatic door (z %.2f)" % player.global_position.z)
	# and through the staff doorway into the back corridor
	_put(Vector3(8.7, 0.05, -30.9))
	await physics_frames(5)
	await _walk_to(Vector3(8.7, 0, -33.0), 5.0)
	check(player.global_position.z < -32.2, "walked through the staff doorway (z %.2f)" % player.global_position.z)
	tree.current_scene.queue_free()
	await frames(2)


# --- helpers -----------------------------------------------------------------

func _put(p: Vector3) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO


## Face the target and press move_forward until close or out of time.
func _walk_to(goal: Vector3, seconds: float) -> void:
	var press := InputEventAction.new()
	press.action = &"move_forward"
	press.pressed = true
	press.strength = 1.0
	Input.parse_input_event(press)
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		var d := goal - player.global_position
		d.y = 0.0
		if d.length() < 0.35:
			break
		player.rotation.y = atan2(-d.x, -d.z)
		await tree.physics_frame
	var rel := InputEventAction.new()
	rel.action = &"move_forward"
	rel.pressed = false
	Input.parse_input_event(rel)
	await physics_frames(3)


func _aim_and_hold(target: Node, done: Callable, seconds: float) -> void:
	var t := target as Node3D
	var head := player.get(&"head") as Node3D
	var to := t.global_position - head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await physics_frames(4)
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(done, seconds)
	var up := InputEventAction.new()
	up.action = &"interact"
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)


func _wait(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())
