extends JHTestCase
## Core JHKillSequence: a kill runs to black, takes the controls, and release() puts everything back.


func test_kill_runs_and_restores() -> void:
	var root := Node3D.new()
	tree.root.add_child(root)
	var p := (load("res://addons/jhorror_core/player/fp_player.tscn") as PackedScene).instantiate() as JHPlayer
	root.add_child(p)
	p.set_physics_process(false)
	var hud := CanvasLayer.new()
	root.add_child(hud)
	var m := Node3D.new()
	root.add_child(m)
	m.global_position = Vector3(0, 0, -3)
	var s := JHKillStyle.new()
	s.start_distance = 1.5
	s.steps = [{"do": "turn", "t": 0.1}, {"do": "approach", "to": 0.5, "t": 0.1}, {"do": "wait", "t": 0.2},
		{"do": "tilt", "deg": 30.0, "t": 0.05}, {"do": "pose", "turns": {"@head": Vector3(0, 0, 30)}, "t": 0.1},
		{"do": "clip", "names": ["Nope"], "else": [{"do": "wait", "t": 0.05}]}, {"do": "black", "t": 0.05}]
	var fov := p.camera.fov
	var k := JHKillSequence.start(root, p, m, s, [hud])
	await frames(3)
	check(not p.controls_enabled, "controls taken")
	check(not hud.visible, "HUD hidden")
	await k.finished
	check(m.global_position.distance_to(p.global_position) < 1.2, "it came close")
	k.release()
	check(m.global_position.is_equal_approx(Vector3(0, 0, -3)), "monster put back")
	check(hud.visible, "HUD shown again")
	check(is_equal_approx(p.camera.fov, fov), "view put back")
	check(is_equal_approx(p.head.rotation.z, 0.0), "roll put back")
	root.queue_free()
	await frames(2)
