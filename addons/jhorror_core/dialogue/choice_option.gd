class_name JHChoiceOption
extends Resource
## One answer in a JHChoice.

@export var text_key: StringName = &""
@export var set_flags: PackedStringArray = []
## Spoken when picked (JHDialogueLine): usually the player's words, then the other person's reply.
@export var lines: Array[Resource] = []
## Asked after this option's lines (JHChoice), to keep the conversation going. Empty = it ends here.
@export var next: Resource
