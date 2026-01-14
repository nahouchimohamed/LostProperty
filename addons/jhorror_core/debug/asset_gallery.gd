class_name JHAssetGallery
extends Node3D
## Shows every model on a plain stand under neutral light with a label (name, author, licence,
## AI evidence, triangle count) and a list of sound buttons. R toggles the retro filter so each
## asset can be seen clean. Esc returns to return_scene.
## The stands are laid out when the gallery opens (a debug view, not a game level).

@export var entries: Array[JHGalleryEntry] = []
@export var spacing: float = 2.6
@export var per_row: int = 6
@export var label_font: Font
@export var ui_font: Font
@export_file("*.tscn") var return_scene: String = ""
@export var filter_path: NodePath

var _sound_player: AudioStreamPlayer
var _info: Label


func _ready() -> void:
	_sound_player = AudioStreamPlayer.new()
	_sound_player.bus = &"SFX"
	add_child(_sound_player)
	var models: Array[JHGalleryEntry] = []
	var sounds: Array[JHGalleryEntry] = []
	for e: JHGalleryEntry in entries:
		if e.scene_path != "":
			models.append(e)
		if e.sound != null:
			sounds.append(e)
	for i in models.size():
		_add_stand(models[i], i)
	_build_sound_panel(sounds)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _add_stand(e: JHGalleryEntry, i: int) -> void:
	var pos := Vector3((i % per_row) * spacing, 0.0, -(i / per_row) * spacing * 1.4)
	var stand := Node3D.new()
	stand.name = "Stand_%02d" % i
	stand.position = pos
	add_child(stand)
	var ps := load(e.scene_path) as PackedScene
	var tris := 0
	var resized := false
	if ps != null:
		var inst := ps.instantiate() as Node3D
		inst.scale = Vector3.ONE * e.scale
		inst.rotation_degrees = e.rotation_deg
		stand.add_child(inst)
		tris = count_triangles(inst)
		# Files in odd units (centimetres, or no unit at all) would fill the hall: show them at 1.2 m.
		var box := _world_aabb(inst)
		var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
		if longest > 3.0 or longest < 0.03:
			inst.scale *= 1.2 / maxf(longest, 0.000001)
			resized = true
			box = _world_aabb(inst)
		inst.global_position += stand.global_position - Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var label := Label3D.new()
	label.text = "%s%s\n%s\n%s\n%s\n%s" % [e.display_name, "  (resized)" if resized else "", e.author, e.licence, e.ai_evidence, tr(&"gallery_tris") % tris]
	label.font_size = 28
	label.pixel_size = 0.0022
	label.outline_size = 6
	label.width = 700.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.position = Vector3(0, 2.15, 0.6)
	if label_font != null:
		label.font = label_font
	stand.add_child(label)


static func _world_aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var list: Array[Node] = [n]
	list.append_array(n.find_children("*", "MeshInstance3D", true, false))
	for c: Node in list:
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


static func count_triangles(n: Node) -> int:
	var t := 0
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var m := (n as MeshInstance3D).mesh
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			if idx != null and (idx as PackedInt32Array).size() > 0:
				t += (idx as PackedInt32Array).size() / 3
			else:
				t += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	for c: Node in n.get_children():
		t += count_triangles(c)
	return t


func _build_sound_panel(sounds: Array[JHGalleryEntry]) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	panel.custom_minimum_size = Vector2(430, 0)
	layer.add_child(panel)
	var v := VBoxContainer.new()
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(420, 900)
	panel.add_child(scroll)
	scroll.add_child(v)
	_info = Label.new()
	_info.text = tr(&"gallery_help")
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(400, 0)
	if ui_font != null:
		_info.add_theme_font_override(&"font", ui_font)
	v.add_child(_info)
	for e: JHGalleryEntry in sounds:
		var b := Button.new()
		b.text = "▶ %s (%s, %s)" % [e.display_name, e.author, e.licence]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.custom_minimum_size = Vector2(400, 0)
		if ui_font != null:
			b.add_theme_font_override(&"font", ui_font)
		b.add_theme_font_size_override(&"font_size", 16)
		b.pressed.connect(func() -> void:
			_sound_player.stream = e.sound
			_sound_player.play())
		v.add_child(b)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_R:
			var f := get_node_or_null(filter_path)
			if f != null and f.has_method(&"cycle_forced"):
				f.call(&"cycle_forced")
		elif k == KEY_TAB:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		elif k == KEY_ESCAPE and return_scene != "":
			get_tree().change_scene_to_file(return_scene)
