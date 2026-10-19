class_name LPMazeRoom
extends Node3D
## Night 5: one of the five rooms off the maze under the shop, each a small piece of one dream (the
## hospital ward, the car-park booth, the old house, the classroom, the shrine). It waits for its owner's
## belonging: the "Spot" child marks where it goes. The build script puts a JHInteractable there that emits
## "place:<id>"; this script then sets the dream's model down on the spot (fitted like the lost crate fits
## it), plays a short sting and the owner's thanks, and its light, which stutters while it waits, steadies.
## The goal itself (how many are back, the ending) is in night_events.gd.

@export var dream: LPDream
## How the light behaves while the room waits: flicker (fluorescent), sodium, lantern, moon, candle.
@export_enum("flicker", "sodium", "lantern", "moon", "candle") var light_mode: String = "flicker"
## The owner's thanks when the belonging is back (a JHDialogueLine).
@export var thanks_line: Resource
@export var place_sound: AudioStream
@export var sting: AudioStream
## A belonging is shown this much bigger than in the lost crate, so it reads from the doorway.
@export var size_mul: float = 1.25

var _lights: Array[Light3D] = []
var _base: Array[float] = []
var _placed: bool = false
var _model: Node3D
var _glint: OmniLight3D
var _t: float = 0.0
var _dip: float = 1.0


func _ready() -> void:
	for l: Node in find_children("*", "Light3D", true, false):
		if l.is_in_group(&"maze_room_light"):
			_lights.append(l as Light3D)
			_base.append((l as Light3D).light_energy)
	for a: Node in find_children("*", "AudioStreamPlayer3D", true, false):
		var p := a as AudioStreamPlayer3D
		if p.is_in_group(&"maze_room_ambience"):
			p.finished.connect(p.play)
	EventBus.event.connect(_on_event)
	EventBus.state_loaded.connect(_sync)
	_glint = get_node_or_null(^"Spot/Glint") as OmniLight3D
	_sync.call_deferred()


func id() -> String:
	return String(dream.id) if dream != null else ""


func is_placed() -> bool:
	return _placed


## The ambience plays only on night 5 (the rooms are there on other nights too, behind the closed door).
func _sync() -> void:
	var on := Story.has(&"night_5")
	for a: Node in find_children("*", "AudioStreamPlayer3D", true, false):
		var p := a as AudioStreamPlayer3D
		if p.is_in_group(&"maze_room_ambience") and on and not p.playing:
			p.play()
	if Story.has(StringName("placed_%s" % id())) and not _placed:
		_set_down(false)


func _on_event(ev: StringName, _d: Dictionary) -> void:
	if String(ev) == "place:" + id() and not _placed:
		_set_down(true)


func _set_down(loud: bool) -> void:
	_placed = true
	var spot := get_node_or_null(^"Spot") as Node3D
	if dream != null and dream.model != null and spot != null:
		_model = dream.model.instantiate() as Node3D
		_model.name = "Belonging"
		spot.add_child(_model)
		_model.rotation_degrees.y = dream.model_yaw_deg
		var b := _bounds(_model)
		var longest := maxf(b.size.x, maxf(b.size.y, b.size.z))
		_model.scale = Vector3.ONE * (dream.model_size * size_mul / maxf(longest, 0.0001))
		b = _bounds(_model)
		_model.global_position += spot.global_position - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	if _glint != null:
		_glint.visible = false
	for i in _lights.size():
		_lights[i].light_energy = _base[i] * 1.15
	if not loud:
		return
	_play(place_sound, -4.0)
	await get_tree().create_timer(0.5).timeout
	_play(sting, -8.0)
	await get_tree().create_timer(1.2).timeout
	if thanks_line != null and is_inside_tree():
		EventBus.line_requested.emit(thanks_line)


func _process(delta: float) -> void:
	_t += delta
	if _glint != null and _glint.visible:
		_glint.light_energy = 0.25 + 0.2 * (0.5 + 0.5 * sin(_t * 2.2))
	if _placed or _lights.is_empty():
		return
	var k := 1.0
	match light_mode:
		"flicker":
			# a tube that will not quite catch: mostly on, short stutters and dead moments
			if randf() < 0.05:
				_dip = randf_range(0.0, 0.5)
			_dip = move_toward(_dip, 1.0, delta * 6.0)
			k = _dip
		"sodium":
			k = 0.85 + 0.15 * sin(_t * 1.3) + (randf_range(-0.25, 0.0) if randf() < 0.03 else 0.0)
		"lantern":
			k = 0.85 + 0.1 * sin(_t * 0.9) + 0.05 * sin(_t * 2.7)
		"moon":
			# cloud passing over the moon
			k = 0.7 + 0.3 * (0.5 + 0.5 * sin(_t * 0.35))
		"candle":
			k = 0.75 + 0.15 * sin(_t * 7.0) + randf_range(-0.12, 0.12)
	for i in _lights.size():
		_lights[i].light_energy = _base[i] * clampf(k, 0.0, 1.2)


func _play(stream: AudioStream, db: float) -> void:
	if stream == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = &"SFX"
	p.volume_db = db
	p.unit_size = 3.0
	var spot := get_node_or_null(^"Spot") as Node3D
	add_child(p)
	p.global_position = spot.global_position if spot != null else global_position
	p.play()
	p.finished.connect(p.queue_free)


func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out
