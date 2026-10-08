class_name JHLorePage
extends RefCounted
## One note's sheet of paper with its writing on it, built from its style (JHLoreStyleSet): the paper
## image, the hand and ink, ruled lines, stains, crossings-out and what is written on the back. The close-up
## reader (JHLoreInspect) and the note lying in the level (JHLoreNote) both build their page here, so the
## note on the wall always looks like the note in the hand.

const PAPER_SHADER := "
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D paper_front : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D paper_back : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ink_front : source_color, INK_FILTER, repeat_disable;
uniform sampler2D ink_back : source_color, INK_FILTER, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 size = vec2(0.2, 0.28);
uniform float lift = 0.5;
uniform float show_through = 0.12;
uniform float glow = 0.0;
uniform float ink_gamma = 1.0;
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
	ALBEDO = mix(p.rgb * tint.rgb, ink.rgb, pow(clamp(ink.a, 0.0, 1.0), ink_gamma));
	EMISSION = ALBEDO * glow;
	ALPHA = p.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL_MAP_DEPTH = 0.6;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
}
"

## Ink that did not take evenly: a little grain in the strokes (pencil, cheap ballpoint, drying blood).
## `px_scale`: how many page pixels one drawn pixel is (a page drawn smaller keeps the same grain).
const INK_SHADER := "
shader_type canvas_item;
uniform float grain = 0.25;
uniform float seed = 0.0;
uniform float px_scale = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 fc = FRAGCOORD.xy * px_scale;
	float v = n(fc * 0.35) * 0.6 + n(fc * 0.06) * 0.4;
	COLOR.a *= clamp(1.0 - grain * (v * 1.3 - 0.15), 0.0, 1.0);
	COLOR.rgb *= 1.0 - grain * 0.25 * n(fc * 0.02);
}
"

static var _shaders: Dictionary = {}
static var _plain_tex: Texture2D
static var _clear_tex: Texture2D


## The page of a note, ready to show: {"material": ShaderMaterial, "size": Vector2 (metres), "px": Vector2i,
## "front": SubViewport, "back": SubViewport or null}. The writing is drawn by the two SubViewports, which are
## added under `host`. `world`: for a note lying in a level: the ink is drawn once at `px_scale` of the page's
## size (the caller copies it into a texture and frees the viewports), smooth at a distance (mipmaps), and the
## back is only drawn when something is written on it.
static func build(style_set: JHLoreStyleSet, fallback_font: Font, st: Dictionary, front_text: String, back_text: String,
		back_extra: String, host: Node, world: bool = false, px_scale: float = 1.0) -> Dictionary:
	var kind := str(st.get("paper", "notebook"))
	var pinfo: Dictionary = style_set.paper(kind) if style_set != null else {}
	var size_m: Vector2 = pinfo.get("size", Vector2(0.18, 0.25))
	var tex_f: Texture2D = style_set.paper_texture(kind) if style_set != null else null
	var tex_b: Texture2D = style_set.paper_texture(kind, "_back") if style_set != null else null
	var tex_n: Texture2D = style_set.paper_texture(kind, "_n") if style_set != null else null
	var px := Vector2i(1024, int(1024.0 * size_m.y / size_m.x))
	if tex_f != null:
		px = Vector2i(tex_f.get_width(), tex_f.get_height())
	var has_back := back_extra != "" or back_text != ""
	var ink_front := _ink_viewport(host, px, world, px_scale)
	var ink_back: SubViewport = _ink_viewport(host, px, world, px_scale) if (has_back or not world) else null
	var rect: Rect2 = pinfo.get("rect", Rect2(0.1, 0.08, 0.8, 0.84))
	var g := px_scale if world else 1.0
	_stains(style_set, ink_front, st, px, false)
	if ink_back != null:
		_stains(style_set, ink_back, st, px, true)
	_write_page(style_set, fallback_font, ink_front, st, pinfo, front_text, rect, px, true, g)
	if back_extra != "" and ink_back != null:
		var bst := st.duplicate()
		for k: String in ["font", "ink", "size", "tilt"]:
			if st.has("back_" + k):
				bst[k] = st["back_" + k]
		bst["head"] = false
		_write_page(style_set, fallback_font, ink_back, bst, pinfo, back_extra, rect, px, false, g)
	if back_text != "" and ink_back != null:
		_write_back(style_set, fallback_font, ink_back, st, back_text, px, g)
	var mat := ShaderMaterial.new()
	mat.shader = paper_shader(world)
	mat.set_shader_parameter(&"paper_front", tex_f if tex_f != null else plain_paper())
	mat.set_shader_parameter(&"paper_back", tex_b if tex_b != null else (tex_f if tex_f != null else plain_paper()))
	if tex_n != null:
		mat.set_shader_parameter(&"normal_map", tex_n)
	mat.set_shader_parameter(&"ink_front", ink_front.get_texture())
	mat.set_shader_parameter(&"ink_back", ink_back.get_texture() if ink_back != null else clear_texture())
	mat.set_shader_parameter(&"size", size_m)
	mat.set_shader_parameter(&"lift", float(pinfo.get("lift", 0.5)))
	return {"material": mat, "size": size_m, "px": px, "front": ink_front, "back": ink_back}


## The bendy sheet the page is drawn on, `size_m` big, facing +Z.
static func sheet_mesh(size_m: Vector2) -> PlaneMesh:
	var mesh := PlaneMesh.new()
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.size = size_m
	mesh.subdivide_width = 16
	mesh.subdivide_depth = 22
	return mesh


## The paper shader (one shared copy each): the reader's, or the level's (ink smoothed with mipmaps).
static func paper_shader(world: bool) -> Shader:
	if not _shaders.has(world):
		var sh := Shader.new()
		sh.code = PAPER_SHADER.replace("INK_FILTER", "filter_linear_mipmap_anisotropic" if world else "filter_linear")
		_shaders[world] = sh
	return _shaders[world] as Shader


static func plain_paper() -> Texture2D:
	if _plain_tex == null:
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.9, 0.88, 0.82))
		_plain_tex = ImageTexture.create_from_image(img)
	return _plain_tex


static func clear_texture() -> Texture2D:
	if _clear_tex == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		_clear_tex = ImageTexture.create_from_image(img)
	return _clear_tex


static func _ink_viewport(host: Node, px: Vector2i, world: bool, px_scale: float) -> SubViewport:
	var v := SubViewport.new()
	v.transparent_bg = true
	v.disable_3d = true
	v.gui_disable_input = true
	if world:
		# drawn smaller than the page, laid out at the page's own size: same words, same places
		v.size = Vector2i(maxi(8, int(px.x * px_scale)), maxi(8, int(px.y * px_scale)))
		v.size_2d_override = px
		v.size_2d_override_stretch = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		v.size = px
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(v)  # never under a container: a container would draw it on screen
	return v


static func _stains(style_set: JHLoreStyleSet, v: SubViewport, st: Dictionary, px: Vector2i, mirrored: bool) -> void:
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


static func _font(style_set: JHLoreStyleSet, fallback_font: Font, st: Dictionary, key: String) -> Font:
	var f: Font = style_set.font(str(st.get(key, ""))) if style_set != null else null
	return f if f != null else fallback_font


## Write `text` into the page's writing area, as big as fits (up to the style's size), over ruled lines.
static func _write_page(style_set: JHLoreStyleSet, fallback_font: Font, v: SubViewport, st: Dictionary, pinfo: Dictionary,
		text: String, rect: Rect2, px: Vector2i, front: bool, px_scale: float) -> void:
	var font := _font(style_set, fallback_font, st, "font")
	var area := Rect2(rect.position * Vector2(px), rect.size * Vector2(px))
	var gap := float(st.get("gap", 10.0))
	var head := bool(st.get("head", false))
	var fs := int(st.get("size", 46))
	var plain := plain_text(text)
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
		# a page drawn smaller keeps its lines visible (2 page pixels would vanish)
		var lw := maxf(2.0, 1.2 / maxf(0.05, px_scale))
		var rl := Control.new()
		rl.size = Vector2(px)
		rl.draw.connect(func() -> void:
			var y := base
			while y - pitch > px.y * 0.06:
				y -= pitch
			while y < px.y * 0.95:
				rl.draw_line(Vector2(px.x * 0.02, y), Vector2(px.x * 0.98, y), rules, lw)
				y += pitch
			if margin_x > 0.0:
				rl.draw_line(Vector2(margin_x, 0), Vector2(margin_x, px.y), mcol, lw))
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
	lab.material = _ink_material(float(st.get("grain", 0.25)), px_scale)
	var bb := text
	if head:
		var nl := bb.find("\n")
		var first := bb if nl < 0 else bb.substr(0, nl)
		bb = "[font_size=%d]%s[/font_size]" % [int(fs * 1.3), first] + ("" if nl < 0 else bb.substr(nl))
	lab.text = bb
	v.add_child(lab)


## What is written on the back: a code, a word or two, in its own hand, somewhere on the sheet.
static func _write_back(style_set: JHLoreStyleSet, fallback_font: Font, v: SubViewport, st: Dictionary, text: String,
		px: Vector2i, px_scale: float) -> void:
	var font := _font(style_set, fallback_font, st, "back_font") if st.has("back_font") else _font(style_set, fallback_font, st, "font")
	var fs := int(st.get("back_size", 110))
	var at: Vector2 = st.get("back_at", Vector2(0.5, 0.45))
	var lab := Label.new()
	lab.text = text
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY if is_cjk(text) else TextServer.AUTOWRAP_WORD_SMART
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
	lab.material = _ink_material(float(st.get("grain", 0.25)) + 0.1, px_scale)
	v.add_child(lab)


static func _ink_material(grain: float, px_scale: float) -> ShaderMaterial:
	if not _shaders.has("ink"):
		var sh := Shader.new()
		sh.code = INK_SHADER
		_shaders["ink"] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders["ink"] as Shader
	m.set_shader_parameter(&"grain", clampf(grain, 0.0, 0.9))
	m.set_shader_parameter(&"seed", randf() * 10.0)
	m.set_shader_parameter(&"px_scale", 1.0 / maxf(0.05, px_scale))
	return m


static func plain_text(bb: String) -> String:
	var re := RegEx.new()
	re.compile("\\[/?[a-z_]+(=[^\\]]*)?\\]")
	return re.sub(bb.replace("[lb]", "[").replace("[rb]", "]"), "", true)


static func is_cjk(s: String) -> bool:
	for i in mini(s.length(), 80):
		if s.unicode_at(i) >= 0x3000:
			return true
	return false
