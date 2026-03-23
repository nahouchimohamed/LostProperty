extends Node
## This game's extra developer keys (autoload "LPDevCommands"); they show in the F1 list of DevTools.
##   Ctrl+1 .. Ctrl+5   start that night at home (fresh run)
##   F12                skip the walk: go straight into the konbini, same night
##   Ctrl+T             back to the title screen


func _ready() -> void:
	for n in range(1, LPGame.LAST_NIGHT + 1):
		DevTools.add_command((KEY_0 + n) as Key, "start night %d at home" % n,
				func() -> void: _go(func() -> void: LPGame.start_night(get_tree(), n)), true)
	DevTools.add_command(KEY_F12, "skip to inside the konbini (this night)", _to_shop)
	DevTools.add_command(KEY_T, "title screen", func() -> void: _go(func() -> void: get_tree().change_scene_to_file(LPGame.TITLE)), true)


func _go(change: Callable) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	change.call()


func _to_shop() -> void:
	if Story.count(&"run_night") < 1:
		Story.set_flag(&"run_night", 1)
	_go(func() -> void: get_tree().change_scene_to_file(LPGame.NIGHT_WALK))
	await get_tree().scene_changed
	await get_tree().process_frame
	await get_tree().process_frame
	DevLaunch.place_player("Shot_Aisle")
