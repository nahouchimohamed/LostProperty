extends SceneTree
## Writes game/data/lore/note_styles.tres (a core JHLoreStyleSet): how every note and recording in the five
## dreams looks in the lore reader. Each note gets the paper, hand and ink of whoever wrote it, and when;
## stains, crossings-out, and what is written on its back (two backs carry a code). Recordings name the
## model they play on. The papers are made by tools/make_paper.py (game/assets/made_here/paper).
## Keys of `styles` are the entries' body text keys. Every dream level gives this set to its LoreReader
## (LPDreamLevel). Run: tools\godot.cmd --headless --path . -s res://tools/build_lore_styles.gd

const OUT := "res://game/data/lore/note_styles.tres"
const PH := "res://game/assets/polyhaven/"

# inks
const PENCIL := Color(0.27, 0.27, 0.29)
const BLUE := Color(0.1, 0.15, 0.45)
const BLUE_BLACK := Color(0.1, 0.12, 0.27)
const BLACK := Color(0.07, 0.07, 0.09)
const BRUSH := Color(0.04, 0.04, 0.05)
const RED := Color(0.62, 0.09, 0.08)
const PRINT := Color(0.1, 0.1, 0.11)
const COPY := Color(0.2, 0.2, 0.3)
const THERMAL := Color(0.26, 0.22, 0.32)
const GEL := Color(0.55, 0.14, 0.4)
const SEPIA := Color(0.24, 0.17, 0.12)
const VIOLET := Color(0.22, 0.13, 0.32)


func _initialize() -> void:
	var s := JHLoreStyleSet.new()
	s.paper_dir = "res://game/assets/made_here/paper"
	s.fonts = {
		"yomogi": {"path": "res://game/assets/googlefonts/yomogi/Yomogi-Regular.ttf", "embolden": 0.35},
		"klee": {"path": "res://game/assets/googlefonts/klee_one/KleeOne-Regular.ttf", "embolden": 0.3},
		"klee_bold": {"path": "res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf", "embolden": 0.45},
		"noto": {"path": "res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf", "weight": 500},
		"noto_bold": {"path": "res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf", "weight": 800},
	}
	var blue_rules := Color(0.42, 0.58, 0.8, 0.5)
	s.papers = {
		"notebook": {"size": Vector2(0.182, 0.257), "rect": Rect2(0.12, 0.07, 0.8, 0.86), "rules": blue_rules, "lift": 0.4},
		"folded": {"size": Vector2(0.15, 0.2), "rect": Rect2(0.09, 0.08, 0.82, 0.84), "rules": blue_rules, "lift": 0.9},
		"diary": {"size": Vector2(0.128, 0.182), "rect": Rect2(0.1, 0.08, 0.82, 0.86), "rules": Color(0.5, 0.42, 0.36, 0.32), "lift": 0.6},
		"letter": {"size": Vector2(0.18, 0.25), "rect": Rect2(0.1, 0.085, 0.8, 0.83), "rules": Color(0.66, 0.3, 0.25, 0.3), "lift": 0.6},
		"chart": {"size": Vector2(0.21, 0.297), "rect": Rect2(0.215, 0.125, 0.735, 0.82), "rules": Color(0.4, 0.55, 0.7, 0.4), "lift": 0.3},
		"ledger": {"size": Vector2(0.18, 0.25), "rect": Rect2(0.215, 0.1, 0.73, 0.86), "rules": Color(0.55, 0.28, 0.22, 0.3), "lift": 0.5},
		"washi": {"size": Vector2(0.16, 0.24), "rect": Rect2(0.1, 0.07, 0.8, 0.86), "lift": 0.7},
		"receipt": {"size": Vector2(0.058, 0.16), "rect": Rect2(0.08, 0.05, 0.84, 0.9), "lift": 1.6},
		"memo": {"size": Vector2(0.076, 0.076), "rect": Rect2(0.08, 0.17, 0.84, 0.77), "lift": 0.8},
		"tag": {"size": Vector2(0.07, 0.135), "rect": Rect2(0.1, 0.18, 0.8, 0.78), "lift": 0.5},
		"newsprint": {"size": Vector2(0.14, 0.2), "rect": Rect2(0.07, 0.065, 0.86, 0.89), "lift": 0.6},
		"notice": {"size": Vector2(0.21, 0.297), "rect": Rect2(0.1, 0.08, 0.8, 0.86), "lift": 0.3},
		"ema": {"size": Vector2(0.24, 0.164), "rect": Rect2(0.1, 0.32, 0.8, 0.62), "lift": 0.05},
	}
	s.models = {
		"cassette_player": {"scene": PH + "portable_cassette_player/portable_cassette_player.gltf", "size": 0.26, "rot": Vector3(0, 0, 0),
			"hide": ["portable_cassette_player_casette"], "shake": 0.0004},
		# one tape on its own (the cassette from the player model), on its side, label to the front
		"cassette": {"scene": PH + "portable_cassette_player/portable_cassette_player.gltf", "size": 0.16, "rot": Vector3(0, 0, 90),
			"hide": ["portable_cassette_player", "portable_cassette_player_lid"], "shake": 0.0003},
		"boombox": {"scene": PH + "boombox/boombox.gltf", "size": 0.36, "rot": Vector3(0, 0, 0), "shake": 0.0006},
		"radio": {"scene": PH + "vintage_radio_transceiver/vintage_radio_transceiver.gltf", "size": 0.34, "rot": Vector3(0, 0, 0),
			"spin": "vintage_radio_transceiver_dial", "axis": Vector3(0, 0, 1), "speed": 0.8, "shake": 0.0002},
		"phone": {"scene": "res://game/assets/sketchfab/rotary_telephone/scene.gltf", "size": 0.26, "rot": Vector3(0, -75, 0), "shake": 0.0003},
		"mobile": {"scene": "res://game/assets/polypizza/cell_phone/cell_phone.glb", "size": 0.15, "rot": Vector3(90, 0, 0), "shake": 0.0003},
		"wallphone": {"scene": PH + "vintage_telephone_wall_clock/vintage_telephone_wall_clock.gltf", "size": 0.36, "rot": Vector3(0, 0, 0), "shake": 0.0002},
	}
	s.default_note = {"paper": "notebook", "font": "klee", "ink": BLUE, "size": 56, "grain": 0.2}
	s.default_tape = {"model": "cassette_player"}
	var st := {}
	# ---------------------------------------------------------------- forest shrine (binoculars): Kaito 2026, keeper Genzō 1970s
	st["binoculars_lore_kept_text"] = {"paper": "tag", "font": "klee_bold", "ink": BRUSH, "size": 62, "grain": 0.08, "turn": 3.0}
	st["binoculars_lore_bag_text"] = {"paper": "receipt", "font": "noto", "ink": THERMAL, "size": 36, "grain": 0.35, "from": "レシート\n",
		"cut": ["影原バス　7系統", "影原駅前 ― 影原総合病院前 ― 南高前 ― 白鷺 ― 影原山登山口", "上り最終　駅前18:52発　下り始発　6:12"],
		"back_from": "（鉛筆で", "back_font": "yomogi", "back_ink": PENCIL, "back_size": 56, "back_tilt": -1.5, "turn": -4.0,
		"stains": [["damp", Vector2(0.6, 0.75), 0.9, 30.0, 0.5]]}
	st["binoculars_lore_diary_text"] = {"paper": "washi", "font": "klee_bold", "ink": BRUSH, "size": 56, "grain": 0.12, "gap": 14,
		"back": "binoculars_back_diary", "secret": true, "back_font": "klee_bold", "back_ink": BRUSH, "back_size": 150, "back_tilt": -3.0,
		"back_at": Vector2(0.5, 0.42), "stains": [["damp", Vector2(0.8, 0.85), 0.7, 0.0, 0.6]]}
	st["binoculars_lore_ema_text"] = {"paper": "ema", "font": "klee_bold", "ink": BRUSH, "size": 48, "grain": 0.15, "gap": 6}
	st["binoculars_lore_hiker_text"] = {"paper": "notebook", "font": "yomogi", "ink": PENCIL, "size": 60, "grain": 0.5, "tilt": -1.2, "turn": 2.0,
		"stains": [["damp", Vector2(0.3, 0.2), 0.8, 0.0, 0.7], ["blood_print", Vector2(0.85, 0.9), 0.22, 20.0, 0.55]]}
	st["binoculars_lore_keeper_text"] = {"paper": "washi", "font": "klee_bold", "ink": BRUSH, "size": 54, "grain": 0.3, "tilt": 1.6,
		"stains": [["damp", Vector2(0.25, 0.8), 0.8, 0.0, 0.7], ["water", Vector2(0.7, 0.25), 0.5, 40.0, 0.6]]}
	st["binoculars_lore_ledger_text"] = {"paper": "ledger", "font": "klee", "ink": SEPIA, "size": 48, "head": true, "grain": 0.2,
		"aside_from": "（最後の数行は新しい", "aside_ink": BRUSH}
	st["binoculars_lore_notebook1_text"] = {"paper": "notebook", "font": "yomogi", "ink": PENCIL, "size": 56, "grain": 0.45, "tilt": -0.5}
	st["binoculars_lore_notebook2_text"] = {"paper": "diary", "font": "yomogi", "ink": Color(0.36, 0.34, 0.33), "size": 56, "grain": 0.6,
		"tilt": -0.5, "stains": [["water", Vector2(0.5, 0.5), 0.9, 10.0, 0.8], ["damp", Vector2(0.3, 0.7), 0.9, 0.0, 0.7]]}
	st["binoculars_lore_poster_text"] = {"paper": "notice", "font": "noto", "ink": PRINT, "size": 78, "head": true, "grain": 0.15,
		"aside_ink": PENCIL, "stains": [["water", Vector2(0.75, 0.8), 0.6, 0.0, 0.7], ["rust", Vector2(0.5, 0.05), 0.12, 90.0, 0.6]]}
	st["binoculars_lore_warning_text"] = {"paper": "notice", "font": "noto", "ink": PRINT, "size": 66, "head": true, "grain": 0.35,
		"stains": [["water", Vector2(0.3, 0.75), 0.8, 0.0, 0.8], ["rust", Vector2(0.9, 0.05), 0.12, 0.0, 0.7]]}
	# ---------------------------------------------------------------- car park booth (radio): Okabe 2026, Sakamoto 2009-2019
	st["booth_lore_kept_b"] = {"paper": "tag", "font": "klee_bold", "ink": BRUSH, "size": 62, "grain": 0.08, "turn": -2.0,
		"back_from": "（裏に、小さく）", "back_size": 70}
	st["booth_lore_ledger_b"] = {"paper": "ledger", "font": "klee", "ink": BLUE, "size": 48, "grain": 0.2, "aside_ink": BRUSH,
		"aside_from": "（最後の一行は"}
	st["booth_lore_letter_b"] = {"paper": "letter", "font": "klee", "ink": BLUE_BLACK, "size": 52, "grain": 0.15,
		"back": "booth_back_letter", "secret": true, "back_size": 170, "back_tilt": 5.0, "back_at": Vector2(0.62, 0.7),
		"stains": [["coffee", Vector2(0.78, 0.18), 0.4, 0.0, 0.8]]}
	st["booth_lore_log_b"] = {"paper": "notebook", "font": "klee", "ink": BLACK, "size": 48, "grain": 0.15, "tilt": 0.4,
		"stains": [["coffee", Vector2(0.2, 0.86), 0.42, 80.0, 0.9]]}
	st["booth_lore_manifest_b"] = {"paper": "chart", "font": "noto", "ink": PRINT, "size": 46, "head": true, "grain": 0.12, "aside_ink": PENCIL,
		"stains": [["rust", Vector2(0.12, 0.05), 0.14, 0.0, 0.7]]}
	st["booth_lore_news_b"] = {"paper": "newsprint", "font": "noto", "ink": PRINT, "size": 54, "head": true, "grain": 0.25}
	st["booth_lore_notice_b"] = {"paper": "notice", "font": "noto", "ink": PRINT, "size": 52, "head": true, "grain": 0.12}
	st["booth_lore_report_b"] = {"paper": "chart", "font": "noto", "ink": COPY, "size": 46, "grain": 0.3, "aside_ink": PENCIL}
	st["booth_lore_rules_b"] = {"paper": "notice", "font": "klee_bold", "ink": BLACK, "size": 70, "head": true, "grain": 0.1, "tilt": -0.8,
		"aside_ink": PENCIL, "aside_from": "（鉛筆の書き足し", "stains": [["damp", Vector2(0.85, 0.15), 0.5, 0.0, 0.5]]}
	st["booth_lore_slip_b"] = {"paper": "chart", "font": "noto", "ink": PRINT, "size": 42, "head": true, "grain": 0.15,
		"back_from": "（裏に、薄れた鉛筆で）", "back_font": "yomogi", "back_ink": Color(0.42, 0.42, 0.44), "back_size": 56, "back_tilt": -2.0}
	# ---------------------------------------------------------------- school (cassette): Mio and Yui 2026, Sachiko 1987
	st["cassette_lore_bcastlog_b"] = {"paper": "chart", "font": "klee", "ink": BLACK, "size": 48, "grain": 0.15}
	st["cassette_lore_kept_b"] = {"paper": "tag", "font": "klee_bold", "ink": BRUSH, "size": 62, "grain": 0.08, "turn": 2.5,
		"cut": ["とてもきれいな字。店員が書くような字だ。糸は丁寧に蝶結びにしてある。", "その下に、別の人の鉛筆の字で、紙が破れるほど強く：", "裏に小さく："],
		"back_from": "裏に小さく：", "back_size": 50, "back_font": "klee_bold", "back_ink": BRUSH}
	st["cassette_lore_diary_b"] = {"paper": "diary", "font": "yomogi", "ink": Color(0.16, 0.2, 0.55), "size": 56, "grain": 0.2, "tilt": 0.8,
		"stains": [["water", Vector2(0.65, 0.62), 0.35, 0.0, 0.7]]}
	st["cassette_lore_lostfound_b"] = {"paper": "ledger", "font": "klee", "ink": BLACK, "size": 46, "head": true, "grain": 0.15}
	st["cassette_lore_news_b"] = {"paper": "newsprint", "font": "noto", "ink": PRINT, "size": 54, "head": true, "grain": 0.3,
		"stains": [["damp", Vector2(0.2, 0.9), 0.7, 0.0, 0.6]]}
	st["cassette_lore_notice_b"] = {"paper": "notice", "font": "noto", "ink": PRINT, "size": 54, "head": true, "grain": 0.12, "aside_ink": RED}
	st["cassette_lore_nurselog_b"] = {"paper": "chart", "font": "klee", "ink": BLUE, "size": 48, "grain": 0.18, "aside_ink": PENCIL}
	st["cassette_lore_passed_b"] = {"paper": "folded", "font": "yomogi", "ink": GEL, "size": 68, "grain": 0.1, "tilt": -2.0, "turn": -3.0,
		"back_from": "（裏に澪の字で", "back_font": "yomogi", "back_ink": PENCIL, "back_size": 70, "aside_ink": PENCIL}
	st["cassette_lore_register_b"] = {"paper": "ledger", "font": "klee", "ink": BLACK, "size": 56, "grain": 0.15,
		"cut": ["十月二十九日から、名前の行が線で消されている。ペン先が紙を突き破るほど強く。欄外に赤で", "最後のページに、先生のものではない鉛筆の字で",
			"。店員が書くような、とてもきれいな字。それも線で消してある。鉛筆の跡はまだ新しい。"],
		"strike": ["藤村結：出、出、出……", "「神崎 澪」"]}
	# ---------------------------------------------------------------- hospital (tape): Sora 2026, Shirasagi 1999
	st["tape_lore_closure_b"] = {"paper": "notice", "font": "noto", "ink": PRINT, "size": 54, "head": true, "grain": 0.12, "aside_ink": BLUE,
		"stains": [["water", Vector2(0.3, 0.85), 0.6, 0.0, 0.8]]}
	st["tape_lore_director_b"] = {"paper": "letter", "font": "klee", "ink": BLACK, "size": 52, "grain": 0.12}
	st["tape_lore_file_b"] = {"paper": "chart", "font": "klee", "ink": BLUE, "size": 48, "grain": 0.2,
		"stains": [["coffee", Vector2(0.8, 0.85), 0.38, 200.0, 0.85]]}
	st["tape_lore_kept_b"] = {"paper": "tag", "font": "klee_bold", "ink": BRUSH, "size": 62, "grain": 0.08, "turn": -2.0,
		"cut": ["紐はカウンターの縁に、何もないまま結ばれている。その横に、ちょうどビデオカメラほどの場所が空けてある。"]}
	st["tape_lore_nurselog_b"] = {"paper": "chart", "font": "klee", "ink": BLUE, "size": 48, "head": true, "grain": 0.2}
	st["tape_lore_prayer_b"] = {"paper": "folded", "font": "klee", "ink": BLACK, "size": 70, "grain": 0.2, "tilt": 1.0}
	st["tape_lore_register_b"] = {"paper": "ledger", "font": "klee", "ink": BLACK, "size": 52, "grain": 0.15,
		"aside_from": "（最後の行だけ", "aside_ink": BLUE,
		"stains": [["blood_drops", Vector2(0.75, 0.82), 0.3, 0.0, 0.6]]}
	st["tape_lore_rounds_b"] = {"paper": "chart", "font": "klee_bold", "ink": BLACK, "size": 74, "head": true, "grain": 0.1, "tilt": -0.6}
	st["tape_lore_shotlist_b"] = {"paper": "notebook", "font": "yomogi", "ink": BLUE, "size": 54, "head": true, "grain": 0.15, "tilt": 0.6}
	st["tape_lore_sorabag_b"] = {"paper": "receipt", "font": "noto", "ink": THERMAL, "size": 36, "grain": 0.35,
		"from": "レシート：", "to": "缶コーヒー×2。", "back_from": "（裏にケンジの字で）", "back_to": "これ？？」",
		"back_font": "yomogi", "back_ink": BLUE, "back_size": 48, "back_tilt": -3.0, "turn": 5.0}
	st["tape_lore_tags_b"] = {"paper": "tag", "font": "klee_bold", "ink": BRUSH, "size": 54, "grain": 0.08,
		"cut": ["紐で結ばれた紙の荷札。すべて同じ筆の字で、どれも「預かり」で始まる。", "どの札も最後は同じ：",
			"カウンターの上に、まだどこにも結ばれていない札がもう一枚。筆は途中で止まっている："]}
	st["tape_lore_visitors_b"] = {"paper": "ledger", "font": "klee", "ink": BLUE, "size": 46, "head": true, "grain": 0.15,
		"aside_from": "（白紙が九ページ", "aside_ink": BLACK, "cut": ["　（ケンジがふたり分書いた。「幽霊さんへのご挨拶」だそうだ）"]}
	# ---------------------------------------------------------------- minka (watch): Isao 2026, Fumiko thirteen years ago
	st["watch_lore_calendar_b"] = {"paper": "notice", "font": "klee", "ink": PENCIL, "size": 78, "head": true, "grain": 0.35,
		"cut": ["一日から六日まで、鉛筆で一つずつ消してある。", "七日から先は、何も消されていない。", "二重丸。", "。横に小さな時計の絵。針は三時。"]}
	st["watch_lore_diary_b"] = {"paper": "diary", "font": "klee", "ink": BLACK, "size": 52, "grain": 0.3, "tilt": 0.7}
	st["watch_lore_doctor_b"] = {"paper": "notice", "font": "noto", "ink": PRINT, "size": 54, "grain": 0.1}
	st["watch_lore_kept_b"] = {"paper": "tag", "font": "klee_bold", "ink": BRUSH, "size": 62, "grain": 0.08, "turn": 2.0,
		"cut": ["店の人のような、ひどく几帳面な字。紐は二重に結んであって、ほどけない。"]}
	st["watch_lore_letter_b"] = {"paper": "letter", "font": "klee", "ink": BLUE_BLACK, "size": 54, "grain": 0.15,
		"stains": [["water", Vector2(0.4, 0.62), 0.22, 0.0, 0.7], ["water", Vector2(0.58, 0.7), 0.16, 60.0, 0.6]]}
	st["watch_lore_neighbour_b"] = {"paper": "memo", "font": "klee", "ink": BLUE, "size": 54, "grain": 0.15, "turn": -4.0}
	st["watch_lore_news_b"] = {"paper": "newsprint", "font": "noto", "ink": PRINT, "size": 54, "head": true, "grain": 0.25}
	st["watch_lore_old_b"] = {"paper": "diary", "font": "klee", "ink": Color(0.2, 0.18, 0.18), "size": 54, "grain": 0.4, "tilt": -0.8,
		"stains": [["water", Vector2(0.5, 0.55), 0.5, 0.0, 0.8], ["damp", Vector2(0.8, 0.2), 0.6, 0.0, 0.6]]}
	st["watch_lore_receipt_b"] = {"paper": "receipt", "font": "noto", "ink": THERMAL, "size": 36, "grain": 0.35, "turn": -3.0,
		"back_from": "裏に鉛筆で、彼の字：", "cut": ["裏に鉛筆で、彼の字："], "back_font": "klee", "back_ink": PENCIL, "back_size": 50}
	st["watch_lore_sonoda_b"] = {"paper": "letter", "font": "klee", "ink": VIOLET, "size": 52, "grain": 0.15}
	# ---------------------------------------------------------------- recordings: what they play on
	for k: String in ["cassette_lore_tape1_b", "cassette_lore_tape2_b", "cassette_lore_tape3_b", "cassette_lore_tape4_b"]:
		st[k] = {"model": "cassette"}
	st["booth_lore_call_b"] = {"model": "wallphone"}
	st["booth_lore_rollcall_b"] = {"model": "radio"}
	st["booth_lore_lastcall_b"] = {"model": "boombox"}
	st["booth_lore_memo_b"] = {"model": "mobile"}
	for k: String in ["watch_rec_machine1_b", "watch_rec_machine2_b", "watch_rec_machine3_b"]:
		st[k] = {"model": "phone"}
	s.styles = st
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://game/data/lore"))
	var err := ResourceSaver.save(s, OUT)
	print("note styles: ", st.size(), " -> ", OUT, " (", error_string(err), ")")
	quit()
