class_name LPNightWalkLevel
extends Node3D
## Part 2 level logic specific to this game: stepping out of the flat, the Mrs. Sonoda scare at the
## front door, the evening clerk's handover at the store, and the end card. Lines, objectives, tasks
## and the quieter story beats are data (.tres) played by the core systems; this script only moves
## people and the camera when those beats emit their events.

@export var player_path: NodePath
@export var hud_path: NodePath
@export var menus_path: NodePath
@export var start_marker: NodePath
@export var sonoda_path: NodePath
@export var sonoda_door_marker: NodePath
## Where she is standing when Haru turns round (just behind her, towards the stairs).
@export var sonoda_scare_marker: NodePath
## A loud sting layered on top of the scare's impact.
@export var shriek: AudioStream
@export var clerk_path: NodePath
## Where the clerk walks: counter -> time clock, and time clock -> out of the shop and away.
@export var clerk_to_clock: Array[NodePath] = []
@export var clerk_leave: Array[NodePath] = []
@export var lost_door_marker: NodePath
@export var scare_sound: AudioStream
## Played with scare_sound at the moment Haru sees her: a second, low hit so the scare lands hard.
@export var scare_hit: AudioStream
## A breath just behind Haru before she turns round.
@export var breath_sound: AudioStream
## The phone vibrating in Haru's pocket until she answers.
@export var ring_sound: AudioStream
## Haru's phone, held up in view while it rings and during the call (same model and look as in Part 1).
@export var phone_model: PackedScene
@export var phone_material: Material
## Font for the phone's call screen.
@export var phone_font: Font
## Knocks from behind the Lost Property door, and the light that leaks out under it.
@export var knock_sound: AudioStream
@export var lost_door_light: NodePath
@export var door_sound: AudioStream
@export var clock_sound: AudioStream

var player: JHPlayer
var hud: JHHud
var menus: JHMenus
var sonoda: JHNpcActor
var clerk: JHNpcActor
var _ending: bool = false
var _ringing: bool = false
var _ring_player: AudioStreamPlayer
var _phone: Node3D
var _phone_screen: LPPhoneCallScreen
var _door_light: OmniLight3D
var _door_light_base: float = 0.0
var _knocked_near: bool = false


func _ready() -> void:
	player = get_node(player_path) as JHPlayer
	hud = get_node(hud_path) as JHHud
	menus = get_node(menus_path) as JHMenus
	sonoda = get_node(sonoda_path) as JHNpcActor
	clerk = get_node(clerk_path) as JHNpcActor
	EventBus.event.connect(_on_event)
	_door_light = get_node_or_null(lost_door_light) as OmniLight3D
	if _door_light != null:
		_door_light_base = _door_light.light_energy
	EventBus.state_loaded.connect(_sync_from_flags)
	menus.restart_requested.connect(restart)
	if SaveSystem.loading:
		return
	Story.reset()
	LPGame.apply_night_flags()
	sonoda.visible = false
	if LPGame.night() > 1:
		# Sasaki only works the evening of the first night; after that Haru is alone from the start
		clerk.visible = false
		clerk.remove_from_group(&"door_opener")
		clerk.process_mode = Node.PROCESS_MODE_DISABLED
	if DevLaunch.args.has("marker") or DevLaunch.args.has("shots"):
		hud.fade_to(0.0, 0.0)
	else:
		_start.call_deferred()


func _start() -> void:
	if not is_inside_tree():
		return
	player.controls_enabled = false
	var m := get_node(start_marker) as Node3D
	player.teleport_to(m.global_transform)
	hud.fade_to(1.0, 0.0)
	await get_tree().create_timer(1.0).timeout
	hud.fade_to(0.0, 2.5)
	await get_tree().create_timer(1.5).timeout
	player.controls_enabled = true
	hud.show_objective(&"objective_lock")


func _on_event(id: StringName, _d: Dictionary) -> void:
	if String(id).begins_with("phone_ring"):
		_start_ringing(String(id).trim_prefix("phone_ring").trim_prefix(":"))
		return
	match id:
		&"door_locked":
			if LPGame.night() == 1:
				_sonoda_scare()
			else:
				_quiet_leave()
		&"phone_call_out":
			_call_out()
		&"clock_out":
			_clock_out()
		&"sasaki_to_back":
			_clerk_walk(clerk_to_clock, &"sasaki_at_clock")
			hud.show_objective(&"objective_follow")
		&"clock_ready":
			hud.show_objective(&"objective_clock")
		&"sasaki_look_door":
			var d := get_node_or_null(lost_door_marker) as Node3D
			if d != null:
				clerk.face(d.global_position)
				_knock(d.global_position, 1.2)
		&"sasaki_leave":
			_clerk_leaves()
		&"part2_end":
			_end()


# --- the front door ----------------------------------------------------------

## Where Mrs. Sonoda's face is right now (she is hunched, so not at a fixed height).
func _sonoda_face() -> Vector3:
	return sonoda.face_point()


func _sonoda_scare() -> void:
	player.controls_enabled = false
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	# she is suddenly standing right behind Haru, between her and the stairs
	sonoda.global_position = (get_node(sonoda_scare_marker) as Node3D).global_position
	sonoda.look_at(Vector3(player.global_position.x, sonoda.global_position.y, player.global_position.z), Vector3.UP, true)
	sonoda.visible = true
	# a breath, close, behind Haru's shoulder; then nothing
	if breath_sound != null:
		_play(breath_sound, _sonoda_face(), -2.0)
	await get_tree().create_timer(1.8).timeout
	# Haru spins round: the turn is fast and the hit lands as her face fills the view
	# she is small and bent over: Haru has to look down into her face
	var turn := player.look_toward(_sonoda_face(), 0.32)
	await get_tree().create_timer(0.22).timeout
	JHJumpscare.hit(self, [scare_sound, scare_hit, shriek] as Array[AudioStream], 6.0)
	await turn.finished
	await get_tree().create_timer(2.6).timeout  # she just stares
	Story.set_flag(&"sonoda_seen", true)  # the beat with her lines fires on this flag
	await get_tree().create_timer(7.5).timeout
	var door := get_node(sonoda_door_marker) as Node3D
	await sonoda.walk_path([door.global_position] as Array[Vector3])
	if door_sound != null:
		_play(door_sound, door.global_position, -4.0)
	sonoda.visible = false
	await get_tree().create_timer(0.8).timeout
	Story.set_flag(&"sonoda_gone", true)
	player.controls_enabled = true
	await get_tree().create_timer(4.0).timeout
	hud.show_objective(&"objective_walk")


## Nights 2-5: no one on the landing; Haru just goes.
func _quiet_leave() -> void:
	player.controls_enabled = false
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree():
		return
	Story.set_flag(&"sonoda_gone", true)
	player.controls_enabled = true
	await get_tree().create_timer(2.0).timeout
	hud.show_objective(&"objective_walk_n")


# --- the store ---------------------------------------------------------------

func _path(list: Array[NodePath]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: NodePath in list:
		var n := get_node_or_null(p) as Node3D
		if n != null:
			out.append(n.global_position)
	return out


func _clerk_walk(points: Array[NodePath], flag_when_done: StringName) -> void:
	await clerk.walk_path(_path(points))
	if not is_inside_tree():
		return
	clerk.face(player.global_position)
	Story.set_flag(flag_when_done, true)


func _clerk_leaves() -> void:
	# punch out first, then walk out of the shop without looking back
	await clerk.face(clerk.global_position + Vector3(0, 0, -1))  # the time clock is on the back wall
	await clerk.play_once(&"Interact")
	if clock_sound != null:
		_play(clock_sound, clerk.global_position + Vector3.UP, -2.0)
	await get_tree().create_timer(0.6).timeout
	await clerk.walk_path(_path(clerk_leave))
	clerk.visible = false
	clerk.remove_from_group(&"door_opener")
	Story.set_flag(&"sasaki_gone", true)


func _end() -> void:
	if _ending:
		return
	_ending = true
	Story.set_flag(&"part2_done", true)
	await get_tree().create_timer(2.5).timeout
	player.controls_enabled = false
	hud.fade_to(1.0, 2.0)
	await get_tree().create_timer(2.6).timeout
	menus.show_end_screen(3.0)


## A sound with no position (in Haru's head): for the scare hit and the phone in her pocket.
func _play_flat(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = &"SFX"
	p.volume_db = db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


## Shakes the view for `seconds`, `strength` metres at the start and fading out.
func _shake(seconds: float, strength: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var t := 0.0
	while t < seconds and is_inside_tree():
		var k := strength * (1.0 - t / seconds)
		cam.h_offset = randf_range(-k, k)
		cam.v_offset = randf_range(-k, k)
		await get_tree().process_frame
		t += get_process_delta_time()
	cam.h_offset = 0.0
	cam.v_offset = 0.0


# --- the phone -----------------------------------------------------------------

## Seconds a call rings before it stops (a missed call).
const RING_SECONDS := 25.0
var _call_id: String = ""
var _ring_started: float = 0.0


func _start_ringing(call_id: String = "") -> void:
	if _ringing:
		return
	_call_id = call_id if call_id != "" else "walk"
	_ringing = true
	_ring_started = Story.now()
	_show_phone(&"phone_incoming")
	_ring_loop()
	EventBus.prompt_changed.emit(tr(&"prompt_answer_phone"), -1.0)


func _stop_ringing() -> void:
	_ringing = false
	if is_instance_valid(_ring_player):
		_ring_player.stop()
		_ring_player.queue_free()
	EventBus.prompt_changed.emit("", -1.0)


## Haru phones Mr. Kuroda (night 4): the ringing tone in her ear.
func _call_out() -> void:
	_show_phone(&"phone_outgoing")
	if _phone_screen != null:
		_phone_screen.set_outgoing(true)
	Story.set_flag(&"calling_kuroda", true)
	_hide_phone_after(14.0)


func _ring_loop() -> void:
	while _ringing and is_inside_tree():
		if ring_sound != null:
			_ring_player = _play_flat(ring_sound, -2.0)
			await _ring_player.finished
		else:
			await get_tree().create_timer(1.0).timeout
		if _ringing:
			await get_tree().create_timer(0.6).timeout


func _process(_delta: float) -> void:
	if _ringing and player.controls_enabled and Input.is_action_just_pressed(&"interact"):
		_stop_ringing()
		Story.add_count(&"run_calls_answered")
		Story.set_flag(StringName("call_%s_answered" % _call_id), true)
		EventBus.event.emit(&"phone_answered", {})
		EventBus.event.emit(StringName("phone_answered:%s" % _call_id), {})
		if _phone_screen != null:
			_phone_screen.set_ringing(false)
		_hide_phone_after(7.5)
	elif _ringing and Story.now() - _ring_started > RING_SECONDS:
		# nobody picked up: the phone goes quiet in her hand
		_stop_ringing()
		Story.set_flag(StringName("call_%s_missed" % _call_id), true)
		EventBus.event.emit(StringName("phone_missed:%s" % _call_id), {})
		_hide_phone_after(1.0)
	if _ringing and _phone != null:
		# the phone buzzes in her hand
		_phone.rotation_degrees.z = sin(Time.get_ticks_msec() * 0.09) * 2.5 if fmod(Time.get_ticks_msec() * 0.001, 1.2) < 0.8 else 0.0
	if _door_light != null:
		_door_light.visible = Story.has(&"door_light")
		_door_light.light_energy = _door_light_base * (0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.0021)) * randf_range(0.7, 1.0))
		var d := get_node_or_null(lost_door_marker) as Node3D
		if not _knocked_near and d != null and Story.has(&"sasaki_gone") == false and Story.has(&"clocked_in") \
				and player.global_position.distance_to(d.global_position) < 1.9:
			_knocked_near = true
			_knock(d.global_position, 0.0)


## Haru holds her phone up in view; the screen shows `key` (caller / call state).
func _show_phone(key: StringName) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or phone_model == null:
		return
	if _phone == null:
		_phone = Node3D.new()
		_phone.name = "HeldPhone"
		cam.add_child(_phone)
		var m := phone_model.instantiate() as Node3D
		# the model lies flat (length along x, screen up): stand it up facing the camera, 15 cm long
		m.basis = Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)).scaled(Vector3.ONE * (0.15 / 54.8))
		_phone.add_child(m)
		if phone_material != null:
			for c: Node in m.find_children("*", "MeshInstance3D", true, false):
				(c as MeshInstance3D).material_override = phone_material
		# the call screen: UI drawn into a texture that lies on the phone's glass
		_phone_screen = LPPhoneCallScreen.new()
		_phone_screen.name = "Screen"
		_phone_screen.font = phone_font
		_phone.add_child(_phone_screen)
		var glass := MeshInstance3D.new()
		glass.name = "Glass"
		var q := QuadMesh.new()
		q.size = Vector2(0.0705, 0.141)  # the phone is 7.8 x 15 cm; leave a thin black bezel
		glass.mesh = q
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_texture = _phone_screen.get_texture()
		sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		glass.material_override = sm
		glass.position = Vector3(0, 0, 0.0079)
		_phone.add_child(glass)
		var glow := OmniLight3D.new()
		glow.light_color = Color(0.7, 0.85, 1.0)
		glow.light_energy = 0.35
		glow.omni_range = 0.6
		glow.position = Vector3(0, 0, 0.08)
		_phone.add_child(glow)
	# held in the right hand, low, turned toward the eyes so the whole screen is seen
	_phone.position = Vector3(0.068, -0.055, -0.225)
	# screen square on to the eye (its +Z points straight back at the camera), with a slight hand roll
	_phone.basis = Basis.looking_at(_phone.position.normalized(), Vector3.UP) * Basis(Vector3(0, 0, 1), deg_to_rad(-3.0))
	_phone_screen.set_ringing(key == &"phone_incoming")
	_phone.visible = true


func _hide_phone_after(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	if _phone != null and not _ringing:
		_phone.visible = false


func _knock(at: Vector3, delay: float) -> void:
	if knock_sound == null:
		return
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	_play(knock_sound, at, 2.0)


func _play(stream: AudioStream, at: Vector3, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = &"SFX"
	p.volume_db = db
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)


## Shift over and clocked out: the night ends, a day card, the next night at home.
func _clock_out() -> void:
	if _ending:
		return
	_ending = true
	player.controls_enabled = false
	await get_tree().create_timer(1.5).timeout
	hud.fade_to(1.0, 2.0)
	await get_tree().create_timer(2.2).timeout
	if is_inside_tree():
		LPGame.finish_night(get_tree())


func _sync_from_flags() -> void:
	sonoda.visible = false
	clerk.visible = not Story.has(&"sasaki_gone") and LPGame.night() == 1
	hud.fade_to(0.0, 0.0)
	player.controls_enabled = true


func restart() -> void:
	Story.reset()
	get_tree().paused = false
	get_tree().reload_current_scene()
