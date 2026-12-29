extends Node

## Global StoryManager autoload — single authority for chapter progression,
## Chapter 1 stage flags, seen-tutorial flags, and story beat playback.

signal stage_changed(stage: String)
signal chapter_changed(chapter_id: int)
signal subchapter_cleared(chapter_id: int, sub_id: int)

const STORY_GATE_LEVEL: int = 4
const MAX_RELEASED_CHAPTER: int = 2
const MAX_RELEASED_CH2_SUB: int = 5
const CHAPTER_LEVEL_CAPS: Dictionary = {1: 5, 2: 10, 3: 15, 4: 20, 5: 25, 6: 30}

const CHAPTER_DEFS: Dictionary = {
	1: {
		"title": "PULSE APP BREACH",
		"desc": "Trojan, Worm, and Gatekeeper viruses are jamming your PULSE app's outbound Net link.",
		"objective": "Clear the Gatekeeper virus in Subchapter 1.6 to connect to Net 2.0",
		"subchapters": [
			{"short": "Boot", "title": "First Boot", "desc": "Clear the calibration Trojan to initialize your PULSE Desk.", "objective": "Clear the Trojan tutorial", "cta_label": "◎ SCAN CORE!", "entry_type": "battle", "battle_config": {}, "replay_config": {}, "log": "Initialized your PULSE Desk and cleared a calibration Trojan during first boot."},
			{"short": "Anomaly", "title": "App Core Anomaly", "desc": "Sweep the App Core and delete the Worm.", "objective": "Run SCAN CORE! in the Tensor Grid", "cta_label": "◎ SCAN CORE!", "entry_type": "battle", "battle_config": {}, "replay_config": {}, "log": "Traced the outbound Net blockage to a Worm inside the app core and purged it."},
			{"short": "Prompts", "title": "Battle Prompts", "desc": "Inspect Loadout #1 and purge the corrupted cache.", "objective": "Inspect Loadout #1 in AGENT > LOADOUTS", "cta_label": "≡ OPEN AGENT LOADOUTS", "entry_type": "battle", "battle_config": {}, "replay_config": {}, "log": "Repaired Loadout #1 after clearing rogue processes hiding in your prompt cache."},
			{"short": "Grid/Hazard", "title": "Grid Bonuses & Hazards", "desc": "Learn Bonus & Hazard panels in the Tensor Grid arena.", "objective": "Clear the Subchapter 1.4 Grid Tile Trial", "cta_label": "◆ START CH 1.4: GRID TILES", "entry_type": "battle", "battle_config": {}, "replay_config": {}, "log": "Mastered bonus and hazard grid panels during the Tensor Grid field trial."},
			{"short": "Stats/Elem", "title": "Stats & Elements Trial", "desc": "Test your upgrades against Rootkit & Keylogger.", "objective": "Clear the Subchapter 1.5 Elemental Trial", "cta_label": "◆ START CH 1.5: ELEMENTS TRIAL", "entry_type": "battle", "battle_config": {}, "replay_config": {}, "log": "Tested stat upgrades and element matchups against Rootkit and Keylogger."},
			{"short": "Gatekeeper", "title": "PULSE App Gatekeeper", "desc": "Defeat the Gatekeeper virus blocking your PULSE app.", "objective": "Defeat the Gatekeeper virus", "cta_label": "◆ START CH 1.6: GATEKEEPER", "entry_type": "battle", "battle_config": {}, "replay_config": {}, "log": "Defeated the Gatekeeper virus and restored your PULSE link to Net 2.0."}
		]
	},
	2: {
		"title": "BEYOND THE FIREWALL",
		"desc": "Investigate the Rogue AI surge at the Quarantine Firewall, No Man's Land, and the Undernet.",
		"objective": "Trace the Rogue AI bridge and meet Noir in the Undernet",
		"subchapters": [
			{
				"short": "Net Tour", "title": "Net 2.0 Plaza Tour",
				"desc": "Join IRIS inside Net 2.0 Home Base for a guided plaza tour.",
				"objective": "Complete IRIS's Net 2.0 Home Base tour",
				"cta_label": "◎ JACK INTO NET 2.0 (TOUR WITH IRIS)",
				"entry_type": "net_zone", "net_node_id": "net_2_0_home",
				"log": "Toured Net 2.0 Home Base with IRIS and received directions to meet Sentinel at the Quarantine Firewall."
			},
			{
				"short": "DMZ", "title": "No Man's Land (DMZ)",
				"desc": "Meet Sentinel at the Quarantine Firewall and clear 3 virus packs in No Man's Land.",
				"objective": "Speak to Sentinel & clear 3 virus packs in No Man's Land (DMZ)",
				"cta_label": "◎ GO TO QUARANTINE FIREWALL",
				"entry_type": "net_zone", "net_node_id": "quarantine_firewall",
				"log": "Cleared 3 Rogue AI packs in No Man's Land alongside perimeter guards—and witnessed a robed black silhouette breach the battle grid."
			},
			{
				"short": "Mod Forge", "title": "Report to IRIS & Mod Forge",
				"desc": "Report the sandbox breach to IRIS, then equip & upgrade a MOD at Hex's Mod Forge.",
				"objective": "Report to IRIS, equip & upgrade 1 MOD, claim Undernet Pass",
				"cta_label": "◎ RETURN TO HOME BASE (IRIS)",
				"entry_type": "net_zone", "net_node_id": "net_2_0_home",
				"log": "Reported the sandbox intrusion to IRIS, unlocked Hex's Mod Forge, and received the Undernet Pass to seek out Noir."
			},
			{
				"short": "Undernet", "title": "Into the Undernet",
				"requires": {"pass": "undernet_pass"},
				"desc": "Use the Undernet Pass to enter the Undernet Alley and meet Noir.",
				"objective": "Enter the Undernet Alley & brief Noir",
				"cta_label": "◎ ENTER UNDERNET ALLEY",
				"entry_type": "net_zone", "net_node_id": "net_undernet_alley",
				"log": "Met Noir in the Undernet Alley and learned the sandbox intruder may be behind the Firewall surge."
			},
			{
				"short": "Meetup", "title": "The Meetup",
				"desc": "Gather IRIS and Sentinel for Noir's briefing while assisting both with the surge.",
				"objective": "Assist Sentinel (2 DMZ anomalies) & IRIS (town memory logs)",
				"cta_label": "◎ ASSIST SENTINEL & IRIS",
				"entry_type": "net_zone", "net_node_id": "net_2_0_home",
				"log": "Helped Sentinel hold No Man's Land and gathered town memory logs for IRIS to triangulate the real-world bridge."
			},
			{
				"short": "Breach", "title": "Firewall Breach",
				"requires": {"clearance": 1},
				"desc": "Purge the corrupted sentry viruses jamming the Archive 01 conduit.",
				"objective": "Clear the Firewall Breach battle",
				"cta_label": "◆ START CH 2.6: FIREWALL BREACH",
				"entry_type": "battle",
				"battle_config": {
					"id": "ch2_3_firewall_breach", "area": "task", "arena_theme": "firewall", "name": "CH 2.6 // FIREWALL BREACH",
					"enemies": [["klaxon", 4, 0], ["rootkit", 4, 1], ["blotch", 5, 2]],
					"traps": {"1,1": "overclock", "2,0": "spike", "2,2": "lava"},
					"reward": "Breaker", "tokens": 75, "exp": 260
				},
				"replay_config": {},
				"log": "Cleared the Firewall Breach pack and unsealed the transit link into Old Net Archive 01."
			},
			{
				"short": "Lobby", "title": "Archive Lobby",
				"desc": "Jack into Old Net Archive 01 and speak with the surviving Archivist program.",
				"objective": "Meet ARCHIVIST in Old Net Archive 01 (1F)",
				"cta_label": "◎ ENTER OLD NET ARCHIVE 01",
				"entry_type": "net_zone", "net_node_id": "old_net_archive",
				"log": "Entered Old Net Archive 01 and met the friendly Archivist keeping the quiet stacks tidy."
			},
			{
				"short": "Relay A", "title": "B1 Stacks: Relay A",
				"desc": "Descend into B1 Data Stacks and restore Power Relay A.",
				"objective": "Restore Power Relay A in Archive B1",
				"cta_label": "◎ EXPLORE ARCHIVE B1",
				"entry_type": "net_zone", "net_node_id": "old_net_archive",
				"log": "Restored Power Relay A in Archive B1."
			},
			{
				"short": "Deep Index", "title": "B2 Deep Index: Relay B & Guards",
				"requires": {"clearance": 2},
				"desc": "Restore Power Relay B in Archive B2 and breach the Deep Index security pack.",
				"objective": "Restore Relay B & clear Deep Index Guards",
				"cta_label": "◎ EXPLORE ARCHIVE B2",
				"entry_type": "net_zone", "net_node_id": "old_net_archive",
				"replay_config": {
					"id": "ch2_5_deep_index_guard", "area": "task", "arena_theme": "archive", "name": "CH 2.9 // DEEP INDEX GUARDS",
					"enemies": [["husk", 4, 0], ["keylogger", 5, 1], ["klaxon", 4, 2]],
					"traps": {"0,1": "heal", "1,0": "ice", "1,2": "ice", "2,1": "spike"},
					"reward": "", "tokens": 0, "exp": 0, "is_replay": true
				},
				"log": "Restored Power Relay B and defeated the Deep Index Guard pack."
			},
			{
				"short": "Warden", "title": "Archive Warden",
				"requires": {"level": 10},
				"desc": "Confront the corrupted Archive Warden in the Deep Index Core.",
				"objective": "Defeat the Archive Warden (Lv 10 Recommended)",
				"cta_label": "◆ START CH 2.10: ARCHIVE WARDEN",
				"entry_type": "battle",
				"battle_config": {
					"id": "ch2_6_archive_warden", "area": "task", "arena_theme": "archive", "name": "CH 2.10 // ARCHIVE WARDEN",
					"enemies": [["nightjar", 4, 1]],
					"traps": {"0,0": "heal", "1,1": "overclock", "2,0": "spike", "2,2": "spike"},
					"hp_mult": 1.32, "dmg_mult": 1.15,
					"boss": true, "wave": 2, "wave_key": "2",
					"scrap": "s05", "next_chapter": 3, "reward": "Lantern",
					"tokens": 180, "exp": 420, "post_victory_cameo": "cloaked_lacuna"
				},
				"replay_config": {},
				"log": "Defeated the Archive Warden (Nightjar) at full strength and glimpsed a mysterious cloaked silhouette."
			}
		]
	},
	3: {
		"title": "CHAPTER 3",
		"desc": "Chapter 3 is currently in development.",
		"objective": "Coming soon",
		"subchapters": [
			{"short": "Part 1", "title": "Subchapter 3.1"},
			{"short": "Part 2", "title": "Subchapter 3.2"},
			{"short": "Part 3", "title": "Subchapter 3.3"},
			{"short": "Part 4", "title": "Subchapter 3.4"},
			{"short": "Part 5", "title": "Subchapter 3.5"},
			{"short": "Boss", "title": "Chapter 3 Finale"}
		]
	},
	4: {
		"title": "CHAPTER 4",
		"desc": "Chapter 4 is currently in development.",
		"objective": "Coming soon",
		"subchapters": [
			{"short": "Part 1", "title": "Subchapter 4.1"},
			{"short": "Part 2", "title": "Subchapter 4.2"},
			{"short": "Part 3", "title": "Subchapter 4.3"},
			{"short": "Part 4", "title": "Subchapter 4.4"},
			{"short": "Part 5", "title": "Subchapter 4.5"},
			{"short": "Boss", "title": "Chapter 4 Finale"}
		]
	},
	5: {
		"title": "CHAPTER 5",
		"desc": "Chapter 5 is currently in development.",
		"objective": "Coming soon",
		"subchapters": [
			{"short": "Part 1", "title": "Subchapter 5.1"},
			{"short": "Part 2", "title": "Subchapter 5.2"},
			{"short": "Part 3", "title": "Subchapter 5.3"},
			{"short": "Part 4", "title": "Subchapter 5.4"},
			{"short": "Part 5", "title": "Subchapter 5.5"},
			{"short": "Boss", "title": "Chapter 5 Finale"}
		]
	},
	6: {
		"title": "CHAPTER 6",
		"desc": "Chapter 6 is currently in development.",
		"objective": "Coming soon",
		"subchapters": [
			{"short": "Part 1", "title": "Subchapter 6.1"},
			{"short": "Part 2", "title": "Subchapter 6.2"},
			{"short": "Part 3", "title": "Subchapter 6.3"},
			{"short": "Part 4", "title": "Subchapter 6.4"},
			{"short": "Part 5", "title": "Subchapter 6.5"},
			{"short": "Boss", "title": "Chapter 6 Finale"}
		]
	}
}

func get_chapter_def(ch: int) -> Dictionary:
	return CHAPTER_DEFS.get(ch, CHAPTER_DEFS[1])

func get_chapter_title(ch: int) -> String:
	return str(get_chapter_def(ch).get("title", "CHAPTER %d" % ch))

func get_subchapter_short_name(ch: int, sub: int) -> String:
	var subs: Array = get_chapter_def(ch).get("subchapters", [])
	if sub >= 1 and sub <= subs.size():
		return str(subs[sub - 1].get("short", "Part %d" % sub))
	return "Part %d" % sub

func get_subchapter_def(ch: int, sub: int) -> Dictionary:
	var subs: Array = get_chapter_def(ch).get("subchapters", [])
	if sub >= 1 and sub <= subs.size() and subs[sub - 1] is Dictionary:
		return (subs[sub - 1] as Dictionary).duplicate(true)
	return {}

func get_subchapter_count(ch: int) -> int:
	var subs: Array = get_chapter_def(ch).get("subchapters", [])
	return maxi(1, subs.size())

func is_subchapter_released(ch: int, sub: int) -> bool:
	if not is_chapter_released(ch):
		return false
	if ch == 2 and sub > MAX_RELEASED_CH2_SUB:
		return false
	return true

func get_subchapter_lock_reason(ch: int, sub: int) -> String:
	if not is_subchapter_released(ch, sub):
		return "⊘ Chapter 2 Part 2 — In Development"
	var sub_def := get_subchapter_def(ch, sub)
	var req: Dictionary = sub_def.get("requires", {})
	if req.has("pass"):
		var pass_id: String = str(req["pass"])
		if not ModService.has_pass(pass_id):
			return "⊘ Needs Undernet Pass (Hex's Mod Forge)"
	if req.has("clearance"):
		var req_cl := int(req["clearance"])
		if QuestManager.get_clearance_level() < req_cl:
			var idx := clampi(req_cl, 0, QuestManager.CLEARANCE_THRESHOLDS.size() - 1)
			return "⊘ Needs Firewall Clearance Lv %d (%d/%d CP)" % [req_cl, QuestManager.get_clearance_cp(), QuestManager.CLEARANCE_THRESHOLDS[idx]]
	if req.has("level"):
		var req_lv := int(req["level"])
		if Global.level < req_lv:
			return "⊘ Needs Agent Level %d (Lv %d / %d)" % [req_lv, Global.level, req_lv]
	return ""

func get_active_subchapter(ch: int) -> int:
	var prog := get_subchapter_progress(ch)
	return clampi(int(prog.get("cleared", 0)) + 1, 1, get_subchapter_count(ch))

func mark_subchapter_cleared(ch: int, sub: int) -> void:
	var sub_map: Dictionary = Global.p2.get("chapter_sub_cleared", {}).duplicate() if Global.p2.get("chapter_sub_cleared") is Dictionary else {}
	var key := str(ch)
	var prev := int(sub_map.get(key, 0))
	var max_sub := get_subchapter_count(ch)
	var next_val := clampi(sub, 1, max_sub)
	if next_val > prev:
		sub_map[key] = next_val
		Global.p2["chapter_sub_cleared"] = sub_map
		if ch == 2 and next_val in [1, 2, 3, 4, 5, 7]:
			set_subchapter_rank(ch, next_val, "S")
		SaveManager.save_game()
		subchapter_cleared.emit(ch, next_val)

func is_net_tour_done() -> bool:
	return bool(Global.p2.get("net_iris_tour_done", false))

func is_ch1_complete() -> bool:
	return get_chapter() >= 2 or get_ch1_stage() == "done"

func get_subchapter_progress(ch: int) -> Dictionary:
	if not is_chapter_released(ch):
		return {"unlocked": 0, "cleared": 0}
	var max_sub := get_subchapter_count(ch)
	var unlocked_ch := get_chapter()
	if ch < unlocked_ch:
		return {"unlocked": max_sub, "cleared": max_sub}
	if ch > unlocked_ch:
		return {"unlocked": 0, "cleared": 0}
	if ch == 1:
		match get_ch1_stage():
			"1.1_boot": return {"unlocked": 1, "cleared": 0}
			"1.2_scan", "1.2_worm": return {"unlocked": 2, "cleared": 1}
			"1.3_loadout": return {"unlocked": 3, "cleared": 2}
			"1.4_levelup": return {"unlocked": 3, "cleared": 3}
			"1.3_breach", "1.5_trial":
				if not bool(Global.p2.get("ch1_4_cleared", false)):
					return {"unlocked": 4, "cleared": 3}
				if not bool(Global.p2.get("ch1_5_cleared", false)):
					return {"unlocked": 5, "cleared": 4}
				return {"unlocked": 6, "cleared": 5}
			_: return {"unlocked": 6, "cleared": 6}
	var sub_map = Global.p2.get("chapter_sub_cleared", {})
	var cleared := 0
	if sub_map is Dictionary and sub_map.has(str(ch)):
		cleared = clampi(int(sub_map[str(ch)]), 0, max_sub)
	elif Global.wave_records.has(str(ch - 1)):
		cleared = max_sub
	if ch == 2 and is_net_tour_done():
		cleared = maxi(cleared, 1)
	var unlocked_cap: int = MAX_RELEASED_CH2_SUB if ch == 2 else max_sub
	return {"unlocked": mini(unlocked_cap, cleared + 1), "cleared": cleared}

func get_level_cap(ch: int = -1) -> int:
	var target_ch := get_chapter() if ch < 0 else ch
	return int(CHAPTER_LEVEL_CAPS.get(clampi(target_ch, 1, 6), 5))

func is_chapter_released(ch: int) -> bool:
	return ch >= 1 and ch <= MAX_RELEASED_CHAPTER

func get_ch1_stage() -> String:
	return Global.get_ch1_stage()

func set_ch1_stage(stage: String) -> void:
	Global.set_ch1_stage(stage)
	stage_changed.emit(stage)

func is_net_shop_online() -> bool:
	return Global.is_net_shop_online()

func is_gatekeeper_ready() -> bool:
	return Global.level >= STORY_GATE_LEVEL

func get_chapter() -> int:
	return int(Global.p2.get("story_chapter", 1))

func set_chapter(ch: int) -> void:
	Global.p2["story_chapter"] = ch
	SaveManager.save_game()
	chapter_changed.emit(ch)

func has_seen(flag: String) -> bool:
	return bool(Global.p2.get(flag, false))

func mark_seen(flag: String) -> void:
	Global.p2[flag] = true
	SaveManager.save_game()

func play_beat(dialogue_id: String, on_finished: Callable = Callable()) -> bool:
	return DialogueManager.play(dialogue_id, on_finished)

const RANK_ORDER := {"": 0, "2": 1, "5": 2, "7": 3, "9": 4, "C": 1, "B": 2, "A": 3, "S": 5}

func get_subchapter_rank(chapter: int, sub: int) -> String:
	var ranks = Global.p2.get("subchapter_ranks", {})
	if ranks is Dictionary:
		return str(ranks.get("%d.%d" % [chapter, sub], ""))
	return ""

func set_subchapter_rank(chapter: int, sub: int, rank: String) -> void:
	var r := rank.to_upper()
	if not RANK_ORDER.has(r):
		return
	var ranks: Dictionary = Global.p2.get("subchapter_ranks", {}).duplicate() if Global.p2.get("subchapter_ranks") is Dictionary else {}
	var key := "%d.%d" % [chapter, sub]
	if RANK_ORDER.get(r, 0) > RANK_ORDER.get(str(ranks.get(key, "")), 0):
		ranks[key] = r
		Global.p2["subchapter_ranks"] = ranks
		SaveManager.save_game()

func get_chapter_s_rank_count(chapter: int) -> int:
	var count := 0
	var max_sub := get_subchapter_count(chapter)
	for s in range(1, max_sub + 1):
		if get_subchapter_rank(chapter, s) == "S":
			count += 1
	return count

func is_chapter_all_s_rank(chapter: int) -> bool:
	return get_chapter_s_rank_count(chapter) >= get_subchapter_count(chapter)
