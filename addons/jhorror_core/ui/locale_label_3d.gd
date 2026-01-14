
class_name JHLocaleLabel3D
extends Label3D
## A 3D text that always shows one string in a fixed language, whatever the game language is:
## a note written by a character in their own language. Pair it with a "Read" interactable
## that shows the translation.

## Key in the strings CSV.
@export var key: StringName = &"":
	set(v):
		key = v
		_refresh()
## Language the note is written in.
@export var locale: String = "ja":
	set(v):
		locale = v
		_refresh()


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_refresh()


func _refresh() -> void:
	if not is_inside_tree() or key == &"":
		return
	text = JHLoc.in_locale(key, locale)
