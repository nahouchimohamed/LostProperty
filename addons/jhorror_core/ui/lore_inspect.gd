class_name JHLoreInspect
extends SubViewportContainer
## The 3D close-up of the lore reader: the thing being read floats in its own little lit world, and the
## player turns it with the mouse (or W/A/S/D), zooms with the wheel and flips it over with F.
## A note is its sheet of paper with the writing put on it here, in the note's own hand and ink (front),
## and whatever is written on the back. A recording is the model it plays on, turning or buzzing while
## it plays. JHLoreReader owns this; nothing here knows about any game.

const PAPER_SHADER := "
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D paper_front : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D paper_back : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ink_front : source_color, filter_linear, repeat_disable;
uniform sampler2D ink_back : source_color, filter_linear, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 size = vec2(0.2, 0.28);
uniform float lift = 0.5;
uniform float show_through = 0.12;
void vertex() {
	vec2 q = VERTEX.xy / (size * 0.5);
	VERTEX.z += lift * (0.010 * q.x * q.x + 0.004 * q.y * q.y + 0.004 * q.x * q.y) * max(size.x, size.y) / 0.2;
}
void fragment() {
	vec2 b = vec2(1.0 - UV.x, UV.y);
	vec4 p;
	vec4 ink;
	if (FRONT_FACING) {
		p = texture(paper_front, UV);
		ink = texture(ink_front, UV);
		NORMAL_MAP = texture(normal_map, UV).rgb;
	} else {
		p = texture(paper_back, b);
		ink = texture(ink_back, b);
		p.rgb *= 1.0 - texture(ink_front, UV).a * show_through;
		vec3 n = texture(normal_map, UV).rgb;
		NORMAL_MAP = vec3(1.0 - n.r, n.g, n.b);
	}
	ALBEDO = mix(p.rgb * tint.rgb, ink.rgb, clamp(ink.a, 0.0, 1.0));
	ALPHA = p.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL_MAP_DEPTH = 0.6;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
}
"

## Ink that did not take evenly: a little grain in the strokes (pencil, cheap ballpoint, drying blood).
const INK_SHADER := "
shader_type canvas_item;
uniform float grain = 0.25;
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float v = n(FRAGCOORD.xy * 0.35) * 0.6 + n(FRAGCOORD.xy * 0.06) * 0.4;
	COLOR.a *= clamp(1.0 - grain * (v * 1.3 - 0.15), 0.0, 1.0);
	COLOR.rgb *= 1.0 - grain * 0.25 * n(FRAGCOORD.xy * 0.02);
}
"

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
func show_note(st: Dictionary, front_text: String, back_text: String, back_extra: String) -> void:
	_clear()
	var kind := str(st.get("paper", "notebook"))
	var pinfo: Dictionary = style_set.paper(kind) if style_set != null else {}
	var size_m: Vector2 = pinfo.get("size", Vector2(0.18, 0.25))
	var tex_f: Texture2D = style_set.paper_texture(kind) if style_set != null else null
	var tex_b: Texture2D = style_set.paper_texture(kind, "_back") if style_set != null else null
	var tex_n: Texture2D = style_set.paper_texture(kind, "_n") if style_set != null else null
	var px := Vector2i(1024, int(1024.0 * size_m.y / size_m.x))
	if tex_f != null:
		px = Vector2i(tex_f.get_width(), tex_f.get_height())
	_ink_front = _ink_viewport(px)
	_ink_back = _ink_viewport(px)
	var rect: Rect2 = pinfo.get("rect", Rect2(0.1, 0.08, 0.8, 0.84))
	_stains(_ink_front, st, px, false)
	_stains(_ink_back, st, px, true)
	_write_page(_ink_front, st, pinfo, front_text, rect, px, true)
	if back_extra != "":
		var bst := st.duplicate()
		for k: String in ["font", "ink", "size", "tilt"]:
			if st.has("back_" + k):
				bst[k] = st["back_" + k]
		bst["head"] = false
		_write_page(_ink_back, bst, pinfo, back_extra, rect, px, false)
	if back_text != "":
		_write_back(_ink_back, st, back_text, px)
	var mesh := PlaneMesh.new()
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.size = size_m
	mesh.subdivide_width = 16
	mesh.subdivide_depth = 22
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = PAPER_SHADER
	mat.shader = sh
	mat.set_shader_parameter(&"paper_front", tex_f if tex_f != null else _plain_paper())
	mat.set_shader_parameter(&"paper_back", tex_b if tex_b != null else (tex_f if tex_f != null else _plain_paper()))
	if tex_n != null:
		mat.set_shader_parameter(&"normal_map", tex_n)
	mat.set_shader_parameter(&"ink_front", _ink_front.get_texture())
	mat.set_shader_parameter(&"ink_back", _ink_back.get_texture())
	mat.set_shader_parameter(&"size", size_m)
	mat.set_shader_parameter(&"lift", float(pinfo.get("lift", 0.5)))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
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


func _ink_viewport(px: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = px
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.gui_disable_input = true
	_vp.add_child(v)  # not a child of this container: a container would draw it on screen
	return v


func _plain_paper() -> Texture2D:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.9, 0.88, 0.82))
	return ImageTexture.create_from_image(img)


func _stains(v: SubViewport, st: Dictionary, px: Vector2i, mirrored: bool) -> void:
	if style_set == null:
		return
	for s: Variant in st.get("stains", []):
		var a := s as Array
		if a.is_empty():
			continue
		var tex := style_set.paper_texture("stain_" + str(a[0]))
		if tex == null:
			tex = style_set.paper_texture(str(a[0]))
		if tex == null:
			continue
		var at: Vector2 = a[1] if a.size() > 1 else Vector2(0.5, 0.5)
		var sc := float(a[2]) if a.size() > 2 else 0.3
		var rot := float(a[3]) if a.size() > 3 else 0.0
		var alpha := float(a[4]) if a.size() > 4 else 1.0
		var st_rect := TextureRect.new()
		st_rect.texture = tex
		st_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st_rect.stretch_mode = TextureRect.STRETCH_SCALE
		var w := sc * px.x
		var h := w * tex.get_height() / maxf(1.0, tex.get_width())
		st_rect.size = Vector2(w, h)
		var cx := at.x if not mirrored else 1.0 - at.x
		st_rect.position = Vector2(cx * px.x - w * 0.5, at.y * px.y - h * 0.5)
		st_rect.pivot_offset = Vector2(w, h) * 0.5
		st_rect.rotation_degrees = rot if not mirrored else -rot
		st_rect.flip_h = mirrored
		# a stain soaks through: fainter on the other side
		st_rect.modulate = Color(1, 1, 1, alpha * (0.55 if mirrored else 1.0))
		v.add_child(st_rect)


func _font(st: Dictionary, key: String) -> Font:
	var f: Font = style_set.font(str(st.get(key, ""))) if style_set != null else null
	return f if f != null else fallback_font


## Write `text` into the page's writing area, as big as fits (up to the style's size), over ruled lines.
func _write_page(v: SubViewport, st: Dictionary, pinfo: Dictionary, text: String, rect: Rect2, px: Vector2i, front: bool) -> void:
	var font := _font(st, "font")
	var area := Rect2(rect.position * Vector2(px), rect.size * Vector2(px))
	var gap := float(st.get("gap", 10.0))
	var head := bool(st.get("head", false))
	var fs := int(st.get("size", 46))
	var plain := _plain(text)
	while fs > 14 and font != null:
		var sz := font.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, area.size.x, fs, -1,
				TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
		var lines := maxf(1.0, roundf(sz.y / font.get_height(fs)))
		var extra := font.get_height(fs) * 0.5 if head else 0.0
		if sz.y + lines * gap + extra <= area.size.y:
			break
		fs -= 2
	var rules: Color = pinfo.get("rules", Color(0, 0, 0, 0))
	if front and rules.a > 0.0 and font != null:
		var pitch := font.get_height(fs) + gap
		var base := area.position.y + font.get_ascent(fs) + font.get_descent(fs) * 0.9 + gap * 0.3
		var margin_x := float(pinfo.get("margin", 0.0)) * px.x
		var mcol: Color = pinfo.get("margin_color", Color(0.75, 0.3, 0.3, 0.5))
		var rl := Control.new()
		rl.size = Vector2(px)
		rl.draw.connect(func() -> void:
			var y := base
			while y - pitch > px.y * 0.06:
				y -= pitch
			while y < px.y * 0.95:
				rl.draw_line(Vector2(px.x * 0.02, y), Vector2(px.x * 0.98, y), rules, 2.0)
				y += pitch
			if margin_x > 0.0:
				rl.draw_line(Vector2(margin_x, 0), Vector2(margin_x, px.y), mcol, 2.0))
		v.add_child(rl)
	var lab := RichTextLabel.new()
	lab.bbcode_enabled = true
	lab.scroll_active = false
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # ICU breaks Japanese by words and keeps 。、 off the line start
	lab.position = area.position
	lab.size = area.size
	lab.clip_contents = false
	lab.pivot_offset = area.size * 0.5
	lab.rotation_degrees = float(st.get("tilt", 0.0))
	if font != null:
		lab.add_theme_font_override(&"normal_font", font)
	lab.add_theme_font_size_override(&"normal_font_size", fs)
	lab.add_theme_constant_override(&"line_separation", int(gap))
	lab.add_theme_color_override(&"default_color", st.get("ink", Color(0.12, 0.13, 0.3)))
	lab.material = _ink_material(float(st.get("grain", 0.25)))
	var bb := text
	if head:
		var nl := bb.find("\n")
		var first := bb if nl < 0 else bb.substr(0, nl)
		bb = "[font_size=%d]%s[/font_size]" % [int(fs * 1.3), first] + ("" if nl < 0 else bb.substr(nl))
	lab.text = bb
	v.add_child(lab)


## What is written on the back: a code, a word or two, in its own hand, somewhere on the sheet.
func _write_back(v: SubViewport, st: Dictionary, text: String, px: Vector2i) -> void:
	var font := _font(st, "back_font") if st.has("back_font") else _font(st, "font")
	var fs := int(st.get("back_size", 110))
	var at: Vector2 = st.get("back_at", Vector2(0.5, 0.45))
	var lab := Label.new()
	lab.text = text
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY if _is_cjk(text) else TextServer.AUTOWRAP_WORD_SMART
	var w := px.x * 0.8
	var h := px.y * 0.4
	lab.size = Vector2(w, h)
	lab.position = Vector2(at.x * px.x - w * 0.5, at.y * px.y - h * 0.5)
	lab.pivot_offset = lab.size * 0.5
	lab.rotation_degrees = float(st.get("back_tilt", -4.0))
	if font != null:
		lab.add_theme_font_override(&"font", font)
		while fs > 20 and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, w, fs).y > h:
			fs -= 4
	lab.add_theme_font_size_override(&"font_size", fs)
	lab.add_theme_color_override(&"font_color", st.get("back_ink", st.get("ink", Color(0.12, 0.13, 0.3))))
	lab.material = _ink_material(float(st.get("grain", 0.25)) + 0.1)
	v.add_child(lab)


func _ink_material(grain: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = INK_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter(&"grain", clampf(grain, 0.0, 0.9))
	m.set_shader_parameter(&"seed", randf() * 10.0)
	return m


static func _plain(bb: String) -> String:
	var re := RegEx.new()
	re.compile("\\[/?[a-z_]+(=[^\\]]*)?\\]")
	return re.sub(bb.replace("[lb]", "[").replace("[rb]", "]"), "", true)


static func _is_cjk(s: String) -> bool:
	for i in mini(s.length(), 80):
		if s.unicode_at(i) >= 0x3000:
			return true
	return false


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
