class_name JHLoreNote
extends MeshInstance3D
## A note lying in the level (pinned to a wall, left on a table, hanging on a string) that looks exactly like
## it does when picked up in the lore reader: the same paper, hand, ink, stains and layout (JHLorePage builds
## both). The writing is drawn once when the level starts, kept as a texture and the drawing freed, so a
## level full of notes costs nothing per frame. It is lit by the level like any paper.
## The node keeps its place, layers and children (a use box nearby opens the reader); only its mesh and
## material are replaced.

## The lore entry's body text key (the key of its style in `style_set`).
@export var body_key: StringName = &""
@export var style_set: JHLoreStyleSet
## The style's key, when it is not the body key (a note whose text changes keeps its looks).
@export var style_key: StringName = &""
## The language written on the paper (the reader's note_locale).
@export var note_locale: String = "ja"
## The space the note may take (metres): the page keeps its paper's shape and fits inside it.
@export var area: Vector2 = Vector2(0.2, 0.28)
## Handwriting for a style with no font of its own.
@export var fallback_font: Font
## How sharp the writing is drawn, as a part of the paper image's size (0.5 = half).
@export var px_scale: float = 0.6
## How bright the paper is in the level (1 = as in the reader).
@export var paper_tint: float = 0.72
## A faint light of its own (0 = none), for a note that must be found in the dark.
@export var glow: float = 0.0

var page_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	_build()


## Write another text on the note (a note that changes during the level), keeping its paper and hand.
func show_body(key: StringName) -> void:
	if style_key == &"":
		style_key = body_key
	body_key = key
	for c: Node in get_children():
		if c is SubViewport:
			c.queue_free()
	_build()


func _build() -> void:
	if style_set == null or body_key == &"":
		return
	var st := style_set.style_for(style_key if style_key != &"" else body_key, false)
	var pages := JHLoreReader.page_text(JHLoc.in_locale(body_key, note_locale), st)
	var back_key := StringName(str(st.get("back", "")))
	var back := JHLoc.in_locale(back_key, note_locale) if back_key != &"" else ""
	var page := JHLorePage.build(style_set, fallback_font, st, pages[0], back, pages[1], self, true, px_scale)
	var real: Vector2 = page["size"]
	var k := minf(area.x / real.x, area.y / real.y) if real.x > 0.0 and real.y > 0.0 else 1.0
	page_size = real * k
	mesh = JHLorePage.sheet_mesh(page_size)
	var mat := page["material"] as ShaderMaterial
	mat.set_shader_parameter(&"size", page_size)
	mat.set_shader_parameter(&"glow", glow)
	# in the level the page is seen smaller and under lamps and torches: the paper a little less bright (so a
	# light held close does not burn it white) and thin strokes a little fuller, so it reads like in the hand
	mat.set_shader_parameter(&"tint", Color(paper_tint, paper_tint, paper_tint * 0.97))
	mat.set_shader_parameter(&"ink_gamma", 0.6)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if DisplayServer.get_name() == "headless":
		return  # nothing is drawn without a renderer: keep the (empty) viewports
	_bake(mat, page["front"] as SubViewport, page["back"] as SubViewport)


## Copy the drawn writing into textures (with mipmaps, so it stays smooth far away) and free the drawing.
func _bake(mat: ShaderMaterial, front: SubViewport, back: SubViewport) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(front):
		return
	for e: Array in [[&"ink_front", front], [&"ink_back", back]]:
		var v := e[1] as SubViewport
		if v == null:
			continue
		var img := v.get_texture().get_image()
		if img != null and not img.is_empty():
			# the clear texels around the strokes take the ink's colour, so smaller mipmaps do not wash it out
			img.fix_alpha_edges()
			img.generate_mipmaps()
			mat.set_shader_parameter(e[0] as StringName, ImageTexture.create_from_image(img))
			v.queue_free()
