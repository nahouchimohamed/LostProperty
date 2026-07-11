class_name JHLookReader
extends Node
## Reading at a glance: when the player looks straight at Japanese writing for a moment (a JHLocaleLabel3D,
## a Label3D whose text is Japanese, or anything carrying the meta "read_key"), its translation appears
## as the HUD's translation subtitle (EventBus.translation_requested), as if the character read it out.
## Nothing to press. Off while the game itself is in Japanese. Runs as an autoload on every level.

## How far away writing can be read; big writing (a sign, words across a wall) farther, by its size.
@export var max_distance: float = 3.5
@export var per_metre_of_size: float = 5.0
## How close to the centre of the view it must be (degrees), and for how long (seconds).
@export var cone_deg: float = 9.0
@export var dwell: float = 0.35
## The same writing is not read out again for this long.
@export var repeat_after: float = 15.0
## Longer texts (a letter, a diary page) are read by using them, not at a glance.
@export var max_chars: int = 40
## Physics layers that hide writing behind them (walls, furniture).
@export_flags_3d_physics var block_mask: int = 1 | 4

var _scene: Node
var _items: Array[Dictionary] = []  # {node: Node3D, key: StringName, size: float}
var _ja_to_key: Dictionary = {}
var _best: Node3D
var _held: float = 0.0
var _last: Dictionary = {}  # key -> time read
var _tick: float = 0.0


func _process(delta: float) -> void:
	if TranslationServer.get_locale().begins_with("ja"):
		return
	var tree := get_tree()
	if tree.current_scene != _scene:
		_scene = tree.current_scene
		_items.clear()
		_best = null
		if _scene != null:
			_scan.call_deferred()
		return
	_tick += delta
	if _tick < 0.08:
		if _best != null:
			_held += delta
		return
	var step := _tick
	_tick = 0.0
	var cam := get_viewport().get_camera_3d()
	if cam == null or _items.is_empty():
		_best = null
		return
	var pick := _pick(cam)
	if pick.is_empty():
		_best = null
		_held = 0.0
		return
	var node: Node3D = pick["node"]
	if node != _best:
		_best = node
		_held = 0.0
		return
	_held += step
	var key: StringName = pick["key"]
	var now := Time.get_ticks_msec() / 1000.0
	if _held >= dwell and now - float(_last.get(key, -1e9)) > repeat_after:
		_last[key] = now
		EventBus.translation_requested.emit(key)


func _pick(cam: Camera3D) -> Dictionary:
	var eye := cam.global_position
	var fwd := -cam.global_basis.z
	var cos_lim := cos(deg_to_rad(cone_deg))
	var best: Dictionary = {}
	var best_dot := -1.0
	for it: Dictionary in _items:
		var n: Node3D = it["node"]
		if not is_instance_valid(n) or not n.is_visible_in_tree():
			continue
		var to := n.global_position - eye
		var dist := to.length()
		if dist > maxf(max_distance, float(it["size"]) * per_metre_of_size) or dist < 0.05:
			continue
		var d := fwd.dot(to / dist)
		if d < cos_lim or d <= best_dot:
			continue
		# not through a wall: a ray that stops just short of the writing
		var q := PhysicsRayQueryParameters3D.create(eye, n.global_position - to / dist * 0.12, block_mask)
		if not cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		best_dot = d
		best = it
	return best


func _scan() -> void:
	if _scene == null or not is_instance_valid(_scene):
		return
	if _ja_to_key.is_empty():
		_build_reverse()
	for n: Node in _scene.find_children("*", "Node3D", true, false):
		var key := _key_of(n)
		if key != &"" and JHLoc.ja(key).length() <= max_chars:
			_items.append({"node": n, "key": key, "size": _size_of(n as Node3D)})


func _key_of(n: Node) -> StringName:
	if n.has_meta(&"read_key"):
		var k := StringName(n.get_meta(&"read_key"))
		return k if _is_japanese(JHLoc.ja(k)) and JHLoc.ja(k) != String(k) else &""
	if n is JHLocaleLabel3D:
		var l := n as JHLocaleLabel3D
		return l.key if l.locale.begins_with("ja") else &""
	if n is Label3D:
		var t := (n as Label3D).text.strip_edges()
		if not _is_japanese(t):
			return &""
		return _ja_to_key.get(t, &"")
	return &""


## Japanese text -> its key, so a Label3D holding the Japanese words themselves can be read too.
func _build_reverse() -> void:
	var ja := TranslationServer.get_translation_object("ja")
	if ja == null:
		return
	for k: StringName in ja.get_message_list():
		var t := String(ja.get_message(k)).strip_edges()
		if t != "" and not _ja_to_key.has(t):
			_ja_to_key[t] = k
		# a label may show one line of a longer text
		for line: String in t.split("\n"):
			line = line.strip_edges()
			if line != "" and not _ja_to_key.has(line):
				_ja_to_key[line] = k


static func _is_japanese(t: String) -> bool:
	for i in t.length():
		var c := t.unicode_at(i)
		if (c >= 0x3040 and c <= 0x30FF) or (c >= 0x4E00 and c <= 0x9FFF):
			return true
	return false


static func _size_of(n: Node3D) -> float:
	if n is Label3D:
		var l := n as Label3D
		return l.pixel_size * l.font_size * maxf(1.0, l.text.length() * 0.5) * n.global_basis.get_scale().x
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var s := (n as MeshInstance3D).mesh.get_aabb().size * n.global_basis.get_scale()
		return maxf(s.x, maxf(s.y, s.z))
	return 0.5
