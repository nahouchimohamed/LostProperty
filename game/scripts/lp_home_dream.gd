class_name LPHomeDream
extends Node3D
## Night 5 at home: the one lost thing Haru never chose is on her desk (she does not remember bringing it).
## Sitting down with it puts her to sleep: its owner's dream, then she wakes at the desk and goes to work.

@export_flags_3d_physics var use_layer: int = 4
@export var model_size_mul: float = 1.0
@export var prompt_key: StringName = &"prompt_home_dream"
@export var look_key: StringName = &"thought_home_dream"
@export var sit_sound: AudioStream


func _ready() -> void:
	if SaveSystem.loading:
		return
	_lay.call_deferred()


func _lay() -> void:
	if LPGame.night() < LPGame.LAST_NIGHT or Story.has(&"run_home_dream_done"):
		return
	var d := LPDreams.leftover()
	if d == null or d.model == null:
		return
	var m := d.model.instantiate() as Node3D
	m.rotation_degrees.y = d.model_yaw_deg
	add_child(m)
	var b := _bounds(m)
	var longest := maxf(b.size.x, maxf(b.size.y, b.size.z))
	m.scale = Vector3.ONE * (d.model_size * model_size_mul / maxf(longest, 0.0001))
	b = _bounds(m)
	m.global_position += global_position - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	b = _bounds(m)
	var body := StaticBody3D.new()
	body.collision_layer = use_layer
	body.collision_mask = 0
	add_child(body)
	body.global_position = b.get_center()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = b.size + Vector3(0.1, 0.1, 0.1)
	cs.shape = bs
	body.add_child(cs)
	var it := JHInteractable.new()
	it.name = "Sit"
	it.prompt_key = prompt_key
	it.translation_key = d.tag_key
	it.mode = JHInteractable.Mode.HOLD
	it.hold_time = 1.5
	it.use_sound = sit_sound
	body.add_child(it)
	it.used.connect(func(_a: Node) -> void: _sleep(d))
	var hud := get_tree().get_first_node_in_group(&"jh_hud") as JHHud
	if hud != null and look_key != &"":
		await get_tree().create_timer(6.0).timeout
		if is_inside_tree():
			hud.show_thought(look_key, 4.5)


func _sleep(d: LPDream) -> void:
	var p := get_tree().get_first_node_in_group(&"player")
	if p != null:
		p.set(&"controls_enabled", false)
	var hud := get_tree().get_first_node_in_group(&"jh_hud") as JHHud
	if hud != null:
		hud.fade_to(1.0, 2.0)
	await get_tree().create_timer(2.2).timeout
	if is_inside_tree():
		LPGame.home_dream(get_tree(), d)


func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var bb := mi.global_transform * mi.get_aabb()
		out = bb if first else out.merge(bb)
		first = false
	return out
