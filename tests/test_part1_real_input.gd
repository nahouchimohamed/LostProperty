extends JHTestCase
## Plays Part 1 from waking up to the title card through REAL input: the player is moved to a
## spot the object can be seen from, the camera is aimed at it, the centre-dot target must be the
## right object, and then the interact button is pressed / held / held while moving the mouse
## (scrubbing), exactly as a player would. Only the kettle and noodle waits are shortened.

const STEP := 0.1

var lvl: Node
var player: JHPlayer
var it: JHInteractor
var space: PhysicsDirectSpaceState3D
var walk: Dictionary = {}
var cache: Dictionary = {}


func _wait_until(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await tree.process_frame
	return cond.call()


func _sleep(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await tree.process_frame


func _remember(n: Node, base: Node) -> void:
	cache[String(base.get_path_to(n))] = n
	for c: Node in n.get_children():
		_remember(c, base)


func node(path: String) -> Node:
	return cache.get(path, lvl.get_node_or_null("Chores/" + path))


func _build_walk() -> void:
	walk.clear()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.23
	shape.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 3
	q.exclude = [player.get_rid()]
	var s := Vector2i(roundi(player.global_position.x / STEP), roundi(player.global_position.z / STEP))
	var todo: Array[Vector2i] = [s]
	var seen: Dictionary = {s: true}
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		var p := Vector3(c.x * STEP, 0.0, c.y * STEP)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.4, p + Vector3.DOWN * 0.3, 3))
		if hit.is_empty():
			continue
		var fy: float = (hit["position"] as Vector3).y
		q.transform = Transform3D(Basis(), Vector3(p.x, fy + 0.89, p.z))
		if not space.intersect_shape(q, 1).is_empty():
			continue
		walk[c] = fy
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not seen.has(c + d):
				seen[c + d] = true
				todo.append(c + d)


func _body_of(n: Node) -> CollisionObject3D:
	if n is JHInteractable:
		return n.get_parent() as CollisionObject3D
	if n is JHCarryable:
		return n.get_node("Pick") as CollisionObject3D
	if n is JHPlaceSpot:
		var tb: NodePath = n.get(&"target_body")
		return n.get_node(tb) as CollisionObject3D
	return null


## Walk (teleport) to a good spot, aim at the object, and wait until it is the target.
func aim(n: Node, accept_any_spot: bool = false) -> bool:
	var body := _body_of(n)
	if body == null:
		errors.append("no body for %s" % n)
		return false
	var target := (body as Node3D).global_position
	var best := Vector2i.MAX
	var best_score := 1e9
	for c: Vector2i in walk:
		var eye := Vector3(c.x * STEP, float(walk[c]) + 1.5, c.y * STEP)
		var d := eye.distance_to(target)
		if d > 1.9:
			continue
		var ray := PhysicsRayQueryParameters3D.create(eye, target + (target - eye).normalized() * 0.05, 5)
		ray.exclude = [player.get_rid()]
		var h := space.intersect_ray(ray)
		if h.is_empty() or h["collider"] != body:
			continue
		var score := absf(d - 0.9)
		if score < best_score:
			best_score = score
			best = c
	if best == Vector2i.MAX:
		errors.append("no spot to see " + String(lvl.get_path_to(body)))
		return false
	player.global_position = Vector3(best.x * STEP, float(walk[best]) + 0.02, best.y * STEP)
	player.velocity = Vector3.ZERO
	await physics_frames(2)
	var to := target - player.head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	var ok := await _wait_until(func() -> bool:
		return it.target == n or (accept_any_spot and it.target is JHPlaceSpot and _body_of(it.target) == body), 1.5)
	if not ok:
		errors.append("aimed at %s but the dot shows %s" % [lvl.get_path_to(n), it.target])
	return ok


## Stand where the carried item's glowing home spot can be seen and look at it (for right click).
func aim_home() -> void:
	var gb: AABB = (it.carried as JHCarryable).ghost_bounds()
	var target := gb.get_center()
	var cells: Array = []
	for c: Vector2i in walk:
		var eye := Vector3(c.x * STEP, float(walk[c]) + 1.5, c.y * STEP)
		var d := eye.distance_to(target)
		if d < 1.8:
			cells.append([absf(d - 1.0), c])
	cells.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for e: Array in cells.slice(0, 25):
		var c: Vector2i = e[1]
		player.global_position = Vector3(c.x * STEP, float(walk[c]) + 0.02, c.y * STEP)
		player.velocity = Vector3.ZERO
		await physics_frames(2)
		var to := target - player.head.global_position
		player.rotation.y = atan2(-to.x, -to.z)
		player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
		await physics_frames(3)
		if it.target == null and it.aiming_home():
			return
	errors.append("could not look at the glowing home spot of " + String(it.carried.name))


var saw_tool: bool = false


func press(hold: float = 0.0, scrub: bool = false) -> void:
	saw_tool = false
	var down := InputEventAction.new()
	down.action = &"interact"
	down.pressed = true
	Input.parse_input_event(down)
	await tree.process_frame
	if hold > 0.0:
		var end := Time.get_ticks_msec() + int((hold * (2.2 if scrub else 1.0) + 0.4) * 1000.0)
		while Time.get_ticks_msec() < end:
			if it.get(&"_tool") != null:
				saw_tool = true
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


func _key(down: bool) -> void:
	var e := InputEventAction.new()
	e.action = &"interact"
	e.pressed = down
	Input.parse_input_event(e)


## TIMING: hold until the bar is at `aim_at` (0..1, or past 1 to overfill), then let go.
func press_timing(n: JHInteractable, aim_at: float) -> void:
	_key(true)
	var started := await _wait_until(func() -> bool: return not it.minigame_state().is_empty(), 1.0)
	if not started:
		errors.append("timing hold did not start on " + String(n.name))
	await _wait_until(func() -> bool:
		var st: Dictionary = it.minigame_state()
		return st.is_empty() or float(st["progress"]) >= aim_at, n.hold_time * 2.0 + 1.0)
	_key(false)
	await frames(3)


## MASH: press repeatedly, a little faster than the bar drains.
func press_mash(n: JHInteractable) -> void:
	for i in n.mash_presses + 3:
		_key(true)
		await frames(2)
		_key(false)
		await _sleep(0.09)
		if it.minigame_state().is_empty() and i > 1:
			break
	await frames(3)


func use(path: String, scrub: bool = false) -> void:
	var n := node(path) as JHInteractable
	if n == null:
		errors.append("missing " + path)
		return
	if await aim(n):
		match n.mode:
			JHInteractable.Mode.TIMING:
				await press_timing(n, (n.zone_start + n.zone_end) * 0.5)
			JHInteractable.Mode.MASH:
				await press_mash(n)
			JHInteractable.Mode.SCRUB:
				await press(n.hold_time, true)
				if n.hand_tool != null:
					check(saw_tool, "a tool is shown in the hand while doing " + String(n.name))
			JHInteractable.Mode.HOLD:
				await press(n.hold_time, scrub)
			_:
				await press(0.0, scrub)


func pick(path: String) -> void:
	var n := node(path) as JHCarryable
	if await aim(n):
		await press()
		check(it.carried == n, "picked up " + path)


func put(parent: String, prefix: String) -> void:
	for c: Node in node(parent).get_children():
		if String(c.name).begins_with(prefix) and c is JHPlaceSpot and (c as JHPlaceSpot).is_available(it.carried_tag()):
			if await aim(c, true):
				var held := it.carried
				await press()
				check(it.carried == null and held != null and held.current_spot != null, "put down into %s/%s" % [parent, prefix])
			return
	errors.append("no free spot %s/%s" % [parent, prefix])


func finish_timer(path: String) -> void:
	var t := node(path)
	await _wait_until(func() -> bool: return float(t.get(&"_remaining")) >= 0.0, 2.0)
	t.call(&"finish")
	await frames(1)


func wait_controls() -> void:
	await _wait_until(func() -> bool: return player.controls_enabled, 10.0)


func test_full_part1_with_real_input() -> void:
	Story.reset()
	lvl = (load("res://game/levels/apartment/apartment.tscn") as PackedScene).instantiate()
	lvl.set(&"next_scene", "")  # this test ends at the Part 1 end card
	tree.root.add_child(lvl)
	tree.current_scene = lvl
	player = lvl.get_node("Player") as JHPlayer
	it = player.interactor
	space = (lvl as Node3D).get_world_3d().direct_space_state
	_remember(lvl.get_node("Chores"), lvl.get_node("Chores"))
	# wake up: the phone is already in the middle of the view
	await _wait_until(func() -> bool: return it.target == node("Phone/Use/Alarm"), 8.0)
	check_eq(it.target, node("Phone/Use/Alarm"), "phone is the target when waking")
	await press()
	await _wait_until(func() -> bool: return Story.has(&"woke") and player.controls_enabled, 8.0)
	check(Story.has(&"woke"), "woke up with the real button")
	Story.set_flag(&"balcony_open", true)  # temporarily, so the balcony is part of the walk map
	await physics_frames(30)
	_build_walk()
	Story.clear_flag(&"balcony_open")
	await physics_frames(30)
	check(walk.size() > 300, "walkable area found (%d cells)" % walk.size())

	await use("Switches/MainSwitch/Use")
	check(Story.has(&"task:light"), "light on")
	# cat
	await pick("CatFood/FoodTin")
	await use("CatFood/FoodBowlUse/Fill")
	var food_in := node("CatFood/FoodInBowl") as Node3D
	check(Story.has(&"cat_food_in_bowl") and food_in.visible and food_in.scale.y > 0.9, "food shows in the bowl")
	await pick("CatFood/Jug")
	# filling the jug needs the tap running; first try overfills on purpose
	await use("Dishes/Faucet/Tap")
	check(Story.has(&"tap_on") and (node("Dishes/KitchenWater") as JHWaterStream).is_running(), "tap on and the water stream shows")
	await use("Dishes/Faucet/FillJug")
	check(Story.has(&"jug_full"), "jug filled under the running tap")
	await use("Dishes/Faucet/Tap")
	check(not Story.has(&"tap_on") and not (node("Dishes/KitchenWater") as JHWaterStream).is_running(), "tap off, water stops")
	await use("CatFood/WaterBowlUse/Fill")
	await aim_home()
	var cancel := InputEventAction.new()
	cancel.action = &"cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await frames(2)
	check(it.carried == null, "right click puts the jug back")
	check(Story.has(&"task:cat"), "cat fed and watered")
	# dishes (scrubbing with the mouse)
	await use("Dishes/Faucet/Tap")
	for d: String in ["Bowl", "Plate2", "Plate1", "Cup", "StrangeCup"]:  # take from the top of the pile
		await pick("Dishes/" + d)
		await use("Dishes/Faucet/Scrub", true)
		check(it.carried != null and it.carried.item_tag == &"dish_clean", "%s scrubbed clean" % d)
		await put("Dishes", "RackSlot")
	check(Story.has(&"task:dishes"), "dishes done")
	# laundry
	await use("Laundry/BalconyDoorUse/Slide")
	await _sleep(0.9)
	for n: String in ["Shirt", "Towel", "Socks"]:
		await pick("Laundry/" + n)
		await put("Laundry", "BasketSlot")
	check(Story.has(&"task:laundry"), "laundry in")
	for n: String in ["Shirt", "Towel", "Socks"]:
		var li := node("Laundry/" + n)
		check(li.get_node("Folded").visible and not li.get_node("Visual").visible, n + " is shown folded in the basket")
	# step out onto the balcony, close the door behind you, and open it again from outside
	var door := node("Laundry/BalconyDoorUse/Slide")
	player.global_position = Vector3(-7.6, 0.3, 0.75)
	player.velocity = Vector3.ZERO
	await physics_frames(20)
	var to_door := Vector3(-7.62, 1.0, 0.09) - player.head.global_position
	player.rotation.y = atan2(-to_door.x, -to_door.z)
	player.head.rotation.x = atan2(to_door.y, Vector2(to_door.x, to_door.z).length())
	check(await _wait_until(func() -> bool: return it.target == door, 1.5), "balcony door usable from the balcony side")
	await press()
	await _sleep(0.9)
	check(not Story.has(&"balcony_open"), "door closed from outside")
	check(await _wait_until(func() -> bool: return it.target == door, 1.5), "closed door still usable from the balcony side")
	await press()
	await _sleep(0.9)
	check(Story.has(&"balcony_open"), "door opened again from outside: not locked out")
	# eat
	await use("Eat/Kettle/Pick/SwitchOn")
	await finish_timer("Eat/KettleTimer")
	await pick("Eat/Kettle")
	# pour from the kettle into the noodle bowl: the kettle tilts and water falls from it
	var pour := node("Eat/CupNoodles/Pick/Pour") as JHInteractable
	if await aim(pour):
		_key(true)
		var streaming := await _wait_until(func() -> bool: return (node("Eat/Kettle/PourStream") as JHWaterStream).is_running(), 2.0)
		check(streaming, "while pouring, water streams from the tilted kettle")
		await _wait_until(func() -> bool: return Story.has(&"noodles_filled"), pour.hold_time + 2.0)
		_key(false)
		await frames(3)
	await _wait_until(func() -> bool: return it.carried == null, 2.0)
	check(Story.has(&"noodles_filled") and it.carried == null, "noodles filled, kettle back on its base")
	await pick("Eat/CupNoodles")
	await put("Eat", "DeskSpot")
	await finish_timer("Eat/NoodleTimer")
	await use("Eat/CupNoodles/Pick/Eat")
	await wait_controls()
	check(Story.has(&"task:eat"), "ate")
	# wash
	await use("Wash/Basin/WashFace")
	await use("Wash/BrushCup/Use/Brush")
	check(Story.has(&"task:teeth"), "washed and brushed")
	# rubbish
	await use("Rubbish/Bag/Pick/Tie")
	await pick("Rubbish/Bag")
	await put("Rubbish", "BagSpot")
	check(Story.has(&"task:rubbish"), "rubbish out")
	# dress and pack
	await use("Dress/UniformUse/Uniform")
	await wait_controls()
	for n: String in ["Wallet", "NameTag", "Keys"]:
		await pick("Dress/" + n)
		await put("Dress/WorkBag", "BagSlot")
	check(Story.has(&"task:dress"), "dressed and packed")
	# leave
	check(Story.has(&"chores_done"), "all chores done")
	await use("Leave/Shoes/Use/Wear")
	await use("Leave/DoorHandle/Open")
	var menus := lvl.get_node("Menus")
	check(await _wait_until(func() -> bool: return (menus.get(&"_end") as Control).visible, 15.0), "title card and end menu shown")
	tree.current_scene = null
	lvl.queue_free()
	await frames(3)
	Story.reset()
