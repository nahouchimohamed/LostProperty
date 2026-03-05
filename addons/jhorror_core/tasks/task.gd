class_name JHTask
extends Resource
## One chore / objective. It is complete when every flag in done_flags is set and every
## counter in done_counts has reached its number. It is visible once visible_after_flags are set.

@export var id: StringName = &""
@export var title_key: StringName = &""
## Lower numbers are listed first.
@export var order: int = 0
@export var visible_after_flags: PackedStringArray = []
@export var done_flags: PackedStringArray = []
## Counter name -> required amount, e.g. {"dishes_racked": 5}.
@export var done_counts: Dictionary = {}
## Optional tasks are listed but not needed to finish.
@export var optional: bool = false
## A job from the night's pool: it only counts (and shows) on nights a JHJobDraw picked it,
## which sets the flag "job:<id>".
@export var pooled: bool = false
## The task only exists while all these flags are set (e.g. the night it belongs to). Empty = always.
@export var active_if_flags: PackedStringArray = []
## Where the on-screen objective marker points, step by step. Each entry is a node name, then
## optional rules separated by "|":  hide:flag1,flag2 (skip once any is set),
## carry:tag (only while carrying that item), nocarry (only with empty hands),
## any (also point at items already put down). The first entry that applies is shown;
## carried, consumed or put-down items are skipped automatically.
@export var hint_targets: PackedStringArray = []


func is_visible_now() -> bool:
	return is_active() and Story.has_all(visible_after_flags)


## False for a pooled job that was not drawn tonight.
func is_active() -> bool:
	if not Story.has_all(active_if_flags):
		return false
	return not pooled or Story.has(StringName("job:%s" % id))


func is_done() -> bool:
	if not Story.has_all(done_flags):
		return false
	for k: Variant in done_counts:
		if Story.count(StringName(str(k))) < int(done_counts[k]):
			return false
	return true


## 0..1 for counters, used to show "3/5" style progress.
func progress_text() -> String:
	for k: Variant in done_counts:
		return "%d/%d" % [mini(Story.count(StringName(str(k))), int(done_counts[k])), int(done_counts[k])]
	return ""
