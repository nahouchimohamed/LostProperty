class_name JHScare
extends Resource
## A scare: setup is the level's job; this describes the moment itself.
## The director only fires it when require_flags are met, it has not fired before,
## and enough quiet time has passed since the last scare.

@export var id: StringName = &""
@export var require_flags: PackedStringArray = []
## EventBus event that triggers it (e.g. "zone_enter:hall"). Empty = as soon as flags are right.
@export var trigger_event: StringName = &""
@export var sound: AudioStream
@export_range(-30.0, 12.0, 0.5) var volume_db: float = 0.0
## Name of a Node3D in the level where the sound plays. Empty = at the player.
@export var at_marker: StringName = &""
## EventBus event emitted so scene nodes can do the visible part (show a figure, slam a door).
@export var emit_event: StringName = &""
@export var lines: Array[Resource] = []
