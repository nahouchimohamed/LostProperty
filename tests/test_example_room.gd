extends JHTestCase
## The example room uses only the core and works on its own: its line of dialogue plays,
## the chore can be done with the real "interact" input, and the scare fires once.

const SCENE := "res://examples/minimal_room/minimal_room.tscn"


func test_example_has_no_game_references() -> void:
	var hits := PackedStringArray()
	for f: String in _files("res://examples/minimal_room"):
		var text := FileAccess.get_file_as_string(f)
		if text.contains("res://game"):
			hits.append(f)
	check(hits.is_empty(), "example room refers to /game: " + ", ".join(hits))


func test_example_room_plays() -> void:
	Story.reset()
	tree.change_scene_to_file(SCENE)
	await frames(3)
	var room := tree.current_scene
	check(room != null and room.name == "MinimalRoom", "example room loaded")
	if room == null:
		return
	var player := tree.get_first_node_in_group(&"player") as Node3D
	await _wait(func() -> bool: return Story.has(&"beat:mr_start"), 4.0)
	check(Story.has(&"beat:mr_start"), "the opening line of dialogue played")

	# the chore: look at the switch and hold E
	var sw := room.get_node("Switch") as Node3D
	var head := player.get(&"head") as Node3D
	var to := sw.global_position - head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await physics_frames(4)
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(func() -> bool: return Story.has(&"mr_light_on"), 3.0)
	var up := InputEventAction.new()
	up.action = &"interact"
	up.pressed = false
	Input.parse_input_event(up)
	check(Story.has(&"mr_light_on"), "holding E on the switch turned the light on")
	await frames(3)
	check(Story.has(&"task:mr_light") and Story.has(&"mr_all_done"), "the chore counts as done")
	var omni := room.get_node("CeilingLight/Omni") as Light3D
	await _wait(func() -> bool: return omni.visible and omni.light_energy > 1.0, 2.0)
	check(omni.visible, "the ceiling light is on")

	# the scare: walk into the far corner
	player.global_position = room.get_node("CornerZone").global_position - Vector3(0, 1.0, 0)
	await _wait(func() -> bool: return Story.has(&"scare:corner_flicker"), 2.0)
	check(Story.has(&"scare:corner_flicker"), "walking into the corner fired the scare")
	tree.current_scene.queue_free()
	await frames(2)


func _wait(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())


func _files(dir_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir_path)
	for f: String in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".tres") or f.ends_with(".csv"):
			out.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		out.append_array(_files(dir_path.path_join(sub)))
	return out
