class_name JHStoryBeat
extends Resource
## A story moment that fires once when its conditions are met. Fired beats set "beat:<id>".
##
## Conditions: all require_flags set, no forbid_flags set, and (if trigger_event is not empty)
## that EventBus event happens while the flags are right. min_gap_seconds keeps it apart from the
## beats listed in gap_after (e.g. the phone message and the intercom must not be close together).

@export var id: StringName = &""
@export var require_flags: PackedStringArray = []
@export var forbid_flags: PackedStringArray = []
## Empty = fire as soon as the flags are right. Otherwise wait for this EventBus event id.
@export var trigger_event: StringName = &""
@export_range(0.0, 120.0, 0.5) var delay_seconds: float = 0.0
@export var gap_after: PackedStringArray = []
@export_range(0.0, 600.0, 1.0) var min_gap_seconds: float = 0.0
## If the gap is not yet satisfied: true = wait and fire later, false = skip this trigger.
@export var wait_for_gap: bool = true

@export_group("Results")
@export var lines: Array[Resource] = []  # JHDialogueLine
@export var set_flags: PackedStringArray = []
## EventBus events emitted when the beat fires (scene nodes react to them).
@export var emit_events: PackedStringArray = []
## Offered to the player after the lines (JHChoice).
@export var choice: Resource
