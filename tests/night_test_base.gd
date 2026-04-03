extends JHTestCase
## Shared steps for the night tests (not a test file itself): start a night at the front door, walk to
## the shop and clock in, serve a customer, use things with the real "interact" key, clock out.

const SCENE := "res://game/levels/night_walk/night_walk.tscn"
const POOL: Array[String] = ["n_restock", "n_expired", "n_sweep", "n_glass", "n_spill", "n_baskets"]

var lvl: Node
var player: CharacterBody3D


## Night n from Haru's front door to clocked in at the shop; tonight's drawn jobs are cleared so the
## story can be tested on its own (the jobs themselves are tested in test_part2_flow).
func start_shift(n: int) -> bool:
	Story.new_game()
	Story.set_flag(&"run_night", n)
	tree.change_scene_to_file(SCENE)
	await frames(3)
	lvl = tree.current_scene
	if lvl == null or lvl.name != "NightWalk":
		check(false, "night %d: the walk level loads" % n)
		return false
	player = tree.get_first_node_in_group(&"player") as CharacterBody3D
	await wait(func() -> bool: return bool(player.get(&"controls_enabled")), 8.0)
	await aim_and_hold(lvl.get_node("Interactables/HaruDoor"), func() -> bool: return Story.has(&"door_locked"), 4.0)
	check(Story.has(&"door_locked"), "night %d: Haru locks the door" % n)
	await wait(func() -> bool: return Story.has(&"sonoda_gone"), 8.0)
	check(not (lvl.get_node("People/Sonoda") as Node3D).visible, "night %d: no Mrs. Sonoda scare after the first night" % n)
	await wait(func() -> bool: return Story.has(&"job_draw_done") or n == 5, 2.0)
	for j: String in POOL:
		Story.clear_flag(StringName("job:" + j))
	put(Vector3(7.8, 0.05, -18.0))
	await physics_frames(5)
	put(Vector3(7.8, 0.05, -24.0))
	await wait(func() -> bool: return Story.has(&"can_clock"), 5.0)
	check(Story.has(&"arrived") and Story.has(&"can_clock"), "night %d: Haru arrives and can clock in" % n)
	check(not (lvl.get_node("People/Clerk") as Node3D).visible, "night %d: Sasaki is not there" % n)
	put(Vector3(10.2, 0.05, -35.4))
	await physics_frames(4)
	await aim_and_hold(lvl.get_node("Interactables/PunchClockUse"), func() -> bool: return Story.has(&"clocked_in"), 4.0)
	check(Story.has(&"clocked_in"), "night %d: Haru clocks in" % n)
	await wait(func() -> bool: return Story.has(&"shift_started"), 6.0)
	return Story.has(&"clocked_in")


func fast_clock(minutes_per_second: float) -> void:
	lvl.get_node("ShiftClock").set(&"minutes_per_second", minutes_per_second)


func interactor() -> JHInteractor:
	return player.get(&"interactor") as JHInteractor


func hud() -> JHHud:
	return tree.get_first_node_in_group(&"jh_hud") as JHHud


## Wait out a ringing phone without answering.
func let_ring(call_id: String, seconds: float = 40.0) -> void:
	await wait(func() -> bool: return Story.has(StringName("call_%s_missed" % call_id)), seconds)


func answer_phone() -> void:
	_key(true)
	await frames(2)
	_key(false)
	await frames(2)


## Serve customer k at the till: talk (answer with `choices`), scan, take payment, wait till they go.
func serve(k: int, choices: Array) -> void:
	var it := interactor()
	var root := lvl.get_node("Interactables")
	await wait(func() -> bool: return Story.has(StringName("cust%d_waiting" % k)), 120.0)
	check(Story.has(StringName("cust%d_waiting" % k)), "customer %d comes to the till" % k)
	await use(it, root.get_node("TillUse"), Vector3(3.0, 0.05, -23.7))
	for c: int in choices:
		await wait(func() -> bool: return hud().is_choosing(), 15.0)
		check(hud().is_choosing(), "customer %d asks something" % k)
		hud().choose(c)
		await frames(3)
	await wait(func() -> bool: return Story.has(StringName("cust%d_talked" % k)) and not hud().in_conversation(), 25.0)
	check(Story.has(StringName("cust%d_talked" % k)), "the talk with customer %d ends" % k)


func pay(k: int) -> void:
	var it := interactor()
	var root := lvl.get_node("Interactables")
	await wait(func() -> bool: return bool(player.get(&"controls_enabled")), 10.0)
	var n := 3 if k == 1 else 2
	for i in n:
		var sc := root.get_node("Scan%d_%d" % [k, i]) as Node3D
		await use(it, sc, Vector3(3.0, 0.05, sc.global_position.z))
	await use(it, root.get_node("TillUse"), Vector3(3.0, 0.05, -23.7), 1.2)
	check(Story.has(StringName("cust%d_paid" % k)), "customer %d paid" % k)
	await wait(func() -> bool: return Story.has(StringName("cust%d_gone" % k)), 30.0)


## The rest of the night at speed, then clock out and check the next night starts at home.
func clock_out_to_next(n: int) -> void:
	await wait(func() -> bool: return Story.has(&"night_beats_done"), 60.0)
	check(Story.has(&"night_beats_done"), "night %d: tonight's story is done" % n)
	await wait(func() -> bool: return Story.has(&"shift_over"), 60.0)
	check(Story.has(&"shift_over"), "night %d: the shift clock reaches six" % n)
	put(Vector3(10.2, 0.05, -35.4))
	await physics_frames(4)
	await aim_and_hold(lvl.get_node("Interactables/PunchClockUse"), func() -> bool: return Story.has(&"clocked_out"), 4.0)
	check(Story.has(&"clocked_out"), "night %d: Haru clocks out" % n)
	await wait(func() -> bool: return tree.current_scene != null and tree.current_scene.name == "Apartment", 25.0)
	check(tree.current_scene != null and tree.current_scene.name == "Apartment", "night %d: the day card leads home" % n)
	check_eq(Story.count(&"run_night"), n + 1, "night %d: the next night begins" % n)
	check(Story.has(StringName("night_%d" % (n + 1))), "night %d: home knows it is night %d" % [n, n + 1])
	if tree.current_scene != null:
		tree.current_scene.queue_free()
	await frames(3)


func write_tag(text: String) -> void:
	var tw := lvl.get_node("TagWriter") as JHTagWriter
	await wait(func() -> bool: return tw.is_open(), 8.0)
	check(tw.is_open(), "the tag form opens")
	(tw.get(&"_edit") as LineEdit).text = text
	tw.call(&"_confirm")
	await frames(4)


func use(it: JHInteractor, body: Node, stand: Vector3, hold: float = 0.0) -> void:
	var b := body as Node3D
	put(Vector3(stand.x, stand.y, stand.z))
	await physics_frames(3)
	var head := player.get(&"head") as Node3D
	var to := b.global_position - head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await wait(func() -> bool: return it.target != null, 1.0)
	check(it.target != null, "something to use when looking at " + String(b.name))
	_key(true)
	await tree.process_frame
	if hold > 0.0:
		await tree.create_timer(hold + 0.4).timeout
	_key(false)
	await frames(3)


func put(p: Vector3) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO


func aim_and_hold(target: Node, done: Callable, seconds: float) -> void:
	var t := target as Node3D
	var head := player.get(&"head") as Node3D
	var to := t.global_position - head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await physics_frames(4)
	_key(true)
	await wait(done, seconds)
	_key(false)
	await frames(2)


func wait(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())


func _key(down: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = down
	Input.parse_input_event(ev)
