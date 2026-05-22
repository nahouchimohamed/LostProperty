class_name LPDreamWatch
extends LPDreamLevel
## Dream "The Pocket Watch": Tanabe Isao's last night, a loop. The big clock in the corridor strikes three and
## he wakes by his futon again, five times. Each loop he finds one thing the clock needs and brings it to the
## clock, which strikes and starts the night over, the house a little more wrong:
##   1 the hour hand (her kitchen drawer)        - she is only glimpsed; slippers; a second tea cup
##   2 the minute hand (behind their photograph)  - photos face down, a figure in the garden, the phone rings
##   3 her key (her suitcase at the end of a corridor that is suddenly sixteen metres longer) - on the way back
##     she follows while he is not looking at her
##   4 her watch (the storeroom, under the mirror) - water on the floors, she walks the house hunting (hide in
##     the wardrobes); the mirror
##   5 set the clock to 3:12 and go to her.
## What the house looks like per loop is flag gates in the scene (watch_L<n>, watch_ge<n>); being caught starts
## the same loop over (the clock strikes). Lines are thoughts/speech with keys in strings.csv.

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
@export var lights: Array[NodePath] = []
## Per light (same order): its energy in loops 1..5.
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
## The stalker in loop 3: metres per second while unseen, and how close is caught.
@export var stalk_speed: float = 1.75
@export var stalk_catch: float = 1.25

const ITEM := {1: &"watch_has_hour", 2: &"watch_has_minute", 3: &"watch_has_key", 4: &"watch_has_watch"}
const SEEN_COS := 0.80  # about 37 degrees off the centre of the view still counts as looking at her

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
var _f_mode: StringName = &""  # what the apparition is doing: peek, garden, corner, stalk, mirror, final
var _f_timer: float = 0.0
var _look_t: float = 0.0
var _hum_t: float = 0.0
var _cry: AudioStreamPlayer3D
var _hunter_last: Vector3
var _hunter_anim: StringName = &""
var _hand_spin: float = 0.0
var _flicker_t: float = 0.0
var _final_stage: int = 0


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
	for c: Node in get_node(spots_root).get_children():
		spot[c.name] = c
	for p: NodePath in lights:
		_light_nodes.append(get_node(p) as OmniLight3D)
	for p: NodePath in ext_lights:
		_ext.append(get_node(p) as OmniLight3D)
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
	EventBus.event.connect(_on_event)
	lore.closed.connect(_on_lore_closed)
	_apply_loop(1)


func dream_ready() -> void:
	_wake_lines()


# ------------------------------------------------------------------------------------------------ loops

## Puts the house in the state of loop `n` (also used to start a loop over after a catch).
func _apply_loop(n: int) -> void:
	loop = n
	for i in range(1, 6):
		Story.clear_flag(StringName("watch_L%d" % i))
		if i >= 2:
			if n >= i:
				Story.set_flag(StringName("watch_ge%d" % i), true)
			else:
				Story.clear_flag(StringName("watch_ge%d" % i))
	Story.set_flag(StringName("watch_L%d" % n), true)
	if ITEM.has(n):
		Story.clear_flag(ITEM[n])
	_done.clear()
	_final_stage = 0
	checkpoint = get_node(checkpoints_root).get_node("Loop%d" % n) as Node3D
	# the clock: no hands in loop 1, the hour hand from 2, both from 3 (and spinning until the end)
	if hour_hand != null:
		hour_hand.visible = n >= 2
		hour_hand.rotation.z = 0.0
	if minute_hand != null:
		minute_hand.visible = n >= 3
		minute_hand.rotation.z = 0.0
	_ticking = true
	for i in _light_nodes.size():
		var lv: PackedFloat32Array = light_levels[i] if i < light_levels.size() else PackedFloat32Array([1, 1, 1, 1, 1])
		_light_nodes[i].light_energy = lv[n - 1]
	for e: OmniLight3D in _ext:
		e.light_energy = 0.75
	var cup := get_node_or_null(tea_cup_path) as Node3D
	if cup != null:
		cup.visible = n >= 2
	# Fumiko
	_f_mode = &""
	_place_fumiko(&"Away")
	fumiko.visible = false
	match n:
		2:
			_place_fumiko(&"Garden")
			_f_mode = &"garden"
		5:
			pass
	# the one who hunts, only in loop 4
	hunter.visible = n == 4
	hunter.set(&"active", false)
	if n == 4:
		hunter.call(&"reset_to_start")
		_wake_hunter_later()
	var breath: AudioStream = hunter.get(&"breath_loop")
	for c: Node in hunter.get_children():
		var ap := c as AudioStreamPlayer3D
		if ap != null and ap.stream == breath and breath != null:
			if n == 4 and not ap.playing:
				ap.play()
			elif n != 4:
				ap.stop()
	if n == 4:
		_cry.play()
	else:
		_cry.stop()
	for c: Node in get_tree().get_nodes_in_group(&"hide_spot"):
		if c.has_method(&"force_out"):
			c.call(&"force_out")


func _wake_hunter_later() -> void:
	await get_tree().create_timer(9.0).timeout
	if loop == 4 and not _ended and hunter.visible:
		hunter.set(&"active", true)


func _wake_lines() -> void:
	hud.show_thought(StringName("watch_t_wake%d" % loop), 4.5)
	await get_tree().create_timer(5.0).timeout
	match loop:
		1:
			hud.show_objective(&"watch_obj_hour")
		2:
			hud.show_objective(&"watch_obj_minute")
		3:
			hud.show_objective(&"watch_obj_key")
		4:
			hud.show_objective(&"watch_obj_watch")
		5:
			hud.show_objective(&"watch_obj_final")


## The clock strikes three: lights stutter, black, the next loop, waking by the futon.
func _strike_to(next: int) -> void:
	_busy = true
	player.controls_enabled = false
	player.look_toward((get_node(clock_face) as Node3D).global_position, 0.9)
	for i in 3:
		_play_at(bell_sound, clock.global_position + Vector3(0, 1.8, 0), 4.0, 0.62)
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


func on_retry() -> void:
	_play_at(bell_sound, clock.global_position + Vector3(0, 1.8, 0), 2.0, 0.62)
	_apply_loop(loop)
	_wake_lines.call_deferred()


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
			if loop == 1:
				hud.show_thought(&"watch_t_phone", 3.0)
			elif loop < 4:
				EventBus.event.emit(&"lore:machine1", {})
			else:
				EventBus.event.emit(&"lore:machine2", {})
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
		4:
			if Story.has(&"watch_has_watch"):
				hunter.set(&"active", false)
				_strike_to(5)
			else:
				hud.show_thought(&"watch_t_needwatch", 3.0)
		5:
			_set_the_clock()


func _on_lore_closed(id: StringName) -> void:
	if id == &"letter" and loop == 3 and _once(&"stalk_armed"):
		hud.show_thought(&"watch_t_key", 3.5)
		await get_tree().create_timer(2.5).timeout
		hud.show_objective(&"watch_obj_key_put")
		_f_mode = &"stalk_wait"


func _zone(z: StringName) -> void:
	match z:
		&"w_corr_mid":
			if loop == 1 and _once(&"peek"):
				_peek()
			elif loop == 2 and _once(&"ring"):
				_ring()
		&"w_fdoor":
			if loop <= 3 and _once(&"call"):
				_play_at(step_sound, Vector3(2.4, 0.1, -7.0), -10.0)
				await get_tree().create_timer(0.8).timeout
				_play_at(step_sound, Vector3(2.0, 0.1, -6.9), -8.0)
				await get_tree().create_timer(0.6).timeout
				_say([&"watch_f_call1", &"watch_f_call2", &"watch_f_call3"][loop - 1], Vector3(1.4, 1.3, -6.95))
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
		&"w_ext1", &"w_ext2", &"w_ext3":
			if loop == 3:
				var i := int(String(z).right(1))
				if _once(z):
					_light_out(i - 1)
					if i == 1:
						hud.show_thought(&"watch_t_longer", 3.0)
						_light_off_house(0)
					if i == 2:
						_play_at(knock_sound, player.global_position + Vector3(-1.0, 1.4, 1.5), -6.0, 0.7)
		&"w_store":
			if loop == 4 and _once(&"slam"):
				_play_at(slam, Vector3(-3.5, 1.2, 5.0), -2.0)
		&"w_fumiko":
			if loop == 4 and _once(&"crying"):
				hud.show_thought(&"watch_t_crying", 3.5)
			if loop == 5 and _final_stage == 1:
				_meet_her()
		&"w_bedroom":
			pass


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


## The hour hand taken: the bedroom tape starts on its own somewhere behind him.
func _later_steps() -> void:
	await get_tree().create_timer(3.0).timeout
	_play_at(creak_sound, Vector3(0, 0.2, -1.0), -8.0, 0.8)


func _ring() -> void:
	hud.show_thought(&"watch_t_phone", 3.0)
	var ph := get_node(phone_path) as Node3D
	for i in 3:
		if loop != 2:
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


func _say(key: StringName, at: Vector3) -> void:
	var l := JHDialogueLine.new()
	l.style = JHDialogueLine.Style.SPEECH
	l.speaker_key = &"watch_speaker_fumiko"
	l.text_key = key
	l.duration = 3.2
	hud.queue_line(l)
	_play_at(mumble_sound, at, -6.0, 0.85)


## Loop 4: she is behind him in the mirror. He turns: she is there, for a moment.
func _mirror() -> void:
	hud.show_thought(&"watch_t_watch", 3.0)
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
	JHJumpscare.hit(self, mirror_sounds, 3.0, 0.8)
	await get_tree().create_timer(0.35).timeout
	fumiko.visible = false
	_place_fumiko(&"Away")
	await get_tree().create_timer(2.0).timeout
	hud.show_objective(&"watch_obj_watch_put")
	if loop == 4:
		hunter.set(&"active", true)
		hunter.call(&"hear", player.global_position)


## Loop 5: set the hands to 3:12; the ticking stops; she is waiting in her room.
func _set_the_clock() -> void:
	if _final_stage != 0:
		return
	_final_stage = -1
	player.controls_enabled = false
	player.look_toward((get_node(clock_face) as Node3D).global_position, 0.8)
	var tw := create_tween().set_parallel(true)
	if hour_hand != null:
		tw.tween_property(hour_hand, "rotation:z", -deg_to_rad(138.0), 2.5).set_trans(Tween.TRANS_SINE)
	if minute_hand != null:
		tw.tween_property(minute_hand, "rotation:z", -deg_to_rad(209.0), 2.5).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(2.7).timeout
	_ticking = false
	hud.show_thought(&"watch_t_final", 4.0)
	var amb := get_node_or_null("Sounds/Ambience") as AudioStreamPlayer
	if amb != null:
		create_tween().tween_property(amb, "volume_db", -40.0, 3.0)
	await get_tree().create_timer(2.5).timeout
	_place_fumiko(&"Final")
	_play_at(sting_soft, Vector3(3.0, 1.3, -7.0), -12.0)
	player.controls_enabled = true
	_final_stage = 1
	hud.show_objective(&"watch_obj_room")
	await get_tree().create_timer(1.5).timeout
	hud.show_thought(&"watch_t_go", 3.0)


func _meet_her() -> void:
	_final_stage = 2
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
	end_dream(&"dream_watch_outro")


# ------------------------------------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if _ended:
		return
	_clock_tick(delta)
	if loop == 4:
		_animate_hunter(delta)
		_flicker(delta)
	if loop >= 3 and loop <= 4 and minute_hand != null and _final_stage == 0:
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
			_tick_stalk(delta)
		&"mirror":
			_f_timer -= delta
			if _looking_at(fumiko.global_position + Vector3(0, 1.2, 0)):
				_mirror_hit()
			elif _f_timer <= 0.0:
				_f_mode = &""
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
	var interval := [1.0, 1.0, 0.9, 0.75, 0.7][loop - 1] as float
	_tick_t = interval
	_tock = not _tock
	_tick.stream = tock_sound if _tock else tick_sound
	_tick.unit_size = 3.0 + loop * 1.4
	_tick.volume_db = -14.0 + loop * 2.5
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


## Loop 3: she comes down the corridor only while he is not looking at her.
func _tick_stalk(delta: float) -> void:
	var head := fumiko.global_position + Vector3(0, 1.2, 0)
	var seen := _looking_at(head, 0.78)
	var pp := player.global_position
	var target := Vector3(clampf(pp.x, -0.45, 0.45), 0.0, pp.z)
	var to := target - fumiko.global_position
	to.y = 0.0
	var d := Vector2(pp.x - fumiko.global_position.x, pp.z - fumiko.global_position.z).length()
	if d < stalk_catch:
		_f_mode = &""
		catch_at(head)
		return
	if seen:
		_set_anim(fumiko, &"Owalk", 0.0)  # frozen mid-step
		return
	if to.length() > 0.05:
		var step := minf(stalk_speed * delta, to.length())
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
	if v > 1.4:
		a = &"Orun"
	elif v > 0.1:
		a = &"Owalk"
	if a != _hunter_anim:
		_hunter_anim = a
		_set_anim(hunter, a, 0.8 if a == &"Owalk" else 1.0)


## Loop 4: the one bulb left by the clock keeps failing.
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
