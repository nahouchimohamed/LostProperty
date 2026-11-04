class_name JHLoreNote
extends MeshInstance3D
## A note lying in the level (pinned to a wall, left on a table, hanging on a string) that looks exactly like
## it does when picked up in the lore reader: the same paper, hand, ink, stains and layout (JHLorePage builds
## both). The writing is drawn once when the level starts, kept as a texture and the drawing freed, so a
## level full of notes costs nothing per frame. It is lit by the level like any paper.
## The node keeps its place, layers and children (a use box nearby opens the reader); only its mesh and
## material are replaced.
## Once the level is in place the paper settles 3 mm off whatever it lies on or is pinned to (found from the
## level's own meshes), so it never sinks into a table or flickers against it, and it gets a pick box of its
## own the size of the paper that opens its lore entry: aiming at the paper itself is always enough.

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
## Settle the paper just off the surface behind it (a desk, a wall) when the level starts.
@export var settle: bool = true
## Give the paper a pick box that opens its lore entry (the use box of that entry, or one of its own).
@export var pickable: bool = true
## The prompt of the paper's own use, when the level gave its entry none.
@export var read_prompt_key: StringName = &"prompt_read"

## How far off the surface the paper ends up, and how far in front (sunk) or behind (floating) a surface may
## be found.
const SETTLE_GAP := 0.003
const SETTLE_FRONT := 0.04
const SETTLE_BEHIND := 0.025
## How deep the pick box is in front of the paper (it wins over a bigger use box around it).
const PICK_DEPTH := 0.06

var page_size: Vector2 = Vector2.ZERO
var _pick: Area3D

static var _cache_scene: int = 0
static var _cache_msec: int = -100000
static var _cache_meshes: Array[MeshInstance3D] = []
static var _cache_uses: Dictionary = {}  # emit_event -> Array of JHInteractable
static var _cache_readers: Array[JHLoreReader] = []


func _ready() -> void:
	_build()
	_after_ready.call_deferred()


func _after_ready() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if settle and JHPaperTidy.enabled():
		settle_on_surface()
	if pickable:
		_make_pick()


## Move the paper along its face so it sits SETTLE_GAP off the nearest surface behind it (or in front of it,
## when it was sunk into a table). A paper with nothing close behind it (hanging on a string) stays put.
func settle_on_surface() -> void:
	if page_size == Vector2.ZERO:
		return
	var d := surface_offset(self, page_size, [self])
	if d < INF:
		global_position += global_basis.z.normalized() * (d + SETTLE_GAP)


## How far along `paper`'s face (+Z) the nearest surface behind (or just in front of) its plane is, in metres,
## from the visible meshes around it: negative = behind the paper, positive = the paper is sunk into it.
## INF = nothing within SETTLE_BEHIND behind / SETTLE_FRONT in front. `size` = the paper's width and height
## (local units); its middle and four points near the corners are checked, the highest surface wins.
static func surface_offset(paper: Node3D, size: Vector2, exclude: Array = []) -> float:
	var nrm := paper.global_basis.z.normalized()
	var c := paper.global_position
	var ax := paper.global_basis.x * size.x * 0.4
	var ay := paper.global_basis.y * size.y * 0.4
	var best := -INF
	var reach := maxf(size.x * paper.global_basis.x.length(), size.y * paper.global_basis.y.length())
	for mi: MeshInstance3D in scene_meshes(paper):
		if not is_instance_valid(mi) or mi in exclude or not mi.is_visible_in_tree() or mi is JHLoreNote:
			continue
		if mi.is_ancestor_of(paper) or paper.is_ancestor_of(mi):
			continue  # its own writing, or the tag it hangs from
		var gt := mi.global_transform
		if not (gt * mi.get_aabb()).grow(reach * 0.5 + SETTLE_FRONT).has_point(c):
			continue
		var tm := mi.mesh.generate_triangle_mesh()
		if tm == null:
			continue
		var inv := gt.affine_inverse()
		var dir := (inv.basis * -nrm).normalized()
		for sp: Vector3 in [Vector3.ZERO, ax + ay, ax - ay, -ax + ay, -ax - ay]:
			var hit: Dictionary = tm.intersect_ray(inv * (c + sp + nrm * SETTLE_FRONT), dir)
			if hit.is_empty():
				continue
			var hp: Vector3 = gt * (hit["position"] as Vector3)
			var d := (hp - c - sp).dot(nrm)
			var hn := (gt.basis.inverse().transposed() * (hit["normal"] as Vector3)).normalized()
			if d < -SETTLE_BEHIND or absf(hn.dot(nrm)) < 0.5:
				continue
			best = maxf(best, d)
	return best if best > -INF else INF


## A box the size of the paper, a little in front of it, that targets the paper's lore use: what the player
## aims at when they want to read it. Off while the paper is hidden.
func _make_pick() -> void:
	if _pick != null or page_size == Vector2.ZERO:
		return
	var id := _lore_id()
	if id == &"":
		return
	var targets: Array = []
	var layer := 0
	var best_d := 2.0
	for u: JHInteractable in _cache_uses.get("lore:" + String(id), []):
		var b := u.get_parent() as CollisionObject3D
		if not is_instance_valid(u) or b == null:
			continue
		var d := u.world_position().distance_to(global_position)
		if d < best_d:
			best_d = d
			targets = b.get_meta(&"jh_targets", [])
			layer = b.collision_layer
	_pick = Area3D.new()
	_pick.name = "NotePick"
	_pick.monitoring = false
	_pick.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(page_size.x + 0.04, page_size.y + 0.04, PICK_DEPTH)
	cs.shape = box
	cs.position = Vector3(0, 0, PICK_DEPTH * 0.5 - 0.004)
	_pick.add_child(cs)
	add_child(_pick)
	if targets.is_empty():
		# the level gave this entry no use box: the paper opens it itself
		var it := JHInteractable.new()
		it.name = "Read"
		it.prompt_key = read_prompt_key
		it.emit_event = StringName("lore:" + String(id))
		_pick.add_child(it)  # (registers itself on the pick)
		layer = _interactor_layer()
	else:
		_pick.set_meta(&"jh_targets", targets)
	_pick.set_meta(&"jh_layer", layer)
	visibility_changed.connect(_sync_pick)
	_sync_pick()


func _sync_pick() -> void:
	if _pick != null:
		_pick.collision_layer = int(_pick.get_meta(&"jh_layer", 0)) if is_visible_in_tree() else 0


## The lore entry this paper is (by its text key), from the level's lore reader.
func _lore_id() -> StringName:
	scene_meshes(self)  # (fills the caches)
	for r: JHLoreReader in _cache_readers:
		if not is_instance_valid(r):
			continue
		for id: Variant in r.entries:
			var body := StringName(str((r.entries[id] as Dictionary).get("body", "")))
			if body != &"" and (body == body_key or body == style_key):
				return StringName(str(id))
	return &""


## The layer the player's interactor looks for use boxes on (any but the walls' layer 1).
func _interactor_layer() -> int:
	var p := get_tree().get_first_node_in_group(&"player")
	var inter: Variant = p.get(&"interactor") if p != null else null
	if inter is JHInteractor:
		var m := (inter as JHInteractor).collision_mask & ~1
		return m if m != 0 else 1
	return 1


## The level's meshes (and its lore readers and lore uses), gathered once for all its notes.
static func scene_meshes(near: Node) -> Array[MeshInstance3D]:
	var scene := near.get_tree().current_scene
	var root: Node = scene if scene != null and scene.is_ancestor_of(near) else near.get_tree().root
	var now := Time.get_ticks_msec()
	if root.get_instance_id() == _cache_scene and now - _cache_msec < 2000:
		return _cache_meshes
	_cache_scene = root.get_instance_id()
	_cache_msec = now
	_cache_meshes.clear()
	_cache_uses.clear()
	_cache_readers.clear()
	for n: Node in root.find_children("*", "", true, false):
		if n is MeshInstance3D:
			var m := n as MeshInstance3D
			if m.mesh != null and not (m.get_parent() is Skeleton3D):
				_cache_meshes.append(m)
		elif n is JHInteractable:
			var ev := String((n as JHInteractable).emit_event)
			if ev.begins_with("lore:"):
				if not _cache_uses.has(ev):
					_cache_uses[ev] = []
				(_cache_uses[ev] as Array).append(n)
		elif n is JHLoreReader:
			_cache_readers.append(n as JHLoreReader)
	return _cache_meshes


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
