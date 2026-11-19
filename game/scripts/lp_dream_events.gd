extends RefCounted
## Developer jump through a dream's scripted events (F4 next, Shift+F4 previous; lp_dev_commands.gd).
## Each dream has its events in story order. A jump sets what that event needs (story flags, the loop, the
## dream clock, a step of the dream's own script), then puts the player NEXT TO it, facing it: a few metres
## before a trigger zone, within reach of a thing to use, or on a given marker. Developer-only text (not in
## the strings table, like the rest of DevTools).
##
## An event: {"label": String,
##   "at": what it is: a node name anywhere in the level, a node path ("Waymarks/Waymark0/Use"),
##         "prop:<level property holding a NodePath>", or a Vector3,
##   "look": what to face (same forms; default "at"),   "stand": a marker to stand on exactly,
##   "use": true = stand within reach to press E (1.2 m),   "dist": metres from it (default: 3, or just
##         outside a zone's box),
##   "flags": story flags to set,   "set": {level property: value},
##   "calls": [{"m": method on the level, "args": [...], "if": [property, value], "unless": [property, value]}],
##   "minutes": the dream clock (booth): run it to just before this minute so the timed event fires,
##   "wait": seconds to let things happen before the jump}

const META := &"dev_event_index"
const USE_DIST := 1.2

## Scene file name -> events.
const EVENTS := {
	"hospital": [
		{"label": "film the reception desk", "at": "Film_reception"},
		{"label": "the nurse station phone rings", "at": "Zone_cp_Nurse", "flags": ["tape_filmed_reception"]},
		{"label": "a face looks round the corner (corridor A west)", "at": "Zone_tape_corrA_w", "flags": ["tape_filmed_reception"]},
		{"label": "film room 4 (the doctor wakes)", "at": "Film_room4", "flags": ["tape_filmed_reception"]},
		{"label": "the wheelchair rolls (corridor A east)", "at": "Zone_tape_corrA_e", "flags": ["tape_filmed_reception", "tape_filmed_room4"]},
		{"label": "steps overhead (corridor B)", "at": "Zone_cp_CorridorB", "flags": ["tape_filmed_reception", "tape_filmed_room4"]},
		{"label": "the patient in the wheelchair (ward)", "at": "prop:chair_patient_path", "dist": 3.5,
			"flags": ["tape_filmed_reception", "tape_filmed_room4"]},
		{"label": "film the ward", "at": "Film_ward", "flags": ["tape_filmed_reception", "tape_filmed_room4"]},
		{"label": "the back door is chained", "at": "BackDoorUse", "use": true,
			"flags": ["tape_filmed_reception", "tape_filmed_room4", "tape_filmed_ward"]},
		{"label": "a whisper in the records room", "at": "Zone_tape_records", "flags": ["tape_filmed_ward", "tape_chained_seen"]},
		{"label": "Kenji's tape", "at": "Lore_kenji", "use": true, "flags": ["tape_filmed_ward", "tape_chained_seen"]},
		{"label": "play the tape back (security room)", "at": "MonitorUse", "use": true,
			"flags": ["tape_filmed_ward", "tape_chained_seen", "lore_tape_kenji"]},
		{"label": "the TV in the day room", "at": "Zone_tape_dayroom", "flags": ["tape_chained_seen", "lore_tape_kenji", "tape_played_back"]},
		{"label": "film the writing in the chapel", "at": "Film_writing", "flags": ["tape_chained_seen", "lore_tape_kenji", "tape_played_back"]},
		{"label": "the figure at the end of corridor D", "at": "Zone_tape_corrD_w", "flags": ["tape_played_back", "tape_filmed_writing"]},
		{"label": "the key in the clock (office)", "at": "ClockUse", "use": true, "flags": ["tape_played_back", "tape_filmed_writing"]},
		{"label": "open the stairwell door", "at": "StairDoorUse", "use": true, "flags": ["tape_filmed_writing", "tape_key"]},
		{"label": "down the stairs to the basement", "stand": "Checkpoints/Stairwell", "look": "Zone_tape_shaft", "flags": ["tape_key", "tape_stairs_open"]},
		{"label": "knocking in the morgue", "at": "Zone_tape_morgue", "flags": ["tape_key", "tape_stairs_open"],
			"calls": [{"m": "_arrive_below", "unless": ["_where", 2]}]},
		{"label": "the cold locker", "at": "ColdLockerUse", "use": true, "flags": ["tape_stairs_open", "tape_knocking"],
			"calls": [{"m": "_arrive_below", "unless": ["_where", 2]}]},
		{"label": "the fuse box (power below)", "at": "FuseUse", "use": true, "flags": ["tape_stairs_open", "tape_saw_lock"],
			"calls": [{"m": "_arrive_below", "unless": ["_where", 2]}]},
		{"label": "Kenji's bag (the chase starts)", "at": "BagUse", "use": true, "flags": ["tape_stairs_open", "tape_saw_lock", "tape_power"],
			"calls": [{"m": "_arrive_below", "unless": ["_where", 2]}]},
		{"label": "out through the back door", "at": "BackDoorUse", "use": true, "flags": ["tape_power", "tape_bag"],
			"calls": [{"m": "_arrive_up", "unless": ["_where", 0]}]},
	],
	"booth": [
		{"label": "02:15 she comes (watch the cameras)", "stand": "Start", "look": "MonitorsUse", "minutes": 135.0},
		{"label": "02:22 a car alarm", "stand": "Start", "look": "MonitorsUse", "minutes": 142.0},
		{"label": "02:30 the phone: only breathing", "stand": "Start", "look": "PhoneUse", "minutes": 150.0},
		{"label": "02:45 knocking on the booth door", "stand": "Start", "look": "DoorUse", "minutes": 165.0},
		{"label": "02:50 a wheelchair in bay 14", "stand": "Start", "look": "MonitorsUse", "minutes": 170.0},
		{"label": "03:05 the ramp light fires by itself", "stand": "Start", "look": "MonitorsUse", "minutes": 185.0},
		{"label": "03:12 headlights in an empty car", "stand": "Start", "look": "MonitorsUse", "minutes": 192.0},
		{"label": "03:16 her voice on the radio", "stand": "Start", "look": "RadioUse", "minutes": 196.0},
		{"label": "03:20 the power cut", "stand": "Start", "look": "MonitorsUse", "minutes": 200.0},
		{"label": "take the torch", "at": "TorchUse", "use": true, "minutes": 200.0, "wait": 0.6},
		{"label": "the lift opens by itself", "at": "Zone_booth_near_lift", "minutes": 200.0, "wait": 0.6, "flags": ["booth_torch"]},
		{"label": "the breaker: no fuse", "at": "BreakerUse", "use": true, "minutes": 200.0, "wait": 0.6, "flags": ["booth_torch"]},
		{"label": "the maintenance locker (stair key)", "at": "MLockerUse", "use": true, "minutes": 200.0, "wait": 0.6, "flags": ["booth_torch"]},
		{"label": "the stair door down to B3", "at": "StairDoorUse", "use": true, "minutes": 200.0, "wait": 0.6,
			"flags": ["booth_torch", "booth_stairkey"]},
		{"label": "B3: the chairs", "at": "Zone_rd_b3", "minutes": 200.0, "wait": 0.6, "flags": ["booth_torch", "booth_stairkey"]},
		{"label": "B3: the house phone rings", "at": "Zone_rd_elec", "minutes": 200.0, "wait": 0.6, "flags": ["booth_torch", "booth_stairkey"]},
		{"label": "B3: the spare fuse", "at": "FuseUse", "use": true, "minutes": 200.0, "wait": 0.6, "flags": ["booth_torch", "booth_stairkey"]},
		{"label": "B3: the nook and the tags", "at": "Zone_rd_nook", "minutes": 200.0, "wait": 0.6, "flags": ["booth_torch", "booth_stairkey"]},
		{"label": "fit the fuse in the breaker", "at": "BreakerUse", "use": true, "minutes": 200.0, "wait": 0.6,
			"flags": ["booth_torch", "booth_stairkey", "booth_fuse"]},
		{"label": "back in the booth: hour two", "stand": "Start", "look": "MonitorsUse", "minutes": 200.0, "wait": 0.6,
			"flags": ["booth_fuse"], "calls": [{"m": "_power_back", "unless": ["power_on", true]}]},
		{"label": "03:33 a shop on the radio", "stand": "Start", "look": "RadioUse", "minutes": 213.0, "watch2": true},
		{"label": "03:42 someone in the booth with him", "stand": "Start", "look": "MonitorsUse", "minutes": 222.0, "watch2": true},
		{"label": "04:00 the lift opens", "stand": "Start", "look": "MonitorsUse", "minutes": 240.0, "watch2": true},
		{"label": "04:05 head office rings", "stand": "Start", "look": "PhoneUse", "minutes": 245.0, "watch2": true},
		{"label": "04:30 the voice asks to be let in", "stand": "Start", "look": "DoorUse", "minutes": 270.0, "watch2": true},
		{"label": "04:51 her face at the glass", "stand": "Start", "look": "DoorUse", "minutes": 291.0, "watch2": true},
		{"label": "05:00 the shutter opens: walk out", "stand": "Start", "look": "DoorUse", "minutes": 300.0, "watch2": true},
		{"label": "the daylight at the top of the ramp", "at": "Zone_booth_daylight", "minutes": 300.0, "watch2": true, "wait": 1.0},
	],
	"watch": [
		{"label": "loop 1: someone looks round the corridor", "at": "Zone_w_corr_mid", "calls": [{"m": "_apply_loop", "args": [1], "unless": ["loop", 1]}]},
		{"label": "loop 1: the cat (north corridor)", "at": "Zone_w_north", "calls": [{"m": "_apply_loop", "args": [1], "unless": ["loop", 1]}]},
		{"label": "loop 1: steps in the corridor (study)", "at": "Zone_w_study", "calls": [{"m": "_apply_loop", "args": [1], "unless": ["loop", 1]}]},
		{"label": "loop 1: newspapers at the genkan", "at": "Zone_w_genkan", "calls": [{"m": "_apply_loop", "args": [1], "unless": ["loop", 1]}]},
		{"label": "loop 1: the hour hand (drawer)", "at": "DrawerUse", "use": true, "calls": [{"m": "_apply_loop", "args": [1], "unless": ["loop", 1]}]},
		{"label": "loop 1: the hour hand on the clock", "at": "ClockUse", "use": true, "flags": ["watch_has_hour"],
			"calls": [{"m": "_apply_loop", "args": [1], "unless": ["loop", 1]}]},
		{"label": "loop 2: the phone rings", "at": "Zone_w_corr_mid", "calls": [{"m": "_apply_loop", "args": [2], "unless": ["loop", 2]}]},
		{"label": "loop 2: knocking at the front door", "at": "Zone_w_genkan", "calls": [{"m": "_apply_loop", "args": [2], "unless": ["loop", 2]}]},
		{"label": "loop 2: the answering machine", "at": "PhoneUse", "use": true, "calls": [{"m": "_apply_loop", "args": [2], "unless": ["loop", 2]}]},
		{"label": "loop 2: the minute hand (altar)", "at": "AltarUse", "use": true, "calls": [{"m": "_apply_loop", "args": [2], "unless": ["loop", 2]}]},
		{"label": "loop 2: the minute hand on the clock", "at": "ClockUse", "use": true, "flags": ["watch_has_minute"],
			"calls": [{"m": "_apply_loop", "args": [2], "unless": ["loop", 2]}]},
		{"label": "loop 3: the lights go out down the extension", "at": "Zone_w_ext1", "calls": [{"m": "_apply_loop", "args": [3], "unless": ["loop", 3]}]},
		{"label": "loop 3: the photograph", "at": "PhotoUse", "use": true, "calls": [{"m": "_apply_loop", "args": [3], "unless": ["loop", 3]}]},
		{"label": "loop 3: the alcove (kept tag)", "at": "KeptTagUse", "use": true, "flags": ["watch_alcove"],
			"calls": [{"m": "_apply_loop", "args": [3], "unless": ["loop", 3]}]},
		{"label": "loop 3: the Lost Property door", "at": "LostDoorUse", "use": true, "calls": [{"m": "_apply_loop", "args": [3], "unless": ["loop", 3]}]},
		{"label": "loop 3: the key in the suitcase", "at": "SuitcaseUse", "use": true, "calls": [{"m": "_apply_loop", "args": [3], "unless": ["loop", 3]}]},
		{"label": "loop 3: the key in the clock", "at": "ClockUse", "use": true, "flags": ["watch_has_key"],
			"calls": [{"m": "_apply_loop", "args": [3], "unless": ["loop", 3]}]},
		{"label": "loop 4 (her night): the letter", "at": "LetterUse", "use": true, "calls": [{"m": "_apply_loop", "args": [4], "unless": ["loop", 4]}]},
		{"label": "loop 4: pack her bag", "at": "BagUse", "use": true, "flags": ["watch_f_letter"],
			"calls": [{"m": "_apply_loop", "args": [4], "unless": ["loop", 4]}]},
		{"label": "loop 4: call to her", "at": "CallUse", "use": true, "flags": ["watch_f_letter", "watch_f_packed"],
			"calls": [{"m": "_apply_loop", "args": [4], "unless": ["loop", 4]}]},
		{"label": "loop 4: look through the gap", "at": "Zone_w_gap", "dist": 1.6, "flags": ["watch_f_packed", "watch_ajar"],
			"calls": [{"m": "_apply_loop", "args": [4], "unless": ["loop", 4]}]},
		{"label": "loop 4: her watch", "at": "HerWatchUse", "use": true, "flags": ["watch_ajar", "watch_f_seen"],
			"calls": [{"m": "_apply_loop", "args": [4], "unless": ["loop", 4]}]},
		{"label": "loop 5: a door slams (store room)", "at": "Zone_w_store", "calls": [{"m": "_apply_loop", "args": [5], "unless": ["loop", 5]}]},
		{"label": "loop 5: crying in her room", "at": "Zone_w_fumiko", "calls": [{"m": "_apply_loop", "args": [5], "unless": ["loop", 5]}]},
		{"label": "loop 5: the watch (mirror)", "at": "WatchUse", "use": true, "calls": [{"m": "_apply_loop", "args": [5], "unless": ["loop", 5]}]},
		{"label": "loop 5: the watch into the clock", "at": "ClockUse", "use": true, "flags": ["watch_has_watch"],
			"calls": [{"m": "_apply_loop", "args": [5], "unless": ["loop", 5]}]},
		{"label": "loop 6: set the clock", "at": "ClockUse", "use": true, "calls": [{"m": "_apply_loop", "args": [6], "unless": ["loop", 6]}]},
	],
	"cassette": [
		{"label": "take the cassette player", "at": "CassettePlayerUse", "use": true},
		{"label": "footsteps upstairs (corridor)", "at": "Zone_cassette_corr", "flags": ["cassette_player"]},
		{"label": "the piano (east corridor)", "at": "Zone_cassette_corr_east", "flags": ["cassette_player"]},
		{"label": "tape 1 (class 2B)", "at": "Tape1Use", "use": true, "flags": ["cassette_player"]},
		{"label": "a desk slams in 2B", "at": "Zone_cassette_in_2b", "flags": ["cassette_player", "cassette_tape_1"]},
		{"label": "tape 2 (music room)", "at": "Tape2Use", "use": true, "flags": ["cassette_player", "cassette_tape_1"]},
		{"label": "the nurse's key (staff room)", "at": "NurseKeyUse", "use": true, "flags": ["cassette_tape_1", "cassette_tape_2"]},
		{"label": "the staff room phone", "at": "PhoneUse", "use": true, "flags": ["cassette_tape_2", "cassette_nurse_key", "cassette_phone_ringing"]},
		{"label": "tape 4 (nurse's room)", "at": "Tape4Use", "use": true, "flags": ["cassette_tape_2", "cassette_nurse_key"]},
		{"label": "the library door slams (west wing)", "at": "Zone_cassette_west_wing", "flags": ["cassette_tape_1", "cassette_tape_2", "cassette_tape_4"]},
		{"label": "books fall (library)", "at": "Zone_cassette_in_lib", "flags": ["cassette_tape_1", "cassette_tape_2", "cassette_tape_4"]},
		{"label": "tape 3 (library)", "at": "Tape3Use", "use": true, "flags": ["cassette_tape_1", "cassette_tape_2", "cassette_tape_4"]},
		{"label": "knocks in the girls' toilet", "at": "Zone_cassette_toilet_near", "flags": ["cassette_tape_3"]},
		{"label": "knock back on the toilet door", "at": "ToiletDoorUse", "use": true, "flags": ["cassette_tape_3", "cassette_knocked"]},
		{"label": "the PA (broadcast room)", "at": "PAUse", "use": true,
			"flags": ["cassette_tape_1", "cassette_tape_2", "cassette_tape_3", "cassette_tape_4", "cassette_bcast_key"]},
		{"label": "the walkway", "at": "Zone_cassette_walkway", "flags": ["cassette_pa_on", "cassette_exit_open"]},
		{"label": "the ball (walkway)", "at": "Zone_cassette_walk_mid", "flags": ["cassette_pa_on", "cassette_exit_open"]},
		{"label": "the gym", "at": "Zone_cassette_gym", "flags": ["cassette_exit_open"]},
		{"label": "gym key 1 (store room)", "at": "Key1Use", "use": true, "flags": ["cassette_exit_open", "cassette_in_gym"]},
		{"label": "the store room phone", "at": "StorePhoneUse", "use": true, "flags": ["cassette_exit_open", "cassette_in_gym", "cassette_store_ringing"]},
		{"label": "gym key 2 (stage)", "at": "Key2Use", "use": true, "flags": ["cassette_exit_open", "cassette_in_gym"]},
		{"label": "the back door", "at": "BackDoorUse", "use": true, "flags": ["cassette_exit_open", "cassette_in_gym"]},
	],
	"binoculars": [
		{"label": "the pole light dies (trailhead)", "at": "Zone_bino_forest"},
		{"label": "a branch snaps", "at": "Zone_bino_branch"},
		{"label": "the first charm (waymark 0)", "at": "Waymarks/Waymark0/Use", "use": true},
		{"label": "someone runs across the path (J1)", "at": "Zone_bino_j1"},
		{"label": "giggling at the dead end", "at": "Zone_bino_d1"},
		{"label": "the fallen tree", "at": "Zone_bino_fallen"},
		{"label": "crying by the bank", "at": "Zone_bino_bank"},
		{"label": "steps on the bridge", "at": "Zone_bino_bridge"},
		{"label": "a light where no charm is lit", "at": "Zone_bino_l2_view"},
		{"label": "the camp", "at": "Zone_bino_camp"},
		{"label": "the camp has changed (the loop)", "at": "Zone_bino_loop_back", "set": {"loop_started": true}},
		{"label": "the grove", "at": "Zone_bino_grove"},
		{"label": "the upper path (chanting)", "at": "Zone_bino_upper"},
		{"label": "the hut", "at": "Zone_bino_hut"},
		{"label": "the steps are blocked", "at": "Zone_bino_steps"},
		{"label": "the storehouse door (dials)", "at": "Zone_bn_kura_front"},
		{"label": "inside the storehouse", "at": "Zone_bn_kura_in", "calls": [{"m": "_unlock_kura", "unless": ["kura_open", true]}]},
		{"label": "the storehouse phone", "at": "PhoneUse", "use": true, "flags": ["bn_phone_ringing"],
			"calls": [{"m": "_unlock_kura", "unless": ["kura_open", true]}]},
		{"label": "cave: the shoes", "at": "Zone_bn_cave_d1", "calls": [{"m": "_unlock_kura", "unless": ["kura_open", true]}]},
		{"label": "cave: the dead tags", "at": "Zone_bn_cave_d2", "calls": [{"m": "_unlock_kura", "unless": ["kura_open", true]}]},
		{"label": "cave: the keep", "at": "Zone_bn_keep", "calls": [{"m": "_unlock_kura", "unless": ["kura_open", true]}]},
		{"label": "out of the cave mouth (lantern out)", "at": "Zone_bn_cave_mouth", "dist": 2.0,
			"calls": [{"m": "_unlock_kura", "unless": ["kura_open", true]}, {"m": "_blow_out", "unless": ["lantern_out", true]}]},
		{"label": "the shrine platform", "at": "Zone_bino_platform"},
		{"label": "give the omamori back", "at": "ReturnUse", "use": true},
		{"label": "pray", "at": "PrayUse", "use": true, "flags": ["bino_returned"]},
		{"label": "the chase: halfway down", "at": "Zone_bino_chase_mid", "calls": [{"m": "_start_chase", "unless": ["phase", 3]}]},
		{"label": "the chase: the bottom", "at": "Zone_bino_chase_end", "calls": [{"m": "_start_chase", "unless": ["phase", 3]}]},
		{"label": "the bus stop bench", "at": "BenchUse", "use": true, "flags": ["bino_at_bus"]},
	],
}


## The events of the dream being played (empty when not in a dream).
static func events_of(level: Node) -> Array:
	if level == null or level.scene_file_path == "":
		return []
	return EVENTS.get(level.scene_file_path.get_file().get_basename(), [])


## Jump `step` events on (1 = next, -1 = previous). Returns the line to show.
static func jump(tree: SceneTree, step: int) -> String:
	var level := tree.current_scene as LPDreamLevel
	var list := events_of(level)
	if list.is_empty():
		return "Not in a dream (no events to jump to)"
	var i := clampi(int(level.get_meta(META, -1)) + step, 0, list.size() - 1)
	level.set_meta(META, i)
	var e: Dictionary = list[i]
	await _prepare(level, e)
	if not is_instance_valid(level) or not level.is_inside_tree():
		return ""
	var where := place(level, e)
	return "Event %d/%d: %s%s" % [i + 1, list.size(), e["label"], "" if where else "  (could not find it)"]


static func _prepare(level: LPDreamLevel, e: Dictionary) -> void:
	for f: String in e.get("flags", []):
		Story.set_flag(StringName(f), true)
	var props: Dictionary = e.get("set", {})
	for k: String in props:
		level.set(k, props[k])
	if bool(e.get("watch2", false)):
		# the booth's second hour: power back and the watch restarted, if the jump skipped them
		if not bool(level.get(&"power_on")):
			level.call(&"_power_back")
		if int(level.get(&"phase")) == 1:  # Phase.CUT
			level.call(&"_start_watch2")
	for c: Dictionary in e.get("calls", []):
		if c.has("if") and level.get(StringName(str((c["if"] as Array)[0]))) != (c["if"] as Array)[1]:
			continue
		if c.has("unless") and level.get(StringName(str((c["unless"] as Array)[0]))) == (c["unless"] as Array)[1]:
			continue
		level.callv(StringName(str(c["m"])), c.get("args", []))
	if e.has("minutes") and float(level.get(&"minutes")) < float(e["minutes"]):
		# just before it: the next frame crosses the minute and the dream's own timetable fires it
		level.set(&"minutes", float(e["minutes"]) - 0.05)
	var wait := float(e.get("wait", 0.0))
	if wait > 0.0:
		await level.get_tree().create_timer(wait).timeout
	else:
		await level.get_tree().process_frame


## Put the player next to the event, facing it. False when its node is not in the level.
static func place(level: LPDreamLevel, e: Dictionary) -> bool:
	var p := level.player
	var target: Variant = _resolve(level, e.get("at", e.get("look", "")))
	var look: Variant = _resolve(level, e.get("look", e.get("at", "")))
	var stand: Node3D = null
	if e.has("stand"):
		stand = _resolve(level, e["stand"]) as Node3D
	if stand == null and target == null:
		return false
	var look_at := _point(look if look != null else target)
	var foot: Vector3
	if stand != null:
		foot = stand.global_position
	else:
		var dist := float(e.get("dist", USE_DIST if bool(e.get("use", false)) else 3.0))
		if not e.has("dist") and target is Area3D:
			dist = _zone_reach(target as Area3D) + 1.5
		foot = _stand_near(level, _point(target), dist, p.global_position)
	var to := look_at - foot
	var yaw := atan2(-to.x, -to.z)
	p.teleport_to(Transform3D(Basis(Vector3.UP, yaw), foot))
	p.look_toward(look_at, 0.05)
	return true


static func _resolve(level: Node, what: Variant) -> Variant:
	if what is Vector3:
		return what
	var s := str(what)
	if s == "":
		return null
	if s.begins_with("prop:"):
		var np: Variant = level.get(StringName(s.trim_prefix("prop:")))
		return level.get_node_or_null(np as NodePath) if np is NodePath else null
	if s.contains("/"):
		return level.get_node_or_null(NodePath(s))
	return level.find_child(s, true, false)


## Where a thing is: a use box's or zone's box centre, a node's position.
static func _point(v: Variant) -> Vector3:
	if v is Vector3:
		return v
	var n := v as Node3D
	if n is CollisionObject3D:
		for c: Node in n.get_children():
			if c is CollisionShape3D:
				return (c as Node3D).global_position
	return n.global_position


## How far a zone's box reaches from its middle across the floor.
static func _zone_reach(z: Area3D) -> float:
	for c: Node in z.get_children():
		var cs := c as CollisionShape3D
		if cs != null and cs.shape is BoxShape3D:
			var s := (cs.shape as BoxShape3D).size * cs.global_basis.get_scale()
			return maxf(s.x, s.z) * 0.5
		if cs != null and cs.shape is SphereShape3D:
			return (cs.shape as SphereShape3D).radius
	return 1.5


## A floor spot `dist` from `target` where the player fits and sees it, on the side the player comes from if
## it can be (else any side; closer, then farther). The floor is the low ground round it, never the top of a
## table or a cabinet next to it.
static func _stand_near(level: LPDreamLevel, target: Vector3, dist: float, came_from: Vector3) -> Vector3:
	var space := level.get_world_3d().direct_space_state
	var ex: Array[RID] = [level.player.get_rid()]
	var home := Vector2(came_from.x - target.x, came_from.z - target.z)
	var home_a := home.angle() if home.length() > 0.1 else 0.0
	var dirs: Array[float] = []
	for k in 16:
		dirs.append(home_a + TAU * k / 16.0)
	dirs.sort_custom(func(a: float, b: float) -> bool: return absf(wrapf(a - home_a, -PI, PI)) < absf(wrapf(b - home_a, -PI, PI)))
	var low := INF
	for d: float in [dist, dist - 0.5, dist + 0.5, dist + 1.0, dist + 2.0, dist - 1.0, 1.5, 1.0, 0.8]:
		if d < 0.6:
			continue
		var ring: Array[Vector3] = []
		for a: float in dirs:
			var x := target.x + cos(a) * d
			var z := target.z + sin(a) * d
			var fy := _floor(space, Vector3(x, target.y + 0.5, z), ex)
			if fy == -INF or fy < target.y - 2.6 or fy > target.y + 0.2:
				continue
			ring.append(Vector3(x, fy, z))
			low = minf(low, fy)
		for foot: Vector3 in ring:
			if foot.y > low + 0.6:
				continue  # on top of something
			if not _fits(space, foot, ex):
				continue
			var eye := foot + Vector3(0, 1.6, 0)
			# (seen from the eye: a low thing is checked at chest height, so the bed it lies on does not hide it)
			var q := PhysicsRayQueryParameters3D.create(eye, Vector3(target.x, maxf(target.y, foot.y + 1.2), target.z), 1)
			q.exclude = ex
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and (hit["position"] as Vector3).distance_to(target) > 0.6:
				continue  # a wall between
			return foot
	var tf := _floor(space, target + Vector3(0, 0.3, 0), ex)
	return Vector3(target.x, tf if tf != -INF else target.y - 1.2, target.z)


static func _floor(space: PhysicsDirectSpaceState3D, from: Vector3, ex: Array[RID]) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 4.0, 0), 3)
	q.exclude = ex
	var r := space.intersect_ray(q)
	return (r["position"] as Vector3).y if not r.is_empty() else -INF


static func _fits(space: PhysicsDirectSpaceState3D, foot: Vector3, ex: Array[RID]) -> bool:
	var sq := PhysicsShapeQueryParameters3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.3
	cyl.height = 1.5
	sq.shape = cyl
	sq.transform = Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.9, 0))
	sq.collision_mask = 3
	sq.exclude = ex
	return space.intersect_shape(sq, 1).is_empty()
