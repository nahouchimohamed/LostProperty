class_name LPDreamHospital
extends LPDreamLevel
## Dream "The tape": Sora Ishida's last night in the abandoned Shirasagi Hospital. Shots for the video (the
## reception, Room 4, the ward); filming Room 4 wakes the thing in the doctor's coat. The back door is chained
## and Kenji, who had the bolt cutters, has gone down to B1: his tape by the door, the writing on the prayer
## room's wall that only the camcorder sees, the director's clock and its key, the stairs, the dead basement,
## the fuse board (the power brings the lift, and the lift brings the doctor down), the operating theatre,
## Kenji's bag, the run back up and the chain. Story lines are beats (StoryDirector); this script runs the
## steps, the objectives, the two doctors (one upstairs, one in B1: he never uses the stairs) and the small
## scares: a woman peeking from Room 1, the nurse station phone, crying that stops when you walk in, a
## wheelchair rolling out by itself, steps overhead, a door slamming far off, the nurse light dying, Room 4's
## chair turned to face you, whispers in records, a figure at the end of corridor D, the day room television,
## knocking inside a morgue locker, a figure by the lift when the power comes back.

@export var doctor_path: NodePath
@export var doctor_below_path: NodePath
## Played when the doctor first appears (a sting from somewhere down the corridor).
@export var wake_sound: AudioStream
@export var stair_door_path: NodePath
@export var fire_door_path: NodePath
@export var theatre_door_path: NodePath

const CREEPY := "res://game/assets/itch/psx_horror_pack/sfx/Creepy Events Sounds/"
const S_RING := preload("res://game/assets/itch/psx_horror_pack/sfx/Objects & Interaction/CALLING PHONE SFX.wav")
const S_DIAL := preload("res://game/assets/itch/psx_horror_pack/sfx/Objects & Interaction/NO ANSWER PHONE SFX.wav")
const S_SLAM := preload(CREEPY + "slamming door.wav")
const S_KNOCK := preload(CREEPY + "knock door.wav")
const S_BREATH := preload(CREEPY + "sleeping breathe.wav")
const S_OPEN := preload(CREEPY + "open door.wav")
const S_IMPACT := preload(CREEPY + "scary impact.wav")
const S_WHISPER := preload("res://game/assets/itch/threshold/VOC/VOC_05.wav")
const S_STING_SOFT := preload("res://game/assets/itch/threshold/STING/STING_02.wav")
const S_STING := preload("res://game/assets/itch/threshold/STING/STING_05.wav")
const S_HIT := preload("res://game/assets/itch/threshold/HIT/HIT_03.wav")
const S_CREAK := preload("res://game/assets/kenney/rpg_audio/Audio/creak1.ogg")
const S_LIFT := preload("res://game/assets/kenney/impact_sounds/Audio/impactMetal_heavy_002.ogg")
const S_STATIC := preload("res://game/assets/itch/psx_horror_pack/Soundtracks/Ambience/AMBIENCE WHITE NOISE.wav")
const S_BUZZ := preload("res://game/assets/freesound/574100_switch_fluorescent_start/574100__trp__light-switch-fluorescent-flickering-electric-bulb-banff-190107.wav")
const S_POP := preload("res://game/assets/freesound/484157_fluorescent_flicker/484157__tempermode__fluorescent-light-flickering-1.wav")
const S_STEPS: Array[AudioStream] = [
	preload("res://game/assets/kenney/impact_sounds/Audio/footstep_concrete_000.ogg"),
	preload("res://game/assets/kenney/impact_sounds/Audio/footstep_concrete_001.ogg"),
	preload("res://game/assets/kenney/impact_sounds/Audio/footstep_concrete_002.ogg"),
	preload("res://game/assets/kenney/impact_sounds/Audio/footstep_concrete_003.ogg"),
]

const BACK_DOOR := Vector3(-14.6, 0.0, -27.5)
const LOCKER_AT := Vector3(-7.04, -2.0, -37.6)

var doctor: JHNoiseHunter
var below: JHNoiseHunter
var cam: JHCamcorder
var lore_reader: JHLoreReader
var _where: int = 0  # 0 the ground floor, 1 on the stairs, 2 in B1
var _climax: int = 0  # 0 not yet, 1 running in B1 with the bag, 2 back upstairs with it
var _gen: int = 0  # bumped on every retry and floor change: pending timers check it
var _done: Dictionary = {}
var _obj: StringName = &""
var _cries: Dictionary = {}  # name -> AudioStreamPlayer3D still crying
var _ring: AudioStreamPlayer3D
var _tv: AudioStreamPlayer3D
var _tv_on: bool = false
var _peek_t: float = -1.0
var _peek_seen: float = 0.0
var _end_t: float = -1.0
var _end_seen: float = 0.0
var _chair: Node3D
var _chair_centre: Vector3
var _chair_state: int = 0  # 0 as left, 1 turned (not seen yet), 2 seen
var _below_lights: Dictionary = {}  # OmniLight3D -> energy when the power is on


func _ready() -> void:
	super._ready()
	doctor = get_node_or_null(doctor_path) as JHNoiseHunter
	below = get_node_or_null(doctor_below_path) as JHNoiseHunter
	cam = player.get_node_or_null("Camcorder") as JHCamcorder
	lore_reader = get_node_or_null("LoreReader") as JHLoreReader
	if lore_reader != null:
		lore_reader.closed.connect(_on_lore_closed)
	if doctor != null and not Story.has(&"tape_filmed_room4"):
		_set_hunter(doctor, false)
	if below != null:
		_set_hunter(below, false)
	for n: String in ["Scares/Peeker", "Scares/EndFigure", "Scares/LiftFigure"]:
		_show(n, false)
	if Story.has(&"tape_filmed_room4"):
		_show("Scares/TapeSayo", false)
	if Story.has(&"tape_filmed_corner"):
		_show("Scares/TapeKenji", false)
	# Kenji stands in his idle clip (the model rests in a T-pose)
	var kj := get_node_or_null("Scares/TapeKenji")
	if kj != null:
		for ap: Node in kj.find_children("*", "AnimationPlayer", true, false):
			for a: StringName in (ap as AnimationPlayer).get_animation_list():
				if String(a).to_lower().contains("idle"):
					(ap as AnimationPlayer).play(a)
					break
	_chair = get_node_or_null("Props/Rooms/Room4/WatchChair") as Node3D
	if _chair != null:
		_chair_centre = _centre_of(_chair)
	for l: Node in get_node("Lights/Below").get_children():
		if l is OmniLight3D:
			_below_lights[l] = {"BLight0": 0.5, "BLight1": 0.4, "BLight2": 0.5, "BLight3": 0.45, "OpLight": 0.9, "MorgueLight": 0.45,
				"BoilerLight": 0.5}.get(String(l.name), 0.4)
	_obj = first_objective
	_ring = _player3d(Vector3(0.8, 1.4, -8.2), -2.0, 5.0)
	_tv = _player3d(Vector3(-6.5, 1.0, -12.6), -12.0, 2.5)
	for nm: String in ["CryRoom1", "CryRoom3", "CryTreat"]:
		var c := get_node_or_null("Sounds/" + nm) as AudioStreamPlayer3D
		if c != null:
			_cries[nm] = c
			c.finished.connect(_cry_again.bind(nm))
			_cry_again(nm)
	# a dream started partway (dev markers): put the doors and lights as the flags say
	if Story.has(&"tape_stairs_open"):
		_swing(stair_door_path, 100.0, 0.0)
	if Story.has(&"tape_firedoor_open"):
		_swing(fire_door_path, 95.0, 0.0)
	if Story.has(&"tape_power"):
		_swing(theatre_door_path, 100.0, 0.0)
		_lights_below(true, false)
	if player.global_position.y < -1.5:
		_where = 2
	EventBus.event.connect(_on_event)


func dream_ready() -> void:
	hud.show_thought(&"hint_tape_camcorder", 6.0)


# ------------------------------------------------------------------------------------------------ steps

func _on_event(id: StringName, _d: Dictionary) -> void:
	match id:
		&"filmed:reception":
			_objective_later()
		&"filmed:room4":
			_wake_doctor()
			_show("Scares/TapeSayo", false)
			_kill_nurse_light()
			_objective_later()
		&"filmed:ward":
			_objective_later()
			_far_slam()
		&"filmed:writing":
			hud.show_thought(&"tape_thought_writing", 5.0)
			_candles_out()
			_objective_later()
		&"filmed:corner":
			if cam != null:
				cam.interference(1.0, 0.8)
			_play_at(S_STING_SOFT, Vector3(8.3, -1.6, -37.3), -2.0)
			_show("Scares/TapeKenji", false)
		&"tape_battery":
			if cam != null:
				cam.add_spare(1)
			hud.show_thought(&"thought_battery", 3.0)
		&"tape_door_try", &"zone_enter:tape_exit":
			_at_back_door(id == &"tape_door_try")
		&"tape_cut":
			if Story.has(&"tape_filmed_ward"):
				end_dream(&"dream_tape_outro")
			else:
				hud.show_thought(&"thought_tape_not_yet", 3.5)
		&"tape_key", &"tape_theatre_locked":
			if id == &"tape_theatre_locked":
				Story.set_flag(&"tape_saw_lock", true)
			_objective_later()
		&"tape_stairs_open":
			_swing(stair_door_path, 100.0, 1.6)
			_play_at(S_CREAK, Vector3(-10.5, 1.0, -20.3), -4.0)
			_objective_later()
		&"tape_firedoor":
			_swing(fire_door_path, 95.0, 0.5)
			_play_at(S_OPEN, Vector3(-10.0, 1.0, -26.0), 0.0)
		&"tape_phone_answer":
			_answer_phone()
		&"tape_locker_open":
			_play_at(S_BREATH, LOCKER_AT, -4.0)
			hud.show_thought(&"tape_thought_locker", 4.0)
		&"tape_power":
			_power_on()
		&"tape_bag":
			_start_climax()
		&"zone_enter:cp_Nurse":
			if Story.has(&"tape_filmed_reception") and not Story.has(&"tape_filmed_room4"):
				_once(&"phone", _ring_phone)
		&"zone_enter:tape_corrA_w":
			if Story.has(&"tape_filmed_reception"):
				_once(&"peek", _start_peek)
		&"zone_enter:tape_corrA_e":
			if Story.has(&"tape_filmed_room4"):
				_once(&"wheelchair", _roll_wheelchair)
		&"zone_enter:tape_room1":
			_hush("CryRoom1")
		&"zone_enter:tape_room3":
			_hush("CryRoom3")
		&"zone_enter:tape_treat":
			_hush("CryTreat")
		&"zone_enter:cp_CorridorB":
			if Story.has(&"tape_filmed_room4"):
				_once(&"steps_b", func() -> void: _steps_over(Vector3(17.5, 3.4, -4.0), Vector3(16.0, 3.4, -16.0), 14, 0.55))
		&"zone_enter:tape_records":
			_once(&"whisper", _whisper)
		&"zone_enter:tape_corrD_w":
			_once(&"endfig", _start_end_figure)
		&"zone_enter:tape_dayroom":
			_once(&"tv", _tv_start)
		&"zone_enter:tape_tv":
			_tv_stop()
		&"zone_enter:tape_morgue":
			_once(&"knock", _start_knocking)
			_once(&"steps_morgue", func() -> void: _steps_over(Vector3(-14.0, 0.3, -33.0), Vector3(-5.0, 0.3, -36.0), 16, 0.6))
		&"zone_enter:tape_shaft":
			_on_stairs()
		&"zone_enter:tape_above":
			if _where != 0:
				_arrive_up()
		&"zone_enter:tape_below":
			if _where != 2:
				_arrive_below()


func _on_lore_closed(id: StringName) -> void:
	if id == &"tape_kenji" and not _done.has(&"kenji_heard"):
		_done[&"kenji_heard"] = true
		EventBus.event.emit(&"tape_kenji_heard", {})
	_objective_later()


func _at_back_door(tried: bool) -> void:
	if Story.has(&"tape_bag"):
		return
	if not Story.has(&"tape_filmed_ward"):
		if tried:
			hud.show_thought(&"thought_tape_not_yet", 3.5)
		return
	if not Story.has(&"tape_chained_seen"):
		Story.set_flag(&"tape_chained_seen", true)
		EventBus.event.emit(&"tape_chained", {})
		_objective_later()
	elif tried:
		hud.show_thought(&"tape_thought_chained", 3.0)


## What to do now, from the flags (any order the player found things in).
func _objective() -> StringName:
	if not Story.has(&"tape_filmed_reception"):
		return &"obj_tape_reception"
	if not Story.has(&"tape_filmed_room4"):
		return &"obj_tape_room4"
	if not Story.has(&"tape_filmed_ward"):
		return &"obj_tape_ward"
	if not Story.has(&"tape_chained_seen"):
		return &"obj_tape_exit"
	if not Story.has(&"lore_tape_kenji"):
		return &"tape_obj_tape"
	if not Story.has(&"tape_filmed_writing"):
		return &"tape_obj_chapel"
	if not Story.has(&"tape_key"):
		return &"tape_obj_clock"
	if not Story.has(&"tape_stairs_open"):
		return &"tape_obj_stairs"
	if not Story.has(&"tape_bag"):
		if Story.has(&"tape_power"):
			return &"tape_obj_find"
		if Story.has(&"tape_saw_lock"):
			return &"tape_obj_power"
		return &"tape_obj_below"
	if _where != 0:
		return &"tape_obj_run"
	return &"tape_obj_chain"


func _objective_later() -> void:
	_update_objective.call_deferred()


func _update_objective() -> void:
	var o := _objective()
	if o != _obj:
		_obj = o
		hud.show_objective(o)


# ------------------------------------------------------------------------------------------------ the doctors

func _set_hunter(h: JHNoiseHunter, on: bool) -> void:
	if h == null:
		return
	if not on:
		h.reset_to_start()
	h.visible = on
	h.active = on


func _wake_doctor() -> void:
	if doctor == null:
		return
	# somewhere down the corridor something gets up
	await get_tree().create_timer(1.2).timeout
	if _where != 0 or _ended:
		return
	doctor.visible = true
	doctor.active = true
	doctor.hear(player.global_position)
	_play_at(wake_sound, doctor.global_position + Vector3(0, 1.8, 0), 0.0, 8.0)
	if cam != null and cam.is_raised():
		cam.interference(0.9, 0.7)


func _on_stairs() -> void:
	_where = 1
	_gen += 1
	_set_hunter(doctor, false)
	_set_hunter(below, false)
	_once(&"breath_below", func() -> void: _play_at(S_BREATH, Vector3(-13.9, -2.6, -27.5), -6.0))
	_objective_later()


func _arrive_up() -> void:
	_where = 0
	_gen += 1
	var g := _gen
	_set_hunter(below, false)
	_objective_later()
	if _climax >= 1:
		_climax = 2
		EventBus.event.emit(&"tape_up_with_bag", {})
		_doctor_at_back(g, 1.5)
		return
	if not Story.has(&"tape_filmed_room4") or doctor == null:
		return
	await get_tree().create_timer(8.0).timeout
	if g == _gen and _where == 0 and not _ended:
		_set_hunter(doctor, true)


## The climax upstairs: he is already in the back corridor, between the stairwell and the back door's light.
func _doctor_at_back(g: int, wait: float) -> void:
	if doctor == null:
		return
	await get_tree().create_timer(wait).timeout
	if g != _gen or _ended:
		return
	doctor.global_position = Vector3(7.0, 0.0, -27.5)
	doctor.global_basis = Basis(Vector3.UP, deg_to_rad(-90.0))
	doctor.visible = true
	doctor.active = true
	doctor.hear(BACK_DOOR)
	_play_at(S_STING_SOFT, Vector3(7.0, 1.8, -27.5), 0.0)


func _arrive_below() -> void:
	_where = 2
	_gen += 1
	_set_hunter(doctor, false)
	_objective_later()
	if Story.has(&"tape_power") and _climax == 0:
		_lift_arrive(_gen, 10.0, 2.2)
	if Story.has(&"tape_knocking"):
		_knock_loop(_gen)


## The lift comes down and he steps out of it.
func _lift_arrive(g: int, wait: float, speed: float) -> void:
	if below == null:
		return
	await get_tree().create_timer(wait).timeout
	if g != _gen or _where != 2 or _ended:
		return
	_play_at(S_LIFT, Vector3(8.6, -2.0, -30.2), 2.0, 10.0)
	_play_at(S_CREAK, Vector3(8.6, -2.0, -30.2), 0.0, 8.0)
	await get_tree().create_timer(1.6).timeout
	if g != _gen or _where != 2 or _ended:
		return
	below.reset_to_start()
	below.chase_speed = speed
	below.visible = true
	below.active = true


# ------------------------------------------------------------------------------------------------ B1

func _power_on() -> void:
	_play_at(S_BUZZ, Vector3(-1.0, -1.5, -34.6), 0.0, 6.0)
	_lights_below(true, true)
	_swing(theatre_door_path, 100.0, 1.2)
	_play_at(S_OPEN, Vector3(3.6, -2.2, -31.4), 0.0)
	EventBus.event.emit(&"noise", {"position": Vector3(-1.0, -3.2, -33.0), "radius": 40.0})
	_objective_later()
	# for a blink, as the lamps catch, someone is standing at the end of the corridor
	await get_tree().create_timer(0.35).timeout
	_show("Scares/LiftFigure", true)
	await get_tree().create_timer(0.45).timeout
	_show("Scares/LiftFigure", false)
	_lift_arrive(_gen, 14.0, 2.2)


func _lights_below(on: bool, flicker: bool) -> void:
	for l: OmniLight3D in _below_lights:
		var e: float = _below_lights[l] if on else 0.0
		if not flicker:
			l.light_energy = e
			continue
		var tw := create_tween()
		for i in 3:
			tw.tween_property(l, "light_energy", e * randf_range(0.3, 1.0), 0.05)
			tw.tween_property(l, "light_energy", 0.0, randf_range(0.05, 0.15))
		tw.tween_property(l, "light_energy", e, 0.1)


func _start_knocking() -> void:
	Story.set_flag(&"tape_knocking", true)
	_knock_loop(_gen)


func _knock_loop(g: int) -> void:
	await get_tree().create_timer(2.0).timeout
	while g == _gen and Story.has(&"tape_knocking") and _where == 2 and not _ended:
		for i in 3:
			_play_at(S_KNOCK, LOCKER_AT, -2.0, 4.0)
			await get_tree().create_timer(0.45).timeout
		await get_tree().create_timer(randf_range(4.0, 7.0)).timeout


func _start_climax() -> void:
	_climax = 1
	_gen += 1
	var g := _gen
	_objective_later()
	await get_tree().create_timer(1.0).timeout
	if g != _gen:
		return
	# the lamps die; somewhere down the corridor the lift doors bang open
	_lights_below(false, true)
	JHJumpscare.hit(self, [S_IMPACT, S_HIT] as Array[AudioStream], 0.0, 0.6)
	_play_at(S_LIFT, Vector3(8.6, -2.0, -30.2), 4.0, 12.0)
	_climax_doctor(g, 2.2)


func _climax_doctor(g: int, wait: float) -> void:
	if below == null:
		return
	below.reset_to_start()
	below.visible = true
	below.active = false
	await get_tree().create_timer(wait).timeout
	if g != _gen or _ended:
		return
	below.chase_speed = 1.95
	below.active = true
	below.hear(player.global_position)
	_play_at(S_STING, below.global_position + Vector3(0, 1.8, 0), 0.0, 10.0)


# ------------------------------------------------------------------------------------------------ scares

func _once(key: StringName, f: Callable) -> void:
	if _done.has(key):
		return
	_done[key] = true
	f.call()


func _cry_again(nm: String) -> void:
	var c := _cries.get(nm) as AudioStreamPlayer3D
	if c == null:
		return
	await get_tree().create_timer(randf_range(2.5, 7.0)).timeout
	if _cries.has(nm) and is_instance_valid(c):
		c.play()


func _hush(nm: String) -> void:
	var c := _cries.get(nm) as AudioStreamPlayer3D
	if c == null:
		return
	_cries.erase(nm)
	var tw := create_tween()
	tw.tween_property(c, "volume_db", -60.0, 0.4)
	tw.tween_callback(c.stop)


func _ring_phone() -> void:
	Story.set_flag(&"tape_phone_ringing", true)
	for i in 6:
		if not Story.has(&"tape_phone_ringing") or _ended:
			return
		_ring.stream = S_RING
		_ring.play()
		await get_tree().create_timer(3.0).timeout
	Story.clear_flag(&"tape_phone_ringing")
	_ring.stop()


func _answer_phone() -> void:
	_ring.stop()
	for k: StringName in [&"tape_phone_1", &"tape_phone_2"]:
		var l := JHDialogueLine.new()
		l.style = JHDialogueLine.Style.PHONE
		l.speaker_key = &"tape_speaker_phone"
		l.text_key = k
		l.duration = 3.6
		hud.queue_line(l)
	await get_tree().create_timer(8.0).timeout
	_play_at(S_DIAL, Vector3(0.8, 1.4, -8.2), -8.0, 3.0)


func _start_peek() -> void:
	_show("Scares/Peeker", true)
	_peek_t = 7.0
	_peek_seen = 0.0


func _start_end_figure() -> void:
	_show("Scares/EndFigure", true)
	_end_t = 9.0
	_end_seen = 0.0


func _roll_wheelchair() -> void:
	var w := get_node_or_null("Scares/RollChair") as Node3D
	if w == null:
		return
	_play_at(S_CREAK, w.global_position + Vector3(0, 0.5, 0), -2.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(w, "global_position", w.global_position + Vector3(-1.4, 0, 2.6), 3.2)
	tw.parallel().tween_property(w, "rotation:y", w.rotation.y + deg_to_rad(55.0), 3.2)


func _far_slam() -> void:
	await get_tree().create_timer(4.0).timeout
	# the front doors, far off: it draws the doctor away to the lobby
	_play_at(S_SLAM, Vector3(0, 1.5, 8.0), 6.0, 30.0)
	EventBus.event.emit(&"noise", {"position": Vector3(0, 0, 4.0), "radius": 80.0})
	await get_tree().create_timer(1.2).timeout
	hud.show_thought(&"tape_thought_slam", 3.0)


func _whisper() -> void:
	await get_tree().create_timer(1.5).timeout
	var behind := player.global_position + player.global_basis.z * 0.8 + Vector3(0, 1.6, 0)
	_play_at(S_WHISPER, behind, -4.0, 2.0, 1.25)


func _steps_over(from: Vector3, to: Vector3, count: int, gap: float) -> void:
	var p := _player3d(from, -4.0, 6.0)
	for i in count:
		if _ended:
			break
		p.global_position = from.lerp(to, float(i) / maxf(count - 1, 1))
		p.stream = S_STEPS[i % S_STEPS.size()]
		p.pitch_scale = randf_range(0.7, 0.8)
		p.play()
		await get_tree().create_timer(gap).timeout
	p.queue_free()


func _kill_nurse_light() -> void:
	var nl := get_node_or_null("Lights/NurseLight") as OmniLight3D
	if nl == null:
		return
	await get_tree().create_timer(1.0).timeout
	nl.set_process(false)
	_play_at(S_POP, nl.global_position, -4.0)
	var tw := create_tween()
	tw.tween_property(nl, "light_energy", 1.4, 0.05)
	tw.tween_property(nl, "light_energy", 0.0, 0.08)
	tw.tween_property(nl, "light_energy", 0.6, 0.1)
	tw.tween_property(nl, "light_energy", 0.0, 0.3)


func _candles_out() -> void:
	for i in 2:
		var c := get_node_or_null("Lights/Candle%d" % i) as OmniLight3D
		if c == null:
			continue
		c.set_process(false)
		var tw := create_tween()
		tw.tween_property(c, "light_energy", 0.0, 0.25 + i * 0.4)
	_play_at(S_STING_SOFT, Vector3(-3.0, 1.4, -24.0), -4.0)


func _tv_start() -> void:
	_tv_on = true
	_tv.stream = S_STATIC
	_tv.play()


func _tv_stop() -> void:
	if not _tv_on:
		return
	_tv_on = false
	_tv.stop()
	var g := get_node_or_null("Lights/TVGlow") as OmniLight3D
	if g != null:
		g.light_energy = 0.0


func _process(delta: float) -> void:
	if _ended:
		return
	if _peek_t > 0.0:
		_peek_t -= delta
		var pk := get_node("Scares/Peeker") as Node3D
		if _looked_at(pk.global_position + Vector3(0, 1.45, 0), 14.0, 14.0):
			_peek_seen += delta
		if _peek_seen > 0.3 or _peek_t <= 0.0:
			_peek_t = -1.0
			pk.visible = false
			if _peek_seen > 0.3:
				_play_at(S_BREATH, pk.global_position + Vector3(0, 1.4, 0), -10.0)
	if _end_t > 0.0:
		_end_t -= delta
		var ef := get_node("Scares/EndFigure") as Node3D
		if _looked_at(ef.global_position + Vector3(0, 1.3, 0), 10.0, 20.0):
			_end_seen += delta
		if _end_seen > 0.7 or _end_t <= 0.0:
			_end_t = -1.0
			_end_flicker(ef)
	if _tv_on:
		var g := get_node_or_null("Lights/TVGlow") as OmniLight3D
		if g != null and Engine.get_process_frames() % 3 == 0:
			g.light_energy = randf_range(0.15, 0.55)
	_tick_chair()


func _end_flicker(ef: Node3D) -> void:
	var l := get_node_or_null("Lights/CorrDEnd") as OmniLight3D
	if l == null:
		ef.visible = false
		return
	l.set_process(false)
	var e := l.light_energy
	l.light_energy = 0.0
	_play_at(S_POP, l.global_position, -6.0)
	await get_tree().create_timer(0.18).timeout
	ef.visible = false
	l.light_energy = e
	await get_tree().create_timer(0.1).timeout
	l.light_energy = 0.0
	await get_tree().create_timer(0.1).timeout
	l.light_energy = e
	l.set_process(true)


## Room 4's chair: once filmed, the next time nobody is looking at it, it turns to face the explorer.
func _tick_chair() -> void:
	if _chair == null or not Story.has(&"tape_filmed_room4") or _chair_state == 2:
		return
	var head := _chair_centre + Vector3(0, 0.3, 0)
	var dist := player.global_position.distance_to(_chair_centre)
	if _chair_state == 0:
		if dist > 3.0 and not _in_view(head, 30.0):
			var d := player.global_position - _chair_centre
			var yaw := atan2(d.x, d.z)
			var off := _chair.global_position - _chair_centre
			var delta := yaw - _chair.rotation.y
			_chair.rotation.y = yaw
			_chair.global_position = _chair_centre + off.rotated(Vector3.UP, delta)
			_chair_state = 1
	elif _chair_state == 1 and dist < 9.0 and _in_view(head, 9.0) and _looked_at(head, 25.0, 9.0):
		_chair_state = 2
		_play_at(S_STING_SOFT, _chair_centre + Vector3(0, 1.0, 0), -4.0)


# ------------------------------------------------------------------------------------------------ helpers

func _show(path: String, on: bool) -> void:
	var n := get_node_or_null(path) as Node3D
	if n != null:
		n.visible = on


func _swing(path: NodePath, deg: float, seconds: float) -> void:
	var d := get_node_or_null(path) as Node3D
	if d == null:
		return
	if seconds <= 0.0:
		d.rotation.y = deg_to_rad(deg)
		return
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(d, "rotation:y", deg_to_rad(deg), seconds)


func _in_view(p: Vector3, max_dist: float) -> bool:
	var c := player.camera
	if c.global_position.distance_to(p) > max_dist or not c.is_position_in_frustum(p):
		return false
	var q := PhysicsRayQueryParameters3D.create(c.global_position, p, 1)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(p) < 0.5


func _looked_at(p: Vector3, deg: float, max_dist: float) -> bool:
	var c := player.camera
	var to := p - c.global_position
	if to.length() > max_dist:
		return false
	if (-c.global_basis.z).dot(to.normalized()) < cos(deg_to_rad(deg)):
		return false
	return _in_view(p, max_dist)


func _centre_of(n: Node) -> Vector3:
	var out := AABB()
	var first := true
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out.get_center()


func _player3d(at: Vector3, db: float, unit: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = &"SFX"
	p.volume_db = db
	p.unit_size = unit
	add_child(p)
	p.global_position = at
	return p


func _play_at(s: AudioStream, at: Vector3, db: float, unit: float = 6.0, pitch: float = 1.0) -> void:
	if s == null:
		return
	var p := _player3d(at, db, unit)
	p.stream = s
	p.pitch_scale = pitch
	p.play()
	p.finished.connect(p.queue_free)


# ------------------------------------------------------------------------------------------------ retry

func on_retry() -> void:
	# waking from a catch: the camera has a little battery whatever happened
	if cam != null and cam.battery < 0.35:
		cam.add_battery(0.35 - cam.battery)
	for c: Node in get_tree().get_nodes_in_group(&"hide_spot"):
		if c.has_method(&"force_out"):
			c.call(&"force_out")
	_gen += 1
	Story.clear_flag(&"tape_phone_ringing")
	_ring.stop()
	var cp := String(checkpoint.name) if checkpoint != null else ""
	var down := cp == "Basement" or cp == "Theatre"
	_where = 2 if down else 0
	if doctor != null:
		doctor.visible = Story.has(&"tape_filmed_room4") and not down
	if below != null:
		below.visible = down and (Story.has(&"tape_power") or Story.has(&"tape_bag"))
	if Story.has(&"tape_bag"):
		_climax = 1 if down else 2


func _reset_after_catch() -> void:
	super._reset_after_catch()
	var g := _gen
	if below != null and below.visible:
		# he comes back out of the lift; give the dreamer a moment
		below.active = false
		if _climax == 1:
			_lights_below(false, false)
			_climax_doctor(g, 3.5)
		else:
			below.visible = false
			_lift_arrive(g, 6.0, 2.2)
	if _climax == 2 and doctor != null:
		doctor.visible = false
		doctor.active = false
		_doctor_at_back(g, 3.0)
	_objective_later()
