extends SceneTree
## Writes how each monster kills (core JHKillStyle, played by core JHKillSequence) to game/data/kills/*.tres.
##   tools\godot.cmd --headless --path . -s res://tools/build_kill_styles.gd
## Each kill first tries the clips an animated model (Mixamo) would have ("Zombie Attack", "Zombie Neck Bite",
## "Zombie Scream") and the clips The Wrapped has, and falls back to bending the posed skeleton.

const OUT := "res://game/data/kills/"
const CREEPY := "res://game/assets/itch/psx_horror_pack/sfx/Creepy Events Sounds/"
const TH := "res://game/assets/itch/threshold/"
const KN := "res://game/assets/kenney/impact_sounds/Audio/"
## The death sound (the user chose it): 0.4 s of silence, then everything at once. Started 0.4 s before the
## monster reaches the lens, so the silence is the held breath and the hit lands on the impact.
const DEATH := "res://game/assets/made_here/death/death_hit.wav"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("custodian", _custodian())
	_save("tape_doctor", _doctor())
	_save("tape_nurse", _nurse())
	_save("radio_woman", _woman())
	_save("watch_fumiko", _fumiko())
	_save("cassette_it", _it())
	_save("binoculars_follower", _follower())
	quit()


func _save(nm: String, s: JHKillStyle) -> void:
	var err := ResourceSaver.save(s, OUT + nm + ".tres")
	print("kill style ", nm, " -> ", error_string(err))


func _a(path: String) -> AudioStream:
	return load(path) as AudioStream


## The Custodian (The Wrapped): it freezes, its head snaps round to her, it screams, then the lunge; she is
## knocked back and falls, and it stands over her.
func _custodian() -> JHKillStyle:
	var s := JHKillStyle.new()
	s.place = "keep"
	s.start_distance = 1.5
	s.min_gap = 0.4
	s.face_light = 0.6
	s.face_light_color = Color(0.85, 0.82, 0.78)
	s.look_offset = Vector3(0, -0.05, 0)
	s.steps = [
		{"do": "turn", "t": 0.2},
		{"do": "clip", "names": ["Idle_Watchful", "Zombie Idle"], "speed": 0.0},
		{"do": "pose", "turns": {"@head": Vector3(0, 0, 34)}, "t": 0.07},
		{"do": "sound", "stream": _a(KN + "impactPunch_medium_001.ogg"), "db": -6.0, "pitch": 0.6},
		{"do": "wait", "t": 0.55},
		{"do": "clip", "names": ["Zombie Scream", "Scream"], "speed": 1.2, "else": [
			{"do": "pose", "turns": {"@head": Vector3(-30, 0, 30), "@arm_l": Vector3(0, 0, 20), "@arm_r": Vector3(0, 0, -20)}, "t": 0.25}]},
		{"do": "sound", "stream": _a(TH + "STING/STING_08.wav"), "db": 4.0, "cut": 1.6},
		{"do": "approach", "to": 1.0, "t": 1.0, "ease": "inout"},
		{"do": "shake", "amount": 0.03, "t": 1.0},
		{"do": "fov", "by": -6.0, "t": 0.8},
		{"do": "wait", "t": 0.81},
		{"do": "sound", "stream": _a(DEATH), "db": 2.0, "keep": true},
		{"do": "wait", "t": 0.24},
		{"do": "clip", "names": ["Zombie Attack", "Attack_Lunge"], "speed": 1.5, "else": [
			{"do": "pose", "turns": {"@arm_l": Vector3(0, -70, 10), "@arm_r": Vector3(0, 70, -10)}, "t": 0.12}]},
		{"do": "approach", "to": 0.45, "t": 0.2, "ease": "in"},
		{"do": "wait", "t": 0.16},
		{"do": "jumpscare", "sounds": [], "db": 5.0, "strength": 0.9},
		{"do": "knock", "back": 0.3, "down": 0.15, "t": 0.12},
		{"do": "wait", "t": 0.15},
		{"do": "fall", "t": 0.45, "height": 0.28, "roll": 55.0, "back": 0.35},
		{"do": "wait", "t": 0.42},
		{"do": "sound", "stream": _a(KN + "impactSoft_heavy_002.ogg"), "db": 2.0},
		{"do": "shake", "amount": 0.05, "t": 0.35},
		{"do": "wait", "t": 0.4},
		# it stands over her and bends down, its head on one side
		{"do": "approach", "to": 0.15, "t": 0.9, "ease": "inout"},
		{"do": "pose", "turns": {"@spine": Vector3(25, 0, 0), "@chest": Vector3(30, 0, 0), "@neck": Vector3(25, 0, 0), "@head": Vector3(20, 0, 38)}, "t": 1.0},
		{"do": "sound", "stream": _a(CREEPY + "demon breathing.wav"), "db": 0.0, "at": "monster", "cut": 1.5},
		{"do": "wait", "t": 1.3},
		{"do": "black", "t": 0.3},
		{"do": "wait", "t": 0.35},
	]
	return s


## Dr. Kagami (the thing in the doctor's coat): it bends down close, its broken head tilting further over, its
## The doctor (the hospital): he takes your shoulder with the syringe hand and raises the bone saw in the other;
## it comes down on your neck and he saws, wet, the world going red; you go down and his face leans over you,
## curious, until it goes dark. Works on the posed scientist (bone poses) and on a rigged one (the clips are tried first).
func _doctor() -> JHKillStyle:
	var s := JHKillStyle.new()
	s.place = "keep"
	s.start_distance = 1.5
	s.min_gap = 0.3
	s.face_light = 0.25
	s.face_light_color = Color(0.7, 0.78, 0.74)
	s.look_offset = Vector3(0, 0.06, 0)
	var splash1 := _a(CREEPY + "blood slpash 1.wav")
	var splash2 := _a(CREEPY + "blood splash 2.wav")
	s.steps = [
		{"do": "turn", "t": 0.3},
		{"do": "sound", "stream": _a(TH + "STING/STING_08.wav"), "db": 0.0, "cut": 1.2},
		{"do": "sound", "stream": _a(CREEPY + "demon breathing.wav"), "db": 2.0, "at": "monster", "cut": 5.5},
		{"do": "approach", "to": 0.75, "t": 0.9, "ease": "inout"},
		# he screams down at you (2.4 m: he bends to your face), the bone saw in his right hand
		{"do": "clip", "names": ["Zombie Scream"], "speed": 1.1, "wait": 1.3, "else": [
			{"do": "rest"},
			{"do": "pose", "turns": {"@spine": Vector3(14, 0, 0), "@head": Vector3(6, 0, 30)}, "t": 0.7},
			{"do": "wait", "t": 0.7}]},
		{"do": "shake", "amount": 0.02, "t": 0.5},
		{"do": "sound", "stream": _a(DEATH), "db": 2.0, "keep": true},
		# the saw arm swings down onto your neck
		{"do": "clip", "names": ["Zombie Attack"], "speed": 1.25, "seek": 0.5, "wait": 0.45, "else": [
			{"do": "pose", "turns": {"@arm_r": Vector3(-105, 45, -10), "@forearm_r": Vector3(0, 75, 0)}, "t": 0.5, "ease": "out"},
			{"do": "pose", "turns": {"@arm_r": Vector3(-45, 60, -10), "@forearm_r": Vector3(0, 60, 0)}, "t": 0.12, "ease": "in"}]},
		{"do": "approach", "to": 0.45, "t": 0.12, "ease": "in"},
		{"do": "jumpscare", "sounds": [splash1], "db": 3.0, "strength": 0.8},
		{"do": "flash", "color": Color(0.6, 0.0, 0.0, 0.8), "t": 0.4},
		{"do": "tilt", "deg": -12.0, "t": 0.1},
		# and he saws: back and forth, wet, the world going red
		{"do": "tint", "color": Color(0.55, 0.0, 0.0, 0.45), "t": 2.4},
		{"do": "clip", "names": ["Zombie Punching"], "speed": 1.3, "seek": 0.2},
		{"do": "shake", "amount": 0.05, "t": 0.3},
		{"do": "sound", "stream": splash2, "db": 0.0, "at": "monster", "cut": 0.8},
		{"do": "wait", "t": 0.45},
		{"do": "shake", "amount": 0.06, "t": 0.3},
		{"do": "sound", "stream": splash1, "db": 1.0, "at": "monster", "cut": 0.8},
		{"do": "wait", "t": 0.45},
		{"do": "shake", "amount": 0.07, "t": 0.35},
		{"do": "sound", "stream": splash2, "db": 2.0, "at": "monster", "cut": 1.0},
		{"do": "wait", "t": 0.4},
		# you go down; his face leans in over you
		{"do": "fov", "by": 12.0, "t": 1.6, "back": 0.0},
		{"do": "fall", "t": 1.4, "height": 0.35, "roll": 28.0},
		{"do": "wait", "t": 1.2},
		{"do": "eye_level", "t": 1.0, "extra": 0.1},
		{"do": "approach", "to": 0.5, "t": 1.0, "ease": "inout"},
		{"do": "clip", "names": ["Zombie Idle"], "speed": 0.6},
		{"do": "wait", "t": 1.6},
		{"do": "black", "t": 1.2},
		{"do": "wait", "t": 1.0},
	]
	return s


## The nurse (the hospital's B1): she is on you before you can turn, her attack clip throws the syringe hand up,
## and it comes down into your neck. Cold: the picture goes pale, the heart monitor flatlines, you sink slowly,
## her face tilts over you. Works on the Lowbit PSX nurse (her "attack" clip) and falls back to bone poses.
func _nurse() -> JHKillStyle:
	var s := JHKillStyle.new()
	s.place = "keep"
	s.start_distance = 1.2
	s.min_gap = 0.3
	s.face_light = 0.3
	s.face_light_color = Color(0.78, 0.82, 0.86)
	s.look_offset = Vector3(0, 0.02, 0)
	s.steps = [
		{"do": "turn", "t": 0.22},
		{"do": "sound", "stream": _a(TH + "STING/STING_08.wav"), "db": 0.0, "cut": 1.2},
		{"do": "approach", "to": 0.7, "t": 0.45, "ease": "in"},
		{"do": "rest"},
		# the syringe hand goes up (her own attack clip, else the arm is raised)
		{"do": "clip", "names": ["Zombie Attack", "attack"], "speed": 1.0, "seek": 0.4, "wait": 0.5, "else": [
			{"do": "pose", "turns": {"@arm_r": Vector3(-150, 0, 20), "@forearm_r": Vector3(-30, 0, 0), "@head": Vector3(8, 0, 18)}, "t": 0.35, "ease": "out"}]},
		{"do": "wait", "t": 0.35},
		{"do": "sound", "stream": _a(DEATH), "db": 0.0, "keep": true},
		{"do": "wait", "t": 0.3},
		# into the neck
		{"do": "approach", "to": 0.38, "t": 0.1, "ease": "in"},
		{"do": "jumpscare", "sounds": [], "db": 3.0, "strength": 0.7},
		{"do": "flash", "color": Color(0.85, 0.9, 1.0, 0.7), "t": 0.35},
		{"do": "tilt", "deg": 10.0, "t": 0.1},
		{"do": "shake", "amount": 0.03, "t": 0.5},
		# whatever was in it: everything goes pale and slow, the monitor flatlines
		{"do": "sound", "stream": _a("res://game/assets/freesound/65401_ekg_flatline/ekg_flatline.ogg"), "db": -2.0, "cut": 4.5},
		{"do": "tint", "color": Color(0.75, 0.82, 0.85, 0.5), "t": 3.0},
		{"do": "fov", "by": 16.0, "t": 3.0, "back": 0.0},
		{"do": "wait", "t": 0.8},
		{"do": "fall", "t": 2.0, "height": 0.3, "roll": 20.0},
		{"do": "wait", "t": 0.6},
		{"do": "eye_level", "t": 1.0, "extra": 0.05},
		{"do": "pose", "turns": {"@head": Vector3(12, 0, 32), "@neck": Vector3(10, 0, 0)}, "t": 1.2},
		{"do": "wait", "t": 0.9},
		{"do": "black", "t": 1.4},
		{"do": "wait", "t": 0.8},
	]
	return s


## The woman in the car park (the girl from the accident, Mixamo Zombiegirl): the lamps die towards the booth,
## a scream in the dark, then she is on the floor in front of you, scrambles at you on all fours and leaps;
## you go over backwards and she is on top of you, biting. Hard animation (the leap) is hidden by the camera:
## the fall, the shake and the dark do the work.
func _woman() -> JHKillStyle:
	var s := JHKillStyle.new()
	s.place = "keep"
	s.start_distance = 3.4
	s.min_gap = 0.26
	s.face_light = 0.0
	s.face_light_color = Color(0.85, 0.88, 0.95)
	s.face_light_range = 1.8
	s.look_offset = Vector3(0, 0.07, 0)
	s.steps = [
		{"do": "light", "energy": 0.14, "t": 0.0},
		{"do": "turn", "t": 0.5},
		{"do": "sound", "stream": _a(TH + "STING/STING_05.wav"), "db": -4.0, "cut": 2.5},
		{"do": "clip", "names": ["Zombie Scream"], "speed": 1.0, "wait": 0.0, "else": []},
		{"do": "lights_out", "radius": 11.0, "t": 1.6, "sound": _a(KN + "impactGlass_light_002.ogg"), "db": -2.0},
		{"do": "wait", "t": 1.6},
		{"do": "light", "energy": 0.0, "t": 0.1},
		{"do": "hide"},
		{"do": "wait", "t": 0.6},
		# in the dark: she is down on the floor, close, and comes on all fours. (The crawl clip is already low:
		# no offset, or she sinks into the floor; the head is looked at only gently so the view never tips over her.)
		{"do": "approach", "to": 2.1, "t": 0.0},
		{"do": "offset", "y": 0.0, "t": 0.0},
		{"do": "clip", "names": ["Running Crawl", "Zombie Crawl"], "speed": 1.5, "wait": 0.0, "else": [
			{"do": "pose", "turns": {"@spine": Vector3(60, 0, 0), "@neck": Vector3(-30, 0, 20), "@head": Vector3(-20, 0, 30)}, "t": 0.0}]},
		{"do": "show"},
		{"do": "light", "energy": 0.4, "t": 0.1},
		{"do": "sound", "stream": _a(CREEPY + "strong breathe person.wav"), "db": 0.0, "at": "monster", "cut": 1.6},
		{"do": "turn", "t": 0.15},
		{"do": "approach", "to": 1.25, "t": 0.55, "ease": "in"},
		{"do": "wait", "t": 0.45},
		# the leap: she rears up off the floor into his face (the attack clip from the crawl is the rise), the
		# flash and the knock back hide the rest
		{"do": "sound", "stream": _a(DEATH), "db": 2.0, "keep": true},
		{"do": "wait", "t": 0.25},
		{"do": "clip", "names": ["Zombie Attack"], "speed": 1.8, "seek": 0.55, "blend": 0.12, "wait": 0.0, "else": []},
		{"do": "approach", "to": 0.34, "t": 0.16, "ease": "in"},
		{"do": "turn", "t": 0.12},
		{"do": "light", "energy": 0.7, "t": 0.05},
		{"do": "wait", "t": 0.3},
		{"do": "jumpscare", "sounds": [], "db": 5.0, "strength": 0.85},
		{"do": "fall", "t": 0.4, "height": 0.3, "roll": -14.0},
		{"do": "hide"},
		{"do": "wait", "t": 0.5},
		# on top of him (he is on his back): she is down over him, crouched, biting; he looks up at her
		{"do": "clip", "names": ["Zombie Biting 2", "Zombie Biting", "Zombie Neck Bite"], "speed": 1.1, "blend": 0.0, "wait": 0.0, "else": [
			{"do": "pose", "turns": {"@head": Vector3(30, 0, 20)}, "t": 0.3}]},
		{"do": "approach", "to": 0.5, "t": 0.0},
		{"do": "show"},
		{"do": "sound", "stream": _a(CREEPY + "blood slpash 1.wav"), "db": -2.0, "at": "monster"},
		{"do": "tint", "color": Color(0.5, 0.0, 0.0, 0.3), "t": 0.6},
		{"do": "shake", "amount": 0.05, "t": 1.0},
		{"do": "wait", "t": 0.5},
		{"do": "sound", "stream": _a(CREEPY + "blood splash 2.wav"), "db": -2.0, "at": "monster"},
		{"do": "shake", "amount": 0.04, "t": 0.8},
		{"do": "wait", "t": 0.7},
		{"do": "black", "t": 0.3},
		{"do": "wait", "t": 0.6},
	]
	return s


## Fumiko, the cold one: she rises out of the floor right in front of him, her hands come up to his face,
## everything goes cold and blue, then black.
func _fumiko() -> JHKillStyle:
	var s := JHKillStyle.new()
	s.place = "front"
	s.start_distance = 0.62
	s.min_gap = 0.27
	s.face_light = 0.5
	s.face_light_color = Color(0.6, 0.75, 1.0)
	s.steps = [
		{"do": "offset", "y": -1.25, "t": 0.0},
		{"do": "rest"},
		{"do": "pose", "turns": {"@arm_l": Vector3(-40, 0, 10), "@arm_r": Vector3(-40, 0, -10), "@head": Vector3(-6, 0, 12)}, "t": 0.0},
		{"do": "turn", "t": 0.45},
		{"do": "tint", "color": Color(0.35, 0.55, 1.0, 0.18), "t": 1.2},
		{"do": "sound", "stream": _a(TH + "VOC/VOC_04.wav"), "db": 0.0, "cut": 3.0},
		{"do": "sound", "stream": _a(CREEPY + "strong breathe person.wav"), "db": -2.0, "at": "monster"},
		{"do": "offset", "y": 0.0, "t": 1.8, "ease": "out"},
		{"do": "wait", "t": 1.6},
		{"do": "pose", "turns": {"@arm_l": Vector3(-118, 0, -30), "@arm_r": Vector3(-118, 0, 30),
			"@forearm_l": Vector3(-25, 0, -10), "@forearm_r": Vector3(-25, 0, 10), "@head": Vector3(-12, 0, 24)}, "t": 0.7, "ease": "out"},
		{"do": "approach", "to": 0.42, "t": 0.7},
		{"do": "tint", "color": Color(0.3, 0.5, 1.0, 0.5), "t": 1.0},
		{"do": "light", "energy": 0.9, "t": 0.8},
		{"do": "fov", "by": -8.0, "t": 1.0},
		{"do": "wait", "t": 0.4},
		{"do": "sound", "stream": _a(DEATH), "db": 2.0, "keep": true},
		{"do": "wait", "t": 0.4},
		{"do": "jumpscare", "sounds": [], "db": 3.0, "strength": 0.6},
		{"do": "flash", "color": Color(0.7, 0.85, 1.0, 0.8), "t": 0.5},
		{"do": "wait", "t": 0.35},
		{"do": "black", "t": 0.6},
		{"do": "wait", "t": 0.6},
	]
	return s


## Teke Teke (cassette): the knocking comes up fast behind the dark; then she is there, right at his feet on
## the floor, and the view is pulled down to her face. A beat. She springs up at him; the cut: the view drops
## straight to the floor (he is in two halves now, like her), red, shaking, and her face comes down to his.
func _it() -> JHKillStyle:
	var s := JHKillStyle.new()
	s.place = "front"
	s.start_distance = 0.75
	s.min_gap = 0.3
	s.face_light = 0.45
	s.face_light_color = Color(0.9, 0.86, 0.8)
	s.face_light_range = 2.2
	var taps: Array = []
	for i in 7:
		taps.append({"do": "sound", "stream": _a(KN + "impactWood_light_00%d.ogg" % (i % 5)), "db": -6.0 + i * 1.5,
			"pitch": 1.15 if i % 2 == 0 else 0.92})
		taps.append({"do": "wait", "t": 0.08 if i % 2 == 0 else 0.15})
	s.steps = [
		{"do": "hide"},
		{"do": "clip", "names": ["Zombie Crawl"], "speed": 0.0, "seek": 0.05, "else": []},
	]
	s.steps.append_array(taps)
	s.steps.append_array([
		# there, at his feet: the view is dragged down to her
		{"do": "show"},
		{"do": "sound", "stream": _a(TH + "STING/STING_08.wav"), "db": 2.0, "cut": 1.4},
		{"do": "turn", "t": 0.22},
		{"do": "shake", "amount": 0.02, "t": 0.3},
		{"do": "pose", "turns": {"@head": Vector3(-14, 0, 26)}, "t": 0.6},
		{"do": "wait", "t": 0.9},
		{"do": "sound", "stream": _a(TH + "VOC/VOC_01.wav"), "db": 0.0, "pitch": 1.3, "at": "monster", "cut": 1.2},
		{"do": "wait", "t": 0.5},
		{"do": "sound", "stream": _a(DEATH), "db": 2.0, "keep": true},
		{"do": "wait", "t": 0.3},
		# she springs up at him, hands first
		{"do": "pose", "turns": {"@arm_l": Vector3(-80, 0, 10), "@arm_r": Vector3(-80, 0, -10), "@head": Vector3(-20, 0, 10)}, "t": 0.12, "ease": "out"},
		{"do": "offset", "y": 1.05, "t": 0.14, "ease": "out"},
		{"do": "approach", "to": 0.32, "t": 0.14, "ease": "in"},
		{"do": "wait", "t": 0.12},
		{"do": "jumpscare", "sounds": [], "db": 5.0, "strength": 0.85},
		{"do": "sound", "stream": _a("res://game/assets/kenney/rpg_audio/Audio/knifeSlice2.ogg"), "db": 2.0, "pitch": 0.6},
		{"do": "sound", "stream": _a(CREEPY + "blood slpash 1.wav"), "db": 0.0},
		# the cut: the view drops straight to the floor, red
		{"do": "flash", "color": Color(0.7, 0.0, 0.0, 0.7), "t": 0.4},
		{"do": "tint", "color": Color(0.45, 0.0, 0.0, 0.42), "t": 0.5},
		{"do": "fall", "t": 0.32, "height": 0.14, "roll": 9.0, "back": 0.0},
		{"do": "wait", "t": 0.3},
		{"do": "sound", "stream": _a(KN + "impactSoft_heavy_002.ogg"), "db": 3.0},
		{"do": "shake", "amount": 0.06, "t": 0.6},
		{"do": "offset", "y": 0.0, "t": 0.3, "ease": "in"},
		{"do": "rest"},
		{"do": "clip", "names": ["Zombie Crawl"], "speed": 0.0, "seek": 2.6, "else": []},
		{"do": "wait", "t": 0.5},
		# on the floor with him: her face comes down level with his
		{"do": "eye_level", "t": 0.7, "extra": 0.02},
		{"do": "approach", "to": 0.45, "t": 0.9, "ease": "inout"},
		{"do": "sound", "stream": _a(CREEPY + "blood splash 2.wav"), "db": -4.0, "at": "monster"},
		{"do": "wait", "t": 1.2},
		{"do": "black", "t": 0.6},
		{"do": "wait", "t": 0.5},
	])
	return s


## Hachishaku-sama (binoculars): a hand on his shoulder from behind; the view is pulled round and up to her,
## bent down from far above under the hat; "po... po... po..." close; her face comes down to his; black.
func _follower() -> JHKillStyle:
	var po := "res://game/assets/made_here/murmurs/hachishaku/hachishaku_po_%02d.wav"
	var s := JHKillStyle.new()
	s.place = "behind"
	s.start_distance = 0.8
	s.min_gap = 0.3
	s.face_light = 0.4
	s.face_light_color = Color(1.0, 0.78, 0.5)
	s.face_light_range = 2.6
	s.look_offset = Vector3(0, -0.04, 0)
	s.track_speed = 6.0
	s.steps = [
		# the hand on the shoulder: cloth, a small jolt, the view tugged
		{"do": "sound", "stream": _a("res://game/assets/kenney/rpg_audio/Audio/cloth3.ogg"), "db": 2.0},
		{"do": "shake", "amount": 0.018, "t": 0.35},
		{"do": "tilt", "deg": -7.0, "t": 0.3},
		{"do": "clip", "names": ["mixamo_com"], "speed": 0.0, "seek": 0.3, "else": []},
		{"do": "wait", "t": 0.5},
		{"do": "sound", "stream": _a(po % 0), "db": -1.0, "at": "monster"},
		{"do": "wait", "t": 0.5},
		# pulled round: she is there, high above, the hat, the head bowed
		{"do": "turn", "t": 1.4},
		{"do": "tilt", "deg": 0.0, "t": 1.0},
		{"do": "wait", "t": 1.7},
		# she bends down to him, slowly; the voice right at his face
		{"do": "sound", "stream": _a(po % 2), "db": 3.0, "at": "monster"},
		{"do": "pose", "turns": {"@spine": Vector3(26, 0, 0), "@chest": Vector3(22, 0, 0), "@neck": Vector3(-12, 0, 0), "@head": Vector3(-24, 0, 16)}, "t": 2.2},  # bent at the waist, the face kept upright under the brim
		{"do": "approach", "to": 0.55, "t": 2.2, "ease": "inout"},
		{"do": "fov", "by": -8.0, "t": 2.4},
		{"do": "wait", "t": 2.0},
		{"do": "eye_level", "t": 1.0, "extra": 0.04},
		{"do": "approach", "to": 0.4, "t": 1.0, "ease": "inout"},
		{"do": "sound", "stream": _a(po % 4), "db": 5.0, "at": "monster", "pitch": 0.9},
		{"do": "wait", "t": 1.1},
		{"do": "sound", "stream": _a(DEATH), "db": 2.0, "keep": true},
		{"do": "wait", "t": 0.4},
		{"do": "approach", "to": 0.22, "t": 0.14, "ease": "in"},
		{"do": "jumpscare", "sounds": [], "db": 5.0, "strength": 0.8},
		{"do": "wait", "t": 0.2},
		{"do": "black", "t": 0.05},
		{"do": "wait", "t": 0.5},
	]
	return s
