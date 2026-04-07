extends SceneTree
## Films the trailer with Godot's movie maker (camera moves through the real level, captions, title card).
## Run (window): tools\godot.cmd --path . --resolution 1280x720 --write-movie build/trailer/raw.avi --fixed-fps 30 -s res://tools/record_trailer.gd
## Then: ffmpeg mixes in game/assets/itch/threshold/AMB/AMB_02.wav and encodes build/trailer/LostProperty_trailer.mp4.
var cam: Camera3D
var cs: Node
var overlay: CanvasLayer
var black: ColorRect
var cap_en: Label
var cap_ja: Label
var font: Font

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
	tw.tween_property(cap_en, "modulate:a", 1.0, 0.6)
	tw.parallel().tween_property(cap_ja, "modulate:a", 1.0, 0.6)
	tw.tween_interval(maxf(seconds - 1.4, 0.2))
	tw.tween_property(cap_en, "modulate:a", 0.0, 0.8)
	tw.parallel().tween_property(cap_ja, "modulate:a", 0.0, 0.8)

func fade(to: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(black, "color:a", to, seconds)
	await tw.finished

## Moves the camera from a to b over `seconds`, always looking at `look` (or moving its look point too).
func dolly(a: Vector3, b: Vector3, look_a: Vector3, look_b: Vector3, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		var k := t / seconds
		k = k * k * (3.0 - 2.0 * k) * 0.6 + k * 0.4
		cam.global_position = a.lerp(b, k)
		cam.look_at(look_a.lerp(look_b, k), Vector3.UP)
		await process_frame
		t += 1.0 / 30.0

func _run() -> void:
	font = load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf")
	var story := root.get_node("Story")
	story.call("new_game")
	story.call("set_flag", &"run_night", 5)
	story.call("add_count", &"run_calls_answered")
	change_scene_to_file("res://game/levels/night_walk/night_walk.tscn")
	await create_timer(3.0).timeout
	cs = current_scene
	for c: Node in root.find_children("*", "CanvasLayer", true, false):
		if not String(c.name).begins_with("RetroFilter"):
			(c as CanvasLayer).visible = false
	var dt := root.get_node_or_null("DevTools") as CanvasLayer
	if dt != null:
		dt.process_mode = Node.PROCESS_MODE_DISABLED
		dt.visible = false
	var p := get_first_node_in_group(&"player") as Node3D
	p.set(&"controls_enabled", false)
	p.set_process(false)
	p.global_position = Vector3(30, 0, 40)  # out of every shot
	cam = Camera3D.new()
	cam.fov = 62.0
	cs.add_child(cam)
	cam.make_current()
	overlay = CanvasLayer.new()
	overlay.layer = 95
	root.add_child(overlay)
	black = ColorRect.new()
	black.color = Color(0, 0, 0, 1)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(black)
	cap_en = _label(40, 300)
	cap_ja = _label(28, 352)
	var st := cs.find_child("MazeStalker", true, false)
	var ev := cs.find_child("NightEvents", true, false)
	story.call("clear_flag", &"lost_door_open")

	# 1: black, the shop's name
	caption("Yoake Mart. Open all night.", "夜明けマート。二十四時間営業。", 3.0)
	await create_timer(3.0).timeout
	# 2: the street in the rain, the lit shop across the road
	cam.global_position = Vector3(8.2, 1.7, -12.9)
	fade(0.0, 1.2)
	await dolly(Vector3(8.2, 1.7, -12.9), Vector3(8.2, 1.6, -17.2), Vector3(8.2, 1.4, -24.0), Vector3(8.0, 1.5, -24.0), 5.0)
	# 3: inside, down the aisle
	caption("You took the night shift.", "夜勤を引き受けた。", 4.0)
	var aisle := (cs.find_child("Shot_Aisle", true, false) as Node3D).global_position
	await dolly(aisle + Vector3(0, 1.6, 0.6), aisle + Vector3(0, 1.6, -2.4), aisle + Vector3(0, 1.4, -6.0), aisle + Vector3(0, 1.4, -6.0), 4.0)
	# 4: the pale customer at the till
	var pale := cs.find_child("PaleWoman", true, false) as Node3D
	var spot := cs.find_child("PaleSpot", true, false) as Node3D
	pale.global_transform = spot.global_transform
	pale.visible = true
	var clerk := (cs.find_child("ClerkCounter", true, false) as Node3D).global_position
	var face := pale.global_position + Vector3(0, 1.47, 0)
	var dir := (clerk - pale.global_position)
	dir.y = 0
	dir = dir.normalized()
	caption("Some of them come back for what they lost.", "なくした物を、取りに来る客もいる。", 4.5)
	await dolly(face + dir * 2.2 + Vector3(0, 0.15, 0), face + dir * 0.75 + Vector3(0, 0.02, 0), face, face, 4.5)
	pale.visible = false
	# 5: the rusty door at the end of the back corridor
	await fade(1.0, 0.25)
	cam.global_position = Vector3(9.0, 1.6, -32.9)
	fade(0.0, 0.4)
	caption("Never open the Lost Property door.", "遺失物の扉は、決して開けないこと。", 4.0)
	await dolly(Vector3(9.0, 1.6, -32.9), Vector3(4.6, 1.55, -33.0), Vector3(2.0, 1.2, -33.1), Vector3(2.0, 1.15, -33.1), 4.0)
	# 6: it is open. stairs, a long way down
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
	await dolly(Vector3(0.5, 1.6, -33.4), Vector3(0.5, -0.6, -36.4), Vector3(0.5, -1.4, -39.6), Vector3(0.5, -1.8, -41.0), 4.5)
	# 7: the maze, and something standing at the end of a corridor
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
	# Haru's phone light: the corridor in a beam, the thing at the end of it
	var torch := SpotLight3D.new()
	torch.spot_range = 14.0
	torch.spot_angle = 22.0
	torch.light_energy = 3.0
	torch.light_color = Color(0.92, 0.95, 1.0)
	cam.add_child(torch)
	await fade(1.0, 0.2)
	fade(0.0, 0.5)
	caption("It only moves when you are not looking.", "あれは、見ていない時だけ動く。", 5.0)
	var fwd := (b - a).normalized()
	await dolly(a + Vector3(0, 1.6, 0) - fwd * 0.8, a + Vector3(0, 1.6, 0) + fwd * 0.6, b + Vector3(0, 1.7, 0), b + Vector3(0, 1.8, 0), 5.0)
	# 8: look away... and back
	await dolly(cam.global_position, cam.global_position, b + Vector3(0, 1.8, 0), cam.global_position + Vector3(fwd.z, 0, -fwd.x) * 3.0 + Vector3(0, 0, 0), 0.6)
	await create_timer(1.2).timeout
	cust.global_position = cam.global_position + fwd * 1.5 - Vector3(0, 1.6, 0)
	cust.look_at(Vector3(cam.global_position.x, cust.global_position.y, cam.global_position.z), Vector3.UP, true)
	await dolly(cam.global_position, cam.global_position, cam.global_position + Vector3(fwd.z, 0, -fwd.x) * 3.0, cust.global_position + Vector3(0, 1.75, 0), 0.18)
	JHJumpscare.hit(ev, [ev.get(&"scare_impact"), ev.get(&"scare_hit"), ev.get(&"shriek")] as Array[AudioStream], 6.0)
	await create_timer(0.7).timeout
	torch.queue_free()
	black.color.a = 1.0
	await create_timer(1.6).timeout
	# 9: title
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
