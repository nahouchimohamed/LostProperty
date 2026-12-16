class_name LPNightEvents
extends Node
## The store's story moments on nights 2 to 5 that need more than lines and flags: the pale customer
## and the lost-property tags (nights 2 and 4), the security cameras and the figure (night 3), the
## phone ringing behind the locked door and the blackout (night 4), and the maze under the Lost Property
## room with its five dream rooms and the endings (night 5): Haru takes each dreamt belonging back to its
## room (game/scripts/lp_maze_room.gd); all of them back = she clocks out; caught three times = handover.
## The lines, choices and timing are story beats (data); they emit the EventBus events this script reacts to.

const LPDreamLinks := preload("res://game/scripts/lp_dream_links.gd")

@export var player_path: NodePath
@export var hud_path: NodePath
@export var menus_path: NodePath
@export var tag_writer_path: NodePath
@export var cams_path: NodePath
@export_group("Night 2: the pale customer")
## The pale woman (the animated secretary, standing in her clip; she never walks: she is there, then she is not).
@export var pale_path: NodePath
@export var pale_spot: NodePath
@export var umbrella_path: NodePath
@export var shoe_path: NodePath
@export_group("Night 3: the cameras")
## SubViewports with a Camera3D each, in the order of the console's feeds.
@export var feeds: Array[NodePath] = []
## Seen only by the security cameras (on its own render layer).
@export var figure_path: NodePath
## Where the figure stands: in the aisle first, then in the office doorway, then in the camera's face.
@export var figure_spots: Array[NodePath] = []
@export var nametag_path: NodePath
@export_group("Night 4: the door")
@export var lost_door_path: NodePath
@export var door_ring_path: NodePath
@export_group("Night 5: the room")
@export var custodian_path: NodePath
@export var room_bulb_path: NodePath
## The maze under the shop: the thing that hunts Haru through it, and where she wakes after it catches her.
@export var stalker_path: NodePath
@export var maze_start_path: NodePath
## Times it may catch her before it keeps her.
@export var catches_allowed: int = 3
@export var dawn_path: NodePath
@export_group("Sounds")
@export var scare_hit: AudioStream
@export var sting: AudioStream
@export var static_sound: AudioStream
@export var rattle_sound: AudioStream
@export var power_down: AudioStream
@export var bulb_buzz: AudioStream
@export var pen_sound: AudioStream
## Slow wet breathing that comes from the pale customer while she stands there.
@export var pale_breath: AudioStream
## The jump scares' layers: a loud sting and a heavy impact, on top of scare_hit.
@export var shriek: AudioStream
@export var scare_impact: AudioStream
## A soft bell when a kept person's name is written right on their tag in the maze.
@export var free_sound: AudioStream

const OWN_NAME := ["haru", "minase", "minaseharu", "haruminase", "水瀬", "水瀬ハル", "ハル", "はる", "みなせ", "みなせはる", "水瀬晴"]

## How the Custodian kills when it reaches her (core JHKillSequence).
const CUSTODIAN_KILL := preload("res://game/data/kills/custodian.tres")
## The maze's floor (the build script's MZ_O.y): the goal shows when Haru reaches it.
const MAZE_FLOOR_Y := -3.2

var player: JHPlayer
var hud: JHHud
var menus: JHMenus
var tags: JHTagWriter
var cams: JHCameraConsole
var _busy: bool = false
var stalker: JHMazeStalker
var _phone_light: SpotLight3D
var _phone_energy: float = 1.0
## Until this time (Story.now()) the maze's light holds steady: someone was just freed.
var _steady_until: float = -1.0


func _ready() -> void:
	player = get_node(player_path) as JHPlayer
	hud = get_node(hud_path) as JHHud
	menus = get_node_or_null(menus_path) as JHMenus
	tags = get_node_or_null(tag_writer_path) as JHTagWriter
	cams = get_node_or_null(cams_path) as JHCameraConsole
	EventBus.event.connect(_on_event)
	if cams != null:
		for p: NodePath in feeds:
			var f := get_node_or_null(p) as SubViewport
			if f != null:
				f.render_target_update_mode = SubViewport.UPDATE_DISABLED
				cams.feeds.append(f)
		cams.feed_shown.connect(_on_feed)
		cams.closed.connect(func() -> void: player.controls_enabled = true)
	stalker = get_node_or_null(stalker_path) as JHMazeStalker
	if stalker != null:
		stalker.caught.connect(_caught)
	for p: NodePath in [pale_path, figure_path, custodian_path]:
		var n := get_node_or_null(p) as Node3D
		if n != null:
			n.visible = false
	# the figure on night 3 is on render layer 20: only the security cameras see it
	for c: Node in player.find_children("*", "Camera3D", true, false):
		(c as Camera3D).set_cull_mask_value(20, false)
	_setup_night.call_deferred()


func _setup_night() -> void:
	if SaveSystem.loading:
		return
	var n := LPGame.night()
	if n >= 3:
		Story.set_flag(&"door_light", true)
	if n == 5:
		# the secret path: never answered a call, handed back every late item
		if Story.count(&"run_calls_answered") == 0 and Story.has(&"run_late1_returned") and Story.has(&"run_late2_returned"):
			Story.set_flag(&"secret_path", true)
		_open_lost_door()


func _on_event(id: StringName, _d: Dictionary) -> void:
	var s := String(id)
	if s.begins_with("write_tag:"):
		_write_late_tag(int(s.trim_prefix("write_tag:")))
		return
	if s.begins_with("place:"):
		_place(s.trim_prefix("place:"))
		return
	if s.begins_with("kept_tag:"):
		_write_kept_tag(s.trim_prefix("kept_tag:"))
		return
	match id:
		&"pale_arrive":
			_pale_arrive()
		&"pale_leave":
			_pale_leave()
		&"open_cams":
			_open_cams()
		&"figure_move":
			_move_figure(1)
		&"door_ring":
			_door_ring()
		&"room_enter":
			_room_enter()
		&"nobody_end":
			_ending(&"nobody")
		&"late_item_away":
			_late_item_away()
		&"phone_answered:n5":
			Story.clear_flag(&"secret_path")


# --- helpers -------------------------------------------------------------------

func _node(p: NodePath) -> Node3D:
	return get_node_or_null(p) as Node3D


func _play(stream: AudioStream, db: float = 0.0, at: Variant = null) -> void:
	if stream == null:
		return
	if at == null:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.bus = &"SFX"
		p.volume_db = db
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
	else:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = stream
		p3.bus = &"SFX"
		p3.volume_db = db
		add_child(p3)
		p3.global_position = at
		p3.play()
		p3.finished.connect(p3.queue_free)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _in_view(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	return cam.is_position_in_frustum(at) and cam.global_position.distance_to(at) < 25.0


static func is_own_name(text: String) -> bool:
	return JHTagWriter.matches(text, PackedStringArray(OWN_NAME))


# --- nights 2 and 4: late items ---------------------------------------------------

## She is simply there at the till when Haru looks up (no door, no footsteps).
func _pale_arrive() -> void:
	var pale := _node(pale_path)
	var spot := _node(pale_spot)
	if pale == null or spot == null:
		Story.set_flag(&"pale_waiting", true)
		return
	# wait until Haru is not looking at the till
	var t := 0.0
	while _in_view(spot.global_position + Vector3.UP) and t < 20.0:
		await _wait(0.25)
		t += 0.25
	pale.global_transform = spot.global_transform
	pale.visible = true
	pale.add_to_group(&"customer_at_till")
	Story.set_flag(&"pale_waiting", true)
	_pale_breathing(pale)
	# the first time Haru sees her: a cold sting
	t = 0.0
	while not _in_view(pale.global_position + Vector3.UP * 1.4) and t < 60.0:
		await _wait(0.1)
		t += 0.1
	if t < 60.0:
		_play(sting, 0.0)


## Her breathing, close and slow, for as long as she is there.
func _pale_breathing(pale: Node3D) -> void:
	if pale_breath == null or pale.has_node(^"Breath"):
		return
	var b := AudioStreamPlayer3D.new()
	b.name = "Breath"
	b.stream = pale_breath
	b.bus = &"SFX"
	b.volume_db = -8.0
	b.unit_size = 1.2
	b.pitch_scale = 0.8
	b.position = Vector3(0, 1.45, 0)
	pale.add_child(b)
	b.finished.connect(func() -> void:
		if pale.visible:
			b.play())
	b.play()


## Turns her head on her neck (degrees, on top of her clip; her "Pose" JHBonePose). Her ruined face is drawn
## around her head bone (LPPaleFace), so it goes round with it.
func _pale_head(pale: Node3D, yaw: float) -> void:
	var bp := pale.find_child("Pose", true, false)
	if bp == null:
		return
	var turns: Dictionary = (bp.get(&"turns") as Dictionary).duplicate()
	# (her head keeps its tilt, down and to one side, as it turns)
	if not bp.has_meta(&"tilt"):
		bp.set_meta(&"tilt", turns.get("mixamorig_Head", Vector3.ZERO))
	var tilt: Vector3 = bp.get_meta(&"tilt")
	turns["mixamorig_Head"] = Vector3(tilt.x, yaw, tilt.z)
	bp.set(&"turns", turns)


func _pale_leave() -> void:
	var pale := _node(pale_path)
	if pale == null:
		Story.set_flag(&"pale_gone", true)
		return
	await _wait(1.5)
	pale.remove_from_group(&"customer_at_till")
	pale.rotate_y(PI)  # she turns to go: her body, not her head, which stays on Haru
	_pale_head(pale, 180.0)
	# she is gone the moment Haru is not looking at her
	var t := 0.0
	while _in_view(pale.global_position + Vector3.UP) and t < 30.0:
		await _wait(0.2)
		t += 0.2
	pale.visible = false
	_pale_head(pale, 0.0)
	var br := pale.get_node_or_null(^"Breath") as AudioStreamPlayer3D
	if br != null:
		br.stop()
	Story.set_flag(&"pale_gone", true)
	_pale_face_to_face(pale)


## After she is gone: the next time Haru turns round, she is right there, a step away, face to face.
func _pale_face_to_face(pale: Node3D) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	await _wait(2.5)
	var yaw0 := cam.global_rotation.y
	var t := 0.0
	# wait for Haru to turn well away from where she was looking (or, failing that, any real turn)
	while t < 45.0 and is_inside_tree():
		var turned := absf(wrapf(cam.global_rotation.y - yaw0, -PI, PI))
		if turned > deg_to_rad(110.0) or (t > 20.0 and turned > deg_to_rad(45.0)):
			break
		await get_tree().process_frame
		t += get_process_delta_time()
	if not is_inside_tree() or Story.has(&"ending"):
		return
	var fwd := -cam.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var feet := Vector3(cam.global_position.x, player.global_position.y, cam.global_position.z) + fwd * 0.55
	pale.global_position = feet
	pale.look_at(Vector3(cam.global_position.x, feet.y, cam.global_position.z), Vector3.UP, true)
	# (her head stays as it is: the empty eyes are drawn where her eyes are in that pose)
	pale.visible = true
	JHJumpscare.hit(self, [scare_impact, scare_hit, shriek] as Array[AudioStream], 6.0)
	await _wait(0.5)
	pale.visible = false


## A late lost item is handed in (1 = night 2's umbrella, 2 = night 4's shoe): Haru fills in the tag.
func _write_late_tag(which: int) -> void:
	if tags == null:
		Story.set_flag(StringName("late%d_tagged" % which), true)
		return
	player.controls_enabled = false
	var item := &"tag_item_umbrella" if which == 1 else &"tag_item_shoe"
	var text := await tags.ask(&"tag_title_lost", &"tag_field_finder", item)
	_play(pen_sound, -6.0)
	Story.set_flag(StringName("run_late%d_name" % which), text)
	if is_own_name(text):
		Story.set_flag(&"run_own_name", true)
		Story.set_flag(StringName("late%d_own_name" % which), true)
	Story.set_flag(StringName("late%d_tagged" % which), true)
	player.controls_enabled = true


## The tagged item disappears from the counter while nobody is looking.
func _late_item_away() -> void:
	for p: NodePath in [umbrella_path, shoe_path]:
		var it := _node(p)
		if it == null or not it.visible:
			continue
		var t := 0.0
		while _in_view(it.global_position) and t < 60.0:
			await _wait(0.3)
			t += 0.3
		it.visible = false
		it.process_mode = Node.PROCESS_MODE_DISABLED


# --- night 3: the cameras -----------------------------------------------------------

func _open_cams() -> void:
	if cams == null or cams.is_open():
		return
	player.controls_enabled = false
	var start := 0
	if Story.has(&"night_3") and Story.has(&"aisle_checked") and not Story.has(&"cam_scare_done"):
		start = 2  # the back corridor: the office doorway, right behind her
	elif Story.has(&"night_3") and not Story.has(&"figure_seen"):
		start = 0
	cams.open(start)


func _on_feed(i: int) -> void:
	if not Story.has(&"night_3"):
		return
	if i == 1 and not Story.has(&"figure_seen") and Story.has(&"time_0300"):
		_figure_in_aisle()
	elif i == 2 and Story.has(&"aisle_checked") and not Story.has(&"cam_scare_done"):
		_cam_scare()


func _figure_in_aisle() -> void:
	_move_figure(0)
	await _wait(2.2)
	if cams.is_open() and cams.index == 1 and not Story.has(&"figure_seen"):
		_play(sting, -4.0)
		Story.set_flag(&"figure_seen", true)


func _move_figure(spot: int) -> void:
	var fig := _node(figure_path)
	if fig == null or spot >= figure_spots.size():
		return
	var m := _node(figure_spots[spot])
	if m == null:
		return
	fig.global_transform = m.global_transform
	fig.visible = true


## She is in the office doorway on the corridor camera; then her face fills the screen.
func _cam_scare() -> void:
	if _busy:
		return
	_busy = true
	_move_figure(1)
	await _wait(1.6)
	_move_figure(2)
	JHJumpscare.hit(self, [scare_impact, scare_hit, shriek] as Array[AudioStream], 5.0, 0.8)
	_play(static_sound, 2.0)
	cams.burst(0.5)
	await _wait(0.55)
	cams.close()
	var fig := _node(figure_path)
	if fig != null:
		fig.visible = false
	Story.set_flag(&"cam_scare_done", true)
	_busy = false


# --- night 4: the phone behind the door, the blackout -------------------------------

func _door_ring() -> void:
	var ring := _node(door_ring_path) as AudioStreamPlayer3D
	var t0 := Story.now()
	while ring != null and Story.now() - t0 < 9.0 and is_inside_tree():
		ring.play()
		await ring.finished
	if ring != null:
		ring.stop()
	Story.set_flag(&"heard_ring", true)
	await _wait(5.0)
	await _blackout()
	Story.set_flag(&"n4_door_done", true)


func _blackout() -> void:
	var lights: Array[Light3D] = []
	for c: Node in get_tree().get_nodes_in_group(&"store_light"):
		if c is Light3D and (c as Light3D).visible:
			lights.append(c as Light3D)
	_play(power_down, 0.0)
	for l: Light3D in lights:
		l.visible = false
	await _wait(2.5)
	var door := _node(lost_door_path)
	if door != null:
		_play(rattle_sound, 4.0, door.global_position + Vector3(0, 1.0, 0))
		_rattle(door, 2.6)
	await _wait(4.0)
	for l: Light3D in lights:
		l.visible = true


func _rattle(door: Node3D, seconds: float) -> void:
	var base := door.rotation
	var t := 0.0
	while t < seconds and is_inside_tree():
		door.rotation.y = base.y + randf_range(-0.006, 0.006)
		await get_tree().process_frame
		t += get_process_delta_time()
	door.rotation = base


# --- night 5: the room ------------------------------------------------------------------

func _open_lost_door() -> void:
	# the door is simply open tonight: the closed door (a JHFlagGate) hides on this flag
	Story.set_flag(&"lost_door_open", true)


func _room_enter() -> void:
	var bulb := _node(room_bulb_path) as Light3D
	if bulb != null:
		_play(bulb_buzz, -8.0, bulb.global_position)
	_set_carried()
	_maze_mood()
	_hold_up_phone()
	if Story.has(&"secret_path"):
		return  # nothing in here has her name on it
	# give her a little while to find her feet down there; then it starts walking
	await _wait(25.0)
	if not Story.has(&"ending"):
		Story.set_flag(&"maze_hunt", true)


## What Haru carries down: the belonging of every dream she had this run (one a night, the fifth at home
## before work). A run that somehow has none (a test, a dev start) carries all five, so the maze can still
## be played. Sets "carry_<id>" for each, "carry_total", and "carry_<n>" (which picks the task to show).
func _set_carried() -> void:
	if Story.count(&"carry_total") > 0:
		return
	var ids: Array[String] = []
	for id: String in LPDreamLinks.IDS:
		if Story.has(StringName("run_dreamt_%s" % id)):
			ids.append(id)
	if ids.is_empty():
		ids.assign(LPDreamLinks.IDS)
	for id: String in ids:
		Story.set_flag(StringName("carry_%s" % id), true)
	Story.set_flag(&"carry_total", ids.size())
	Story.set_flag(StringName("carry_%d" % ids.size()), true)
	EventBus.objectives_changed.emit()


## A belonging is set down in its room (lp_maze_room.gd shows it and plays the owner's thanks). The light
## holds and the thing in the maze stands still for a little while; it walks faster with each one back.
## All of them back: Haru survives.
func _place(id: String) -> void:
	if Story.has(StringName("placed_%s" % id)) or Story.has(&"ending"):
		return
	Story.set_flag(StringName("placed_%s" % id), true)
	Story.add_count(&"returned")
	var n := Story.count(&"returned")
	var total := maxi(Story.count(&"carry_total"), 1)
	EventBus.objectives_changed.emit()
	if hud != null:
		hud.show_objective(StringName(tr(&"maze_obj_returned") % [n, total]))
	_steady_until = Story.now() + 6.0
	var held := stalker != null and not stalker.paused
	if stalker != null:
		stalker.pace = clampf(float(n) / float(total), 0.0, 1.0)
		if held:
			stalker.paused = true
	if n >= total:
		await _wait(6.5)
		_survive()
		return
	await _wait(6.0)
	if held and stalker != null and not Story.has(&"ending"):
		stalker.paused = false


## Every belonging is back where it belongs: the maze goes still, it lets her go, and she clocks out.
func _survive() -> void:
	if Story.has(&"ending"):
		return
	if Story.has(&"wrote_own_name"):
		_ending(&"handover")
		return
	Story.set_flag(&"returned_all", true)
	if stalker != null:
		stalker.paused = true
	player.controls_enabled = false
	await _say(&"maze_thought_all", 4.0)
	_ending(&"clocked_out")


## Down the stairs the rain goes quiet; back up, it comes back. At the bottom, the first time: the goal.
func _maze_mood() -> void:
	var bus := AudioServer.get_bus_index(&"Ambience")
	if bus < 0:
		return
	var base := AudioServer.get_bus_volume_db(bus)
	var under := false
	while is_inside_tree():
		var deep := player.global_position.y < -1.2
		if deep and not Story.has(&"maze_goal_shown") and player.global_position.y < MAZE_FLOOR_Y + 0.6:
			Story.set_flag(&"maze_goal_shown", true)
			if hud != null and not Story.has(&"ending"):
				hud.show_objective(&"maze_obj_start")
		if deep != under:
			under = deep
			var from := AudioServer.get_bus_volume_db(bus)
			var to := base - 22.0 if deep else base
			for i in 20:
				AudioServer.set_bus_volume_db(bus, lerpf(from, to, (i + 1) / 20.0))
				await _wait(0.05)
		_flicker_phone()
		await _wait(0.1)


## Haru holds her phone up for its light (her own phone light, which she can still switch off).
func _hold_up_phone() -> void:
	if player.phone_light == null:
		return
	_phone_light = player.phone_light
	_phone_energy = _phone_light.light_energy
	if not _phone_light.visible:
		player.set_phone_light(true)


## When it is close, the light stutters (it does not go out for good: she can still see).
func _flicker_phone() -> void:
	if _phone_light == null or not _phone_light.visible:
		return
	if Story.now() < _steady_until:
		_phone_light.light_energy = _phone_energy
		return
	var close := stalker != null and stalker.near
	_phone_light.light_energy = _phone_energy * (randf_range(0.0, 0.8) if close and randf() < 0.5 else 1.0)


## It reached her unseen: she turns, it is right there; then she is at the foot of the stairs again.
func _caught() -> void:
	if Story.has(&"ending"):
		return
	player.controls_enabled = false
	var c := _node(custodian_path)
	if Story.has(&"kept_list_read") and not Story.has(&"kept_spared"):
		await _spared(c)
		return
	Story.add_count(&"maze_caught")
	if c != null:
		# its kill (core JHKillSequence): it freezes, its head snaps round, the scream, the lunge, she falls
		var k := JHKillSequence.start(self, player, c, CUSTODIAN_KILL, [hud])
		await k.finished
		hud.fade_to(1.0, 0.0)
		k.release()
		await _wait(0.9)
	else:
		JHJumpscare.hit(self, [scare_impact, scare_hit, shriek] as Array[AudioStream], 6.0)
		await _wait(0.7)
		hud.fade_to(1.0, 0.08)
		await _wait(1.6)
	if Story.count(&"maze_caught") >= catches_allowed:
		_ending(&"handover")
		return
	var start := _node(maze_start_path)
	if start != null:
		player.teleport_to(start.global_transform)
	if stalker != null:
		stalker.reset()
	await _wait(0.5)
	hud.fade_to(0.0, 1.6)
	EventBus.thought_requested.emit(StringName("thought_caught_%d" % mini(Story.count(&"maze_caught"), 2)), 4.0)
	await _wait(1.0)
	player.controls_enabled = true


## The secret of a run that found all five kept tags: Haru read the list of their names at the foot of
## the stairs, and the first time it reaches her, it stops, as if reading it too, and lets her go.
func _spared(c: Node3D) -> void:
	Story.set_flag(&"kept_spared", true)
	if stalker != null:
		stalker.paused = true
	if c != null:
		player.look_toward(c.global_position + Vector3(0, 2.0, 0), 0.5)
	_play(sting, -10.0)
	await _wait(1.2)
	EventBus.thought_requested.emit(&"link_thought_spared", 4.5)
	await _wait(3.0)
	await _flicker(0.6)
	if Story.has(&"ending"):
		return
	if stalker != null:
		stalker.reset()
		stalker.paused = true
	player.controls_enabled = true
	await _wait(8.0)
	if stalker != null and not Story.has(&"ending"):
		stalker.paused = false


func _flicker(seconds: float) -> void:
	var bulb := _node(room_bulb_path) as Light3D
	if bulb == null:
		return
	var base := bulb.light_energy
	var t := 0.0
	while t < seconds and is_inside_tree():
		bulb.light_energy = base * randf_range(0.0, 1.0)
		await _wait(0.06)
		t += 0.06
	bulb.light_energy = base


## Night 5: once a belonging is back in its room, its blank tag can take its owner's name (optional). The
## right name frees them (remembered in the Clocked Out ending); her own name is her own name anywhere in
## here (the handover).
func _write_kept_tag(id: String) -> void:
	if tags == null or _busy or Story.has(&"ending"):
		return
	_busy = true
	player.controls_enabled = false
	var text := await tags.ask(&"link_tag_title_kept", &"link_tag_field_kept", StringName("link_kept_item_%s" % id))
	_play(pen_sound, -6.0)
	player.controls_enabled = true
	_busy = false
	if text == "":
		return
	if is_own_name(text):
		Story.set_flag(StringName("kept_name_%s" % id), text)
		Story.set_flag(&"wrote_own_name", true)
		await _wait(1.5)
		_ending(&"handover")
		return
	if not LPDreamLinks.is_owner_name(id, text):
		EventBus.thought_requested.emit(&"link_thought_wrong", 3.5)
		_flicker(0.4)
		if stalker != null and Story.has(&"maze_hunt"):
			stalker.rush(1)
		return
	Story.set_flag(StringName("kept_name_%s" % id), text)
	Story.set_flag(StringName("freed_%s" % id), true)
	Story.add_count(&"freed_count")
	SaveSystem.set_progress("freed_%s" % id, true)
	_play(free_sound, -4.0)
	EventBus.thought_requested.emit(&"link_thought_freed", 4.0)
	# the light holds steady for a little while, and the thing in the maze stands still
	_steady_until = Story.now() + 8.0
	var lights: Array[Light3D] = []
	for l: Node in get_tree().get_nodes_in_group(&"maze_light"):
		if l is Light3D:
			lights.append(l as Light3D)
	var was: Array[float] = []
	for l: Light3D in lights:
		was.append(l.light_energy)
		l.light_energy *= 1.6
	var held := stalker != null and not stalker.paused
	if held:
		stalker.paused = true
	await _wait(8.0)
	for i in lights.size():
		if is_instance_valid(lights[i]):
			lights[i].light_energy = was[i]
	if held and stalker != null and not Story.has(&"ending"):
		stalker.paused = false


## The dreamt owners still unfreed (their things went back to their rooms with blank tags, or never did).
func _unfreed() -> Array[String]:
	var out: Array[String] = []
	for id: String in LPDreamLinks.IDS:
		if Story.has(StringName("run_dreamt_%s" % id)) and not Story.has(StringName("freed_%s" % id)):
			out.append(id)
	return out


func _ending(which: StringName) -> void:
	if Story.has(&"ending"):
		return
	Story.set_flag(&"ending", String(which))
	SaveSystem.set_progress("ending_%s" % which, true)
	player.controls_enabled = false
	match which:
		&"clocked_out":
			await _end_clocked_out()
		&"handover":
			await _end_handover()
		&"nobody":
			await _end_nobody()
	if menus != null:
		menus.show_end_screen(3.0, StringName("ending_%s_title" % which))


## A one-off clip on an animated figure (its JHCreatureAnimator child), if it has one.
func _animate(figure: Node, clip: StringName, playback: float = 1.0) -> void:
	var a := figure.get_node_or_null("Animator")
	if a != null and a.has_method(&"play_once"):
		a.call(&"play_once", clip, playback)


func _say(key: StringName, seconds: float) -> void:
	EventBus.thought_requested.emit(key, seconds)
	await _wait(seconds + 0.4)


func _end_clocked_out() -> void:
	var c := _node(custodian_path)
	await _flicker(1.5)
	if c != null:
		c.visible = false
	var bulb := _node(room_bulb_path) as Light3D
	if bulb != null:
		bulb.light_color = Color(1.0, 0.95, 0.85)
	await _say(&"end_co_1", 3.5)
	await _say(&"end_co_2", 4.0)
	hud.fade_to(1.0, 3.0)
	await _wait(3.5)
	await hud.show_card(tr(&"end_co_card1"), 3.5, 40)
	await hud.show_card(tr(&"end_co_card2"), 3.5, 40)
	await hud.show_card(tr(&"end_co_card3"), 3.5, 40)
	for id: String in LPDreamLinks.IDS:
		if Story.has(StringName("freed_%s" % id)):
			await hud.show_card(tr(StringName("link_end_freed_%s" % id)), 4.0, 36)


func _end_handover() -> void:
	var c := _node(custodian_path)
	var bulb := _node(room_bulb_path) as Light3D
	if bulb != null:
		bulb.visible = false
	_play(power_down, 0.0)
	await _wait(2.0)
	# it is right behind her
	if stalker != null:
		stalker.paused = true
	if c != null:
		var back := player.camera.global_basis.z if player.camera != null else Vector3.BACK
		back.y = 0.0
		c.global_position = player.global_position + back.normalized() * 1.0
		c.look_at(Vector3(player.global_position.x, c.global_position.y, player.global_position.z), Vector3.UP, true)
		c.visible = true
	if bulb != null:
		bulb.visible = true
		bulb.light_energy *= 0.4
	if c != null:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var face := c.global_position + Vector3(0, 2.0, 0)
			player.look_toward(face, 0.25)
		_animate(c, &"Attack_Lunge", 1.1)
	await _wait(0.2)
	JHJumpscare.hit(self, [scare_impact, scare_hit, shriek] as Array[AudioStream], 6.0)
	await _wait(0.9)
	hud.fade_to(1.0, 0.1)
	await _wait(2.5)
	# the last scene: her own voice, phoning the next clerk
	for k: StringName in [&"end_ho_call1", &"end_ho_call2", &"end_ho_call3", &"end_ho_call4"]:
		var l := JHDialogueLine.new()
		l.style = JHDialogueLine.Style.PHONE
		l.speaker_key = &"speaker_haru_phone"
		l.text_key = k
		l.show_japanese = true
		l.duration = 4.0
		l.delay_before = 0.6
		EventBus.line_requested.emit(l)
	await _wait(4.0 * 4 + 3.5)
	if not _unfreed().is_empty():
		await hud.show_card(tr(&"link_end_ho_unfreed"), 4.0, 36)


func _end_nobody() -> void:
	hud.fade_to(1.0, 3.0)
	await _wait(3.5)
	await hud.show_card(tr(&"end_nb_card1"), 3.5, 40)
	await hud.show_card(tr(&"end_nb_card2"), 3.5, 40)
