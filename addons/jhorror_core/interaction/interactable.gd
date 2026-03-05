class_name JHInteractable
extends Node
## Makes its parent CollisionObject3D usable: look at it, press (TAP), hold (HOLD), hold and
## move the mouse (SCRUB), hold and let go inside a target zone (TIMING) or press repeatedly (MASH). Everything is configured in the Inspector, so a simple
## "go there, hold E" chore needs no code: set prompt_key, mode HOLD and set_flags.
##
## Availability rules: require_flags must all be set, forbid_flags must all be unset,
## and if require_item is set the player must be carrying an item with that tag.
## To make something usable once, put its own set flag into forbid_flags.

signal used(actor: Node)
signal hold_progress(p: float)
signal hold_cancelled
## Every MASH press and SCRUB stroke.
signal pulsed
## TIMING: held too long (overfilled) or let go too early.
signal failed

enum Mode { TAP, HOLD, SCRUB, TIMING, MASH }
## How the tool works the spot while the action runs (see work_motion).
enum WorkMotion { NONE, WIPE, SWEEP }

@export var prompt_key: StringName = &""
@export var mode: Mode = Mode.TAP
@export_range(0.2, 6.0, 0.1) var hold_time: float = 1.5

@export_group("Mini-game")
## TIMING: let go while progress is between zone_start and zone_end. Past 1.0 it fails.
@export_range(0.0, 1.0, 0.01) var zone_start: float = 0.7
@export_range(0.0, 1.0, 0.01) var zone_end: float = 0.9
## MASH: presses needed, and how fast progress drains between presses (per second).
@export_range(2, 30) var mash_presses: int = 6
@export_range(0.0, 2.0, 0.01) var mash_decay: float = 0.12
## Played on every MASH press and on SCRUB strokes.
@export var pulse_sound: AudioStream
## Shown when a TIMING attempt fails (too much / too little).
@export var fail_thought_key: StringName = &""
@export var fail_sound: AudioStream
## Sent through EventBus.event on every MASH press / SCRUB stroke (e.g. "hud_splash").
@export var pulse_event: StringName = &""
## SCRUB/HOLD: stopping halfway keeps the work done so far (a half-swept patch stays half swept).
@export var keep_progress: bool = false

## Work kept from an earlier, unfinished try (see keep_progress).
var kept_progress: float = 0.0

@export_group("Action visuals")
## A small scene shown in the player's hand while the action runs (a sponge, a toothbrush).
## It wiggles with scrubbing. Its origin is where the hand holds it.
@export var hand_tool: PackedScene
@export var hand_tool_offset: Vector3 = Vector3(-0.1, -0.16, -0.36)
@export var hand_tool_rotation_deg: Vector3 = Vector3.ZERO
## The tool goes onto the spot and works it, following the mouse, so the player does the job with
## their own hand: WIPE rubs round on a wall or window, SWEEP strokes along the floor with the handle
## up to the hand. The tool is hand_tool if set, otherwise the carried item (a broom). NONE: the
## tool only shakes in the hand.
@export var work_motion: WorkMotion = WorkMotion.NONE
## How far the tool can move from the middle of the spot (metres): across, and up/down (WIPE) or
## forward/back (SWEEP).
@export var work_area: Vector2 = Vector2(0.22, 0.18)
## In the tool's own space: the direction pointing away from the surface (along a broom's handle,
## out of the back of a sponge) and the point that touches the surface.
@export var work_tool_axis: Vector3 = Vector3.UP
@export var work_tool_tip: Vector3 = Vector3.ZERO
## Bring the carried item to the middle of the view while the action runs (scrubbing a plate).
@export var focus_carried: bool = false
## Where (in front of the eyes) and how turned the carried item is held while focused.
@export var focus_position: Vector3 = Vector3(0.0, -0.17, -0.36)
@export var focus_rotation_deg: Vector3 = Vector3.ZERO
## Tilt the carried item by this many degrees while the action runs (pouring); its water
## streams (JHWaterStream children) run while it is tilted.
@export var pour_tilt_deg: float = 0.0

@export_group("Availability")
@export var require_flags: PackedStringArray = []
@export var forbid_flags: PackedStringArray = []
## Tag of the item the player must be carrying (see JHCarryable.item_tag). Empty = none.
@export var require_item: StringName = &""
## If false, the prompt still shows when unavailable and pressing shows unavailable_thought_key.
@export var hide_when_unavailable: bool = true
@export var unavailable_thought_key: StringName = &""

@export_group("Result")
@export var set_flags: PackedStringArray = []
@export var clear_flags: PackedStringArray = []
## Toggle this flag on/off on every use (e.g. a light switch or a tap).
@export var toggle_flag: StringName = &""
@export var add_counter: StringName = &""
@export var emit_event: StringName = &""
@export var thought_key: StringName = &""
@export_range(0.5, 10.0, 0.1) var thought_seconds: float = 3.5
## Hide and keep the carried item after use (e.g. the food tin goes into the bowl).
@export var consume_item: bool = false
## Japanese text on this object: show its English translation when used.
@export var translation_key: StringName = &""

@export_group("Sound")
@export var use_sound: AudioStream
@export var hold_loop_sound: AudioStream
@export_range(-30.0, 12.0, 0.5) var volume_db: float = 0.0

var _player: AudioStreamPlayer3D
var _loop_player: AudioStreamPlayer3D
var _pulse_player: AudioStreamPlayer3D


func _ready() -> void:
	var body := get_parent()
	if body is CollisionObject3D:
		var list: Array = body.get_meta(&"jh_targets", [])
		list.append(self)
		body.set_meta(&"jh_targets", list)
	else:
		push_warning("JHInteractable '%s' should be a child of a CollisionObject3D" % get_path())
	if use_sound != null or hold_loop_sound != null:
		_player = AudioStreamPlayer3D.new()
		_player.bus = &"SFX"
		_player.volume_db = volume_db
		_player.unit_size = 3.0
		add_child(_player)
	if pulse_sound != null or fail_sound != null:
		_pulse_player = AudioStreamPlayer3D.new()
		_pulse_player.bus = &"SFX"
		_pulse_player.volume_db = volume_db
		_pulse_player.unit_size = 3.0
		_pulse_player.max_polyphony = 3
		add_child(_pulse_player)
	if hold_loop_sound != null:
		_loop_player = AudioStreamPlayer3D.new()
		_loop_player.bus = &"SFX"
		_loop_player.stream = hold_loop_sound
		_loop_player.volume_db = volume_db
		_loop_player.unit_size = 3.0
		add_child(_loop_player)


func world_position() -> Vector3:
	var p := get_parent()
	return (p as Node3D).global_position if p is Node3D else Vector3.ZERO


## Are the flag rules met (ignores items)?
func flags_ok() -> bool:
	return Story.has_all(require_flags) and Story.has_none(forbid_flags)


func item_ok(carried_tag: StringName) -> bool:
	return require_item == &"" or require_item == carried_tag


func is_available(carried_tag: StringName) -> bool:
	return flags_ok() and item_ok(carried_tag)


## Should the crosshair show this at all?
func is_targetable(carried_tag: StringName) -> bool:
	if not flags_ok():
		return not hide_when_unavailable and Story.has_none(forbid_flags)
	if require_item != &"" and require_item != carried_tag:
		return not hide_when_unavailable
	return true


func prompt_text() -> String:
	return tr(prompt_key) if prompt_key != &"" else ""


func start_hold_feedback() -> void:
	if _loop_player != null and not _loop_player.playing:
		_loop_player.play()


func stop_hold_feedback() -> void:
	if _loop_player != null:
		_loop_player.stop()


func cancel_hold() -> void:
	stop_hold_feedback()
	hold_cancelled.emit()


func pulse() -> void:
	pulsed.emit()
	if pulse_event != &"":
		EventBus.event.emit(pulse_event, {"source": self})
	if pulse_sound != null and _pulse_player != null:
		_pulse_player.stream = pulse_sound
		_pulse_player.pitch_scale = randf_range(0.9, 1.1)
		_pulse_player.play()


## A TIMING attempt went wrong: stop, say so, let the player try again.
func fail() -> void:
	stop_hold_feedback()
	if fail_sound != null and _pulse_player != null:
		_pulse_player.stream = fail_sound
		_pulse_player.pitch_scale = 1.0
		_pulse_player.play()
	if fail_thought_key != &"":
		EventBus.thought_requested.emit(fail_thought_key, 3.0)
	hold_cancelled.emit()
	failed.emit()


## Run the result. Called by the player's interactor (or by tests).
func perform(actor: Node) -> void:
	stop_hold_feedback()
	for f: String in set_flags:
		Story.set_flag(StringName(f), true)
	for f: String in clear_flags:
		Story.clear_flag(StringName(f))
	if toggle_flag != &"":
		if Story.has(toggle_flag):
			Story.clear_flag(toggle_flag)
		else:
			Story.set_flag(toggle_flag, true)
	if add_counter != &"":
		Story.add_count(add_counter)
	if use_sound != null and _player != null:
		_player.stream = use_sound
		_player.play()
	if thought_key != &"":
		EventBus.thought_requested.emit(thought_key, thought_seconds)
	if translation_key != &"":
		EventBus.translation_requested.emit(translation_key)
	used.emit(actor)
	EventBus.interacted.emit(self, actor)
	if emit_event != &"":
		EventBus.event.emit(emit_event, {"source": self})
