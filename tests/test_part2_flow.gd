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
	# play every job in the pool (a real night draws three of them when Haru locks the door)
	for j: String in ["n_restock", "n_expired", "n_sweep", "n_glass", "n_spill", "n_baskets"]:
		Story.set_flag(StringName("job:" + j), true)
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
	_put(Vector3(-1.7, 0.05, 14.5))  # the first stretch of the back alley
	await _wait(func() -> bool: return Story.has(&"beat:kuroda_ring"), 5.0)
	check(Story.has(&"beat:kuroda_ring"), "the phone rings on the street")
	await frames(10)
	check(not Story.has(&"beat:kuroda_walk"), "Kuroda does not speak before Haru answers")
	var cam := tree.root.get_viewport().get_camera_3d()
	var held := cam.get_node_or_null("HeldPhone") as Node3D if cam != null else null
	check(held != null and held.visible, "Haru holds the phone up in view while it rings")
	var screen := held.get_node_or_null("Screen") as LPPhoneCallScreen if held != null else null
	check(screen != null and screen.status_text() == tr(&"phone_ui_incoming"), "the phone screen shows the incoming call")
	Input.action_press(&"interact")
	await frames(2)
	Input.action_release(&"interact")
	await _wait(func() -> bool: return Story.has(&"beat:kuroda_walk"), 4.0)
	check(Story.has(&"beat:kuroda_walk"), "pressing E answers the phone and Kuroda speaks")
	if screen != null:
		check(screen.status_text().begins_with(tr(&"phone_ui_in_call")), "the screen switches to the call timer")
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
	# the time clock is inside the staff room, through its door
	_put(Vector3(10.2, 0.05, -35.4))
	await physics_frames(4)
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
	await _wait(func() -> bool: return Story.has(&"part2_tasks_done"), 15.0)
	check(Story.has(&"part2_tasks_done"), "the night list is done")
	# the rest of night 1 on a fast clock: Mr. Kuroda calls the shop at one with the rules, then six o'clock
	lvl.get_node("ShiftClock").set(&"minutes_per_second", 25.0)
	await _wait(func() -> bool: return Story.has(&"beat:n1_call"), 30.0)
	check(Story.has(&"beat:n1_call"), "the shop phone rings at one")
	lvl.get_node("ShiftClock").set(&"minutes_per_second", 0.55)
	await frames(5)
	Input.action_press(&"interact")
	await frames(2)
	Input.action_release(&"interact")
	await _wait(func() -> bool: return Story.has(&"beat:n1_rules"), 5.0)
	check(Story.has(&"beat:n1_rules"), "Haru answers and hears the two rules")
	check(Story.count(&"run_calls_answered") >= 1, "answered calls are counted for the whole run")
	lvl.get_node("ShiftClock").set(&"minutes_per_second", 25.0)
	await _wait(func() -> bool: return Story.has(&"shift_over"), 90.0)
	check(Story.has(&"shift_over"), "the shift clock reaches six")
	check(not Story.has(&"part2_done"), "no end card: the night goes on to clocking out")
	_put(Vector3(10.2, 0.05, -35.4))
	await physics_frames(4)
	await _aim_and_hold(lvl.get_node("Interactables/PunchClockUse"), func() -> bool: return Story.has(&"clocked_out"), 4.0)
	check(Story.has(&"clocked_out"), "Haru clocks out at the time clock")
	await _wait(func() -> bool: return tree.current_scene != null and tree.current_scene.name == "Apartment", 25.0)
	check(tree.current_scene != null and tree.current_scene.name == "Apartment", "a day card, then home for night 2")
	check_eq(Story.count(&"run_night"), 2, "it is night 2")
	if tree.current_scene != null:
		tree.current_scene.queue_free()
	await frames(2)


## The four night jobs, played with the real "interact" key from where a player would stand.
func _night_shift() -> void:
	var it := player.get(&"interactor") as JHInteractor
	var root := lvl.get_node("Interactables")
	# the staff-room door: E closes it (it swings shut and blocks the way), E opens it again
	var door := lvl.find_child("StaffDoor", true, false) as JHSwingDoor
	var du := lvl.find_child("DoorUse", true, false) as Node3D
	check(door.is_open, "the staff-room door starts open")
	await _use(it, du, du.global_position + Vector3(0.8, 0.0, 0.0))
	await _wait(func() -> bool: return not door.is_open, 2.0)
	check(not door.is_open and not Story.has(&"staff_door_open"), "the staff-room door closes")
	await tree.create_timer(1.0).timeout
	await _use(it, du, du.global_position + Vector3(0.0, 0.0, 0.8))
	await _wait(func() -> bool: return door.is_open, 2.0)
	check(door.is_open, "and opens again")
	await tree.create_timer(1.0).timeout
	# the radio on the back counter: E turns it on (music plays), E again turns it off
	var radio := lvl.find_child("Radio", true, false) as JHRadio
	var ru := lvl.find_child("RadioUse", true, false) as Node3D
	await _use(it, ru, Vector3(ru.global_position.x + 0.85, 0.05, ru.global_position.z))
	check(Story.has(&"radio_on") and radio.is_on, "the radio switches on")
	await _wait(func() -> bool: return radio.now_playing() != null, 3.0)
	check(radio.now_playing() != null, "the radio plays music")
	await _use(it, ru, Vector3(ru.global_position.x + 0.85, 0.05, ru.global_position.z))
	check(not Story.has(&"radio_on") and not radio.is_on, "and switches off again")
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
		await _use(it, d, d.global_position + Vector3(0.0, 0.0, -0.9), 4.0, true)
		check(Story.has(StringName("dirt%d_clean" % i)), "swept dirt patch %d" % i)
	check(Story.has(&"task:n_sweep"), "sweeping task ticked")
	# put the broom back where it was: right click away from its spot does nothing...
	var cancel := InputEventAction.new()
	cancel.action = &"cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await frames(3)
	cancel.pressed = false
	Input.parse_input_event(cancel)
	await frames(2)
	check(it.carried_tag() == &"broom", "right click while not looking at the broom's spot keeps it in hand")
	# ...but looking at its glowing spot and right clicking puts it back
	_put(Vector3(6.75, 0.05, -32.6))
	await physics_frames(3)
	var gb: AABB = (it.carried as JHCarryable).ghost_bounds()
	var head2 := player.get(&"head") as Node3D
	var to2 := gb.get_center() - head2.global_position
	player.rotation.y = atan2(-to2.x, -to2.z)
	head2.rotation.x = atan2(to2.y, Vector2(to2.x, to2.z).length())
	await physics_frames(3)
	check(it.aiming_home(), "looking at the broom's glowing spot")
	cancel = InputEventAction.new()
	cancel.action = &"cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await frames(3)
	cancel.pressed = false
	Input.parse_input_event(cancel)
	await frames(2)
	check(it.carried_tag() == &"", "the broom is put back")
	# window smudges: take the glass cleaner, spray and wipe each one (bit by bit)
	await _use(it, root.get_node("GlassCleaner"), Vector3(6.2, 0.05, -33.1))
	check(it.carried_tag() == &"cleaner", "took the glass cleaner")
	for i in 3:
		var sm := root.get_node("SmudgeUse%d" % i) as Node3D
		await _use(it, sm, Vector3(sm.global_position.x, 0.05, sm.global_position.z - 0.9), 5.0, true)
		check(Story.has(StringName("smudge%d_clean" % i)), "wiped window smudge %d" % i)
	check(Story.has(&"task:n_glass"), "window task ticked")
	await _put_back_held(it)
	check(it.carried_tag() == &"", "the glass cleaner is put back")
	# the spill: wet-floor sign out first, then wipe it up
	await _use(it, root.get_node("WetFloorSign"), Vector3(5.5, 0.05, -33.0))
	check(it.carried_tag() == &"wet_sign", "took the wet-floor sign")
	await _use(it, root.get_node("SpillSignUse"), Vector3(10.6, 0.05, -25.4))
	check(Story.has(&"spill_sign_out") and it.carried_tag() == &"", "the sign is out by the spill")
	await _use(it, root.get_node("Mop"), Vector3(8.3, 0.05, -33.0))
	check(it.carried_tag() == &"mop", "took the mop")
	await _use(it, root.get_node("SpillUse"), Vector3(10.6, 0.05, -26.2), 6.0, true)
	check(Story.has(&"spill_clean"), "the spill is wiped up")
	check(Story.has(&"task:n_spill"), "spill task ticked")
	await _put_back_held(it)
	check(it.carried_tag() == &"", "the mop is put back")
	# baskets left in the aisles go back on the stack by the door
	for i in 3:
		var bk := root.get_node("StrayBasket%d" % i) as Node3D
		await _use(it, bk, bk.global_position + Vector3(0, 0, 0.8))
		check(it.carried_tag() == &"basket", "picked up stray basket %d" % i)
		await _use(it, root.get_node("BasketStackUse"), Vector3(9.08, 0.05, -24.2))
		check(Story.count(&"baskets_returned") == i + 1, "stacked basket %d" % i)
	check(Story.has(&"task:n_baskets"), "basket task ticked")
	# customers: each walks in and waits at the till; scan their things, then take payment
	for c in 2:
		var k := c + 1
		await _wait(func() -> bool: return Story.has(StringName("cust%d_waiting" % k)), 90.0)
		check(Story.has(StringName("cust%d_waiting" % k)), "customer %d comes to the till" % k)
		# Haru serves them at the till: a short conversation plays like a cutscene. The customer waits
		# for each answer (no timer); the player is held still until it is over.
		var hud := tree.get_first_node_in_group(&"jh_hud") as JHHud
		check(not Story.has(StringName("cust%d_talk" % k)), "customer %d waits to be served" % k)
		await _use(it, root.get_node("TillUse"), Vector3(3.0, 0.05, -23.7))
		check(Story.has(StringName("cust%d_talk" % k)), "served customer %d" % k)
		await _wait(func() -> bool: return hud.is_choosing(), 12.0)
		check(hud.is_choosing() and hud.in_conversation(), "customer %d asks something and waits for the answer" % k)
		check(not bool(player.get(&"controls_enabled")), "the player stands still during the conversation")
		await frames(90)
		check(hud.is_choosing(), "the question stays up until it is answered")
		hud.choose(1)
		await _wait(func() -> bool: return hud.is_choosing(), 15.0)
		check(hud.is_choosing(), "a follow-up question for customer %d" % k)
		hud.choose(k - 1)
		await _wait(func() -> bool: return Story.has(StringName("cust%d_talked" % k)), 20.0)
		check(Story.has(StringName("cust%d_talked" % k)) and not hud.in_conversation(), "the conversation with customer %d ends" % k)
		await frames(2)
		check(bool(player.get(&"controls_enabled")), "the player can move again")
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


## Look at the held item's glowing home spot and right click to put it back.
func _put_back_held(it: JHInteractor) -> void:
	var gb: AABB = (it.carried as JHCarryable).ghost_bounds()
	var c := gb.get_center()
	_put(Vector3(c.x, 0.05, c.z + 0.8))
	await physics_frames(3)
	var head := player.get(&"head") as Node3D
	var to := c - head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await physics_frames(3)
	var ev := InputEventAction.new()
	ev.action = &"cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(3)
	ev = InputEventAction.new()
	ev.action = &"cancel"
	ev.pressed = false
	Input.parse_input_event(ev)
	await frames(2)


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
	# along the corridor, through the office door and up to the time clock, all on foot
	await _walk_to(Vector3(9.78, 0, -33.4), 4.0)
	await _walk_to(Vector3(9.78, 0, -35.2), 4.0)
	check(player.global_position.z < -34.6, "walked through the office door into the office (z %.2f)" % player.global_position.z)
	await _walk_to(Vector3(10.6, 0, -35.6), 4.0)
	check(player.global_position.distance_to(Vector3(10.6, player.global_position.y, -35.6)) < 0.5, "walked up to the time clock (at %s)" % player.global_position)
	await _walk_to(Vector3(9.78, 0, -35.2), 4.0)
	await _walk_to(Vector3(9.78, 0, -33.2), 4.0)
	check(player.global_position.z > -33.6, "walked back out of the office (z %.2f)" % player.global_position.z)
	tree.current_scene.queue_free()
	await frames(2)


func test_people_murmur_when_they_talk() -> void:
	Story.reset()
	tree.change_scene_to_file(SCENE)
	await frames(3)
	lvl = tree.current_scene
	var talk := lvl.get_node_or_null("TalkSounds") as JHTalkSounds
	check(talk != null, "the level has the murmur voices")
	if talk == null:
		return
	for sp: StringName in [&"speaker_sasaki", &"speaker_customer_m", &"speaker_customer_f", &"speaker_kuroda", &"speaker_sonoda"]:
		var v := talk.voice_for(sp)
		check(v != null and v.clips.size() >= 8, "%s has their own murmur voice" % sp)
	check(talk.voice_for(&"speaker_customer_m") != talk.voice_for(&"speaker_customer_f"), "the two customers sound different")
	var line := JHDialogueLine.new()
	line.speaker_key = &"speaker_sasaki"
	line.text_key = &"cust1_hello"
	line.style = JHDialogueLine.Style.SPEECH
	EventBus.line_started.emit(line, 2.0)
	await frames(3)
	check(talk.is_talking(), "Sasaki murmurs while his line is up")
	await _wait(func() -> bool: return not talk.is_talking(), 4.0)
	check(not talk.is_talking(), "and stops after it")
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
