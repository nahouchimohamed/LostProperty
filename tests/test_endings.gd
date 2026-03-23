extends "res://tests/night_test_base.gd"
## Night 5: the Lost Property door stands open, and what Haru writes on the three tags decides the
## ending. Plus the secret ending for a player who never answered a call and handed every item back.


func _enter_room() -> void:
	check(not (lvl.find_child("LostDoorClosed", true, false) as Node3D).visible, "night 5: the door stands open")
	put(Vector3(1.4, 0.05, -32.9))
	await physics_frames(3)
	put(Vector3(0.5, 0.05, -35.2))
	await wait(func() -> bool: return Story.has(&"room_entered"), 6.0)
	check(Story.has(&"room_entered"), "Haru steps into the Lost Property room")


func _write(id: String, text: String) -> void:
	await use(interactor(), lvl.find_child("TagUse_" + id, true, false), Vector3(0.5 + {"cat": -0.5, "aoi": 0.0, "kuroda": 0.5}[id], 0.05, -36.75))
	await write_tag(text)
	check(Story.has(StringName("name_%s_done" % id)), "a name is written on the %s tag" % id)
	await tree.create_timer(1.8).timeout


func _end_check(which: String) -> void:
	await wait(func() -> bool: return Story.has(&"ending"), 10.0)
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
	await _write("cat", "Komugi")
	await _write("aoi", "立花葵")
	await _write("kuroda", "kuroda makoto")
	await _end_check("clocked_out")


func test_ending_handover() -> void:
	if not await start_shift(5):
		return
	await _enter_room()
	await _write("cat", "Minase Haru")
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
	check(not (lvl.find_child("Tag_cat", true, false) as Node3D).visible, "nothing in the room has a tag for her")
	await wait(func() -> bool: return Story.has(&"beat:n5_secret"), 20.0)
	put(Vector3(7.8, 0.05, -21.5))
	await _end_check("nobody")
