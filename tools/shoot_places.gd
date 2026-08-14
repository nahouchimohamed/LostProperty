extends SceneTree
## Takes the screenshots for the character viewer's Places pages: every level, from its "Shot_*" markers
## (a few per level), lit by a soft light at the camera so the layout can be seen. Saves
## game/levels/characters/places/<nn>_<place>__<marker>.jpg. Needs a window (not headless):
## tools\godot.cmd --path . -s res://tools/shoot_places.gd

const OUT := "res://game/levels/characters/places/"
## place key, scene, night, how many markers at most (spread over the list), markers to always include
const PLACES := [
	["home", "res://game/levels/apartment/apartment.tscn", 2, 4, []],
	["street", "res://game/levels/night_walk/night_walk.tscn", 2, 10, ["Shot_Alley", "Shot_AlleyJog", "Shot_AlleyFar", "Shot_AlleyFromRoad", "Shot_Aisle", "Shot_Fridges", "Shot_LostCrate"]],
	["tape", "res://game/levels/dreams/hospital.tscn", 2, 8, []],
	["radio", "res://game/levels/dreams/booth.tscn", 2, 8, []],
	["watch", "res://game/levels/dreams/watch.tscn", 2, 8, []],
	["cassette", "res://game/levels/dreams/cassette.tscn", 2, 8, []],
	["binoculars", "res://game/levels/dreams/binoculars.tscn", 2, 8, []],
]

var _n: int = 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for f: String in DirAccess.get_files_at(OUT):
		if f.ends_with(".jpg"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + f))
	var story: Node = root.get_node("Story")
	for p: Array in PLACES:
		story.call("new_game")
		story.call("set_flag", &"run_night", p[2])
		change_scene_to_file(p[1])
		await create_timer(2.5).timeout
		var cs := current_scene
		for c: Node in root.find_children("*", "CanvasLayer", true, false):
			if not String(c.name).begins_with("RetroFilter"):
				(c as CanvasLayer).visible = false
		var dt := root.get_node_or_null("DevTools") as CanvasLayer
		if dt != null:
			dt.visible = false
			dt.process_mode = Node.PROCESS_MODE_DISABLED
		var pl := get_first_node_in_group(&"player") as Node3D
		if pl != null:
			pl.process_mode = Node.PROCESS_MODE_DISABLED
			pl.global_position = Vector3(0, -200, 0)
		cs.set_process(false)
		cs.set_physics_process(false)
		var cam := Camera3D.new()
		cam.fov = 70.0
		cs.add_child(cam)
		cam.make_current()
		var lamp := OmniLight3D.new()
		lamp.light_energy = 2.2
		lamp.omni_range = 14.0
		lamp.omni_attenuation = 0.6
		lamp.light_color = Color(1.0, 0.95, 0.88)
		cam.add_child(lamp)
		var marks: Array[Node3D] = []
		for m: Node in cs.find_children("Shot*", "Marker3D", true, false):
			marks.append(m as Node3D)
		if marks.size() < 3:
			# a level without camera spots: its other markers (where things happen) will do
			var mk := cs.get_node_or_null("Markers")
			for m: Node in (mk.get_children() if mk != null else []):
				if m is Marker3D and m.global_position.y < 3.0:
					marks.append(m as Node3D)
		var pick: Array[Node3D] = []
		for m: Node3D in marks:
			if String(m.name) in p[4]:
				pick.append(m)
		var want: int = p[3]
		var rest := marks.filter(func(m: Node3D) -> bool: return not pick.has(m))
		var step := maxf(1.0, float(rest.size()) / maxf(1.0, float(want - pick.size())))
		var k := 0.0
		while pick.size() < want and int(k) < rest.size():
			pick.append(rest[int(k)])
			k += step
		for m: Node3D in pick:
			var fwd := -m.global_basis.z
			fwd.y = 0.0
			fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
			var at := m.global_position + Vector3(0, 1.6, 0)
			fwd = _open_way(cam, at, fwd)
			# step back from the spot a little, so the view is not pressed against what it looks at
			at -= fwd * minf(1.2, _clear(cam, at, -fwd) - 0.3)
			cam.global_position = at
			cam.look_at(at + fwd * 5.0 + Vector3(0, -0.4, 0), Vector3.UP)
			await create_timer(0.5).timeout
			var img := root.get_viewport().get_texture().get_image()
			img.resize(1280, 720)
			_n += 1
			img.save_jpg(OUT + "%02d_%s__%s.jpg" % [_n, p[0], m.name], 0.85)
			print("shot ", _n, " ", p[0], " ", m.name)
		cam.queue_free()
	quit()


## How far the view can see from `at` along `dir` before a wall (up to 20 m).
func _clear(cam: Camera3D, at: Vector3, dir: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at, at + dir * 20.0)
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
	return 20.0 if hit.is_empty() else at.distance_to(hit["position"])


## The marker's own direction, unless it faces a wall within 2.5 m: then the most open way round.
func _open_way(cam: Camera3D, at: Vector3, fwd: Vector3) -> Vector3:
	if _clear(cam, at, fwd) >= 2.5:
		return fwd
	var best := fwd
	var best_d := 0.0
	for i in 16:
		var d := fwd.rotated(Vector3.UP, TAU * i / 16.0)
		var c := _clear(cam, at, d)
		if c > best_d + 0.5:
			best_d = c
			best = d
	return best
