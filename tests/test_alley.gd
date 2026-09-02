extends "res://tests/night_test_base.gd"
## The back alley on the walk to work and the camcorder: the way through is clear, night 4's camcorder
## is picked up with the real key and sees what the eye cannot, night 5's blackout and the Custodian, and
## the camcorder batteries in the maze.


func _start_walk(n: int, camcorder: bool = false) -> bool:
	Story.new_game()
	Story.set_flag(&"run_night", n)
	if camcorder:
		Story.set_flag(&"run_camcorder", true)
	tree.change_scene_to_file(SCENE)
	await frames(3)
	lvl = tree.current_scene
	if lvl == null or lvl.name != "NightWalk":
		check(false, "night %d: the walk level loads" % n)
		return false
	player = tree.get_first_node_in_group(&"player") as CharacterBody3D
	await wait(func() -> bool: return bool(player.get(&"controls_enabled")), 8.0)
	return true


func _cam() -> JHCamcorder:
	return player.get_node("Camcorder") as JHCamcorder


func _events() -> LPAlleyEvents:
	return lvl.get_node("AlleyEvents") as LPAlleyEvents


func test_alley_way_through_is_clear() -> void:
	if not await _start_walk(1):
		return
	# Haru's body (a capsule like the player's) fits all the way from the yard to the road
	var space := (player as Node3D).get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.24
	shape.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var path: Array[Vector3] = [Vector3(-1.7, 0, 21.5), Vector3(-1.7, 0, 4.5), Vector3(1.4, 0, 4.5), Vector3(1.4, 0, -12.4)]
	var blocked := ""
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var steps := int(a.distance_to(b) / 0.4) + 1
		for k in steps + 1:
			var p := a.lerp(b, float(k) / float(steps))
			q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.95, 0))
			var hits := space.intersect_shape(q, 4)
			if not hits.is_empty() and blocked == "":
				blocked = "%s at %s" % [(hits[0]["collider"] as Node).name, p.snappedf(0.1)]
	check(blocked == "", "the alley is clear from the yard to the road (blocked: %s)" % blocked)
	# the walls are solid: no way out of the alley sideways
	q.transform = Transform3D(Basis.IDENTITY, Vector3(-3.05, 0.95, 10.0))
	check(not space.intersect_shape(q, 1).is_empty(), "the alley walls are solid")
	# the old street's lamp posts and rails are gone from inside it
	check(not (_cam().is_raised()), "the camcorder starts lowered")
	check(not _cam().can_raise(), "no camcorder before night 4")


func test_night_1_can_drops() -> void:
	if not await _start_walk(1):
		return
	Story.set_flag(&"sonoda_gone", true)
	var g := lvl.find_child("VendingGlow", true, false) as Light3D
	put(g.global_position + Vector3(0, -1.2, 1.2))
	EventBus.event.emit(&"zone_enter:vending", {})
	var dropped := [false]
	EventBus.event.connect(func(id: StringName, _d: Dictionary) -> void:
		if id == &"alley_can_dropped":
			dropped[0] = true)
	await wait(func() -> bool: return dropped[0], 4.0)
	check(dropped[0], "a can drops out of the vending machine as Haru passes")
	await wait(func() -> bool: return Story.has(&"beat:vending"), 4.0)
	check(Story.has(&"beat:vending"), "Haru's line about it follows the drop")
	check(bool(player.get(&"controls_enabled")), "Haru can move again after looking at it")


func test_night_4_camcorder() -> void:
	if not await _start_walk(4):
		return
	var item := lvl.get_node("Alley/Props/CamcorderItem") as Node3D
	check(item.visible, "night 4: the camcorder is on its crate")
	await use(interactor(), item.get_node("Take"), Vector3(-0.9, 0.05, 4.7))
	await wait(func() -> bool: return Story.has(&"run_camcorder"), 2.0)
	check(Story.has(&"run_camcorder"), "taking it keeps it for the rest of the game")
	check(not item.visible, "it is gone from the crate")
	var cam := _cam()
	var pc := player.get(&"camera") as Camera3D
	check(not pc.get_cull_mask_value(16), "the tape-only layer is hidden from the eyes")
	# the far half: dark, and someone stands down there that only the tape shows
	put(Vector3(1.4, 0.05, 0.6))
	player.rotation.y = 0.0
	(player.get(&"head") as Node3D).rotation.x = 0.0
	EventBus.event.emit(&"zone_enter:alley_b", {})
	await frames(2)
	var tape := lvl.get_node("Alley/Things/TapeWoman") as Node3D
	check(tape.visible, "the woman is there (on the tape layer)")
	check(not (lvl.get_node("Alley/Lamps/FarLampLight") as Light3D).visible, "the far lamp is dead on night 4")
	var b0 := cam.battery
	cam.raise()
	await frames(3)
	check(cam.is_raised() and pc.get_cull_mask_value(16), "raised, the camcorder shows the tape layer")
	check(not cam.night_vision_on(), "raised, it starts in normal mode")
	await tree.create_timer(0.3).timeout
	check(is_equal_approx(cam.battery, b0), "without night vision the battery does not drain")
	_press(&"phone_light")
	await frames(2)
	check(cam.night_vision_on(), "F switches night vision on")
	check(not pc.get_node("PhoneLight").visible, "(and not the phone light while the camcorder is up)")
	check(cam.is_seeing(tape.global_position + Vector3(0, 1.4, 0)), "she is in the viewfinder")
	await tree.create_timer(0.5).timeout
	check(cam.battery < b0, "night vision drains the battery")
	var d0 := tape.global_position.distance_to(player.global_position)
	cam.lower()
	check(not pc.get_cull_mask_value(16), "lowered, she is gone from sight")
	await tree.create_timer(1.1).timeout
	cam.raise()
	await frames(2)
	check(tape.global_position.distance_to(player.global_position) < d0 - 1.0, "each time Haru looks away she is nearer")
	# keep looking away and back until she is in its face
	for i in 4:
		if not tape.visible:
			break
		cam.lower()
		await tree.create_timer(1.0).timeout
		cam.raise()
		await frames(3)
	await tree.create_timer(0.8).timeout
	check(not tape.visible, "she lunges at the lens, then is gone")
	cam.lower()


func test_night_5_blackout() -> void:
	if not await _start_walk(5, true):
		return
	check(not (lvl.get_node("Alley/Props/CamcorderItem") as Node3D).visible, "the camcorder is already Haru's")
	put(Vector3(1.0, 0.05, 4.4))
	player.rotation.y = 0.0
	EventBus.event.emit(&"zone_enter:alley_jog", {})
	await tree.create_timer(1.5).timeout
	var lit := 0
	for l: Node in tree.get_nodes_in_group(&"alley_light"):
		if (l as Light3D).visible:
			lit += 1
	check(lit == 0, "every alley lamp dies")
	check(not (lvl.find_child("VendingGlow", true, false) as Light3D).visible, "the vending machines go dark")
	var c := lvl.get_node("Alley/Things/AlleyCustodian") as Node3D
	check(c.visible, "the Custodian is in the alley")
	# not looking: it comes closer
	player.rotation.y = PI
	var d0 := c.global_position.distance_to(player.global_position)
	await tree.create_timer(2.6).timeout
	check(c.global_position.distance_to(player.global_position) < d0 - 1.0, "unseen, it comes closer")
	# looked at through the camcorder, it stays still
	player.rotation.y = 0.0
	(player.get(&"head") as Node3D).rotation.x = 0.0
	_cam().raise()
	await frames(3)
	var p0 := c.global_position
	await tree.create_timer(2.6).timeout
	check(c.global_position.distance_to(p0) < 0.05, "while Haru watches it on the camcorder, it does not move")
	# walking up to it brings it into her face; afterwards the lights stutter back
	put(c.global_position + Vector3(0, 0.05, 1.6))
	# its kill (core JHKillSequence, custodian.tres) plays first: up to ~8 s
	await wait(func() -> bool: return not c.visible, 10.0)
	check(not c.visible, "close up it lunges, then it is gone")
	await wait(func() -> bool: return (lvl.get_node("Alley/Lamps/DoorLampLight") as Light3D).visible, 6.0)
	check((lvl.get_node("Alley/Lamps/DoorLampLight") as Light3D).visible, "the lights come back")
	_cam().lower()


func test_maze_batteries() -> void:
	if not await _start_walk(5, true):
		return
	var root := lvl.find_child("Batteries", true, false) as Node3D
	check(root != null and root.get_child_count() == 3, "three camcorder batteries lie in the maze")
	if root == null:
		return
	var cam := _cam()
	cam.battery = 0.1
	EventBus.event.emit(&"battery_taken:Battery0", {})
	await frames(2)
	check(cam.spare_batteries == 1, "a battery goes in the pocket as a spare")
	check(not (root.get_node("Battery0") as Node3D).visible, "the battery is taken")
	cam.raise()
	await frames(2)
	_press(&"camcorder_reload")
	await tree.create_timer(1.4).timeout
	check(cam.battery > 0.99 and cam.spare_batteries == 0, "R swaps the spare in: a full battery")
	_press(&"camcorder_reload")
	await frames(2)
	check(cam.spare_batteries == 0 and cam.battery > 0.99, "with no spare left nothing happens")
	cam.lower()


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await tree.process_frame
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
