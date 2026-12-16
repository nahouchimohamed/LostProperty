class_name LPDreamLevel
extends Node3D
## The common frame of every dream: it fades in at the start marker, keeps the last checkpoint (zones named
## "cp_<marker name>" set it), and when the dreamer is caught it plays the jump scare and starts them again
## from that checkpoint (the hunters go back to where they began). end_dream() fades out and goes on to the
## next night (LPGame.finish_dream). Each dream's own script extends this.

signal checkpoint_reached(marker: Node3D)

const LORE_STYLES := "res://game/data/lore/note_styles.tres"
## A paper whose Japanese is at least this long (or has a line break) is read in the reader, not at a glance.
const READABLE_CHARS := 15
## The layer of use boxes (tools/build_apartment.gd L_USE).
const USE_LAYER := 4

@export var player_path: NodePath
@export var hud_path: NodePath
@export var menus_path: NodePath
@export var start_marker: NodePath
## Where checkpoints live: zone "cp_<name>" sets the Marker3D called <name> under this node.
@export var checkpoints_root: NodePath
## Things that hunt (JHNoiseHunter): their `caught` starts the dreamer again.
@export var hunters: Array[NodePath] = []
## The dream's objective at the start (a key in strings.csv) and the line shown on waking after a catch.
@export var first_objective: StringName = &""
@export var retry_thought: StringName = &"thought_dream_retry"
@export var catch_sounds: Array[AudioStream] = []
## Allow running in this dream (JHPlayer.sprint_speed).
@export var sprint_speed: float = 2.9
## How the hunters kill (core JHKillSequence); dreams set it in _ready. Null = the plain jump scare.
var kill_style: JHKillStyle

var player: JHPlayer
var hud: JHHud
var menus: JHMenus
var checkpoint: Node3D
var _busy: bool = false
var _ended: bool = false


func _ready() -> void:
	player = get_node(player_path) as JHPlayer
	hud = get_node(hud_path) as JHHud
	menus = get_node_or_null(menus_path) as JHMenus
	player.sprint_speed = sprint_speed
	checkpoint = get_node_or_null(start_marker) as Node3D
	# every dream's notes and tapes: their paper, hand, backs and players (tools/build_lore_styles.gd)
	for c: Node in get_children():
		var lore_node := c as JHLoreReader
		if lore_node != null and lore_node.style_set == null and ResourceLoader.exists(LORE_STYLES):
			lore_node.set_style_set(load(LORE_STYLES) as JHLoreStyleSet)
	EventBus.event.connect(_on_event_base)
	# papers with real writing on them (a notice, a card) open in the reader with E, like the lore notes
	JHPaperTidy.make_readable.call_deferred(self, "Note_", READABLE_CHARS, &"prompt_read", USE_LAYER)
	for p: NodePath in hunters:
		var h := get_node_or_null(p) as JHNoiseHunter
		if h != null:
			h.caught.connect(_caught.bind(h))
	if menus != null:
		menus.restart_requested.connect(_restart_from_checkpoint)
	if DevLaunch.args.has("marker") or DevLaunch.args.has("shots"):
		hud.fade_to(0.0, 0.0)
		dream_ready()
		return
	_intro.call_deferred()


## Called once the dream starts (after the fade in). Dreams override this to start their own business.
func dream_ready() -> void:
	pass


func _intro() -> void:
	player.controls_enabled = false
	if checkpoint != null:
		player.teleport_to(checkpoint.global_transform)
	hud.fade_to(1.0, 0.0)
	await get_tree().create_timer(0.8).timeout
	hud.fade_to(0.0, 3.0)
	await get_tree().create_timer(2.0).timeout
	player.controls_enabled = true
	if first_objective != &"":
		hud.show_objective(first_objective)
	dream_ready()


func _on_event_base(id: StringName, _d: Dictionary) -> void:
	var s := String(id)
	if s.begins_with("zone_enter:cp_"):
		var root := get_node_or_null(checkpoints_root)
		var m := root.get_node_or_null(s.trim_prefix("zone_enter:cp_")) as Node3D if root != null else null
		if m != null and m != checkpoint:
			checkpoint = m
			checkpoint_reached.emit(m)


func _caught(h: JHNoiseHunter) -> void:
	h.active = false
	# a hunter may carry its own kill (meta "kill_style": the hospital's nurse), else the level's
	var style := h.get_meta(&"kill_style", kill_style) as JHKillStyle if h.has_meta(&"kill_style") else kill_style
	if style != null:
		catch_by(h, style)
	else:
		catch_at(h.global_position + Vector3(0, h.eye_height, 0))


## The dreamer is caught by `monster`: its kill (core JHKillSequence playing `style`: the view is pulled to
## it and it does what it does), black, then back to the checkpoint. `from` = where it came from when it is
## not standing there yet (a door).
func catch_by(monster: Node3D, style: JHKillStyle, from: Variant = null) -> void:
	if _busy or _ended:
		return
	if monster == null or style == null:
		catch_at(player.global_position + player.global_basis.z * -1.0 + Vector3(0, 1.5, 0))
		return
	_busy = true
	player.controls_enabled = false
	player.set_meta(&"hidden", false)
	var k := JHKillSequence.start(self, player, monster, style, [hud], on_kill_cue, from)
	await k.finished
	hud.fade_to(1.0, 0.0)
	k.release()
	await get_tree().create_timer(1.0).timeout
	_back_after_catch()


## Dreams override: a {"do": "cue"} step in one of their kills (a lantern, a door).
func on_kill_cue(_cue: StringName) -> void:
	pass


## The dreamer is caught by whatever is at `face` (the view snaps to it): jump scare, then back to the
## checkpoint. Used when there is no monster to play a kill with.
func catch_at(face: Vector3) -> void:
	if _busy or _ended:
		return
	_busy = true
	player.controls_enabled = false
	player.set_meta(&"hidden", false)
	player.look_toward(face, 0.12)
	JHJumpscare.hit(self, catch_sounds, 6.0)
	await get_tree().create_timer(0.7).timeout
	hud.fade_to(1.0, 0.25)
	await get_tree().create_timer(1.4).timeout
	_back_after_catch()


func _back_after_catch() -> void:
	_reset_after_catch()
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 1.6)
	await get_tree().create_timer(1.0).timeout
	player.controls_enabled = true
	if retry_thought != &"":
		hud.show_thought(retry_thought, 3.0)
	_busy = false


## Put the dreamer back at the checkpoint and calm the hunters (dreams add their own resets).
func _reset_after_catch() -> void:
	on_retry()
	if checkpoint != null:
		player.teleport_to(checkpoint.global_transform)
	for p: NodePath in hunters:
		var h := get_node_or_null(p) as JHNoiseHunter
		if h != null:
			h.reset_to_start()
			h.active = h.visible  # one not woken yet stays asleep


## Dreams override: restore what a retry should restore (a battery, a light).
func on_retry() -> void:
	pass


func _restart_from_checkpoint() -> void:
	_reset_after_catch()


## The dream is over: the outro card, then the day card and the next night.
func end_dream(outro_key: StringName = &"") -> void:
	if _ended:
		return
	_ended = true
	player.controls_enabled = false
	for p: NodePath in hunters:
		var h := get_node_or_null(p) as JHNoiseHunter
		if h != null:
			h.active = false
	hud.fade_to(1.0, 2.5)
	await get_tree().create_timer(2.8).timeout
	if outro_key != &"":
		hud.show_card(tr(outro_key), 4.5, 40)
		await get_tree().create_timer(5.0).timeout
	if is_inside_tree():
		LPGame.finish_dream(get_tree())
