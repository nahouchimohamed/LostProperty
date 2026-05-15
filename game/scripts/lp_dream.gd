class_name LPDream
extends Resource
## One lost thing and the dream it brings: what lies in the Lost Property crate (its model, name and the
## tag tied to it) and the level played after the shift if Haru takes it home. Text is keys in strings.csv.

@export var id: StringName = &""
## Shown when Haru looks at it in the crate ("A camcorder, old and heavy").
@export var name_key: StringName = &""
## The handwritten lost-property tag (where and when it was found).
@export var tag_key: StringName = &""
## What Haru thinks taking it home.
@export var take_key: StringName = &""
## The card before the dream (Haru falls asleep holding it) and after (waking up).
@export var intro_key: StringName = &""
@export var outro_key: StringName = &""
@export var model: PackedScene
## Size of the model's longest side in the crate (metres).
@export var model_size: float = 0.2
@export var model_yaw_deg: float = 0.0
@export_file("*.tscn") var scene: String = ""
## It can turn up in the crate from this night on.
@export var first_night: int = 1
