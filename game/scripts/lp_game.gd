class_name LPGame
extends RefCounted
## The shape of the whole game: five nights, each = the flat, the walk, the shift. Keeps which night
## it is in the run flag "run_night" (survives scene changes), sets that night's flags in a level
## ("night_N", and "night_ge_K" for every K up to N) and moves on between nights with a day card.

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


## The shift is over: a day card, then the next night at home.
static func finish_night(tree: SceneTree) -> void:
	var n := night() + 1
	Story.set_flag(&"run_night", n)
	SaveSystem.set_progress("nights_unlocked", maxi(nights_unlocked(), n))
	var card := LPDayCard.new()
	card.next_scene = APARTMENT
	card.text = "%d日目\n%s" % [FIRST_DAY + n - 1, TranslationServer.translate(StringName("day_card_%d" % n))]
	tree.root.add_child(card)
