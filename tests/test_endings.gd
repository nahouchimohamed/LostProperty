extends "res://tests/night_test_base.gd"
## Night 5: the Lost Property door stands open on the maze. Taking every belonging Haru carries back to
## its dream's room = she clocks out; caught three times by the thing in the maze = the handover. Plus the
## secret ending for a player who never answered a call and handed every item back.

const IDS: Array[String] = ["tape", "radio", "watch", "cassette", "binoculars"]


func _enter_room() -> void:
	check(not (lvl.find_child("LostDoorClosed", true, false) as Node3D).visible, "night 5: the door stands open")
	put(Vector3(1.4, 0.05, -32.9))
	await physics_frames(3)
	put(Vector3(0.5, 0.05, -34.0))
	await wait(func() -> bool: return Story.has(&"room_entered"), 6.0)
	check(Story.has(&"room_entered"), "Haru finds the stairs behind the door")


## Keeps the thing in the maze out of the way while a test walks round.
func _slow_stalker() -> void:
	var st := lvl.find_child("MazeStalker", true, false) as JHMazeStalker
	st.step_seconds = 600.0
	st.min_step_seconds = 600.0


func _place(id: String) -> void:
	var stand := lvl.find_child("RoomStand_" + id, true, false) as Node3D
	await use(interactor(), lvl.find_child("PlaceUse_" + id, true, false), stand.global_position + Vector3(0, 0.05, 0))
	await wait(func() -> bool: return Story.has(StringName("placed_%s" % id)), 3.0)
	check(Story.has(StringName("placed_%s" % id)), "the %s belonging is set down in its room" % id)
	var room := lvl.find_child("Room_" + id, true, false) as LPMazeRoom
	await frames(2)
	check(room != null and room.is_placed() and room.get_node("Spot").get_node_or_null("Belonging") != null, "and it shows on its spot")


func _end_check(which: String) -> void:
	await wait(func() -> bool: return Story.has(&"ending"), 25.0)
	check(String(Story.get_flag(&"ending")) == which, "the ending is %s (got %s)" % [which, str(Story.get_flag(&"ending"))])
	check(bool(SaveSystem.get_progress("ending_" + which, false)), "the ending is remembered for the title screen")
	var menus := lvl.get_node("Menus") as JHMenus
	await wait(func() -> bool: return menus.is_end_screen_open(), 60.0)
	check(menus.is_end_screen_open(), "the end screen shows")
	tree.current_scene.queue_free()
	await frames(3)


func test_ending_clocked_out() -> void:
	if not await start_shift(5):
		return
	await _enter_room()
	_slow_stalker()
	# a run with no dreams on record (started at night 5 here) carries all five
	check(Story.count(&"carry_total") == 5, "she carries five belongings down (got %d)" % Story.count(&"carry_total"))
	for i in IDS.size():
		await _place(IDS[i])
		check(Story.count(&"returned") == i + 1, "%d of 5 returned" % (i + 1))
		if i < IDS.size() - 1:
			check(not Story.has(&"ending"), "the night goes on while some are still missing")
	await _end_check("clocked_out")
	check(Story.has(&"returned_all"), "she survived by giving everything back")


## Down the stairs: the thing in the maze only comes closer while Haru is not looking, and when it
## reaches her unseen she is thrown back to the foot of the stairs; the third time, it keeps her.
func test_maze_hunt() -> void:
	if not await start_shift(5):
		return
	await _enter_room()
	var st := lvl.find_child("MazeStalker", true, false) as JHMazeStalker
	var start := lvl.find_child("MazeStart", true, false) as Node3D
	check(st != null and start != null, "the maze has its hunter and a foot of the stairs")
	# she walks down the stairs on her own feet (no teleport): from the landing, forward, down
	put(Vector3(0.5, 0.05, -33.9))
	player.rotation.y = 0.0
	(player.get(&"head") as Node3D).rotation.x = 0.0
	await physics_frames(3)
	Input.action_press(&"move_forward")
	await wait(func() -> bool: return player.global_position.y < -2.9, 15.0)
	Input.action_release(&"move_forward")
	check(player.global_position.y < -2.9, "Haru walks down the stairs into the maze (y %.2f, z %.2f)" % [player.global_position.y, player.global_position.z])
	put(start.global_position + Vector3(0, 0.05, 0))
	await physics_frames(5)
	st.step_seconds = 0.25
	st.min_step_seconds = 0.25
	Story.set_flag(&"maze_hunt", true)
	var far := st.path(st.current, st.cell_of(player.global_position)).size()
	# she faces the wall at the foot of the stairs, her back to the maze
	player.rotation.y = 0.0 if not st.is_open(st.cell_of(player.global_position), 2) else PI
	await wait(func() -> bool: return Story.count(&"maze_caught") >= 1, 30.0)
	check(Story.count(&"maze_caught") == 1, "with her back turned it reaches her (it was %d cells away)" % far)
	st.step_seconds = 60.0  # (slow it right down while the test looks)
	st.min_step_seconds = 60.0
	await wait(func() -> bool: return player.controls_enabled, 10.0)
	check(player.global_position.distance_to(start.global_position) < 1.0, "she is back at the foot of the stairs")
	check(st.path(st.current, st.cell_of(player.global_position)).size() > 4, "and it is far away again")
	tree.current_scene.queue_free()
	await frames(3)


## Caught three times, it keeps her (even with some belongings already back).
func test_ending_handover() -> void:
	if not await start_shift(5):
		return
	await _enter_room()
	_slow_stalker()
	await _place("tape")
	var st := lvl.find_child("MazeStalker", true, false) as JHMazeStalker
	var start := lvl.find_child("MazeStart", true, false) as Node3D
	Story.set_flag(&"maze_hunt", true)
	for i in 3:
		await wait(func() -> bool: return bool(player.get(&"controls_enabled")) and not st.paused, 15.0)
		put(start.global_position + Vector3(0, 0.05, 0))
		await physics_frames(3)
		st.step_seconds = 0.25
		st.min_step_seconds = 0.25
		player.rotation.y = 0.0 if not st.is_open(st.cell_of(player.global_position), 2) else PI
		await wait(func() -> bool: return Story.count(&"maze_caught") >= i + 1, 40.0)
		check(Story.count(&"maze_caught") == i + 1, "it reaches her, catch %d" % (i + 1))
	await _end_check("handover")


func test_ending_nobody() -> void:
	Story.new_game()
	if not await start_shift(5):
		return
	# a run where no call was answered and both late items were handed back (set as if played)
	Story.set_flag(&"run_late1_returned", true)
	Story.set_flag(&"run_late2_returned", true)
	Story.set_flag(&"secret_path", true)
	await _enter_room()
	await wait(func() -> bool: return Story.has(&"beat:n5_secret"), 20.0)
	check(not Story.has(&"maze_hunt"), "nothing down there hunts her")
	put(Vector3(7.8, 0.05, -21.5))
	await _end_check("nobody")
