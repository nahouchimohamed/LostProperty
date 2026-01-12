extends JHTestCase
## The reusable core must never refer to this game's files.


func test_core_has_no_game_references() -> void:
	var hits := _scan("res://addons/jhorror_core")
	check(hits.is_empty(), "core refers to /game: " + ", ".join(hits))


func _scan(dir_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir_path)
	for f: String in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".tres") or f.ends_with(".gdshader") or f.ends_with(".csv"):
			var p := dir_path.path_join(f)
			var text := FileAccess.get_file_as_string(p)
			if text.contains("res://game/") or text.contains("res://game\"") or text.contains("\"res://game"):
				out.append(p)
	for sub: String in d.get_directories():
		out.append_array(_scan(dir_path.path_join(sub)))
	return out
