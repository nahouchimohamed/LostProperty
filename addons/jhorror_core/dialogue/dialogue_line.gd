class_name JHDialogueLine
extends Resource
## One line of dialogue, an inner thought or a phone message. Text comes from the translation
## file by key. No text-to-speech: if a human recording exists at voice_file it is played,
## otherwise the line runs on subtitles only.

enum Style { THOUGHT, SPEECH, PHONE }

@export var style: Style = Style.THOUGHT
## Translation key for the speaker's name. Empty for inner thoughts.
@export var speaker_key: StringName = &""
@export var text_key: StringName = &""
## Show the Japanese line with the English translation under it (spoken Japanese, phone text).
@export var show_japanese: bool = false
@export_range(0.5, 15.0, 0.1) var duration: float = 3.5
@export_range(0.0, 15.0, 0.1) var delay_before: float = 0.0
## A sound played when the line starts (e.g. phone vibration).
@export var sound: AudioStream
## Drop-in path for a future human voice recording, e.g. a file in your game's voice folder
@export_file("*.ogg", "*.wav", "*.mp3") var voice_file: String = ""
