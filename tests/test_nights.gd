extends "res://tests/night_test_base.gd"
## Nights 2 to 4 at the shop, played with the real "interact" key: each night's story events happen at
## their times on the shift clock (run fast here), and clocking out at six leads home to the next night.


func test_night_2_pale_customer() -> void:
	if not await start_shift(2):
		return
	# the woman comes early; she remembers her umbrella
	await serve(2, [0])
	await pay(2)
	fast_clock(25.0)
	await wait(func() -> bool: return Story.has(&"beat:n2_call"), 30.0)
	fast_clock(0.55)
	await let_ring("n2")
	check(Story.has(&"call_n2_missed"), "1:30: Mr. Kuroda's call can go unanswered")
	fast_clock(25.0)
	put(Vector3(10.2, 0.05, -35.6))  # in the office, so the till is out of sight
	await wait(func() -> bool: return Story.has(&"pale_waiting"), 60.0)
	check(Story.has(&"pale_waiting"), "2:10: a pale customer is suddenly at the till")
	check((lvl.get_node("People/PaleWoman") as Node3D).visible, "she is there to see")
	fast_clock(0.55)
	await use(interactor(), lvl.get_node("Interactables/TillUse"), Vector3(3.0, 0.05, -23.7))
	await wait(func() -> bool: return hud().is_choosing(), 30.0)
	check(hud().is_choosing(), "she hands in an umbrella: take it or hand it back")
	hud().choose(0)
	await write_tag("Haru")
	check(Story.has(&"late1_tagged"), "Haru writes the tag")
	check(Story.has(&"run_own_name"), "writing her own name is remembered for the end")
	check((lvl.get_node("Nights/Umbrella") as Node3D).visible, "the tagged umbrella lies on the counter")
	put(Vector3(10.2, 0.05, -35.6))
	await wait(func() -> bool: return Story.has(&"pale_gone"), 40.0)
	check(Story.has(&"pale_gone") and not (lvl.get_node("People/PaleWoman") as Node3D).visible, "she is gone when Haru looks away")
	fast_clock(25.0)
	await wait(func() -> bool: return Story.has(&"door_light"), 30.0)
	check(Story.has(&"door_light"), "2:30: light under the Lost Property door")
	# Ren, at 3:33
	await serve(1, [1])
	await pay(1)
	await clock_out_to_next(2)


func test_night_3_cameras() -> void:
	if not await start_shift(3):
		return
	fast_clock(25.0)
	await wait(func() -> bool: return Story.has(&"time_0100"), 30.0)
	await frames(3)
	check((lvl.get_node("Nights/NameTag") as Node3D).visible, "1:00: something rattles behind the lockers")
	fast_clock(0.55)
	await use(interactor(), lvl.find_child("NameTagUse", true, false), Vector3(11.95, 0.05, -36.3))
	check(Story.has(&"nametag_found") and Story.has(&"run_saw_nametag"), "Haru finds Aoi's name tag")
	fast_clock(25.0)
	await wait(func() -> bool: return Story.has(&"time_0300"), 30.0)
	fast_clock(0.55)
	await let_ring("n3")
	check(Story.has(&"call_n3_missed"), "3:00: Mr. Kuroda's call can go unanswered")
	var cams := lvl.get_node("CameraConsole") as JHCameraConsole
	await use(interactor(), lvl.find_child("CamsUse", true, false), Vector3(10.2, 0.05, -36.4))
	check(cams.is_open(), "the security monitor opens the camera view")
	cams.show_feed(1)
	await wait(func() -> bool: return Story.has(&"figure_seen"), 6.0)
	check(Story.has(&"figure_seen"), "someone stands in aisle 3 on camera 2")
	check(not (lvl.get_node("People/CamFigure") as Node3D).get_child(0).find_children("*", "MeshInstance3D", true, false).is_empty(), "the figure has a body")
	var mi := (lvl.get_node("People/CamFigure") as Node3D).find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	check(mi.layers == 1 << 19, "only the cameras can see it")
	cams.close()
	await frames(3)
	put(Vector3(6.1, 0.05, -29.8))
	await wait(func() -> bool: return Story.has(&"aisle_checked"), 6.0)
	check(Story.has(&"aisle_checked"), "aisle 3 is empty when Haru goes to look")
	await use(interactor(), lvl.find_child("CamsUse", true, false), Vector3(10.2, 0.05, -36.4))
	await wait(func() -> bool: return Story.has(&"cam_scare_done"), 15.0)
	check(Story.has(&"cam_scare_done"), "back at the monitor, it is right behind her")
	check(not cams.is_open(), "the camera view is closed after the scare")
	await wait(func() -> bool: return bool(player.get(&"controls_enabled")), 8.0)
	fast_clock(25.0)
	await serve(1, [0])
	await pay(1)
	await clock_out_to_next(3)


func test_night_4_call_back() -> void:
	if not await start_shift(4):
		return
	fast_clock(25.0)
	await wait(func() -> bool: return Story.has(&"beat:n4_call"), 30.0)
	fast_clock(0.55)
	var before := Story.count(&"run_calls_answered")
	await wait(func() -> bool: return Story.has(&"phone_incoming") or true, 1.0)
	await answer_phone()
	await wait(func() -> bool: return Story.has(&"beat:n4_call_lines"), 5.0)
	check(Story.count(&"run_calls_answered") == before + 1, "answering a call is counted")
	# the woman brings a child's shoe; Haru hands it back
	await serve(2, [1])
	check(Story.has(&"late2_return") and Story.has(&"run_late2_returned"), "the shoe is handed back")
	await pay(2)
	fast_clock(25.0)
	await wait(func() -> bool: return Story.has(&"time_0400"), 40.0)
	fast_clock(0.55)
	await use(interactor(), lvl.find_child("CallKurodaUse", true, false), Vector3(9.45, 0.05, -36.9))
	check(Story.has(&"called_back"), "4:00: Haru calls Mr. Kuroda's number")
	await wait(func() -> bool: return Story.has(&"heard_ring"), 30.0)
	check(Story.has(&"heard_ring"), "his phone rings behind the Lost Property door")
	await wait(func() -> bool: return Story.has(&"n4_door_done"), 25.0)
	check(Story.has(&"n4_door_done"), "the lights die and the handle rattles, then the lights come back")
	await serve(1, [0])
	await wait(func() -> bool: return Story.has(&"run_heard_kuroda_name"), 5.0)
	check(Story.has(&"run_heard_kuroda_name"), "Ren remembers the old manager's name")
	await pay(1)
	fast_clock(25.0)
	await clock_out_to_next(4)
