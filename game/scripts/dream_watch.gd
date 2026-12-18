class_name LPDreamWatch
extends LPDreamLevel
## Dream "The Pocket Watch": Tanabe Isao's last night, a loop. The big clock in the corridor strikes three and
## he wakes by his futon again. Each loop he finds one thing the clock needs and brings it to the clock, which
## strikes and starts the night over, the house a little more wrong. Three acts:
##   ACT 1, the house
##   1 the hour hand (her kitchen drawer)        - she is only glimpsed; slippers; a black cat in the garden
##   2 the minute hand (behind their photograph)  - photos face down, a figure in the garden, the phone rings
##   ACT 2, the house goes wrong
##   3 her key (her suitcase at the end of a corridor suddenly sixteen metres longer, which ends at a shop's
##     Lost Property door; a hidden alcove of paper tags behind a photograph) - on the way back she follows
##     while he is not looking at her
##   4 her side of the screen, thirteen years ago: played as Fumiko. She packs her letter, calls him twice,
##     nobody comes; the screen opens a hand's width by itself and something tall is waiting in the corridor.
##     3:12.
##   5 the flood: her watch (the storeroom, under the mirror); the house knee-deep in water, she walks it
##     hunting (hide in the wardrobes); the mirror
##   ACT 3, 3:12
##   6 set the clock to 3:12: the lights blow, the cold one, and her screen to slide open (hold E) while the
##     cold one comes down the corridor whenever he looks away. Then her. Two endings: the true one (the kept
##     tag read and most of the papers found) shows the Custodian in the doorway behind her, its hands held behind its back like a clerk's.
## What the house looks like per loop is flag gates in the scene (watch_L<n>, watch_ge<n>); being caught starts
## the loop over (the clock strikes), keeping what he already found. Lines are keys in strings.csv.

@export var clock_path: NodePath
@export var clock_face: NodePath
@export var fumiko_path: NodePath
@export var hunter_path: NodePath
@export var spots_root: NodePath
@export var lore_path: NodePath
@export var cassette_path: NodePath
@export var phone_path: NodePath
@export var front_door: NodePath
@export var tea_cup_path: NodePath
@export var study_light: NodePath
@export var floaters: NodePath
@export var lost_door: NodePath
@export var alcove_light: NodePath
@export var custodian_glimpse: NodePath
@export var custodian_keeper: NodePath
@export var markers_root: NodePath
## Her pocket watch on her nightstand: shown in loop 4 and at the true ending.
@export var her_watch: NodePath
@export var lights: Array[NodePath] = []
## Per light (same order): its energy in loops 1..6.
@export var light_levels: Array = []
@export var ext_lights: Array[NodePath] = []
@export var tick_sound: AudioStream
@export var tock_sound: AudioStream
@export var bell_sound: AudioStream
@export var creak_sound: AudioStream
@export var step_sound: AudioStream
@export var knock_sound: AudioStream
@export var whisper: AudioStream
@export var crying: AudioStream
@export var sting: AudioStream
@export var sting_soft: AudioStream
@export var slam: AudioStream
@export var switch_sound: AudioStream
@export var ring_sound: AudioStream
@export var hum_sound: AudioStream
@export var mumble_sound: AudioStream
@export var mirror_sounds: Array[AudioStream] = []
@export var water_sound: AudioStream
@export var cat_sound: AudioStream
@export var kuroda_voice: AudioStream
@export var isao_grumble: AudioStream
@export var pop_sound: AudioStream
@export var big_sting: AudioStream
@export var flash_sounds: Array[AudioStream] = []
@export var slide_sound: AudioStream
@export var heart_sound: AudioStream
@export var phone_ring_far: AudioStream
## The stalker in loop 3: metres per second while unseen, and how close is caught.
@export var stalk_speed: float = 1.75
@export var stalk_catch: float = 1.25
## The cold one in loop 6, while he slides her screen open.
@export var gauntlet_speed: float = 1.45
## Papers and tapes to have found (with the kept tag) for the true ending.
@export var true_lore: int = 10

## How she kills (core JHKillSequence): she rises from the floor in front of him, her hands reach for him, cold
## (made by tools/build_dream_watch.gd from the shared watch_fumiko style).
const KILL := preload("res://game/data/kills/watch_tsukiya.tres")
const ITEM := {1: &"watch_has_hour", 2: &"watch_has_minute", 3: &"watch_has_key", 5: &"watch_has_watch"}
const LOOPS := 6
const SEEN_COS := 0.80  # about 37 degrees off the centre of the view still counts as looking at her
## Flags of loop 4 (her side) and of the end, cleared whenever a loop starts.
const LOOP_FLAGS := [&"watch_f_letter", &"watch_f_packed", &"watch_f_called1", &"watch_f_called2", &"watch_f_seen", &"watch_ajar",
	&"watch_gauntlet", &"watch_her_open", &"watch_true"]

var loop: int = 1
var clock: Node3D
var hour_hand: Node3D
var minute_hand: Node3D
var fumiko: Node3D
var hunter: Node3D
var lore: JHLoreReader
var spot: Dictionary = {}
var _light_nodes: Array[OmniLight3D] = []
var _ext: Array[OmniLight3D] = []
var _tick: AudioStreamPlayer3D
var _tick_t: float = 0.0
var _tock: bool = false
var _ticking: bool = true
var _done: Dictionary = {}  # one-shot moments of the current loop
var _f_mode: StringName = &""  # what the apparition is doing: peek, garden, corner, stalk, mirror, gaunt
var _f_timer: float = 0.0
var _look_t: float = 0.0
var _hum_t: float = 0.0
var _cry: AudioStreamPlayer3D
var _water: AudioStreamPlayer
var _hunter_last: Vector3
var _hunter_anim: StringName = &""
var _hand_spin: float = 0.0
var _flicker_t: float = 0.0
var _final_stage: int = 0  # loop 6: 0 clock not set, 1 setting, 2 the cold one, 3 screen open, 4 with her
var _float_t: float = 0.0
var _float_base: Dictionary = {}
var _glimpse: Node3D
var _keeper: Node3D


func _ready() -> void:
	super._ready()
	clock = get_node(clock_path) as Node3D
	for c: Node in clock.find_children("*", "MeshInstance3D", true, false):
		if String(c.name).ends_with("HourHand"):
			hour_hand = c as Node3D
		elif String(c.name).ends_with("MinuteHand"):
			minute_hand = c as Node3D
	fumiko = get_node(fumiko_path) as Node3D
	hunter = get_node(hunter_path) as Node3D
	lore = get_node(lore_path) as JHLoreReader
	_glimpse = get_node_or_null(custodian_glimpse) as Node3D
	_keeper = get_node_or_null(custodian_keeper) as Node3D
	for c: Node in get_node(spots_root).get_children():
		spot[c.name] = c
	for p: NodePath in lights:
		_light_nodes.append(get_node(p) as OmniLight3D)
	for p: NodePath in ext_lights:
		_ext.append(get_node(p) as OmniLight3D)
	var fl := get_node_or_null(floaters) as Node3D
	if fl != null:
		for c: Node in fl.get_children():
			_float_base[c] = (c as Node3D).position
	_tick = AudioStreamPlayer3D.new()
	_tick.bus = &"SFX"
	add_child(_tick)
	_tick.global_position = (get_node(clock_face) as Node3D).global_position
	_cry = AudioStreamPlayer3D.new()
	_cry.bus = &"SFX"
	_cry.stream = crying
	_cry.unit_size = 3.0
	_cry.volume_db = -6.0
	add_child(_cry)
	_cry.global_position = Vector3(3.6, 1.2, -7.0)
	_water = AudioStreamPlayer.new()
	_water.bus = &"SFX"
	_water.stream = water_sound
	_water.volume_db = -14.0
	add_child(_water)
	EventBus.event.connect(_on_event)
	lore.closed.connect(_on_lore_closed)
	_apply_loop(1)


func dream_ready() -> void:
	_wake_lines()


# ------------------------------------------------------------------------------------------------ loops

## Puts the house in the state of loop `n` (also used to start a loop over after a catch; `keep_item` keeps
## the loop's piece if he had already found it).
func _apply_loop(n: int, keep_item: bool = false) -> void:
	loop = n
	for i in range(1, LOOPS + 1):
		Story.clear_flag(StringName("watch_L%d" % i))
		if i >= 2:
			if n >= i:
				Story.set_flag(StringName("watch_ge%d" % i), true)
			else:
				Story.clear_flag(StringName("watch_ge%d" % i))
	Story.set_flag(StringName("watch_L%d" % n), true)
	if ITEM.has(n) and not keep_item:
		Story.clear_flag(ITEM[n])
	for f: StringName in LOOP_FLAGS:
		Story.clear_flag(f)
	_done.clear()
	_final_stage = 0
	# the sliding doors back where they stand at the start of a loop (his own shut, the others open)
	get_tree().call_group(&"watch_slider", &"reset_open")
	checkpoint = get_node(checkpoints_root).get_node("Loop%d" % n) as Node3D
	# the clock: no hands in loop 1, the hour hand from 2, both from 3 (and spinning until the end); thirteen
	# years ago (4) it is only a clock
	if hour_hand != null:
		hour_hand.visible = n >= 2
		hour_hand.rotation.z = 0.0
	if minute_hand != null:
		minute_hand.visible = n >= 3
		minute_hand.rotation.z = 0.0
	_ticking = true
	for i in _light_nodes.size():
		var lv: PackedFloat32Array = light_levels[i] if i < light_levels.size() else PackedFloat32Array([1, 1, 1, 1, 1, 1])
		_light_nodes[i].light_energy = lv[mini(n, lv.size()) - 1]
	for e: OmniLight3D in _ext:
		e.light_energy = 0.75
	var al := get_node_or_null(alcove_light) as OmniLight3D
	if al != null:
		al.light_energy = 0.35
	var cup := get_node_or_null(tea_cup_path) as Node3D
	if cup != null:
		cup.visible = n >= 2
	var hw := get_node_or_null(her_watch) as Node3D
	if hw != null:
		hw.visible = n == 4
	var amb := get_node_or_null("Sounds/Ambience") as AudioStreamPlayer
	if amb != null:
		amb.volume_db = -16.0
	# Fumiko
	_f_mode = &""
	_place_fumiko(&"Away")
	fumiko.visible = false
	if n == 2:
		_place_fumiko(&"Garden")
		_f_mode = &"garden"
	_hide_custodians()
	# the one who hunts, only in the flood
	hunter.visible = n == 5
	hunter.set(&"active", false)
	if n == 5:
		hunter.call(&"reset_to_start")
		_wake_hunter_later()
	var breath: AudioStream = hunter.get(&"breath_loop")
	for c: Node in hunter.get_children():
		var ap := c as AudioStreamPlayer3D
		if ap != null and ap.stream == breath and breath != null:
			if n == 5 and not ap.playing:
				ap.play()
			elif n != 5:
				ap.stop()
	if n == 5:
		_cry.play()
		_water.play()
	else:
		_cry.stop()
		_water.stop()
	# wading is slow; she (thirteen years ago, her head aching) cannot run
	player.walk_speed = 1.0 if n == 4 or n == 5 else 1.3
	player.sprint_speed = 0.0 if n == 4 else (1.5 if n == 5 else sprint_speed)
	hunter.set(&"patrol_speed", 0.5 if n == 5 else 0.6)
	hunter.set(&"investigate_speed", 0.8)
	hunter.set(&"chase_speed", 1.35)
	for c: Node in get_tree().get_nodes_in_group(&"hide_spot"):
		if c.has_method(&"force_out"):
			c.call(&"force_out")


func _wake_hunter_later() -> void:
	await get_tree().create_timer(9.0).timeout
	if loop == 5 and not _ended and hunter.visible:
		hunter.set(&"active", true)


func _wake_lines() -> void:
	hud.show_thought(StringName("watch_t_wake%d" % loop), 4.5)
	await get_tree().create_timer(5.0).timeout
	if _ended:
		return
	match loop:
		1:
			hud.show_objective(&"watch_obj_hour")
		2:
			hud.show_objective(&"watch_obj_minute")
		3:
			hud.show_objective(&"watch_obj_key")
		4:
			hud.show_objective(&"watch_obj_her_letter")
		5:
			hud.show_objective(&"watch_obj_watch")
			await get_tree().create_timer(5.5).timeout
			if loop == 5:
				hud.show_thought(&"watch_t_water", 3.5)
		6:
			hud.show_objective(&"watch_obj_final")


## The clock strikes three: lights stutter, black, the next loop, waking by the futon.
func _strike_to(next: int, look: bool = true) -> void:
	_busy = true
	player.controls_enabled = false
	if look:
		player.look_toward((get_node(clock_face) as Node3D).global_position, 0.9)
	for i in 3:
		_play_at(bell_sound, clock.global_position + Vector3(0, 1.8, 0), 4.0, 0.9)
		_stutter_lights()
		await get_tree().create_timer(1.5).timeout
	hud.fade_to(1.0, 1.0)
	await get_tree().create_timer(1.3).timeout
	_apply_loop(next)
	player.teleport_to(checkpoint.global_transform)
	player.set_pitch_deg(0.0)
	hud.show_card(tr(StringName("watch_card_%d" % next)), 2.6, 40)
	await get_tree().create_timer(4.6).timeout
	hud.fade_to(0.0, 2.2)
	await get_tree().create_timer(1.2).timeout
	player.controls_enabled = true
	_busy = false
	_wake_lines()


func _stutter_lights() -> void:
	for l: OmniLight3D in _light_nodes + _ext:
		var e := l.light_energy
		if e <= 0.01:
			continue
		var tw := create_tween()
		tw.tween_property(l, "light_energy", e * 0.1, 0.05)
		tw.tween_property(l, "light_energy", e, 0.12)
		tw.tween_property(l, "light_energy", e * 0.3, 0.05)
		tw.tween_property(l, "light_energy", e, 0.2)


## Caught: the same loop again from its checkpoint, keeping what he had found.
func on_retry() -> void:
	_play_at(bell_sound, clock.global_position + Vector3(0, 1.8, 0), 2.0, 0.9)
	match loop:
		3:
			var had := Story.has(&"watch_has_key")
			_apply_loop(3, had)
			if had:
				# back at the end of the long corridor, her key in his hand; she is waiting again
				checkpoint = get_node(checkpoints_root).get_node("Loop3b") as Node3D
				_done[&"stalk_armed"] = true
				for z: StringName in [&"w_ext1", &"w_ext2", &"w_ext3"]:
					_done[z] = true
				for e: OmniLight3D in _ext:
					e.light_energy = 0.0
				_rearm_stalk.call_deferred()
				return
		5:
			_apply_loop(5, Story.has(&"watch_has_watch"))
			if Story.has(&"watch_has_watch"):
				_done[&"mirror_done"] = true
				_retry_objective.call_deferred(&"watch_obj_watch_put")
				return
		6:
			if _final_stage >= 2:
				_apply_loop(6)
				_resume_gauntlet()
				return
			_apply_loop(6)
		_:
			_apply_loop(loop)
	_wake_lines.call_deferred()


func _rearm_stalk() -> void:
	await get_tree().create_timer(1.5).timeout
	hud.show_objective(&"watch_obj_key_put")
	_f_mode = &"stalk_wait"


func _retry_objective(key: StringName) -> void:
	await get_tree().create_timer(2.5).timeout
	hud.show_objective(key)


# ------------------------------------------------------------------------------------------------ events

func _on_event(id: StringName, _d: Dictionary) -> void:
	if _ended:
		return
	match id:
		&"watch_clock":
			_use_clock()
		&"watch_got_hour":
			hud.show_thought(&"watch_t_hour", 4.0)
			hud.show_objective(&"watch_obj_hour_put")
			_later_steps()
		&"watch_got_minute":
			hud.show_thought(&"watch_t_minute", 4.0)
			hud.show_objective(&"watch_obj_minute_put")
			_play_at(whisper, player.global_position + player.global_basis.z * 1.5 + Vector3(0, 1.5, 0), -10.0)
		&"watch_got_key":
			EventBus.event.emit(&"lore:letter", {})
		&"watch_got_watch":
			_mirror()
		&"watch_screen":
			hud.show_thought(&"watch_t_screen", 4.0)
			if loop >= 2 and _once(&"screen_knock"):
				await get_tree().create_timer(1.2).timeout
				_play_at(knock_sound, Vector3(1.3, 1.2, -6.95), -4.0, 0.8)
		&"watch_front":
			hud.show_thought(&"watch_t_front", 3.0)
		&"watch_phone":
			match loop:
				1, 4:
					hud.show_thought(&"watch_t_phone", 3.0)
				2:
					EventBus.event.emit(&"lore:machine1", {})
				3:
					EventBus.event.emit(&"lore:machine3", {})
				_:
					EventBus.event.emit(&"lore:machine2", {})
		&"watch_photo":
			_photo()
		&"watch_lp_door":
			_lost_door()
		&"watch_f_letter":
			hud.show_thought(&"watch_t_f_letter", 4.5)
			hud.show_objective(&"watch_obj_her_pack")
		&"watch_f_packed":
			_her_packed()
		&"watch_f_call":
			_her_call()
		&"watch_f_open":
			_her_open()
		&"watch_f_time":
			_her_time()
		&"watch_her_open_done":
			_screen_opened()
		_:
			var s := String(id)
			if s.begins_with("zone_enter:"):
				_zone(StringName(s.trim_prefix("zone_enter:")))
			elif s.begins_with("zone_exit:"):
				_zone_exit(StringName(s.trim_prefix("zone_exit:")))


func _once(k: StringName) -> bool:
	if _done.has(k):
		return false
	_done[k] = true
	return true


func _use_clock() -> void:
	if _busy:
		return
	match loop:
		1:
			if Story.has(&"watch_has_hour"):
				hud.show_thought(&"watch_t_hour_put", 3.0)
				_strike_to(2)
			else:
				hud.show_thought(&"watch_t_nohands", 3.0)
		2:
			if Story.has(&"watch_has_minute"):
				hud.show_thought(&"watch_t_minute_put", 3.0)
				_strike_to(3)
			else:
				hud.show_thought(&"watch_t_needminute", 3.0)
		3:
			if Story.has(&"watch_has_key"):
				hud.show_thought(&"watch_t_key_put", 3.0)
				_f_mode = &""
				fumiko.visible = false
				_strike_to(4)
			else:
				hud.show_thought(&"watch_t_locked", 3.0)
		5:
			if Story.has(&"watch_has_watch"):
				hunter.set(&"active", false)
				_strike_to(6)
			else:
				hud.show_thought(&"watch_t_needwatch", 3.0)
		6:
			_set_the_clock()


func _on_lore_closed(id: StringName) -> void:
	if id == &"letter" and loop == 3 and _once(&"stalk_armed"):
		hud.show_thought(&"watch_t_key", 3.5)
		checkpoint = get_node(checkpoints_root).get_node("Loop3b") as Node3D
		await get_tree().create_timer(2.5).timeout
		hud.show_objective(&"watch_obj_key_put")
		_f_mode = &"stalk_wait"
	elif id == &"kept":
		hud.show_thought(&"watch_t_kept", 4.0)
	elif id == &"machine3" and loop == 3 and _once(&"k_after"):
		await get_tree().create_timer(0.8).timeout
		hud.show_thought(&"watch_t_kuroda", 3.5)


func _zone(z: StringName) -> void:
	match z:
		&"w_corr_mid":
			if loop == 1 and _once(&"peek"):
				_peek()
			elif (loop == 2 or loop == 3) and _once(&"ring"):
				_ring()
		&"w_fdoor":
			if loop <= 3 and _once(&"call"):
				_play_at(step_sound, Vector3(2.4, 0.1, -7.0), -10.0)
				await get_tree().create_timer(0.8).timeout
				_play_at(step_sound, Vector3(2.0, 0.1, -6.9), -8.0)
				await get_tree().create_timer(0.6).timeout
				_say([&"watch_f_call1", &"watch_f_call2", &"watch_f_call3"][loop - 1], Vector3(1.4, 1.3, -6.95))
		&"w_north":
			if loop == 1 and _once(&"cat"):
				_play_at(cat_sound, Vector3(1.4, 0.4, -11.6), -6.0)
				await get_tree().create_timer(1.0).timeout
				hud.show_thought(&"watch_t_cat", 4.0)
		&"w_living":
			if loop == 1 and _done.has(&"left_living") and _once(&"tea"):
				hud.show_thought(&"watch_t_tea", 3.5)
			elif loop == 2 and _once(&"photos"):
				hud.show_thought(&"watch_t_photos", 3.5)
		&"w_study":
			if loop == 1 and _once(&"study_steps"):
				_steps_in_corridor()
		&"w_genkan":
			if loop == 2 and _once(&"knock"):
				var door := get_node(front_door) as Node3D
				for i in 3:
					_play_at(knock_sound, door.global_position + Vector3(0, 1.3, 0), 0.0)
					await get_tree().create_timer(0.9).timeout
				hud.show_thought(&"watch_t_knock", 3.0)
			elif loop == 1 and _once(&"news"):
				hud.show_thought(&"watch_t_news", 3.5)
		&"w_ext1", &"w_ext2", &"w_ext3":
			if loop == 3:
				var i := int(String(z).right(1))
				if _once(z):
					_light_out(i - 1)
					if i == 1:
						hud.show_thought(&"watch_t_longer", 3.0)
						_light_off_house(0)
						await get_tree().create_timer(4.0).timeout
						if loop == 3 and not Story.has(&"watch_alcove"):
							hud.show_thought(&"watch_t_ext_photos", 3.5)
					if i == 2:
						_play_at(knock_sound, player.global_position + Vector3(-1.0, 1.4, 1.5), -6.0, 0.7)
					if i == 3:
						hud.show_thought(&"watch_t_shopdoor", 3.5)
		&"w_alcove":
			if loop == 3 and _once(&"alcove"):
				hud.show_thought(&"watch_t_alcove", 4.0)
		&"w_store":
			if loop == 5 and _once(&"slam"):
				_play_at(slam, Vector3(-3.5, 1.2, 5.0), -2.0)
		&"w_fumiko":
			if loop == 5 and _once(&"crying"):
				hud.show_thought(&"watch_t_crying", 3.5)
			if loop == 6 and _final_stage == 3:
				_meet_her()
		&"w_gap":
			if loop == 4 and Story.has(&"watch_ajar") and _once(&"gap"):
				_gap_look()


func _zone_exit(z: StringName) -> void:
	if z == &"w_living" and loop == 1 and not _done.has(&"left_living"):
		_done[&"left_living"] = true
		var cup := get_node_or_null(tea_cup_path) as Node3D
		if cup != null:
			cup.visible = true


# ------------------------------------------------------------------------------------------------ scares

func _place_fumiko(where: StringName) -> void:
	var m := spot.get(where) as Node3D
	if m == null:
		return
	fumiko.global_transform = m.global_transform
	fumiko.visible = where != &"Away"
	_set_anim(fumiko, &"Oidle", 1.0)


func _set_anim(who: Node3D, a: StringName, speed: float = 1.0) -> void:
	# her body has no clips: its ghost glide (core JHGhostGlide) only takes the speed (0 = frozen as she is)
	for g: Node in who.find_children("GhostGlide", "SkeletonModifier3D", true, false):
		g.set(&"time_scale", speed)
	var aps := who.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		return
	var ap := aps[0] as AnimationPlayer
	ap.speed_scale = speed
	if ap.current_animation != String(a) and ap.has_animation(a):
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		ap.play(a, 0.25)


## Loop 1: she leans out of the kitchen doorway and is gone.
func _peek() -> void:
	_place_fumiko(&"PeekKitchen")
	_f_mode = &"peek"
	_play_at(creak_sound, fumiko.global_position + Vector3(0, 0.3, 0), -6.0)
	await get_tree().create_timer(1.1).timeout
	if _f_mode == &"peek":
		_place_fumiko(&"Away")
		_f_mode = &""
		hud.show_thought(&"watch_t_peek", 2.0)


## Loop 1: slippers in the corridor while he is in the study.
func _steps_in_corridor() -> void:
	await get_tree().create_timer(2.5).timeout
	for i in 6:
		if loop != 1:
			return
		_play_at(step_sound, Vector3(0.0, 0.1, -4.0 + i * 1.1), -9.0, 0.9)
		await get_tree().create_timer(0.75).timeout
	hud.show_thought(&"watch_t_steps", 3.0)


## The hour hand taken: a creak in the corridor behind him.
func _later_steps() -> void:
	await get_tree().create_timer(3.0).timeout
	_play_at(creak_sound, Vector3(0, 0.2, -1.0), -8.0, 0.8)


func _ring() -> void:
	hud.show_thought(&"watch_t_phone", 3.0)
	var ph := get_node(phone_path) as Node3D
	var l := loop
	for i in 3:
		if loop != l:
			return
		_play_at(ring_sound, ph.global_position, -2.0)
		await get_tree().create_timer(3.0).timeout


func _light_out(i: int) -> void:
	if i < 0 or i >= _ext.size():
		return
	var l := _ext[i]
	if l.light_energy > 0.0:
		_play_at(switch_sound, l.global_position, -4.0)
		l.light_energy = 0.0


func _light_off_house(i: int) -> void:
	if i < _light_nodes.size():
		_light_nodes[i].light_energy = 0.0


func _say(key: StringName, at: Vector3, speaker: StringName = &"watch_speaker_fumiko", voice: AudioStream = null,
		style: JHDialogueLine.Style = JHDialogueLine.Style.SPEECH) -> void:
	var l := JHDialogueLine.new()
	l.style = style
	l.speaker_key = speaker
	l.text_key = key
	l.duration = 3.2
	hud.queue_line(l)
	_play_at(voice if voice != null else mumble_sound, at, -6.0, 0.85)


## Loop 3: the fourth photograph is of him, asleep; the panel beside it slides away.
func _photo() -> void:
	hud.show_thought(&"watch_t_photo", 4.0)
	await get_tree().create_timer(1.4).timeout
	_play_at(slide_sound, Vector3(0.9, 1.0, -18.75), -4.0, 0.8)
	await get_tree().create_timer(3.0).timeout
	hud.show_thought(&"watch_t_panel", 3.0)


## Loop 3: the Lost Property door at the end of the long corridor. Something knocks back; a phone rings
## behind it; the manager's voice through the door.
func _lost_door() -> void:
	if not _once(&"lp_door"):
		hud.show_thought(&"watch_t_lp_again", 3.0)
		return
	var door := get_node(lost_door) as Node3D
	var at := door.global_position + Vector3(0, 1.3, -0.4)
	hud.show_thought(&"watch_t_lp", 3.0)
	await get_tree().create_timer(1.6).timeout
	for i in 3:
		_play_at(knock_sound, at, -2.0, 0.75)
		await get_tree().create_timer(0.7).timeout
	await get_tree().create_timer(1.0).timeout
	for i in 2:
		_play_at(phone_ring_far, at + Vector3(0, 0, -1.0), -10.0)
		await get_tree().create_timer(3.0).timeout
	_say(&"watch_k_door1", at, &"watch_speaker_door", kuroda_voice, JHDialogueLine.Style.PHONE)
	await get_tree().create_timer(3.6).timeout
	_say(&"watch_k_door2", at, &"watch_speaker_door", kuroda_voice, JHDialogueLine.Style.PHONE)


## Loop 5: she is behind him in the mirror. He turns: she is there, for a moment.
func _mirror() -> void:
	hud.show_thought(&"watch_t_watch", 3.0)
	if _done.has(&"mirror_done"):
		return
	hunter.set(&"active", false)
	await get_tree().create_timer(1.6).timeout
	_play_at(sting_soft, player.global_position + Vector3(0, 1.5, 0), -4.0)
	hud.show_thought(&"watch_t_mirror", 3.0)
	var back := -player.global_basis.z
	back.y = 0.0
	back = back.normalized()
	# behind him, facing his back
	fumiko.global_position = player.global_position - back * 1.1
	fumiko.global_position.y = 0.0
	fumiko.look_at(player.global_position + Vector3(0, 0.0, 0), Vector3.UP, true)
	fumiko.visible = true
	_set_anim(fumiko, &"Oidle", 0.0)
	_f_mode = &"mirror"
	_f_timer = 5.0


func _mirror_hit() -> void:
	_f_mode = &""
	_done[&"mirror_done"] = true
	JHJumpscare.hit(self, mirror_sounds, 3.0, 0.8)
	await get_tree().create_timer(0.35).timeout
	fumiko.visible = false
	_place_fumiko(&"Away")
	await get_tree().create_timer(2.0).timeout
	hud.show_objective(&"watch_obj_watch_put")
	if loop == 5:
		hunter.set(&"active", true)
		hunter.call(&"hear", player.global_position)


# ------------------------------------------------------------------------------------------------ loop 4: her side

func _head_pain(strength: float = 0.5) -> void:
	_play_at(heart_sound, player.global_position + Vector3(0, 1.5, 0), -8.0, 0.8)
	hud.fade_to(strength, 0.12)
	await get_tree().create_timer(0.25).timeout
	hud.fade_to(0.0, 1.4)


func _her_packed() -> void:
	hud.show_thought(&"watch_t_f_packed", 4.0)
	await get_tree().create_timer(4.5).timeout
	if loop != 4:
		return
	_head_pain(0.55)
	hud.show_thought(&"watch_t_f_pain", 3.5)
	await get_tree().create_timer(3.0).timeout
	hud.show_objective(&"watch_obj_her_call")


func _her_call() -> void:
	if _busy:
		return
	var mouth := player.global_position + Vector3(0, 1.4, 0)
	if not Story.has(&"watch_f_called1"):
		Story.set_flag(&"watch_f_called1", true)
		_busy = true
		_say(&"watch_f_call1", mouth)
		await get_tree().create_timer(3.4).timeout
		# his room, far down the corridor: a futon turning over, a grumble
		_play_at(creak_sound, Vector3(3.6, 0.3, 6.4), -2.0, 0.7)
		await get_tree().create_timer(0.9).timeout
		_play_at(isao_grumble, Vector3(3.6, 0.6, 6.4), 0.0, 0.7)
		await get_tree().create_timer(1.6).timeout
		hud.show_thought(&"watch_t_f_turned", 4.0)
		_busy = false
		await get_tree().create_timer(4.0).timeout
		hud.show_objective(&"watch_obj_her_call2")
		return
	Story.set_flag(&"watch_f_called2", true)
	_busy = true
	_say(&"watch_f_call2", mouth)
	_head_pain(0.6)
	await get_tree().create_timer(3.6).timeout
	for i in 3:
		_play_at(bell_sound, clock.global_position + Vector3(0, 1.8, 0), 0.0, 0.9)
		await get_tree().create_timer(1.5).timeout
	hud.show_thought(&"watch_t_f_nobody", 4.0)
	_busy = false
	await get_tree().create_timer(3.0).timeout
	hud.show_objective(&"watch_obj_her_go")


func _her_open() -> void:
	if _done.has(&"her_open"):
		return
	_done[&"her_open"] = true
	hud.show_thought(&"watch_t_f_weak", 3.5)
	_head_pain(0.45)
	await get_tree().create_timer(3.6).timeout
	if loop != 4:
		return
	# it opens by itself, a hand's width; something is standing in the corridor
	_place_custodian(_glimpse, &"CustodianGlimpseAt")
	Story.set_flag(&"watch_ajar", true)
	_play_at(slide_sound, Vector3(1.2, 1.0, -6.6), -6.0, 0.9)
	await get_tree().create_timer(1.0).timeout
	hud.show_thought(&"watch_t_f_ajar", 3.0)
	await get_tree().create_timer(2.0).timeout
	hud.show_objective(&"watch_obj_her_gap")


func _gap_look() -> void:
	_busy = true
	player.controls_enabled = false
	var mk := get_node(markers_root).get_node("GapLook") as Node3D
	player.look_toward(mk.global_position, 1.0)
	await get_tree().create_timer(1.1).timeout
	_play_at(sting_soft, mk.global_position, -6.0)
	hud.show_thought(&"watch_t_f_tall", 4.5)
	await get_tree().create_timer(1.2).timeout
	_fold(_glimpse, 2.5)
	await get_tree().create_timer(3.6).timeout
	_play_at(slide_sound, Vector3(1.2, 1.0, -6.6), -4.0, 1.1)
	Story.clear_flag(&"watch_ajar")
	await get_tree().create_timer(0.5).timeout
	_hide_custodians()
	Story.set_flag(&"watch_f_seen", true)
	player.controls_enabled = true
	_busy = false
	_head_pain(0.6)
	hud.show_thought(&"watch_t_f_sit", 4.5)
	await get_tree().create_timer(4.0).timeout
	hud.show_objective(&"watch_obj_her_time")


## Her watch: twelve minutes past three. The ticking stops. Then the clock strikes for him again.
func _her_time() -> void:
	if _busy or _done.has(&"her_time"):
		return
	_done[&"her_time"] = true
	_busy = true
	player.controls_enabled = false
	hud.show_thought(&"watch_t_f_time", 4.0)
	await get_tree().create_timer(2.5).timeout
	_ticking = false
	_play_at(heart_sound, player.global_position + Vector3(0, 1.5, 0), -4.0, 0.6)
	hud.fade_to(1.0, 3.5)
	await get_tree().create_timer(4.0).timeout
	hud.show_card(tr(&"watch_card_312"), 2.6, 40)
	await get_tree().create_timer(3.4).timeout
	_busy = false
	_strike_to(5, false)


# ------------------------------------------------------------------------------------------------ loop 6: 3:12

## Set the hands to 3:12; the ticking stops; she calls; the lights blow; the cold one.
func _set_the_clock() -> void:
	if _final_stage != 0:
		return
	_final_stage = 1
	player.controls_enabled = false
	player.look_toward((get_node(clock_face) as Node3D).global_position, 0.8)
	_hands_312(2.5)
	await get_tree().create_timer(2.7).timeout
	_ticking = false
	hud.show_thought(&"watch_t_final", 4.0)
	var amb := get_node_or_null("Sounds/Ambience") as AudioStreamPlayer
	if amb != null:
		create_tween().tween_property(amb, "volume_db", -40.0, 3.0)
	await get_tree().create_timer(3.0).timeout
	# her first call, from behind her screen
	_say(&"watch_f_call1", Vector3(2.4, 1.3, -6.9))
	await get_tree().create_timer(3.4).timeout
	hud.show_thought(&"watch_t_first_call", 3.5)
	await get_tree().create_timer(2.0).timeout
	await _blowout()
	_start_gauntlet()


func _hands_312(sec: float) -> void:
	var tw := create_tween().set_parallel(true)
	if hour_hand != null:
		tw.tween_property(hour_hand, "rotation:z", -deg_to_rad(138.0), maxf(sec, 0.01)).set_trans(Tween.TRANS_SINE)
	if minute_hand != null:
		tw.tween_property(minute_hand, "rotation:z", -deg_to_rad(209.0), maxf(sec, 0.01)).set_trans(Tween.TRANS_SINE)


## The bulbs pop one by one from the front door towards him; in the dark, one flash, and the cold one is
## right in front of him.
func _blowout() -> void:
	var order: Array[OmniLight3D] = _light_nodes.duplicate()
	order.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool: return a.global_position.z > b.global_position.z)
	for l: OmniLight3D in order:
		if l.light_energy > 0.01:
			_play_at(pop_sound, l.global_position, -2.0, randf_range(0.8, 1.1))
			l.light_energy = 0.0
			await get_tree().create_timer(0.22).timeout
	await get_tree().create_timer(1.4).timeout
	var fwd := -player.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	fumiko.global_position = player.global_position + fwd * 0.95
	fumiko.global_position.y = 0.0
	fumiko.look_at(player.global_position, Vector3.UP, true)
	fumiko.visible = true
	_set_anim(fumiko, &"Oidle", 0.0)
	var flash := _light_nodes[2] if _light_nodes.size() > 2 else null  # the bulb by the clock
	if flash != null:
		flash.light_energy = 2.2
	player.look_toward(fumiko.global_position + Vector3(0, 1.35, 0), 0.08)
	JHJumpscare.hit(self, flash_sounds, 4.0, 0.9)
	await get_tree().create_timer(0.3).timeout
	if flash != null:
		flash.light_energy = 0.0
	_place_fumiko(&"Away")
	await get_tree().create_timer(1.6).timeout
	if flash != null:
		flash.light_energy = 0.22
	if _light_nodes.size() > 0:
		_light_nodes[0].light_energy = 0.14  # the far north bulb, barely
	player.controls_enabled = true
	hud.show_thought(&"watch_t_not_her", 3.5)
	await get_tree().create_timer(3.0).timeout


func _start_gauntlet() -> void:
	if _ended or loop != 6:
		return
	_final_stage = 2
	checkpoint = get_node(checkpoints_root).get_node("Loop6b") as Node3D
	_say(&"watch_f_call2", Vector3(2.4, 1.3, -6.9))
	Story.set_flag(&"watch_gauntlet", true)
	_blood_runs()
	await get_tree().create_timer(3.0).timeout
	hud.show_objective(&"watch_obj_gauntlet")
	_place_fumiko(&"Genkan")
	_f_mode = &"gaunt"
	_f_timer = 0.0
	_play_at(whisper, fumiko.global_position + Vector3(0, 1.3, 0), -4.0)
	await get_tree().create_timer(3.5).timeout
	hud.show_thought(&"watch_t_gauntlet", 4.0)


## Caught by the cold one: by the clock again, the hands at 3:12, the lights out, the screen shut.
func _resume_gauntlet() -> void:
	_final_stage = 2
	checkpoint = get_node(checkpoints_root).get_node("Loop6b") as Node3D
	_ticking = false
	_hands_312(0.0)
	for l: OmniLight3D in _light_nodes:
		l.light_energy = 0.0
	if _light_nodes.size() > 2:
		_light_nodes[2].light_energy = 0.22
		_light_nodes[0].light_energy = 0.14
	var amb := get_node_or_null("Sounds/Ambience") as AudioStreamPlayer
	if amb != null:
		amb.volume_db = -40.0
	var hold := get_node_or_null("Props/FumikoRoom/ScreenClosed/ScreenUse/ScreenHold")
	if hold != null:
		hold.set(&"kept_progress", 0.0)
	Story.set_flag(&"watch_gauntlet", true)
	_blood_runs()
	_gauntlet_again.call_deferred()


func _gauntlet_again() -> void:
	await get_tree().create_timer(2.0).timeout
	if loop != 6 or _final_stage != 2:
		return
	hud.show_objective(&"watch_obj_gauntlet")
	await get_tree().create_timer(2.0).timeout
	if loop != 6 or _final_stage != 2:
		return
	_place_fumiko(&"Genkan")
	_play_at(whisper, fumiko.global_position + Vector3(0, 1.3, 0), -4.0)
	_f_mode = &"gaunt"


func _screen_opened() -> void:
	if loop != 6 or _final_stage != 2:
		return
	_final_stage = 3
	_f_mode = &""
	Story.clear_flag(&"watch_gauntlet")
	Story.set_flag(&"watch_her_open", true)
	_play_at(whisper, fumiko.global_position + Vector3(0, 1.3, 0), -10.0, 0.8)
	_place_fumiko(&"Final")
	_play_at(sting_soft, Vector3(3.0, 1.3, -7.0), -12.0)
	# her lamp is lit; so is the bulb outside her door
	for i in _light_nodes.size():
		var lv: PackedFloat32Array = light_levels[i]
		if lv.size() >= 6 and lv[3] > 0.7 and lv[0] < 0.01:
			_light_nodes[i].light_energy = 0.6
	if _light_nodes.size() > 0:
		_light_nodes[0].light_energy = 0.35
	hud.show_objective(&"watch_obj_room")
	await get_tree().create_timer(1.5).timeout
	hud.show_thought(&"watch_t_go", 3.0)


func _meet_her() -> void:
	_final_stage = 4
	player.controls_enabled = false
	var head := fumiko.global_position + Vector3(0, 1.35, 0)
	player.look_toward(head, 1.4)
	await get_tree().create_timer(1.6).timeout
	var tw := create_tween()
	var d := player.global_position - fumiko.global_position
	tw.tween_property(fumiko, "rotation:y", atan2(d.x, d.z), 1.6).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(1.8).timeout
	_say(&"watch_f_final", head)
	await get_tree().create_timer(3.5).timeout
	if true_ready():
		await _true_end()
	else:
		end_dream(&"dream_watch_outro")


## The true ending needs the kept tag read and most of the papers and tapes found.
func true_ready() -> bool:
	return Story.has(&"run_kept_watch") and lore.found_count() >= true_lore


## The wall behind her is a doorway now. The tall one stands in it, waiting like a clerk. His watch on her
## nightstand, a paper tag tied to it.
func _true_end() -> void:
	var head := fumiko.global_position + Vector3(0, 1.35, 0)
	_say(&"watch_f_true1", head)
	var tw := create_tween()
	tw.tween_property(fumiko, "rotation:y", fumiko.rotation.y + PI * 0.6, 2.0).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(2.4).timeout
	Story.set_flag(&"watch_true", true)
	var hw := get_node_or_null(her_watch) as Node3D
	if hw != null:
		hw.visible = true
	_play_at(slide_sound, Vector3(6.0, 1.0, -6.75), -2.0, 0.7)
	_place_custodian(_keeper, &"CustodianKeeperAt")
	player.look_toward(_keeper.global_position + Vector3(0, 2.0, 0), 1.6)
	await get_tree().create_timer(1.8).timeout
	_play_at(sting_soft, _keeper.global_position + Vector3(0, 2.0, 0), -6.0, 0.8)
	_fold(_keeper, 3.0)
	hud.show_thought(&"watch_t_true1", 5.0)
	await get_tree().create_timer(5.0).timeout
	_say(&"watch_f_true2", head)
	await get_tree().create_timer(3.8).timeout
	hud.fade_to(1.0, 1.6)
	await get_tree().create_timer(1.8).timeout
	var mk := get_node(markers_root)
	var stand := mk.get_node("TrueStand") as Node3D
	player.teleport_to(stand.global_transform)
	player.look_toward((mk.get_node("TrueLook") as Node3D).global_position, 0.05)
	_place_fumiko(&"Away")
	_hide_custodians()
	await get_tree().create_timer(0.3).timeout
	hud.fade_to(0.0, 1.8)
	await get_tree().create_timer(2.0).timeout
	hud.show_thought(&"watch_t_true2", 4.0)
	await get_tree().create_timer(4.5).timeout
	Story.set_flag(&"run_true_watch", true)
	end_dream(&"dream_watch_outro_true")


func _place_custodian(c: Node3D, marker: StringName) -> void:
	if c == null:
		return
	var m := get_node(markers_root).get_node(String(marker)) as Node3D
	c.global_transform = m.global_transform
	c.visible = true
	var f := c.find_child("Fold", true, false) as SkeletonModifier3D
	if f != null:
		f.influence = 0.0
	var tg := c.get_node_or_null("Tags") as Node3D
	if tg != null:
		tg.visible = false


func _hide_custodians() -> void:
	for c: Node3D in [_glimpse, _keeper]:
		if c != null:
			c.global_position = Vector3(0, -30.0, 0)
			c.visible = false


## It waits like a clerk (The Wrapped's own watchful idle: hands held behind its back); the tags it keeps
## show, hanging from its hands. (A "Fold" pose modifier, if a body has one, is still faded in.)
func _fold(c: Node3D, sec: float) -> void:
	if c == null:
		return
	var f := c.find_child("Fold", true, false) as SkeletonModifier3D
	if f != null:
		create_tween().tween_property(f, "influence", 1.0, sec).set_trans(Tween.TRANS_SINE)
	var tg := c.get_node_or_null("Tags") as Node3D
	if tg != null:
		get_tree().create_timer(sec * 0.8).timeout.connect(func() -> void: tg.visible = true)


# ------------------------------------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if _ended:
		return
	_clock_tick(delta)
	if loop == 5:
		_animate_hunter(delta)
		_flicker(delta)
		_bob(delta)
	if (loop == 3 or loop == 5) and minute_hand != null and _final_stage == 0:
		_hand_spin += delta
		minute_hand.rotation.z = -_hand_spin * (0.6 if loop == 3 else 1.4)
		hour_hand.rotation.z = -_hand_spin * 0.05
	if loop == 2:
		_tape_by_itself(delta)
	if _busy or lore.is_open():
		return
	match _f_mode:
		&"garden":
			_tick_garden(delta)
		&"corner":
			_tick_corner(delta)
		&"stalk_wait":
			if player.global_position.z > -21.0 and not _looking_at(spot[&"ExtEnd"].global_position + Vector3(0, 1.2, 0)):
				_place_fumiko(&"ExtEnd")
				_f_mode = &"stalk"
				hud.show_thought(&"watch_t_behind", 3.0)
				_play_at(whisper, fumiko.global_position + Vector3(0, 1.3, 0), -8.0)
		&"stalk":
			_tick_stalk(delta, stalk_speed)
		&"gaunt":
			_tick_stalk(delta, gauntlet_speed)
		&"mirror":
			_f_timer -= delta
			if _looking_at(fumiko.global_position + Vector3(0, 1.2, 0)):
				_mirror_hit()
			elif _f_timer <= 0.0:
				_f_mode = &""
				_done[&"mirror_done"] = true
				_place_fumiko(&"Away")
				_play_at(whisper, player.global_position + Vector3(0, 1.5, 0), -8.0)
				hud.show_objective(&"watch_obj_watch_put")
				hunter.set(&"active", true)


func _clock_tick(delta: float) -> void:
	if not _ticking:
		return
	_tick_t -= delta
	if _tick_t > 0.0:
		return
	var interval := [1.0, 1.0, 0.9, 1.0, 0.75, 0.7][loop - 1] as float
	_tick_t = interval
	_tock = not _tock
	_tick.stream = tock_sound if _tock else tick_sound
	var k := 2 if loop == 4 else loop
	_tick.unit_size = 3.0 + k * 1.4
	_tick.volume_db = -14.0 + k * 2.5
	_tick.pitch_scale = 0.55 if _tock else 0.62
	_tick.play()


func _looking_at(p: Vector3, cos_limit: float = SEEN_COS) -> bool:
	var cam := player.camera
	var to := p - cam.global_position
	if to.length() > 30.0:
		return false
	if (-cam.global_basis.z).dot(to.normalized()) < cos_limit:
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, p, 1)
	q.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Loop 2: the figure in the garden stays while he keeps away from the glass; then she is in the corner.
func _tick_garden(delta: float) -> void:
	var head := fumiko.global_position + Vector3(0, 1.3, 0)
	if _looking_at(head, 0.9) and _once(&"garden_seen"):
		hud.show_thought(&"watch_t_garden", 3.0)
		_play_at(sting_soft, player.global_position + Vector3(0, 1.6, 0), -12.0)
	if player.global_position.z < -6.5 or (_done.has(&"garden_seen") and not _looking_at(head, 0.5)):
		_look_t += delta
	if player.global_position.z < -7.5 or _look_t > 6.0:
		_look_t = 0.0
		_place_fumiko(&"Away")
		_play_at(whisper, Vector3(0, 1.5, -10.5), -12.0)
		_f_mode = &"corner_wait"
		await get_tree().create_timer(4.0).timeout
		if loop == 2 and _f_mode == &"corner_wait" and not Story.has(&"in_zone:w_living"):
			_place_fumiko(&"Corner")
			_f_mode = &"corner"


func _tick_corner(delta: float) -> void:
	var head := fumiko.global_position + Vector3(0, 1.3, 0)
	if _looking_at(head, 0.92):
		_look_t += delta
		if _once(&"corner_seen"):
			hud.show_thought(&"watch_t_corner", 3.5)
	var near := player.global_position.distance_to(fumiko.global_position) < 2.3
	if near or _look_t > 3.0:
		_look_t = 0.0
		_f_mode = &""
		_play_at(whisper, head, -6.0)
		_stutter_lights()
		await get_tree().create_timer(0.08).timeout
		_place_fumiko(&"Away")


## Loops 3 and 6: she comes down the corridor only while he is not looking at her.
func _tick_stalk(delta: float, speed: float) -> void:
	var head := fumiko.global_position + Vector3(0, 1.2, 0)
	var seen := _looking_at(head, 0.78)
	var pp := player.global_position
	var target := Vector3(clampf(pp.x, -0.45, 0.45), 0.0, pp.z)
	var to := target - fumiko.global_position
	to.y = 0.0
	var d := Vector2(pp.x - fumiko.global_position.x, pp.z - fumiko.global_position.z).length()
	if d < stalk_catch:
		_f_mode = &""
		catch_by(fumiko, KILL)
		return
	if seen:
		_set_anim(fumiko, &"Owalk", 0.0)  # frozen mid-step
		return
	if to.length() > 0.05:
		var step := minf(speed * delta, to.length())
		fumiko.global_position += to.normalized() * step
		fumiko.rotation.y = atan2(to.x, to.z)
		_set_anim(fumiko, &"Owalk", 1.2)
	_f_timer -= delta
	if _f_timer <= 0.0:
		_f_timer = 0.85
		_play_at(step_sound, fumiko.global_position + Vector3(0, 0.1, 0), -12.0 + clampf(10.0 - d, 0.0, 10.0), 0.85)


func _animate_hunter(delta: float) -> void:
	if not hunter.visible or delta <= 0.0:
		return
	var v := (hunter.global_position - _hunter_last).length() / delta
	_hunter_last = hunter.global_position
	var a: StringName = &"Oidle"
	if v > 1.2:
		a = &"Orun"
	elif v > 0.1:
		a = &"Owalk"
	if a != _hunter_anim:
		_hunter_anim = a
		_set_anim(hunter, a, 0.7 if a == &"Owalk" else 0.9)


## Loop 5: the bulbs keep failing.
func _flicker(delta: float) -> void:
	_flicker_t -= delta
	if _flicker_t > 0.0:
		return
	_flicker_t = randf_range(2.0, 6.0)
	for i in _light_nodes.size():
		var l := _light_nodes[i]
		if l.light_energy > 0.05:
			var e := l.light_energy
			var tw := create_tween()
			tw.tween_property(l, "light_energy", 0.0, 0.04)
			tw.tween_interval(randf_range(0.05, 0.4))
			tw.tween_property(l, "light_energy", e, 0.06)


## Loop 5: what floats on the flood rocks a little.
func _bob(delta: float) -> void:
	_float_t += delta
	var i := 0
	for c: Variant in _float_base:
		var n := c as Node3D
		if n == null:
			continue
		var b: Vector3 = _float_base[c]
		n.position = b + Vector3(sin(_float_t * 0.31 + i) * 0.04, sin(_float_t * 1.3 + i * 1.7) * 0.012, cos(_float_t * 0.27 + i) * 0.04)
		i += 1


## Loop 2: the tape in his room hums by itself until he comes near.
func _tape_by_itself(delta: float) -> void:
	if _done.has(&"tape_stopped"):
		return
	var tp := get_node(cassette_path) as Node3D
	if player.global_position.distance_to(tp.global_position) < 1.6:
		_done[&"tape_stopped"] = true
		_play_at(switch_sound, tp.global_position, -8.0)
		hud.show_thought(&"watch_t_tape_stop", 3.0)
		return
	_hum_t -= delta
	if _hum_t <= 0.0:
		_hum_t = 2.6
		_play_at(hum_sound, tp.global_position, -10.0, 0.8)


func _play_at(s: AudioStream, at: Vector3, db: float, pitch: float = 1.0) -> void:
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"SFX"
	p.volume_db = db
	p.unit_size = 5.0
	p.pitch_scale = pitch
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)


## The writing on her door (loop 6) runs now (an LPBloodWriting).
func _blood_runs() -> void:
	var w := get_node_or_null("Props/FumikoRoom/ScreenClosed/Fusuma/LeafA/Blood/Words")
	if w != null:
		w.call(&"run")
