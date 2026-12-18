extends Node3D
## The character viewer (title screen > Characters): every person and monster the game uses, one at a time on
## a lit stage, with each of their own animations, and an info panel (where you meet them, their role, lore,
## how to survive them, the lost thing that leads to their dream).
## Keys: A / D or left / right: character. W / S or up / down: animation. Hold the mouse button and drag
## (or Q / E): turn. K: their kill. Tab: places. Esc: back to the title. The stage is in characters.tscn.
##
## HOW TO UPDATE THE LIST (ROSTER below): one line per character, people first, then monsters.
##   key    "cv_<name>": its text in strings.csv is cv_<name>_name, _where, _role, _lore, and for monsters _counter
##          (a section whose key is missing is left out).
##   kind   "kc" Katcho person (own clips + skin texture), "clips" a model with its own clips (sized by "scale" or
##          by its mesh "h"), "mx" a Mixamo re-rig sized by its skeleton to "h" metres.
##   file   the model. MUST be the same file the game's builder places: "src" names that builder, and
##          tests/test_characters.gd fails if the builder no longer contains this file (its last two path parts,
##          or "src_find"). So when a model is swapped in the game, that test says which line here to re-point.
##   dream  the dream the character belongs to (its lost thing is shown: cv_item_<dream>).
##   kill   their JHKillStyle (K plays it). A line whose file (or kill) does not exist yet is skipped.
##   ghost  true for a figure with no clips: core JHGhostGlide moves it as in the game ("glow": its cold light).

const KC := "res://game/assets/itch/katcho_free_characters/"
const VX := "res://game/assets/sketchfab/"
const WRAPPED := "res://game/assets/itch/the_wrapped/the_wrapped.glb"
## How each monster kills in the game (core JHKillStyle); K plays it here from the victim's eyes.
const KILLS := "res://game/data/kills/"
const VICTIM := "res://addons/jhorror_core/player/fp_player.tscn"
## The builders that place the characters (see "src" above).
const B_WALK := "res://tools/build_night_walk.gd"
const B_TAPE := "res://tools/build_dream_hospital.gd"
const B_RADIO := "res://tools/build_dream_booth.gd"
const B_WATCH := "res://tools/build_dream_watch.gd"
const B_CASSETTE := "res://tools/build_dream_cassette.gd"
const B_SHRINE := "res://tools/build_dream_binoculars.gd"
## The hospital's patient looks (made by its builder): skin on the body, the stained gown on the clothes.
const PATIENT_SKIN := "res://game/levels/dreams/hospital/materials/m_h_patient_skin.tres"
const PATIENT_GOWN := "res://game/levels/dreams/hospital/materials/m_h_patient_gown.tres"

const ROSTER: Array[Dictionary] = [
	# --- people
	{"key": "cv_sasaki", "kind": "kc", "file": "john_doe/john_doe.glb", "skin": "john_doe/paintSkin.png", "h": 1.72, "src": B_WALK},
	{"key": "cv_sonoda", "kind": "kc", "file": "granny/granny.glb", "skin": "granny/granny.png", "h": 1.42, "hide": ["Cane"], "tint": Color(0.62, 0.6, 0.62), "src": B_WALK},
	{"key": "cv_customer_m", "kind": "kc", "file": "male/male_z.glb", "skin": "male/male_z01.png", "h": 1.74, "src": B_WALK},
	{"key": "cv_customer_f", "kind": "kc", "file": "female/female_z.glb", "skin": "female/female_base_001.png", "h": 1.6, "hide": ["zf_head_02"], "src": B_WALK},
	{"key": "cv_cat", "kind": "clips", "file": VX + "black_cat_psx/scene.gltf", "h": 0.45, "scale": Vector3.ONE, "src": B_WALK},
	{"key": "cv_kenji", "kind": "kc", "file": "john_doe/john_doe.glb", "skin": "john_doe/paintSkin.png", "h": 1.74, "tint": Color(0.55, 0.6, 0.58), "src": B_TAPE, "dream": "tape"},
	{"key": "cv_yui", "kind": "kc", "file": "female/female_z.glb", "skin": "female/female_base_003.png", "h": 1.58, "hide": ["zf_head_02"], "tint": Color(0.62, 0.66, 0.74), "src": B_CASSETTE, "dream": "cassette"},
	# --- monsters
	# the Custodian: The Wrapped everywhere (the maze, the night 5 alley, the glimpses and true endings of the dreams)
	{"key": "cv_wrapped", "kind": "clips", "file": WRAPPED, "h": 2.4, "scale": Vector3(1.2, 1.38, 1.2), "monster": true, "kill": KILLS + "custodian.tres", "src": B_WALK},
	# the pale customer: the user's Mixamo re-rig of the secretary with the ruined ghost face (build_night_walk.gd rig_woman)
	{"key": "cv_pale", "kind": "clips", "file": VX + "secretary_psx/rigged/secretary_rigged.glb", "h": 1.63, "scale": Vector3(0.987, 0.987, 0.987),
		"ghost_rig": true, "rest_fix": true, "monster": true, "src": B_WALK},
	# the woman in bay 14 (car park): the Mixamo Zombiegirl (build_dream_booth.gd rd_zombiegirl)
	{"key": "cv_woman", "kind": "mx", "file": "res://game/assets/mixamo/zombiegirl/zombiegirl.glb", "h": 1.66, "monster": true, "kill": KILLS + "radio_woman.tres", "src": B_RADIO, "dream": "radio"},
	# the hospital's hunters (build_dream_hospital.gd TP_DOCTOR_RIG / TP_NURSE_RIG, tp_mx_hold), and its patients (TP_JOSH)
	{"key": "cv_doctor", "kind": "mx", "file": "res://game/assets/mixamo/doctor/doctor.glb", "h": 2.4, "tint": Color(0.8, 0.8, 0.78), "monster": true,
		"kill": KILLS + "tape_doctor.tres", "src": B_TAPE, "dream": "tape",
		"held": [{"path": VX + "british_bone_saw/scene.gltf", "bone": "mixamorig_RightHand", "size": 0.62, "rot": Vector3(0, -90, -90), "off": Vector3(0.0, 0.07, 0.02), "grip": "bonesaw_handle_*"}]},
	{"key": "cv_nurse", "kind": "mx", "file": "res://game/assets/mixamo/nurse/nurse.glb", "h": 1.69, "tint": Color(0.82, 0.84, 0.82), "monster": true,
		"kill": KILLS + "tape_nurse.tres", "src": B_TAPE, "dream": "tape",
		"held": [{"path": "res://game/assets/itch/codyanka_syringe/syringe.glb", "bone": "mixamorig_RightHand", "size": 0.2, "rot": Vector3(90, 0, 0), "off": Vector3(0.0, 0.08, 0.03), "grip": ""}]},
	{"key": "cv_patient", "kind": "clips", "file": "res://game/assets/mixamo/josh/josh.glb", "h": 1.8, "scale": Vector3.ONE, "patient": true, "monster": true, "src": B_TAPE, "dream": "tape"},
	# Fumiko in the old house (build_dream_watch.gd, her figure)
	# (Tsukiya from Roblox "The Mimic", the user's download; no clips: core JHGhostGlide moves her, "ghost")
	{"key": "cv_fumiko", "kind": "clips", "file": VX + "tsukiya/tsukiya.glb", "h": 1.6, "scale": Vector3.ONE * (1.6 / 1.65), "glow": 0.13,
		"ghost": true, "monster": true, "kill": KILLS + "watch_tsukiya.tres", "src": B_WATCH, "dream": "watch"},
	# Teke Teke (the school's It): the secretary re-rig in a navy uniform, legs gone at the hips, her two crawls
	{"key": "cv_it", "kind": "clips", "file": VX + "secretary_psx/rigged/secretary_rigged.glb", "h": 0.8, "scale": Vector3.ONE,
		"skin_tex": VX + "secretary_psx/textures/secretary_teketeke_baseColor.png", "tint": Color.WHITE,
		"hide_bones": ["mixamorig_LeftUpLeg", "mixamorig_RightUpLeg"], "only_clips": ["Zombie Crawl", "Running Crawl"],
		"lift": {"Zombie Crawl": 0.26, "Running Crawl": 0.0}, "kill_lift": 0.26, "rest_fix": true, "monster": true, "kill": KILLS + "cassette_it.tres",
		"src": B_CASSETTE, "dream": "cassette"},
	# Hachishaku-sama: the figure scene the shrine dream builds and uses (build_dream_binoculars.gd, BN_HACHI_SCENE)
	{"key": "cv_follower", "kind": "clips", "file": "res://game/levels/dreams/binoculars/hachishaku.tscn", "h": 2.6, "scale": Vector3.ONE, "monster": true,
		"kill": KILLS + "binoculars_follower.tres", "src": B_SHRINE, "src_find": "hachishaku.tscn", "dream": "binoculars"},
]

@export_file("*.tscn") var back_scene: String = "res://game/levels/title/title.tscn"
## Where the figure stands (its feet) and how fast the turntable goes on its own.
@export var stage_path: NodePath
@export var spin_speed: float = 0.25
@export var camera_path: NodePath
## Places: screenshots of every place in the game, "<nn>_<key>.jpg" in this folder (caption key
## "cv_place_<key>"), made by tools/shoot_places.gd. Tab switches between characters and places.
## Open on the places screenshots instead of the characters (the title's "Places" button).
@export var start_in_places: bool = false
@export_dir var places_dir: String = "res://game/levels/characters/places"

## The roster lines whose model (and kill, if any) exist: the ones shown.
var roster: Array[Dictionary] = []
var _i: int = 0
var _clip: int = 0
var _clips: PackedStringArray = []
var _actor: Node3D
var _model: Node3D
var _player: AnimationPlayer
var _yaw: float = 0.0
var _dragging: bool = false
var _ui_name: Label
var _ui_clip: Label
var _ui_count: Label
var _info: PanelContainer
var _info_box: VBoxContainer
var _info_scroll: ScrollContainer
var _places: PackedStringArray = []
var _pi: int = 0
var _in_places: bool = false
var _photo: TextureRect
var _photo_back: ColorRect
var _help: Label
var _layer: CanvasLayer
var _killing: bool = false


func _ready() -> void:
	for e: Dictionary in ROSTER:
		if ResourceLoader.exists(file_of(e)):
			roster.append(e)
	_build_ui()
	_show(0)
	if start_in_places:
		_toggle_places()


## The model file of a roster line (Katcho people are named inside their pack).
static func file_of(e: Dictionary) -> String:
	return KC + String(e["file"]) if String(e["kind"]) == "kc" else String(e["file"])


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
	_ui_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ui_name.custom_minimum_size = Vector2(620, 0)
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
	_build_info(layer)
	for f: String in ResourceLoader.list_directory(places_dir):
		if f.ends_with(".jpg") or f.ends_with(".png"):
			_places.append(f)
	_places.sort()
	var help := _label(layer, 18, Color(0.6, 0.6, 0.6))
	_help = help
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_left = 56
	help.offset_top = -60


## The info panel on the right: a dark card that scrolls (mouse wheel) if a character's text is long.
func _build_info(layer: CanvasLayer) -> void:
	_info = PanelContainer.new()
	_info.anchor_left = 1.0
	_info.anchor_right = 1.0
	_info.anchor_bottom = 1.0
	_info.offset_left = -676
	_info.offset_right = -48
	_info.offset_top = 48
	_info.offset_bottom = -96
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.025, 0.82)
	sb.border_color = Color(0.32, 0.3, 0.26, 0.7)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(22)
	sb.set_corner_radius_all(3)
	_info.add_theme_stylebox_override(&"panel", sb)
	layer.add_child(_info)
	_info_scroll = ScrollContainer.new()
	_info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_info.add_child(_info_scroll)
	_info_box = VBoxContainer.new()
	_info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_box.add_theme_constant_override(&"separation", 4)
	_info_scroll.add_child(_info_box)


func _fill_info(e: Dictionary) -> void:
	for c: Node in _info_box.get_children():
		c.queue_free()
	var key := String(e["key"])
	var sections: Array = [["cv_h_where", key + "_where"], ["cv_h_role", key + "_role"], ["cv_h_lore", key + "_lore"]]
	if e.get("monster", false):
		sections.append(["cv_h_counter", key + "_counter"])
	if e.has("dream"):
		sections.append(["cv_h_item", "cv_item_" + String(e["dream"])])
	var first := true
	for s: Array in sections:
		var body := tr(StringName(s[1]))
		if body == String(s[1]):
			continue  # no text for this section
		if not first:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 10)
			_info_box.add_child(gap)
		first = false
		var h := _label(_info_box, 16, Color(0.85, 0.72, 0.48))
		h.text = tr(StringName(s[0])).to_upper()
		var b := _label(_info_box, 19, Color(0.86, 0.85, 0.82))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(560, 0)
		b.add_theme_constant_override(&"line_spacing", 2)
		b.text = body
	_info_scroll.scroll_vertical = 0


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
	_info.visible = not _in_places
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
	_ui_clip.text = spot
	_help.text = tr(&"cv_help") + "    " + tr(&"cv_help_places")


func _has_kill(e: Dictionary) -> bool:
	return e.has("kill") and ResourceLoader.exists(String(e["kill"]))


func _show(i: int) -> void:
	_i = wrapi(i, 0, roster.size())
	if _actor != null:
		_actor.queue_free()
	_player = null
	var e: Dictionary = roster[_i]
	_actor = Node3D.new()
	_actor.name = "Actor"
	var stage := get_node_or_null(stage_path) as Node3D
	(stage if stage != null else self).add_child(_actor)
	match String(e["kind"]):
		"kc":
			_make_kc(e)
		"clips":
			_make_clips(e)
		"mx":
			_make_mx(e)
	for hp: Dictionary in e.get("held", []):
		_hold(hp)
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
	if _clips.is_empty():
		_clips = PackedStringArray([tr(&"cv_clip_pose")])
	_clip = 0
	_play()
	_frame.call_deferred()
	var key := String(e["key"])
	_ui_count.text = tr(&"cv_count") % [_i + 1, roster.size(), tr(&"cv_monster") if e.get("monster", false) else tr(&"cv_person")]
	_ui_name.text = tr(StringName(key + "_name"))
	_fill_info(e)
	_help.text = tr(&"cv_help") + ("    " + tr(&"cv_help_places") if not _places.is_empty() else "") + \
			("    " + tr(&"cv_help_kill") if _has_kill(e) else "")


func _play() -> void:
	_clip = wrapi(_clip, 0, _clips.size())
	_ui_clip.text = "%s   (%d / %d)" % [_clips[_clip], _clip + 1, _clips.size()]
	if _player != null and _player.has_animation(_clips[_clip]):
		var a := _player.get_animation(_clips[_clip])
		a.loop_mode = Animation.LOOP_LINEAR
		_player.play(_clips[_clip], 0.2)
	var lift: Dictionary = roster[_i].get("lift", {})
	if _model != null and lift.has(_clips[_clip]):
		_model.position.y = float(lift[_clips[_clip]])
	if _actor != null:
		_actor.position = Vector3.ZERO


func _make_kc(e: Dictionary) -> void:
	_model = (load(file_of(e)) as PackedScene).instantiate() as Node3D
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
	if e.get("ghost_rig", false):
		# the pale woman as in the shop: pale skin, the ruined face kept on her head by LPPaleFace
		var tex := load(VX + "secretary_psx/textures/secretary_mat_baseColor.png") as Texture2D
		for c: Node in _model.find_children("*", "MeshInstance3D", true, false):
			var gm := ShaderMaterial.new()
			gm.shader = load("res://game/shaders/pale_ghost_rig.gdshader")
			gm.set_shader_parameter(&"albedo_tex", tex)
			gm.set_shader_parameter(&"height", float(e["h"]))
			(c as MeshInstance3D).material_override = gm
		var face := LPPaleFace.new()
		face.name = "Face"
		_actor.add_child(face)
	elif String(e["file"]) == WRAPPED or e.has("skin_tex"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(String(e.get("skin_tex", "res://game/assets/itch/the_wrapped/MonsterPSX_Diffuse.png")))
		m.albedo_color = e.get("tint", Color(0.86, 0.84, 0.8))
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.roughness = 1.0
		for c: Node in _model.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).material_override = m
	if e.get("patient", false) and ResourceLoader.exists(PATIENT_SKIN) and ResourceLoader.exists(PATIENT_GOWN):
		# dressed as in the hospital (LPDreamHospital._dress_patients): the clothes (texture "1002") get the gown
		var skin := load(PATIENT_SKIN) as Material
		var gown := load(PATIENT_GOWN) as Material
		for c: Node in _model.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var sm := mi.mesh.surface_get_material(si) as BaseMaterial3D
				var clothes := sm != null and sm.albedo_texture != null and sm.albedo_texture.resource_path.contains("1002")
				mi.set_surface_override_material(si, gown if clothes else skin)
	if e.get("ghost", false):
		# a figure with no clips, moved as in the game (core JHGhostGlide: glide, sway, the tilted head, twitches)
		var gsk := _model.find_children("*", "Skeleton3D", true, false)
		if not gsk.is_empty():
			var gg := JHGhostGlide.new()
			gg.name = "GhostGlide"
			(gsk[0] as Skeleton3D).add_child(gg)
			gg.facing_node = gg.get_path_to(_actor)
		if e.has("glow"):
			var ov := StandardMaterial3D.new()
			ov.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ov.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			ov.albedo_color = Color(0.5, 0.53, 0.6) * float(e["glow"])
			for c: Node in _model.find_children("*", "MeshInstance3D", true, false):
				(c as MeshInstance3D).material_overlay = ov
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


## A Mixamo re-rig as the dreams place it (build_dream_hospital.gd tp_mx_body, build_dream_booth.gd rd_zombiegirl):
## `h` to the top of the head from the skeleton (their mesh boxes ignore it); with "tint", its own textures
## darkened and hard texels (the PS1 look).
func _make_mx(e: Dictionary) -> void:
	_model = (load(String(e["file"])) as PackedScene).instantiate() as Node3D
	_actor.add_child(_model)
	var sk := _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var chain := Transform3D.IDENTITY
	var nd: Node = sk
	while nd != _model:
		chain = (nd as Node3D).transform * chain
		nd = nd.get_parent()
	var top := 0.0
	for b in sk.get_bone_count():
		top = maxf(top, (chain * sk.get_bone_global_rest(b)).origin.y)
	_model.scale = Vector3.ONE * (float(e["h"]) / maxf(top, 0.01))
	if e.has("tint"):
		for c: Node in _model.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var base := mi.mesh.surface_get_material(si) as BaseMaterial3D
				if base == null:
					continue
				var mat := StandardMaterial3D.new()
				mat.albedo_texture = base.albedo_texture
				mat.albedo_color = e["tint"]
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
				mat.roughness = 0.95
				if base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mi.set_surface_override_material(si, mat)
	_player = _first_player()


## Moves the camera so the whole figure fills the frame (the cat, the tall ones), a little to the left of the
## middle so the info panel on the right does not cover it.
func _frame() -> void:
	var cam := get_node_or_null(camera_path) as Camera3D
	if cam == null or _model == null:
		return
	var h: float = float(roster[_i].get("h", 2.4))
	var d := h * 1.7 + 1.0
	var side := h * 0.42 + 0.2
	var look := Vector3(side, h * 0.52, 0)
	var to := Transform3D(Basis.IDENTITY, Vector3(side, h * 0.62 + 0.15, d)).looking_at(look, Vector3.UP)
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
	var e: Dictionary = roster[_i]
	if _killing or _actor == null or not _has_kill(e):
		return
	var style := load(String(e["kill"])) as JHKillStyle
	if style == null:
		return
	_killing = true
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


## Something held in a hand, placed the way the dream places it (build_dream_hospital.gd tp_mx_hold): it follows
## the hand bone (place and turn, not the bone's stretch), keeps its real size ("size" = its longest side in
## metres), turned "rot" and moved "off" in the hand's space; "grip" = the mesh (name glob) whose middle goes to the
## hand (empty: the model's own origin).
func _hold(hp: Dictionary) -> void:
	if _model == null or not ResourceLoader.exists(String(hp["path"])):
		return
	var list := _model.find_children("*", "Skeleton3D", true, false)
	if list.is_empty():
		return
	var sk := list[0] as Skeleton3D
	if sk.find_bone(String(hp["bone"])) < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = String(hp["bone"])
	sk.add_child(att)
	var holder := Node3D.new()
	holder.name = "Held"
	_actor.add_child(holder)
	var prop := (load(String(hp["path"])) as PackedScene).instantiate() as Node3D
	holder.add_child(prop)
	var pb := _bounds(prop)
	prop.scale = Vector3.ONE * (float(hp["size"]) / maxf(pb.size[pb.get_longest_axis_index()], 0.001))
	prop.rotation_degrees = hp["rot"]
	var grip := String(hp.get("grip", ""))
	if grip != "":
		var g := prop.find_children(grip, "MeshInstance3D", true, false)
		if not g.is_empty():
			var mi := g[0] as MeshInstance3D
			var gb := (prop.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb()
			prop.position -= prop.transform * gb.get_center()
	prop.position += hp["off"]
	var rt := RemoteTransform3D.new()
	rt.update_scale = false
	att.add_child(rt)
	rt.remote_path = rt.get_path_to(holder)
