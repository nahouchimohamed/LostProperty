extends JHTestCase
## Dream rules: what the lost-property desk offers each night, one take per night, and on night 5 the one
## dream never chosen waits at home, so a full run dreams every finished dream once.


func _fresh() -> void:
	Story.new_game()


func test_every_dream_has_text_and_a_model() -> void:
	for d: LPDream in LPDreams.all():
		check(d.model != null, "%s has a model" % d.id)
		for k: StringName in [d.name_key, d.tag_key, d.take_key, d.intro_key, d.outro_key]:
			check(TranslationServer.translate(k) != String(k), "%s: text for %s" % [d.id, k])


func test_desk_offers_unseen_dreams_only() -> void:
	_fresh()
	var first := LPDreams.in_crate(1)
	check(first.size() >= 2, "night 1 offers a choice (got %d)" % first.size())
	check(first.size() <= LPDreams.CRATE_SIZE, "no more than %d on the desk" % LPDreams.CRATE_SIZE)
	var picked: LPDream = first[0]
	LPDreams.take(picked)
	check(LPDreams.taken() == picked, "the taken dream is remembered")
	LPDreams.mark_seen(picked)
	LPDreams.clear_taken()
	for d: LPDream in LPDreams.in_crate(2):
		check(d != picked, "a dreamt dream is not offered again")
	check(LPDreams.in_crate(5).is_empty(), "nothing on the desk on night 5")


func test_night_5_leftover_is_the_last_unseen_dream() -> void:
	_fresh()
	var playable := LPDreams.all().filter(func(d: LPDream) -> bool: return LPDreams.playable(d))
	check(playable.size() >= 2, "at least two dreams are playable (got %d)" % playable.size())
	for i: int in playable.size() - 1:
		LPDreams.mark_seen(playable[i])
	check(LPDreams.leftover() == playable[-1], "the leftover is the one dream not yet seen")
	LPDreams.mark_seen(playable[-1])
	check(LPDreams.leftover() == null, "nothing left once every dream is seen")


func test_full_run_can_see_every_dream() -> void:
	# nights 1-4 each take one from the desk, night 5 takes the leftover
	_fresh()
	var seen := 0
	for night: int in range(1, 5):
		var offer := LPDreams.in_crate(night)
		if offer.is_empty():
			continue
		LPDreams.mark_seen(offer[0])
		seen += 1
	if LPDreams.leftover() != null:
		LPDreams.mark_seen(LPDreams.leftover())
		seen += 1
	var playable := LPDreams.all().filter(func(d: LPDream) -> bool: return LPDreams.playable(d)).size()
	check(seen == mini(playable, 5), "a run dreams %d of %d dreams" % [seen, playable])
