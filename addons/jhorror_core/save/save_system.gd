extends Node
## Save and load (autoload "SaveSystem"). Saves the story flags, the player's position and every
## node in the group "jh_persist" (nodes provide save_state() -> Dictionary and load_state(d)).
## Loading reloads the level scene, then restores everything and emits EventBus.state_loaded,
## which makes lights, sounds and props re-sync with the flags.

const DEFAULT_PATH := "user://save_1.dat"

signal saved(path: String)
signal loaded(path: String)

var loading: bool = false


func has_save(path: String = DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path)


func save_game(path: String = DEFAULT_PATH) -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var data := {
		"version": 1,
		"scene": scene.scene_file_path,
		"story": Story.to_dict(),
		"player": _player_state(),
		"nodes": {},
	}
	for n: Node in get_tree().get_nodes_in_group(&"jh_persist"):
		if n.has_method(&"save_state"):
			data["nodes"][_key(n)] = n.call(&"save_state")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("SaveSystem: cannot write %s" % path)
		return false
	f.store_var(data)
	f.close()
	saved.emit(path)
	return true


func load_game(path: String = DEFAULT_PATH) -> bool:
	if not has_save(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	var data: Variant = f.get_var()
	f.close()
	if not data is Dictionary:
		push_error("SaveSystem: bad save file %s" % path)
		return false
	loading = true
	get_tree().paused = false
	var err := get_tree().change_scene_to_file(String(data["scene"]))
	if err != OK:
		loading = false
		return false
	await get_tree().scene_changed
	await get_tree().process_frame
	apply_loaded(data)
	loading = false
	loaded.emit(path)
	return true


## Restore a save dictionary into the current scene (also used by tests without reloading).
func apply_loaded(data: Dictionary) -> void:
	Story.from_dict(data.get("story", {}))
	var nodes: Dictionary = data.get("nodes", {})
	for n: Node in get_tree().get_nodes_in_group(&"jh_persist"):
		var k := _key(n)
		if nodes.has(k) and n.has_method(&"load_state"):
			n.call(&"load_state", nodes[k])
	_apply_player(data.get("player", {}))
	EventBus.state_loaded.emit()


func capture() -> Dictionary:
	var data := {"story": Story.to_dict(), "player": _player_state(), "nodes": {}}
	for n: Node in get_tree().get_nodes_in_group(&"jh_persist"):
		if n.has_method(&"save_state"):
			data["nodes"][_key(n)] = n.call(&"save_state")
	return data


func _key(n: Node) -> String:
	var pid: Variant = n.get(&"persist_id")
	if pid != null and String(pid) != "":
		return String(pid)
	return String(get_tree().current_scene.get_path_to(n))


func _player_state() -> Dictionary:
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	if p == null:
		return {}
	var head := p.get_node_or_null("Head") as Node3D
	return {"pos": p.global_position, "yaw": p.rotation.y, "pitch": head.rotation.x if head != null else 0.0}


func _apply_player(d: Dictionary) -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	if p == null or d.is_empty():
		return
	if p.has_method(&"drop_carried"):
		p.call(&"drop_carried")
	p.global_position = d.get("pos", p.global_position)
	p.rotation = Vector3(0.0, float(d.get("yaw", 0.0)), 0.0)
	var head := p.get_node_or_null("Head") as Node3D
	if head != null:
		head.rotation = Vector3(float(d.get("pitch", 0.0)), 0.0, 0.0)
	if p is CharacterBody3D:
		(p as CharacterBody3D).velocity = Vector3.ZERO

# --- progress that outlives a playthrough (nights reached, endings seen) --------

const PROGRESS_PATH := "user://progress.cfg"
## Headless runs (the tests) keep their own progress file, so they never change the player's.
const TEST_PROGRESS_PATH := "user://progress_tests.cfg"


func _progress_path() -> String:
	return TEST_PROGRESS_PATH if DisplayServer.get_name() == "headless" else PROGRESS_PATH


func set_progress(key: String, value: Variant) -> void:
	var c := ConfigFile.new()
	c.load(_progress_path())
	c.set_value("progress", key, value)
	c.save(_progress_path())


func get_progress(key: String, default: Variant = null) -> Variant:
	var c := ConfigFile.new()
	if c.load(_progress_path()) != OK:
		return default
	return c.get_value("progress", key, default)
