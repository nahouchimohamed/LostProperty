## (No class_name: users preload it as `const LPDreamLinks := preload("res://game/scripts/lp_dream_links.gd")`.)
extends RefCounted
## How the five dreams reach into Haru's own nights. Every dream's owner was kept by the Custodian; each
## dream hides the owner's full name (its "kept tag" sets run flag "run_kept_<id>", its true ending
## "run_true_<id>"). Run flags kept here (they survive the nightly Story.reset):
##   "run_lastdream_<id>" + "run_lastdream" = the dream Haru had last (cleared at the end of a shift
##   without one), so the next night's call, the newspaper and the trace at home can point at it.
## Night 5: Haru carries the belongings of the dreams she had into the maze under Lost Property and takes
## each back to its dream's room (game/scripts/lp_maze_room.gd); all back = she survives. A belonging back
## in its room has a blank tag: writing its owner's name frees them ("freed_<id>", night_events.gd).

const IDS: Array[String] = ["tape", "radio", "watch", "cassette", "binoculars"]

## Each owner's name as the tag in the maze accepts it (family name, given name, both orders, kanji, kana).
const NAMES := {
	"tape": ["ishidasora", "soraishida", "ishida", "sora", "石田空", "石田", "空", "いしだそら", "いしだ", "そら", "イシダソラ", "ソラ"],
	"radio": ["okabetetsuo", "tetsuookabe", "okabe", "tetsuo", "岡部哲夫", "岡部", "哲夫", "おかべてつお", "おかべ", "てつお", "オカベテツオ", "テツオ"],
	"watch": ["tanabeisao", "isaotanabe", "tanabe", "isao", "田辺勲", "田辺", "勲", "たなべいさお", "たなべ", "いさお", "タナベイサオ", "イサオ"],
	"cassette": ["kanzakimio", "miokanzaki", "kanzaki", "mio", "神崎澪", "神崎", "澪", "かんざきみお", "かんざき", "みお", "カンザキミオ", "ミオ"],
	"binoculars": ["morikaito", "kaitomori", "mori", "kaito", "森海斗", "森", "海斗", "もりかいと", "もり", "かいと", "モリカイト", "カイト"],
}


static func is_owner_name(id: String, text: String) -> bool:
	return JHTagWriter.matches(text, PackedStringArray(NAMES.get(id, [])))


## A shift ended: forget which dream was last (a new one may follow tonight).
static func clear_last() -> void:
	for id: String in IDS:
		Story.clear_flag(StringName("run_lastdream_%s" % id))
	Story.clear_flag(&"run_lastdream")


static func last() -> String:
	for id: String in IDS:
		if Story.has(StringName("run_lastdream_%s" % id)):
			return id
	return ""


## A dream is over: remember it as the last one, and keep its kept tag and true ending for the title.
static func dream_finished(d: LPDream) -> void:
	if d == null:
		return
	var id := String(d.id)
	clear_last()
	Story.set_flag(StringName("run_lastdream_%s" % id), true)
	Story.set_flag(&"run_lastdream", true)
	if Story.has(StringName("run_kept_%s" % id)):
		SaveSystem.set_progress("kept_%s" % id, true)
	if Story.has(StringName("run_true_%s" % id)):
		SaveSystem.set_progress("true_%s" % id, true)


## The line under the day card after a dream whose kept tag Haru read ("" if she did not).
static func day_line(d: LPDream) -> String:
	if d == null or not Story.has(StringName("run_kept_%s" % d.id)):
		return ""
	return TranslationServer.translate(StringName("link_day_%s" % d.id))


## Every kept tag found in this run (night 5's secret list of names).
static func kept_all() -> bool:
	for id: String in IDS:
		if not Story.has(StringName("run_kept_%s" % id)):
			return false
	return true


## The title's Dreams list: a dream whose true ending was ever seen gets its own title key.
static func title_key(d: LPDream) -> StringName:
	if bool(SaveSystem.get_progress("true_%s" % d.id, false)):
		return StringName("link_dream_%s_title_true" % d.id)
	return StringName("dream_%s_title" % d.id)
