class_name JHChoice
extends Resource
## A moment where the player picks what to say, e.g. answering a customer. Shown when the story
## beat that carries it has finished its lines. The options sit in the middle of the screen: click one,
## or press 1-4. Each option sets its flags, plays its lines (the player's words and the reply), and may
## lead to a follow-up question (JHChoiceOption.next).
##
## As a conversation (the default) it plays like a short cutscene: the player stops, turns to the
## speaker, black bars close in, the mouse pointer shows while choosing, and nothing goes on until
## the player answers. When the last line has played, end_flags are set and control comes back.

@export var id: StringName = &""
@export var options: Array[JHChoiceOption] = []
## Picked by itself if the player does not choose in time (0 = wait for ever, the speaker waits too).
@export_range(0.0, 60.0, 0.5) var timeout_seconds: float = 0.0
@export var default_option: int = 0
## Play as a mini cutscene (player held still, facing the speaker, bars, pointer).
@export var conversation: bool = true
## Group of the person being talked to; the player turns to the first node in it.
@export var focus_group: StringName = &""
## Set when the whole conversation (this choice and any follow-ups) has finished.
@export var end_flags: PackedStringArray = []
