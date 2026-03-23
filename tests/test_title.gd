extends JHTestCase
## The title screen: the menu shows, New game starts night 1 at home, a night picked from the list
## starts that night at home, and the last night is never past five.


func test_title_new_game_and_night_select() -> void:
	tree.change_scene_to_file("res://game/levels/title/title.tscn")
	await frames(4)
	var title := tree.current_scene
	check(title != null and title.name == "Title", "the title scene loads")
	if title == null:
		return
	var unlocked_before: Variant = SaveSystem.get_progress("nights_unlocked", 1)
	var menus := title.get_node("Menus") as JHMenus
	await frames(4)
	check(menus.is_open(), "the title menu is up")
	menus.new_game_requested.emit()
	await _wait_scene("Apartment", 10.0)
	check(tree.current_scene != null and tree.current_scene.name == "Apartment", "New game opens the flat")
	check_eq(Story.count(&"run_night"), 1, "it is night 1")
	check(Story.has(&"night_1") and not Story.has(&"night_2"), "the flat knows it is the first night")
	SaveSystem.set_progress("nights_unlocked", 3)
	tree.change_scene_to_file("res://game/levels/title/title.tscn")
	await frames(6)
	(tree.current_scene.get_node("Menus") as JHMenus).chapter_requested.emit(2)
	await _wait_scene("Apartment", 10.0)
	check_eq(Story.count(&"run_night"), 3, "picking the third night starts night 3")
	check(Story.has(&"night_ge_2") and Story.has(&"night_3"), "night flags are set for night 3")
	Story.set_flag(&"run_night", 9)
	check_eq(LPGame.night(), 5, "there is no night after the fifth")
	SaveSystem.set_progress("nights_unlocked", unlocked_before)
	tree.current_scene.queue_free()
	await frames(3)


func _wait_scene(scene_name: String, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if tree.current_scene != null and tree.current_scene.name == scene_name:
			await frames(4)
			return
		await tree.process_frame
