extends JHTestCase
## Mochi walks between her places: she moves a little each frame (no jumps), uses her walk
## cycle while moving, keeps clear of walls on the way and ends up at the place she was sent to.

var lvl: Node


func _cat_route(cat: LPCat, event: StringName, spot: Node3D, seconds: float) -> void:
	var gait := cat.find_child("Gait", true, false) as LPCatGait
	check(gait != null, "the cat has her walk cycle")
	EventBus.event.emit(event, {})
	var last := cat.global_position
	var biggest := 0.0
	var walked_with_legs := false
	var hit_wall := false
	var hit_at := Vector3.ZERO
	var space := (cat as Node3D).get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = 0.08
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sphere
	q.collision_mask = 1
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await tree.process_frame
		var p := cat.global_position
		biggest = maxf(biggest, p.distance_to(last))
		if p.distance_to(last) > 0.0005 and gait != null and gait.amount > 0.5:
			walked_with_legs = true
		last = p
		q.transform = Transform3D(Basis(), p + Vector3(0, 0.2, 0))
		for h: Dictionary in space.intersect_shape(q, 4):
			if (h["collider"] as Node).name == &"Walls" and not hit_wall:
				hit_wall = true
				hit_at = p
		if p.distance_to(spot.global_position) < 0.01 and not cat.get(&"_walking"):
			break
	check(biggest < 0.08, "the cat never jumps more than 8 cm in a frame (biggest %.3f m)" % biggest)
	check(walked_with_legs, "the legs move while the cat walks")
	check(not hit_wall, "the cat does not walk through walls (touched one at %s)" % hit_at)
	check(cat.global_position.distance_to(spot.global_position) < 0.01, "the cat reached %s (she is at %s)" % [spot.name, cat.global_position])


func test_cat_walks_off_the_sofa_to_the_bowl_and_the_door() -> void:
	Story.reset()
	lvl = (load("res://game/levels/apartment/apartment.tscn") as PackedScene).instantiate()
	lvl.set(&"skip_opening", true)
	tree.root.add_child(lvl)
	tree.current_scene = lvl
	await frames(3)
	var cat := lvl.find_child("Mochi", true, false) as LPCat
	check(cat != null, "Mochi is in the flat")
	if cat == null:
		return
	var spots := lvl.find_child("Spots", true, false)
	var start := cat.global_position
	await _cat_route(cat, &"cat_go_bowl", spots.get_node("AtBowl") as Node3D, 20.0)
	check(start.distance_to(cat.global_position) > 1.0, "she really left the sofa")
	await _cat_route(cat, &"cat_go_door", spots.get_node("AtDoor") as Node3D, 15.0)
	tree.current_scene = null
	lvl.queue_free()
	await frames(3)
	Story.reset()
