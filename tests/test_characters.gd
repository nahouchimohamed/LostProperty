extends JHTestCase
## The character viewer (title > Characters): every roster line shows the model the game itself uses (its
## builder still places that file), every shown character has its text, and the page steps through all of them.


func test_character_roster_matches_the_game() -> void:
	var viewer := load("res://game/scripts/lp_character_viewer.gd") as GDScript
	var roster: Array = viewer.get_script_constant_map()["ROSTER"]
	var keys := {}
	for e: Dictionary in roster:
		var key := String(e["key"])
		check(not keys.has(key), "%s is listed once" % key)
		keys[key] = true
		check(e.has("src"), "%s names the builder that places it (src)" % key)
		if not e.has("src"):
			continue
		var src := FileAccess.get_file_as_string(String(e["src"]))
		var file := String(e["file"])
		var parts := file.split("/")
		var needle := String(e.get("src_find", "/".join(parts.slice(maxi(parts.size() - 2, 0)))))
		check(src.contains(needle), "%s: %s no longer uses %s: re-point this line of ROSTER in lp_character_viewer.gd to the model the game uses now" % [key, String(e["src"]).get_file(), needle])
		var path: String = viewer.call(&"file_of", e)
		var text_keys := ["_name", "_where", "_role", "_lore"]
		if e.get("monster", false):
			text_keys.append("_counter")
		for t: String in text_keys:
			check(TranslationServer.translate(StringName(key + t)) != key + t, "%s has its text %s" % [key, key + t])
		if e.has("dream"):
			var ik := "cv_item_" + String(e["dream"])
			check(TranslationServer.translate(StringName(ik)) != ik, "the lost thing of %s has its text" % key)
		if not ResourceLoader.exists(path):
			print("    (character viewer: %s skipped, %s not imported yet)" % [key, path])


func test_character_page_shows_everyone() -> void:
	tree.change_scene_to_file("res://game/levels/characters/characters.tscn")
	await frames(4)
	var v := tree.current_scene
	check(v != null and v.name == "Characters", "the character page loads")
	if v == null:
		return
	var roster: Array = v.get(&"roster")
	check(roster.size() >= 10, "the page shows the game's characters (%d)" % roster.size())
	for i in roster.size():
		v.call(&"_show", i)
		await frames(2)
		var model: Node3D = v.get(&"_model")
		check(model != null and model.is_inside_tree(), "%s is on the stage" % roster[i]["key"])
	tree.change_scene_to_file("res://game/levels/title/title.tscn")
	await frames(4)
