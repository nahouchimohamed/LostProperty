class_name JHSwitchLight
extends Node3D
## A light that can be switched on and off (call set_on, e.g. from a JHFlagReactor).
## Turning on can flicker like a fluorescent tube. Optional hum while on.
## Children Light3D nodes are controlled; emissive_meshes get their emission toggled.

@export var lights: Array[NodePath] = []
@export var emissive_meshes: Array[NodePath] = []
@export var flicker_on_start: bool = true
@export var start_on: bool = false
@export var hum_sound: AudioStream
@export_range(-40.0, 6.0, 0.5) var hum_db: float = -22.0
@export var start_sound: AudioStream
## Small random flicker while on (0 = steady).
@export_range(0.0, 1.0, 0.01) var unsteady: float = 0.0

var is_on: bool = false
var _energy: Dictionary = {}
var _hum: AudioStreamPlayer3D
var _start: AudioStreamPlayer3D
var _tween: Tween
var _wobble_t: float = 0.0


func _ready() -> void:
	for p: NodePath in lights:
		var l := get_node_or_null(p) as Light3D
		if l != null:
			_energy[p] = l.light_energy
	if hum_sound != null:
		_hum = AudioStreamPlayer3D.new()
		_hum.stream = hum_sound
		_hum.bus = &"Ambience"
		_hum.volume_db = hum_db
		_hum.unit_size = 2.0
		_hum.finished.connect(func() -> void:
			if is_on:
				_hum.play())
		add_child(_hum)
	if start_sound != null:
		_start = AudioStreamPlayer3D.new()
		_start.stream = start_sound
		_start.bus = &"SFX"
		add_child(_start)
	_set_level(1.0 if start_on else 0.0)
	is_on = start_on


func set_on(on: bool) -> void:
	set_on_animated(on, true)


func set_on_animated(on: bool, animate: bool) -> void:
	if on == is_on:
		_set_level(1.0 if on else 0.0)
		return
	is_on = on
	if _tween != null:
		_tween.kill()
	if not on:
		_set_level(0.0)
		if _hum != null:
			_hum.stop()
		return
	if _start != null and animate:
		_start.play()
	if _hum != null:
		_hum.play()
	if flicker_on_start and animate and is_inside_tree():
		_tween = create_tween()
		for step: Array in [[0.7, 0.05], [0.0, 0.12], [0.9, 0.04], [0.1, 0.25], [0.6, 0.06], [0.0, 0.1], [1.0, 0.0]]:
			_tween.tween_callback(_set_level.bind(float(step[0])))
			_tween.tween_interval(float(step[1]))
	else:
		_set_level(1.0)


## A short scary flicker while on (for scares). Safe to call from a JHFlagReactor (call_method).
func flicker(_on: bool = true) -> void:
	if not is_on or not is_inside_tree():
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	for step: Array in [[0.0, 0.08], [0.8, 0.05], [0.0, 0.3], [0.4, 0.06], [0.0, 0.5], [1.0, 0.0]]:
		_tween.tween_callback(_set_level.bind(float(step[0])))
		_tween.tween_interval(float(step[1]))


func _process(delta: float) -> void:
	if unsteady <= 0.0 or not is_on or (_tween != null and _tween.is_running()):
		return
	_wobble_t -= delta
	if _wobble_t <= 0.0:
		_wobble_t = randf_range(0.05, 4.0 / unsteady)
		_set_level(randf_range(0.82, 1.0) if randf() < 0.3 else 1.0)


func _set_level(level: float) -> void:
	for p: NodePath in _energy:
		var l := get_node_or_null(p) as Light3D
		if l != null:
			l.light_energy = float(_energy[p]) * level
			l.visible = level > 0.001
	for p: NodePath in emissive_meshes:
		var m := get_node_or_null(p) as GeometryInstance3D
		if m != null:
			var mat := (m as MeshInstance3D).material_override as StandardMaterial3D if m is MeshInstance3D else null
			if mat != null:
				mat.emission_energy_multiplier = 2.5 * level
