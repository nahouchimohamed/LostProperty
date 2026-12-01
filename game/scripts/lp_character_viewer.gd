extends Node3D
## The character viewer (title screen > Characters): every person and monster in the game, one at a time on
## a lit stage, with each of their own animations. Models without clips (the vinrax PSX figures) are shown in
## the pose the game gives them, and can walk with core JHWalkCycle (a walk made in code).
## Keys: A / D or left / right: character. W / S or up / down: animation. Hold the mouse button and drag
## (or Q / E): turn. Esc: back to the title. The list is data (ROSTER); the stage is in characters.tscn.

const KC := "res://game/assets/itch/katcho_free_characters/"
const VX := "res://game/assets/sketchfab/"
const WRAPPED := "res://game/assets/itch/the_wrapped/the_wrapped.glb"
## How each monster kills in the game (core JHKillStyle); K plays it here from the victim's eyes.
const KILLS := "res://game/data/kills/"
const VICTIM := "res://addons/jhorror_core/player/fp_player.tscn"

## Poses copied from the game's builders (tools/build_night_walk.gd), so the figures stand as they do in play.
const ARMS_DOWN := {"upper_arm.L": Vector3(0, 0, -84), "upper_arm.R": Vector3(0, 0, 84),
	"forearm.L": Vector3(0, 0, -4), "forearm.R": Vector3(0, 0, 4), "head": Vector3(12, 0, 0)}
const PALE_POSE := {"upper_arm.L": Vector3(0, 0, -44), "upper_arm.R": Vector3(0, 0, 44),
	"forearm.L": Vector3(0, 0, -3), "forearm.R": Vector3(0, 0, 3), "neck": Vector3(8, 0, 4), "head": Vector3(12, 0, 9)}
const CUSTODIAN_POSE := {"spine": Vector3(10, 0, 0), "chest": Vector3(16, 0, 4), "neck": Vector3(26, 0, -14), "head": Vector3(14, 10, -34),
	"upper_arm_l": Vector3(-12, 0, -26), "upper_arm_r": Vector3(-8, 0, 30), "forearm_l": Vector3(-6, 0, -6), "forearm_r": Vector3(-10, 0, 8)}
const CUSTODIAN_STRETCH := {"forearm_l": 1.45, "forearm_r": 1.45, "hand_l": 1.6, "hand_r": 1.6, "upper_arm_l": 1.15, "upper_arm_r": 1.15}
const HANDS_FOLDED := {"upper_arm_l": Vector3(-14, 0, -70), "upper_arm_r": Vector3(-14, 0, 70),
	"forearm_l": Vector3(-78, -34, 0), "forearm_r": Vector3(-78, 34, 0), "neck": Vector3(10, 0, 0), "head": Vector3(8, 0, 0)}

## kind: "kc" (Katcho person, own clips, skin texture), "clips" (a model with its own clips), "vx" (posed).
const LB := "res://game/assets/itch/lowbit_psx_npcs/"
const ROSTER: Array[Dictionary] = [
	{"key": "cv_sasaki", "kind": "kc", "file": "john_doe/john_doe.glb", "skin": "john_doe/paintSkin.png", "h": 1.72},
	{"key": "cv_sonoda", "kind": "kc", "file": "granny/granny.glb", "skin": "granny/granny.png", "h": 1.42, "tint": Color(0.62, 0.6, 0.62)},
	{"key": "cv_customer_m", "kind": "kc", "file": "male/male_z.glb", "skin": "male/male_z01.png", "h": 1.74},
	{"key": "cv_customer_f", "kind": "kc", "file": "female/female_z.glb", "skin": "female/female_base_001.png", "h": 1.6, "hide": ["zf_head_02"]},
	{"key": "cv_cat", "kind": "clips", "file": VX + "black_cat_psx/scene.gltf", "h": 0.45, "scale": Vector3.ONE},
	{"key": "cv_kenji", "kind": "kc", "file": "john_doe/john_doe.glb", "skin": "john_doe/paintSkin.png", "h": 1.74, "tint": Color(0.55, 0.6, 0.58)},
	{"key": "cv_fumiko", "kind": "kc", "file": "granny/granny.glb", "skin": "granny/granny.png", "h": 1.5, "hide": ["Cane"], "tint": Color(0.86, 0.88, 0.92), "glow": 0.13, "kill": KILLS + "watch_fumiko.tres"},
	{"key": "cv_yui", "kind": "kc", "file": "female/female_z.glb", "skin": "female/female_base_003.png", "h": 1.58, "hide": ["zf_head_02"], "tint": Color(0.62, 0.66, 0.74)},
	{"key": "cv_wrapped", "kind": "clips", "file": WRAPPED, "scale": Vector3(1.2, 1.38, 1.2), "monster": true, "kill": KILLS + "custodian.tres"},
	# Teke Teke (the school's It): the secretary re-rig in a navy uniform, legs gone at the hips, her two crawls
	{"key": "cv_it", "kind": "clips", "file": VX + "secretary_psx/rigged/secretary_rigged.glb", "h": 0.8, "scale": Vector3.ONE,
		"skin_tex": VX + "secretary_psx/textures/secretary_teketeke_baseColor.png", "tint": Color.WHITE,
		"hide_bones": ["mixamorig_LeftUpLeg", "mixamorig_RightUpLeg"], "only_clips": ["Zombie Crawl", "Running Crawl"],
		"lift": {"Zombie Crawl": 0.26, "Running Crawl": 0.0}, "kill_lift": 0.26, "rest_fix": true, "monster": true, "kill": KILLS + "cassette_it.tres"},
	# Hachishaku-sama: the figure scene the shrine dream uses (tools/build_dream_binoculars.gd, bn_hachi_scene)
	{"key": "cv_follower", "kind": "clips", "file": "res://game/levels/dreams/binoculars/hachishaku.tscn", "h": 2.6, "scale": Vector3.ONE, "monster": true, "kill": KILLS + "binoculars_follower.tres"},
	{"key": "cv_pale", "kind": "vx", "file": "secretary_psx/scene.gltf", "h": 1.63, "tint": Color(0.74, 0.76, 0.8), "pose": PALE_POSE, "ghost": true, "walk": true, "monster": true},
	{"key": "cv_woman", "kind": "vx", "file": "secretary_psx/scene.gltf", "h": 1.62, "tint": Color(0.5, 0.52, 0.56), "pose": ARMS_DOWN, "ghost": true, "walk": true, "monster": true, "kill": KILLS + "radio_woman.tres"},
	{"key": "cv_doctor", "kind": "vx", "file": "scientist_psx/scene.gltf", "h": 2.15, "tint": Color(0.62, 0.62, 0.58), "pose": CUSTODIAN_POSE, "stretch": CUSTODIAN_STRETCH, "monster": true, "kill": KILLS + "tape_doctor.tres", "hand_prop": "res://game/assets/itch/codyanka_syringe/syringe.glb", "prop_size": 0.26, "prop_rot": Vector3(90, 0, 0), "prop_off": 0.28, "hand_prop_l": "res://game/assets/sketchfab/british_bone_saw/scene.gltf", "prop_l_scale": 0.497, "prop_l_rot": Vector3(0, 90, -90), "prop_l_grip": "bonesaw_handle_*"},
	{"key": "cv_folded", "kind": "vx", "file": "scientist_psx/scene.gltf", "h": 2.35, "tint": Color(0.3, 0.3, 0.32), "pose": HANDS_FOLDED, "monster": true},
	# tryouts the user downloaded (27 Dec): two Mixamo monsters with 15 Mixamo clips each, and Lowbit Lab's PS1 people
	{"key": "cv_pale_rig", "kind": "clips", "file": "res://game/assets/sketchfab/secretary_psx/rigged/secretary_rigged.glb", "h": 1.63, "scale": Vector3.ONE, "skin_tex": "res://game/assets/sketchfab/secretary_psx/textures/secretary_mat_baseColor.png", "tint": Color(0.74, 0.76, 0.8), "rest_fix": true, "monster": true, "kill": KILLS + "radio_woman.tres"},
	{"key": "cv_mx_parasite", "kind": "clips", "file": "res://game/assets/mixamo/parasite/parasite.glb", "scale": Vector3.ONE, "monster": true, "kill": KILLS + "tape_doctor.tres"},
	{"key": "cv_mx_zombiegirl", "kind": "clips", "file": "res://game/assets/mixamo/zombiegirl/zombiegirl.glb", "scale": Vector3.ONE, "monster": true, "kill": KILLS + "radio_woman.tres"},
	{"key": "cv_lb_nurse", "kind": "clips", "file": LB + "nurse.glb", "scale": Vector3.ONE, "monster": true},
	{"key": "cv_lb_hooded", "kind": "clips", "file": LB + "hooded_figure.glb", "scale": Vector3.ONE, "monster": true},
	{"key": "cv_lb_doll", "kind": "clips", "file": LB + "doll.glb", "scale": Vector3.ONE, "monster": true},
	{"key": "cv_lb_zombie", "kind": "clips", "file": LB + "zombie.glb", "scale": Vector3.ONE, "monster": true},
	{"key": "cv_lb_cop", "kind": "clips", "file": LB + "cop.glb", "scale": Vector3.ONE},
	{"key": "cv_lb_dog", "kind": "clips", "file": LB + "dog.glb", "scale": Vector3.ONE, "monster": true},
]

@export_file("*.tscn") var back_scene: String = "res://game/levels/title/title.tscn"
## Where the figure stands (its feet) and how fast the turntable goes on its own.
@export var stage_path: NodePath
@export var spin_speed: float = 0.25
@export var walk_radius: float = 1.1
@export var camera_path: NodePath
## Places: screenshots of every place in the game, "<nn>_<key>.jpg" in this folder (caption key
## "cv_place_<key>"), made by tools/shoot_places.gd. Tab switches between characters and places.
## Open on the places screenshots instead of the characters (the title's "Places" button).
@export var start_in_places: bool = false
@export_dir var places_dir: String = "res://game/levels/characters/places"

var _i: int = 0
var _clip: int = 0
var _clips: PackedStringArray = []
var _actor: Node3D
var _model: Node3D
var _player: AnimationPlayer
var _walker: Node
var _yaw: float = 0.0
var _dragging: bool = false
var _walk_t: float = 0.0
var _ui_name: Label
var _ui_role: Label
var _ui_clip: Label
var _ui_count: Label
var _places: PackedStringArray = []
var _pi: int = 0
var _in_places: bool = false
var _photo: TextureRect
var _photo_back: ColorRect
var _help: Label
var _layer: CanvasLayer
var _killing: bool = false


func _ready() -> void:
	_build_ui()
	_show(0)
	if start_in_places:
		_toggle_places()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_layer = layer
	var box := VBoxContainer.new()
	box.position = Vector2(56, 48)
	box.add_theme_constant_override(&"separation", 8)
	layer.add_child(box)
	_ui_count = _label(box, 18, Color(0.6, 0.6, 0.6))
	_ui_name = _label(box, 40, Color(0.92, 0.9, 0.86))
	_ui_role = _label(box, 20, Color(0.75, 0.74, 0.7))
	_ui_role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ui_role.custom_minimum_size = Vector2(560, 0)
	_ui_clip = _label(box, 24, Color(0.85, 0.75, 0.55))
	_photo_back = ColorRect.new()
	_photo_back.color = Color(0, 0, 0)
	_photo_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_photo_back.visible = false
	layer.add_child(_photo_back)
	_photo = TextureRect.new()
	_photo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo.visible = false
	layer.add_child(_photo)
	layer.move_child(box, -1)
	for f: String in ResourceLoader.list_directory(places_dir):
		if f.ends_with(".jpg") or f.ends_with(".png"):
			_places.append(f)
	_places.sort()
	var help := _label(layer, 18, Color(0.6, 0.6, 0.6))
	_help = help
	help.text = tr(&"cv_help") + ("    " + tr(&"cv_help_places") if not _places.is_empty() else "")
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_left = 56
	help.offset_top = -60


func _label(parent: Node, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", colour)
	parent.add_child(l)
	return l


func _toggle_places() -> void:
	if _places.is_empty():
		return
	_in_places = not _in_places
	_photo.visible = _in_places
	_photo_back.visible = _in_places
	if _actor != null:
		_actor.visible = not _in_places
	if _in_places:
		_show_place(_pi)
	else:
		_show(_i)


func _show_place(i: int) -> void:
	_pi = wrapi(i, 0, _places.size())
	var f := _places[_pi]
	_photo.texture = load(places_dir.path_join(f)) as Texture2D
	# "<nn>_<place>__<spot>.jpg": the place's name, then the spot (a marker name) in plain words
	var base := f.get_basename().substr(f.find("_") + 1)
	var place := base.get_slice("__", 0)
	var spot := base.get_slice("__", 1).trim_prefix("Shot_").trim_prefix("Shot").capitalize()
	_ui_count.text = tr(&"cv_place_count") % [_pi + 1, _places.size()]
	_ui_name.text = tr(StringName("cv_place_" + place))
	_ui_role.text = spot
	_ui_clip.text = ""


func _show(i: int) -> void:
	_i = wrapi(i, 0, ROSTER.size())
	if _actor != null:
		_actor.queue_free()
	_player = null
	_walker = null
	_walk_t = 0.0
	var e: Dictionary = ROSTER[_i]
	_actor = Node3D.new()
	_actor.name = "Actor"
	var stage := get_node_or_null(stage_path) as Node3D
	(stage if stage != null else self).add_child(_actor)
	match String(e["kind"]):
		"kc":
			_make_kc(e)
		"clips":
			_make_clips(e)
		"vx":
			_make_vx(e)
	if (e.has("hand_prop") or e.has("hand_prop_l")) and _model != null:
		_attach_hand_prop(e)
	_clips = PackedStringArray()
	if _player != null:
		for a: StringName in _player.get_animation_list():
			if a != &"RESET":
				_clips.append(String(a))
		# a standing clip first, so each one starts calm
		var calm := PackedStringArray()
		var rest := PackedStringArray()
		for c: String in _clips:
			if c.to_lower().contains("idle"):
				calm.append(c)
			else:
				rest.append(c)
		_clips = calm + rest
		if e.has("only_clips"):
			_clips = PackedStringArray(e["only_clips"])
	elif _walker != null:
		_clips = PackedStringArray([tr(&"cv_clip_pose"), tr(&"cv_clip_walk")])
	else:
		_clips = PackedStringArray([tr(&"cv_clip_pose")])
	_clip = 0
	_play()
	_frame.call_deferred()
	var key := String(e["key"])
	_ui_count.text = tr(&"cv_count") % [_i + 1, ROSTER.size(), tr(&"cv_monster") if e.get("monster", false) else tr(&"cv_person")]
	_ui_name.text = tr(StringName(key + "_name"))
	_ui_role.text = tr(StringName(key + "_role"))
	_help.text = tr(&"cv_help") + ("    " + tr(&"cv_help_places") if not _places.is_empty() else "") + \
			("    " + tr(&"cv_help_kill") if e.has("kill") else "")


func _play() -> void:
	_clip = wrapi(_clip, 0, _clips.size())
	_ui_clip.text = "%s   (%d / %d)" % [_clips[_clip], _clip + 1, _clips.size()]
	if _player != null:
		var a := _player.get_animation(_clips[_clip])
		if a != null:
			a.loop_mode = Animation.LOOP_LINEAR
		_player.play(_clips[_clip], 0.2)
	var lift: Dictionary = (ROSTER[_i] as Dictionary).get("lift", {})
	if _model != null and lift.has(_clips[_clip]):
		_model.position.y = float(lift[_clips[_clip]])
	if _actor != null:
		_actor.position = Vector3.ZERO


func _make_kc(e: Dictionary) -> void:
	_model = (load(KC + String(e["file"])) as PackedScene).instantiate() as Node3D
	_actor.add_child(_model)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(KC + String(e["skin"]))
	mat.albedo_color = e.get("tint", Color.WHITE)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.9
	if e.has("glow"):
		mat.emission_enabled = true
		mat.emission_texture = mat.albedo_texture
		mat.emission = Color(0.5, 0.53, 0.6)
		mat.emission_energy_multiplier = float(e["glow"])
	var hide: Array = e.get("hide", [])
	for c: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		mi.material_override = mat
		for h: String in hide:
			if String(mi.name).begins_with(h):
				mi.visible = false
	_fit_height(float(e["h"]))
	_player = _first_player()


func _make_clips(e: Dictionary) -> void:
	_model = (load(String(e["file"])) as PackedScene).instantiate() as Node3D
	_actor.add_child(_model)
	if e.has("scale"):
		_model.scale = e["scale"]
	else:
		_fit_height(float(e["h"]))
	if String(e["file"]) == WRAPPED or e.has("skin_tex"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(String(e.get("skin_tex", "res://game/assets/itch/the_wrapped/MonsterPSX_Diffuse.png")))
		m.albedo_color = e.get("tint", Color(0.86, 0.84, 0.8))
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.roughness = 1.0
		for c: Node in _model.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).material_override = m
	if e.get("rest_fix", false):
		# the user's Mixamo re-rig: its clips turn the arms too far for its A-pose skeleton (LPRestFix)
		var fx := LPRestFix.new()
		fx.name = "RestFix"
		_actor.add_child(fx)
	if e.has("hide_bones"):
		var sks := _model.find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			var hb := LPHideBones.new()
			hb.bones = PackedStringArray(e["hide_bones"])
			(sks[0] as Skeleton3D).add_child(hb)
	_player = _first_player()


func _make_vx(e: Dictionary) -> void:
	_model = (load(VX + String(e["file"])) as PackedScene).instantiate() as Node3D
	_actor.add_child(_model)
	var tint: Color = e.get("tint", Color.WHITE)
	var h := float(e["h"])
	for c: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var base := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var mat := StandardMaterial3D.new()
		if base != null:
			mat.albedo_texture = base.albedo_texture
		mat.albedo_color = tint
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.roughness = 0.95
		mi.material_override = mat
		if e.get("ghost", false):
			var gm := ShaderMaterial.new()
			gm.shader = load("res://game/shaders/pale_ghost.gdshader")
			gm.set_shader_parameter(&"albedo_tex", mat.albedo_texture)
			gm.set_shader_parameter(&"height", h)
			mi.material_override = gm
	# height from the skeleton (these meshes' boxes ignore it), as in the game
	var sk := _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var chain := Transform3D.IDENTITY
	var nd: Node = sk
	while nd != _model:
		chain = (nd as Node3D).transform * chain
		nd = nd.get_parent()
	var top := 0.0
	for b in sk.get_bone_count():
		top = maxf(top, (chain * sk.get_bone_global_rest(b)).origin.y)
	_model.scale = Vector3.ONE * (h / maxf(top, 0.01))
	var bp := SkeletonModifier3D.new()
	bp.set_script(load("res://addons/jhorror_core/npc/bone_pose.gd"))
	bp.set(&"turns", e.get("pose", {}))
	bp.set(&"stretch", e.get("stretch", {}))
	sk.add_child(bp)
	bp.set(&"facing_node", bp.get_path_to(_actor))
	if e.get("walk", false):
		var wc := SkeletonModifier3D.new()
		wc.set_script(load("res://addons/jhorror_core/npc/walk_cycle.gd"))
		sk.add_child(wc)
		wc.set(&"facing_node", wc.get_path_to(_actor))
		_walker = wc


## Moves the camera so the whole figure fills the frame, whatever its size (the cat, the tall ones).
func _frame() -> void:
	var cam := get_node_or_null(camera_path) as Camera3D
	if cam == null or _model == null:
		return
	var e: Dictionary = ROSTER[_i]
	var h: float = float(e.get("h", 2.4))
	if _walker != null:
		h += 0.6  # room for the walking circle
	var d := h * 1.55 + 0.9
	var look := Vector3(0, h * 0.52, 0)
	var to := Transform3D(Basis.IDENTITY, Vector3(0, h * 0.62 + 0.15, d)).looking_at(look, Vector3.UP)
	create_tween().tween_property(cam, "transform", to, 0.5).set_trans(Tween.TRANS_SINE)


func _fit_height(h: float) -> void:
	var bb := _bounds(_model)
	if bb.size.y <= 0.0001:
		return
	var k := h / bb.size.y
	_model.scale = Vector3.ONE * k
	bb = _bounds(_model)
	_model.position.y -= bb.position.y - _actor.global_position.y


func _first_player() -> AnimationPlayer:
	var list := _model.find_children("*", "AnimationPlayer", true, false)
	return list[0] as AnimationPlayer if not list.is_empty() else null


func _process(delta: float) -> void:
	if _actor == null or _in_places or _killing:
		return
	var walking := _walker != null and _clip == 1
	if walking:
		# a slow circle on the stage, so the walk made in code has somewhere to go
		_walk_t += delta * 1.1 / walk_radius
		_actor.position = Vector3(sin(_walk_t), 0, cos(_walk_t)) * walk_radius - Vector3(0, 0, walk_radius)
		_actor.rotation.y = _walk_t + PI * 0.5
		return
	if not _dragging:
		_yaw += spin_speed * delta
	if Input.is_key_pressed(KEY_Q):
		_yaw -= 1.6 * delta
	if Input.is_key_pressed(KEY_E):
		_yaw += 1.6 * delta
	_actor.rotation.y = _yaw


func _unhandled_input(event: InputEvent) -> void:
	if _killing:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
	elif event is InputEventMouseMotion and _dragging:
		_yaw += (event as InputEventMouseMotion).relative.x * 0.01
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		match (event as InputEventKey).keycode:
			KEY_TAB:
				_toggle_places()
			KEY_K:
				if not _in_places:
					play_kill()
			KEY_D, KEY_RIGHT:
				if _in_places:
					_show_place(_pi + 1)
				else:
					_show(_i + 1)
			KEY_A, KEY_LEFT:
				if _in_places:
					_show_place(_pi - 1)
				else:
					_show(_i - 1)
			KEY_S, KEY_DOWN:
				_clip += 1
				_play()
			KEY_W, KEY_UP:
				_clip -= 1
				_play()
			KEY_ESCAPE:
				get_tree().change_scene_to_file(back_scene)


## K: the monster on the stage kills the one watching, as it does in the game (the same JHKillStyle and core
## JHKillSequence): the view becomes the victim's, standing in front of it; then back to the stage.
func play_kill() -> void:
	var e: Dictionary = ROSTER[_i]
	if _killing or _actor == null or not e.has("kill"):
		return
	var style := load(String(e["kill"])) as JHKillStyle
	if style == null:
		return
	_killing = true
	if _walker != null and _clip != 0:
		_clip = 0
		_play()
	_actor.position = Vector3.ZERO
	_actor.rotation.y = 0.0
	if e.has("kill_lift") and _model != null:
		_model.position.y = float(e["kill_lift"])
	var victim := (load(VICTIM) as PackedScene).instantiate() as JHPlayer
	victim.name = "Victim"
	add_child(victim)
	victim.set_physics_process(false)  # no floor to stand on here: it stays where it is put
	victim.global_position = _actor.global_position + Vector3(0, 0, 2.6)
	victim.rotation = Vector3.ZERO  # facing the stage (-Z)
	victim.camera.make_current()
	var k := JHKillSequence.start(self, victim, _actor, style, [_layer])
	await k.finished
	var cover := CanvasLayer.new()
	cover.layer = 96
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(black)
	add_child(cover)
	k.release()
	await get_tree().create_timer(0.6).timeout
	victim.queue_free()
	var cam := get_node_or_null(camera_path) as Camera3D
	if cam != null:
		cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_play()
	var tw := create_tween()
	tw.tween_property(black, "color:a", 0.0, 0.8)
	tw.tween_callback(cover.queue_free)
	_killing = false


func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## Things held in the hands (the doctor's syringe in the right, his bone saw in the left): each follows its hand
## bone (position and turn, not the bone's stretch), so poses and kills move it and it keeps its real size.
## Right: "hand_prop", "prop_size" (longest side, the syringe model is 0.17 long), "prop_rot", "prop_off".
## Left: "hand_prop_l", "prop_l_scale", "prop_l_rot", and "prop_l_grip" (name of the mesh brought into the fist).
func _attach_hand_prop(e: Dictionary) -> void:
	if e.has("hand_prop"):
		var p := _hold(e["hand_prop"], "@hand_r", "HeldProp")
		if p != null:
			p.scale = Vector3.ONE * float(e.get("prop_size", 0.17)) / 0.17
			p.rotation_degrees = e.get("prop_rot", Vector3.ZERO)
			p.position = Vector3(0.0, float(e.get("prop_off", 0.0)), 0.0)
	if e.has("hand_prop_l"):
		var q := _hold(e["hand_prop_l"], "@hand_l", "HeldPropL")
		if q != null:
			q.scale = Vector3.ONE * float(e.get("prop_l_scale", 1.0))
			q.rotation_degrees = e.get("prop_l_rot", Vector3.ZERO)
			var grip := q.find_children(String(e.get("prop_l_grip", "")), "MeshInstance3D", true, false)
			if not grip.is_empty():
				# the lower part of the grip mesh (the model's own Y up) lands on the hand
				var mi := grip[0] as MeshInstance3D
				var gb := (q.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb()
				q.position -= q.transform * Vector3(gb.get_center().x, gb.position.y + gb.size.y * 0.3, gb.get_center().z)


func _hold(path: String, alias: String, holder_name: String) -> Node3D:
	var list := _model.find_children("*", "Skeleton3D", true, false)
	if list.is_empty():
		return null
	var sk := list[0] as Skeleton3D
	var bone := -1
	for nm: String in JHKillSequence.ALIASES[alias]:
		for i in sk.get_bone_count():
			if sk.get_bone_name(i) == nm or sk.get_bone_name(i).begins_with(nm + "_"):
				bone = i
				break
		if bone >= 0:
			break
	if bone < 0:
		return null
	var att := BoneAttachment3D.new()
	att.bone_idx = bone
	sk.add_child(att)
	var holder := Node3D.new()
	holder.name = holder_name
	_actor.add_child(holder)
	var prop := (load(path) as PackedScene).instantiate() as Node3D
	holder.add_child(prop)
	var rt := RemoteTransform3D.new()
	rt.update_scale = false
	att.add_child(rt)
	rt.remote_path = rt.get_path_to(holder)
	return prop
