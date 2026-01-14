extends JHTestCase
## Walkability and reach: flood-fills the floor from where Haru stands up (capsule-sized steps),
## then checks every interactive object can be looked at, within reach, from a walkable spot,
## without a wall in the way. Also checks the player cannot reach outside the apartment.

const STEP := 0.1
const RADIUS := 0.23


func test_everything_reachable() -> void:
	Story.reset()
	var lvl := (load("res://game/levels/apartment/apartment.tscn") as PackedScene).instantiate()
	lvl.set(&"skip_opening", true)
	tree.root.add_child(lvl)
	tree.current_scene = lvl
	await physics_frames(4)
	var space := (lvl as Node3D).get_world_3d().direct_space_state
	var player := lvl.get_node("Player") as JHPlayer
	# balcony door open, so the balcony counts
	Story.set_flag(&"balcony_open", true)
	await physics_frames(30)

	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 3
	q.exclude = [player.get_rid()]

	var walk: Dictionary = {}  # Vector2i -> true
	var start := player.global_position
	var s := Vector2i(roundi(start.x / STEP), roundi(start.z / STEP))
	var todo: Array[Vector2i] = [s]
	var seen: Dictionary = {s: true}
	var min_x := 999.0
	var max_x := -999.0
	var min_z := 999.0
	var max_z := -999.0
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		var p := Vector3(c.x * STEP, 0.0, c.y * STEP)
		var down := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.4, p + Vector3.DOWN * 0.3, 3)
		var hit := space.intersect_ray(down)
		if hit.is_empty():
			continue
		var fy: float = (hit["position"] as Vector3).y
		q.transform = Transform3D(Basis(), Vector3(p.x, fy + 0.08 + 0.75 + 0.06, p.z))
		if not space.intersect_shape(q, 1).is_empty():
			continue
		walk[c] = fy
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_z = minf(min_z, p.z)
		max_z = maxf(max_z, p.z)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if not seen.has(n) and walk.size() < 20000:
				seen[n] = true
				todo.append(n)
	print("walkable cells: %d, x %.2f..%.2f, z %.2f..%.2f" % [walk.size(), min_x, max_x, min_z, max_z])
	check(walk.size() > 300, "a reasonable walkable area")
	check(min_x > -9.7 and max_x < -6.4 and min_z > -8.0 and max_z < 1.2, "walkable area stays inside the apartment and balcony")

	# every interaction body
	var bodies: Array[CollisionObject3D] = []
	for n: Node in lvl.get_node("Chores").find_children("*", "CollisionObject3D", true, false):
		if n.has_meta(&"jh_targets"):
			bodies.append(n as CollisionObject3D)
	var unreachable: PackedStringArray = []
	# dishes stacked in the sink: a lower one is only reachable once the ones above are taken
	var above := {"Chores/Dishes/Plate1/Pick": ["Chores/Dishes/Plate2/Pick", "Chores/Dishes/Bowl/Pick"],
		"Chores/Dishes/Plate2/Pick": ["Chores/Dishes/Bowl/Pick"]}
	for b: CollisionObject3D in bodies:
		var lifted: Array[CollisionObject3D] = []
		for path: String in above.get(String(lvl.get_path_to(b)), []):
			var top := lvl.get_node(path) as CollisionObject3D
			if top.collision_layer != 0:
				top.set_meta(&"_layer", top.collision_layer)
				top.collision_layer = 0
				lifted.append(top)
		if not lifted.is_empty():
			await tree.physics_frame
		var target := (b as Node3D).global_position
		var ok := false
		for c: Vector2i in walk:
			var eye := Vector3(c.x * STEP, float(walk[c]) + 1.5, c.y * STEP)
			if eye.distance_to(target) > 1.6:
				continue
			var ray := PhysicsRayQueryParameters3D.create(eye, target + (target - eye).normalized() * 0.05, 5)
			ray.collide_with_areas = false
			ray.exclude = [player.get_rid()]
			var h := space.intersect_ray(ray)
			if not h.is_empty() and h["collider"] == b:
				ok = true
				break
		for top: CollisionObject3D in lifted:
			top.collision_layer = int(top.get_meta(&"_layer"))
		if not lifted.is_empty():
			await tree.physics_frame
		if not ok:
			unreachable.append(String(lvl.get_path_to(b)))
	for u: String in unreachable:
		errors.append("cannot reach or see: " + u)
	print("checked %d interactive objects" % bodies.size())
	tree.current_scene = null
	lvl.queue_free()
	await frames(3)
	Story.reset()
