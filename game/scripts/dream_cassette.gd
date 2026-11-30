class_name LPDreamCassette
extends LPDreamLevel
## Dream "The Cassette": 16 December, Minami High after dark, the 49th day after Yui Fujimura vanished in a
## game of hide-and-seek. Mio Kanzaki goes back in for the four tapes Yui hid. The school is dark; Mio's
## torch runs on batteries.
## Acts 1-2: the one who is It (Inoue Sachiko, 1987) moves only while no light is on her: the torch beam (in
## its cone, in range, nothing in between) or a room whose lights are switched on. Hold the beam on her long
## enough and she goes back into the dark (for a while). The last tape goes out over the school PA.
## Act 3: the front doors stay shut; Sachiko waits in the gym and plays
## hide-and-seek properly: she counts to ten on the stage (move), asks "mou ii kai?" (hide, light off, keep
## still), then turns and searches. Two keys open the gym's back door. Normal ending: out. True ending (the
## kept tag in the girls' toilet and most of the lore): she is found, and the Custodian keeps her.
## Also here: the small scares (each happens once), the secret toilet, the Easter eggs, the battery bar.

@export var lore_path: NodePath
@export var it_path: NodePath
@export var yui_path: NodePath
@export var points_root: NodePath
@export var rooms_root: NodePath
@export var chalk_path: NodePath
@export var lone_chair: NodePath
@export var shutter_writing: NodePath
@export var music_boombox: NodePath
@export var bcast_door: NodePath
@export var nurse_door: NodePath
@export var lib_door: NodePath
@export var phone_path: NodePath
@export var front_doors: Array[NodePath] = []
@export var step_sounds: Array[AudioStream] = []
@export var sting: AudioStream
@export var sting_big: AudioStream
@export var whisper: AudioStream
@export var scream: AudioStream
@export var slam_sound: AudioStream
@export var knock_sound: AudioStream
@export var creak_sound: AudioStream
@export var scrape_sound: AudioStream
## The dull scrape when she starts to move in Mio's corridor.
@export var teke_start: AudioStream
@export var book_sound: AudioStream
@export var note_sound: AudioStream
@export var chime_sound: AudioStream
@export var static_sound: AudioStream
@export var ring_sound: AudioStream
@export var click_sound: AudioStream
@export var buzz_sound: AudioStream
@export var door_sound: AudioStream
@export var door_close_sound: AudioStream
@export var it_step: AudioStream
## Teke Teke's sound: two quick knocks of her hands on the floor ("te-ke"), now and then her body dragged after.
@export var teke_taps: Array[AudioStream] = []
@export var teke_drag: Array[AudioStream] = []
@export_group("Round 2")
@export var ui_font: Font
@export var exit_door: NodePath
@export var toilet_door: NodePath
@export var stall_door: NodePath
@export var toilet_light: NodePath
@export var gym_door: NodePath
@export var back_door: NodePath
@export var store_phone: NodePath
@export var cat_path: NodePath
@export var custodian_path: NodePath
@export var end_player: NodePath
@export var gym_points: NodePath
@export var gym_hides: Array[NodePath] = []
@export var count_voice: Array[AudioStream] = []
@export var kuroda_voice: Array[AudioStream] = []
@export var meow_sounds: Array[AudioStream] = []
@export var bounce_sound: AudioStream
@export var chain_sound: AudioStream
@export var giggle: AudioStream
@export var roof_steps: AudioStream
@export var low_sting: AudioStream
@export var bell_sound: AudioStream
## The school's electric bell, ringing through the empty building when It wakes; a hand dragged across the
## music room piano's strings before its few notes.
@export var school_bell: AudioStream
@export var piano_gliss: AudioStream
@export var hit_big: Array[AudioStream] = []

@export_group("Tuning")
## Seconds of light in a full set of batteries; how much of a full set one pack gives.
@export var torch_seconds: float = 200.0
@export var battery_gain: float = 0.55
## Seconds the beam has to stay on her before she goes back into the dark.
@export var banish_seconds: float = 3.5
## Her pace (m/s): far away, close (and in the end, when she runs).
@export var it_speed_far: float = 1.3
@export var it_speed_near: float = 2.05
@export var it_speed_climax: float = 2.45
@export var catch_distance: float = 0.95
## How long a switched-on room stays lit, and how long before the switch works again.
@export var room_light_seconds: float = 45.0
@export var room_cooldown: float = 10.0
## The gym game: seconds between her numbers, how long she listens after "mou ii kai?", her pace searching
## and running, how far she sees, and how much lore (with the kept tag) the true ending needs.
@export var count_step: float = 1.2
@export var ask_seconds: float = 3.5
@export var gym_speed: float = 1.8
@export var gym_chase_speed: float = 3.8
@export var see_distance: float = 11.0
@export var true_lore: int = 9
## The objective comes back on its own after this long with nothing new.
@export var obj_remind_seconds: float = 150.0

## How It kills (core JHKillSequence): found you. Behind him, it crouches to his eyes and giggles.
const KILL := preload("res://game/data/kills/cassette_it.tres")
const TAPE_ROOM_DOOR := {1: "B1", 2: "M1", 3: "L1", 4: "N1"}

var lore: JHLoreReader
var it: Node3D
var it_anim: AnimationPlayer
var it_animator: Node
var _it_last := Vector3.INF
var _it_moving := false
var _scrape_cool := 0.0
var _it_model: Node3D
var it_breath: AudioStreamPlayer3D
var yui: Node3D
var yui_anim: AnimationPlayer
var torch: SpotLight3D

var battery: float = 1.0
var _base_energy: float = 3.0
var _base_range: float = 11.0
var _stutter: float = 0.0
var _stutter_in: float = 3.0
var _dead_said: bool = false

var it_on: bool = false
var _woke: bool = false
var it_hidden: bool = false
var climax: bool = false
var _respawn_in: float = 0.0
var _freeze: float = 0.0
var _lit_time: float = 0.0
var _taught: bool = false
var _target: Vector3 = Vector3.ZERO
var _repath: float = 0.0
var _step_t: float = 0.0
var _lit_now: bool = false

var points: Dictionary = {}  # name -> Vector3
var _obj_key: StringName = &""
var _obj_t: float = 0.0
var links: Dictionary = {}  # name -> PackedStringArray
var gates: Dictionary = {}  # name -> PackedStringArray (flag needed on that link, "" none)
var rooms: Dictionary = {}  # id -> {"box": AABB, "lights": Array[OmniLight3D], "left": float, "cool": float}
var power_cut: bool = false

var _once: Dictionary = {}
var _yui_left: float = 0.0
var _yui_seen: float = 0.0
var _chalk_state: int = 0
var _chalk_t: float = 0.0
var _chair_state: int = 0
var _chair_t: float = 0.0
var _ringing: float = 0.0
var _ring_player: AudioStreamPlayer3D
var _pa_gen: int = 0
var _bars: Array[ColorRect] = []
var _bar_root: Control
var _bar_show: float = 0.0


func _ready() -> void:
	super._ready()
	lore = get_node(lore_path) as JHLoreReader
	lore.closed.connect(_on_lore_closed)
	it = get_node(it_path) as Node3D
	it_breath = it.get_node_or_null("Breath") as AudioStreamPlayer3D
	it_animator = it.get_node_or_null("Animator")
	var aps := it.find_children("*", "AnimationPlayer", true, false)
	it_anim = aps[0] as AnimationPlayer if not aps.is_empty() else null
	_it_model = it.get_node_or_null("Model") as Node3D
	it.visible = false
	yui = get_node(yui_path) as Node3D
	var aaps := yui.find_children("*", "AnimationPlayer", true, false)
	yui_anim = aaps[0] as AnimationPlayer if not aaps.is_empty() else null
	if yui_anim != null and yui_anim.has_animation(&"idlez_001"):
		yui_anim.get_animation(&"idlez_001").loop_mode = Animation.LOOP_LINEAR
		yui_anim.play(&"idlez_001")
	yui.visible = false
	for c: Node in get_node(points_root).get_children():
		points[String(c.name)] = (c as Node3D).global_position
		links[String(c.name)] = c.get_meta(&"links", PackedStringArray())
		gates[String(c.name)] = c.get_meta(&"gates", PackedStringArray())
	for r: Node in get_node(rooms_root).get_children():
		var ls: Array[OmniLight3D] = []
		for l: Node in r.get_children():
			if l is OmniLight3D:
				ls.append(l as OmniLight3D)
		rooms[String(r.name)] = {"box": r.get_meta(&"box"), "lights": ls, "left": 0.0, "cool": 0.0}
	_setup_torch()
	_build_bar()
	_ring_player = AudioStreamPlayer3D.new()
	_ring_player.bus = &"SFX"
	_ring_player.stream = ring_sound
	_ring_player.unit_size = 5.0
	add_child(_ring_player)
	var ph := get_node_or_null(phone_path) as Node3D
	if ph != null:
		_ring_player.position = ph.global_position
	var shut := get_node_or_null(shutter_writing) as Node3D
	if shut != null:
		shut.visible = false
	var cry := get_node_or_null("Sounds/Crying") as AudioStreamPlayer3D
	if cry != null:
		cry.finished.connect(func() -> void:
			if not _once.has(&"toilet"):
				cry.play())
		cry.play()
	EventBus.event.connect(_on_event)
	_setup_round2()


func dream_ready() -> void:
	hud.show_thought(&"cassette_hint_torch", 6.0)
	if _obj_key == &"":
		_obj_key = first_objective
	checkpoint_reached.connect(func(_m: Node3D) -> void: _reshow_obj(1.0))


# ------------------------------------------------------------------------------------------------ objectives

## Show an objective and remember it: it comes back after a catch, at each new checkpoint, and as a quiet
## reminder when nothing has changed for a long while.
func _obj(key: StringName) -> void:
	_obj_key = key
	_obj_t = 0.0
	hud.show_objective(key)


func _reshow_obj(after: float) -> void:
	await get_tree().create_timer(after).timeout
	if _obj_key != &"" and not _ended:
		_obj_t = 0.0
		hud.show_objective(_obj_key)


func _tick_obj(delta: float) -> void:
	_obj_t += delta
	if _obj_t > obj_remind_seconds and _obj_key != &"" and not lore.is_open():
		_obj_t = 0.0
		hud.show_objective(_obj_key)


## The tapes still hidden: none found yet = the first line; after that, how many are left and where.
func _obj_tapes() -> void:
	var have := tapes()
	if have <= 0:
		_obj(&"cassette_obj_tapes")
		return
	var left: PackedStringArray = []
	for n in range(1, 5):
		if not Story.has(StringName("cassette_tape_%d" % n)):
			left.append(tr(StringName("cassette_place_%d" % n)))
	if left.is_empty():
		return
	var sep := tr(&"cassette_obj_sep")
	if sep == "/":
		sep = " / "
	var fmt := tr(&"cassette_obj_tapes_left")
	if not fmt.contains("%d"):
		_obj(&"cassette_obj_tapes")
		return
	_obj(StringName(fmt % [left.size(), sep.join(left)]))


## Blood that appears now runs now (LPBloodWriting nodes, this one or under it).
func _start_drips(n: Node) -> void:
	var all: Array[Node] = [n]
	all.append_array(n.find_children("*", "MeshInstance3D", true, false))
	for c: Node in all:
		if c.has_method(&"run"):
			c.call(&"run")


# ------------------------------------------------------------------------------------------------ torch

func _setup_torch() -> void:
	torch = player.phone_light
	torch.position = Vector3(0.2, -0.19, -0.58)
	torch.spot_range = _base_range
	torch.spot_angle = 24.0
	torch.spot_attenuation = 1.1
	torch.light_energy = _base_energy
	torch.light_color = Color(1.0, 0.93, 0.8)
	torch.shadow_enabled = true
	var model := player.camera.get_node_or_null("TorchModel")
	if model != null:
		for m: Node in model.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func torch_on() -> bool:
	return torch.visible and battery > 0.0 and _stutter <= 0.0


func _tick_torch(delta: float) -> void:
	if torch.visible:
		if battery <= 0.0:
			torch.visible = false
			_play(click_sound, player.global_position + Vector3(0, 1.4, 0), -8.0)
			if not _dead_said:
				_dead_said = true
				hud.show_thought(&"cassette_thought_dead", 4.5)
			return
		battery = maxf(0.0, battery - delta / torch_seconds)
		_bar_show = 2.5
	if _stutter > 0.0:
		_stutter -= delta
	var k := clampf(battery / 0.25, 0.35, 1.0)
	var e := _base_energy * k
	if battery < 0.12 and randf() < delta * 6.0:
		e *= 0.15  # a dying torch stutters on its own
	torch.light_energy = 0.0 if _stutter > 0.0 else e
	torch.spot_range = _base_range * lerpf(0.55, 1.0, k)
	_update_bar(delta)


func add_battery(amount: float) -> void:
	battery = minf(1.0, battery + amount)
	_dead_said = false
	_bar_show = 3.0


func _build_bar() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_bar_root = Control.new()
	_bar_root.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_bar_root.position = Vector2(40, -70)
	_bar_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_bar_root)
	var frame := ColorRect.new()
	frame.color = Color(0, 0, 0, 0.5)
	frame.size = Vector2(118, 30)
	frame.position = Vector2(-6, -6)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_root.add_child(frame)
	for i in 5:
		var r := ColorRect.new()
		r.size = Vector2(18, 18)
		r.position = Vector2(i * 22, 0)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar_root.add_child(r)
		_bars.append(r)
	_bar_root.modulate.a = 0.0


func _update_bar(delta: float) -> void:
	_bar_show = maxf(0.0, _bar_show - delta)
	_bar_root.modulate.a = move_toward(_bar_root.modulate.a, 1.0 if _bar_show > 0.0 else 0.0, delta * 2.0)
	var lit := int(ceil(battery * 5.0))
	for i in _bars.size():
		var col := Color(0.85, 0.82, 0.6) if battery > 0.25 else Color(0.9, 0.3, 0.2)
		_bars[i].color = col if i < lit else Color(0.2, 0.2, 0.2, 0.8)


# ------------------------------------------------------------------------------------------------ main loop

func _process(delta: float) -> void:
	if _ended:
		return
	_tick_torch(delta)
	_tick_rooms(delta)
	_tick_lift(delta)
	if _busy:
		return
	_tick_it(delta)
	_tick_start_scrape(delta)
	_tick_yui(delta)
	_tick_scares(delta)
	_tick_round2(delta)
	_tick_obj(delta)


# ------------------------------------------------------------------------------------------------ rooms

func _tick_rooms(delta: float) -> void:
	for id: String in rooms:
		var r: Dictionary = rooms[id]
		r["cool"] = maxf(0.0, float(r["cool"]) - delta)
		var left: float = r["left"]
		if left <= 0.0:
			continue
		left -= delta
		r["left"] = left
		var on := left > 0.0
		var e := 1.15
		if left < 6.0:
			# the tubes start to go: they flicker and die
			e = 1.15 if randf() > clampf((6.0 - left) / 6.0, 0.1, 0.85) else 0.05
		for l: OmniLight3D in r["lights"]:
			l.light_energy = e if on else 0.0
		if not on:
			r["cool"] = room_cooldown
			_play(click_sound, (r["box"] as AABB).get_center(), -12.0)


func room_on(id: String) -> bool:
	return rooms.has(id) and float(rooms[id]["left"]) > 0.0


func _lit_room_at(p: Vector3) -> String:
	for id: String in rooms:
		if float(rooms[id]["left"]) > 0.0 and (rooms[id]["box"] as AABB).grow(0.05).has_point(p + Vector3(0, 1.0, 0)):
			return id
	return ""


func _switch(id: String) -> void:
	if not rooms.has(id):
		return
	var r: Dictionary = rooms[id]
	if power_cut:
		hud.show_thought(&"cassette_thought_no_power", 3.0)
		return
	if float(r["left"]) > 0.0:
		r["left"] = room_light_seconds  # pressed again: the tubes catch again
		return
	if float(r["cool"]) > 0.0:
		hud.show_thought(&"cassette_thought_switch_wait", 3.0)
		return
	r["left"] = room_light_seconds
	_play(buzz_sound, (r["box"] as AABB).get_center() + Vector3(0, 1.0, 0), -14.0)
	if not _once.has(&"switch_hint"):
		_once[&"switch_hint"] = true
		hud.show_thought(&"cassette_thought_switch", 4.5)


func _all_rooms_off() -> void:
	for id: String in rooms:
		rooms[id]["left"] = 0.0
		for l: OmniLight3D in rooms[id]["lights"]:
			l.light_energy = 0.0


# ------------------------------------------------------------------------------------------------ It

func it_lit() -> bool:
	if not it.visible:
		return false
	if _lit_room_at(it.global_position) != "":
		return true
	if not torch_on():
		return false
	var from := torch.global_position
	var axis := -torch.global_basis.z
	var cosang := cos(deg_to_rad(torch.spot_angle * 0.92))
	for h: float in [0.25, 0.5]:  # her chest and head, low on the floor (Teke Teke has no legs)
		var p := it.global_position + Vector3(0, h, 0)
		var to := p - from
		if to.length() > torch.spot_range or axis.dot(to.normalized()) < cosang:
			continue
		if _clear(from, p):
			return true
	return false


func _clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _gate_open(g: String) -> bool:
	return g == "" or Story.has(StringName(g))


## The distances from point `start` to all others along the open links, and the way back.
func _dijkstra(start: String) -> Array:
	var dist := {start: 0.0}
	var prev := {}
	var todo: Array[String] = [start]
	while not todo.is_empty():
		var best := 0
		for i in todo.size():
			if float(dist[todo[i]]) < float(dist[todo[best]]):
				best = i
		var c: String = todo.pop_at(best)
		var ls: PackedStringArray = links[c]
		var gs: PackedStringArray = gates[c]
		for i in ls.size():
			if not _gate_open(gs[i]):
				continue
			var o := ls[i]
			var d := float(dist[c]) + (points[c] as Vector3).distance_to(points[o])
			if not dist.has(o) or d < float(dist[o]):
				dist[o] = d
				prev[o] = c
				if not todo.has(o):
					todo.append(o)
	return [dist, prev]


func _nearest_point(p: Vector3, see: bool) -> String:
	var best := ""
	var bd := INF
	for k: String in points:
		var d := (points[k] as Vector3).distance_to(p)
		if d < bd and (not see or _clear(p + Vector3(0, 1.2, 0), (points[k] as Vector3) + Vector3(0, 1.2, 0))):
			bd = d
			best = k
	if best == "" and see:
		return _nearest_point(p, false)
	return best


func _tick_it(delta: float) -> void:
	if not it_on:
		return
	if it_hidden:
		_respawn_in -= delta
		if _respawn_in <= 0.0:
			_respawn_far()
		return
	_lit_now = it_lit()
	if it_anim != null:
		it_anim.speed_scale = 0.0 if _lit_now else 1.0
	var pp := player.global_position
	var flat := Vector2(pp.x - it.global_position.x, pp.z - it.global_position.z)
	var dist := flat.length()
	if _lit_now:
		_lit_time += delta
		if not _taught:
			_taught = true
			hud.show_thought(&"cassette_thought_frozen", 5.0)
		# up close, the torch falters for a moment now and then
		if dist < 4.5 and torch_on():
			_stutter_in -= delta
			if _stutter_in <= 0.0:
				_stutter = 0.18
				_stutter_in = randf_range(2.5, 4.5)
		if _lit_time >= (banish_seconds * (1.5 if climax else 1.0)) and dist < 15.0:
			_banish()
		return
	_lit_time = maxf(0.0, _lit_time - delta * 0.5)
	if _freeze > 0.0:
		_freeze -= delta
		return
	if dist < catch_distance:
		it_on = false
		catch_by(it, KILL)
		return
	_repath -= delta
	if _repath <= 0.0:
		_repath = 0.3
		_target = _next_target()
	var speed := it_speed_climax if climax else (it_speed_near if dist < 9.0 else it_speed_far)
	var to := _target - it.global_position
	to.y = 0.0
	if to.length() < 0.05:
		return
	var step := to.normalized() * minf(speed * delta, to.length())
	var nxt := it.global_position + step
	# it does not come into a lit room: it waits at the door in the dark
	if _lit_room_at(nxt) != "" and _lit_room_at(it.global_position) == "":
		return
	it.global_position = nxt
	it.global_rotation.y = atan2(step.x, step.z)
	_step_t -= delta
	if _step_t <= 0.0:
		_step_t = 0.34 if speed > 2.0 else 0.5
		_teke(it.global_position + Vector3(0, 0.1, 0), -9.0)


func _next_target() -> Vector3:
	var pp := player.global_position
	var head := pp + Vector3(0, 1.4, 0)
	var me := it.global_position + Vector3(0, 1.3, 0)
	if me.distance_to(head) < 12.0 and _clear(me, head):
		return Vector3(pp.x, 0.0, pp.z)
	var a := _nearest_point(it.global_position, true)
	var b := _nearest_point(pp, true)
	if a == "" or b == "":
		return it.global_position
	if a == b:
		return Vector3(pp.x, 0.0, pp.z)
	var r := _dijkstra(a)
	var prev: Dictionary = r[1]
	if not prev.has(b):
		return points[a]
	var path: Array[String] = [b]
	while path[0] != a:
		path.push_front(prev[path[0]])
	var first: Vector3 = points[path[0]]
	if first.distance_to(it.global_position) > 0.4:
		# not on the way yet: cut straight to the second point if nothing is in between
		var second: Vector3 = points[path[1]]
		if _clear(me, second + Vector3(0, 1.3, 0)):
			return second
		return first
	return points[path[1]]


func _banish() -> void:
	_play(scream, it.global_position + Vector3(0, 1.6, 0), -2.0)
	if it_animator != null and it_animator.has_method(&"play_once"):
		it_animator.call(&"play_once", &"Scream")
	_lit_time = 0.0
	await get_tree().create_timer(0.6).timeout
	if _busy or _ended:
		return
	it.visible = false
	it_hidden = true
	_respawn_in = 7.0 if climax else randf_range(18.0, 28.0)
	if it_breath != null:
		it_breath.stop()
	if not _once.has(&"banish_hint"):
		_once[&"banish_hint"] = true
		hud.show_thought(&"cassette_thought_banished", 4.5)


## Back somewhere far from Mio (by the corridors) where she cannot see it.
func _respawn_far() -> void:
	var b := _nearest_point(player.global_position, false)
	var r := _dijkstra(b)
	var dist: Dictionary = r[0]
	var best: Array[String] = []
	var cam := player.camera.global_position
	for k: String in dist:
		var p: Vector3 = points[k]
		if float(dist[k]) >= (14.0 if climax else 20.0) and not _clear(cam, p + Vector3(0, 1.3, 0)):
			best.append(k)
	if best.is_empty():
		var far := b
		for k: String in dist:
			if float(dist[k]) > float(dist[far]):
				far = k
		best.append(far)
	_place_it(points[best[randi() % best.size()]])


func _place_it(at: Vector3) -> void:
	it.global_position = at
	var to := player.global_position - at
	it.global_rotation.y = atan2(to.x, to.z)
	it.visible = true
	it_hidden = false
	_lit_time = 0.0
	_repath = 0.0
	if it_breath != null and not it_breath.playing:
		it_breath.play()


func _wake_it(door_point: String) -> void:
	if it_on:
		return
	_play(whisper, player.global_position + player.global_basis.z * 1.5 + Vector3(0, 1.6, 0), -6.0)
	for l: Node in get_tree().get_nodes_in_group(&"cassette_corr_light"):
		(l as Node3D).visible = false
		l.set_process(false)
	_all_rooms_off()
	await get_tree().create_timer(1.2).timeout
	if _busy or _ended:
		return
	_place_it(points.get(door_point, points["C7"]))
	it_on = true
	_woke = true
	if school_bell != null:
		_play(school_bell, Vector3(player.global_position.x, 2.7, -1.5), -9.0)
	_freeze = 2.0
	JHJumpscare.hit(self, [sting_big] as Array[AudioStream], 0.0, 0.6)
	_obj_tapes()
	hud.show_thought(&"cassette_thought_wake", 4.5)


# ------------------------------------------------------------------------------------------------ Yui

func _show_yui(at: Vector3, face_player: bool, seconds: float) -> void:
	yui.global_position = at
	if face_player:
		var to := player.global_position - at
		yui.global_rotation.y = atan2(to.x, to.z)
	yui.visible = true
	_yui_left = seconds
	_yui_seen = 0.0


func _tick_yui(delta: float) -> void:
	if not yui.visible:
		return
	_yui_left -= delta
	var head := yui.global_position + Vector3(0, 1.45, 0)
	var seen := player.camera.is_position_in_frustum(head) and _clear(player.camera.global_position, head)
	if seen:
		_yui_seen += delta
	var lit := false
	if torch_on():
		var to := head - torch.global_position
		lit = to.length() < torch.spot_range and (-torch.global_basis.z).dot(to.normalized()) > cos(deg_to_rad(torch.spot_angle)) and seen
	var near := yui.global_position.distance_to(player.global_position) < 4.0
	if _yui_left <= 0.0 or _yui_seen > 1.4 or lit or near:
		yui.visible = false
		yui.global_position.y = -20.0
		if seen:
			_play(sting, head, -10.0)


# ------------------------------------------------------------------------------------------------ the small scares

func _first(id: StringName) -> bool:
	if _once.has(id):
		return false
	_once[id] = true
	return true


func tapes() -> int:
	var n := 0
	for i in range(1, 5):
		if Story.has(StringName("cassette_tape_%d" % i)):
			n += 1
	return n


func _looking_at(p: Vector3, max_dist: float) -> bool:
	var cam := player.camera
	return cam.global_position.distance_to(p) < max_dist and cam.is_position_in_frustum(p) and _clear(cam.global_position, p)


func _tick_scares(delta: float) -> void:
	var pp := player.global_position
	var in_corr := pp.z > -3.0 and pp.z < 0.0
	# the board in 2-A: look at it, look away, look back
	var chalk := get_node_or_null(chalk_path) as Label3D
	if chalk != null and _chalk_state < 2:
		var seen := _looking_at(chalk.global_position, 7.0)
		if _chalk_state == 0 and seen:
			_chalk_t += delta
			if _chalk_t > 1.0:
				_chalk_state = 1
				_chalk_t = 0.0
		elif _chalk_state == 1:
			_chalk_t = 0.0 if player.camera.is_position_in_frustum(chalk.global_position) else _chalk_t + delta
			if _chalk_t > 1.8 and pp.distance_to(chalk.global_position) < 9.0:
				chalk.set(&"key", &"cassette_chalk_found")
				_chalk_state = 2
				_play(sting, chalk.global_position, -14.0)
	# the lone chair in 2-C turns to face her while she is not looking
	var chair := get_node_or_null(lone_chair) as Node3D
	if chair != null and _chair_state < 2 and pp.x > -12.0 and pp.x < -3.0 and pp.z < -3.0:
		if _chair_state == 0 and _looking_at(chair.global_position + Vector3(0, 0.5, 0), 8.0):
			_chair_state = 1
		elif _chair_state == 1 and not player.camera.is_position_in_frustum(chair.global_position + Vector3(0, 0.5, 0)):
			_chair_t += delta
			if _chair_t > 1.5:
				var to := pp - chair.global_position
				chair.global_rotation.y = atan2(to.x, to.z) + PI
				_play(scrape_sound, chair.global_position, -2.0, 0.7)
				_chair_state = 2
	# Yui peeking round the 2-C doorway (once two tapes are found), seen from the corridor by the stairs
	if in_corr and tapes() >= 2 and pp.x > -1.0 and pp.x < 4.0 and _first(&"peek"):
		_show_yui(Vector3(-4.75, 0, -3.35), true, 4.0)
	# Yui standing at the far west end of the corridor, after the first tape
	if in_corr and tapes() >= 1 and pp.x < -12.0 and pp.x > -20.0 and _first(&"west_end"):
		_show_yui(Vector3(-32.3, 0, -1.5), true, 5.0)
	# Yui outside the window in the courtyard, after the third tape
	if in_corr and tapes() >= 3 and pp.x > -24.0 and pp.x < -8.0 and _first(&"window"):
		_show_yui(Vector3(pp.x - 4.0, 0, 1.4), true, 4.0)
	# the phone in the staff room
	if _ringing > 0.0:
		_ringing -= delta
		if not _ring_player.playing:
			_ring_player.play()
		if _ringing <= 0.0:
			_stop_ring()


func _footsteps_above() -> void:
	var from := Vector3(-14.0, 3.4, -1.5)
	for i in 9:
		_play(step_sounds[i % step_sounds.size()] if not step_sounds.is_empty() else null, from + Vector3(i * 2.4, 0, 0), 2.0, randf_range(0.9, 1.05))
		await get_tree().create_timer(0.33).timeout


func _piano() -> void:
	var at := Vector3(8.0, 1.0, -8.0)
	if piano_gliss != null:
		_play(piano_gliss, at, -6.0, 0.9)
		await get_tree().create_timer(2.4).timeout
	for p: float in [0.5, 0.59, 0.45, 0.67, 0.5]:
		_play(note_sound, at, -8.0, p)
		await get_tree().create_timer(0.75).timeout


func _pa_crackle() -> void:
	await get_tree().create_timer(18.0).timeout
	if _ended:
		return
	for at: Vector3 in [Vector3(-14, 2.7, -1.5), Vector3(6, 2.7, -1.5), Vector3(player.global_position.x, 2.7, player.global_position.z)]:
		_play(static_sound, at, -14.0)
	await get_tree().create_timer(1.2).timeout
	_play(chime_sound, player.global_position + Vector3(0, 2.6, 0), -10.0, 1.0)
	await get_tree().create_timer(2.5).timeout
	_line(&"cassette_line_pa_crackle", &"cassette_speaker_pa", 4.0)


func _desk_slam() -> void:
	await get_tree().create_timer(14.0).timeout
	_play(slam_sound, Vector3(-25.5, 0.8, -7.0), -2.0, 1.3)


func _toilet_near() -> void:
	_once[&"toilet"] = true
	var cry := get_node_or_null("Sounds/Crying") as AudioStreamPlayer3D
	if cry != null:
		var tw := create_tween()
		tw.tween_property(cry, "volume_db", -60.0, 0.6)
		tw.tween_callback(cry.stop)
	await get_tree().create_timer(2.2).timeout
	for i in 3:
		_play(knock_sound, Vector3(-31.5, 1.3, 17.3), -2.0)
		await get_tree().create_timer(0.55).timeout
	Story.set_flag(&"cassette_knocked")


func _library_door_shuts() -> void:
	var d := get_node_or_null(lib_door) as Node3D
	if d == null:
		return
	_play(creak_sound, d.global_position + Vector3(0, 1.2, 0), -2.0, 0.6)
	var tw := _move_door(d, 0.0, 4.5, Tween.EASE_IN_OUT)
	await tw.finished
	_play(door_close_sound, d.global_position + Vector3(0, 1.2, 0), -4.0)
	Story.set_flag(&"cassette_lib_shut")


func _open_door(path: NodePath, flag: StringName) -> void:
	var d := get_node_or_null(path) as Node3D
	Story.set_flag(flag)
	if d == null:
		return
	_play(door_sound, d.global_position + Vector3(0, 1.2, 0), -3.0)
	_move_door(d, 1.0, 1.4, Tween.EASE_OUT)


## Moves a door to `frac` open (0 shut, 1 open): sliding doors (meta "slide") run along their track, hinged
## doors turn to that share of their "open_deg".
func _move_door(d: Node3D, frac: float, sec: float, ease: Tween.EaseType) -> Tween:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(ease)
	if d.has_meta(&"slide"):
		var closed: Vector3 = d.get_meta(&"closed")
		var sv: Vector3 = d.get_meta(&"slide")
		tw.tween_property(d, "position", closed + sv * frac, sec)
	else:
		tw.tween_property(d, "rotation_degrees:y", float(d.get_meta(&"open_deg", 90.0)) * frac, sec)
	return tw


func _stop_ring() -> void:
	_ringing = 0.0
	_ring_player.stop()
	Story.clear_flag(&"cassette_phone_ringing")


# ------------------------------------------------------------------------------------------------ events

func _on_event(id: StringName, _d: Dictionary) -> void:
	var s := String(id)
	if s.begins_with("cassette_switch:"):
		_switch(s.trim_prefix("cassette_switch:"))
		return
	if s.begins_with("cassette_tape:"):
		var n := int(s.trim_prefix("cassette_tape:"))
		if n == 2:
			var bx := get_node_or_null("Sounds/MusicBoombox") as AudioStreamPlayer3D
			if bx != null:
				bx.stop()
		EventBus.event.emit(StringName("lore:tape%d" % n), {})
		return
	match id:
		&"cassette_took_player":
			EventBus.event.emit(&"lore:mio", {})
		&"cassette_battery":
			add_battery(battery_gain)
			hud.show_thought(&"cassette_thought_battery", 2.5)
		&"cassette_battery_box":
			if battery < 0.3:
				add_battery(battery_gain)
				hud.show_thought(&"cassette_thought_battery", 2.5)
			else:
				hud.show_thought(&"cassette_thought_box_later", 3.5)
		&"cassette_door:nurse":
			if Story.has(&"cassette_nurse_key"):
				_open_door(nurse_door, &"cassette_nurse_open")
			else:
				hud.show_thought(&"cassette_thought_nurse_locked", 4.0)
		&"cassette_door:bcast":
			if Story.has(&"cassette_bcast_key"):
				_open_door(bcast_door, &"cassette_bcast_open")
			else:
				hud.show_thought(&"cassette_thought_bcast_locked", 4.0)
		&"cassette_door:lib":
			_open_door(lib_door, &"cassette_lib_open")
		&"cassette_key":
			_obj(&"cassette_obj_nurse")
			_ring_later()
		&"cassette_phone":
			_stop_ring()
			_play(static_sound, player.global_position + Vector3(0, 1.6, 0), -12.0)
			_line(&"cassette_line_phone", &"cassette_speaker_phone", 4.5)
		&"cassette_toilet":
			_toilet_door()
		&"cassette_pa":
			_start_pa()
		&"cassette_front":
			hud.show_thought(&"cassette_thought_front_game" if Story.has(&"cassette_exit_open") else &"cassette_thought_front_locked", 4.0)
		&"zone_enter:cassette_corr":
			if Story.has(&"cassette_player") and _first(&"steps_above"):
				_footsteps_above()
		&"zone_enter:cassette_corr_east":
			if tapes() == 0 and not Story.has(&"cassette_tape_2") and _first(&"piano"):
				_piano()
				var bx := get_node_or_null("Sounds/MusicBoombox") as AudioStreamPlayer3D
				if bx != null:
					bx.play()
		&"zone_enter:cassette_west_wing":
			if not Story.has(&"cassette_lib_open") and _first(&"lib_door"):
				_library_door_shuts()
		&"zone_enter:cassette_toilet_near":
			if _first(&"toilet_knock"):
				_toilet_near()
		&"zone_enter:cassette_in_2b":
			if tapes() >= 1 and _first(&"slam"):
				_desk_slam()
		&"zone_enter:cassette_in_lib":
			if tapes() >= 1 and _first(&"books"):
				_books_fall()


func _ring_later() -> void:
	await get_tree().create_timer(3.0).timeout
	if _ended:
		return
	Story.set_flag(&"cassette_phone_ringing")
	_ringing = 14.0


func _books_fall() -> void:
	await get_tree().create_timer(6.0).timeout
	for i in 3:
		_play(book_sound, Vector3(-21.5, 1.2, 15.8), -2.0, randf_range(0.8, 1.0))
		await get_tree().create_timer(0.22).timeout


func _on_lore_closed(id: StringName) -> void:
	var s := String(id)
	if s == "mio":
		_obj_tapes()
		return
	if s == "cassette_kept":
		_after_kept_tag()
		return
	if not s.begins_with("tape"):
		return
	var n := int(s.trim_prefix("tape"))
	var have := tapes()
	hud.show_thought(StringName("cassette_count_%d" % have), 3.5)
	if n == 2:
		_pa_crackle()
	if n == 4:
		Story.set_flag(&"cassette_bcast_key")
	if not it_on:
		_wake_it(TAPE_ROOM_DOOR.get(n, "C7"))
	elif n == 4 and not it_hidden:
		# behind her, in the doorway
		var door: Vector3 = points["N1"]
		if not _looking_at(door + Vector3(0, 1.3, 0), 20.0):
			_place_it(door)
			_freeze = 1.0
			JHJumpscare.hit(self, [sting_big] as Array[AudioStream], -2.0, 0.5)
	if have >= 4:
		_obj(&"cassette_obj_pa")
	elif have >= 1 and n != 4:
		await get_tree().create_timer(4.0).timeout
		_obj_tapes()


# ------------------------------------------------------------------------------------------------ the end

func _line(key: StringName, speaker: StringName, seconds: float) -> void:
	var l := JHDialogueLine.new()
	l.style = JHDialogueLine.Style.PHONE
	l.speaker_key = speaker
	l.text_key = key
	l.duration = seconds
	hud.queue_line(l)


func _start_pa() -> void:
	if Story.has(&"cassette_pa_on"):
		return
	Story.set_flag(&"cassette_pa_on")
	var bm := get_node(checkpoints_root).get_node_or_null("Broadcast") as Node3D
	if bm != null:
		checkpoint = bm
	_pa_sequence()


func _pa_sequence() -> void:
	_pa_gen += 1
	var gen := _pa_gen
	power_cut = true
	climax = true
	_all_rooms_off()
	_obj(&"cassette_obj_hold")
	_play(static_sound, player.global_position + Vector3(0, 2.6, 0), -12.0)
	_play(chime_sound, player.global_position + Vector3(0, 2.6, 0), -8.0, 1.0)
	# she comes from the far end of the school
	it_on = true
	it.visible = false
	it_hidden = true
	_respawn_in = 0.0
	await get_tree().create_timer(0.1).timeout
	if gen != _pa_gen:
		return
	_place_it(points["C3"])
	for i in 5:
		await get_tree().create_timer(6.5).timeout
		if gen != _pa_gen or _ended:
			return
		while _busy:
			await get_tree().create_timer(0.5).timeout
			if gen != _pa_gen:
				return
		_line(StringName("cassette_pa_%d" % (i + 1)), &"cassette_speaker_tape", 6.0)
	await get_tree().create_timer(7.0).timeout
	if gen != _pa_gen or _ended:
		return
	_play(chime_sound, player.global_position + Vector3(0, 2.6, 0), -6.0, 0.94)
	_line(&"cassette_line_ready", &"cassette_speaker_girl", 4.0)
	await get_tree().create_timer(4.5).timeout
	if gen != _pa_gen or _ended:
		return
	_line(&"cassette_line_now_it", &"cassette_speaker_girl", 5.0)
	await get_tree().create_timer(4.0).timeout
	if gen != _pa_gen or _ended:
		return
	# she has gone to the gym: the school goes quiet, and the emergency exit unchains itself
	it_on = false
	climax = false
	it.visible = false
	it_hidden = true
	if it_breath != null:
		it_breath.stop()
	Story.set_flag(&"cassette_door_open")
	_open_exit()
	var shut := get_node_or_null(shutter_writing) as Node3D
	if shut != null:
		shut.visible = true
		_start_drips(shut)
	var chalk := get_node_or_null(chalk_path) as Label3D
	if chalk != null:
		chalk.set(&"key", &"cassette_chalk_found")
	for l: Node in get_tree().get_nodes_in_group(&"cassette_corr_light"):
		(l as Node3D).visible = true
		l.set_process(true)
	_play(sting, player.global_position + Vector3(0, 1.6, 0), -4.0)
	_obj(&"cassette_obj_gym")


func on_retry() -> void:
	add_battery(maxf(0.0, 0.5 - battery))
	_reshow_obj(3.4)
	_retry_round2()
	if gym_on:
		return
	yui.visible = false
	yui.global_position.y = -20.0
	_stop_ring()
	if Story.has(&"cassette_door_open"):
		pass  # after the broadcast she is in the gym
	elif _woke or Story.has(&"cassette_pa_on"):
		it.visible = false
		it_hidden = true
		_respawn_in = 5.0
		_freeze = 0.0
		if it_breath != null:
			it_breath.stop()
		it_on = true
	if Story.has(&"cassette_pa_on") and not Story.has(&"cassette_door_open"):
		_pa_sequence()


## One "te-ke": her two hands knock on the floor, a beat apart; every few, the drag of her body.
## A short dull scrape the moment she starts to move again, when she is in the same corridor as Mio, so the
## player hears that she is coming before the taps begin (at most once every few seconds).
func _tick_start_scrape(delta: float) -> void:
	_scrape_cool = maxf(0.0, _scrape_cool - delta)
	if it == null or not it.visible or it_hidden:
		_it_last = Vector3.INF
		_it_moving = false
		return
	var at := it.global_position
	var moving := _it_last != Vector3.INF and at.distance_to(_it_last) > 0.0005
	_it_last = at
	if moving and not _it_moving and _scrape_cool <= 0.0 and _same_corridor(player.global_position, at):
		_scrape_cool = 6.0
		var p := AudioStreamPlayer3D.new()
		p.stream = teke_start
		p.bus = &"SFX"
		p.volume_db = -8.0
		p.pitch_scale = randf_range(0.5, 0.58)
		p.unit_size = 7.0
		add_child(p)
		p.global_position = at + Vector3(0, 0.2, 0)
		p.play()
		var tw := create_tween()
		tw.tween_interval(0.45)
		tw.tween_property(p, "volume_db", -40.0, 0.35)
		tw.tween_callback(p.queue_free)
	_it_moving = moving


## Both points in the main corridor, or both in the west wing corridor.
func _same_corridor(a: Vector3, b: Vector3) -> bool:
	var main := func(v: Vector3) -> bool: return v.z > -3.0 and v.z < 0.0 and v.x > -33.0 and v.x < 22.0
	var west := func(v: Vector3) -> bool: return v.x > -33.0 and v.x < -30.0 and v.z >= 0.0 and v.z < 17.0
	return (main.call(a) and main.call(b)) or (west.call(a) and west.call(b))


func _teke(at: Vector3, db: float) -> void:
	if teke_taps.is_empty():
		_play(it_step, at, db - 1.0, randf_range(0.7, 0.85))
		return
	_play(teke_taps[randi() % teke_taps.size()], at, db, randf_range(1.05, 1.2))
	_teke_n += 1
	if not teke_drag.is_empty() and _teke_n % 3 == 0:
		_play(teke_drag[randi() % teke_drag.size()], at, db - 3.0, randf_range(0.7, 0.8))
	await get_tree().create_timer(randf_range(0.07, 0.1)).timeout
	if not _ended:
		_play(teke_taps[randi() % teke_taps.size()], it.global_position + Vector3(0, 0.1, 0), db - 2.0, randf_range(0.85, 0.95))


var _teke_n: int = 0


## Her model sits higher for the slow drag than for the fast crawl (the clips put her chest at different
## heights); the builder lists the lift per clip in the meta "clip_lift".
func _tick_lift(delta: float) -> void:
	if it_anim == null or _it_model == null:
		return
	var lifts: Dictionary = it.get_meta(&"clip_lift", {})
	var cur := String(it_anim.current_animation)
	if lifts.has(cur):
		_it_model.position.y = move_toward(_it_model.position.y, float(lifts[cur]), delta * 1.2)


func _play(s: AudioStream, at: Vector3, db: float, pitch: float = 1.0) -> void:
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"SFX"
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 6.0
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)


# ================================================================================================ round 2
# The secret toilet, the Easter eggs, the walkway, the gym game (act 3) and the two endings.

enum Gym { OFF, COUNT, ASK, SEARCH, CHASE }

var custodian: Node3D
var _cust_seen: float = 0.0
var _cust_mode: StringName = &""
var _cat_done: bool = false
var gym_on: bool = false
var gym_phase: Gym = Gym.OFF
var _gym_t: float = 0.0
var _count_n: int = 0
var _round: int = 0
var _free_pass: bool = true
var _locker_scare: bool = false
var _route: Array = []  # [[Vector3, wait seconds], ...]
var _route_i: int = 0
var _route_wait: float = 0.0
var _ask_grace: float = 0.0
var _gym_pts: Dictionary = {}
var _gym_routes: PackedStringArray = []
var _store_ring: float = 0.0
var _store_player: AudioStreamPlayer3D
var _phase_root: Control
var _phase_lbl: Label
var _phase_hint: Label
var _gym_step_t: float = 0.0
var _ending: bool = false


func _setup_round2() -> void:
	custodian = get_node_or_null(custodian_path) as Node3D
	if custodian != null:
		custodian.visible = false
	var gp := get_node_or_null(gym_points)
	if gp != null:
		for c: Node in gp.get_children():
			_gym_pts[String(c.name)] = (c as Node3D).global_position
		_gym_routes = gp.get_meta(&"routes", PackedStringArray())
	_store_player = AudioStreamPlayer3D.new()
	_store_player.bus = &"SFX"
	_store_player.stream = ring_sound
	_store_player.unit_size = 5.0
	add_child(_store_player)
	var sp := get_node_or_null(store_phone) as Node3D
	if sp != null:
		_store_player.position = sp.global_position
	var tl := get_node_or_null(toilet_light) as OmniLight3D
	if tl != null:
		tl.light_energy = 0.0
	_build_phase_ui()
	EventBus.event.connect(_on_event2)


func _build_phase_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_phase_root = Control.new()
	_phase_root.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_phase_root.position = Vector2(-450, 70)
	_phase_root.custom_minimum_size = Vector2(900, 120)
	_phase_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_phase_root)
	_phase_lbl = Label.new()
	_phase_hint = Label.new()
	for l: Label in [_phase_lbl, _phase_hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(900, 40)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ui_font != null:
			l.add_theme_font_override(&"font", ui_font)
		l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override(&"shadow_offset_x", 2)
		l.add_theme_constant_override(&"shadow_offset_y", 2)
		_phase_root.add_child(l)
	_phase_lbl.add_theme_font_size_override(&"font_size", 46)
	_phase_lbl.add_theme_color_override(&"font_color", Color(0.92, 0.86, 0.8))
	_phase_hint.position = Vector2(0, 66)
	_phase_hint.add_theme_font_size_override(&"font_size", 24)
	_phase_hint.add_theme_color_override(&"font_color", Color(0.75, 0.75, 0.7))
	_phase_root.modulate.a = 0.0


func _phase_text(big: String, hint: StringName) -> void:
	_phase_lbl.text = big
	_phase_hint.text = tr(hint) if hint != &"" else ""
	_phase_root.modulate.a = 1.0


func _tick_round2(delta: float) -> void:
	_tick_custodian(delta)
	_tick_cat()
	if _store_ring > 0.0:
		_store_ring -= delta
		if not _store_player.playing:
			_store_player.play()
		if _store_ring <= 0.0:
			_stop_store_ring()
	if gym_on:
		_tick_gym(delta)
	elif _phase_root.modulate.a > 0.0:
		_phase_root.modulate.a = move_toward(_phase_root.modulate.a, 0.0, delta * 2.0)


# ------------------------------------------------------------------------------------------------ eggs

func _tick_cat() -> void:
	if _cat_done:
		return
	var cat := get_node_or_null(cat_path) as Node3D
	if cat == null:
		_cat_done = true
		return
	if _looking_at(cat.global_position + Vector3(0, 0.2, 0), 14.0):
		_cat_done = true
		if not meow_sounds.is_empty():
			_play(meow_sounds[0], cat.global_position + Vector3(0, 0.3, 0), -4.0)
		hud.show_thought(&"cassette_thought_cat", 4.0)


func _on_event2(id: StringName, _d: Dictionary) -> void:
	var s := String(id)
	if s.begins_with("cassette_gym_key:"):
		_gym_key(int(s.trim_prefix("cassette_gym_key:")))
		return
	match id:
		&"cassette_bus":
			hud.show_thought(&"cassette_thought_bus", 6.0)
		&"cassette_flyer":
			hud.show_thought(&"cassette_thought_flyer", 6.0)
		&"cassette_store_phone":
			_kuroda_call()
		&"cassette_back_door":
			_back_door()
		&"zone_enter:cassette_toilet_in":
			if Story.has(&"cassette_toilet_open") and _first(&"toilet_in"):
				hud.show_thought(&"cassette_thought_toilet_in", 4.0)
		&"zone_enter:cassette_walkway":
			if Story.has(&"cassette_exit_open") and _first(&"walkway"):
				_walkway_scares()
		&"zone_enter:cassette_walk_mid":
			if Story.has(&"cassette_exit_open") and _first(&"ball"):
				_ball()
		&"zone_enter:cassette_gym":
			if Story.has(&"cassette_exit_open") and not Story.has(&"cassette_in_gym"):
				_enter_gym()


## The girls' toilet: locked from the inside, someone crying, then three knocks. Knock back three times and
## it opens (the school story: knock on the third door).
func _toilet_door() -> void:
	if Story.has(&"cassette_toilet_open"):
		return
	if not Story.has(&"cassette_knocked") or _once.has(&"knocking_back"):
		hud.show_thought(&"cassette_thought_toilet", 3.5)
		return
	_once[&"knocking_back"] = true
	var d := get_node_or_null(toilet_door) as Node3D
	var at := d.global_position + Vector3(0.45, 1.3, 0.0) if d != null else player.global_position
	hud.show_thought(&"cassette_thought_knock_back", 3.5)
	for i in 3:
		_play(knock_sound, at, -4.0, 1.1)
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(2.4).timeout
	if _ended:
		return
	_play(click_sound, at, -6.0, 0.7)
	await get_tree().create_timer(0.6).timeout
	Story.set_flag(&"cassette_toilet_open")
	if d != null:
		_play(creak_sound, at, -3.0, 0.55)
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(d, "rotation_degrees:y", -78.0, 3.5)
	var tl := get_node_or_null(toilet_light) as OmniLight3D
	if tl != null:
		_play(buzz_sound, tl.global_position, -14.0)
		tl.light_energy = 0.45


func _after_kept_tag() -> void:
	hud.show_thought(&"cassette_thought_kept", 5.0)
	_kept_objective()
	if not _first(&"stall_creak"):
		return
	await get_tree().create_timer(2.5).timeout
	var d := get_node_or_null(stall_door) as Node3D
	if d == null or _ended:
		return
	_play(creak_sound, d.global_position + Vector3(0.45, 1.2, 0), -4.0, 0.5)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(d, "rotation_degrees:y", 34.0, 3.0)
	await tw.finished
	_play(giggle, d.global_position + Vector3(0.45, 1.3, 0.6), -14.0, 1.2)


## After the kept tag: a hint at the true ending (read what the school remembers), then the goal before it.
func _kept_objective() -> void:
	var before := _obj_key
	await get_tree().create_timer(5.5).timeout
	if _ended:
		return
	_obj(&"cassette_obj_kept")
	await get_tree().create_timer(9.0).timeout
	if _obj_key == &"cassette_obj_kept" and before != &"" and not _ended:
		_obj(before)


func _open_exit() -> void:
	var d := get_node_or_null(exit_door) as Node3D
	var at := d.global_position + Vector3(0, 1.1, 0.45) if d != null else Vector3(22, 1.1, -1.5)
	_play(chain_sound, at, 0.0, 0.6)
	await get_tree().create_timer(0.35).timeout
	_play(chain_sound, at + Vector3(0, -0.6, 0), -2.0, 0.5)
	Story.set_flag(&"cassette_exit_open")
	if d != null:
		_play(creak_sound, at, -4.0, 0.7)
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(d, "rotation_degrees:y", 80.0, 4.0)


# ------------------------------------------------------------------------------------------------ the Custodian

func _show_custodian(at: Vector3, yaw: float, mode: StringName) -> void:
	if custodian == null:
		return
	custodian.global_position = at
	custodian.global_rotation.y = yaw
	custodian.visible = true
	_cust_seen = 0.0
	_cust_mode = mode


func _hide_custodian(sting_it: bool) -> void:
	if custodian == null or not custodian.visible:
		return
	custodian.visible = false
	if sting_it:
		_play(low_sting, custodian.global_position + Vector3(0, 1.8, 0), -8.0)
	custodian.global_position.y = -40.0
	_cust_mode = &""


## The glimpses: it is there while she does not quite look; looked at (or lit) for a moment, it is gone.
func _tick_custodian(delta: float) -> void:
	if custodian == null or not custodian.visible or _cust_mode == &"end":
		return
	var head := custodian.global_position + Vector3(0, 2.0, 0)
	var seen := _looking_at(head, 30.0) or _looking_at(custodian.global_position + Vector3(0, 1.0, 0), 30.0)
	if seen:
		_cust_seen += delta
	var lit := false
	if torch_on() and seen:
		var to := head - Vector3(0, 0.8, 0) - torch.global_position
		lit = to.length() < torch.spot_range and (-torch.global_basis.z).dot(to.normalized()) > cos(deg_to_rad(torch.spot_angle))
	if _cust_mode == &"walk":
		if _cust_seen > 1.6 or lit or player.global_position.x > 31.5:
			_hide_custodian(_cust_seen > 0.0)
	elif _cust_mode == &"stage":
		if _cust_seen > 2.2 or lit:
			_hide_custodian(true)


# ------------------------------------------------------------------------------------------------ walkway

func _walkway_scares() -> void:
	_show_custodian(Vector3(28.5, -0.06, -8.5), 0.0, &"walk")
	await get_tree().create_timer(2.0).timeout
	# something runs along the walkway roof, over her head
	for i in 7:
		_play(roof_steps, Vector3(23.5 + i * 1.5, 2.8, -1.5), 0.0, randf_range(0.8, 0.95))
		await get_tree().create_timer(0.24).timeout


func _ball() -> void:
	var at := Vector3(42.0, 0.2, -1.0)
	# someone dribbling in the dark gym, then the ball left to bounce out on its own
	var dribble := get_node_or_null("Sounds/GymBall") as AudioStreamPlayer3D
	if dribble != null:
		dribble.play()
		await get_tree().create_timer(6.1).timeout
		if _ended or Story.has(&"cassette_in_gym"):
			return
	var gap := 0.62
	for i in 6:
		_play(bounce_sound, at, -2.0 - i * 1.5, 0.9)
		await get_tree().create_timer(gap).timeout
		gap *= 0.78


# ------------------------------------------------------------------------------------------------ the gym game

func _enter_gym() -> void:
	Story.set_flag(&"cassette_in_gym")
	var d := get_node_or_null(gym_door) as Node3D
	if d != null:
		var tw := _move_door(d, 0.0, 0.35, Tween.EASE_IN)
		await tw.finished
		_play(slam_sound, d.global_position + Vector3(0, 1.2, 0.45), 0.0)
	_play(chime_sound, Vector3(50.0, 4.5, -1.5), -4.0, 1.0)
	_obj(&"cassette_obj_gym_rules")
	await get_tree().create_timer(1.5).timeout
	_line(&"cassette_line_gym_1", &"cassette_speaker_girl", 4.5)
	_line(&"cassette_line_gym_2", &"cassette_speaker_girl", 4.5)
	await get_tree().create_timer(5.0).timeout
	if _ended:
		return
	hud.show_thought(&"cassette_hint_gym", 9.0)
	_start_gym()


func _start_gym() -> void:
	gym_on = true
	it_on = false
	_lit_now = false
	if it_anim != null:
		it_anim.speed_scale = 1.0
	_it_to_count_spot()
	gym_phase = Gym.COUNT
	_count_n = 0
	_gym_t = 2.0
	_round += 1
	if _round == 3:
		# someone else is standing on the stage, at the back, while she counts
		_show_custodian(Vector3(55.2, 1.0, -4.2), -PI * 0.5, &"stage")
	_phase_text(tr(&"cassette_gym_turns"), &"cassette_gym_hint_move")


func _it_to_count_spot() -> void:
	var at: Vector3 = _gym_pts.get("GS", Vector3(53.6, 1.0, -1.5))
	it.global_position = at
	it.global_rotation.y = PI * 0.5  # face to the back wall
	it.visible = true
	it_hidden = false
	if it_breath != null and not it_breath.playing:
		it_breath.play()


func _hidden_in_locker() -> bool:
	return bool(player.get_meta(&"hidden", false))


## Can she see Mio from where she stands (nothing in between)?
func _it_sees(cone: bool) -> bool:
	if _hidden_in_locker():
		return false
	var eye := it.global_position + Vector3(0, 1.6, 0)
	var head := player.global_position + Vector3(0, 1.45, 0)
	var to := head - eye
	if to.length() > (see_distance if cone else see_distance * 2.4):
		return false
	if cone:
		var fwd := Vector3(sin(it.global_rotation.y), 0, cos(it.global_rotation.y))
		var flat := Vector3(to.x, 0, to.z).normalized()
		if fwd.dot(flat) < 0.4:
			return false
	return _clear(eye, head)


func _tick_gym(delta: float) -> void:
	match gym_phase:
		Gym.COUNT:
			_gym_t -= delta
			if _gym_t <= 0.0:
				_count_n += 1
				if _round == 2 and _count_n == 4:
					_count_n = 5  # she skips four (shi): nobody counts "death"
				if _count_n <= 10:
					_say_number(_count_n)
					_gym_t = count_step * (0.75 if _round >= 4 else 1.0)
				else:
					gym_phase = Gym.ASK
					_gym_t = ask_seconds
					_ask_grace = 0.5
					_say(&"cassette_gym_ask", -2.0)
					_phase_text(tr(&"cassette_gym_ask"), &"cassette_gym_hint_still")
					if _cust_mode == &"stage":
						_hide_custodian(_cust_seen > 0.0)
		Gym.ASK:
			_gym_t -= delta
			_ask_grace -= delta
			var moved := player.noise_level() > 0.0 and not _hidden_in_locker()
			if _ask_grace <= 0.0 and (moved or torch_on()):
				_found(&"cassette_gym_heard")
				return
			if _gym_t <= 0.0:
				# silence means "ready": she turns round and looks
				it.global_rotation.y = -PI * 0.5
				if _it_sees(false):
					_found(&"cassette_gym_seen")
					return
				_start_search()
		Gym.SEARCH:
			_tick_search(delta)
		Gym.CHASE:
			_tick_chase(delta)


func _say_number(n: int) -> void:
	_say(StringName("cassette_num_%d" % n), -4.0)
	_phase_text(tr(StringName("cassette_num_%d" % n)), &"cassette_gym_hint_move")


## Her voice (a girl's murmur, pitched up); the words themselves are on the banner at the top.
func _say(_key: StringName, db: float) -> void:
	if not count_voice.is_empty():
		_play(count_voice[randi() % count_voice.size()], it.global_position + Vector3(0, 1.8, 0), db, randf_range(1.25, 1.35))


func _found(why: StringName) -> void:
	if _free_pass and _round == 1:
		# the first time she only asks again: a chance to learn the game
		_free_pass = false
		_say(&"cassette_gym_not_yet", -2.0)
		hud.show_thought(&"cassette_thought_gym_warn", 6.0)
		gym_phase = Gym.COUNT
		_count_n = 5
		_gym_t = 2.0
		it.global_rotation.y = PI * 0.5
		_phase_text(tr(&"cassette_gym_not_yet"), &"cassette_gym_hint_move")
		return
	gym_phase = Gym.CHASE
	_phase_text(tr(&"cassette_gym_found"), why)
	_say(&"cassette_gym_found", 0.0)
	_play(scream, it.global_position + Vector3(0, 1.6, 0), -4.0)
	if it_animator != null and it_animator.has_method(&"play_once"):
		it_animator.call(&"play_once", &"Scream")
	_gym_t = 0.7


func _tick_chase(delta: float) -> void:
	_gym_t -= delta
	if _gym_t > 0.0:
		return
	var to := player.global_position - it.global_position
	to.y = 0.0
	if to.length() < catch_distance + 0.2:
		gym_phase = Gym.OFF
		catch_by(it, KILL)
		return
	var step := to.normalized() * minf(gym_chase_speed * delta, to.length())
	it.global_position += step
	# down off the stage and onto the floor as she comes
	it.global_position.y = CS_STAGE_Y if it.global_position.x > 50.0 else move_toward(it.global_position.y, 0.0, delta * 2.5)
	it.global_rotation.y = atan2(step.x, step.z)
	_gym_steps(delta, 0.3)


const CS_STAGE_Y := 1.0


func _start_search() -> void:
	gym_phase = Gym.SEARCH
	_route.clear()
	_route_i = 0
	_route_wait = 0.0
	_phase_text(tr(&"cassette_gym_search"), &"cassette_gym_hint_search")
	# the first time she is hiding in a locker, Sachiko comes straight to it and stands at the door
	var hs := _player_hide_spot()
	if hs != null and not _locker_scare:
		_locker_scare = true
		var out := (hs.get_node("Out") as Node3D).global_position
		var front := out.lerp((hs.get_node("Inside") as Node3D).global_position, 0.35)
		var f := Vector3(front.x, 0, front.z)
		var way: Array[String] = ["GNt", "GNb"]
		if out.z > -1.5:
			way = ["GSt", "GSb", "Fse"]
		elif out.x < 40.0:
			way = ["GNt", "GNb", "Fmn", "Fdoor", "Fin"]
		for k: String in way:
			_route.append([_gym_pts[k], 0.0])
		_route.append([f, 4.0])
		way.reverse()
		for k: String in way:
			_route.append([_gym_pts[k], 0.0])
		_route.append([_gym_pts["GS"], 0.0])
		_route_face_locker = (hs.get_node("Inside") as Node3D).global_position
		return
	_route_face_locker = Vector3.INF
	# otherwise the route that passes nearest to her
	var best := ""
	var bd := INF
	for r: String in _gym_routes:
		var d := INF
		for k: String in r.split(","):
			d = minf(d, (_gym_pts[k] as Vector3).distance_to(player.global_position))
		d += randf_range(0.0, 3.0)
		if d < bd:
			bd = d
			best = r
	for k: String in best.split(","):
		if k == "GS" and _route.is_empty():
			continue
		_route.append([_gym_pts[k], 1.2 if k.begins_with("F") and randf() < 0.3 else 0.0])
	if _round == 2:
		_ball_far()


var _route_face_locker: Vector3 = Vector3.INF


func _player_hide_spot() -> Node3D:
	for p: NodePath in gym_hides:
		var h := get_node_or_null(p) as JHHideSpot
		if h != null and h.inside:
			return h
	return null


func _tick_search(delta: float) -> void:
	if _route_i >= _route.size():
		_start_gym_round()
		return
	if _it_sees(true) or (not _hidden_in_locker() and it.global_position.distance_to(player.global_position) < 1.6):
		_found(&"cassette_gym_seen")
		return
	if player.noise_level() >= 1.0 and it.global_position.distance_to(player.global_position) < 10.0:
		_found(&"cassette_gym_heard")
		return
	if torch_on() and _it_sees(false):
		_found(&"cassette_gym_light")
		return
	var tgt: Vector3 = _route[_route_i][0]
	var to := tgt - it.global_position
	if to.length() < 0.06:
		if _route_wait <= 0.0:
			_route_wait = float(_route[_route_i][1])
			if _route_wait > 3.0 and _route_face_locker != Vector3.INF:
				# at the locker door: face it, breathe, wait
				var f := _route_face_locker - it.global_position
				it.global_rotation.y = atan2(f.x, f.z)
				_play(it_step, it.global_position, -4.0, 0.6)
				JHJumpscare.hit(self, [sting_big] as Array[AudioStream], -6.0, 0.25)
			if _route_wait <= 0.0:
				_route_i += 1
			return
		_route_wait -= delta
		if _route_wait <= 0.0:
			_route_i += 1
		return
	var step := to.normalized() * minf(gym_speed * delta, to.length())
	it.global_position += step
	if Vector2(step.x, step.z).length() > 0.0005:
		it.global_rotation.y = atan2(step.x, step.z)
	_gym_steps(delta, 0.55)


func _start_gym_round() -> void:
	_round += 1
	gym_phase = Gym.COUNT
	_count_n = 0
	_gym_t = 1.8
	_it_to_count_spot()
	if _round == 3:
		_show_custodian(Vector3(55.2, 1.0, -4.2), -PI * 0.5, &"stage")
	_phase_text(tr(&"cassette_gym_turns"), &"cassette_gym_hint_move")


func _gym_steps(delta: float, gap: float) -> void:
	_gym_step_t -= delta
	if _gym_step_t <= 0.0:
		_gym_step_t = gap
		_teke(it.global_position + Vector3(0, 0.1, 0), -7.0)


func _ball_far() -> void:
	await get_tree().create_timer(3.0).timeout
	var at := Vector3(36.5, 0.2, 7.5)
	var gap := 0.5
	for i in 4:
		_play(bounce_sound, at, -6.0 - i * 2.0, 0.85)
		await get_tree().create_timer(gap).timeout
		gap *= 0.8


func _gym_key(n: int) -> void:
	if n == 1:
		hud.show_thought(&"cassette_thought_key1", 4.5)
		await get_tree().create_timer(4.0).timeout
		if _ended or Story.has(&"cassette_called"):
			return
		Story.set_flag(&"cassette_store_ringing")
		_store_ring = 14.0
	else:
		hud.show_thought(&"cassette_thought_key2", 4.5)
	if Story.has(&"cassette_gym_key1") and Story.has(&"cassette_gym_key2"):
		_obj(&"cassette_obj_back")
	elif Story.has(&"cassette_padlocks_seen"):
		_obj(&"cassette_obj_key2" if Story.has(&"cassette_gym_key1") else &"cassette_obj_key1")


func _stop_store_ring() -> void:
	_store_ring = 0.0
	_store_player.stop()
	Story.clear_flag(&"cassette_store_ringing")


## Mr. Kuroda's voice, from a phone that should not reach him (a year before he opened the door at Yoake Mart).
func _kuroda_call() -> void:
	_stop_store_ring()
	Story.set_flag(&"cassette_called")
	_play(static_sound, player.global_position + Vector3(0, 1.6, 0), -14.0)
	for i in 4:
		var l := JHDialogueLine.new()
		l.style = JHDialogueLine.Style.PHONE
		l.speaker_key = &"cassette_speaker_man"
		l.text_key = StringName("cassette_line_kuroda_%d" % (i + 1))
		l.duration = 4.5
		hud.queue_line(l)
	for i in 4:
		if not kuroda_voice.is_empty():
			_play(kuroda_voice[i % kuroda_voice.size()], player.global_position + Vector3(0, 1.6, 0), -10.0)
		await get_tree().create_timer(4.5).timeout
		if _ended:
			return
	hud.show_thought(&"cassette_thought_after_call", 5.0)


func _back_door() -> void:
	var k1 := Story.has(&"cassette_gym_key1")
	var k2 := Story.has(&"cassette_gym_key2")
	if not (k1 and k2):
		if not Story.has(&"cassette_padlocks_seen"):
			Story.set_flag(&"cassette_padlocks_seen")
		hud.show_thought(&"cassette_thought_padlock_one" if (k1 or k2) else &"cassette_thought_padlocks", 4.5)
		_obj(&"cassette_obj_key2" if k1 else &"cassette_obj_key1")
		return
	if _ending:
		return
	_ending = true
	gym_on = false
	gym_phase = Gym.OFF
	_phase_root.modulate.a = 0.0
	_hide_custodian(false)
	var lore_n := lore.found_count() if lore != null else 0
	if Story.has(&"run_kept_cassette") and lore_n >= true_lore:
		_true_ending()
	else:
		_normal_ending()


func _normal_ending() -> void:
	it.visible = false
	if it_breath != null:
		it_breath.stop()
	var d := get_node_or_null(back_door) as Node3D
	_play(chain_sound, player.global_position + Vector3(0, 1.0, 0.8), -2.0, 0.7)
	if d != null:
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(d, "rotation_degrees:y", float(d.get_meta(&"open_deg", -90.0)), 1.6)
	_play(door_sound, player.global_position + Vector3(0, 1.4, 1.0), -2.0)
	end_dream(&"dream_cassette_outro")


## Found. She is the one who was hidden, and now somebody has found her; and then it is not Sachiko standing
## there any more, but the tall one with the folded hands, who ties a tag to her cassette player.
func _true_ending() -> void:
	player.controls_enabled = false
	var d := get_node_or_null(back_door) as Node3D
	_play(chain_sound, player.global_position + Vector3(0, 1.0, 0.8), -2.0, 0.7)
	if d != null:
		_play(creak_sound, d.global_position + Vector3(0.45, 1.2, 0), -4.0, 0.6)
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(d, "rotation_degrees:y", -14.0, 1.4)
	await get_tree().create_timer(1.8).timeout
	# behind her
	var back := player.global_basis.z.normalized()
	back.y = 0.0
	var at := player.global_position + back.normalized() * 1.3
	at.y = 0.0
	it.global_position = at
	var to := player.global_position - at
	it.global_rotation.y = atan2(to.x, to.z)
	it.visible = true
	if it_breath != null:
		it_breath.play()
	var w := JHDialogueLine.new()
	w.style = JHDialogueLine.Style.SPEECH
	w.speaker_key = &"cassette_speaker_girl"
	w.text_key = &"cassette_line_found_you"
	w.duration = 3.0
	hud.queue_line(w)
	_play(whisper, at + Vector3(0, 1.6, 0), -2.0)
	await get_tree().create_timer(0.8).timeout
	player.look_toward(at + Vector3(0, 1.9, 0), 0.9)
	await get_tree().create_timer(1.2).timeout
	JHJumpscare.hit(self, hit_big, 0.0, 0.8)
	hud.fade_to(1.0, 0.12)
	await get_tree().create_timer(2.2).timeout
	it.visible = false
	if it_breath != null:
		it_breath.stop()
	_show_custodian(at, it.global_rotation.y, &"end")
	_play(bell_sound, at + Vector3(0, 1.5, 0), -8.0, 0.6)
	hud.fade_to(0.0, 2.5)
	player.look_toward(at + Vector3(0, 2.1, 0), 0.4)
	await get_tree().create_timer(4.0).timeout
	# at its feet, her cassette player, a paper tag tied to it
	var ep := get_node_or_null(end_player) as Node3D
	if ep != null:
		var mid := player.global_position.lerp(at, 0.55)
		ep.global_position = Vector3(mid.x, 0.0, mid.z)
		ep.global_rotation.y = it.global_rotation.y
		player.look_toward(ep.global_position, 1.6)
	await get_tree().create_timer(1.8).timeout
	hud.show_thought(&"cassette_thought_kept_end", 4.5)
	await get_tree().create_timer(4.5).timeout
	Story.set_flag(&"run_true_cassette")
	end_dream(&"dream_cassette_outro_true")


func _retry_round2() -> void:
	_stop_store_ring()
	for p: NodePath in gym_hides:
		var h := get_node_or_null(p) as JHHideSpot
		if h != null and h.inside:
			h.force_out()
	if gym_on:
		_hide_custodian(false)
		_round = maxi(_round, 1)
		_start_gym_round()
		_gym_t = 3.0
