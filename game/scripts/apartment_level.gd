class_name LPApartmentLevel
extends Node3D
## Part 1 level logic that is specific to this game: the wake-up opening, the ending, the
## balcony door, the closet creep, the peephole view, rain loudness and small camera moves.
## Chores, story beats and objectives are data (.tres) used by the core systems.

@export var player_path: NodePath
@export var hud_path: NodePath
@export var menus_path: NodePath
@export var wake_marker: NodePath
@export var stand_marker: NodePath
@export var phone_path: NodePath
## Model parts that form the sliding balcony door panel, and the collision that blocks it.
@export var balcony_panels: Array[NodePath] = []
@export var balcony_open_offset: Vector3 = Vector3(0.82, 0, 0)  ## world space
@export var balcony_block_path: NodePath
@export var closet_panel_path: NodePath
@export var closet_creep_offset: Vector3 = Vector3(-0.12, 0, 0)  ## world space
@export var rain_path: NodePath
@export var rain_db_closed: float = -16.0
@export var rain_db_open: float = -4.0
@export var cat_path: NodePath
@export var door_look_target: NodePath
@export var objective_key: StringName = &"objective_get_ready"
@export var skip_opening: bool = false
## The next part, loaded after leaving the flat. Empty = show the end card instead.
@export_file("*.tscn") var next_scene: String = ""
## Night number -> the home chores for that night (task ids; each sets "job:<id>"). Chores not listed
## for a night stay off its list. Night 1 is the whole of Part 1.
@export var night_jobs: Dictionary = {}

var player: JHPlayer
var hud: JHHud
var menus: JHMenus
var _closed_pos: Dictionary = {}  # Node3D -> local position when closed
var _ending: bool = false


func _ready() -> void:
	player = get_node(player_path) as JHPlayer
	hud = get_node(hud_path) as JHHud
	menus = get_node(menus_path) as JHMenus
	for path: NodePath in balcony_panels + [closet_panel_path]:
		var n := get_node_or_null(path) as Node3D
		if n != null:
			_closed_pos[n] = n.position
	EventBus.flag_changed.connect(_on_flag)
	EventBus.event.connect(_on_event)
	EventBus.state_loaded.connect(_sync_from_flags)
	menus.restart_requested.connect(restart)
	if DevLaunch.args.has("flags"):
		DevLaunch.dev_flags.connect(_apply_dev_flags)
	if SaveSystem.loading:
		return
	Story.reset()
	LPGame.apply_night_flags()
	_set_night_jobs()
	_autosave.call_deferred()
	if skip_opening or DevLaunch.args.has("marker") or DevLaunch.args.has("shots"):
		_skip_to_awake()
	else:
		_start_opening.call_deferred()


func _set_night_jobs() -> void:
	var n := LPGame.night()
	for id: Variant in night_jobs.get(n, night_jobs.get(str(n), PackedStringArray())):
		Story.set_flag(StringName("job:%s" % str(id)), true)


func _apply_dev_flags(flags: PackedStringArray) -> void:
	_skip_to_awake()
	for f: String in flags:
		Story.set_flag(StringName(f), true)
	_sync_from_flags()


func _skip_to_awake() -> void:
	for f: StringName in [&"woke", &"alarm_off", &"has_phone"]:  # woke first, so no stand-up animation starts
		Story.set_flag(f, true)
	player.controls_enabled = true
	player.look_only = false
	player.head.position.y = 1.5
	hud.fade_to(0.0, 0.0)


# --- opening -----------------------------------------------------------------

func _start_opening() -> void:
	if not is_inside_tree():  # the scene was swapped out before the opening began
		return
	player.controls_enabled = false
	var m := get_node(wake_marker) as Node3D
	player.teleport_to(m.global_transform)
	player.head.position.y = 0.12  # the body lies on the bed, eyes just above the pillow
	player.look_only = true
	var phone := get_node_or_null(phone_path) as Node3D
	if phone != null:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		_rest_on_surface(phone)
		player.look_toward(phone.global_position, 0.05)
	hud.fade_to(1.0, 0.0)
	await get_tree().create_timer(2.5).timeout
	if not is_inside_tree():
		return
	hud.fade_to(0.0, 5.0)
	# the alarm interactable on the phone can be used while lying down
	player.interactor.enabled = true


## Drop a small object onto whatever is below it (the duvet's shape is uneven).
func _rest_on_surface(n: Node3D) -> void:
	var from := n.global_position + Vector3.UP * 0.4
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.2, 2)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		n.global_position.y = (hit["position"] as Vector3).y + 0.005


func _wake_up() -> void:
	player.interactor.enabled = false
	player.look_only = false
	var stand := get_node(stand_marker) as Node3D
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(player.head, "position:y", 1.5, 2.6)
	t.tween_property(player, "global_position", stand.global_position, 2.6)
	t.tween_property(player.head, "rotation:x", 0.0, 2.6)
	await t.finished
	Story.set_flag(&"has_phone", true)
	Story.set_flag(&"woke", true)
	player.controls_enabled = true
	var wake_key := &"thought_wake" if LPGame.night() == 1 else StringName("thought_wake_%d" % LPGame.night())
	EventBus.thought_requested.emit(wake_key, 4.0)
	await get_tree().create_timer(5.0).timeout
	hud.show_objective(objective_key)


# --- reactions ---------------------------------------------------------------

func _on_flag(flag: StringName, _v: Variant) -> void:
	match flag:
		&"alarm_off":
			if not Story.has(&"woke"):
				_wake_up()
		&"balcony_open":  # toggled by the door: fires on open and on close
			_slide_balcony(true)


func _on_event(id: StringName, _d: Dictionary) -> void:
	match id:
		&"closet_creep":
			_offset_node(get_node_or_null(closet_panel_path) as Node3D, closet_creep_offset)
		&"peephole":
			_peephole()
		&"eating":
			_dip_camera(0.55, 3.2)
		&"poured":  # the kettle goes back on its base by itself
			player.interactor.drop_carried_home()
		&"dressing":
			hud.fade_to(1.0, 0.5)
			await get_tree().create_timer(1.4).timeout
			hud.fade_to(0.0, 0.8)
		&"leave_door":
			_ending_sequence()


## Local position of a node moved by a world-space offset from where it started.
func _offset_target(n: Node3D, world_offset: Vector3) -> Vector3:
	var parent := n.get_parent() as Node3D
	var local := world_offset if parent == null else parent.global_basis.inverse() * world_offset
	return (_closed_pos[n] as Vector3) + local


func _offset_node(n: Node3D, world_offset: Vector3) -> void:
	if n != null and _closed_pos.has(n):
		n.position = _offset_target(n, world_offset)


func _slide_balcony(animate: bool) -> void:
	var open := Story.has(&"balcony_open")
	var offset := balcony_open_offset if open else Vector3.ZERO
	var block := get_node_or_null(balcony_block_path) as CollisionShape3D
	if block != null:
		block.set_deferred(&"disabled", open)
	var rain := get_node_or_null(rain_path) as AudioStreamPlayer3D
	var t: Tween = create_tween().set_parallel(true) if animate else null
	for path: NodePath in balcony_panels:
		var n := get_node_or_null(path) as Node3D
		if n == null or not _closed_pos.has(n):
			continue
		if t != null:
			t.tween_property(n, "position", _offset_target(n, offset), 0.7).set_trans(Tween.TRANS_SINE)
		else:
			n.position = _offset_target(n, offset)
	if rain != null:
		var db := rain_db_open if open else rain_db_closed
		if t != null:
			t.tween_property(rain, "volume_db", db, 0.7)
		else:
			rain.volume_db = db


func _sync_from_flags() -> void:
	_slide_balcony(false)
	_offset_node(get_node_or_null(closet_panel_path) as Node3D, closet_creep_offset if Story.has(&"beat:closet") else Vector3.ZERO)
	if Story.has(&"woke"):
		player.head.position.y = 1.5
		player.controls_enabled = true
		hud.fade_to(0.0, 0.0)


func _dip_camera(down: float, seconds: float) -> void:
	player.controls_enabled = false
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(player.head, "position:y", 1.5 - down, 0.8)
	t.tween_interval(seconds)
	t.tween_property(player.head, "position:y", 1.5, 0.8)
	await t.finished
	player.controls_enabled = true


func _peephole() -> void:
	player.controls_enabled = false
	var layer := CanvasLayer.new()
	layer.layer = 9
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/levels/apartment/peephole.gdshader")
	rect.material = mat
	rect.modulate.a = 0.0
	layer.add_child(rect)
	add_child(layer)
	var t := create_tween()
	t.tween_property(rect, "modulate:a", 1.0, 0.4)
	await t.finished
	await get_tree().create_timer(2.8).timeout
	EventBus.thought_requested.emit(&"thought_nobody", 3.0)
	var t2 := create_tween()
	t2.tween_property(rect, "modulate:a", 0.0, 0.6)
	await t2.finished
	layer.queue_free()
	player.controls_enabled = true


# --- ending ------------------------------------------------------------------

func _ending_sequence() -> void:
	if _ending:
		return
	_ending = true
	Story.set_flag(&"left", true)
	player.controls_enabled = false
	EventBus.event.emit(&"cat_watch_end", {})
	await get_tree().create_timer(1.2).timeout
	var target := get_node_or_null(door_look_target) as Node3D
	if target != null:
		await player.look_toward(target.global_position, 2.2).finished
	await get_tree().create_timer(2.8).timeout
	hud.fade_to(1.0, 0.25)
	await get_tree().create_timer(1.5).timeout
	if next_scene != "":
		get_tree().change_scene_to_file(next_scene)
	else:
		menus.show_end_screen(3.0)


func restart() -> void:
	Story.reset()
	get_tree().paused = false
	get_tree().reload_current_scene()


## Each night is saved as it starts at home, so Continue picks up at the start of the night.
func _autosave() -> void:
	await get_tree().create_timer(0.5).timeout
	if is_inside_tree() and not DevLaunch.args.has("shots") and DisplayServer.get_name() != "headless":  # tests never touch the player's save
		SaveSystem.save_game()
