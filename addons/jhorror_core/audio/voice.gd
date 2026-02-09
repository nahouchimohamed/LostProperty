class_name JHVoice
extends Resource
## How one character sounds while their subtitles are on screen: short human murmur recordings
## (no words, no text-to-speech) strung together for as long as the line lasts. Used by JHTalkSounds.

## The speaker this voice belongs to (the line's speaker_key, e.g. "speaker_sasaki").
@export var speaker_key: StringName = &""
## Short recorded mumbles, syllables or "hm"s. Played in a random order, never the same twice running.
@export var clips: Array[AudioStream] = []
@export_range(0.5, 2.0, 0.01) var pitch_min: float = 0.95
@export_range(0.5, 2.0, 0.01) var pitch_max: float = 1.05
@export_range(-40.0, 12.0, 0.5) var volume_db: float = -6.0
## Silence between clips, seconds.
@export_range(0.0, 1.0, 0.01) var gap: float = 0.08
## Talk for this share of the line's time on screen (people stop before their subtitle goes).
@export_range(0.1, 1.0, 0.05) var talk_share: float = 0.75
## Sound as if through a phone (thin and quiet): set for callers.
@export var phone: bool = false
