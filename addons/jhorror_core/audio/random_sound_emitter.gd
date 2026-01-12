class_name JHRandomSoundEmitter
extends AudioStreamPlayer3D
## Plays one of several sounds at random intervals with slight pitch/volume variation
## (distant train, pipes knocking). Only runs while require_flags are set.

@export var streams: Array[AudioStream] = []
@export var interval_min: float = 30.0
@export var interval_max: float = 90.0
@export var first_delay: float = 10.0
@export_range(0.0, 0.5, 0.01) var pitch_variation: float = 0.06
@export_range(0.0, 12.0, 0.5) var volume_variation_db: float = 3.0
@export var require_flags: PackedStringArray = []

var _base_db: float
var _timer: float


func _ready() -> void:
	_base_db = volume_db
	_timer = first_delay


func _process(delta: float) -> void:
	if streams.is_empty() or playing:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = randf_range(interval_min, interval_max)
	if not Story.has_all(require_flags):
		return
	play_random()


func play_random() -> void:
	stream = streams.pick_random()
	pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	volume_db = _base_db + randf_range(-volume_variation_db, 0.0)
	play()
