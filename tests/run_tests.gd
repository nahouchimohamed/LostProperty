extends SceneTree
## Headless test runner. Runs every tests/test_*.gd file (each extends JHTestCase / RefCounted
## with test_* methods, which may be coroutines). Exits with code 1 if anything fails.
##   godot --headless --path . -s res://tests/run_tests.gd [-- --only=test_name_part]

var failures: int = 0
var passes: int = 0
var only: String = ""


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	# 1. every script in the project must compile
	var bad := _compile_all("res://addons")
	bad += _compile_all("res://game")
	bad += _compile_all("res://examples")
	if bad > 0:
		failures += bad
	# 2. test files
	var d := DirAccess.open("res://tests")
	var files := d.get_files()
	files.sort()
	for f: String in files:
		if not (f.begins_with("test_") and f.ends_with(".gd")):
			continue
		var script := load("res://tests/" + f) as GDScript
		if script == null:
			_fail(f, "does not compile")
			continue
		var obj: Object = script.new()
		if obj.has_method(&"setup"):
			obj.set(&"tree", self)
		for m: Dictionary in script.get_script_method_list():
			var mname := String(m["name"])
			if not mname.begins_with("test_") or (only != "" and not (f + mname).contains(only)):
				continue
			obj.set(&"tree", self)
			obj.set(&"errors", PackedStringArray())
			# every test starts a fresh playthrough (night 1), whatever the one before left behind
			var story := root.get_node_or_null("Story")
			if story != null:
				story.call(&"new_game")
			var r: Variant = await obj.call(mname)
			var errs: PackedStringArray = obj.get(&"errors")
			if errs.is_empty():
				passes += 1
				print("  PASS ", f, " :: ", mname)
			else:
				_fail("%s :: %s" % [f, mname], "\n      ".join(errs))
		if obj.has_method(&"teardown"):
			await obj.call(&"teardown")
	print("\nRESULT: %d passed, %d failed" % [passes, failures])
	# close whatever level a test left open and let its looping sounds stop before quitting,
	# so nothing is reported as leaked at exit
	for n: Node in root.get_children():
		if n == current_scene or (n is Node3D):
			n.queue_free()
	for p: Node in root.find_children("*", "AudioStreamPlayer*", true, false):
		p.call(&"stop")
	for i in 10:
		await process_frame
	quit(1 if failures > 0 else 0)


func _fail(what: String, why: String) -> void:
	failures += 1
	print("  FAIL ", what, "\n      ", why)


func _compile_all(dir_path: String) -> int:
	var bad := 0
	var d := DirAccess.open(dir_path)
	if d == null:
		return 0
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			var p := dir_path.path_join(f)
			var s := load(p) as GDScript
			if s == null or not s.can_instantiate() and not s.is_abstract():
				_fail(p, "script failed to compile")
				bad += 1
	for sub: String in d.get_directories():
		if not sub.begins_with("."):
			bad += _compile_all(dir_path.path_join(sub))
	return bad
