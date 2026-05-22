class_name LPDreamCassette
extends LPDreamLevel
## Dream "The Cassette": 16 December, Minami High after dark. Mio Kanzaki goes back in for the four tapes
## her friend Aoi hid before she vanished in a game of hide-and-seek. The school is dark; Mio's torch runs
## on batteries. The one who is It moves only while no light is on her: the torch beam (in its cone, in
## range, nothing in between) or a room whose lights are switched on. Hold the beam on her long enough
## and she goes back into the dark (for a while). The last tape goes out over the school PA from the
## broadcast room; then the front doors open.
## Also here: the small scares (each happens once) and the torch's battery bar.

@export var lore_path: NodePath
@export var it_path: NodePath
@export var aoi_path: NodePath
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

const TAPE_ROOM_DOOR := {1: "B1", 2: "M1", 3: "L1", 4: "N1"}

var lore: JHLoreReader
var it: Node3D
var it_anim: AnimationPlayer
var it_animator: Node
var it_breath: AudioStreamPlayer3D
var aoi: Node3D
var aoi_anim: AnimationPlayer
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
var links: Dictionary = {}  # name -> PackedStringArray
var gates: Dictionary = {}  # name -> PackedStringArray (flag needed on that link, "" none)
var rooms: Dictionary = {}  # id -> {"box": AABB, "lights": Array[OmniLight3D], "left": float, "cool": float}
var power_cut: bool = false

var _once: Dictionary = {}
var _aoi_left: float = 0.0
var _aoi_seen: float = 0.0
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
	it.visible = false
	aoi = get_node(aoi_path) as Node3D
	var aaps := aoi.find_children("*", "AnimationPlayer", true, false)
	aoi_anim = aaps[0] as AnimationPlayer if not aaps.is_empty() else null
	if aoi_anim != null and aoi_anim.has_animation(&"idlez_001"):
		aoi_anim.get_animation(&"idlez_001").loop_mode = Animation.LOOP_LINEAR
		aoi_anim.play(&"idlez_001")
	aoi.visible = false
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


func dream_ready() -> void:
	hud.show_thought(&"cassette_hint_torch", 6.0)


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
	if _busy:
		return
	_tick_it(delta)
	_tick_aoi(delta)
	_tick_scares(delta)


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
	for h: float in [0.9, 1.6]:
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
		catch_at(it.global_position + Vector3(0, 1.6, 0))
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
		_step_t = 0.42 if speed > 2.0 else 0.6
		_play(it_step, it.global_position + Vector3(0, 0.1, 0), -10.0, randf_range(0.7, 0.85))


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
	_freeze = 2.0
	JHJumpscare.hit(self, [sting_big] as Array[AudioStream], 0.0, 0.6)
	hud.show_objective(&"cassette_obj_tapes")
	hud.show_thought(&"cassette_thought_wake", 4.5)


# ------------------------------------------------------------------------------------------------ Aoi

func _show_aoi(at: Vector3, face_player: bool, seconds: float) -> void:
	aoi.global_position = at
	if face_player:
		var to := player.global_position - at
		aoi.global_rotation.y = atan2(to.x, to.z)
	aoi.visible = true
	_aoi_left = seconds
	_aoi_seen = 0.0


func _tick_aoi(delta: float) -> void:
	if not aoi.visible:
		return
	_aoi_left -= delta
	var head := aoi.global_position + Vector3(0, 1.45, 0)
	var seen := player.camera.is_position_in_frustum(head) and _clear(player.camera.global_position, head)
	if seen:
		_aoi_seen += delta
	var lit := false
	if torch_on():
		var to := head - torch.global_position
		lit = to.length() < torch.spot_range and (-torch.global_basis.z).dot(to.normalized()) > cos(deg_to_rad(torch.spot_angle)) and seen
	var near := aoi.global_position.distance_to(player.global_position) < 4.0
	if _aoi_left <= 0.0 or _aoi_seen > 1.4 or lit or near:
		aoi.visible = false
		aoi.global_position.y = -20.0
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
	# Aoi peeking round the 2-C doorway (once two tapes are found), seen from the corridor by the stairs
	if in_corr and tapes() >= 2 and pp.x > -1.0 and pp.x < 4.0 and _first(&"peek"):
		_show_aoi(Vector3(-4.75, 0, -3.35), true, 4.0)
	# Aoi standing at the far west end of the corridor, after the first tape
	if in_corr and tapes() >= 1 and pp.x < -12.0 and pp.x > -20.0 and _first(&"west_end"):
		_show_aoi(Vector3(-32.3, 0, -1.5), true, 5.0)
	# Aoi outside the window in the courtyard, after the third tape
	if in_corr and tapes() >= 3 and pp.x > -24.0 and pp.x < -8.0 and _first(&"window"):
		_show_aoi(Vector3(pp.x - 4.0, 0, 1.4), true, 4.0)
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
	_play(chime_sound, player.global_position + Vector3(0, 2.6, 0), -10.0, 0.82)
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


func _library_door_shuts() -> void:
	var d := get_node_or_null(lib_door) as Node3D
	if d == null:
		return
	_play(creak_sound, d.global_position + Vector3(0, 1.2, 0), -2.0, 0.6)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(d, "rotation_degrees:y", 0.0, 4.5)
	await tw.finished
	_play(door_close_sound, d.global_position + Vector3(0, 1.2, 0), -4.0)
	Story.set_flag(&"cassette_lib_shut")


func _open_door(path: NodePath, flag: StringName) -> void:
	var d := get_node_or_null(path) as Node3D
	Story.set_flag(flag)
	if d == null:
		return
	_play(door_sound, d.global_position + Vector3(0, 1.2, 0), -3.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(d, "rotation_degrees:y", float(d.get_meta(&"open_deg", 90.0)), 1.4)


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
			hud.show_objective(&"cassette_obj_nurse")
			_ring_later()
		&"cassette_phone":
			_stop_ring()
			_play(static_sound, player.global_position + Vector3(0, 1.6, 0), -12.0)
			_line(&"cassette_line_phone", &"cassette_speaker_phone", 4.5)
		&"cassette_toilet":
			hud.show_thought(&"cassette_thought_toilet", 3.5)
		&"cassette_pa":
			_start_pa()
		&"cassette_front":
			if Story.has(&"cassette_door_open"):
				_escape()
			else:
				hud.show_thought(&"cassette_thought_front_locked", 4.0)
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
		hud.show_objective(&"cassette_obj_tapes")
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
		hud.show_objective(&"cassette_obj_pa")
	elif have >= 1 and n != 4:
		await get_tree().create_timer(4.0).timeout
		hud.show_objective(&"cassette_obj_tapes")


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
	hud.show_objective(&"cassette_obj_hold")
	_play(static_sound, player.global_position + Vector3(0, 2.6, 0), -12.0)
	_play(chime_sound, player.global_position + Vector3(0, 2.6, 0), -8.0, 0.8)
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
	_play(chime_sound, player.global_position + Vector3(0, 2.6, 0), -6.0, 0.7)
	_line(&"cassette_line_ready", &"cassette_speaker_pa", 4.0)
	Story.set_flag(&"cassette_door_open")
	var shut := get_node_or_null(shutter_writing) as Node3D
	if shut != null:
		shut.visible = true
	var chalk := get_node_or_null(chalk_path) as Label3D
	if chalk != null:
		chalk.set(&"key", &"cassette_chalk_found")
	for l: Node in get_tree().get_nodes_in_group(&"cassette_corr_light"):
		(l as Node3D).visible = true
		l.set_process(true)
	_play(sting, player.global_position + Vector3(0, 1.6, 0), -4.0)
	hud.show_objective(&"cassette_obj_out")


func _escape() -> void:
	it_on = false
	it.visible = false
	if it_breath != null:
		it_breath.stop()
	for p: NodePath in front_doors:
		var d := get_node_or_null(p) as Node3D
		if d != null:
			var tw := create_tween()
			tw.tween_property(d, "rotation_degrees:y", 70.0 if d.name.ends_with("R") else -70.0, 1.5)
	_play(door_sound, player.global_position + Vector3(0, 1.4, 1.0), -2.0)
	end_dream(&"dream_cassette_outro")


func on_retry() -> void:
	add_battery(maxf(0.0, 0.5 - battery))
	aoi.visible = false
	aoi.global_position.y = -20.0
	_stop_ring()
	if _woke or Story.has(&"cassette_pa_on"):
		it.visible = false
		it_hidden = true
		_respawn_in = 5.0
		_freeze = 0.0
		if it_breath != null:
			it_breath.stop()
		it_on = true
	if Story.has(&"cassette_pa_on") and not Story.has(&"cassette_door_open"):
		_pa_sequence()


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
