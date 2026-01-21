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
@export var clerk_path: NodePath
## Where the clerk walks: counter -> time clock, and time clock -> out of the shop and away.
@export var clerk_to_clock: Array[NodePath] = []
@export var clerk_leave: Array[NodePath] = []
@export var lost_door_marker: NodePath
@export var scare_sound: AudioStream
@export var door_sound: AudioStream
@export var clock_sound: AudioStream

var player: JHPlayer
var hud: JHHud
var menus: JHMenus
var sonoda: JHNpcActor
var clerk: JHNpcActor
var _ending: bool = false


func _ready() -> void:
	player = get_node(player_path) as JHPlayer
	hud = get_node(hud_path) as JHHud
	menus = get_node(menus_path) as JHMenus
	sonoda = get_node(sonoda_path) as JHNpcActor
	clerk = get_node(clerk_path) as JHNpcActor
	EventBus.event.connect(_on_event)
	EventBus.state_loaded.connect(_sync_from_flags)
	menus.restart_requested.connect(restart)
	if SaveSystem.loading:
		return
	Story.reset()
	sonoda.visible = false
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
	match id:
		&"door_locked":
			_sonoda_scare()
		&"sasaki_to_back":
			_clerk_walk(clerk_to_clock, &"sasaki_at_clock")
			hud.show_objective(&"objective_follow")
		&"clock_ready":
			hud.show_objective(&"objective_clock")
		&"sasaki_look_door":
			var d := get_node_or_null(lost_door_marker) as Node3D
			if d != null:
				clerk.face(d.global_position)
		&"sasaki_leave":
			_clerk_leaves()
		&"part2_end":
			_end()


# --- the front door ----------------------------------------------------------

func _sonoda_scare() -> void:
	player.controls_enabled = false
	await get_tree().create_timer(1.1).timeout
	if not is_inside_tree():
		return
	# she stands right behind Haru, a little towards the stairs (her own door)
	var behind := player.global_basis.z
	behind.y = 0.0
	behind = behind.normalized()
	var side := behind.cross(Vector3.UP).normalized()
	var to_door := (get_node(sonoda_door_marker) as Node3D).global_position - player.global_position
	if side.dot(to_door) < 0.0:
		side = -side
	sonoda.global_position = player.global_position + behind * 0.62 + side * 0.22
	sonoda.global_position.y = player.global_position.y
	sonoda.look_at(Vector3(player.global_position.x, sonoda.global_position.y, player.global_position.z), Vector3.UP, true)
	sonoda.visible = true
	await get_tree().create_timer(1.4).timeout  # the quiet before
	var face := sonoda.global_position + Vector3.UP * 1.42
	var turn := player.look_toward(face, 1.5)
	await get_tree().create_timer(1.0).timeout
	if scare_sound != null:
		_play(scare_sound, player.global_position, 0.0)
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


func _play(stream: AudioStream, at: Vector3, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = &"SFX"
	p.volume_db = db
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)


func _sync_from_flags() -> void:
	sonoda.visible = false
	clerk.visible = not Story.has(&"sasaki_gone")
	hud.fade_to(0.0, 0.0)
	player.controls_enabled = true


func restart() -> void:
	Story.reset()
	get_tree().paused = false
	get_tree().reload_current_scene()
