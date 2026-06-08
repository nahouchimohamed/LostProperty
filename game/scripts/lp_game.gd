class_name LPGame
extends RefCounted
## The shape of the whole game: five nights, each = the flat, the walk, the shift. Keeps which night
## it is in the run flag "run_night" (survives scene changes), sets that night's flags in a level
## ("night_N", and "night_ge_K" for every K up to N) and moves on between nights with a day card.

const LPDreamLinks := preload("res://game/scripts/lp_dream_links.gd")

const TITLE := "res://game/levels/title/title.tscn"
const APARTMENT := "res://game/levels/apartment/apartment.tscn"
const NIGHT_WALK := "res://game/levels/night_walk/night_walk.tscn"
const LAST_NIGHT := 5
## The day count since Aoi went missing on night 1 (49 = the last).
const FIRST_DAY := 45


static func night() -> int:
	return clampi(Story.count(&"run_night"), 1, LAST_NIGHT)


static func day() -> int:
	return FIRST_DAY + night() - 1


## Call right after Story.reset() in a level's _ready.
static func apply_night_flags() -> void:
	if Story.count(&"run_night") < 1:
		Story.set_flag(&"run_night", 1)
	var n := night()
	Story.set_flag(StringName("night_%d" % n), true)
	for k in range(1, n + 1):
		Story.set_flag(StringName("night_ge_%d" % k), true)


static func new_game(tree: SceneTree) -> void:
	Story.new_game()
	Story.set_flag(&"run_night", 1)
	tree.change_scene_to_file(APARTMENT)


## Start at a night from the title screen (nights already reached).
static func start_night(tree: SceneTree, n: int) -> void:
	Story.new_game()
	Story.set_flag(&"run_night", n)
	tree.change_scene_to_file(APARTMENT)


static func nights_unlocked() -> int:
	return clampi(int(SaveSystem.get_progress("nights_unlocked", 1)), 1, LAST_NIGHT)


## The shift is over. If Haru took a lost thing home, she sleeps and its owner's dream plays first
## (LPDreams); then a day card, then the next night at home.
static func finish_night(tree: SceneTree) -> void:
	var n := night() + 1
	Story.set_flag(&"run_night", n)
	SaveSystem.set_progress("nights_unlocked", maxi(nights_unlocked(), n))
	LPDreamLinks.clear_last()
	var d := LPDreams.taken()
	if d != null and d.scene != "" and not LPDreams.seen(d):
		var sleep := LPDayCard.new()
		sleep.next_scene = d.scene
		sleep.text = TranslationServer.translate(d.intro_key)
		sleep.seconds = 4.0
		tree.root.add_child(sleep)
		return
	_day_card(tree, n)


## A dream is over (its level calls this): Haru wakes, then the day card and the next night.
static func finish_dream(tree: SceneTree) -> void:
	var d := LPDreams.taken()
	if d != null:
		LPDreams.mark_seen(d)
		LPDreamLinks.dream_finished(d)
	LPDreams.clear_taken()
	var name_line := LPDreamLinks.day_line(d)
	if Story.has(&"run_dream_replay"):
		Story.new_game()
		tree.change_scene_to_file(TITLE)
		return
	if Story.has(&"run_home_dream"):
		# night 5: she dozed off at her desk before work; she wakes there and the night goes on
		Story.clear_flag(&"run_home_dream")
		Story.set_flag(&"run_home_dream_done", true)
		var card := LPDayCard.new()
		card.next_scene = APARTMENT
		card.text = TranslationServer.translate(&"dream_home_wake")
		if name_line != "":
			card.text += "\n\n" + name_line
		card.seconds = 3.5 if name_line == "" else 5.0
		tree.root.add_child(card)
		return
	_day_card(tree, night(), name_line)


## Replay a dream from the title's Dreams list; it goes back to the title at the end.
static func replay_dream(tree: SceneTree, d: LPDream) -> void:
	Story.new_game()
	Story.set_flag(&"run_night", 2)
	Story.set_flag(&"run_dream_replay", true)
	LPDreams.take(d)
	tree.change_scene_to_file(d.scene)


## Night 5 at home: Haru sits down with the last lost thing and falls asleep (LPHomeDream).
static func home_dream(tree: SceneTree, d: LPDream) -> void:
	LPDreams.take(d)
	Story.set_flag(&"run_home_dream", true)
	var sleep := LPDayCard.new()
	sleep.next_scene = d.scene
	sleep.text = TranslationServer.translate(d.intro_key)
	sleep.seconds = 4.0
	tree.root.add_child(sleep)


## `extra` = one more line under the day (the name of the dream's owner, when Haru found it).
static func _day_card(tree: SceneTree, n: int, extra: String = "") -> void:
	var card := LPDayCard.new()
	card.next_scene = APARTMENT
	card.text = "%d日目\n%s" % [FIRST_DAY + n - 1, TranslationServer.translate(StringName("day_card_%d" % n))]
	if extra != "":
		card.text += "\n\n" + extra
		card.seconds = 5.0
	tree.root.add_child(card)
