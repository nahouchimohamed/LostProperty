class_name JHJumpscare
extends RefCounted
## The moment of a jump scare, the same everywhere so every scare lands as hard: several loud sounds
## layered at once (an impact, a shriek, a sub hit), a white flash that turns red and fades, the view
## jolting back with the field of view punched in, and a hard shake that dies away.
## The master bus has a limiter, so stacking loud sounds stays loud without crackling.


## Fires the scare. `host` is any node in the tree (the sounds and the flash are its children for a moment).
## Long sounds (a sting with a tail) are faded out after `cut_after` seconds.
static func hit(host: Node, sounds: Array[AudioStream], volume_db: float = 6.0, strength: float = 1.0, cut_after: float = 3.0) -> void:
	if host == null or not host.is_inside_tree():
		return
	for s: AudioStream in sounds:
		if s == null:
			continue
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = &"SFX"
		p.volume_db = volume_db
		host.add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
		if s.get_length() > cut_after + 0.5:
			var tw := p.create_tween()
			tw.tween_interval(cut_after)
			tw.tween_property(p, "volume_db", -60.0, 1.5)
			tw.tween_callback(p.queue_free)
	_flash(host, strength)
	_punch(host, strength)
	shake(host, 0.8 * strength, 0.09 * strength)


## A full-screen flash: almost white for two frames, then dark red, then gone.
static func _flash(host: Node, strength: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Color(1.0, 0.92, 0.9, 0.85 * clampf(strength, 0.0, 1.0))
	layer.add_child(r)
	host.add_child(layer)
	var tw := host.create_tween()
	tw.tween_interval(0.05)
	tw.tween_property(r, "color", Color(0.45, 0.0, 0.0, 0.55 * clampf(strength, 0.0, 1.0)), 0.08)
	tw.tween_property(r, "color", Color(0.2, 0.0, 0.0, 0.0), 0.7)
	tw.tween_callback(layer.queue_free)


## The view snaps in (narrower field of view) and eases back out.
static func _punch(host: Node, strength: float) -> void:
	var cam := host.get_viewport().get_camera_3d()
	if cam == null:
		return
	var fov := cam.fov
	var tw := host.create_tween()
	tw.tween_property(cam, "fov", fov - 14.0 * strength, 0.06)
	tw.tween_property(cam, "fov", fov, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Shakes the view for `seconds`, `amount` metres at the start and fading out.
static func shake(host: Node, seconds: float, amount: float) -> void:
	var cam := host.get_viewport().get_camera_3d()
	if cam == null:
		return
	var t := 0.0
	while t < seconds and host.is_inside_tree() and is_instance_valid(cam):
		var k := amount * (1.0 - t / seconds)
		cam.h_offset = randf_range(-k, k)
		cam.v_offset = randf_range(-k, k)
		await host.get_tree().process_frame
		t += host.get_process_delta_time()
	if is_instance_valid(cam):
		cam.h_offset = 0.0
		cam.v_offset = 0.0
