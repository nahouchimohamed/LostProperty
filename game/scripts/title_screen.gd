class_name LPTitleScreen
extends Node
## The title screen: a still of Yoake Mart at night behind the menu (New game / Continue / Nights /
## Settings / Credits / Quit). Nights reached before can be picked again.

const LPDreamLinks := preload("res://game/scripts/lp_dream_links.gd")

@export var menus_path: NodePath
@export var chapter_keys: Array[StringName] = [&"chapter_1", &"chapter_2", &"chapter_3", &"chapter_4", &"chapter_5"]


func _ready() -> void:
	var menus := get_node(menus_path) as JHMenus
	menus.new_game_requested.connect(func() -> void: LPGame.new_game(get_tree()))
	menus.chapter_requested.connect(func(i: int) -> void: LPGame.start_night(get_tree(), i + 1))
	var dreams := LPDreams.all().filter(func(d: LPDream) -> bool: return LPDreams.playable(d))
	var dream_keys: Array[StringName] = []
	var dream_open: Array[bool] = []
	for d: LPDream in dreams:
		dream_keys.append(LPDreamLinks.title_key(d))  # a mark once its true ending was seen
		dream_open.append(LPDreams.ever_seen(d))
	menus.extra_requested.connect(func(i: int) -> void: LPGame.replay_dream(get_tree(), dreams[i]))
	menus.show_title.call_deferred(chapter_keys, LPGame.nights_unlocked(), dream_keys, dream_open)


func _notification(what: int) -> void:
	# stop the title ambience before the window closes, so its sound is released cleanly
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		for p: Node in find_children("*", "AudioStreamPlayer", true, false):
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).stream = null
