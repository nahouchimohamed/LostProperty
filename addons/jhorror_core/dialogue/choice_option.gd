class_name JHChoiceOption
extends Resource
## One answer in a JHChoice.

@export var text_key: StringName = &""
@export var set_flags: PackedStringArray = []
## Spoken when picked (JHDialogueLine), e.g. the player's own words.
@export var lines: Array[Resource] = []
