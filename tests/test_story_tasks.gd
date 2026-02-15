extends JHTestCase
## Unit tests for story flags, tasks and beats (no level needed).


func test_flags_and_counts() -> void:
	Story.reset()
	Story.set_flag(&"a")
	check(Story.has(&"a"), "flag a set")
	check(not Story.has(&"b"), "flag b unset")
	Story.add_count(&"n", 2)
	Story.add_count(&"n")
	check_eq(Story.count(&"n"), 3, "counter")
	var d := Story.to_dict()
	Story.reset()
	Story.from_dict(d)
	check(Story.has(&"a") and Story.count(&"n") == 3, "flags survive to_dict/from_dict")
	Story.reset()


func test_task_tracker_completion() -> void:
	Story.reset()
	var t1 := JHTask.new()
	t1.id = &"one"
	t1.done_flags = PackedStringArray(["x"])
	var t2 := JHTask.new()
	t2.id = &"two"
	t2.done_counts = {"c": 2}
	var list := JHTaskList.new()
	list.tasks = [t1, t2]
	list.all_done_flag = &"done_all"
	var tracker := JHTaskTracker.new()
	tracker.task_list = list
	tree.root.add_child(tracker)
	await frames(1)
	check(not Story.has(&"done_all"), "not done at start")
	Story.set_flag(&"x")
	check(Story.has(&"task:one"), "task one done")
	Story.add_count(&"c")
	check(not Story.has(&"task:two"), "task two needs 2")
	Story.add_count(&"c")
	check(Story.has(&"task:two") and Story.has(&"done_all"), "all done")
	tracker.queue_free()
	Story.reset()


func test_beat_fires_once_and_respects_gap() -> void:
	Story.reset()
	var a := JHStoryBeat.new()
	a.id = &"a"
	a.require_flags = PackedStringArray(["go"])
	var b := JHStoryBeat.new()
	b.id = &"b"
	b.trigger_event = &"poke"
	b.gap_after = PackedStringArray(["a"])
	b.min_gap_seconds = 1000.0
	var dir := JHStoryDirector.new()
	dir.beats = [a, b]
	tree.root.add_child(dir)
	var fired: Array[StringName] = []
	dir.beat_fired.connect(func(id: StringName) -> void: fired.append(id))
	await frames(2)
	Story.set_flag(&"go")
	await frames(2)
	Story.set_flag(&"other")
	await frames(2)
	check_eq(fired.count(&"a"), 1, "beat a fires exactly once")
	EventBus.event.emit(&"poke", {})
	await frames(2)
	check(not fired.has(&"b"), "beat b blocked by gap after a")
	dir.queue_free()
	Story.reset()


func test_job_draw_picks_some_jobs_each_night() -> void:
	Story.reset()
	var list := JHTaskList.new()
	list.all_done_flag = &"night_done"
	var tasks: Array[JHTask] = []
	for i in 5:
		var t := JHTask.new()
		t.id = StringName("job%d" % i)
		t.pooled = true
		t.done_flags = PackedStringArray(["did%d" % i])
		tasks.append(t)
	list.tasks = tasks
	var tracker := JHTaskTracker.new()
	tracker.task_list = list
	tree.root.add_child(tracker)
	var jd := JHJobDraw.new()
	jd.task_list = list
	jd.start_flag = &"shift"
	jd.draw_count = 2
	jd.skip_flags = {"job0": PackedStringArray(["mess0_gone"])}
	tree.root.add_child(jd)
	await frames(1)
	check(jd.drawn().is_empty(), "nothing drawn before the shift")
	Story.set_flag(&"shift")
	var got := jd.drawn()
	check_eq(got.size(), 2, "two jobs drawn")
	check(Story.has(&"mess0_gone") == not (&"job0" in got), "a job left out has its mess cleared")
	var visible := 0
	for t: JHTask in tasks:
		if t.is_visible_now():
			visible += 1
	check_eq(visible, 2, "only the drawn jobs are on the list")
	for id: StringName in got:
		Story.set_flag(StringName("did" + String(id).substr(3)))
	tracker.refresh()
	check(Story.has(&"night_done"), "the night is done once the drawn jobs are")
	jd.queue_free()
	tracker.queue_free()
	Story.reset()
