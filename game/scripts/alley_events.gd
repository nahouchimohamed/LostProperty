class_name LPAlleyEvents
extends Node
## The back alley on the walk to work: a different scare each night, worse every night.
##   Night 1  footsteps behind Haru that stop when she stops (and a breath when they do); a woman peeks
##            round the corner at the end of the alley, watching. Come close and she snaps back and runs;
##            look away and she is simply gone.
##   Night 2  a black cat bursts out of the rubbish bags.
##   Night 3  the flickering lamp goes out; when it comes back a woman is standing right in front of her.
##   Night 4  a camcorder with a lost-property tag (Haru's own name) on a crate. The far half of the alley
##            is pitch dark; through the night vision someone stands there, nearer every time she looks.
##   Night 5  every light dies. The Custodian is in the alley. It only moves while nobody is looking.
## The places are zones (EventBus "zone_enter:<id>"); the lines are thought keys in strings.csv.

@export var player_path: NodePath
@export var hud_path: NodePath
## Every lamp in the alley (the night 5 blackout puts them all out).
@export var lights: Array[NodePath] = []
## The sodium lamp that flickers (night 3).
@export var flicker_light: NodePath
## The lamp in the far half (dead on nights 4 and 5).
@export var far_light: NodePath
## The vending machines (their lit fronts go dark in the blackout) and their glow.
@export var vending_path: NodePath
@export var vending_glow: NodePath
## A woman, seen with the eyes (nights 1 and 3).
@export var walker_path: NodePath
## The same woman on the camcorder's tape layer: only the camcorder sees her (night 4).
@export var tape_figure_path: NodePath
@export var custodian_path: NodePath
@export var cat_path: NodePath
@export var bags_path: NodePath
## The camcorder on its crate (taken on night 4, or night 5 if left).
@export var camcorder_item: NodePath
## Where the woman peeks round the corner at the end of the alley (night 1): she stands here, hidden by the
## wall, facing the alley (+Z), and leans out. `run_to` is where her running steps fade away.
@export var peek_at: NodePath
@export var run_to: NodePath
## How far she leans (degrees; + leans towards her -X, - towards +X) and how close Haru may come before
## she snaps back.
@export var peek_lean: float = -24.0
@export var flee_distance: float = 7.0
## The far half's centre line: from its start (near the jog) to the exit. Night 4 and 5 figures stand on it.
@export var far_start: NodePath
@export var far_end: NodePath
## The camcorder batteries in the night 5 maze (children named Battery0, Battery1, ...).
@export var batteries_root: NodePath
@export_group("Sounds")
@export var step_sounds: Array[AudioStream] = []
@export var rustle: AudioStream
@export var cat_cry: AudioStream
@export var buzz: AudioStream
@export var power_down: AudioStream
@export var sting: AudioStream
@export var hit: AudioStream
@export var impact: AudioStream
@export var shriek: AudioStream
@export var breath: AudioStream
@export var heavy_step: AudioStream
## A can coming down inside a vending machine and landing in the tray (a real recording), and when in it
## the can hits the tray (seconds from its start: her head snaps round then).
@export var can_drop: AudioStream
@export var can_drop_hit_at: float = 0.5

## The Custodian's kill (core JHKillSequence), the same as in the maze.
const CUSTODIAN_KILL := preload("res://game/data/kills/custodian.tres")

var player: JHPlayer
var hud: JHHud
var cam: JHCamcorder
var night: int = 1
var _done: Dictionary = {}
var _steps: AudioStreamPlayer3D
var _dark: bool = false
# night 4: how many times she has been seen; night 5: the Custodian's hunt
var _tape_stage: int = -1
var _tape_seen: bool = false
var _hunt: bool = false
var _screamed: bool = false
var _unseen: float = 0.0
var _vending_mats: Dictionary = {}


func _ready() -> void:
	player = get_node(player_path) as JHPlayer
	hud = get_node(hud_path) as JHHud
	cam = player.get_node_or_null("Camcorder") as JHCamcorder
	EventBus.event.connect(_on_event)
	for p: NodePath in [walker_path, tape_figure_path, custodian_path, cat_path]:
		var n := get_node_or_null(p) as Node3D
		if n != null:
			n.visible = false
	_steps = AudioStreamPlayer3D.new()
	_steps.bus = &"SFX"
	_steps.unit_size = 4.0
	add_child(_steps)
	_setup.call_deferred()


func _setup() -> void:
	night = LPGame.night()
	var far := get_node_or_null(far_light) as Light3D
	if far != null and night >= 4:
		far.visible = false  # the lamp down there is dead from night 4
	var item := get_node_or_null(camcorder_item) as Node3D
	if item != null:
		item.visible = night >= 4 and not Story.has(&"run_camcorder")
		item.process_mode = Node.PROCESS_MODE_INHERIT if item.visible else Node.PROCESS_MODE_DISABLED


func _on_event(id: StringName, _d: Dictionary) -> void:
	var s := String(id)
	if s == "camcorder_taken":
		_take_camcorder()
		return
	if s.begins_with("battery_taken:"):
		var root := get_node_or_null(batteries_root)
		var b := root.get_node_or_null(s.trim_prefix("battery_taken:")) as Node3D if root != null else null
		if b != null:
			b.visible = false
			b.process_mode = Node.PROCESS_MODE_DISABLED
		if cam != null:
			cam.add_spare(1)
		hud.show_thought(&"thought_battery", 3.0)
		return
	if not s.begins_with("zone_enter:"):
		return
	var zone := s.trim_prefix("zone_enter:")
	match [night, zone]:
		[1, "alley_b"]:
			_once("n1_steps", _footsteps_behind)
		[1, "vending"]:
			_once("n1_can", _can_drops)
		[1, "alley_b2"]:
			_once("n1_peek", _woman_peeks)
		[2, "alley_cat"]:
			_once("n2_cat", _cat_bursts)
		[3, "alley_flick"]:
			_once("n3_flicker", _flicker_woman)
		[4, "alley_jog"]:
			_once("n4_hint", func() -> void:
				if not Story.has(&"run_camcorder"):
					hud.show_thought(&"thought_alley_crate", 3.5))
		[4, "alley_b"]:
			_once("n4_dark", _tape_woman_begin)
		[5, "alley_jog"]:
			_once("n5_blackout", _blackout)
	if night >= 4 and zone == "alley_exit":
		_stop_hunts()


func _once(key: String, f: Callable) -> void:
	if _done.has(key):
		return
	_done[key] = true
	f.call()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _play_at(stream: AudioStream, at: Vector3, db: float = 0.0) -> void:
	if stream == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = &"SFX"
	p.volume_db = db
	p.unit_size = 4.0
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)


func _behind(dist: float) -> Vector3:
	var back := player.global_transform.basis.z
	back.y = 0.0
	return player.global_position + back.normalized() * dist + Vector3(0, 0.1, 0)


func _ahead_on_far_line(dist: float) -> Vector3:
	## A point on the far half's centre line, `dist` metres further along it than the player.
	var a := (get_node(far_start) as Node3D).global_position
	var b := (get_node(far_end) as Node3D).global_position
	var dir := (b - a).normalized()
	var along := clampf((player.global_position - a).dot(dir) + dist, 0.0, a.distance_to(b) - 0.3)
	return a + dir * along


func _face_player(n: Node3D) -> void:
	var p := player.global_position
	n.look_at(Vector3(p.x, n.global_position.y, p.z), Vector3.UP, true)


# --- night 1: footsteps, and someone at the end of the alley -----------------------------------

func _footsteps_behind() -> void:
	# her own steps, but one beat late and a few metres behind; they stop a moment after she does
	var last := player.global_position
	var still := 0.0
	var t := 0.0
	var gap := 0.0
	while t < 14.0 and still < 1.4:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var moved := player.global_position.distance_to(last)
		last = player.global_position
		if moved < 0.004:
			still += dt
		else:
			still = 0.0
		gap -= dt
		if gap <= 0.0 and still < 0.5:
			gap = 0.62
			if not step_sounds.is_empty():
				_steps.stream = step_sounds[randi() % step_sounds.size()]
				_steps.global_position = _behind(4.0)
				_steps.volume_db = -6.0
				_steps.play()
	if still >= 1.4:
		# when they stop: something breathing, right behind her
		await _wait(0.7)
		_play_at(breath, _behind(1.2) + Vector3(0, 1.5, 0), -16.0)
		await _wait(1.2)
		hud.show_thought(&"thought_alley_steps", 3.5)


func _woman_peeks() -> void:
	var w := get_node_or_null(walker_path) as Node3D
	var at := get_node_or_null(peek_at) as Node3D
	if w == null or at == null:
		return
	# hidden behind the corner, facing down the alley; she leans out until her head and a shoulder show
	var base := at.global_transform
	w.global_transform = base
	w.visible = true
	var lean := base
	lean.basis = base.basis * Basis(Vector3.BACK, deg_to_rad(peek_lean))
	var tw := create_tween()
	tw.tween_property(w, "global_transform", lean, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var face := lean * Vector3(0, 1.5, 0)
	var seen := false
	var unseen := 0.0
	var t := 0.0
	while t < 45.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var flat := Vector2(player.global_position.x - base.origin.x, player.global_position.z - base.origin.z)
		if flat.length() < flee_distance:
			# too close: she snaps back behind the wall and runs
			tw.kill()
			var back := create_tween()
			var hid := base.translated(base.basis.x * 0.5 * signf(peek_lean))
			back.tween_property(w, "global_transform", hid, 0.13)
			_play_at(sting, face, -10.0)
			await back.finished
			# behind the wall she turns and runs (her run clip), out of sight up the road
			var to_n := get_node_or_null(run_to) as Node3D
			if to_n != null:
				var dest := Vector3(to_n.global_position.x, hid.origin.y, to_n.global_position.z)
				w.look_at(dest, Vector3.UP, true)
				_animate(w, &"Zombie Run", 1.1)
				var run := create_tween()
				run.tween_property(w, "global_position", hid.origin.move_toward(dest, 2.5), 0.55)
				await run.finished
			w.visible = false
			_run_away(base.origin)
			await _wait(1.6)
			hud.show_thought(&"thought_alley_someone", 3.5)
			return
		if _in_view(face):
			seen = true
			unseen = 0.0
		elif seen:
			unseen += dt
			if unseen > 0.8:
				break  # Haru looked away: when she looks back, the corner is empty
	tw.kill()
	w.global_transform = base
	w.visible = false
	if seen:
		await _wait(0.4)
		hud.show_thought(&"thought_alley_someone", 3.5)


## Night 1: as Haru passes the vending machines, one of them drops a can, loud, with nobody near it.
## Her head snaps round to it. Then the beat that says so (trigger "alley_can_dropped") gets its line in.
func _can_drops() -> void:
	var g := get_node_or_null(vending_glow) as Light3D
	if g == null:
		return
	var tray := g.global_position + Vector3(0, -0.9, -0.5)
	# wait until she is right beside them (or gives up waiting)
	var t := 0.0
	while t < 8.0:
		var flat := Vector2(player.global_position.x - tray.x, player.global_position.z - tray.z)
		if flat.length() < 2.4:
			break
		await get_tree().process_frame
		t += get_process_delta_time()
	_play_at(can_drop, tray + Vector3(0, 0.3, 0), 6.0)
	await _wait(can_drop_hit_at - 0.05)
	# her head snaps round to the machine and holds there a moment: the can lies in the tray
	var had := bool(player.get(&"controls_enabled"))
	player.set(&"controls_enabled", false)
	player.look_toward(tray, 0.22)
	JHJumpscare.shake(self, 0.4, 0.035)
	await _wait(1.6)
	if had:
		player.set(&"controls_enabled", true)
	EventBus.event.emit(&"alley_can_dropped", {})


## Quick running steps from `from` along the road, fading away towards run_to.
func _run_away(from: Vector3) -> void:
	var to_n := get_node_or_null(run_to) as Node3D
	var to := to_n.global_position if to_n != null else from + Vector3(8, 0, 0)
	for i in 9:
		if step_sounds.is_empty():
			return
		var p := from.lerp(to, float(i) / 8.0)
		_play_at(step_sounds[randi() % step_sounds.size()], p + Vector3(0, 0.1, 0), -4.0 - i * 1.5)
		await _wait(0.27)


## Haru is looking at this point with her own eyes (in view, near the middle, not behind a wall).
func _in_view(at: Vector3) -> bool:
	var pc := player.camera
	if not pc.is_position_in_frustum(at):
		return false
	var to := (at - pc.global_position).normalized()
	if to.dot(-pc.global_transform.basis.z) < cos(deg_to_rad(32.0)):
		return false
	var q := PhysicsRayQueryParameters3D.create(pc.global_position, at)
	q.exclude = [player.get_rid()]
	return pc.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# --- night 2: the cat ----------------------------------------------------------------------

func _cat_bursts() -> void:
	var c := get_node_or_null(cat_path) as Node3D
	var bags := get_node_or_null(bags_path) as Node3D
	if c == null or bags == null:
		return
	await _wait(0.35)
	_play_at(rustle, bags.global_position, 2.0)
	await _wait(0.5)
	var from := bags.global_position + Vector3(0.3, 0.0, 0.0)
	var across := Vector3(-1.0, 0.0, from.z - 1.6)  # over to the far wall and away up the alley
	c.global_position = from
	c.look_at(across, Vector3.UP, true)
	c.visible = true
	var ap := c.find_children("*", "AnimationPlayer", true, false)
	if not ap.is_empty() and (ap[0] as AnimationPlayer).has_animation(&"SpookedPose"):
		(ap[0] as AnimationPlayer).play(&"SpookedPose")
	JHJumpscare.hit(self, [cat_cry, impact] as Array[AudioStream], 2.0, 0.45, 1.5)
	var tw := create_tween()
	tw.tween_property(c, "global_position", across + Vector3(0, 0.25, 0), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "global_position", across + Vector3(0, 0, -7.0), 0.9)
	await tw.finished
	c.visible = false
	await _wait(0.4)
	hud.show_thought(&"thought_alley_cat", 4.0)


# --- night 3: the flickering lamp ------------------------------------------------------------

func _flicker_woman() -> void:
	var l := get_node_or_null(flicker_light) as Light3D
	var w := get_node_or_null(walker_path) as Node3D
	if l == null or w == null:
		return
	_play_at(buzz, l.global_position, -2.0)
	for i in 3:
		l.visible = false
		await _wait(0.07)
		l.visible = true
		await _wait(0.12)
	l.visible = false
	await _wait(1.3)
	# she stands in the alley, a few steps ahead, facing Haru
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	w.global_position = Vector3(player.global_position.x, 0.0, player.global_position.z) + fwd.normalized() * 2.6
	w.global_position.x = clampf(w.global_position.x, -2.5, -0.9)  # inside the near half of the alley
	_face_player(w)
	w.visible = true
	l.visible = true
	JHJumpscare.hit(self, [sting, hit] as Array[AudioStream], 3.0, 0.7, 2.0)
	await _wait(0.9)
	l.visible = false
	await _wait(0.4)
	w.visible = false
	l.visible = true
	await _wait(0.8)
	hud.show_thought(&"thought_alley_woman", 3.5)


# --- night 4: the camcorder and the woman only it can see --------------------------------------

func _take_camcorder() -> void:
	Story.set_flag(&"run_camcorder", true)
	var item := get_node_or_null(camcorder_item) as Node3D
	if item != null:
		item.visible = false
		item.process_mode = Node.PROCESS_MODE_DISABLED
	hud.show_thought(&"thought_camcorder_tag", 4.5)
	await _wait(4.8)
	hud.show_thought(&"hint_camcorder", 5.0)


func _tape_woman_begin() -> void:
	if not Story.has(&"run_camcorder"):
		return
	hud.show_thought(&"thought_alley_dark", 4.0)
	_tape_stage = 0
	_tape_seen = false
	var f := get_node_or_null(tape_figure_path) as Node3D
	if f != null:
		f.global_position = _ahead_on_far_line(9.0)
		_face_player(f)
		f.visible = true


func _tape_tick(delta: float) -> void:
	var f := get_node_or_null(tape_figure_path) as Node3D
	if f == null or cam == null:
		return
	var head := f.global_position + Vector3(0, 1.4, 0)
	if cam.is_seeing(head, 25.0):
		if not _tape_seen:
			_tape_seen = true
			cam.interference(0.5, 0.5)
		_unseen = 0.0
		if _tape_stage >= 3 or player.global_position.distance_to(f.global_position) < 1.6:
			_tape_scare(f)
		return
	if not _tape_seen:
		return
	_unseen += delta
	if _unseen < 0.8:
		return
	# looked away: she is nearer the next time
	_tape_seen = false
	_unseen = 0.0
	_tape_stage += 1
	var d: float = [9.0, 5.5, 2.8, 0.9][mini(_tape_stage, 3)]
	if _tape_stage >= 3:
		# right in front of the lens
		var fwd := -player.camera.global_transform.basis.z
		fwd.y = 0.0
		f.global_position = Vector3(player.global_position.x, 0.0, player.global_position.z) + fwd.normalized() * d
	else:
		f.global_position = _ahead_on_far_line(d)
	_face_player(f)


func _tape_scare(f: Node3D) -> void:
	_tape_stage = -1
	JHJumpscare.hit(self, [impact, hit, shriek] as Array[AudioStream], 6.0)
	if cam != null:
		cam.interference(1.0, 1.2)
	await _wait(0.45)
	f.visible = false
	await _wait(1.6)
	var far := get_node_or_null(far_light) as Light3D
	if far != null:
		far.visible = true  # the dead lamp comes back on, as if nothing happened
	hud.show_thought(&"thought_alley_tape", 4.0)


# --- night 5: the blackout and the Custodian ------------------------------------------------

func _blackout() -> void:
	_dark = true
	_play_at(power_down, player.global_position + Vector3(0, 2.5, 0), 0.0)
	for p: NodePath in lights:
		var l := get_node_or_null(p) as Light3D
		if l != null:
			l.visible = false
	var g := get_node_or_null(vending_glow) as Light3D
	if g != null:
		g.visible = false
	_vending_power(false)
	await _wait(1.2)
	hud.show_thought(&"thought_alley_blackout" if Story.has(&"run_camcorder") else &"thought_alley_blackout_nocam", 4.0)
	var c := get_node_or_null(custodian_path) as Node3D
	if c == null:
		return
	c.global_position = _ahead_on_far_line(11.0)
	_face_player(c)
	c.visible = true
	_hunt = true
	_unseen = 0.0
	_play_at(breath, c.global_position + Vector3(0, 1.6, 0), -2.0)


func _seen_by_haru(at: Vector3) -> bool:
	if cam != null and cam.is_seeing(at, 30.0):
		return true
	# the phone light shows it too, close up
	var pc := player.camera
	return player.phone_light.visible and pc.is_position_in_frustum(at) and pc.global_position.distance_to(at) < 7.0


func _hunt_tick(delta: float) -> void:
	var c := get_node_or_null(custodian_path) as Node3D
	if c == null:
		return
	var face := c.global_position + Vector3(0, 1.6, 0)
	var dist := Vector2(c.global_position.x - player.global_position.x, c.global_position.z - player.global_position.z).length()
	if dist < 1.9:
		_custodian_scare(c)
		return
	if _seen_by_haru(face):
		_unseen = 0.0
		if not _screamed:
			# the first time Haru finds it in the viewfinder, it screams at her
			_screamed = true
			_animate(c, &"Scream")
			_play_at(shriek, face, -4.0)
		return
	_unseen += delta
	if _unseen < 2.2:
		return
	# unseen: it comes closer, a heavy step at a time
	_unseen = 0.0
	var to := Vector3(player.global_position.x, 0.0, player.global_position.z)
	var step := minf(2.6, dist - 0.5)
	c.global_position += (to - Vector3(c.global_position.x, 0.0, c.global_position.z)).normalized() * step
	_face_player(c)
	_play_at(heavy_step, c.global_position, 2.0)


func _custodian_scare(c: Node3D) -> void:
	_hunt = false
	var fwd := -player.camera.global_transform.basis.z
	fwd.y = 0.0
	c.global_position = Vector3(player.global_position.x, 0.0, player.global_position.z) + fwd.normalized() * 1.6
	_face_player(c)
	if cam != null:
		cam.interference(1.0, 1.5)
	# its kill (core JHKillSequence): she is knocked down in the dark, and comes to on the ground
	player.controls_enabled = false
	var k := JHKillSequence.start(self, player, c, CUSTODIAN_KILL, [hud])
	await k.finished
	hud.fade_to(1.0, 0.0)
	k.release()
	c.visible = false
	await _wait(1.0)
	hud.fade_to(0.0, 1.4)
	player.controls_enabled = true
	# the lights stutter back
	for i in 4:
		for p: NodePath in lights:
			var l := get_node_or_null(p) as Light3D
			if l != null:
				l.visible = i % 2 == 1
		await _wait(0.12)
	var g := get_node_or_null(vending_glow) as Light3D
	if g != null:
		g.visible = true
	_vending_power(true)
	_dark = false
	hud.show_thought(&"thought_alley_after", 4.0)


## A one-off clip on an animated figure (its JHCreatureAnimator child), if it has one.
func _animate(figure: Node, clip: StringName, playback: float = 1.0) -> void:
	var a := figure.get_node_or_null("Animator")
	if a != null and a.has_method(&"play_once"):
		a.call(&"play_once", clip, playback)


func _stop_hunts() -> void:
	# reaching the road ends whatever was in the alley
	_hunt = false
	_tape_stage = -1
	for p: NodePath in [tape_figure_path, custodian_path]:
		var n := get_node_or_null(p) as Node3D
		if n != null:
			n.visible = false


func _vending_power(on: bool) -> void:
	var v := get_node_or_null(vending_path)
	if v == null:
		return
	for c: Node in v.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if on:
			mi.material_override = null
			continue
		var src := mi.get_active_material(0) as BaseMaterial3D
		if src == null or not src.emission_enabled:
			continue
		if not _vending_mats.has(src):
			var off := src.duplicate() as BaseMaterial3D
			off.emission_enabled = false
			off.albedo_color = src.albedo_color.darkened(0.6)
			_vending_mats[src] = off
		mi.material_override = _vending_mats[src]


func _process(delta: float) -> void:
	if _tape_stage >= 0:
		_tape_tick(delta)
	if _hunt:
		_hunt_tick(delta)
