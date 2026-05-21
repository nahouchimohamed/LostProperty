class_name LPDreamBooth
extends LPDreamLevel
## Dream "The radio": the night guard Okabe, 02:00 to 05:00 in his booth.
## Hour one (02:00-03:20): the woman is on one camera at a time and moves on while nobody watches her (watch
## too long and the feed tears and she moves anyway). The floodlight on the camera she is on drives her back
## two cameras; each light then needs time to cool. At the booth glass: lamp off, keep still, don't look.
## 03:20 the power goes: torch, out of the booth, the breaker by the lift needs a fuse from the maintenance
## locker on the far side. In the dark she moves only while he is not looking at her (lit by the torch); she
## comes closer in hops; staring makes the torch fail. 03:31 the power is back: into the booth again.
## Hour two (03:31-05:00): the cameras die one by one (a dead feed is static that thickens when she is there;
## its light still works). 04:05 the booth phone. 04:30 the voice at the door. 05:00 the shutter goes up and he
## walks out with her following whenever he looks away. Small scares are timed by the dream clock below.
## All text in strings.csv; the papers are JHLoreReader entries ("lore:<id>" events from the interactables).

enum Phase { WATCH1, CUT, WATCH2, EXIT }

@export var console_path: NodePath
@export var lore_path: NodePath
@export var feeds: Array[NodePath] = []
@export var floods: Array[NodePath] = []
@export var stages_root: NodePath
@export var woman_path: NodePath
@export var behind_path: NodePath
@export var other_path: NodePath
@export var lamp_light: NodePath
@export var wheelchair_path: NodePath
@export var slip_path: NodePath
@export var lift_pivot: NodePath
@export var lift_light: NodePath
@export var shutter_path: NodePath
@export var shutter_col: NodePath
@export var morning_light: NodePath
@export var door_pivot: NodePath
@export var phone_path: NodePath
@export var tape_player: NodePath
@export var breaker_path: NodePath
@export var alarm_car: NodePath
@export var power_hum: NodePath
@export var headlights: Array[NodePath] = []
@export var flashers: Array[NodePath] = []
@export var park_lights: Array[NodePath] = []
@export var emergency_lights: Array[NodePath] = []
@export var radio_sound: AudioStream
@export var static_sound: AudioStream
@export var flood_sound: AudioStream
@export var shriek: AudioStream
@export var knock_sound: AudioStream
@export var whisper: AudioStream
@export var sting: AudioStream
@export var soft_sting: AudioStream
@export var alarm_sound: AudioStream
@export var ring_sound: AudioStream
@export var breath_sound: AudioStream
@export var near_breath: AudioStream
@export var step_sounds: Array[AudioStream] = []
@export var power_down_sound: AudioStream
@export var power_up_sound: AudioStream
@export var lift_sound: AudioStream
@export var door_sound: AudioStream
@export var slam_sound: AudioStream
@export var shutter_sound: AudioStream
@export var her_voice: AudioStream
@export var tape_voice: AudioStream
@export var glass_sound: AudioStream
## Dream minutes per real second while he watches (02:00 to 05:00 is 180 minutes, minus the power cut).
@export var minutes_per_second: float = 0.2
@export var light_cooldown: float = 20.0
@export var window_seconds: float = 9.0

const START_MIN := 120  # 02:00
const CUT_MIN := 200  # 03:20
const BACK_MIN := 211  # 03:31
const END_MIN := 300  # 05:00
const WINDOW_STAGE := 6
## When each camera dies (dream minutes) in hour two.
const CAM_DEATHS := {0: 225.0, 3: 248.0, 1: 255.0, 4: 275.0}
## When each writing appears on the glass (armed at that minute, shown when he next looks up from the screens).
const BLOOD_AT := {"Blood1": 176.0, "Blood3": 218.0, "Blood2": 265.0}
const BOOTH_RECT := Rect2(-2.5, 2.5, 5.0, 5.1)  # x, z (no hops inside the booth)

var console: JHCameraConsole
var lore: JHLoreReader
var woman: Node3D
var behind: Node3D
var other: Node3D
var lamp: OmniLight3D
var wheelchair: Node3D
var slip: Node3D
var stage_marks: Array[Marker3D] = []
var flood_lights: Array[SpotLight3D] = []
var cooldowns: Array[float] = []
var dead: Array[bool] = []

var phase: Phase = Phase.WATCH1
var power_on: bool = true
var minutes: float = START_MIN
var checkpoint_min: float = START_MIN
var stage: int = -1  # -1: not on the cameras
var move_in: float = 0.0
var watch_time: float = 0.0
var at_window: bool = false
var window_left: float = 0.0
var window_look: float = 0.0
var behind_on: bool = false
var behind_seen: bool = false
var wrong_left: float = 0.0
var calls: int = 0
var lamp_on: bool = true
var _fired: Dictionary = {}
var _armed: Dictionary = {}  # small scares waiting for the next console open/close or feed
var _static: AudioStreamPlayer
var _last_feed: int = 0
var _clock_offset: float = 0.0
var _clock_back: float = 0.0
var _door_open: bool = false
var _wheel_home: Transform3D
var _ringing: String = ""
var _ring_left: float = 0.0
var _ring_player: AudioStreamPlayer3D
var _alarm_player: AudioStreamPlayer3D
var _near: AudioStreamPlayer3D
var _t: float = 0.0
# the dark stalker (power cut and the walk out)
var st_on: bool = false
var st_every: float = 5.5
var st_hop: float = 3.0
var st_stare: float = 5.0
var st_t: float = 0.0
var st_seen: float = 0.0
var st_dark: float = 0.0
var st_wait_exit: bool = false
var _grid: Array[Vector3] = []
var _exclude: Array[RID] = []
var _torch_was_on: bool = false


func _ready() -> void:
	super._ready()
	console = get_node(console_path) as JHCameraConsole
	lore = get_node_or_null(lore_path) as JHLoreReader
	for p: NodePath in feeds:
		console.feeds.append(get_node(p) as SubViewport)
		dead.append(false)
	for p: NodePath in floods:
		flood_lights.append(get_node(p) as SpotLight3D)
		cooldowns.append(0.0)
	for c: Node in get_node(stages_root).get_children():
		stage_marks.append(c as Marker3D)
	woman = get_node(woman_path) as Node3D
	behind = get_node(behind_path) as Node3D
	other = get_node(other_path) as Node3D
	lamp = get_node(lamp_light) as OmniLight3D
	wheelchair = get_node_or_null(wheelchair_path) as Node3D
	slip = get_node_or_null(slip_path) as Node3D
	woman.visible = false
	behind.visible = false
	other.visible = false
	if wheelchair != null:
		_wheel_home = wheelchair.global_transform
		wheelchair.visible = false
		_set_solid(wheelchair, false)
	if slip != null:
		slip.visible = false
	# the player's own eyes never see what only the cameras see
	player.camera.set_cull_mask_value(20, false)
	# Okabe's torch reaches further than Haru's phone
	player.phone_light.spot_range = 13.0
	player.phone_light.light_energy = 2.8
	console.feed_shown.connect(_on_feed)
	console.closed.connect(_on_console_closed)
	console.acted.connect(_on_act)
	if lore != null:
		lore.closed.connect(_on_lore_closed)
	_static = AudioStreamPlayer.new()
	_static.stream = static_sound
	_static.bus = &"SFX"
	_static.volume_db = -60.0
	add_child(_static)
	_ring_player = _player3d(get_node(phone_path) as Node3D, ring_sound, -2.0)
	_ring_player.finished.connect(func() -> void:
		if _ringing != "":
			_ring_player.play())
	_alarm_player = _player3d(get_node(alarm_car) as Node3D, alarm_sound, 2.0)
	_alarm_player.unit_size = 10.0
	_near = _player3d(woman, near_breath, -6.0)
	_near.position = Vector3(0, 1.5, 0)
	_near.unit_size = 2.5
	_near.finished.connect(func() -> void:
		if st_on and woman.visible:
			_near.play())
	EventBus.event.connect(_on_event)
	for f: String in ["booth_torch", "booth_fuse", "booth_power_out", "booth_ringing", "booth_memo", "booth_bay14"]:
		Story.clear_flag(StringName(f))
	_set_clock()


func _player3d(parent: Node3D, s: AudioStream, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"SFX"
	p.volume_db = db
	p.unit_size = 6.0
	parent.add_child(p)
	return p


func dream_ready() -> void:
	await get_tree().physics_frame
	_build_grid()
	_emit_once(&"booth_r_start")
	_radio(&"booth_radio_start", 5.0)
	await get_tree().create_timer(8.0).timeout
	_say(&"booth_line_start", 3.5)


func _emit_once(id: StringName) -> bool:
	if _fired.has(id):
		return false
	_fired[id] = true
	return true


func _radio(key: StringName, seconds: float = 4.5, speaker: StringName = &"speaker_base") -> void:
	var l := JHDialogueLine.new()
	l.style = JHDialogueLine.Style.PHONE
	l.speaker_key = speaker
	l.text_key = key
	l.duration = seconds
	l.sound = radio_sound
	hud.queue_line(l)


func _say(key: StringName, seconds: float = 3.5) -> void:
	var l := JHDialogueLine.new()
	l.style = JHDialogueLine.Style.THOUGHT
	l.text_key = key
	l.duration = seconds
	hud.queue_line(l)


func _set_clock() -> void:
	Story.set_flag(&"clock_min", int(minutes + _clock_offset))


# ------------------------------------------------------------------------------------------------ the night

func _process(delta: float) -> void:
	_t += delta
	if _ended or _busy:
		return
	for i in cooldowns.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	if _ringing != "":
		_ring_left -= delta
		if _ring_left <= 0.0:
			_stop_ring()
	if _clock_back > 0.0:
		_clock_back -= delta
		_clock_offset -= delta * 1.2
		if _clock_back <= 0.0:
			_clock_offset = 0.0
		_set_clock()
	if phase == Phase.WATCH1 or phase == Phase.WATCH2:
		var before := minutes
		minutes = minf(minutes + delta * minutes_per_second, END_MIN)
		_set_clock()
		_marks(before, minutes)
		_update_status()
		if stage >= 0 and not at_window:
			_tick_woman(delta)
		if at_window:
			_tick_window(delta)
		if wrong_left > 0.0:
			wrong_left -= delta
	elif phase == Phase.CUT and not _fired.has(&"tape_scare"):
		var tp := get_node_or_null(tape_player) as Node3D
		if tp != null and player.global_position.distance_to(tp.global_position) < 6.0:
			_fired[&"tape_scare"] = true
			_play_at(static_sound, tp.global_position + Vector3(0, 0.2, 0), -14.0, 6.0)
			_play_at(tape_voice, tp.global_position + Vector3(0, 0.2, 0), -4.0)
			_say(&"booth_line_tape", 3.0)


func _physics_process(delta: float) -> void:
	if _ended or _busy or not st_on:
		return
	_tick_stalker(delta)


## Things that happen at set times (dream minutes since midnight).
func _marks(a: float, b: float) -> void:
	var hit := func(m: float) -> bool: return a < m and b >= m
	if hit.call(128.0):
		_say(&"booth_line_read", 4.5)
	if hit.call(135.0):  # 02:15: she comes
		_radio(&"booth_radio_light")
		_place(0)
		move_in = 24.0
		hud.show_objective(&"obj_booth_light")
	if hit.call(142.0):  # 02:22: a car alarm, nobody near the car
		_car_alarm()
	if hit.call(150.0):  # 02:30: the phone, only breathing
		_ring("breath")
	if hit.call(158.0):
		_armed["bay14"] = true
	if hit.call(165.0):  # 02:45: knocking on the booth door
		_knock(3, 2.6)
		_delayed_say(&"booth_line_knock", 6.0)
	if hit.call(170.0):  # 02:50: a wheelchair in bay 14
		_show_wheelchair(true)
		_radio(&"booth_radio_bay14")
	for k: String in BLOOD_AT:
		if hit.call(BLOOD_AT[k]):
			_armed[k] = true
	if hit.call(180.0):
		_checkpoint(&"H3", 180.0)
		_radio(&"booth_radio_three")
	if hit.call(185.0):  # 03:05: the ramp light fires by itself
		_flood(flood_lights[0])
		cooldowns[0] = light_cooldown
		if console.is_open() and console.index == 0:
			console.burst(0.3)
		_radio(&"booth_radio_flood", 4.5)
	if hit.call(188.0):
		_armed["peek"] = true
	if hit.call(192.0):  # 03:12: headlights in an empty car
		_headlights()
	if hit.call(196.0):  # 03:16: her voice on the radio
		_radio(&"booth_radio_her1", 4.0, &"booth_speaker_her")
		_play_at(her_voice, player.global_position + Vector3(0, 1.0, -0.6), -14.0)
	if hit.call(float(CUT_MIN)):
		_power_cut()
	# hour two
	if hit.call(222.0):  # someone in the booth with him (booth camera only)
		behind_on = true
		behind.visible = true
	for i: int in CAM_DEATHS:
		if hit.call(CAM_DEATHS[i]):
			_kill_cam(i)
			if i == 0:
				_radio(&"booth_radio_camdead", 5.0)
			elif i == 1:
				_radio(&"booth_radio_camdead2", 5.0)
	if hit.call(232.0):
		_armed["clock"] = true
	if hit.call(240.0):
		_checkpoint(&"H4", 240.0)
		_radio(&"booth_radio_0400")
		_lift_open(14.0)
		_delayed_radio(&"booth_radio_lift", 6.0)
	if hit.call(245.0):  # 04:05: head office rings
		_ring("call")
		_radio(&"booth_radio_phone", 4.0)
	if hit.call(250.0):
		_armed["chair"] = true
	if hit.call(256.0):
		_armed["face"] = true
	if hit.call(262.0):  # footsteps all round the booth
		_circle_steps()
	if hit.call(270.0):  # 04:30: the voice asks to be let in
		_radio(&"booth_radio_wrong", 5.0)
		wrong_left = 24.0
		_knock(3, 3.5)
	if hit.call(282.0):
		_radio(&"booth_radio_her2", 4.0, &"booth_speaker_her")
		_play_at(her_voice, player.global_position + Vector3(0, 1.0, -0.6), -12.0)
	if hit.call(285.0):
		_radio(&"booth_radio_0445", 6.0)
	if hit.call(float(END_MIN)):
		_start_exit()


func _checkpoint(nm: StringName, m: float) -> void:
	var c := get_node(checkpoints_root).get_node_or_null(String(nm)) as Node3D
	if c != null:
		checkpoint = c
	checkpoint_min = m


func _delayed_say(key: StringName, after: float) -> void:
	await get_tree().create_timer(after).timeout
	if not _ended and not _busy:
		_say(key)


func _delayed_radio(key: StringName, after: float) -> void:
	await get_tree().create_timer(after).timeout
	if not _ended and not _busy:
		_radio(key)


# ------------------------------------------------------------------------------------------------ the woman

func _place(i: int) -> void:
	stage = i
	var m := stage_marks[i]
	woman.global_transform = m.global_transform
	woman.visible = true
	watch_time = 0.0


func _interval() -> float:
	var p := clampf((minutes - 135.0) / 165.0, 0.0, 1.0)
	return lerpf(30.0, 16.0, p) + randf_range(-4.0, 4.0)


func _watched() -> bool:
	return console.is_open() and stage < WINDOW_STAGE and console.index == stage and not dead[stage]


func _tick_woman(delta: float) -> void:
	if _watched():
		# she does not move while watched, but the picture tears the longer he holds on her
		watch_time += delta
		console.set_static(0.12 + watch_time * 0.09)
		_static.volume_db = lerpf(-40.0, -12.0, clampf(watch_time / 7.0, 0.0, 1.0))
		if not _static.playing:
			_static.play()
		if watch_time > 7.0:
			console.burst(0.5)
			_advance()
		return
	if console.is_open() and console.index < dead.size() and dead[console.index]:
		# a dead feed: plain snow, thicker and louder while she is standing where it looks
		var there := console.index == stage
		console.set_static((0.62 + 0.3 * absf(sin(_t * 7.0))) if there else 0.5)
		_static.volume_db = -14.0 if there else -26.0
		if not _static.playing:
			_static.play()
	elif _static.playing:
		_static.stop()
	move_in -= delta
	if move_in <= 0.0:
		_advance()


func _advance() -> void:
	move_in = _interval()
	var next := stage + 1
	if next >= WINDOW_STAGE:
		_start_window()
		return
	_place(next)
	if console.is_open() and console.index == next:
		console.burst(0.3)  # she arrives on the feed he is watching: a cut, and she is there


func _on_act(i: int) -> void:
	if i >= flood_lights.size() or not power_on:
		return
	if cooldowns[i] > 0.0:
		return
	cooldowns[i] = light_cooldown
	_flood(flood_lights[i])
	if i == stage and not at_window:
		_play_at(shriek, woman.global_position + Vector3(0, 1.5, 0), -4.0)
		console.burst(0.6)
		woman.visible = false
		var back := maxi(0, stage - 2)
		await get_tree().create_timer(0.8).timeout
		if stage >= 0 and not at_window and (phase == Phase.WATCH1 or phase == Phase.WATCH2):
			_place(back)
			move_in = _interval() + 6.0


func _flood(sp: SpotLight3D) -> void:
	_play_at(flood_sound, sp.global_position, -6.0)
	var tw := create_tween()
	tw.tween_property(sp, "light_energy", 9.0, 0.08)
	tw.tween_interval(1.8)
	tw.tween_property(sp, "light_energy", 0.0, 1.2)


func _update_status() -> void:
	if not console.is_open():
		return
	var i := console.index
	if i >= cooldowns.size():
		return
	var pre := (tr(&"booth_no_signal") + "    ") if dead[i] else ""
	if cooldowns[i] > 0.0:
		console.set_status(pre + tr(&"booth_light_wait") % int(ceil(cooldowns[i])), Color(0.9, 0.55, 0.3))
	else:
		console.set_status(pre + tr(&"booth_light_ready"), Color(0.6, 1.0, 0.6))


func _kill_cam(i: int) -> void:
	dead[i] = true
	var cam := get_node(feeds[i]).get_node_or_null("Camera") as Camera3D
	if cam != null:
		cam.cull_mask = 0
	if console.is_open() and console.index == i:
		console.burst(0.5)
		console.set_static(0.5)


func _revive_cams() -> void:
	for i in dead.size():
		dead[i] = false
		var cam := get_node(feeds[i]).get_node_or_null("Camera") as Camera3D
		if cam != null:
			cam.cull_mask = 0xFFFFF
			cam.set_cull_mask_value(18, false)


# ------------------------------------------------------------------------------------------------ the glass

func _start_window() -> void:
	at_window = true
	window_left = window_seconds
	window_look = 0.0
	if console.is_open():
		console.burst(0.4)
		console.close()
	_place(WINDOW_STAGE)
	stage = WINDOW_STAGE
	_play_at(whisper, woman.global_position + Vector3(0, 1.6, 0), -8.0)
	_radio(&"booth_radio_window", 3.5)
	hud.show_objective(&"obj_booth_still")


func _tick_window(delta: float) -> void:
	window_left -= delta
	var grace := window_seconds - window_left < 3.0  # time to reach the lamp
	if not grace:
		var lit := lamp.light_energy > 0.05
		var moving := player.noise_level() > 0.0
		var head := woman.global_position + Vector3(0, 1.55, 0)
		if _looking_at(head):
			window_look += delta
		if lit or moving or window_look > 1.6:
			at_window = false
			catch_at(head)
			return
	if window_left <= 0.0:
		at_window = false
		woman.visible = false
		_radio(&"booth_radio_gone", 4.0)
		hud.show_objective(&"obj_booth_watch" if phase == Phase.WATCH1 else &"booth_obj_watch2")
		await get_tree().create_timer(6.0).timeout
		if not _ended and stage == WINDOW_STAGE and (phase == Phase.WATCH1 or phase == Phase.WATCH2):
			_place(1)
			move_in = _interval() + 8.0


func _looking_at(p: Vector3) -> bool:
	var cam := player.camera
	var to := (p - cam.global_position).normalized()
	return (-cam.global_basis.z).dot(to) > cos(deg_to_rad(22.0))


# ------------------------------------------------------------------------------------------------ power cut

func _set_power(on: bool) -> void:
	power_on = on
	for p: NodePath in park_lights:
		var l := get_node_or_null(p) as Light3D
		if l != null:
			l.visible = on
	for p: NodePath in emergency_lights:
		var l := get_node_or_null(p) as OmniLight3D
		if l != null:
			l.light_energy = 0.0 if on else 0.55
	var glow := get_node_or_null("Booth/ScreenGlow") as Light3D
	if glow != null:
		glow.visible = on
	lamp.light_energy = 0.75 if on and lamp_on else 0.0
	var hum := get_node_or_null(power_hum) as AudioStreamPlayer
	if hum != null:
		if on and not hum.playing:
			hum.play()
		elif not on:
			hum.stop()


func _power_cut() -> void:
	phase = Phase.CUT
	_checkpoint(&"Cut", float(CUT_MIN))
	minutes = CUT_MIN
	_set_clock()
	if console.is_open():
		console.burst(0.3)
		console.close()
	_stop_ring()
	at_window = false
	wrong_left = 0.0
	stage = -1
	woman.visible = false
	behind.visible = false
	_play_at(power_down_sound, player.global_position + Vector3(0, 2.0, 0), -2.0)
	_set_power(false)
	Story.set_flag(&"booth_power_out", true)
	_radio(&"booth_radio_cut", 4.0)
	_say(&"booth_line_cut", 5.0)
	hud.show_objective(&"booth_obj_breaker" if Story.has(&"booth_torch") else &"booth_obj_torch")
	# she is somewhere on the level, far side; she starts closing in after a while
	_stalk_start(Vector3(17.5, 0, -27.0), 5.5, 3.0, 5.0, 16.0)


func _power_back() -> void:
	if power_on:
		return
	Story.clear_flag(&"booth_power_out")
	_play_at(power_up_sound, player.global_position + Vector3(0, 2.0, 0), -4.0)
	# the tubes stutter back on
	for i in 3:
		_set_power(true)
		await get_tree().create_timer(0.12 + 0.1 * i).timeout
		_set_power(false)
		await get_tree().create_timer(0.18).timeout
	_set_power(true)
	minutes = BACK_MIN
	_set_clock()
	_revive_cams()
	_radio(&"booth_radio_back", 4.0)
	_say(&"booth_line_power", 3.0)
	hud.show_objective(&"booth_obj_return")
	# she still follows him back (now he can see her without the torch); stares last longer
	st_stare = 6.0


func _start_watch2() -> void:
	phase = Phase.WATCH2
	_door(false, true)
	_stalk_stop()
	woman.visible = false
	stage = -1
	Story.clear_flag(&"booth_power_out")
	Story.set_flag(&"booth_memo", true)
	_checkpoint(&"H330", float(BACK_MIN))
	hud.show_objective(&"booth_obj_watch2")
	_delayed_say(&"booth_line_memo", 4.0)
	await get_tree().create_timer(12.0).timeout
	if phase == Phase.WATCH2 and stage < 0 and not _ended:
		_place(0)
		move_in = _interval()


# ------------------------------------------------------------------------------------------------ the stalker

func _stalk_start(at: Vector3, every: float, hop: float, stare: float, delay: float) -> void:
	st_on = true
	st_every = every
	st_hop = hop
	st_stare = stare
	st_t = -delay
	st_seen = 0.0
	st_dark = 0.0
	at_window = false
	stage = -1
	woman.global_position = at
	woman.visible = true
	_face(woman, player.global_position)


func _stalk_stop() -> void:
	st_on = false
	st_wait_exit = false
	if _near.playing:
		_near.stop()
	if st_dark > 0.0:
		st_dark = 0.0
		_dark_end()


func _build_grid() -> void:
	_grid.clear()
	_exclude = [player.get_rid()]
	for nm: String in ["GlassColW", "GlassColE", "GlassColN"]:
		var g := get_node_or_null("Booth/" + nm) as CollisionObject3D
		if g != null:
			_exclude.append(g.get_rid())
	var space := get_world_3d().direct_space_state
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 3
	q.exclude = _exclude
	var x := -19.2
	while x <= 19.3:
		var z := -35.4
		while z <= 9.3:
			var ok := true
			if z < -29.8 and (x < -17.5 or x > -14.5):
				ok = false
			if BOOTH_RECT.has_point(Vector2(x, z)):
				ok = false
			if ok:
				for y: float in [0.35, 1.1]:
					q.position = Vector3(x, y, z)
					if not space.intersect_point(q, 1).is_empty():
						ok = false
						break
			if ok:
				_grid.append(Vector3(x, 0, z))
			z += 1.5
		x += 1.5


## He sees the point if it is in front of him, nothing solid is between, and (in the dark) the torch is on it.
func _sees(p: Vector3) -> bool:
	var cam := player.camera
	var to := p - cam.global_position
	var dist := to.length()
	if dist > 24.0 or dist < 0.01:
		return false
	if (-cam.global_basis.z).dot(to / dist) < cos(deg_to_rad(36.0)):
		return false
	if not power_on and (not player.phone_light.visible or dist > 14.0):
		return dist < 2.2  # right in front of him, even the dark shows her
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, p, 3, _exclude)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _tick_stalker(delta: float) -> void:
	if st_wait_exit:
		return
	if st_dark > 0.0:
		st_dark -= delta
		if st_dark <= 0.0:
			_dark_end()
	var head := woman.global_position + Vector3(0, 1.5, 0)
	var flat := Vector2(woman.global_position.x - player.global_position.x, woman.global_position.z - player.global_position.z).length()
	_face(woman, player.global_position)
	if flat < 8.0 and not _near.playing:
		_near.play()
	elif flat >= 9.0 and _near.playing:
		_near.stop()
	if st_dark <= 0.0 and _sees(head):
		st_seen += delta
		if st_t > 0.0:
			st_t = maxf(0.0, st_t - delta * 0.5)
		if st_seen > st_stare:
			_dark_start()
		return
	st_seen = maxf(0.0, st_seen - delta * 2.0)
	st_t += delta
	if st_t >= st_every:
		st_t = 0.0
		_hop()


## Staring too long: the torch dies for a moment (in the dark) or the tubes do (on the walk out).
func _dark_start() -> void:
	st_seen = 0.0
	st_dark = 1.3
	st_t = st_every  # she moves the moment the light goes
	if not power_on:
		_torch_was_on = player.phone_light.visible
		player.phone_light.visible = false
		_say(&"booth_line_stare", 2.0)
	else:
		for p: NodePath in park_lights:
			var l := get_node_or_null(p) as Light3D
			if l != null:
				l.visible = false
	_play_at(soft_sting, player.global_position + Vector3(0, 1.5, 0), -10.0)


func _dark_end() -> void:
	if not power_on:
		if _torch_was_on and Story.has(&"booth_torch"):
			player.phone_light.visible = true
	else:
		for p: NodePath in park_lights:
			var l := get_node_or_null(p) as Light3D
			if l != null:
				l.visible = true


func _hop() -> void:
	var wp := woman.global_position
	var pp := player.global_position
	pp.y = 0.0
	var cur := Vector2(wp.x - pp.x, wp.z - pp.z).length()
	var best := Vector3.INF
	var bd := INF
	for c: Vector3 in _grid:
		if c.distance_to(wp) > st_hop + 0.6:
			continue
		if phase != Phase.EXIT and c.z < -30.0 and pp.z > -30.0:
			continue  # in the dark she does not wait in the ramp mouth
		var d := Vector2(c.x - pp.x, c.z - pp.z).length()
		if d > cur - 0.8 or d >= bd:
			continue
		if _sees(c + Vector3(0, 1.4, 0)):
			continue
		best = c
		bd = d
	if best == Vector3.INF:
		return
	woman.global_position = best
	_face(woman, pp)
	if bd < 16.0:
		_play_at(step_sounds[randi() % step_sounds.size()] if not step_sounds.is_empty() else whisper, best + Vector3(0, 0.1, 0), -8.0 + clampf(10.0 - bd, 0.0, 8.0))
	var in_booth := BOOTH_RECT.has_point(Vector2(pp.x, pp.z))
	if bd < 1.9 or (in_booth and bd < 4.2):
		catch_at(best + Vector3(0, 1.5, 0))


func _face(n: Node3D, at: Vector3) -> void:
	var d := at - n.global_position
	if Vector2(d.x, d.z).length() > 0.05:
		n.global_rotation = Vector3(0, atan2(d.x, d.z), 0)


# ------------------------------------------------------------------------------------------------ the end

func _start_exit(retry: bool = false) -> void:
	phase = Phase.EXIT
	minutes = END_MIN
	_set_clock()
	_checkpoint(&"H5", float(END_MIN))
	if console.is_open():
		console.close()
	_stop_ring()
	at_window = false
	wrong_left = 0.0
	stage = -1
	woman.visible = false
	behind.visible = false
	player.sprint_speed = 2.9
	if not retry:
		_radio(&"booth_radio_end", 6.0)
	hud.show_objective(&"booth_obj_exit")
	_door(true, false)
	_shutter_up(retry)
	# she waits in bay 14 until he steps out of the booth
	_stalk_start(Vector3(17.0, 0, -12.5), 1.5, 3.0, 5.0, 0.0)
	st_wait_exit = true


func _shutter_up(instant: bool) -> void:
	var sh := get_node_or_null(shutter_path) as Node3D
	var col := get_node_or_null(shutter_col) as CollisionObject3D
	var ml := get_node_or_null(morning_light) as OmniLight3D
	if sh == null:
		return
	if not sh.has_meta(&"home_y"):
		sh.set_meta(&"home_y", sh.position.y)
	var top: float = float(sh.get_meta(&"home_y")) + 2.75
	if instant:
		sh.position.y = top
		if col != null:
			col.collision_layer = 0
		if ml != null:
			ml.light_energy = 3.0
		return
	_play_at(shutter_sound, sh.global_position + Vector3(0, 1.5, 0), 0.0, 9.0)
	var tw := create_tween()
	tw.tween_property(sh, "position:y", top, 9.0).set_trans(Tween.TRANS_SINE)
	if ml != null:
		create_tween().tween_property(ml, "light_energy", 3.0, 8.0)
	await get_tree().create_timer(4.0).timeout
	if col != null:
		col.collision_layer = 0


func _finale() -> void:
	if _ended or _busy:
		return
	_stalk_stop()
	woman.visible = false
	_say(&"booth_line_exit", 3.0)
	_radio(&"booth_radio_final", 6.0)
	await get_tree().create_timer(6.5).timeout
	end_dream(&"dream_radio_outro")


# ------------------------------------------------------------------------------------------------ small scares

func _car_alarm() -> void:
	_alarm_player.play()
	_delayed_radio(&"booth_radio_alarm", 3.0)
	for k in 14:
		for p: NodePath in flashers:
			var f := get_node_or_null(p) as OmniLight3D
			if f != null:
				f.light_energy = 1.6 if k % 2 == 0 else 0.0
		await get_tree().create_timer(0.5).timeout
		if _busy or phase != Phase.WATCH1:
			break
	_alarm_player.stop()
	for p: NodePath in flashers:
		var f := get_node_or_null(p) as OmniLight3D
		if f != null:
			f.light_energy = 0.0


func _headlights() -> void:
	_play_at(door_sound, (get_node(headlights[0]) as Node3D).global_position, -10.0)
	for p: NodePath in headlights:
		var s := get_node_or_null(p) as SpotLight3D
		if s != null:
			create_tween().tween_property(s, "light_energy", 5.0, 0.3)
	_delayed_say(&"booth_line_headlights", 1.5)
	await get_tree().create_timer(18.0).timeout
	_headlights_off()


func _headlights_off() -> void:
	for p: NodePath in headlights:
		var s := get_node_or_null(p) as SpotLight3D
		if s != null:
			s.light_energy = 0.0


func _show_wheelchair(on: bool) -> void:
	if wheelchair != null:
		wheelchair.global_transform = _wheel_home
		wheelchair.visible = on
	if slip != null:
		slip.visible = on
	if on:
		Story.set_flag(&"booth_bay14", true)
	else:
		Story.clear_flag(&"booth_bay14")


func _ring(kind: String) -> void:
	_ringing = kind
	_ring_left = 24.0
	Story.set_flag(&"booth_ringing", true)
	_ring_player.play()


func _stop_ring() -> void:
	_ringing = ""
	Story.clear_flag(&"booth_ringing")
	if _ring_player != null:
		_ring_player.stop()


func _knock(times: int, gap: float) -> void:
	var door := get_node_or_null(door_pivot) as Node3D
	var at := door.global_position + Vector3(0.5, 1.2, 0.3) if door != null else player.global_position
	for i in times:
		_play_at(knock_sound, at, 0.0)
		await get_tree().create_timer(gap).timeout
		if _ended or _busy:
			return


func _circle_steps() -> void:
	var n := 12
	for i in n:
		var a := TAU * float(i) / n + PI * 0.5
		var at := Vector3(cos(a) * 3.3, 0.1, 5.0 + sin(a) * 3.0)
		if not step_sounds.is_empty():
			_play_at(step_sounds[i % step_sounds.size()], at, -3.0)
		await get_tree().create_timer(0.55).timeout
		if _ended or _busy:
			return
	_say(&"booth_line_steps", 3.0)


func _lift_open(stay: float) -> void:
	var pv := get_node_or_null(lift_pivot) as Node3D
	var ll := get_node_or_null(lift_light) as OmniLight3D
	if pv == null:
		return
	_play_at(lift_sound, pv.global_position + Vector3(0, 2.0, 0), 2.0, 12.0)
	if ll != null:
		ll.light_energy = 1.4
	if console.is_open() and console.index == 3:
		console.burst(0.2)
	create_tween().tween_property(pv, "rotation_degrees:y", 80.0, 2.6).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(stay).timeout
	_lift_close()


func _lift_close() -> void:
	var pv := get_node_or_null(lift_pivot) as Node3D
	var ll := get_node_or_null(lift_light) as OmniLight3D
	if pv != null and pv.rotation_degrees.y > 1.0:
		create_tween().tween_property(pv, "rotation_degrees:y", 0.0, 2.0)
	if ll != null:
		ll.light_energy = 0.0


func _door(open: bool, slam: bool) -> void:
	var pv := get_node_or_null(door_pivot) as Node3D
	if pv == null or _door_open == open:
		return
	_door_open = open
	_play_at(slam_sound if slam else door_sound, pv.global_position + Vector3(0.5, 1.2, 0), -2.0)
	create_tween().tween_property(pv, "rotation_degrees:y", -100.0 if open else 0.0, 0.25 if slam else 1.2)


## Her face, one frame, right in front of the camera he is looking through.
func _face_on(i: int) -> void:
	var cam := get_node(feeds[i]).get_node_or_null("Camera") as Camera3D
	if cam == null:
		return
	var p := cam.global_position - cam.global_basis.z * 0.7
	other.global_position = Vector3(p.x, cam.global_position.y - 1.6, p.z)
	_face(other, cam.global_position)
	other.visible = true
	_play_at(soft_sting, player.global_position + Vector3(0, 1.6, 0), -2.0)
	await get_tree().create_timer(0.14).timeout
	other.visible = false
	console.burst(0.25)


func _peek() -> void:
	var m := get_node_or_null("ScareSpots/Peek") as Node3D
	if m == null:
		return
	other.global_transform = m.global_transform
	other.visible = true
	await get_tree().create_timer(0.8).timeout
	other.visible = false


# ------------------------------------------------------------------------------------------------ the booth

func _on_event(id: StringName, _d: Dictionary) -> void:
	match id:
		&"booth_cams":
			if not power_on or phase == Phase.CUT or phase == Phase.EXIT:
				hud.show_thought(&"booth_no_power" if not power_on else &"booth_line_exit", 2.5)
				return
			if at_window:
				hud.show_thought(&"thought_booth_no_cams", 2.0)
				return
			player.controls_enabled = false
			console.open(_last_feed)
			if _armed.has("clock"):
				_armed.erase("clock")
				_clock_back = 8.0
				_delayed_say(&"booth_line_clock", 3.0)
		&"booth_lamp":
			if not power_on:
				return
			lamp_on = lamp.light_energy <= 0.05
			lamp.light_energy = 0.75 if lamp_on else 0.0
		&"booth_radio_call":
			if wrong_left > 0.0 or phase == Phase.CUT:
				_play_at(static_sound, player.global_position, -10.0, 2.0)
				return
			_radio(StringName("booth_radio_call%d" % (calls % 4)), 3.5)
			calls += 1
		&"booth_door_try":
			if wrong_left > 0.0:
				# he opens it for the voice: whatever is outside is not the voice on the radio
				wrong_left = 0.0
				_door(true, false)
				var dp := get_node_or_null(door_pivot) as Node3D
				catch_at((dp.global_position if dp != null else player.global_position) + Vector3(0.5, 1.6, 0.6))
			elif phase == Phase.CUT or phase == Phase.EXIT:
				if not _door_open:
					_door(true, false)
					if phase == Phase.CUT:
						hud.show_thought(&"booth_line_door_cut", 3.0)
			else:
				hud.show_thought(&"thought_booth_door", 4.0)
		&"booth_torch_taken":
			_say(&"booth_line_torch", 3.0)
			if phase == Phase.CUT and not power_on:
				hud.show_objective(&"booth_obj_fit" if Story.has(&"booth_fuse") else &"booth_obj_breaker")
		&"booth_breaker_look":
			_say(&"booth_line_nofuse", 4.5)
			hud.show_objective(&"booth_obj_fuse")
		&"booth_mlocker":
			if lore != null:
				lore.open(&"report")
			if not Story.has(&"booth_fuse"):
				Story.set_flag(&"booth_fuse", true)
				_say(&"booth_line_fuse", 3.0)
				if not power_on:
					hud.show_objective(&"booth_obj_fit")
				_steps_behind()
		&"booth_breaker_fit":
			_power_back()
		&"booth_phone_answer":
			var kind := _ringing
			_stop_ring()
			if kind == "breath":
				_play_at(breath_sound, (get_node(phone_path) as Node3D).global_position, -6.0)
				_say(&"booth_line_breath", 4.0)
			elif kind == "call" and lore != null:
				lore.open(&"call")
		&"booth_phone_idle":
			_say(&"booth_line_phone_dead", 2.5)
		&"zone_enter:booth_inside":
			if phase == Phase.CUT and power_on:
				_start_watch2()
		&"zone_exit:booth_inside":
			if phase == Phase.EXIT and st_wait_exit:
				st_wait_exit = false
				st_t = 0.0
		&"zone_enter:booth_near_lift":
			if phase == Phase.CUT and not power_on and _emit_once(&"lift_cut"):
				_lift_open(10.0)
				_delayed_say(&"booth_line_lift", 2.5)
		&"zone_enter:booth_daylight":
			if phase == Phase.EXIT:
				_finale()


func _on_lore_closed(id: StringName) -> void:
	if id == &"call" and _emit_once(&"after_call"):
		_delayed_radio(&"booth_radio_after_call", 1.5)


func _steps_behind() -> void:
	await get_tree().create_timer(2.5).timeout
	if _ended or _busy or step_sounds.is_empty():
		return
	for i in 3:
		var back := player.global_position + player.global_basis.z * (5.0 - i * 0.8)
		_play_at(step_sounds[i % step_sounds.size()], back + Vector3(0, 0.1, 0), -4.0)
		await get_tree().create_timer(0.6).timeout


func _on_feed(i: int) -> void:
	_last_feed = i
	watch_time = 0.0
	console.set_static(0.5 if dead[i] else 0.12)
	if other.visible:
		other.visible = false  # the bay 14 figure: gone the next time he looks
	if i == 2 and wheelchair != null and wheelchair.visible and _emit_once(&"bay14b"):
		_radio(&"booth_radio_bay14b")
	if i == 2 and _armed.has("bay14"):
		_armed.erase("bay14")
		var m := get_node_or_null("ScareSpots/Bay14") as Node3D
		if m != null:
			other.global_transform = m.global_transform
			other.visible = true
	elif i == 4 and _armed.has("peek") and not dead[4]:
		_armed.erase("peek")
		_peek()
	elif _armed.has("face") and not dead[i] and i != stage:
		_armed.erase("face")
		_face_on(i)
	if i == 5 and behind_on and not behind_seen:
		behind_seen = true
		_play_at(sting, player.global_position + player.global_basis.z * 0.8 + Vector3(0, 1.6, 0), -2.0)
		console.burst(0.25)


func _on_console_closed() -> void:
	console.set_status("")
	if _static.playing:
		_static.stop()
	if not _busy:
		player.controls_enabled = true
	other.visible = false
	if behind_seen and behind_on:
		behind_on = false
		behind.visible = false
		if _emit_once(&"behind"):
			_radio(&"booth_radio_behind")
	# what is waiting when he looks up from the screens
	for k: String in BLOOD_AT:
		if _armed.has(k):
			_armed.erase(k)
			var l := get_node_or_null("Booth/" + k) as Node3D
			if l != null:
				l.visible = true
				_play_at(glass_sound, l.global_position, -6.0)
				_play_at(soft_sting, player.global_position + Vector3(0, 1.6, 0), -6.0)
				if _emit_once(&"blood_line"):
					_delayed_say(&"booth_line_blood", 1.2)
			break
	if _armed.has("chair") and wheelchair != null and not at_window:
		_armed.erase("chair")
		wheelchair.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.5, 0.0, 0.5))
		wheelchair.visible = true
		if slip != null:
			slip.visible = false
		Story.clear_flag(&"booth_bay14")
		_play_at(sting, player.global_position + Vector3(0, 1.6, -1.0), -4.0)
		_delayed_say(&"booth_line_chair", 1.5)
		_chair_back()


func _chair_back() -> void:
	await get_tree().create_timer(20.0).timeout
	if wheelchair != null and not _ended:
		_show_wheelchair(true)


func _play_at(s: AudioStream, at: Vector3, db: float, max_seconds: float = 0.0) -> void:
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"SFX"
	p.volume_db = db
	p.unit_size = 6.0
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)
	if max_seconds > 0.0:
		var wr: WeakRef = weakref(p)
		get_tree().create_timer(max_seconds).timeout.connect(func() -> void:
			var n := wr.get_ref() as Node
			if n != null:
				n.queue_free())


func _set_solid(n: Node, on: bool) -> void:
	for c: Node in n.get_parent().get_children():
		if c is StaticBody3D and String(c.name).begins_with(String(n.name)):
			(c as StaticBody3D).collision_layer = 3 if on else 0


# ------------------------------------------------------------------------------------------------ retry

func on_retry() -> void:
	at_window = false
	wrong_left = 0.0
	_stop_ring()
	_alarm_player.stop()
	_headlights_off()
	_stalk_stop()
	_lift_close()
	_clock_back = 0.0
	_clock_offset = 0.0
	other.visible = false
	behind.visible = false
	behind_on = false
	woman.visible = false
	stage = -1
	if console.is_open():
		console.close()
	minutes = checkpoint_min
	_set_clock()
	# small scares after the checkpoint can happen again; writing from after it is wiped off
	_armed.clear()
	for k: String in BLOOD_AT:
		var l := get_node_or_null("Booth/" + k) as Node3D
		if l != null and float(BLOOD_AT[k]) >= checkpoint_min:
			l.visible = false
	if minutes < 222.0:
		behind_seen = false
		_fired.erase(&"behind")
	_show_wheelchair(minutes >= 170.0)
	_revive_cams()
	for i: int in CAM_DEATHS:
		if float(CAM_DEATHS[i]) < minutes:
			_kill_cam(i)
	lamp_on = true
	var nm := String(checkpoint.name) if checkpoint != null else "Start"
	match nm:
		"Cut":
			power_on = true
			_door(false, true)
			_power_cut()
		"H5":
			_set_power(true)
			Story.clear_flag(&"booth_power_out")
			_door_open = false
			_start_exit(true)
		_:
			phase = Phase.WATCH1 if minutes < CUT_MIN else Phase.WATCH2
			_set_power(true)
			Story.clear_flag(&"booth_power_out")
			_door(false, true)
			player.sprint_speed = sprint_speed
			if minutes >= 135.0:
				_place(0)
				move_in = _interval() + 6.0
