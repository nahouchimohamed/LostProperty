class_name JHTestCase
extends RefCounted
## Base for tests. Use check(cond, message). `tree` is the running SceneTree.

var tree: SceneTree
var errors: PackedStringArray = []


func check(cond: bool, message: String) -> void:
	if not cond:
		errors.append(message)


func check_eq(a: Variant, b: Variant, message: String) -> void:
	if a != b:
		errors.append("%s (got %s, expected %s)" % [message, str(a), str(b)])


func frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func physics_frames(n: int) -> void:
	for i in n:
		await tree.physics_frame
