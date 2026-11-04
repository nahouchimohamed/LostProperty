class_name JHPaperTidy
extends RefCounted
## Plain papers in a level (a thin box with writing on it: a JHLocaleLabel3D child, as level builders make
## notes, notices and tags) and lore notes (JHLoreNote) tidied when the level starts:
##  - settle(): each paper sits just off what it lies on or is pinned to (its back 1 mm off the surface, the
##    writing 2 mm in front of the paper), so nothing sinks into a table, floats over it or flickers.
##    JHLoreNote settles itself; this does the plain ones. JHLookReader runs it on every level.
##    Sheets inside models (a notepad, a letter: a mesh thinner than SHEET_THICK lying flat) are lifted the
##    same way, so their paper does not fight with the desk under it.
##  - make_readable(): papers with real writing on them (longer than a sign) open in the lore reader with E
##    (event "paper:<text key>"), instead of only showing their translation as a subtitle. A use box that
##    already reads them out (translation or thought) is switched to the reader; one that does something
##    else is left alone. Each gets a pick box the size of the paper.

## How thin a box must be to count as a sheet of paper (metres).
const MAX_THICK := 0.006
const BACK_GAP := 0.001
const INK_GAP := 0.002
const PICK_DEPTH := 0.06
## A mesh lying flat counts as a sheet when it is at most this thick and between these sizes across.
const SHEET_THICK := 0.004
const SHEET_MIN := 0.03
const SHEET_MAX := 1.0
const SHEET_GAP := 0.0015


## Off only for a before/after comparison: `-- --dev-no-paper-tidy`.
static func enabled() -> bool:
	return not OS.get_cmdline_user_args().has("--dev-no-paper-tidy")


## Every plain paper under `root`: [{"paper": MeshInstance3D, "label": Label3D, "size": Vector3}].
static func papers(root: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n: Node in root.find_children("*", "Label3D", true, false):
		var m := n.get_parent() as MeshInstance3D
		if m == null or m is JHLoreNote or not (n is JHLocaleLabel3D):
			continue
		var bm := m.mesh as BoxMesh
		if bm == null or bm.size.z > MAX_THICK:
			continue
		out.append({"paper": m, "label": n, "size": bm.size})
	return out


static func settle(root: Node) -> int:
	var moved := 0
	for e: Dictionary in papers(root):
		var m: MeshInstance3D = e["paper"]
		var sz: Vector3 = e["size"]
		var lab: Label3D = e["label"]
		if lab.position.z < sz.z * 0.5 + INK_GAP:
			lab.position.z = sz.z * 0.5 + INK_GAP
		var d := JHLoreNote.surface_offset(m, Vector2(sz.x, sz.y), [m])
		if d < INF:
			var dz := m.global_basis.z
			# the surface is measured from the paper's middle: its back is half its thickness behind that
			m.global_position += dz.normalized() * (d + sz.z * 0.5 * dz.length() + BACK_GAP)
			moved += 1
	return moved + settle_sheets(root)


## Flat sheets inside models: each lifted (or lowered) so its underside is SHEET_GAP above the highest
## surface under it (checked at its middle and near its corners), within a couple of centimetres.
static func settle_sheets(root: Node) -> int:
	var meshes := JHLoreNote.scene_meshes(root)
	var sheets: Array[MeshInstance3D] = []
	for m: MeshInstance3D in meshes:
		if not is_instance_valid(m) or m is JHLoreNote or not m.is_visible_in_tree():
			continue
		var ab := m.global_transform * m.get_aabb()
		if ab.size.y > SHEET_THICK or minf(ab.size.x, ab.size.z) < SHEET_MIN or maxf(ab.size.x, ab.size.z) > SHEET_MAX:
			continue
		if m.mesh is BoxMesh:
			continue  # a plain paper (settled above) or a shell piece
		sheets.append(m)
	# from the lowest up: each sheet rests on the desk or on a sheet already laid under it (a pile stays a
	# pile, each sheet SHEET_GAP over the one below, so none fight)
	sheets.sort_custom(func(x: MeshInstance3D, y: MeshInstance3D) -> bool:
		return (x.global_transform * x.get_aabb()).position.y < (y.global_transform * y.get_aabb()).position.y)
	var is_sheet: Dictionary = {}
	for m: MeshInstance3D in sheets:
		is_sheet[m] = false  # false: not laid yet (not a surface)
	var moved := 0
	for m: MeshInstance3D in sheets:
		var need := _lift_needed(m, meshes, is_sheet)
		if need > -INF and absf(need) > 0.0002:
			m.global_position.y += need
			moved += 1
		is_sheet[m] = true
	return moved


## Papers named "<prefix>..." whose Japanese text is longer than `min_chars` (or has a line break) open in
## the reader. `read_prompt` = the prompt of a new use; `layer` = the interactor's use-box layer.
static func make_readable(root: Node, prefix: String, min_chars: int, read_prompt: StringName, layer: int) -> Array[String]:
	var done: Array[String] = []
	var uses: Array[JHInteractable] = []
	for n: Node in root.find_children("*", "", true, false):
		if n is JHInteractable:
			uses.append(n as JHInteractable)
	for e: Dictionary in papers(root):
		var m: MeshInstance3D = e["paper"]
		var lab := e["label"] as JHLocaleLabel3D
		if not String(m.name).begins_with(prefix) or not lab.locale.begins_with("ja"):
			continue
		var ja := JHLoc.ja(lab.key)
		if ja == String(lab.key) or (ja.length() < min_chars and not ja.contains("\n")):
			continue
		var ev := StringName("paper:" + String(lab.key))
		var near: JHInteractable = null
		var busy := false
		for u: JHInteractable in uses:
			if not is_instance_valid(u) or not (u.get_parent() is CollisionObject3D):
				continue
			if not _covers(u.get_parent() as CollisionObject3D, m):
				continue
			if u.emit_event != &"" and u.emit_event != ev:
				busy = true
			elif u.emit_event == ev or u.translation_key != &"" or u.thought_key != &"":
				near = u
		if busy:
			continue
		var targets: Array = []
		var lay := layer
		if near != null:
			near.emit_event = ev
			near.translation_key = &""
			near.thought_key = &""
			var b := near.get_parent() as CollisionObject3D
			targets = b.get_meta(&"jh_targets", [])
			lay = b.collision_layer
		var pick := add_pick(m, Vector2((e["size"] as Vector3).x, (e["size"] as Vector3).y), targets, lay, (e["size"] as Vector3).z * 0.5)
		if near == null:
			var it := JHInteractable.new()
			it.name = "Read"
			it.prompt_key = read_prompt
			it.emit_event = ev
			pick.add_child(it)
		done.append(String(m.name))
	return done


## A pick box on `paper` (its face is +Z, `front` = how far its face is in front of its origin) that targets
## `targets` (or whatever is added under it), only while the paper is shown.
static func add_pick(paper: Node3D, size: Vector2, targets: Array, layer: int, front: float = 0.0) -> Area3D:
	var pick := Area3D.new()
	pick.name = "PaperPick"
	pick.monitoring = false
	pick.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x + 0.04, size.y + 0.04, PICK_DEPTH)
	cs.shape = box
	cs.position = Vector3(0, 0, front + PICK_DEPTH * 0.5 - 0.004)
	pick.add_child(cs)
	paper.add_child(pick)
	if not targets.is_empty():
		pick.set_meta(&"jh_targets", targets)
	var sync := func() -> void:
		pick.collision_layer = layer if paper.is_visible_in_tree() else 0
	paper.visibility_changed.connect(sync)
	sync.call()
	return pick


## Is the paper's middle inside (or within 15 cm of) the body's first box?
static func _covers(b: CollisionObject3D, paper: Node3D) -> bool:
	for c: Node in b.get_children():
		var cs := c as CollisionShape3D
		if cs == null or not (cs.shape is BoxShape3D):
			continue
		var local := cs.global_transform.affine_inverse() * paper.global_position
		var half := (cs.shape as BoxShape3D).size * 0.5 + Vector3.ONE * 0.15
		return absf(local.x) <= half.x and absf(local.y) <= half.y and absf(local.z) <= half.z
	return false


## How far `m` must move up so its underside is SHEET_GAP above the highest surface under it (other sheets
## only once laid: `is_sheet[o]` true); -INF when there is none within a few centimetres.
static func _lift_needed(m: MeshInstance3D, meshes: Array[MeshInstance3D], is_sheet: Dictionary) -> float:
	var ab := m.global_transform * m.get_aabb()
	var c := ab.get_center()
	var hx := ab.size.x * 0.35
	var hz := ab.size.z * 0.35
	var bottom := ab.position.y
	var best := -INF
	for o: MeshInstance3D in meshes:
		if o == m or (is_sheet.has(o) and not bool(is_sheet[o])) or not is_instance_valid(o) or not o.is_visible_in_tree() or o is JHLoreNote:
			continue
		var ob := o.global_transform * o.get_aabb()
		if not ob.grow(0.03).intersects(ab):
			continue
		var tm := o.mesh.generate_triangle_mesh()
		if tm == null:
			continue
		var inv := o.global_transform.affine_inverse()
		var dir := (inv.basis * Vector3.DOWN).normalized()
		for sp: Vector3 in [Vector3.ZERO, Vector3(hx, 0, hz), Vector3(hx, 0, -hz), Vector3(-hx, 0, hz), Vector3(-hx, 0, -hz)]:
			var hit: Dictionary = tm.intersect_ray(inv * (Vector3(c.x, bottom + 0.03, c.z) + sp), dir)
			if hit.is_empty():
				continue
			var y := (o.global_transform * (hit["position"] as Vector3)).y
			if y > bottom - 0.035 and y < bottom + 0.03:
				best = maxf(best, y)
	return best + SHEET_GAP - bottom if best > -INF else -INF
