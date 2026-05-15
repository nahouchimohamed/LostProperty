class_name LPDreams
extends RefCounted
## Every lost thing that brings a dream, and which one Haru took home tonight. Run flags (they survive
## the nightly Story.reset): "run_dream_take" = the index (1-based) of tonight's choice in ALL,
## "run_dreamt_<id>" once a dream has been seen. Adding a dream: one LPDream .tres + its level, listed here.

const ALL: Array[String] = [
	"res://game/data/dreams/dream_tape.tres",
	"res://game/data/dreams/dream_radio.tres",
	"res://game/data/dreams/dream_watch.tres",
	"res://game/data/dreams/dream_cassette.tres",
	"res://game/data/dreams/dream_binoculars.tres",
]
## How many lost things wait in the crate at most.
const CRATE_SIZE := 3


static func all() -> Array[LPDream]:
	var out: Array[LPDream] = []
	for p: String in ALL:
		var d := load(p) as LPDream
		if d != null:
			out.append(d)
	return out


static func seen(d: LPDream) -> bool:
	return Story.has(StringName("run_dreamt_%s" % d.id))


## What lies in the crate tonight: dreams not seen yet that may turn up this night.
static func in_crate(night: int) -> Array[LPDream]:
	var out: Array[LPDream] = []
	if night >= LPGame.LAST_NIGHT:
		return out
	for d: LPDream in all():
		if not seen(d) and playable(d) and night >= d.first_night and out.size() < CRATE_SIZE:
			out.append(d)
	return out


## Its level exists (a dream still being made is left out).
static func playable(d: LPDream) -> bool:
	return d.scene != "" and ResourceLoader.exists(d.scene)


## Night 5: the one lost thing never taken home waits on Haru's desk (so every run dreams all of them,
## one a night). Null once dreamt or if none is left.
static func leftover() -> LPDream:
	for d: LPDream in all():
		if not seen(d) and playable(d):
			return d
	return null


static func take(d: LPDream) -> void:
	Story.set_flag(&"run_dream_take", ALL.find(d.resource_path) + 1)


static func taken() -> LPDream:
	var i := Story.count(&"run_dream_take")
	if i < 1 or i > ALL.size():
		return null
	return load(ALL[i - 1]) as LPDream


static func clear_taken() -> void:
	Story.clear_flag(&"run_dream_take")


static func mark_seen(d: LPDream) -> void:
	Story.set_flag(StringName("run_dreamt_%s" % d.id), true)
	SaveSystem.set_progress("dream_seen_%s" % d.id, true)


## Seen in any playthrough (the title's Dreams list).
static func ever_seen(d: LPDream) -> bool:
	return bool(SaveSystem.get_progress("dream_seen_%s" % d.id, false))
