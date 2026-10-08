class_name JHLoreInspect
extends SubViewportContainer
## The 3D close-up of the lore reader: the thing being read floats in its own little lit world, and the
## player turns it with the mouse (or W/A/S/D), zooms with the wheel and flips it over with F.
## A note is its sheet of paper with the writing put on it here, in the note's own hand and ink (front),
## and whatever is written on the back. A recording is the model it plays on, turning or buzzing while
## it plays. JHLoreReader owns this; nothing here knows about any game.

signal flipped(to_back: bool)

var style_set: JHLoreStyleSet
var fallback_font: Font

var _vp: SubViewport
var _cam: Camera3D
var _pivot: Node3D
var _holder: Node3D
var _ink_front: SubViewport
var _ink_back: SubViewport
var _spin: Node3D
var _spin_axis: Vector3 = Vector3.UP
var _spin_speed: float = 0.0
var _shake: float = 0.0
var _yaw: float = 0.0
var _pitch: float = 0.0
var _yaw_to: float = 0.0
var _pitch_to: float = 0.0
var _zoom: float = 1.0
var _zoom_to: float = 1.0
var _dist: float = 0.6
var _aim: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _playing: bool = false
var _back_seen: bool = false
var _base_turn: float = 0.0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.handle_input_locally = false
	_vp.gui_disable_input = true
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.6, 0.56)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.92, 0.8)
	key.light_energy = 1.05
	key.rotation_degrees = Vector3(-38, -32, 0)
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.6, 0.7, 0.9)
	rim.light_energy = 0.35
	rim.rotation_degrees = Vector3(-20, 150, 0)
	_vp.add_child(rim)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_cam.near = 0.01
	_cam.far = 20.0
	_vp.add_child(_cam)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)


## Show a note: `front_text` (BBCode-ready) in the style's hand on its paper; `back_text` on the back.
## The page itself is built by JHLorePage (the same page the note shows where it lies in the level).
func show_note(st: Dictionary, front_text: String, back_text: String, back_extra: String) -> void:
	_clear()
	var page := JHLorePage.build(style_set, fallback_font, st, front_text, back_text, back_extra, _vp)
	_ink_front = page["front"] as SubViewport
	_ink_back = page["back"] as SubViewport
	var size_m: Vector2 = page["size"]
	var mi := MeshInstance3D.new()
	mi.mesh = JHLorePage.sheet_mesh(size_m)
	mi.material_override = page["material"] as ShaderMaterial
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holder.add_child(mi)
	_frame(size_m)
	_base_turn = deg_to_rad(float(st.get("turn", 0.0)))
	_holder.rotation.z = _base_turn


## Show a recording on its model (models[name] in the style set); `spin` parts turn while it plays.
func show_model(st: Dictionary) -> void:
	_clear()
	var info: Dictionary = style_set.model(str(st.get("model", ""))) if style_set != null else {}
	var path := str(info.get("scene", ""))
	if path == "" or not ResourceLoader.exists(path):
		_frame(Vector2(0.2, 0.2))
		return
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	var wrap := Node3D.new()
	_holder.add_child(wrap)
	wrap.add_child(inst)
	wrap.rotation_degrees = info.get("rot", Vector3.ZERO)
	var moves: Dictionary = info.get("move", {})
	for part: Variant in moves:
		var mn := inst.find_child(str(part), true, false) as Node3D
		if mn != null:
			mn.position = moves[part]
	for part: Variant in info.get("hide", []):
		var hn := inst.find_child(str(part), true, false)
		if hn != null:
			hn.free()
	var box := _local_aabb(_holder, inst)
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var want := float(info.get("size", 0.24))
	var k := want / longest if longest > 0.0001 else 1.0
	wrap.scale = Vector3.ONE * k
	box = _local_aabb(_holder, inst)
	wrap.position -= box.get_center()
	_spin = inst.find_child(str(info.get("spin", "")), true, false) as Node3D if str(info.get("spin", "")) != "" else null
	_spin_axis = info.get("axis", Vector3.FORWARD)
	_spin_speed = float(info.get("speed", 1.5))
	_shake = float(info.get("shake", 0.0006))
	_frame(Vector2(box.size.x, box.size.y) * 1.6)
	_pitch = deg_to_rad(12.0)
	_pitch_to = _pitch


func set_playing(on: bool) -> void:
	_playing = on


func flip() -> void:
	_yaw_to = PI if fmod(absf(_yaw_to) + 0.01, TAU) < PI else 0.0
	_pitch_to = 0.0


func is_back_showing() -> bool:
	return cos(_yaw) < 0.0


func rotate_by(rel: Vector2) -> void:
	_yaw_to += rel.x * 0.008
	_pitch_to = clampf(_pitch_to + rel.y * 0.008, -1.3, 1.3)


func zoom_by(steps: float, at: Vector2) -> void:
	_zoom_to = clampf(_zoom_to * pow(0.88, steps), 0.38, 1.35)
	var r := get_global_rect()
	if r.size.x > 0.0:
		_aim = ((at - r.get_center()) / (r.size * 0.5)).clamp(Vector2(-1, -1), Vector2(1, 1))


func _process(delta: float) -> void:
	if _holder == null:
		return
	_time += delta
	var k := 1.0 - exp(-delta * 9.0)
	_yaw = lerpf(_yaw, _yaw_to, k)
	_pitch = lerpf(_pitch, _pitch_to, k)
	_zoom = lerpf(_zoom, _zoom_to, k)
	_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	_holder.position.y = sin(_time * 0.9) * 0.002
	_holder.rotation.z = _base_turn + sin(_time * 0.6) * 0.008
	var d := _dist * _zoom
	var spread := (1.0 - _zoom) * _dist * tan(deg_to_rad(_cam.fov * 0.5))
	_cam.position = Vector3(_aim.x * spread * 1.2, -_aim.y * spread, d)
	if is_back_showing() and not _back_seen:
		_back_seen = true
		flipped.emit(true)
	if _playing:
		if _spin != null:
			_spin.rotate_object_local(_spin_axis.normalized(), sin(_time * 1.3) * _spin_speed * delta)
		_holder.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * _shake


func back_seen() -> bool:
	return _back_seen


# ------------------------------------------------------------------------------------------------ building

func _clear() -> void:
	for c: Node in _pivot.get_children():
		c.queue_free()
	for v: SubViewport in [_ink_front, _ink_back]:
		if v != null:
			v.queue_free()
	_ink_front = null
	_ink_back = null
	_holder = Node3D.new()
	_pivot.add_child(_holder)
	_spin = null
	_playing = false
	_back_seen = false
	_yaw = 0.0
	_yaw_to = 0.0
	_pitch = 0.0
	_pitch_to = 0.0
	_zoom = 1.0
	_zoom_to = 1.0
	_aim = Vector2.ZERO
	_base_turn = 0.0
	_pivot.rotation = Vector3.ZERO


func _frame(extent: Vector2) -> void:
	var aspect := size.x / maxf(1.0, size.y) if size.y > 0.0 else 1.0
	var half_fov := deg_to_rad(_cam.fov * 0.5)
	var need_h := maxf(extent.y, extent.x / maxf(0.2, aspect))
	_dist = need_h * 0.5 / tan(half_fov) * 1.18
	_cam.position = Vector3(0, 0, _dist)


## The box around every mesh under `n`, in `space`'s coordinates (without needing the tree).
func _local_aabb(space: Node3D, n: Node) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array[Node] = [n]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		stack.append_array(c.get_children())
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != space:
			if p is Node3D:
				xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var b := xf * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out
