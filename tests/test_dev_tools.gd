extends JHTestCase
## The developer keys (DevTools): finish the next job, finish what you look at, jump the clock,
## fast walk and fly mode.


func test_dev_tools() -> void:
	var dt := tree.root.get_node("DevTools")
	check(dt.call(&"enabled"), "dev tools are on in debug runs")
	Story.set_flag(&"run_night", 2)
	tree.change_scene_to_file("res://game/levels/apartment/apartment.tscn")
	await frames(10)
	Story.set_flag(&"woke", true)
	await frames(3)
	var tracker := tree.get_first_node_in_group(&"jh_task_tracker")
	var before := _done_count(tracker)
	dt.call(&"finish_next_job")
	await frames(3)
	check_eq(_done_count(tracker), before + 1, "F7 finishes one job on the note")
	var p := tree.get_first_node_in_group(&"player") as Node3D
	var speed := float(p.get(&"walk_speed"))
	dt.call(&"_input", _key(KEY_F10))
	check(float(p.get(&"walk_speed")) > speed * 2.0, "F10 makes walking faster")
	dt.call(&"_input", _key(KEY_F10))
	check(is_equal_approx(float(p.get(&"walk_speed")), speed), "F10 again goes back to normal")
	dt.call(&"_input", _key(KEY_F11))
	check(bool(p.get(&"noclip")), "F11 turns on fly mode")
	dt.call(&"_input", _key(KEY_F11))
	dt.call(&"_input", _key(KEY_F8))
	check(is_equal_approx(Engine.time_scale, 2.0), "F8 doubles the game speed")
	Engine.time_scale = 1.0
	await frames(2)
	# the store: clock in, then jump the clock
	Story.new_game()
	Story.set_flag(&"run_night", 2)
	tree.change_scene_to_file("res://game/levels/night_walk/night_walk.tscn")
	await frames(10)
	Story.set_flag(&"clocked_in", true)
	await frames(3)
	dt.call(&"clock_forward", 30)
	await frames(2)
	check(Story.count(&"clock_min") >= 22 * 60 + 30, "PgUp moves the shift clock on by half an hour")
	# finish the thing in front of you: the time clock card machine
	var lvl := tree.current_scene
	var punch := lvl.get_node("Interactables/PunchClockUse") as Node3D
	Story.set_flag(&"shift_over", true)  # so the time clock offers "clock out"
	p = tree.get_first_node_in_group(&"player") as Node3D
	var inter := p.get(&"interactor") as Node
	p.global_position = Vector3(10.2, 0.05, -35.4)
	p.set(&"controls_enabled", true)  # skip the arrival walk-in that has the controls
	inter.set(&"enabled", true)
	var head := p.get(&"head") as Node3D
	await physics_frames(3)
	var to := punch.global_position - head.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await physics_frames(4)
	check(inter.get(&"target") != null, "something to use when looking at the time clock")
	dt.call(&"finish_target")
	await frames(2)
	check(Story.has(&"clocked_out"), "F6 clocks out at once, without the hold")
	await frames(5)
	tree.current_scene.queue_free()
	await frames(3)


func _done_count(tracker: Node) -> int:
	var n := 0
	for e: Dictionary in tracker.call(&"visible_tasks"):
		if bool(e["done"]):
			n += 1
	return n


func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	return e
