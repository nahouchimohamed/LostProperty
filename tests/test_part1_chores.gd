extends JHTestCase
## Plays every Part 1 chore through the real interaction objects, in two different orders,
## checks each story beat fires at most once, saves and loads in the middle, and reaches the end.
## Each step first checks the object is available (so a wrongly gated chore fails the test).

var lvl: Node
var player: JHPlayer
var it: JHInteractor
var cache: Dictionary = {}  # "Chores/..." path at load time -> node (items move when placed)


func _remember(n: Node, base: Node) -> void:
	cache[String(base.get_path_to(n))] = n
	for c: Node in n.get_children():
		_remember(c, base)


func node(path: String) -> Node:
	return cache.get(path, lvl.get_node_or_null("Chores/" + path))


func _wait_until(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await tree.process_frame
	return cond.call()


func _load_level() -> void:
	Story.reset()
	lvl = (load("res://game/levels/apartment/apartment.tscn") as PackedScene).instantiate()
	lvl.set(&"skip_opening", true)
	check(String(lvl.get(&"next_scene")).ends_with("night_walk.tscn"), "leaving the flat leads on to Part 2")
	lvl.set(&"next_scene", "")  # these tests end at the Part 1 end card
	tree.root.add_child(lvl)
	tree.current_scene = lvl
	player = lvl.get_node("Player") as JHPlayer
	it = player.interactor
	cache.clear()
	_remember(lvl.get_node("Chores"), lvl.get_node("Chores"))
	await frames(3)


func _unload() -> void:
	tree.current_scene = null
	lvl.queue_free()
	await frames(3)
	Story.reset()


func use(path: String) -> void:
	var n := node(path)
	if n == null:
		errors.append("missing " + path)
		return
	if not bool(n.call(&"is_available", it.carried_tag())):
		errors.append("not available: %s (carrying '%s')" % [path, it.carried_tag()])
		return
	it.use_interactable(n as JHInteractable)
	await frames(1)


func pick(path: String) -> void:
	var n := node(path) as JHCarryable
	if n == null:
		errors.append("missing " + path)
		return
	if not n.is_targetable(it.carried_tag()):
		errors.append("cannot pick up: " + path)
		return
	it.pick_up(n)
	await frames(1)


## Put the carried item on the first free spot whose name starts with prefix.
func put(parent: String, prefix: String) -> void:
	for c: Node in lvl.get_node("Chores/" + parent).get_children():
		if String(c.name).begins_with(prefix) and c is JHPlaceSpot and (c as JHPlaceSpot).is_available(it.carried_tag()):
			it.place_on(c as JHPlaceSpot)
			await frames(1)
			return
	errors.append("no free spot %s/%s for '%s'" % [parent, prefix, it.carried_tag()])


func finish_timer(path: String) -> void:
	var t := node(path)
	await _wait_until(func() -> bool: return float(t.get(&"_remaining")) >= 0.0, 2.0)
	t.call(&"finish")
	await frames(1)


func goto_zone(id: String) -> void:
	var z := lvl.get_node("Zones/Zone_" + id) as Node3D
	player.global_position = z.global_position - Vector3(0, z.global_position.y, 0)
	await physics_frames(4)


# ---------------------------------------------------------------- chores

func c_light() -> void:
	await use("Switches/MainSwitch/Use")
	check(Story.has(&"task:light"), "light task done")


func c_cat() -> void:
	await pick("CatFood/FoodTin")
	await use("CatFood/FoodBowlUse/Fill")
	await pick("CatFood/Jug")
	await use("Dishes/Faucet/Tap")  # the jug fills only with the tap running
	await use("Dishes/Faucet/FillJug")
	await use("Dishes/Faucet/Tap")
	await use("CatFood/WaterBowlUse/Fill")
	it.drop_carried_home()
	check(Story.has(&"task:cat"), "cat task done")


func c_dishes() -> void:
	if not Story.has(&"tap_on"):
		await use("Dishes/Faucet/Tap")
	for d: String in ["Bowl", "Plate2", "Plate1", "Cup", "StrangeCup"]:  # take from the top of the pile
		await pick("Dishes/" + d)
		await use("Dishes/Faucet/Scrub")
		await put("Dishes", "RackSlot")
	await use("Dishes/Faucet/Tap")  # tap off again
	check(Story.has(&"task:dishes"), "dishes task done (racked %d)" % Story.count(&"dishes_racked"))
	check(Story.has(&"seen_item:StrangeCup"), "strange cup thought recorded")


func c_laundry() -> void:
	await use("Laundry/BalconyDoorUse/Slide")
	check(Story.has(&"balcony_open"), "balcony door open")
	for n: String in ["Shirt", "Towel", "Socks"]:
		await pick("Laundry/" + n)
		await put("Laundry", "BasketSlot")
	await use("Laundry/BalconyDoorUse/Slide")
	check(Story.has(&"task:laundry"), "laundry task done")


func c_eat() -> void:
	await use("Eat/Kettle/Pick/SwitchOn")
	await finish_timer("Eat/KettleTimer")
	await pick("Eat/Kettle")
	await use("Eat/CupNoodles/Pick/Pour")
	await _wait_until(func() -> bool: return it.carried == null, 2.0)
	check(Story.has(&"noodles_filled") and it.carried == null, "poured; the kettle went back on its base")
	await pick("Eat/CupNoodles")
	await put("Eat", "DeskSpot")
	await finish_timer("Eat/NoodleTimer")
	await use("Eat/CupNoodles/Pick/Eat")
	check(Story.has(&"task:eat"), "eat task done")
	await _wait_until(func() -> bool: return player.controls_enabled, 8.0)


func c_wash() -> void:
	await use("Wash/Basin/WashFace")
	await use("Wash/BrushCup/Use/Brush")
	check(Story.has(&"task:teeth"), "wash task done")


func c_rubbish() -> void:
	await use("Rubbish/Bag/Pick/Tie")
	await pick("Rubbish/Bag")
	await put("Rubbish", "BagSpot")
	check(Story.has(&"task:rubbish"), "rubbish task done")


func c_dress() -> void:
	await use("Dress/UniformUse/Uniform")
	for n: String in ["Wallet", "NameTag", "Keys"]:
		await pick("Dress/" + n)
		await put("Dress/WorkBag", "BagSlot")
	check(Story.has(&"task:dress"), "dress task done")
	await _wait_until(func() -> bool: return player.controls_enabled, 4.0)


func c_leave() -> void:
	check(Story.has(&"chores_done"), "all chores done before leaving")
	await use("Leave/Shoes/Use/Wear")
	await use("Leave/DoorHandle/Open")
	check(Story.has(&"left"), "left flag")
	var menus := lvl.get_node("Menus")
	var ended := await _wait_until(func() -> bool: return (menus.get(&"_end") as Control).visible, 15.0)
	check(ended, "end screen with the title card is shown")


# ---------------------------------------------------------------- tests

func test_order_a_with_story_beats() -> void:
	await _load_level()
	var fired: Dictionary = {}
	var director := lvl.get_node("StoryDirector")
	director.connect(&"beat_fired", func(id: StringName) -> void: fired[id] = int(fired.get(id, 0)) + 1)
	# leaving the door early is refused, nothing breaks
	check(not bool(lvl.get_node("Chores/Leave/DoorHandle/Open").call(&"is_available", &"")), "door not usable before chores")
	await c_light()
	await goto_zone("kitchen")
	await c_cat()
	await c_dishes()
	check(Story.has(&"beat:cat_door"), "cat went to the door while washing up")
	await _wait_until(func() -> bool: return Story.has(&"beat:phone"), 12.0)
	check(Story.has(&"beat:phone"), "Kuroda's message arrived after feeding")
	await goto_zone("main")
	await goto_zone("kitchen")  # leaving the main room after the dishes: closet creeps open
	check(Story.has(&"beat:closet"), "closet beat fired")
	await goto_zone("wash")
	await c_wash()
	await goto_zone("main")
	await c_laundry()
	await c_eat()
	await c_rubbish()
	await c_dress()
	await goto_zone("genkan")
	await c_leave()
	for k: Variant in fired:
		check_eq(fired[k], 1, "beat %s fired once" % k)
	await _unload()


func test_order_b_skip_optional_and_save_load() -> void:
	await _load_level()
	await c_light()
	await c_dress()
	await c_rubbish()
	await c_wash()
	await c_eat()
	# save in the middle and load it back into a fresh level
	var data := SaveSystem.capture()
	var before := Story.to_dict()
	await _unload()
	await _load_level()
	SaveSystem.apply_loaded(data)
	await frames(3)
	check_eq(Story.to_dict()["flags"].size(), before["flags"].size(), "same number of flags after loading")
	check(Story.has(&"task:dress") and Story.has(&"task:eat"), "finished chores stay finished after loading")
	var noodles := lvl.find_child("CupNoodles", true, false) as Node3D
	var spot := lvl.get_node("Chores/Eat/DeskSpot") as Node3D
	check(noodles.global_position.distance_to(spot.global_position) < 0.05, "noodles are still on the desk after loading")
	check((lvl.get_node("Chores/Wash/MirrorSteam") as Node3D).visible, "mirror still steamed after loading")
	await c_laundry()
	await c_dishes()
	await c_cat()
	await c_leave()
	check(not Story.has(&"beat:intercom"), "intercom skipped (never entered the washroom zone) and nothing broke")
	await _unload()
