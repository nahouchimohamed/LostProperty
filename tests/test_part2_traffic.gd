extends JHTestCase
## Cars on the main road: one comes along, brakes for Haru standing in its lane (never touching
## him), then drives on and leaves once he steps onto the pavement.

const SCENE := "res://game/levels/night_walk/night_walk.tscn"


func _wait(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await tree.process_frame
	return cond.call()


func test_car_stops_for_haru_then_drives_on() -> void:
	Story.reset()
	tree.change_scene_to_file(SCENE)
	await frames(3)
	var lvl := tree.current_scene
	var player := tree.get_first_node_in_group(&"player") as CharacterBody3D
	var cars := tree.get_nodes_in_group(&"traffic_car")
	check(cars.size() == 3, "three cars on the road (found %d)" % cars.size())
	var car := lvl.get_node_or_null("Traffic/Car0") as LPTrafficCar
	check(car != null, "the first car exists")
	if car == null or player == null:
		return
	check(not car.visible, "cars wait out of sight at the start")
	# Haru stands in the car's lane in the middle of the road
	var spot := Vector3(-6.0, 0.05, car.lane_z)
	player.global_position = spot
	player.velocity = Vector3.ZERO
	await _wait(func() -> bool: return car.visible, 8.0)
	check(car.visible, "the car comes along")
	var headlights := car.get_node_or_null("Headlight0") as SpotLight3D
	check(headlights != null and headlights.is_visible_in_tree(), "its headlights are on")
	var engine := car.get_node_or_null("Engine") as AudioStreamPlayer3D
	check(engine != null and engine.stream != null and engine.playing, "its engine is running")
	await _wait(func() -> bool: return car.visible and car.speed < 0.01 and car.global_position.x > -40.0, 12.0)
	check(car.speed < 0.01, "the car stopped for Haru")
	var gap := spot.x - car.global_position.x
	check(gap > 3.0, "it stopped with room in front of him (%.1f m)" % gap)
	check(player.global_position.distance_to(spot) < 0.2, "Haru was not pushed by the car")
	# Haru steps onto the pavement: the car drives on and leaves
	player.global_position = Vector3(-6.0, 0.05, -13.2)
	await _wait(func() -> bool: return car.global_position.x > spot.x + 3.0, 8.0)
	check(car.global_position.x > spot.x + 3.0, "the car drives on once he moves out of the way")
	await _wait(func() -> bool: return not car.visible, 15.0)
	check(not car.visible, "it leaves the street and waits before coming back")
	check(engine != null and not engine.playing, "its engine goes quiet while it waits")
	await frames(3)
	Story.reset()
