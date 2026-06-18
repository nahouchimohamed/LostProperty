extends SceneTree
## Films the trailer with Godot's movie maker (camera moves through the real levels, captions, title card):
## the shop at night, the pale customer, the desk of lost things, the five dreams, the door, the maze, the title.
## Run (window): tools\godot.cmd --path . --resolution 1280x720 --write-movie build/trailer/raw.avi --fixed-fps 30 -s res://tools/record_trailer.gd
## Then: python -I tools/make_trailer.py (mixes in the ambience and encodes build/trailer/LostProperty_trailer.mp4).
var cam: Camera3D
var cs: Node
var overlay: CanvasLayer
var black: ColorRect
var cap_en: Label
var cap_ja: Label
var font: Font
var story: Node


func _initialize() -> void:
	_run.call_deferred()


func _label(size: int, y: float) -> Label:
	var l := Label.new()
	l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", Color(0.92, 0.9, 0.86))
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.offset_top = y
	l.offset_bottom = y
	l.modulate.a = 0.0
	overlay.add_child(l)
	return l


func caption(en: String, ja: String, seconds: float) -> void:
	cap_en.text = en
	cap_ja.text = ja
	var tw := create_tween()
	tw.tween_property(cap_en, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(cap_ja, "modulate:a", 1.0, 0.5)
	tw.tween_interval(maxf(seconds - 1.2, 0.2))
	tw.tween_property(cap_en, "modulate:a", 0.0, 0.7)
	tw.parallel().tween_property(cap_ja, "modulate:a", 0.0, 0.7)


func fade(to: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(black, "color:a", to, seconds)
	await tw.finished


## Moves the camera from a to b over `seconds`, looking from look_a towards look_b.
func dolly(a: Vector3, b: Vector3, look_a: Vector3, look_b: Vector3, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		var k := t / seconds
		k = k * k * (3.0 - 2.0 * k) * 0.6 + k * 0.4
		cam.global_position = a.lerp(b, k)
		var look := look_a.lerp(look_b, k)
		if not look.is_equal_approx(cam.global_position):
			cam.look_at(look, Vector3.UP)
		await process_frame
		t += 1.0 / 30.0


## A slow push forward from one of a level's Shot_ markers, at eye height.
func push_from(marker: String, seconds: float, dist: float = 2.0, eye: float = 1.6, tilt: float = 0.0) -> void:
	var m := cs.find_child(marker, true, false) as Node3D
	if m == null:
		push_warning("trailer: no marker " + marker)
		await create_timer(seconds).timeout
		return
	var fwd := -m.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var a := m.global_position + Vector3(0, eye, 0)
	var b := a + fwd * dist
	await dolly(a, b, a + fwd * 8.0 + Vector3(0, tilt, 0), b + fwd * 8.0 + Vector3(0, tilt, 0), seconds)


## Loads a level, hides its HUD and the player, and puts our own camera in it.
func enter(path: String, night: int, flags: Array[StringName] = []) -> void:
	story.call("new_game")
	story.call("set_flag", &"run_night", night)
	for f: StringName in flags:
		story.call("set_flag", f, true)
	change_scene_to_file(path)
	await create_timer(1.0).timeout
	cs = current_scene
	for c: Node in root.find_children("*", "CanvasLayer", true, false):
		if c != overlay and not String(c.name).begins_with("RetroFilter"):
			(c as CanvasLayer).visible = false
	var dt := root.get_node_or_null("DevTools") as CanvasLayer
	if dt != null:
		dt.process_mode = Node.PROCESS_MODE_DISABLED
		dt.visible = false
	var p := get_first_node_in_group(&"player") as Node3D
	if p != null:
		p.set(&"controls_enabled", false)
		p.process_mode = Node.PROCESS_MODE_DISABLED
		p.global_position = Vector3(0, -200, 0)  # out of every shot
	# the level's own script would steer its monsters and events: let the trailer do that
	cs.set_process(false)
	cs.set_physics_process(false)
	cam = Camera3D.new()
	cam.fov = 62.0
	cs.add_child(cam)
	cam.make_current()


func torch(energy: float = 2.4, angle: float = 30.0, colour: Color = Color(0.92, 0.95, 1.0)) -> SpotLight3D:
	var t := SpotLight3D.new()
	t.spot_range = 16.0
	t.spot_angle = angle
	t.light_energy = energy
	t.light_color = colour
	t.shadow_enabled = true
	cam.add_child(t)
	return t


## Stands a monster `dist` metres ahead of a marker, facing it, frozen in its current pose.
func stage(monster: String, marker: String, dist: float, side: float = 0.0) -> Node3D:
	var n := cs.find_child(monster, true, false) as Node3D
	var m := cs.find_child(marker, true, false) as Node3D
	if n == null or m == null:
		return null
	var fwd := -m.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP)
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	n.visible = true
	n.global_position = m.global_position + fwd * dist + right * side
	var face := m.global_position
	face.y = n.global_position.y
	if not face.is_equal_approx(n.global_position):
		n.look_at(face, Vector3.UP, true)
	return n


func cut(seconds: float = 0.25) -> void:
	await fade(1.0, seconds)


func _run() -> void:
	font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	story = root.get_node("Story")
	overlay = CanvasLayer.new()
	overlay.layer = 95
	root.add_child(overlay)
	black = ColorRect.new()
	black.color = Color(0, 0, 0, 1)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(black)
	cap_en = _label(40, 300)
	cap_ja = _label(28, 352)

	# --- the shop, night 2 ----------------------------------------------------
	await enter("res://game/levels/night_walk/night_walk.tscn", 2)
	caption("Yoake Mart. Open all night.", "夜明けマート。二十四時間営業。", 3.0)
	await create_timer(3.0).timeout
	cam.global_position = Vector3(8.2, 1.7, -12.9)
	fade(0.0, 1.2)
	await dolly(Vector3(8.2, 1.7, -12.9), Vector3(8.2, 1.6, -17.2), Vector3(8.2, 1.4, -24.0), Vector3(8.0, 1.5, -24.0), 4.5)
	caption("You took the night shift.", "夜勤を引き受けた。", 3.5)
	var aisle := (cs.find_child("Shot_Aisle", true, false) as Node3D).global_position
	await dolly(aisle + Vector3(0, 1.6, 0.6), aisle + Vector3(0, 1.6, -2.4), aisle + Vector3(0, 1.4, -6.0), aisle + Vector3(0, 1.4, -6.0), 3.5)
	var pale := cs.find_child("PaleWoman", true, false) as Node3D
	var spot := cs.find_child("PaleSpot", true, false) as Node3D
	if pale != null and spot != null:
		pale.global_transform = spot.global_transform
		pale.visible = true
		var clerk := (cs.find_child("ClerkCounter", true, false) as Node3D).global_position
		var face := pale.global_position + Vector3(0, 1.47, 0)
		var dir := clerk - pale.global_position
		dir.y = 0
		dir = dir.normalized()
		caption("People leave things behind.", "人は、物を置いていく。", 4.0)
		await dolly(face + dir * 2.2 + Vector3(0, 0.15, 0), face + dir * 0.75 + Vector3(0, 0.02, 0), face, face, 4.0)
		pale.visible = false
	# the desk of lost things in the back corridor
	await cut()
	var crate := cs.find_child("Shot_LostCrate", true, false) as Node3D
	fade(0.0, 0.4)
	caption("Take one home.", "ひとつ、持って帰る。", 3.5)
	var c0 := crate.global_position + Vector3(0, 1.65, 0)
	await dolly(c0, c0 + Vector3(0, -0.15, -0.9), c0 + Vector3(0, -0.75, -2.0), c0 + Vector3(0, -0.85, -2.0), 3.5)
	await cut(0.5)
	caption("Dream its owner's last night.", "持ち主の、最後の夜を夢に見る。", 3.0)
	await create_timer(3.0).timeout

	# --- the five dreams ------------------------------------------------------
	# The Tape: a hospital, the thing in the doctor's coat at the end of the corridor
	await enter("res://game/levels/dreams/hospital.tscn", 2, [&"tape_filmed_room4"])
	torch(2.6, 26.0)
	stage("Doctor", "Shot_CorrD", 7.0)
	fade(0.0, 0.3)
	caption("The Tape", "テープ", 3.2)
	await push_from("Shot_CorrD", 3.6, 2.2, 1.55)
	await cut()
	# The Radio: the guard booth, writing on the glass
	await enter("res://game/levels/dreams/booth.tscn", 2)
	for nm: String in ["Blood1", "Blood2"]:
		var bl := cs.find_child(nm, true, false) as Node3D
		if bl != null:
			bl.visible = true
	torch(1.6, 40.0, Color(0.85, 0.92, 1.0))
	fade(0.0, 0.3)
	caption("The Radio", "無線機", 3.2)
	await push_from("Shot_Booth", 3.6, 1.0, 1.6)
	await cut()
	# The Pocket Watch: the clock that has not struck in thirteen years
	await enter("res://game/levels/dreams/watch.tscn", 2)
	torch(2.2, 34.0, Color(1.0, 0.85, 0.65))
	fade(0.0, 0.3)
	caption("The Pocket Watch", "懐中時計", 3.2)
	await dolly(Vector3(0.6, 1.55, 3.6), Vector3(0.45, 1.6, 2.5), Vector3(-0.8, 1.6, 1.7), Vector3(-0.85, 1.75, 1.7), 3.6)
	await cut()
	# The Cassette: a school at night, もういいかい？ on the board
	await enter("res://game/levels/dreams/cassette.tscn", 2)
	torch(2.0, 24.0, Color(1.0, 0.93, 0.8))
	fade(0.0, 0.3)
	caption("The Cassette", "カセット", 3.2)
	await push_from("Shot_2ABoard", 3.6, 1.4, 1.5)
	await cut()
	# The Binoculars: the shrine path, the lantern, something following
	await enter("res://game/levels/dreams/binoculars.tscn", 2)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.68, 0.36)
	lamp.light_energy = 3.2
	lamp.omni_range = 14.0
	lamp.shadow_enabled = true
	cam.add_child(lamp)
	lamp.position = Vector3(0.3, -0.45, -0.3)
	fade(0.0, 0.3)
	caption("The Binoculars", "双眼鏡", 3.2)
	stage("Follower", "Shot_Grove", 9.0, 1.2)
	await push_from("Shot_Grove", 3.6, 2.0, 1.6)
	await cut()

	# --- night 5: the door, the maze --------------------------------------------
	await enter("res://game/levels/night_walk/night_walk.tscn", 5)
	var st := cs.find_child("MazeStalker", true, false)
	var ev := cs.find_child("NightEvents", true, false)
	story.call("clear_flag", &"lost_door_open")
	cam.global_position = Vector3(9.0, 1.6, -32.9)
	fade(0.0, 0.4)
	caption("Never open the Lost Property door.", "遺失物の扉は、決して開けないこと。", 3.5)
	await dolly(Vector3(9.0, 1.6, -32.9), Vector3(4.6, 1.55, -33.0), Vector3(2.0, 1.2, -33.1), Vector3(2.0, 1.15, -33.1), 3.5)
	await fade(1.0, 0.15)
	story.call("set_flag", &"lost_door_open", true)
	var sl := SpotLight3D.new()
	sl.light_energy = 0.6
	sl.spot_range = 10.0
	sl.spot_angle = 48.0
	sl.spot_attenuation = 1.6
	sl.spot_angle_attenuation = 2.2
	sl.shadow_enabled = true
	cam.add_child(sl)
	await create_timer(0.5).timeout
	fade(0.0, 0.6)
	await dolly(Vector3(0.5, 1.6, -33.4), Vector3(0.5, -0.6, -36.4), Vector3(0.5, -1.4, -39.6), Vector3(0.5, -1.8, -41.0), 4.0)
	# a straight corridor three cells long, the thing at the end of it
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var line_a := Vector2i(-1, -1)
	var line_b := Vector2i(-1, -1)
	for y in range(3, 12):
		for x in 12:
			if line_a.x >= 0:
				break
			for d in 4:
				var c := Vector2i(x, y)
				var cc := c
				var ok := true
				for i in 3:
					if not st.call(&"is_open", cc, d):
						ok = false
						break
					cc += dirs[d]
				if ok:
					line_a = c
					line_b = cc
					break
	var a: Vector3 = st.call(&"centre", line_a)
	var b: Vector3 = st.call(&"centre", line_b)
	var cust := cs.find_child("Custodian", true, false) as Node3D
	cust.global_position = b
	cust.look_at(Vector3(a.x, b.y, a.z), Vector3.UP, true)
	cust.visible = true
	var t2 := torch(3.0, 22.0)
	await fade(1.0, 0.2)
	fade(0.0, 0.5)
	caption("It only moves when you are not looking.", "あれは、見ていない時だけ動く。", 4.5)
	var fwd := (b - a).normalized()
	await dolly(a + Vector3(0, 1.6, 0) - fwd * 0.8, a + Vector3(0, 1.6, 0) + fwd * 0.6, b + Vector3(0, 1.7, 0), b + Vector3(0, 1.8, 0), 4.5)
	await dolly(cam.global_position, cam.global_position, b + Vector3(0, 1.8, 0), cam.global_position + Vector3(fwd.z, 0, -fwd.x) * 3.0, 0.6)
	await create_timer(1.2).timeout
	cust.global_position = cam.global_position + fwd * 1.5 - Vector3(0, 1.6, 0)
	cust.look_at(Vector3(cam.global_position.x, cust.global_position.y, cam.global_position.z), Vector3.UP, true)
	await dolly(cam.global_position, cam.global_position, cam.global_position + Vector3(fwd.z, 0, -fwd.x) * 3.0, cust.global_position + Vector3(0, 1.75, 0), 0.18)
	JHJumpscare.hit(ev, [ev.get(&"scare_impact"), ev.get(&"scare_hit"), ev.get(&"shriek")] as Array[AudioStream], 6.0)
	await create_timer(0.7).timeout
	t2.queue_free()
	black.color.a = 1.0
	await create_timer(1.6).timeout

	# --- title ------------------------------------------------------------------
	var t_ja := _label(120, -50)
	t_ja.text = "忘れ物"
	var t_en := _label(40, 75)
	t_en.text = "L O S T   P R O P E R T Y"
	var t_tag := _label(26, 150)
	t_tag.text = "Everything left behind needs a name.   忘れ物には、名前が要る。"
	var tw := create_tween()
	tw.tween_property(t_ja, "modulate:a", 1.0, 1.2)
	tw.parallel().tween_property(t_en, "modulate:a", 1.0, 1.6)
	tw.tween_property(t_tag, "modulate:a", 0.8, 1.0)
	await create_timer(5.5).timeout
	quit()
