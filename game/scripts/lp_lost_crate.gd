class_name LPLostCrate
extends Node3D
## Lost things to find on the way and at the shop (nights 1 to 4). The things whose dreams Haru has not seen
## (LPDreams.in_crate) are laid on the "Slot0..2" child markers, which sit in different places: on a crate in
## the back alley, on the recycling bins outside the shop, at the end of the till counter. Which thing lies
## where changes with the night. Each one guides Haru to it: a small glint of light, a faint sound of its
## own (a watch ticks, a radio hisses), and a thought the first time she comes near. Looking at one shows its
## tag; taking one home makes it tonight's dream. One a night.

## Physics layer of the use boxes (the interactor's ray).
@export_flags_3d_physics var use_layer: int = 4
@export var take_sound: AudioStream
## Shown when trying to take a second thing the same night.
@export var one_only_key: StringName = &"thought_dream_one_only"
## The faint sound each thing makes while it waits (dream id -> stream); `call_default` for the others.
@export var call_sounds: Dictionary = {}
@export var call_default: AudioStream
## Seconds between two calls of a short sound (a looping stream just plays).
@export var call_every: float = 2.6
@export var call_db: float = -20.0
## The thought when Haru first comes within `near_m` of a thing, one per slot.
@export var near_keys: Array[StringName] = []
@export var near_m: float = 6.0
## The thought on the walk out, the first time there is something to find tonight.
@export var intro_key: StringName = &""

const TAKEN_FLAG := &"dream_taken_tonight"

var _laid: Array[Dictionary] = []  # {holder, slot, light, sound, loops, near_done}
var _t: float = 0.0
var _player: Node3D


func _ready() -> void:
	if SaveSystem.loading:
		return
	_fill.call_deferred()


func _fill() -> void:
	var list := LPDreams.in_crate(LPGame.night())
	if LPDreams.taken() != null:
		Story.set_flag(TAKEN_FLAG, true)
	var slots: Array[Node3D] = []
	for c: Node in get_children():
		if c is Node3D and String(c.name).begins_with("Slot"):
			slots.append(c as Node3D)
	slots.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name) < String(b.name))
	if slots.is_empty():
		return
	for i in mini(list.size(), slots.size()):
		var k := (i + LPGame.night()) % slots.size()  # the same thing turns up somewhere else another night
		_lay(list[i], slots[k], k)
	if not _laid.is_empty() and not Story.has(TAKEN_FLAG) and intro_key != &"":
		_say(intro_key, 5.0)


func _process(delta: float) -> void:
	if _laid.is_empty():
		return
	_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	var taken := Story.has(TAKEN_FLAG)
	for e: Dictionary in _laid:
		var holder := e["holder"] as Node3D
		if not holder.visible:
			continue
		var light := e["light"] as OmniLight3D
		var snd := e["sound"] as AudioStreamPlayer3D
		if taken:
			# one is home with her: the others go quiet and wait for another night
			light.visible = false
			if snd != null and snd.playing:
				snd.stop()
			continue
		var slot: int = e["slot"]
		light.light_energy = 0.3 + 0.4 * (0.5 + 0.5 * sin(_t * 2.4 + float(slot)))
		if snd != null and not snd.playing:
			var loops: bool = e["loops"]
			if loops or fmod(_t + float(slot) * 0.7, call_every) < delta:
				snd.play()
		var near_done: bool = e["near_done"]
		if _player != null and not near_done:
			if _player.global_position.distance_to(holder.get_child(0).global_position) < near_m:
				e["near_done"] = true
				if slot < near_keys.size() and near_keys[slot] != &"":
					_say(near_keys[slot], 3.5)


func _lay(d: LPDream, slot: Node3D, k: int) -> void:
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
	bs.size = b.size + Vector3(0.12, 0.12, 0.12)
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
	# the glint: a small warm light just above it, breathing
	var light := OmniLight3D.new()
	light.name = "Glint"
	light.light_color = Color(1.0, 0.9, 0.7)
	light.omni_range = 1.1
	light.light_energy = 0.5
	holder.add_child(light)
	light.global_position = Vector3(b.get_center().x, b.end.y + 0.18, b.get_center().z)
	# its own faint sound
	var stream: AudioStream = call_sounds.get(String(d.id), call_default)
	var snd: AudioStreamPlayer3D = null
	var loops := false
	if stream != null:
		snd = AudioStreamPlayer3D.new()
		snd.name = "Call"
		snd.stream = stream
		snd.volume_db = call_db
		snd.unit_size = 1.6
		snd.max_distance = 14.0
		holder.add_child(snd)
		snd.global_position = b.get_center()
		loops = _is_loop(stream)
	_laid.append({"holder": holder, "slot": k, "light": light, "sound": snd, "loops": loops, "near_done": false})


func _take(d: LPDream, holder: Node3D) -> void:
	if Story.has(TAKEN_FLAG):
		return
	LPDreams.take(d)
	Story.set_flag(TAKEN_FLAG, true)
	holder.visible = false
	for c: Node in holder.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).disabled = true
	var snd := holder.get_node_or_null("Call") as AudioStreamPlayer3D
	if snd != null:
		snd.stop()
	if d.take_key != &"":
		_say(d.take_key, 4.0)


func _say(key: StringName, seconds: float) -> void:
	var hud := get_tree().get_first_node_in_group(&"jh_hud") as JHHud
	if hud != null:
		hud.show_thought(key, seconds)


static func _is_loop(s: AudioStream) -> bool:
	if s is AudioStreamWAV:
		return (s as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
	if s is AudioStreamOggVorbis:
		return (s as AudioStreamOggVorbis).loop
	return false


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
