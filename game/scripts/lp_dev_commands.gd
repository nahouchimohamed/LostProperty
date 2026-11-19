extends Node
## This game's extra developer keys (autoload "LPDevCommands"); they show in the F1 list of DevTools.
##   Ctrl+1 .. Ctrl+5   start that night at home (fresh run)
##   F12                skip the walk: go straight into the konbini, same night
##   Ctrl+T             back to the title screen
##   Ctrl+P             night 2: stand behind the till, the pale customer comes (also: -- --dev-pale)
##   Ctrl+M             night 5: at the top of the stairs down into the maze (also: -- --dev-maze)
##   Shift+1 .. Shift+5 the back alley on that night, at its mouth (nights 4-5 with the camcorder
##                      waiting or already taken); also: -- --dev-alley=N
##   Ctrl+D / B / H / K / J   the dreams: hospital tape / guard booth radio / old house watch / school
##                      cassette / forest binoculars, as if that thing was taken home on night 1
##                      (also: -- --dev-dream=tape|radio|watch|cassette|binoculars)
##   F4 / Shift+F4      in a dream: go to the next / previous scripted event, standing next to it
##                      (game/scripts/lp_dream_events.gd lists them in story order)

const DREAM_EVENTS := preload("res://game/scripts/lp_dream_events.gd")


func _ready() -> void:
	for n in range(1, LPGame.LAST_NIGHT + 1):
		DevTools.add_command((KEY_0 + n) as Key, "start night %d at home" % n,
				func() -> void: _go(func() -> void: LPGame.start_night(get_tree(), n)), true)
	DevTools.add_command(KEY_F12, "skip to inside the konbini (this night)", _to_shop)
	DevTools.add_command(KEY_T, "title screen", func() -> void: _go(func() -> void: get_tree().change_scene_to_file(LPGame.TITLE)), true)
	DevTools.add_command(KEY_P, "night 2: the pale customer at the till", _pale_now, true)
	DevTools.add_command(KEY_M, "night 5: the stairs down into the maze", _maze_now, true)
	for n in range(1, LPGame.LAST_NIGHT + 1):
		DevTools.add_command((KEY_0 + n) as Key, "the back alley on night %d" % n, func() -> void: _alley_now(n), false, true)
	DevTools.add_command(KEY_D, "dream: the hospital (the camcorder's owner)", func() -> void: _dream_now(&"tape"), true)
	DevTools.add_command(KEY_B, "dream: the guard booth (the radio's owner)", func() -> void: _dream_now(&"radio"), true)
	DevTools.add_command(KEY_H, "dream: the old house (the pocket watch's owner)", func() -> void: _dream_now(&"watch"), true)
	DevTools.add_command(KEY_K, "dream: the school (the cassette player's owner)", func() -> void: _dream_now(&"cassette"), true)
	DevTools.add_command(KEY_J, "dream: the shrine path (the omamori's owner)", func() -> void: _dream_now(&"binoculars"), true)
	DevTools.add_command(KEY_F4, "dream: next event (Shift+F4: previous)", func() -> void: _event_jump(1))
	DevTools.add_command(KEY_F4, "dream: previous event", func() -> void: _event_jump(-1), false, true)
	for a: String in OS.get_cmdline_user_args():
		if DevTools.enabled() and a.begins_with("--dev-alley="):
			_alley_now.call_deferred(int(a.trim_prefix("--dev-alley=")))
		if DevTools.enabled() and a.begins_with("--dev-dream="):
			_dream_now.call_deferred(StringName(a.trim_prefix("--dev-dream=")))
	if DevTools.enabled() and "--dev-pale" in OS.get_cmdline_user_args():
		_pale_now.call_deferred()
	if DevTools.enabled() and "--dev-maze" in OS.get_cmdline_user_args():
		_maze_now.call_deferred()


## In a dream: next to its next (or previous) scripted event, with what it needs set.
func _event_jump(step: int) -> void:
	get_tree().paused = false
	var line: String = await DREAM_EVENTS.jump(get_tree(), step)
	if line != "":
		DevTools.show_toast(line, 4.0)


func _go(change: Callable) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	change.call()


## Straight into a dream, as if Haru took that thing home after night 1 (clocking out leads on to night 2).
func _dream_now(id: StringName) -> void:
	Story.new_game()
	Story.set_flag(&"run_night", 2)
	for d: LPDream in LPDreams.all():
		if d.id == id:
			LPDreams.take(d)
			_go(func() -> void: get_tree().change_scene_to_file(d.scene))
			return


func _to_shop() -> void:
	if Story.count(&"run_night") < 1:
		Story.set_flag(&"run_night", 1)
	_go(func() -> void: get_tree().change_scene_to_file(LPGame.NIGHT_WALK))
	await get_tree().scene_changed
	await get_tree().process_frame
	await get_tree().process_frame
	DevLaunch.place_player("Shot_Aisle")


## Night 2, clocked in, standing behind the till with her back to the counter: turn round and she is there.
func _pale_now() -> void:
	Story.new_game()
	Story.set_flag(&"run_night", 2)
	_go(func() -> void: get_tree().change_scene_to_file(LPGame.NIGHT_WALK))
	await get_tree().scene_changed
	for i in 3:
		await get_tree().process_frame
	for f: StringName in [&"arrived", &"can_clock", &"clocked_in"]:
		Story.set_flag(f, true)
	DevLaunch.place_player("ClerkCounter")
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	if p != null:
		p.global_rotation.y = PI * 0.5  # facing the back table, away from the counter
	await get_tree().create_timer(1.0).timeout
	EventBus.event.emit(&"pale_arrive", {})
	DevTools.show_toast("the pale customer: turn round to the counter")


## Night 5, clocked in, standing at the top of the stairs behind the open Lost Property door.
func _maze_now() -> void:
	Story.new_game()
	Story.set_flag(&"run_night", 5)
	Story.add_count(&"run_calls_answered")  # (not the secret ending: the maze and its hunter are there)
	_go(func() -> void: get_tree().change_scene_to_file(LPGame.NIGHT_WALK))
	await get_tree().scene_changed
	for i in 3:
		await get_tree().process_frame
	# (Mr. Kuroda's call on the way in is skipped)
	for f: StringName in [&"arrived", &"can_clock", &"clocked_in", &"beat:n5_ring", &"beat:n5_call_lines", &"beat:arrive_n5"]:
		Story.set_flag(f, true)
	DevLaunch.place_player("Shot_LostRoom")
	DevTools.show_toast("night 5: the stairs go down into the maze")


## The back alley on night n, at its mouth facing in, the front door already locked. On night 5 Haru already has
## the camcorder (as if she took it on night 4).
func _alley_now(n: int) -> void:
	Story.new_game()
	Story.set_flag(&"run_night", n)
	if n >= 5:
		Story.set_flag(&"run_camcorder", true)
	_go(func() -> void: get_tree().change_scene_to_file(LPGame.NIGHT_WALK))
	await get_tree().scene_changed
	for i in 3:
		await get_tree().process_frame
	for f: StringName in [&"door_locked", &"sonoda_gone"]:
		Story.set_flag(f, true)
	DevLaunch.place_player("Shot_Alley")
	DevTools.show_toast("night %d: the back alley" % n)
