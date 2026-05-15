class_name LPLostCrate
extends Node3D
## The crate of new lost things in the back corridor, waiting to go into the Lost Property room. Each night
## (1 to 4) it lays out the things whose dreams Haru has not seen (LPDreams.in_crate) on the "Slot0..2"
## child markers. Looking at one shows its tag; taking one home makes it tonight's dream. One a night.

## Physics layer of the use boxes (the interactor's ray).
@export_flags_3d_physics var use_layer: int = 4
@export var take_sound: AudioStream
## Shown when trying to take a second thing the same night.
@export var one_only_key: StringName = &"thought_dream_one_only"

const TAKEN_FLAG := &"dream_taken_tonight"


func _ready() -> void:
	if SaveSystem.loading:
		return
	_fill.call_deferred()


func _fill() -> void:
	var list := LPDreams.in_crate(LPGame.night())
	if LPDreams.taken() != null:
		Story.set_flag(TAKEN_FLAG, true)
	for i in list.size():
		var slot := get_node_or_null("Slot%d" % i) as Node3D
		if slot == null:
			break
		_lay(list[i], slot)


func _lay(d: LPDream, slot: Node3D) -> void:
	if d.model == null:
		return
	var holder := Node3D.new()
	holder.name = "Item_%s" % d.id
	slot.add_child(holder)
	var m := d.model.instantiate() as Node3D
	m.rotation_degrees.y = d.model_yaw_deg
	holder.add_child(m)
	# fit: longest side = model_size, bottom centre on the slot
	var b := _bounds(m)
	var longest := maxf(b.size.x, maxf(b.size.y, b.size.z))
	m.scale = Vector3.ONE * (d.model_size / maxf(longest, 0.0001))
	b = _bounds(m)
	m.global_position += slot.global_position - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	b = _bounds(m)
	var body := StaticBody3D.new()
	body.collision_layer = use_layer
	body.collision_mask = 0
	holder.add_child(body)
	body.global_position = b.get_center()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = b.size + Vector3(0.08, 0.08, 0.08)
	cs.shape = bs
	body.add_child(cs)
	var it := JHInteractable.new()
	it.name = "Take"
	it.prompt_key = d.name_key
	it.translation_key = d.tag_key
	it.forbid_flags = PackedStringArray([String(TAKEN_FLAG)])
	it.hide_when_unavailable = false
	it.unavailable_thought_key = one_only_key
	it.use_sound = take_sound
	body.add_child(it)
	it.used.connect(func(_a: Node) -> void: _take(d, holder))


func _take(d: LPDream, holder: Node3D) -> void:
	if Story.has(TAKEN_FLAG):
		return
	LPDreams.take(d)
	Story.set_flag(TAKEN_FLAG, true)
	holder.visible = false
	for c: Node in holder.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).disabled = true
	var hud := get_tree().get_first_node_in_group(&"jh_hud") as JHHud
	if hud != null and d.take_key != &"":
		hud.show_thought(d.take_key, 4.0)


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
