class_name LPDreamBinoculars
extends LPDreamLevel
## Dream "The Binoculars": Mori Kaito's last night on the old shrine path of Mt. Kagehara.
## Act 1 (the way up): his lantern burns down and is filled at the waymark lanterns (lighting one is also a
## checkpoint). From the first waymark on, something walks behind him: its steps come a moment after his. It is
## only there when he looks back, and every moment he looks it comes closer; when the lantern is low it closes
## in by itself; close enough and it has him. The binoculars (right mouse) show what the dark hides: the red
## charms of the old path, and things far off that are gone when he lowers them.
## Act 2 (the camp, the grove): the loop that brings him back, the grove where only the glass finds the charms.
## Act 3 (the keeper's storehouse and the womb path): the front steps have fallen; a board at the top (read
## through the glass) sends him round by the keeper's storehouse. Its dial lock is the day the girl went; inside,
## a phone rings (Kuroda, from a shop that is open all night), and the keeping ledger. Behind it the womb path:
## the wind puts his lantern out, only the glass sees, and the girl in the glass shows the way while the thing
## behind closes in. A side chamber of hanging tags holds his own (the kept tag). At the mouth, it is in front.
## The shrine: he puts the binoculars back and prays; then the thing runs, and so does he. At the bottom: the
## bus stop, and the binoculars on the chair. Normal ending: he looks back. True ending (the kept tag and at
## least 10 of the 14 lore entries found): he sees what is really waiting, puts the glass down, does not look
## back, and the Custodian takes it and ties the tag.

@export var waymark_paths: Array[NodePath] = []
@export var charm_paths: Array[NodePath] = []
@export var follower_path: NodePath
## The same figure far back down the path (Hachishaku-sama standing over the ferns, under the torii), now and then.
@export var follower_far_path: NodePath
@export var girl_path: NodePath
@export var ahead_path: NodePath
@export var girl_spots: NodePath
@export var lantern_light_path: NodePath
@export var grove_line: PackedVector2Array = PackedVector2Array()
@export var pole_lamp_model_path: NodePath
@export var pole_light_path: NodePath
@export var pole_spot_path: NodePath
@export var poster_label_path: NodePath
@export var bench_binoculars_path: NodePath
@export var bench_tag_path: NodePath
@export var camp_lamp_path: NodePath
@export var camp_lamp_light_path: NodePath
@export var camp_hat_path: NodePath
@export var camp_back_note_path: NodePath
@export var hut_path: NodePath
@export var east_block_path: NodePath
@export var altar_top: float = 0.0
@export var candle_light_path: NodePath
@export var altar_binoculars_path: NodePath
@export var ema_path: NodePath
@export_group("Act 3")
@export var far_sign_path: NodePath
@export var kura_door_path: NodePath
@export var kura_candle_path: NodePath
@export var kura_phone_path: NodePath
@export var crack_light_path: NodePath
@export var secret_tape_path: NodePath
@export var kept_tag_path: NodePath
@export var cust_glass_path: NodePath
@export var cust_keep_path: NodePath
@export var cust_real_path: NodePath
@export var held_binoculars_path: NodePath
@export var held_tag_path: NodePath
## The storehouse lock (the day the girl went: 11/03).
@export var code: PackedInt32Array = PackedInt32Array([1, 1, 0, 3])
@export var kura_rect: Rect2 = Rect2()
@export var cave_rect: Rect2 = Rect2()
## Lore entries needed (with the kept tag) for the true ending.
@export var true_lore_needed: int = 10
## The shrine terrace's height (the cave's exit climbs to it).
@export var plat_y: float = 3.0
@export_group("Sounds")
@export var follower_steps: Array[AudioStream] = []
@export var wood_steps: Array[AudioStream] = []
@export var breath_sound: AudioStream
@export var whisper_sound: AudioStream
@export var giggle_sound: AudioStream
@export var cry_sound: AudioStream
@export var chant_sound: AudioStream
@export var snap_sound: AudioStream
@export var clatter_sound: AudioStream
@export var knock_sound: AudioStream
@export var slam_sound: AudioStream
@export var sting_soft: AudioStream
@export var sting_hard: AudioStream
@export var hit_sound: AudioStream
@export var lamp_off_sound: AudioStream
@export var ignite_sound: AudioStream
@export var heart_sound: AudioStream
@export var scream_sound: AudioStream
@export var ring_sound: AudioStream
@export var dead_line_sound: AudioStream
@export var solved_sound: AudioStream
@export var click_sound: AudioStream
@export var dial_sound: AudioStream
@export var unlock_sound: AudioStream
@export var gust_sound: AudioStream
@export var paper_sound: AudioStream
@export var tape_static: AudioStream
@export var suzu_sound: AudioStream  # the shrine's bell rope, shaken by the wind as he comes up onto the platform
## Hachishaku-sama's voice: a low "po... po... po..." (clips picked at random).
@export var po_sounds: Array[AudioStream] = []
@export_group("Tuning")
## Seconds a full lantern burns.
@export var oil_seconds: float = 170.0
## How far behind it walks when the lantern burns well, and when it is low.
@export var rest_far: float = 15.0
@export var rest_near: float = 7.0
## Looking back: the moment allowed before it counts, how far it comes at once, and per second after.
@export var look_grace: float = 0.65
@export var look_jump: float = 1.6
@export var look_pull: float = 1.5
@export var catch_distance: float = 2.2
@export var chase_speed: float = 2.05
@export var chase_speed_far: float = 2.7
## In the womb path: how far behind it starts, and how fast it gains (metres per second, all the time).
@export var cave_rest: float = 9.5
@export var cave_gain: float = 0.055

enum Phase { TRAILHEAD, FOLLOWED, SHRINE, CHASE, BUS, END }

## How the one behind kills (core JHKillSequence): he is made to look back, the lantern goes out, it comes.
const KILL := preload("res://game/data/kills/binoculars_follower.tres")
var phase: Phase = Phase.TRAILHEAD
var oil: float = 0.62
var waymarks: Array[Node3D] = []
var lit: Array[bool] = []
var follower: Node3D
var girl: Node3D
var ahead: Node3D
var lantern: OmniLight3D
var bino: JHBinoculars
var lore: JHLoreReader
## the follower: how far behind (along the way he walked), and the way he walked
var dist: float = 15.0
var trail: PackedVector3Array = PackedVector3Array()
var move_dir: Vector3 = Vector3.FORWARD
var look_t: float = 0.0
var look_counted: bool = false
var ahead_t: float = 0.0
var _step_acc: float = 0.0
var _still_t: float = 0.0
var _extra_step_done: bool = true
var _last_pos: Vector3
var _breath: AudioStreamPlayer3D
var _heart: AudioStreamPlayer
var _vignette: ColorRect
var _vig_mat: ShaderMaterial
var _fired: Dictionary = {}
var _warned_low: int = 0
var _off_line_t: float = 0.0
var _whisper_cd: float = 0.0
## Hachishaku-sama: her head is up here under the hat (she is 2.4 m tall); where looking at her counts.
const HEAD_Y := 2.2
const LOOK_Y := 1.5
var follower_far: Node3D
var _po_cd: float = 9.0
var _far_cd: float = 55.0
var _far_seen_t: float = 0.0
var _far_armed: bool = false
var _lantern_flicker: float = 0.0
# the girl, seen through the binoculars (in the cave she shows the way and stays)
var girl_spot: String = ""
var girl_seen_t: float = 0.0
var girl_seen: bool = false
var girl_guide: bool = false
# the waymark that lights itself and goes out
var l2_trick: int = 0
var loop_started: bool = false
# the chase
var chase_trail: PackedVector3Array = PackedVector3Array()
var chase_s: float = 0.0
var chase_wait: float = 0.0
# the bus stop
var bus_t: float = 0.0
var bus_stage: int = 0
var bus_face_yaw: float = 0.0
var true_mode: bool = false
var _true_seen_t: float = 0.0
var _true_step_t: float = 0.0
# act 3
var digits: Array[int] = [0, 0, 0, 0]
var kura_open: bool = false
var lantern_out: bool = false
var cave_done: bool = false
var cave_t: float = 0.0
var _hold_t: float = 0.0
var _sign_t: float = 0.0
var _cust_t: float = 0.0
var _keep_t: float = 0.0
var _tape_t: float = 0.0
var cust_glass_state: int = 0  # 0 not yet out, 1 standing, 2 seen, 3 gone
var cust_keep_state: int = 0
var _ring: AudioStreamPlayer3D
var _glass_sight: OmniLight3D
var _moon: DirectionalLight3D
var _env: Environment
var _base_ambient: float = 0.07
## The goal now (shown again after a catch, after a checkpoint, and when the player has had no new goal for a while).
var _cur_obj: StringName = &""
var _obj_t: float = 0.0
const OBJ_REMIND := 75.0

const VIGNETTE := """
shader_type canvas_item;
uniform float strength = 0.0;
void fragment() {
	vec2 p = UV - 0.5;
	float d = length(p * vec2(1.6, 1.0));
	float v = smoothstep(0.75 - strength * 0.55, 0.95, d) * clamp(strength * 1.6, 0.0, 1.0);
	COLOR = vec4(0.05, 0.0, 0.0, v);
}
"""


# Small dense props (candlesticks, roots, vases, branches, plants) are 100k-200k triangles each; drawn again into
# the hand lantern's shadow cube they cost ~10 ms. Only the big shapes (trunks, walls, logs) cast its shadow.
func _cheap_shadows() -> void:
	for m: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var size := mi.get_aabb().size * mi.global_transform.basis.get_scale()
		var nm := String(mi.name)
		if maxf(size.x, maxf(size.y, size.z)) < 1.6 or nm.begins_with("root_cluster") or nm.begins_with("dry_branches"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ready() -> void:
	super._ready()
	get_viewport().mesh_lod_threshold = 2.0
	_cheap_shadows()
	for p: NodePath in waymark_paths:
		var w := get_node(p) as Node3D
		waymarks.append(w)
		lit.append(false)
	follower = get_node(follower_path) as Node3D
	follower_far = get_node_or_null(follower_far_path) as Node3D
	if follower_far != null:
		follower_far.visible = false
		for a: Node in follower_far.find_children("*", "AnimationPlayer", true, false):
			(a as AnimationPlayer).speed_scale = 0.0  # standing still, hands out
	girl = get_node(girl_path) as Node3D
	ahead = get_node_or_null(ahead_path) as Node3D
	lantern = get_node(lantern_light_path) as OmniLight3D
	bino = player.get_node_or_null("Binoculars") as JHBinoculars
	lore = get_node_or_null("LoreReader") as JHLoreReader
	if lore != null:
		lore.closed.connect(_on_lore_closed)
	follower.visible = false
	girl.visible = false
	for p: NodePath in [bench_binoculars_path, bench_tag_path, cust_glass_path, cust_keep_path, cust_real_path, held_binoculars_path, held_tag_path]:
		var n := _node(p)
		if n != null:
			n.visible = false
	var ht := _node(held_tag_path)
	if ht != null:
		var s := ht.get_parent().get_node_or_null(String(ht.name) + "_String") as Node3D
		if s != null:
			s.visible = false
	_breath = AudioStreamPlayer3D.new()
	_breath.stream = breath_sound
	_breath.bus = &"SFX"
	_breath.unit_size = 4.0
	_breath.volume_db = -60.0
	add_child(_breath)
	_heart = AudioStreamPlayer.new()
	_heart.stream = heart_sound
	_heart.bus = &"SFX"
	_heart.volume_db = -60.0
	add_child(_heart)
	_ring = AudioStreamPlayer3D.new()
	_ring.stream = ring_sound
	_ring.bus = &"SFX"
	_ring.unit_size = 5.0
	_ring.volume_db = -2.0
	add_child(_ring)
	_ring.finished.connect(func() -> void:
		if Story.has(&"bn_phone_ringing") and not Story.has(&"bn_phone_done"):
			_ring.play())
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = VIGNETTE
	_vig_mat = ShaderMaterial.new()
	_vig_mat.shader = sh
	_vignette.material = _vig_mat
	cl.add_child(_vignette)
	# what the old glass sees in the black of the womb path: a cold, faint light only while it is raised
	_glass_sight = OmniLight3D.new()
	_glass_sight.light_color = Color(0.62, 0.68, 0.82)
	_glass_sight.light_energy = 0.0
	_glass_sight.omni_range = 9.0
	_glass_sight.omni_attenuation = 1.2
	_glass_sight.light_cull_mask = 0xFFFFF & ~(1 << 9)
	player.camera.add_child(_glass_sight)
	_moon = get_node_or_null("Lights/Moon") as DirectionalLight3D
	var we := get_node_or_null("Env") as WorldEnvironment
	if we != null:
		_env = we.environment
		_base_ambient = _env.ambient_light_energy
	# the ambience loops
	for s: Node in get_node("Sounds").get_children():
		if s is AudioStreamPlayer:
			(s as AudioStreamPlayer).finished.connect((s as AudioStreamPlayer).play)
		elif s is AudioStreamPlayer3D:
			(s as AudioStreamPlayer3D).finished.connect((s as AudioStreamPlayer3D).play)
	_last_pos = player.global_position
	EventBus.event.connect(_on_event)


func _exit_tree() -> void:
	if get_viewport() != null:
		get_viewport().mesh_lod_threshold = 1.0


func _node(p: NodePath) -> Node3D:
	if p.is_empty():
		return null
	return get_node_or_null(p) as Node3D


func dream_ready() -> void:
	_cur_obj = first_objective
	checkpoint_reached.connect(func(_m: Node3D) -> void: _reshow_obj(3.5))
	await get_tree().create_timer(1.5).timeout
	hud.show_thought(&"binoculars_thought_start", 5.0)
	await get_tree().create_timer(6.5).timeout
	if phase == Phase.TRAILHEAD:
		hud.show_thought(&"binoculars_hint_binoculars", 6.0)


## Show a goal and remember it.
func _obj(key: StringName) -> void:
	_cur_obj = key
	_obj_t = 0.0
	hud.show_objective(key)


## Show the current goal again after `delay` seconds, unless it was just shown.
func _reshow_obj(delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if not _ended and _cur_obj != &"" and _obj_t > 5.0:
		_obj(_cur_obj)


func _once(id: String) -> bool:
	if _fired.has(id):
		return false
	_fired[id] = true
	return true


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## In the storehouse (once it is open): the thing behind does not come under its roof.
func _safe() -> bool:
	return kura_open and kura_rect.has_point(_flat(player.global_position))


func _in_cave() -> bool:
	return cave_rect.has_point(_flat(player.global_position)) and player.global_position.y < plat_y - 0.1


# ------------------------------------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if _ended:
		return
	_tick_cave(delta)
	_tick_lantern(delta)
	_obj_t += delta
	if _obj_t > OBJ_REMIND and _cur_obj != &"" and not _busy:
		_obj(_cur_obj)
	if _busy:
		_vig_mat.set_shader_parameter(&"strength", 0.0)
		return
	var pos := player.global_position
	var flat := Vector3(pos.x - _last_pos.x, 0, pos.z - _last_pos.z)
	var moved := flat.length()
	if moved > 0.002:
		move_dir = move_dir.lerp(flat.normalized(), clampf(moved * 0.9, 0.0, 1.0)).normalized()
	_last_pos = pos
	_record(pos)
	_hold_t = maxf(0.0, _hold_t - delta)
	match phase:
		Phase.FOLLOWED:
			if _hold_t <= 0.0:
				_tick_follower(delta, moved)
		Phase.CHASE:
			_tick_chase(delta)
		Phase.BUS:
			_tick_bus(delta)
	_tick_girl(delta)
	_tick_ahead(delta)
	_tick_l2()
	_tick_glass(delta)


func _tick_lantern(delta: float) -> void:
	if phase == Phase.BUS or phase == Phase.END:
		lantern.light_energy = lerpf(lantern.light_energy, 0.0, delta)
		return
	if lantern_out and not cave_done:
		oil = 0.0
		lantern.light_energy = 0.0
		return
	if (phase == Phase.FOLLOWED or phase == Phase.TRAILHEAD) and not _safe():
		oil = maxf(0.0, oil - delta / oil_seconds)
	var k := clampf(oil / 0.6, 0.0, 1.0)
	var energy := lerpf(0.45, 2.0, k)
	var rng_m := lerpf(4.0, 10.5, k)
	if oil < 0.18:
		_lantern_flicker -= delta
		if _lantern_flicker <= 0.0:
			_lantern_flicker = randf_range(0.05, 0.4)
			energy *= randf_range(0.2, 1.0)
	if oil <= 0.0:
		energy = 0.0
	lantern.light_energy = lerpf(lantern.light_energy, energy, clampf(delta * 10.0, 0.0, 1.0))
	lantern.omni_range = rng_m
	if oil < 0.3 and _warned_low == 0:
		_warned_low = 1
		hud.show_thought(&"binoculars_thought_oil_low", 4.0)
	elif oil < 0.1 and _warned_low == 1:
		_warned_low = 2
		hud.show_thought(&"binoculars_thought_oil_out", 4.0)
	elif oil > 0.4:
		_warned_low = 0


func _record(pos: Vector3) -> void:
	var p := Vector3(pos.x, pos.y, pos.z)
	if trail.is_empty() or trail[trail.size() - 1].distance_to(p) > 0.35:
		trail.append(p)
		if trail.size() > 420:
			trail.remove_at(0)
	if phase == Phase.CHASE and (chase_trail.is_empty() or chase_trail[chase_trail.size() - 1].distance_to(p) > 0.35):
		chase_trail.append(p)


## The point `d` metres back along the way he came (null when he has not walked that far yet).
func _behind_point(d: float) -> Variant:
	if trail.size() < 2:
		return null
	var left := d - player.global_position.distance_to(trail[trail.size() - 1])
	if left <= 0.0:
		return trail[trail.size() - 1]
	var i := trail.size() - 1
	while i > 0:
		var seg := trail[i].distance_to(trail[i - 1])
		if seg >= left:
			return trail[i].lerp(trail[i - 1], left / maxf(seg, 0.001))
		left -= seg
		i -= 1
	return null


func _looking_at(p: Vector3, cone_deg: float) -> bool:
	var cam := player.camera
	var to := (p - cam.global_position).normalized()
	return (-cam.global_basis.z).dot(to) > cos(deg_to_rad(cone_deg))


# ------------------------------------------------------------------------------------------------ the one behind

func _rest_distance() -> float:
	var r := lerpf(rest_near, rest_far, clampf(oil / 0.35, 0.0, 1.0))
	# off the line in the grove it walks closer
	if _in_grove() and _grove_off() > 4.5:
		r = minf(r, 6.5)
	# in the womb path it gains on him all the time
	if lantern_out and not cave_done:
		r = cave_rest - cave_t * cave_gain
	return r


func _in_grove() -> bool:
	var p := player.global_position
	return p.x > -4.0 and p.x < 24.0 and p.z < -172.0 and p.z > -212.0


func _grove_off() -> float:
	var p := Vector2(player.global_position.x, player.global_position.z)
	var best := 1e9
	for i in grove_line.size() - 1:
		var a := grove_line[i]
		var b := grove_line[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best


func _calm_follower() -> void:
	follower.visible = false
	_hide_far()
	if _breath.playing:
		_breath.stop()
	if _heart.playing:
		_heart.stop()
	_vig_mat.set_shader_parameter(&"strength", 0.0)


func _tick_follower(delta: float, moved: float) -> void:
	if _safe():
		# under the storehouse roof: it waits outside; when he leaves it is behind him again
		_calm_follower()
		trail = PackedVector3Array([player.global_position])
		dist = maxf(dist, cave_rest if lantern_out else rest_far)
		look_t = 0.0
		return
	if lantern_out and not cave_done:
		cave_t += delta
	var bp: Variant = _behind_point(dist)
	var pos := player.global_position
	var looking := false
	var closeness := clampf(1.0 - (dist - catch_distance) / (rest_far - catch_distance), 0.0, 1.0)
	if bp != null:
		var at: Vector3 = bp
		var behind := move_dir.dot(Vector3(at.x - pos.x, 0, at.z - pos.z)) < 0.5
		if not behind:
			# he turned and walks back the way he came: it goes round behind him again
			trail = PackedVector3Array([trail[trail.size() - 1]])
			follower.visible = false
		else:
			follower.global_position = at
			var to := Vector3(pos.x - at.x, 0, pos.z - at.z)
			if to.length() > 0.01:
				follower.rotation.y = atan2(to.x, to.z)
			var head := at + Vector3(0, LOOK_Y, 0)
			follower.visible = _looking_at(head, 62.0)
			looking = _looking_at(head, 44.0)
			_breath.global_position = at + Vector3(0, HEAD_Y, 0)
	else:
		follower.visible = false
	if looking:
		look_t += delta
		if look_t > look_grace:
			if not look_counted:
				look_counted = true
				dist -= look_jump
				_play_at(sting_soft, player.global_position + move_dir * -3.0 + Vector3(0, 1.5, 0), -6.0)
				if _once("first_look"):
					hud.show_thought(&"binoculars_thought_first_look", 4.0)
			dist -= look_pull * delta
	else:
		look_t = 0.0
		look_counted = false
		var rest := _rest_distance()
		dist = move_toward(dist, rest, (0.35 if dist < rest else 0.8) * delta)
	if oil <= 0.0 and not lantern_out:
		dist -= 0.45 * delta
	# off the line in the grove: whispers
	_whisper_cd -= delta
	if _in_grove() and _grove_off() > 4.5:
		_off_line_t += delta
		if _off_line_t > 4.0 and _whisper_cd <= 0.0:
			_whisper_cd = 9.0
			_play_at(whisper_sound, pos - move_dir * 2.5 + Vector3(0, 1.5, 0), -10.0)
			if _once("grove_lost"):
				hud.show_thought(&"binoculars_thought_grove_lost", 4.0)
	else:
		_off_line_t = 0.0
	if (oil < 0.12 or (lantern_out and dist < 5.0)) and _whisper_cd <= 0.0 and _once("name_" + str(floori(Time.get_ticks_msec() / 20000.0))):
		_whisper_cd = 12.0
		_play_at(whisper_sound, pos - move_dir * 1.2 + Vector3(0, 1.6, 0), -6.0)
		hud.show_thought(&"binoculars_thought_name", 3.5)
	_tick_po(delta, closeness)
	_tick_far(delta)
	# its steps: one for each of his, a moment late; one more after he stops
	if moved > 0.0005:
		_step_acc += moved
		_still_t = 0.0
		_extra_step_done = false
		if _step_acc > 0.62:
			_step_acc = 0.0
			_follower_step(0.24)
	else:
		_still_t += delta
		if _still_t > 0.55 and not _extra_step_done:
			_extra_step_done = true
			_follower_step(0.0)
	# breathing when close, the heart, the dark at the edges
	var near_k := clampf(1.0 - (dist - catch_distance) / 5.0, 0.0, 1.0)
	_breath.volume_db = lerpf(-40.0, -4.0, near_k)
	if near_k > 0.0 and not _breath.playing:
		_breath.play()
	elif near_k <= 0.0 and _breath.playing:
		_breath.stop()
	_heart.volume_db = lerpf(-40.0, -6.0, closeness)
	if closeness > 0.35 and not _heart.playing:
		_heart.play()
	elif closeness <= 0.2 and _heart.playing:
		_heart.stop()
	_vig_mat.set_shader_parameter(&"strength", closeness * (1.3 if looking else 0.8))
	if dist <= catch_distance:
		var bp2: Variant = _behind_point(maxf(dist, 1.0))
		var c: Vector3 = bp2 if bp2 != null else player.global_position - move_dir * 1.2
		follower.global_position = c
		follower.visible = true
		catch_by(follower, KILL)


func _follower_step(delay: float) -> void:
	if follower_steps.is_empty():
		return
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if (phase != Phase.FOLLOWED and phase != Phase.BUS) or _safe():
		return
	var bp: Variant = _behind_point(dist)
	var at: Vector3 = bp if bp != null else player.global_position - move_dir * dist
	var db := lerpf(-6.0, -24.0, clampf((dist - 2.0) / 14.0, 0.0, 1.0))
	_play_at(follower_steps.pick_random(), at + Vector3(0, 0.1, 0), db, 0.85)


# ------------------------------------------------------------------------------------------------ glimpses

func _place_girl(spot: String, guide: bool = false) -> void:
	var m := get_node(girl_spots).get_node_or_null(spot) as Node3D
	if m == null:
		return
	girl_spot = spot
	girl_seen = false
	girl_seen_t = 0.0
	girl_guide = guide
	girl.global_position = m.global_position
	girl.visible = true


func _tick_girl(delta: float) -> void:
	if not girl.visible:
		return
	var to := player.global_position - girl.global_position
	girl.rotation.y = atan2(to.x, to.z)
	var head := girl.global_position + Vector3(0, 1.15, 0)
	if girl_guide:
		# in the womb path she stays where she shows the way; too close and she is gone into the dark
		if Vector2(to.x, to.z).length() < 1.7:
			girl.visible = false
			_play_at(giggle_sound, head, -16.0, 1.1)
		elif bino != null and bino.is_seeing(head, 10.0) and _once("cave_girl"):
			hud.show_thought(&"binoculars_thought_cave_girl", 4.0)
			_obj(&"binoculars_obj_cave_girl")
		return
	if bino != null and bino.is_seeing(head, 8.0):
		girl_seen_t += delta
		if girl_seen_t > 0.45 and not girl_seen:
			girl_seen = true
			if girl_spot == "GroveNear":
				_play_at(sting_hard, player.global_position + Vector3(0, 1.6, 0), -4.0)
				girl.visible = false
				hud.show_thought(&"binoculars_thought_girl_near", 3.5)
				return
			_play_at(sting_soft, player.global_position + Vector3(0, 1.6, 0), -14.0)
			if _once("girl_first"):
				hud.show_thought(&"binoculars_thought_girl", 4.0)
	if girl_seen and (bino == null or not bino.is_raised()):
		# lowered: she is gone; in the grove she comes back closer
		girl.visible = false
		if girl_spot == "Grove":
			_place_girl.call_deferred("GroveNear")


func _tick_ahead(delta: float) -> void:
	if ahead == null or not ahead.visible:
		return
	if bino != null and bino.is_seeing(ahead.global_position + Vector3(0, 1.3, 0), 8.0):
		ahead_t += delta
		if ahead_t > 0.5 and _once("ahead_seen"):
			_play_at(follower_steps.pick_random() if not follower_steps.is_empty() else null, player.global_position - move_dir * 1.5, -2.0, 0.8)
			hud.show_thought(&"binoculars_thought_ahead", 4.0)
	elif _fired.has("ahead_seen") and (bino == null or not bino.is_raised()):
		ahead.visible = false


func _tick_l2() -> void:
	if l2_trick != 1 or waymarks.size() < 3:
		return
	if player.global_position.distance_to(waymarks[2].global_position) < 7.0 \
			or player.global_position.distance_to((waymarks[2].get_node("Lantern") as Node3D).global_position) < 7.0:
		l2_trick = 2
		var l := waymarks[2].get_node("Light") as OmniLight3D
		var tw := create_tween()
		tw.tween_property(l, "light_energy", 0.0, 0.25)
		_play_at(lamp_off_sound, l.global_position, -8.0)
		hud.show_thought(&"binoculars_thought_l2_out", 3.5)


## Things only the glass shows: the board at the top of the fallen steps, the Custodian (twice), the tape.
func _tick_glass(delta: float) -> void:
	if bino == null:
		return
	var pos := player.global_position
	# the board at the top of the steps
	var sign := _node(far_sign_path)
	if sign != null and not _fired.has("far_sign") and _fired.has("steps") and pos.distance_to(sign.global_position) < 24.0:
		if bino.is_seeing(sign.global_position, 4.5):
			_sign_t += delta
			if _sign_t > 0.6:
				_fired["far_sign"] = true
				hud.show_thought(&"binoculars_thought_far_sign", 7.0)
				_obj(&"binoculars_obj_kura")
		else:
			_sign_t = 0.0
	# the Custodian at the top of the steps
	var ca := _node(cust_glass_path)
	if ca != null and cust_glass_state == 1:
		if bino.is_seeing(ca.global_position + Vector3(0, 1.6, 0), 6.0):
			_cust_t += delta
			if _cust_t > 0.5:
				cust_glass_state = 2
				_play_at(sting_soft, pos + Vector3(0, 1.6, 0), -8.0)
				if phase != Phase.BUS:
					hud.show_thought(&"binoculars_thought_upper_cust", 4.5)
		else:
			_cust_t = 0.0
	elif ca != null and cust_glass_state == 2 and not bino.is_raised() and phase != Phase.BUS:
		cust_glass_state = 3
		ca.visible = false
		_after_cust_glass()
	# the Custodian among the tags in the keeping place
	var cb := _node(cust_keep_path)
	if cb != null and cust_keep_state == 1:
		if bino.is_seeing(cb.global_position + Vector3(0, 1.5, 0), 7.0):
			_keep_t += delta
			if _keep_t > 0.45:
				cust_keep_state = 2
				_play_at(sting_hard, pos + Vector3(0, 1.6, 0), -9.0)
				hud.show_thought(&"binoculars_thought_keep_cust", 5.0)
		else:
			_keep_t = 0.0
	elif cb != null and cust_keep_state == 2 and not bino.is_raised():
		cust_keep_state = 3
		cb.visible = false
	# the tape on the ledge: once the glass has found it, it is there for the eye too
	var tape := _node(secret_tape_path)
	if tape != null and not Story.has(&"bn_tape_seen") and pos.distance_to(tape.global_position) < 6.0:
		if bino.is_seeing(tape.global_position, 7.0):
			_tape_t += delta
			if _tape_t > 0.4:
				Story.set_flag(&"bn_tape_seen", true)
				for m: Node in tape.find_children("*", "MeshInstance3D", true, false):
					(m as MeshInstance3D).layers = 1
				hud.show_thought(&"binoculars_thought_secret_seen", 4.0)
		else:
			_tape_t = 0.0


func _after_cust_glass() -> void:
	await get_tree().create_timer(1.0).timeout
	hud.show_thought(&"binoculars_thought_upper_cust2", 4.5)


# ------------------------------------------------------------------------------------------------ the womb path

func _tick_cave(delta: float) -> void:
	var inside := _in_cave() and not cave_done and phase == Phase.FOLLOWED
	if inside and not lantern_out and not _busy:
		_blow_out()
	elif lantern_out and not cave_done and not _busy:
		if _safe():
			# back under the storehouse roof: the candle lights the lantern again
			lantern_out = false
			oil = maxf(oil, 0.75)
			girl.visible = false
			girl_guide = false
		elif not _in_cave() and player.global_position.y > plat_y - 0.3 and _once("cave_mouth"):
			_cave_exit()  # out onto the platform without passing the mouth zone
	var up := inside and lantern_out and bino != null and bino.is_raised()
	_glass_sight.light_energy = move_toward(_glass_sight.light_energy, 0.95 if up else 0.0, delta * 4.0)
	if _moon != null:
		_moon.light_energy = 0.0 if inside else 0.06
	if _env != null:
		_env.ambient_light_energy = _base_ambient * (0.3 if inside else 1.0)


func _blow_out() -> void:
	lantern_out = true
	oil = 0.0
	cave_t = 0.0
	dist = minf(maxf(dist, cave_rest), cave_rest)
	_play_at(gust_sound, player.global_position + Vector3(0, 1.6, -1.0), -2.0, 1.2)
	_play_at(lamp_off_sound, lantern.global_position, -10.0)
	_ring.stop()
	_place_girl("CaveJ1", true)
	_fired.erase("cave_j2")
	_fired.erase("cave_j3")
	hud.show_thought(&"binoculars_thought_cave_out", 4.0)
	if _once("cave_out"):
		await get_tree().create_timer(4.5).timeout
		hud.show_thought(&"binoculars_hint_cave", 7.0)


## At the mouth of the womb path it is in front of him, close enough to touch; then gone, and the wind drops.
func _cave_exit() -> void:
	cave_done = true
	girl.visible = false
	girl_guide = false
	_hold_t = 2.4
	var face := player.global_position + Vector3(1.25, 0.0, 0.0)
	face.y = maxf(player.global_position.y, 1.0)
	follower.global_position = face
	follower.rotation.y = atan2(-1.0, 0.0)
	follower.visible = true
	var anim := follower.get_node_or_null("Animator") as JHCreatureAnimator
	if anim != null:
		anim.play_once(&"Scream")
	player.look_toward(face + Vector3(0, HEAD_Y, 0), 0.12)
	_po(face + Vector3(0, HEAD_Y, 0), 0.0)
	JHJumpscare.hit(self, [scream_sound, hit_sound] as Array[AudioStream], 3.0, 0.7)
	await get_tree().create_timer(0.9).timeout
	follower.visible = false
	trail = PackedVector3Array([player.global_position])
	dist = rest_far
	cave_t = 0.0
	hud.show_thought(&"binoculars_thought_exit_front", 3.5)
	await get_tree().create_timer(3.0).timeout
	lantern_out = false
	oil = 1.0
	_play_at(ignite_sound, lantern.global_position, -6.0)
	hud.show_thought(&"binoculars_thought_relit", 3.5)
	var m := get_node(checkpoints_root).get_node_or_null("Platform") as Node3D
	if m != null and m != checkpoint:
		checkpoint = m
		checkpoint_reached.emit(m)


# ------------------------------------------------------------------------------------------------ events

func _on_event(id: StringName, _d: Dictionary) -> void:
	var s := String(id)
	if s.begins_with("bino_lantern:"):
		_light_waymark(int(s.get_slice(":", 1)))
		return
	if s.begins_with("bn_dial:"):
		_turn_dial(int(s.get_slice(":", 1)))
		return
	match s:
		"zone_enter:bino_forest":
			if _once("forest"):
				_pole_dies()
		"zone_enter:bino_branch":
			if _once("branch"):
				_play_at(snap_sound, player.global_position + Vector3(-7, 0.5, -3), 0.0)
		"zone_enter:bino_j1":
			if _once("j1"):
				_runner()
				_place_girl("J1")
				_obj(&"binoculars_obj_charms")
		"zone_enter:bino_d1":
			if _once("d1"):
				_play_at(giggle_sound, Vector3(-25.0, 1.0, -96.0), -6.0)
		"zone_enter:bino_fallen":
			if _once("fallen"):
				hud.show_thought(&"binoculars_thought_fallen", 4.0)
				_obj(&"binoculars_obj_detour")
		"zone_enter:bino_bank":
			if _once("bank"):
				_play_at(cry_sound, Vector3(-12.0, 0.0, -127.0), -4.0)
				_place_girl("Bank")
		"zone_enter:bino_bridge":
			if _once("bridge"):
				_bridge_steps()
		"zone_enter:bino_l2_view":
			if _once("l2_view") and not lit[2]:
				l2_trick = 1
				var l := waymarks[2].get_node("Light") as OmniLight3D
				l.light_energy = 1.1
		"zone_enter:bino_camp":
			if _once("camp"):
				_obj(&"binoculars_obj_camp")
		"zone_enter:bino_loop_far":
			loop_started = true
		"zone_enter:bino_loop_back":
			if loop_started and _once("loop_back"):
				_camp_changed()
		"zone_enter:bino_grove":
			if _once("grove"):
				_obj(&"binoculars_obj_grove")
				hud.show_thought(&"binoculars_hint_grove", 5.0)
				_place_girl("Grove")
		"zone_enter:bino_upper":
			if _once("upper"):
				_obj(&"binoculars_obj_shrine")
				_play_at(chant_sound, Vector3(0, 4.0, -268.0), -10.0)
				var ca := _node(cust_glass_path)
				if ca != null and cust_glass_state == 0:
					cust_glass_state = 1
					ca.visible = true
		"zone_enter:bino_hut":
			if _once("hut"):
				_place_girl("Hut")
		"zone_enter:bino_steps":
			if _once("steps"):
				_steps_blocked()
		"zone_enter:bn_kura_front":
			if not kura_open and _once("kura_front"):
				hud.show_thought(&"binoculars_thought_kura_locked", 4.0)
				if not _fired.has("far_sign"):
					_fired["far_sign"] = true  # he has found it without the board
		"zone_enter:bn_kura_in":
			if kura_open and _once("kura_in"):
				_enter_kura()
		"zone_enter:bn_cave_j2":
			if lantern_out and _once("cave_j2"):
				cave_t = 0.0
				_place_girl("CaveJ2", true)
				hud.show_thought(&"binoculars_thought_crack", 3.5)
		"zone_enter:bn_cave_d1":
			if _once("cave_d1"):
				hud.show_thought(&"binoculars_thought_shoes", 4.5)
				_play_at(giggle_sound, Vector3(-29.0, 1.0, -253.0), -10.0, 0.9)
		"zone_enter:bn_cave_d2":
			if _once("cave_d2"):
				_dead_tags()
		"zone_enter:bn_cave_j3":
			if lantern_out and _once("cave_j3"):
				_place_girl("CaveJ3", true)
				await get_tree().create_timer(4.0).timeout
				hud.show_thought(&"binoculars_thought_ribbon", 4.0)
		"zone_enter:bn_keep":
			var cb := _node(cust_keep_path)
			if cb != null and cust_keep_state == 0:
				cust_keep_state = 1
				cb.visible = true
				_play_at(paper_sound, player.global_position + Vector3(-2.0, 2.0, 0), -6.0, 0.7)
				hud.show_thought(&"binoculars_thought_tags_dead", 3.5)
		"zone_enter:bn_cave_ramp":
			if girl_guide:
				girl.visible = false
				girl_guide = false
		"zone_enter:bn_cave_mouth":
			if lantern_out and not cave_done and _once("cave_mouth"):
				_cave_exit()
		"zone_enter:bino_platform":
			if _once("platform"):
				_play_at(suzu_sound, Vector3(0, 3.6, -265.4), -8.0)
				_ema_clatter()
				_obj(&"binoculars_obj_return")
				_place_girl("Shrine")
		"zone_enter:bino_chase_mid":
			if phase == Phase.CHASE and _once("chase_mid"):
				_play_at(snap_sound, player.global_position + Vector3(3, 0.5, 2), 0.0)
		"zone_enter:bino_chase_end":
			if phase == Phase.CHASE:
				_reach_bottom()
		"bino_return":
			_return_binoculars()
		"bino_pray":
			_pray()
		"bino_bench":
			_bench()
		"bn_phone":
			_answer_phone()
		"bn_secret":
			_play_secret()
		"bn_put":
			_true_put()


func _on_lore_closed(id: StringName) -> void:
	match String(id):
		"bn_diary":
			if _once("knock"):
				var hut := _node(hut_path)
				await get_tree().create_timer(1.2).timeout
				for i in 3:
					_play_at(knock_sound, (hut.global_position if hut != null else player.global_position) + Vector3(0, 1.2, 0), 2.0)
					await get_tree().create_timer(0.9).timeout
		"bn_rec3":
			if _once("rec3_after"):
				hud.show_thought(&"binoculars_thought_rec3", 5.0)
		"bn_poster":
			if phase == Phase.BUS and _once("poster_end"):
				_play_at(sting_soft, player.global_position + Vector3(0, 1.5, 0), -8.0)
		"binoculars_kept":
			if _once("kept_after"):
				hud.show_thought(&"binoculars_thought_kept", 4.5)
				_play_at(whisper_sound, player.global_position - player.global_basis.z * -1.5 + Vector3(0, 1.6, 0), -12.0)
		"bn_ledger":
			if _once("ledger_after") and not Story.has(&"bn_phone_done"):
				_obj(&"binoculars_obj_cave")


func _light_waymark(i: int) -> void:
	if i < 0 or i >= waymarks.size() or phase == Phase.CHASE or phase == Phase.BUS:
		return
	var w := waymarks[i]
	oil = 1.0
	_play_at(ignite_sound, w.global_position + Vector3(0, 0.6, 0), -4.0)
	var l := w.get_node("Light") as OmniLight3D
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 1.15, 0.6)
	if i == 2:
		l2_trick = 2
	if lit[i]:
		hud.show_thought(&"binoculars_thought_refill", 2.5)
		return
	lit[i] = true
	if w.has_meta(&"checkpoint"):
		var m := get_node(checkpoints_root).get_node_or_null(String(w.get_meta(&"checkpoint"))) as Node3D
		if m != null and m != checkpoint:
			checkpoint = m
			checkpoint_reached.emit(m)
			hud.show_thought(&"binoculars_thought_checkpoint", 3.0)
	if i == 0 and phase == Phase.TRAILHEAD:
		_start_following()


func _start_following() -> void:
	await get_tree().create_timer(2.5).timeout
	phase = Phase.FOLLOWED
	dist = rest_far
	trail = PackedVector3Array([player.global_position])
	_play_at(whisper_sound, player.global_position - move_dir * 3.0 + Vector3(0, 1.5, 0), -12.0)
	await get_tree().create_timer(4.0).timeout
	hud.show_thought(&"binoculars_thought_steps_behind", 5.0)
	await get_tree().create_timer(5.5).timeout
	_obj(&"binoculars_obj_dont_look")
	hud.show_thought(&"binoculars_hint_dont_look", 6.0)


func _pole_dies() -> void:
	var pl := _node(pole_light_path) as OmniLight3D
	var sp := _node(pole_spot_path) as SpotLight3D
	for k in 5:
		await get_tree().create_timer(randf_range(0.06, 0.25)).timeout
		var on := k % 2 == 1
		if pl != null:
			pl.light_energy = 1.4 if on else 0.0
		if sp != null:
			sp.light_energy = 2.0 if on else 0.0
	if pl != null:
		pl.light_energy = 0.0
		_play_at(lamp_off_sound, pl.global_position, -6.0)
	if sp != null:
		sp.light_energy = 0.0
	hud.show_thought(&"binoculars_thought_pole", 3.5)


## Someone running through the trees to the right, crossing behind him.
func _runner() -> void:
	var from := Vector3(16.0, 0.2, -52.0)
	var to := Vector3(-12.0, 0.2, -70.0)
	for k in 9:
		_play_at(follower_steps.pick_random() if not follower_steps.is_empty() else null, from.lerp(to, k / 8.0), -2.0, 1.15)
		await get_tree().create_timer(0.3).timeout


func _bridge_steps() -> void:
	await get_tree().create_timer(1.0).timeout
	for k in 4:
		if wood_steps.is_empty():
			break
		var at := Vector3(18.0, 0.1, minf(player.global_position.z + 3.0, -116.8))
		_play_at(wood_steps.pick_random(), at, -6.0, 0.9)
		await get_tree().create_timer(0.62).timeout


func _camp_changed() -> void:
	var ll := _node(camp_lamp_light_path) as OmniLight3D
	if ll != null:
		ll.light_energy = 0.9
	var hat := _node(camp_hat_path)
	var lamp := _node(camp_lamp_path)
	if hat != null and lamp != null:
		hat.global_position = Vector3(1.6, hat.global_position.y, -153.2)
		hat.rotation.y += 2.2
	var back := _node(camp_back_note_path)
	if back != null:
		back.visible = true
	_play_at(sting_soft, player.global_position + Vector3(0, 1.5, 0), -6.0)
	hud.show_thought(&"binoculars_thought_loop", 5.0)


func _ema_clatter() -> void:
	var ema := _node(ema_path)
	var at := ema.global_position if ema != null else player.global_position
	for k in 6:
		if ema != null and ema.get_child_count() > 0:
			at = (ema.get_child(randi() % ema.get_child_count()) as Node3D).global_position
		_play_at(clatter_sound, at, -6.0, randf_range(0.9, 1.2))
		await get_tree().create_timer(randf_range(0.08, 0.3)).timeout


# ------------------------------------------------------------------------------------------------ act 3

func _steps_blocked() -> void:
	hud.show_thought(&"binoculars_thought_steps", 4.5)
	await get_tree().create_timer(5.0).timeout
	if not _fired.has("far_sign"):
		hud.show_thought(&"binoculars_hint_far", 6.0)
	await get_tree().create_timer(30.0).timeout
	if not _fired.has("far_sign") and not kura_open:
		# fair play: whoever cannot read it still gets where to go
		_fired["far_sign"] = true
		_obj(&"binoculars_obj_kura")


func _turn_dial(i: int) -> void:
	if kura_open or i < 0 or i >= 4:
		return
	digits[i] = (digits[i] + 1) % 10
	var door := _node(kura_door_path)
	var lab := door.get_node_or_null("Dial%d" % i) as Label3D if door != null else null
	if lab != null:
		lab.text = str(digits[i])
	if _once("dial_hint"):
		hud.show_thought(&"binoculars_thought_dial_hint", 4.0)
	for k in 4:
		if digits[k] != code[k]:
			return
	_unlock_kura()


func _unlock_kura() -> void:
	kura_open = true
	Story.set_flag(&"bn_kura_open", true)
	var door := _node(kura_door_path)
	_play_at(solved_sound, door.global_position + Vector3(0.5, 1.2, 0.3) if door != null else player.global_position, -6.0)
	await get_tree().create_timer(0.5).timeout
	if door != null:
		_play_at(unlock_sound, door.global_position + Vector3(0.5, 1.2, 0), -2.0)
		var tw := create_tween()
		tw.tween_property(door, "rotation:y", door.rotation.y + deg_to_rad(96.0), 1.6).set_trans(Tween.TRANS_SINE)
	hud.show_thought(&"binoculars_thought_kura_open", 3.5)
	_obj(&"binoculars_obj_kura_in")
	var ca := _node(cust_glass_path)
	if ca != null and cust_glass_state < 3:
		cust_glass_state = 3
		ca.visible = false


func _enter_kura() -> void:
	hud.show_thought(&"binoculars_thought_kura_in", 4.0)
	await get_tree().create_timer(5.5).timeout
	hud.show_thought(&"binoculars_thought_kura_things", 4.5)
	await get_tree().create_timer(5.0).timeout
	if lantern_out:
		return
	# it rings: a 1970s phone, here, now
	var ph := _node(kura_phone_path)
	if ph != null:
		_ring.global_position = aabb_centre(ph)
	Story.set_flag(&"bn_phone_ringing", true)
	_ring.play()
	hud.show_thought(&"binoculars_thought_phone_ring", 3.5)
	await get_tree().create_timer(25.0).timeout
	if not Story.has(&"bn_phone_done"):
		_obj(&"binoculars_obj_cave")


func aabb_centre(n: Node3D) -> Vector3:
	var best := n.global_position
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		return mi.global_transform * mi.get_aabb().get_center()
	return best


func _answer_phone() -> void:
	_ring.stop()
	Story.set_flag(&"bn_phone_done", true)
	Story.set_flag(&"bn_phone_ringing", false)
	var keys: Array[StringName] = [&"binoculars_phone_1", &"binoculars_phone_2", &"binoculars_phone_3", &"binoculars_phone_4"]
	var total := 0.0
	for k: StringName in keys:
		var l := JHDialogueLine.new()
		l.style = JHDialogueLine.Style.PHONE
		l.speaker_key = &"speaker_kuroda"
		l.text_key = k
		l.show_japanese = true
		l.duration = 4.2
		l.delay_before = 0.6 if total == 0.0 else 0.2
		hud.queue_line(l)
		total += l.duration + l.delay_before
	await get_tree().create_timer(total + 0.6).timeout
	var ph := _node(kura_phone_path)
	_play_at(dead_line_sound, aabb_centre(ph) if ph != null else player.global_position, -8.0)
	await get_tree().create_timer(1.5).timeout
	hud.show_thought(&"binoculars_thought_phone_dead", 4.5)
	_obj(&"binoculars_obj_cave")


func _dead_tags() -> void:
	hud.show_thought(&"binoculars_thought_tags_dead", 3.5)
	for k in 5:
		_play_at(paper_sound, player.global_position + Vector3(randf_range(-0.8, 0.8), 2.0, randf_range(-3.0, -1.0)), -10.0, randf_range(0.6, 0.9))
		await get_tree().create_timer(randf_range(0.15, 0.4)).timeout
	await get_tree().create_timer(2.0).timeout
	_play_at(whisper_sound, player.global_position + player.global_basis.z * 1.0 + Vector3(0, 1.4, 0), -3.0, 1.25)
	hud.show_thought(&"binoculars_thought_whisper_back", 4.0)


## The tape on the ledge: a young woman's voice, from somewhere that has not happened yet.
func _play_secret() -> void:
	var tape := _node(secret_tape_path)
	var st := AudioStreamPlayer3D.new()
	st.stream = tape_static
	st.bus = &"SFX"
	st.volume_db = -22.0
	st.unit_size = 3.0
	add_child(st)
	st.global_position = tape.global_position if tape != null else player.global_position
	st.play()
	var total := 0.0
	for i in 5:
		var l := JHDialogueLine.new()
		l.style = JHDialogueLine.Style.SPEECH
		l.speaker_key = &"binoculars_speaker_tape"
		l.text_key = StringName("binoculars_secret_%d" % (i + 1))
		l.show_japanese = true
		l.duration = 4.0 if i > 0 else 2.6
		l.delay_before = 0.8 if i == 0 else 0.3
		hud.queue_line(l)
		total += l.duration + l.delay_before
	await get_tree().create_timer(total + 0.5).timeout
	st.stop()
	st.queue_free()
	hud.show_thought(&"binoculars_thought_secret_after", 4.0)


# ------------------------------------------------------------------------------------------------ the shrine

func _return_binoculars() -> void:
	phase = Phase.SHRINE
	follower.visible = false
	_hide_far()
	_breath.stop()
	_heart.stop()
	_vig_mat.set_shader_parameter(&"strength", 0.0)
	girl.visible = false
	girl_guide = false
	lantern_out = false
	cave_done = true
	if bino != null:
		bino.usable = false
	var b := _node(altar_binoculars_path)
	if b != null:
		b.visible = true
	oil = maxf(oil, 0.8)
	await get_tree().create_timer(1.0).timeout
	hud.show_thought(&"binoculars_thought_returned", 5.0)
	_obj(&"binoculars_obj_pray")


func _pray() -> void:
	player.controls_enabled = false
	# silence: the wind stops, the candles go out, then the lanterns down the mountain, one by one
	var wind := get_node_or_null("Sounds/Wind") as AudioStreamPlayer
	if wind != null:
		var tw := create_tween()
		tw.tween_property(wind, "volume_db", -60.0, 2.0)
	await get_tree().create_timer(2.5).timeout
	var cl := _node(candle_light_path) as OmniLight3D
	if cl != null:
		cl.light_energy = 0.0
	_play_at(lamp_off_sound, player.global_position + Vector3(0, 1.0, -1.0), -10.0)
	for i in range(waymarks.size() - 1, -1, -1):
		var l := waymarks[i].get_node("Light") as OmniLight3D
		l.light_energy = 0.0
	hud.show_thought(&"binoculars_thought_prayed", 4.0)
	await get_tree().create_timer(3.0).timeout
	_play_at(whisper_sound, player.global_position + Vector3(0, 1.6, 0.6), -4.0)
	await get_tree().create_timer(2.5).timeout
	# it is standing at the top of the steps
	var m := get_node("Markers/FollowerShrine") as Node3D
	follower.global_transform = m.global_transform
	follower.visible = true
	var to := player.global_position - follower.global_position
	follower.rotation.y = atan2(to.x, to.z)
	_play_at(slam_sound, follower.global_position + Vector3(0, 1.0, 0), 2.0)
	player.look_toward(follower.global_position + Vector3(0, HEAD_Y, 0), 0.35)
	_po(follower.global_position + Vector3(0, HEAD_Y, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	JHJumpscare.hit(self, [scream_sound, hit_sound] as Array[AudioStream], 3.0, 0.7)
	var anim := follower.get_node_or_null("Animator") as JHCreatureAnimator
	if anim != null:
		anim.play_once(&"Scream")
	await get_tree().create_timer(1.2).timeout
	var block := _node(east_block_path)
	if block != null:
		block.queue_free()
	_start_chase()
	player.controls_enabled = true
	_obj(&"binoculars_obj_run")
	hud.show_thought(&"binoculars_thought_run", 3.0)


func _start_chase() -> void:
	phase = Phase.CHASE
	checkpoint = get_node(checkpoints_root).get_node("Chase") as Node3D
	chase_trail = PackedVector3Array([follower.global_position, player.global_position])
	chase_s = 0.0
	chase_wait = 1.4
	oil = maxf(oil, 0.7)


func _tick_chase(delta: float) -> void:
	chase_wait -= delta
	var pos := player.global_position
	var total := 0.0
	for i in chase_trail.size() - 1:
		total += chase_trail[i].distance_to(chase_trail[i + 1])
	var gap := total - chase_s + pos.distance_to(chase_trail[chase_trail.size() - 1])
	if chase_wait <= 0.0:
		var sp := chase_speed_far if gap > 14.0 else chase_speed
		chase_s = minf(chase_s + sp * delta, total)
	# its place along the line
	var left := chase_s
	var at := chase_trail[0]
	var dir := Vector3.FORWARD
	for i in chase_trail.size() - 1:
		var seg := chase_trail[i].distance_to(chase_trail[i + 1])
		if seg >= left:
			at = chase_trail[i].lerp(chase_trail[i + 1], left / maxf(seg, 0.001))
			dir = chase_trail[i + 1] - chase_trail[i]
			break
		left -= seg
		at = chase_trail[i + 1]
	follower.global_position = at
	if dir.length() > 0.01:
		follower.rotation.y = atan2(dir.x, dir.z)
	follower.visible = true
	_breath.global_position = at + Vector3(0, HEAD_Y, 0)
	var near_k := clampf(1.0 - (gap - 2.0) / 10.0, 0.0, 1.0)
	_po_cd -= delta
	if _po_cd <= 0.0:
		_po_cd = randf_range(3.5, 5.5)
		_po(at + Vector3(0, HEAD_Y, 0), lerpf(-12.0, 0.0, near_k))
	_breath.volume_db = lerpf(-30.0, 0.0, near_k)
	if not _breath.playing:
		_breath.play()
	_vig_mat.set_shader_parameter(&"strength", near_k)
	_step_acc += delta
	if _step_acc > 0.32 and chase_wait <= 0.0:
		_step_acc = 0.0
		_play_at(follower_steps.pick_random() if not follower_steps.is_empty() else null, at, lerpf(-14.0, -2.0, near_k), 0.8)
	if at.distance_to(pos) < 1.3 and chase_wait <= 0.0:
		catch_by(follower, KILL)


# ------------------------------------------------------------------------------------------------ the bus stop

## The true ending needs the kept tag and most of the lore.
func true_ready() -> bool:
	return Story.has(&"run_kept_binoculars") and lore != null and lore.found_count() >= true_lore_needed


func _reach_bottom() -> void:
	phase = Phase.BUS
	player.controls_enabled = false
	_breath.stop()
	_vig_mat.set_shader_parameter(&"strength", 0.0)
	hud.fade_to(1.0, 0.6)
	await get_tree().create_timer(1.6).timeout
	follower.visible = false
	true_mode = true_ready()
	var m := get_node("Markers/BusArrive") as Node3D
	player.teleport_to(m.global_transform)
	trail = PackedVector3Array([player.global_position])
	var pl := _node(pole_light_path) as OmniLight3D
	if pl != null:
		pl.light_energy = 0.8
	var sp := _node(pole_spot_path) as SpotLight3D
	if sp != null:
		sp.light_energy = 1.2
	var wind := get_node_or_null("Sounds/Wind") as AudioStreamPlayer
	if wind != null:
		wind.volume_db = -16.0
	_node(bench_binoculars_path).visible = true
	var bt := _node(bench_tag_path)
	if bt != null and not true_mode:
		bt.visible = true
	var poster := _node(poster_label_path)
	if poster is JHLoreNote:
		(poster as JHLoreNote).show_body(&"binoculars_lore_poster_kaito_text")
	elif poster is Label3D:
		poster.set(&"key", &"binoculars_poster_kaito_ja")
	if lore != null and lore.entries.has("bn_poster"):
		var e: Dictionary = lore.entries["bn_poster"]
		e["body"] = &"binoculars_lore_poster_kaito_text"
	Story.set_flag(&"bino_at_bus", true)
	await get_tree().create_timer(0.8).timeout
	hud.fade_to(0.0, 2.5)
	await get_tree().create_timer(1.5).timeout
	player.controls_enabled = true
	hud.show_thought(&"binoculars_thought_bus", 5.0)
	_obj(&"binoculars_obj_bus")
	bus_t = 0.0


func _bench() -> void:
	if bus_stage != 0:
		return
	bus_t = 0.0
	_node(bench_binoculars_path).visible = false
	if true_mode:
		bus_stage = 10
		var btg := _node(bench_tag_path)
		if btg != null:
			btg.visible = false
		if bino != null:
			bino.usable = true
		var ca := _node(cust_glass_path)
		var road := get_node_or_null("Markers/CustRoad") as Node3D
		if ca != null and road != null:
			ca.global_transform = road.global_transform
			ca.rotation.y = 0.0
			ca.visible = true
			cust_glass_state = 1
			_cust_t = 0.0
		hud.show_thought(&"binoculars_thought_true_bench", 5.0)
		await get_tree().create_timer(5.5).timeout
		_obj(&"binoculars_obj_true_look")
		return
	bus_stage = 1
	hud.show_thought(&"binoculars_thought_bench", 4.5)
	await get_tree().create_timer(4.2).timeout
	hud.show_thought(&"binoculars_thought_bench_tag", 3.5)


func _tick_bus(delta: float) -> void:
	bus_t += delta
	if bus_stage == 0 and bus_t > 70.0:
		_bench()  # he has stood here long enough: the end comes anyway
	if bus_stage >= 10:
		_tick_true(delta)
		return
	if bus_stage == 1 and bus_t > 8.0:
		bus_stage = 2
		bus_t = 0.0
		bus_face_yaw = player.rotation.y
		dist = 3.0
		trail = PackedVector3Array([player.global_position - player.global_basis.z * -4.0, player.global_position])
		for k in 3:
			_play_at(follower_steps.pick_random() if not follower_steps.is_empty() else null, player.global_position + player.global_basis.z * (3.0 - k), -6.0 + k * 2.0, 0.85)
			await get_tree().create_timer(0.62).timeout
		hud.show_thought(&"binoculars_thought_bus_steps", 4.0)
	if bus_stage == 2:
		var turned := absf(wrapf(player.rotation.y - bus_face_yaw, -PI, PI)) > deg_to_rad(110.0)
		if turned or bus_t > 9.0:
			bus_stage = 3
			_final(not turned)


## The true ending: he sees what is waiting up the road, puts the glass down, and does not look back.
func _tick_true(delta: float) -> void:
	# its steps behind him all the while, never closer
	if bus_stage <= 12:
		_true_step_t += delta
		if _true_step_t > 3.2 and bus_stage < 12:
			_true_step_t = 0.0
			_play_at(follower_steps.pick_random() if not follower_steps.is_empty() else null, player.global_position + player.global_basis.z * 3.5, -10.0, 0.85)
	if bus_stage == 10 and cust_glass_state == 2:
		bus_stage = 11
		hud.show_thought(&"binoculars_thought_true_seen", 6.0)
		_true_allow_put()


func _true_allow_put() -> void:
	await get_tree().create_timer(6.0).timeout
	Story.set_flag(&"bn_true_put_ok", true)
	_obj(&"binoculars_obj_true_put")


func _true_put() -> void:
	if bus_stage >= 12:
		return
	bus_stage = 12
	if bino != null:
		bino.set_raised(false)
		bino.usable = false
	var ca := _node(cust_glass_path)
	if ca != null:
		ca.visible = false
	_node(bench_binoculars_path).visible = true
	hud.show_thought(&"binoculars_thought_true_put", 4.0)
	await get_tree().create_timer(4.5).timeout
	hud.show_thought(&"binoculars_thought_true_steps", 4.0)
	var wind := get_node_or_null("Sounds/Wind") as AudioStreamPlayer
	if wind != null:
		create_tween().tween_property(wind, "volume_db", -40.0, 3.0)
	await get_tree().create_timer(4.0).timeout
	phase = Phase.END
	player.controls_enabled = false
	# behind the chair, the way a clerk stands behind a counter
	var cr := _node(cust_real_path)
	var bench := _node(bench_binoculars_path)
	if cr != null:
		cr.visible = true
		_play_at(sting_soft, cr.global_position + Vector3(0, 1.8, 0), -6.0)
		await player.look_toward(cr.global_position + Vector3(0, 2.0, 0), 2.6).finished
	await get_tree().create_timer(1.6).timeout
	# it takes them and ties the tag
	hud.fade_to(1.0, 0.4)
	await get_tree().create_timer(0.6).timeout
	_play_at(paper_sound, cr.global_position + Vector3(0, 1.0, 0) if cr != null else player.global_position, -4.0, 0.8)
	if bench != null:
		bench.visible = false
	for p: NodePath in [held_binoculars_path, held_tag_path]:
		var n := _node(p)
		if n != null:
			n.visible = true
	var ht := _node(held_tag_path)
	if ht != null:
		var s := ht.get_parent().get_node_or_null(String(ht.name) + "_String") as Node3D
		if s != null:
			s.visible = true
	await get_tree().create_timer(1.2).timeout
	hud.fade_to(0.0, 1.0)
	if ht != null:
		player.look_toward(ht.global_position, 1.8)
	await get_tree().create_timer(2.4).timeout
	hud.show_thought(&"binoculars_thought_true_kept", 3.0)
	await get_tree().create_timer(3.2).timeout
	Story.set_flag(&"run_true_binoculars", true)
	end_dream(&"dream_binoculars_outro_true")


func _final(forced: bool) -> void:
	phase = Phase.END
	player.controls_enabled = false
	var behind := player.global_position + player.global_basis.z * 1.1
	behind.y = player.global_position.y
	follower.global_position = behind
	var to := player.global_position - behind
	follower.rotation.y = atan2(to.x, to.z)
	follower.visible = true
	if forced:
		# he turns round by himself: slowly, then all at once
		await player.look_toward(behind + Vector3(0, HEAD_Y, 0), 1.8).finished
	else:
		player.look_toward(behind + Vector3(0, HEAD_Y, 0), 0.15)
	JHJumpscare.hit(self, catch_sounds, 6.0)
	await get_tree().create_timer(0.35).timeout
	hud.fade_to(1.0, 0.05)
	await get_tree().create_timer(1.5).timeout
	end_dream(&"dream_binoculars_outro")


# ------------------------------------------------------------------------------------------------ retry

func on_retry() -> void:
	_reshow_obj(3.2)
	_breath.stop()
	_heart.stop()
	_vig_mat.set_shader_parameter(&"strength", 0.0)
	follower.visible = false
	_hide_far()
	girl.visible = false
	girl_guide = false
	oil = maxf(oil, 0.75)
	dist = rest_far + 1.0
	look_t = 0.0
	_hold_t = 0.0
	trail = PackedVector3Array()
	var cp := String(checkpoint.name) if checkpoint != null else ""
	if cp == "CaveMid" and not cave_done:
		# back at the crack of moonlight: still black, the girl at the next fork
		lantern_out = true
		oil = 0.0
		cave_t = 0.0
		dist = cave_rest
		_fired.erase("cave_j3")
		_place_girl.call_deferred("CaveJ2", true)
	elif cp == "Kura":
		# in the storehouse with its candle: the lantern lit again; the wind will take it at the rock
		lantern_out = false
		cave_t = 0.0
	if phase == Phase.CHASE:
		var m := get_node(checkpoints_root).get_node("Chase") as Node3D
		checkpoint = m
		var start := get_node("Markers/FollowerShrine") as Node3D
		follower.global_position = start.global_position
		chase_trail = PackedVector3Array([start.global_position, m.global_position])
		chase_s = 0.0
		chase_wait = 2.2
		_fired.erase("chase_mid")


# ------------------------------------------------------------------------------------------------ her voice, far off

## "Po... po... po..." from her, now and then while she follows: more often the closer she is.
func _tick_po(delta: float, closeness: float) -> void:
	_po_cd -= delta
	if _po_cd > 0.0:
		return
	_po_cd = lerpf(20.0, 8.0, closeness) * randf_range(0.8, 1.2)
	var bp: Variant = _behind_point(dist)
	var at: Vector3 = bp if bp != null else player.global_position - move_dir * dist
	_po(at + Vector3(0, HEAD_Y, 0), lerpf(-16.0, -3.0, closeness))
	if _once("po_first"):
		hud.show_thought(&"binoculars_thought_po", 4.5)


func _po(at: Vector3, db: float) -> void:
	if po_sounds.is_empty():
		return
	_play_at(po_sounds.pick_random(), at, db, randf_range(0.97, 1.03))


## Now and then she stands far back down the path, still, taller than anything there: only while he looks
## back at that spot; once seen she is gone when he looks away. It changes nothing (the one behind is where it is).
func _tick_far(delta: float) -> void:
	if follower_far == null:
		return
	if not _far_armed:
		_far_cd -= delta
		if _far_cd > 0.0 or lantern_out or _in_cave() or dist < 6.0:
			return
		var bp: Variant = _behind_point(dist + randf_range(20.0, 28.0))
		if bp == null:
			_far_cd = 5.0
			return
		var at: Vector3 = bp
		follower_far.global_position = at
		var to := player.global_position - at
		follower_far.rotation.y = atan2(to.x, to.z)
		_far_armed = true
		_far_seen_t = 0.0
	var head := follower_far.global_position + Vector3(0, HEAD_Y - 0.3, 0)
	var far_d := player.global_position.distance_to(follower_far.global_position)
	if lantern_out or _in_cave() or far_d < 12.0 or far_d > 45.0 or (_far_seen_t > 0.7 and not _looking_at(head, 60.0)):
		_hide_far()
		return
	follower_far.visible = _looking_at(head, 62.0)
	if _looking_at(head, 28.0):
		_far_seen_t += delta
		if _far_seen_t > 0.7 and _once("far_tall"):
			hud.show_thought(&"binoculars_thought_far_tall", 4.0)
			_po(head, -14.0)


func _hide_far() -> void:
	if follower_far == null:
		return
	if _far_armed:
		_far_cd = randf_range(70.0, 110.0)
	_far_armed = false
	follower_far.visible = false
	_far_seen_t = 0.0


func _play_at(s: AudioStream, at: Vector3, db: float, pitch: float = 1.0) -> void:
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"SFX"
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 6.0
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)
