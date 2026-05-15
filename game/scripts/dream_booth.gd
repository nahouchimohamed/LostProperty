class_name LPDreamBooth
extends LPDreamLevel
## Dream "The radio": the night guard Okabe, 02:00 to 05:00 in his booth. The woman is on one camera at a
## time and moves on while nobody watches her (watch her too long and the feed tears and she moves anyway).
## The floodlight on the camera she is on drives her back two cameras; each light then needs time to cool.
## When she reaches the booth glass: lamp off, keep still, don't look at her. At 04:30 the radio asks him to
## open the door; the rules on the wall say the door stays shut till five. The radio lines that happen once
## are story beats (fired by events from here); the ones that repeat are queued here (text in strings.csv).

@export var console_path: NodePath
@export var feeds: Array[NodePath] = []
@export var floods: Array[NodePath] = []
@export var stages_root: NodePath
@export var woman_path: NodePath
@export var behind_path: NodePath
@export var lamp_light: NodePath
@export var wheelchair_path: NodePath
@export var radio_sound: AudioStream
@export var static_sound: AudioStream
@export var flood_sound: AudioStream
@export var shriek: AudioStream
@export var knock_sound: AudioStream
@export var whisper: AudioStream
@export var sting: AudioStream
## Dream minutes per real second (02:00 to 05:00 = 180 minutes).
@export var minutes_per_second: float = 0.5
@export var light_cooldown: float = 20.0
@export var window_seconds: float = 9.0

const START_MIN := 120  # 02:00
const END_MIN := 300  # 05:00
const WINDOW_STAGE := 6

var console: JHCameraConsole
var woman: Node3D
var behind: Node3D
var lamp: OmniLight3D
var wheelchair: Node3D
var stage_marks: Array[Marker3D] = []
var flood_lights: Array[SpotLight3D] = []
var cooldowns: Array[float] = []

var minutes: float = START_MIN
var checkpoint_min: float = START_MIN
var stage: int = -1  # -1: not come yet
var move_in: float = 0.0
var watch_time: float = 0.0
var at_window: bool = false
var window_left: float = 0.0
var window_look: float = 0.0
var behind_on: bool = false
var behind_seen: bool = false
var wrong_left: float = 0.0
var calls: int = 0
var _fired: Dictionary = {}
var _static: AudioStreamPlayer
var _sfx: AudioStreamPlayer3D
var _last_feed: int = 0


func _ready() -> void:
	super._ready()
	console = get_node(console_path) as JHCameraConsole
	for p: NodePath in feeds:
		console.feeds.append(get_node(p) as SubViewport)
	for p: NodePath in floods:
		flood_lights.append(get_node(p) as SpotLight3D)
		cooldowns.append(0.0)
	for c: Node in get_node(stages_root).get_children():
		stage_marks.append(c as Marker3D)
	woman = get_node(woman_path) as Node3D
	behind = get_node(behind_path) as Node3D
	lamp = get_node(lamp_light) as OmniLight3D
	wheelchair = get_node_or_null(wheelchair_path) as Node3D
	woman.visible = false
	behind.visible = false
	if wheelchair != null:
		wheelchair.visible = false
		_set_solid(wheelchair, false)
	# the player's own eyes never see what only the cameras see
	player.camera.set_cull_mask_value(20, false)
	console.feed_shown.connect(_on_feed)
	console.closed.connect(_on_console_closed)
	console.acted.connect(_on_act)
	_static = AudioStreamPlayer.new()
	_static.stream = static_sound
	_static.bus = &"SFX"
	_static.volume_db = -60.0
	add_child(_static)
	_sfx = AudioStreamPlayer3D.new()
	_sfx.bus = &"SFX"
	_sfx.unit_size = 6.0
	add_child(_sfx)
	EventBus.event.connect(_on_event)
	Story.set_flag(&"clock_min", int(minutes))


func dream_ready() -> void:
	_emit_once(&"booth_r_start")
	await get_tree().create_timer(8.0).timeout
	_emit_once(&"booth_r_start2")


func _emit_once(id: StringName) -> void:
	if _fired.has(id):
		return
	_fired[id] = true
	EventBus.event.emit(id, {})


func _radio(key: StringName, seconds: float = 4.0) -> void:
	var l := JHDialogueLine.new()
	l.style = JHDialogueLine.Style.PHONE
	l.speaker_key = &"speaker_base"
	l.text_key = key
	l.duration = seconds
	l.sound = radio_sound
	hud.queue_line(l)


# ------------------------------------------------------------------------------------------------ the night

func _process(delta: float) -> void:
	if _ended or _busy:
		return
	var before := minutes
	minutes = minf(minutes + delta * minutes_per_second, END_MIN)
	Story.set_flag(&"clock_min", int(minutes))
	_marks(before, minutes)
	for i in cooldowns.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	_update_status()
	if stage >= 0 and not at_window:
		_tick_woman(delta)
	if at_window:
		_tick_window(delta)
	if wrong_left > 0.0:
		wrong_left -= delta


## Things that happen at set times (dream minutes since midnight).
func _marks(a: float, b: float) -> void:
	var hit := func(m: float) -> bool: return a < m and b >= m
	if hit.call(135.0):  # 02:15
		_emit_once(&"booth_r_light")
		stage = 0
		_place(0)
		move_in = 24.0
		hud.show_objective(&"obj_booth_light")
	if hit.call(170.0):  # 02:50: something in bay 14
		if wheelchair != null:
			wheelchair.visible = true
		_emit_once(&"booth_r_bay14")
	if hit.call(180.0):
		checkpoint_min = 180.0
	if hit.call(220.0):  # 03:40: someone in the booth (on camera only)
		behind_on = true
		behind.visible = true
	if hit.call(240.0):
		checkpoint_min = 240.0
		_emit_once(&"booth_r_0400")
	if hit.call(270.0):  # 04:30: the voice asks to be let in
		_emit_once(&"booth_r_wrong")
		wrong_left = 24.0
		_knock()
	if hit.call(END_MIN):
		_emit_once(&"booth_r_end")
		_finish()


func _finish() -> void:
	woman.visible = false
	stage = -1
	if console.is_open():
		console.close()
	await get_tree().create_timer(6.0).timeout
	end_dream(&"dream_radio_outro")


# ------------------------------------------------------------------------------------------------ the woman

func _place(i: int) -> void:
	stage = i
	var m := stage_marks[i]
	woman.global_transform = m.global_transform
	woman.visible = true
	watch_time = 0.0


func _interval() -> float:
	var p := clampf((minutes - 135.0) / 165.0, 0.0, 1.0)
	return lerpf(30.0, 15.0, p) + randf_range(-4.0, 4.0)


func _watched() -> bool:
	return console.is_open() and stage < WINDOW_STAGE and console.index == stage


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
	if _static.playing:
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
	if i >= flood_lights.size():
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
		if stage >= 0 and not at_window:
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
	if cooldowns[i] > 0.0:
		console.set_status(tr(&"booth_light_wait") % int(ceil(cooldowns[i])), Color(0.9, 0.55, 0.3))
	else:
		console.set_status(tr(&"booth_light_ready"), Color(0.6, 1.0, 0.6))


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
		hud.show_objective(&"obj_booth_watch")
		await get_tree().create_timer(6.0).timeout
		if not _ended and stage == WINDOW_STAGE:
			_place(1)
			move_in = _interval() + 8.0


func _looking_at(p: Vector3) -> bool:
	var cam := player.camera
	var to := (p - cam.global_position).normalized()
	return (-cam.global_basis.z).dot(to) > cos(deg_to_rad(22.0))


# ------------------------------------------------------------------------------------------------ the booth

func _on_event(id: StringName, _d: Dictionary) -> void:
	match id:
		&"booth_cams":
			if at_window:
				hud.show_thought(&"thought_booth_no_cams", 2.0)
				return
			player.controls_enabled = false
			console.open(_last_feed)
		&"booth_lamp":
			lamp.light_energy = 0.0 if lamp.light_energy > 0.05 else 0.75
		&"booth_radio_call":
			if wrong_left > 0.0:
				_play_at(static_sound, player.global_position, -10.0)
				return
			_radio(StringName("booth_radio_call%d" % (calls % 3)), 3.5)
			calls += 1
		&"booth_door_try":
			if wrong_left > 0.0:
				# he opens it for the voice: whatever is outside is not the voice on the radio
				wrong_left = 0.0
				var door := get_node_or_null("Booth/Door") as Node3D
				catch_at((door.global_position if door != null else player.global_position) + Vector3(0, 1.6, 0.4))
			else:
				hud.show_thought(&"thought_booth_door", 4.0)


func _on_feed(i: int) -> void:
	_last_feed = i
	watch_time = 0.0
	console.set_static(0.12)
	if i == 2 and wheelchair != null and wheelchair.visible:
		_emit_once(&"booth_r_bay14b")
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
	if behind_seen and behind_on:
		behind_on = false
		behind.visible = false
		_emit_once(&"booth_r_behind")


func _knock() -> void:
	var door := get_node_or_null("Booth/Door") as Node3D
	var at := door.global_position + Vector3(0, 1.2, 0.3) if door != null else player.global_position
	for i in 3:
		_play_at(knock_sound, at, 0.0)
		await get_tree().create_timer(3.5).timeout
		if wrong_left <= 0.0 or _ended:
			return


func _play_at(s: AudioStream, at: Vector3, db: float) -> void:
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


func _set_solid(n: Node, on: bool) -> void:
	for c: Node in n.get_parent().get_children():
		if c is StaticBody3D and String(c.name).begins_with(String(n.name)):
			(c as StaticBody3D).collision_layer = 3 if on else 0


func on_retry() -> void:
	at_window = false
	wrong_left = 0.0
	minutes = checkpoint_min
	Story.set_flag(&"clock_min", int(minutes))
	lamp.light_energy = 0.75
	if console.is_open():
		console.close()
	if minutes >= 135.0:
		_place(0)
		move_in = _interval() + 6.0
	else:
		stage = -1
		woman.visible = false
	behind.visible = false
	behind_on = false
	if minutes < 220.0:
		behind_seen = false
		_fired.erase(&"booth_r_behind")
	if minutes < 270.0:
		_fired.erase(&"booth_r_wrong")
