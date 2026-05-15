class_name JHFlickerLight
extends Light3D
## A failing light: mostly steady, now and then it stutters (a few quick drops) or dies for a moment.
## `buzz` (optional) plays from it while lit.

@export var base_energy: float = 1.0
## Seconds between stutters (random in this range).
@export var gap_min: float = 2.0
@export var gap_max: float = 7.0
## Chance a stutter ends in a short blackout.
@export_range(0.0, 1.0) var blackout_chance: float = 0.25
@export var buzz: AudioStream

var _t: float = 0.0
var _flicks: int = 0
var _p: AudioStreamPlayer3D


func _ready() -> void:
	light_energy = base_energy
	_t = randf_range(gap_min, gap_max)
	if buzz != null:
		_p = AudioStreamPlayer3D.new()
		_p.stream = buzz
		_p.volume_db = -14.0
		_p.unit_size = 3.0
		_p.bus = &"SFX"
		_p.autoplay = true
		add_child(_p)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	if _flicks > 0:
		_flicks -= 1
		var off := _flicks % 2 == 1
		light_energy = base_energy * (0.05 if off else randf_range(0.6, 1.0))
		_t = randf_range(0.03, 0.09)
		if _flicks == 0:
			if randf() < blackout_chance:
				light_energy = 0.0
				_t = randf_range(0.6, 1.8)
				_flicks = -1
			else:
				light_energy = base_energy
				_t = randf_range(gap_min, gap_max)
		return
	if _flicks < 0:  # back from a blackout
		_flicks = 0
		light_energy = base_energy
		_t = randf_range(gap_min, gap_max)
		return
	_flicks = 2 * randi_range(2, 4)
	_t = 0.0
	if _p != null:
		_p.stream_paused = false
