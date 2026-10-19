extends "res://tests/night_test_base.gd"
## The dreams reaching into Haru's nights (game/scripts/lp_dream_links.gd): the day card names a dream's
## owner once their kept tag was read; the next night's paper and call and the trace at home point at the
## last dream; on night 5 Haru carries the belongings of the dreams she had into the maze and takes each
## back to its dream's room (all back = Clocked Out); a belonging back in its room gets a blank tag
## (optional: the right name frees its owner, her own name is still her own name), and a run that found
## every kept tag gets the list of names that makes the thing stop once.

const LPDreamLinks := preload("res://game/scripts/lp_dream_links.gd")
const APARTMENT := "res://game/levels/apartment/apartment.tscn"


func _dream(id: String) -> LPDream:
	return load("res://game/data/dreams/dream_%s.tres" % id) as LPDream


## Progress is saved on disk: put back what the test changed.
func _keep_progress(keys: Array) -> Dictionary:
	var was := {}
	for k: String in keys:
		was[k] = SaveSystem.get_progress(k, false)
	return was


func _restore_progress(was: Dictionary) -> void:
	for k: String in was:
		SaveSystem.set_progress(k, was[k])


func test_owner_names_accept_both_orders_and_kana() -> void:
	check(LPDreamLinks.is_owner_name("tape", "Ishida Sora"), "tape: family name first")
	check(LPDreamLinks.is_owner_name("tape", "sora ishida"), "tape: given name first")
	check(LPDreamLinks.is_owner_name("radio", "岡部哲夫"), "radio: kanji")
	check(LPDreamLinks.is_owner_name("watch", "たなべ いさお"), "watch: kana")
	check(LPDreamLinks.is_owner_name("cassette", "Mio"), "cassette: given name alone")
	check(LPDreamLinks.is_owner_name("binoculars", "森 海斗"), "binoculars: kanji with a space")
	check(not LPDreamLinks.is_owner_name("tape", "Okabe Tetsuo"), "another owner's name is not the tape's")
	check(not LPDreamLinks.is_owner_name("tape", ""), "an empty tag is nobody")


## After a dream: it is the last one, its kept tag and true ending are remembered, and the day card names
## the owner (only when the kept tag was read).
func test_dream_finished_and_day_card() -> void:
	var was := _keep_progress(["kept_tape", "true_tape", "dream_seen_tape", "nights_unlocked"])
	Story.new_game()
	Story.set_flag(&"run_night", 2)
	Story.set_flag(&"run_kept_tape", true)
	Story.set_flag(&"run_true_tape", true)
	LPDreams.take(_dream("tape"))
	LPGame.finish_dream(tree)
	var card: LPDayCard = null
	for c: Node in tree.root.get_children():
		if c is LPDayCard:
			card = c as LPDayCard
	check(card != null, "a day card follows the dream")
	if card != null:
		check(card.text.contains(TranslationServer.translate(&"link_day_tape")), "the day card names the owner: " + card.text.replace("\n", " / "))
		check(card.text.begins_with("%d日目" % LPGame.day()), "and still shows the day")
		card.queue_free()
	check(Story.has(&"run_lastdream_tape") and Story.has(&"run_lastdream"), "the tape is the last dream")
	check(LPDreamLinks.last() == "tape", "last() says tape")
	check(bool(SaveSystem.get_progress("kept_tape", false)), "the kept tag is remembered for the title")
	check(bool(SaveSystem.get_progress("true_tape", false)), "the true ending is remembered for the title")
	check(LPDreamLinks.title_key(_dream("tape")) == &"link_dream_tape_title_true", "the title's Dreams list marks it")
	# a dream whose kept tag was not read: a plain card
	check(LPDreamLinks.day_line(_dream("radio")) == "", "no name for a dream whose kept tag was not found")
	# a shift with no dream after it forgets the last one
	LPDreamLinks.clear_last()
	check(LPDreamLinks.last() == "" and not Story.has(&"run_lastdream"), "a night without a dream clears the last one")
	await frames(2)
	_restore_progress(was)
	Story.new_game()


## The next night: the paper on the office desk is about the owner, and Mr. Kuroda's call has one more line.
func test_paper_and_call_after_a_dream() -> void:
	if not await start_shift(3):
		return
	Story.set_flag(&"run_lastdream_radio", true)
	Story.set_flag(&"run_lastdream", true)
	await frames(3)
	var papers := lvl.find_child("Newspaper", true, false) as Node3D
	check(papers != null, "the office has a newspaper spot")
	if papers != null:
		check((papers.get_node("Paper_radio") as Node3D).visible, "tonight's paper is about the radio's owner")
		check(not (papers.get_node("Paper_tape") as Node3D).visible, "and not about anyone else")
	EventBus.event.emit(&"phone_answered:n3", {})
	await wait(func() -> bool: return Story.has(&"beat:link_call_n3_radio"), 4.0)
	check(Story.has(&"beat:link_call_n3_radio"), "Mr. Kuroda knows what she took home")
	check(not Story.has(&"beat:link_call_n3_tape"), "only the line for the last dream")
	tree.current_scene.queue_free()
	await frames(3)


## At home after a dream: its trace on the desk (that night only), and on night 4 Mrs. Sonoda's list.
func test_trace_at_home() -> void:
	Story.new_game()
	Story.set_flag(&"run_night", 4)
	Story.set_flag(&"run_lastdream_watch", true)
	Story.set_flag(&"run_lastdream", true)
	tree.change_scene_to_file(APARTMENT)
	await frames(4)
	var home := tree.current_scene
	check(home != null and home.name == "Apartment", "home loads")
	if home == null:
		return
	await frames(2)
	check((home.find_child("Trace_watch", true, false) as Node3D).visible, "the watch dream left a receipt on the desk")
	check(not (home.find_child("Trace_tape", true, false) as Node3D).visible, "no trace of a dream she did not have last")
	var p2 := home.find_child("DiaryPage2", true, false) as Node3D
	check(p2 != null and p2.is_visible_in_tree(), "night 4: Mrs. Sonoda's second page, with the names")
	home.queue_free()
	await frames(3)


func _enter_room() -> void:
	put(Vector3(1.4, 0.05, -32.9))
	await physics_frames(3)
	put(Vector3(0.5, 0.05, -34.0))
	await wait(func() -> bool: return Story.has(&"room_entered"), 6.0)
	check(Story.has(&"room_entered"), "Haru finds the stairs behind the door")
	# keep the thing in the maze out of the way while the tags are written
	var st := lvl.find_child("MazeStalker", true, false) as JHMazeStalker
	st.step_seconds = 600.0
	st.min_step_seconds = 600.0


func _place(id: String) -> void:
	var stand := lvl.find_child("RoomStand_" + id, true, false) as Node3D
	await use(interactor(), lvl.find_child("PlaceUse_" + id, true, false), stand.global_position + Vector3(0, 0.05, 0))
	await wait(func() -> bool: return Story.has(StringName("placed_%s" % id)), 3.0)


func _write_kept(id: String, text: String) -> void:
	var stand := lvl.find_child("RoomStand_" + id, true, false) as Node3D
	await use(interactor(), lvl.find_child("PlaceUse_" + id, true, false), stand.global_position + Vector3(0, 0.05, 0))
	await write_tag(text)
	await tree.create_timer(0.6).timeout


func _end_check(which: String) -> void:
	await wait(func() -> bool: return Story.has(&"ending"), 25.0)
	check(String(Story.get_flag(&"ending")) == which, "the ending is %s (got %s)" % [which, str(Story.get_flag(&"ending"))])
	var menus := lvl.get_node("Menus") as JHMenus
	await wait(func() -> bool: return menus.is_end_screen_open(), 80.0)
	check(menus.is_end_screen_open(), "the end screen shows")
	tree.current_scene.queue_free()
	await frames(3)


## She carries only what she dreamt: here the tape's and the radio's. The others' rooms have nothing to take.
func test_carried_things_go_back_and_free_their_owners() -> void:
	var was := _keep_progress(["freed_tape", "freed_radio", "ending_clocked_out"])
	if not await start_shift(5):
		return
	Story.set_flag(&"run_dreamt_tape", true)
	Story.set_flag(&"run_dreamt_radio", true)
	await _enter_room()
	check(Story.has(&"carry_tape") and Story.has(&"carry_radio") and not Story.has(&"carry_watch"), "she carries the two things she dreamt about")
	check(Story.count(&"carry_total") == 2 and Story.has(&"carry_2"), "two to return")
	var watch_place := lvl.find_child("PlaceUse_watch", true, false).get_node("Place") as JHInteractable
	check(not watch_place.flags_ok() and watch_place.is_targetable(&""), "the house room asks for something she does not have")
	await _place("tape")
	check(Story.has(&"placed_tape") and not Story.has(&"ending"), "the pill bottle goes back; the night goes on")
	check((lvl.find_child("Room_tape", true, false).get_node("Tag") as Node3D).visible, "a blank tag lies beside it")
	await _write_kept("tape", "Tanaka")
	check(not Story.has(&"freed_tape"), "a wrong name frees nobody")
	await tree.create_timer(1.0).timeout
	await _write_kept("tape", "Ishida Sora")
	check(Story.has(&"freed_tape"), "the right name frees its owner")
	check((lvl.find_child("Room_tape", true, false).get_node("Tag/Written") as Node3D).visible, "the tag now carries the name")
	check(not Story.has(&"ending"), "and it does not end the night")
	await tree.create_timer(6.5).timeout
	await _place("radio")
	await _end_check("clocked_out")
	_restore_progress(was)


func test_own_name_on_a_kept_tag_is_handover() -> void:
	var was := _keep_progress(["ending_handover"])
	if not await start_shift(5):
		return
	Story.set_flag(&"run_dreamt_cassette", true)
	Story.set_flag(&"run_dreamt_tape", true)
	await _enter_room()
	await _place("cassette")
	await _write_kept("cassette", "水瀬ハル")
	check(Story.has(&"wrote_own_name"), "her own name on a kept tag is her own name")
	await _end_check("handover")
	_restore_progress(was)


## Every kept tag found: the list of the five names hangs at the foot of the stairs. Once read, the first
## time it reaches her it stops and lets her go (no catch counted).
func test_list_of_names_spares_her_once() -> void:
	if not await start_shift(5):
		return
	for id: String in LPDreamLinks.IDS:
		Story.set_flag(StringName("run_kept_%s" % id), true)
	await _enter_room()
	var list := lvl.find_child("KeptList", true, false) as Node3D
	check(list != null and list.visible, "the list of names hangs at the foot of the stairs")
	if list == null:
		return
	var look := lvl.find_child("KeptListLook", true, false) as Node3D
	await use(interactor(), list.get_node("Tag/Read"), look.global_position + Vector3(0, 0.05, 0))
	check(Story.has(&"kept_list_read"), "Haru reads it")
	var st := lvl.find_child("MazeStalker", true, false) as JHMazeStalker
	var start := lvl.find_child("MazeStart", true, false) as Node3D
	put(start.global_position + Vector3(0, 0.05, 0))
	await physics_frames(5)
	st.step_seconds = 0.25
	st.min_step_seconds = 0.25
	Story.set_flag(&"maze_hunt", true)
	player.rotation.y = 0.0 if not st.is_open(st.cell_of(player.global_position), 2) else PI
	await wait(func() -> bool: return Story.has(&"kept_spared") or Story.count(&"maze_caught") > 0, 30.0)
	check(Story.has(&"kept_spared"), "it reaches her, and stops")
	check(Story.count(&"maze_caught") == 0, "no catch is counted")
	st.step_seconds = 600.0
	st.min_step_seconds = 600.0
	await wait(func() -> bool: return bool(player.get(&"controls_enabled")), 10.0)
	check(bool(player.get(&"controls_enabled")), "she can move again")
	check(not Story.has(&"ending"), "and the night goes on")
	tree.current_scene.queue_free()
	await frames(3)
