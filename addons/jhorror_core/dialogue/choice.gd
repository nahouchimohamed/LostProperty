class_name JHChoice
extends Resource
## A moment where the player picks what to say, e.g. answering a customer. Shown when the story
## beat that carries it has finished its lines; keys 1-4 choose. Each option sets its flags (and plays
## its own lines, usually the player's words), so later beats can react to what was said.

@export var id: StringName = &""
@export var options: Array[JHChoiceOption] = []
## Picked by itself if the player does not choose in time (0 = wait for ever).
@export_range(0.0, 60.0, 0.5) var timeout_seconds: float = 14.0
@export var default_option: int = 0
