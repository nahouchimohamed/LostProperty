extends JHTestCase
## Part 1 opening: lying in bed, the phone is in view and in reach, turning the alarm off makes
## Haru sit up and gives back control.


func _wait_until(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await tree.process_frame
	return cond.call()


func test_wake_up() -> void:
	Story.reset()
	var lvl := (load("res://game/levels/apartment/apartment.tscn") as PackedScene).instantiate()
	tree.root.add_child(lvl)
	tree.current_scene = lvl
	var player := lvl.get_node("Player") as JHPlayer
	await _wait_until(func() -> bool: return player.interactor.enabled, 6.0)
	await _wait_until(func() -> bool: return player.interactor.target != null, 3.0)
	check(not player.controls_enabled, "cannot walk while lying in bed")
	var phone_use := lvl.get_node("Chores/Phone/Use/Alarm")
	check_eq(player.interactor.target, phone_use, "the centre dot is on the phone at the start")
	player.interactor.use_interactable(phone_use as JHInteractable)
	var woke := await _wait_until(func() -> bool: return Story.has(&"woke"), 5.0)
	check(woke, "woke flag set after the alarm")
	check(player.controls_enabled, "player can move after waking")
	check(player.head.position.y > 1.4, "eyes at standing height after waking")
	var stand := lvl.get_node("Markers/Spawn_Stand") as Node3D
	check(player.global_position.distance_to(stand.global_position) < 0.3, "standing beside the bed (at %s)" % player.global_position)
	# walk forward a bit: must actually move
	var before := player.global_position
	Input.action_press(&"move_forward")
	await physics_frames(40)
	Input.action_release(&"move_forward")
	check(player.global_position.distance_to(before) > 0.3, "walking forward moves the player")
	tree.current_scene = null
	lvl.queue_free()
	await frames(2)
	Story.reset()
