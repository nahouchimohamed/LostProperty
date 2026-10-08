extends JHTestCase
## The look of the dream notes (game/data/lore/note_styles.tres, tools/build_lore_styles.gd): every note in the
## five dreams has a style, the words a style cuts, moves to the back or crosses out are still in the Japanese
## text (a story edit can silently break them), and the two codes written on the backs open what they open.

const STYLES := "res://game/data/lore/note_styles.tres"
const DREAMS := ["hospital", "booth", "watch", "cassette", "binoculars"]


func _entries(dream: String) -> Dictionary:
	var scene := load("res://game/levels/dreams/%s.tscn" % dream) as PackedScene
	var st := scene.get_state()
	for i in st.get_node_count():
		for p in st.get_node_property_count(i):
			if st.get_node_property_name(i, p) == &"entries":
				return st.get_node_property_value(i, p) as Dictionary
	return {}


func test_every_note_has_a_style_and_every_style_a_note() -> void:
	var s := load(STYLES) as JHLoreStyleSet
	check(s != null, "the style set loads")
	var bodies := {}
	for d: String in DREAMS:
		var e := _entries(d)
		check(e.size() >= 13, "%s: lore entries found (%d)" % [d, e.size()])
		for id: Variant in e:
			var ent := e[id] as Dictionary
			var body := str(ent.get("body", ""))
			bodies[body] = true
			if not bool(ent.get("recording", false)):
				check(s.styles.has(body), "%s/%s: the note has a style" % [d, str(id)])
	for k: Variant in s.styles:
		check(bodies.has(str(k)), "style %s belongs to a lore entry" % str(k))


func test_style_words_are_in_the_japanese_text() -> void:
	var s := load(STYLES) as JHLoreStyleSet
	for k: Variant in s.styles:
		var st := s.styles[k] as Dictionary
		var ja := JHLoc.ja(StringName(str(k)))
		var words := PackedStringArray()
		for f: String in ["from", "to", "back_from", "back_to", "aside_from"]:
			if st.has(f):
				words.append(str(st[f]))
		for f: String in ["cut", "strike"]:
			for w: Variant in st.get(f, []):
				words.append(str(w))
		for w: String in words:
			check(ja.contains(w), "%s: '%s' is in the Japanese text" % [str(k), w])
		if st.has("paper"):
			check(s.paper_texture(str(st["paper"])) != null, "%s: paper %s exists" % [str(k), str(st["paper"])])
		if st.has("model"):
			check(ResourceLoader.exists(str(s.model(str(st["model"])).get("scene", ""))), "%s: model exists" % str(k))
		if st.has("font"):
			check(s.font(str(st["font"])) != null, "%s: font %s loads" % [str(k), str(st["font"])])


func test_codes_on_the_backs_match_the_locks() -> void:
	var s := load(STYLES) as JHLoreStyleSet
	var diary := s.styles["binoculars_lore_diary_text"] as Dictionary
	check(bool(diary.get("secret", false)), "the diary's back is never repeated in the side panel")
	var code := ""
	for ch: String in JHLoc.en(StringName(str(diary["back"]))):
		if ch >= "0" and ch <= "9":
			code += ch
	var lvl := (load("res://game/levels/dreams/binoculars.tscn") as PackedScene).instantiate()
	var lock := ""
	for n: int in lvl.get("code") as PackedInt32Array:
		lock += str(n)
	lvl.free()
	check_eq(code, lock, "the diary's back gives the storehouse dial code")
	check(JHLoc.ja(&"binoculars_lore_diary_text").contains("裏"), "the diary says the code is on the back")
	check(not JHLoc.en(&"binoculars_lore_diary_text").contains("third of November"), "the diary front no longer gives the date")
	var letter := s.styles["booth_lore_letter_b"] as Dictionary
	check_eq(JHLoc.en(StringName(str(letter["back"]))), "49.0", "the letter's back is the unlisted station")
	check(bool(letter.get("secret", false)), "the letter's back is never repeated in the side panel")


func test_page_text_drops_asides_and_moves_the_back() -> void:
	var s := load(STYLES) as JHLoreStyleSet
	var pages := JHLoreReader.page_text(JHLoc.ja(&"booth_lore_kept_b"), s.style_for(&"booth_lore_kept_b", false))
	check(not pages[0].contains("几帳面"), "the narrator's aside is not written on the tag")
	check(not pages[0].contains("扉を開けた"), "the back line is not on the front")
	check(pages[1].contains("扉を開けた"), "the back line is on the back")


## The notes lying in the levels (core JHLoreNote) are drawn from the same styles as the reader's close-up.
func test_world_notes_use_their_lore_style() -> void:
	var s := load(STYLES) as JHLoreStyleSet
	var total := 0
	for d: String in DREAMS:
		var bodies := {}
		var e := _entries(d)
		for id: Variant in e:
			bodies[str((e[id] as Dictionary).get("body", ""))] = true
		var st := (load("res://game/levels/dreams/%s.tscn" % d) as PackedScene).get_state()
		var found := 0
		for i in st.get_node_count():
			var props := {}
			for p in st.get_node_property_count(i):
				props[st.get_node_property_name(i, p)] = st.get_node_property_value(i, p)
			var sc: Variant = props.get(&"script")
			if not (sc is Script and (sc as Script).resource_path.ends_with("/lore_note.gd")):
				continue
			found += 1
			var body := str(props.get(&"body_key", ""))
			check(bodies.has(body), "%s/%s: the world note shows a lore entry (%s)" % [d, st.get_node_name(i), body])
			check(s.styles.has(body), "%s/%s: the world note's text has a style" % [d, st.get_node_name(i)])
			check(props.get(&"style_set") is JHLoreStyleSet, "%s/%s: the world note has the style set" % [d, st.get_node_name(i)])
		check(found >= 3, "%s: notes in the level are drawn like the close-up (%d)" % [d, found])
		total += found
	check(total >= 27, "world notes drawn like the close-up: %d" % total)
