extends RefCounted
class_name NetExplorationService

## Stateless service owning Hidden Signal Caches, Daily Home Base Stray Glitch events,
## District Arrival Banner metadata, Tracked Quest Wayfinder resolution, and Node Map telemetry.

const HIDDEN_CACHE_SCRIPT: Script = preload("res://scripts/net/net_hidden_cache.gd")

const HIDDEN_CACHES: Dictionary = {
	"hc_home_park_canal": {
		"zone": "net_2_0_home", "pos": Vector3(6.2, 0.0, 8.8),
		"tokens": 35, "exp": 45, "prompt": "", "label": "East Canal Signal"
	},
	"hc_home_market_alley": {
		"zone": "net_2_0_home", "pos": Vector3(-9.6, 0.50, 7.8),
		"tokens": 30, "exp": 35, "prompt": "Spread", "label": "South Market Cache"
	},
	"hc_home_2f_rail": {
		"zone": "net_2_0_home", "pos": Vector3(18.8, 1.60, 5.0),
		"tokens": 40, "exp": 50, "prompt": "", "label": "2F Terrace Overlook"
	},
	"hc_home_north_east": {
		"zone": "net_2_0_home", "pos": Vector3(9.8, 0.0, -8.4),
		"tokens": 35, "exp": 40, "prompt": "Barrier", "label": "Guild Hall Wing"
	},
	"hc_b1_sump_south": {
		"zone": "net_b1_undercroft", "pos": Vector3(-9.6, -0.50, 6.4),
		"tokens": 45, "exp": 55, "prompt": "Breaker", "label": "B1 Sump Drain"
	},
	"hc_b1_vault_north": {
		"zone": "net_b1_undercroft", "pos": Vector3(9.8, 0.50, -7.8),
		"tokens": 50, "exp": 60, "prompt": "", "label": "B1 Vault Corner"
	},
	"hc_fw_west_alcove": {
		"zone": "quarantine_firewall", "pos": Vector3(-6.2, -0.35, -4.6),
		"tokens": 50, "exp": 65, "prompt": "Priority", "label": "Firewall Trench Cache"
	},
	"hc_archive_lobby_ne": {
		"zone": "old_net_archive", "pos": Vector3(5.8, 0.0, -5.4),
		"tokens": 55, "exp": 70, "prompt": "Recall", "label": "Archive Reception Cache"
	},
	"hc_dmz_west_crater": {
		"zone": "net_dmz", "pos": Vector3(-6.8, -0.40, -4.4),
		"tokens": 55, "exp": 70, "prompt": "Lantern", "label": "DMZ West Crater Cache"
	},
	"hc_dmz_east_ridge": {
		"zone": "net_dmz", "pos": Vector3(7.0, 0.50, -4.6),
		"tokens": 60, "exp": 80, "prompt": "Breaker", "label": "DMZ East Ridge Cache"
	},
	"hc_undernet_west_sump": {
		"zone": "net_undernet_alley", "pos": Vector3(-6.4, -0.35, -2.4),
		"tokens": 60, "exp": 80, "prompt": "Recall", "label": "Undernet Sump Cache"
	},
	"hc_undernet_east_catwalk": {
		"zone": "net_undernet_alley", "pos": Vector3(6.4, 0.45, -3.4),
		"tokens": 65, "exp": 85, "prompt": "Streak", "label": "Undernet Catwalk Cache"
	},
}

const GOLD_MD_KEYS: Array[String] = [
	"gold_md_2f_rooftop", "gold_md_b1_north", "gold_md_b1_vault",
	"gold_md_quarantine_cache", "gold_md_dmz_ridge", "gold_md_undernet_sump",
	"gold_md_archive_b1", "gold_md_archive_b2"
]

static func _get_found_caches() -> Array:
	var raw: Variant = Global.p2.get("net_hidden_caches_found", [])
	return (raw as Array).duplicate() if raw is Array else []

static func is_cache_found(cache_id: String) -> bool:
	return _get_found_caches().has(cache_id)

static func get_found_cache_count() -> int:
	return _get_found_caches().size()

static func get_total_cache_count() -> int:
	return HIDDEN_CACHES.size()

static func spawn_zone_hidden_caches(zone: NetZoneBase, node_id: String) -> void:
	if zone == null:
		return
	for cid in HIDDEN_CACHES.keys():
		var spec: Dictionary = HIDDEN_CACHES[cid] as Dictionary
		if str(spec.get("zone", "")) != node_id:
			continue
		if is_cache_found(cid):
			continue
		var hc: Node3D = HIDDEN_CACHE_SCRIPT.new() as Node3D
		zone.add_child(hc)
		hc.call("setup", cid, zone, spec["pos"] as Vector3, NetPalette.TEAL_LIGHT)

static func collect_hidden_cache(zone: NetZoneBase, cache_id: String) -> void:
	if not HIDDEN_CACHES.has(cache_id) or is_cache_found(cache_id):
		return
	var spec: Dictionary = HIDDEN_CACHES[cache_id] as Dictionary
	var found: Array = _get_found_caches()
	found.append(cache_id)
	Global.p2["net_hidden_caches_found"] = found

	var tk: int = int(spec.get("tokens", 30))
	var xp: int = int(spec.get("exp", 40))
	var pid: String = str(spec.get("prompt", ""))
	InventoryManager.add_tokens(tk, "hidden_signal_cache")
	Global.add_exp(xp)
	var popup: String = "+%d Tk, +%d EXP" % [tk, xp]
	if pid != "" and PromptData.PROMPTS.has(pid):
		InventoryManager.add_prompt(pid, 1)
		popup = "+1 %s, +%d Tk!" % [pid.to_upper(), tk]

	SoundManager.play_victory()
	var hc_node: Node = zone.get_node_or_null("HiddenCache_" + cache_id) if zone else null
	var burst_pos: Vector3 = spec["pos"] as Vector3
	if zone and zone.has_method("spawn_collect_burst"):
		zone.spawn_collect_burst(burst_pos, NetPalette.GOLD_LIGHT, popup)
	if hc_node and hc_node.has_method("mark_collected"):
		hc_node.call("mark_collected")

	if found.size() >= HIDDEN_CACHES.size():
		InventoryManager.add_tokens(100, "all_hidden_caches")
		UIManager.show_toast("★ ALL %d SIGNAL CACHES FOUND! +100 Bonus Tk!" % HIDDEN_CACHES.size())
	else:
		UIManager.show_toast("✦ %s (%d/%d): %s" % [str(spec.get("label", "Signal Cache")), found.size(), HIDDEN_CACHES.size(), popup])
	SaveManager.save_game()

static func is_daily_glitch_available() -> bool:
	var endgame: bool = StoryManager.get_chapter() >= 3 or int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= StoryManager.get_subchapter_count(2)
	return endgame and Global.is_net_shop_online() and StoryManager.is_net_tour_done() and str(Global.p2.get("net_daily_glitch_day", "")) != Global.today_key()

static func get_daily_glitch_spec() -> Dictionary:
	var idx: int = absi(Global.today_key().hash()) % 4
	var area_name: String = "East Pocket Park"
	var wps: Array = [Vector3(5.8, 0.0, 6.0), Vector3(9.0, 0.0, 8.2)]
	var enemies: Array = [["klaxon", 4, 0], ["adware", 5, 2]]
	match idx:
		1:
			area_name = "North Plaza"
			wps = [Vector3(3.0, 0.0, -5.6), Vector3(5.6, 0.0, -1.6)]
			enemies = [["blotch", 4, 1], ["drone", 5, 0]]
		2:
			area_name = "South Arrival"
			wps = [Vector3(-2.4, 0.0, 6.4), Vector3(2.4, 0.0, 8.2)]
			enemies = [["spike", 4, 0], ["snoozle", 5, 2]]
		3:
			area_name = "2F Cafe Terrace"
			wps = [Vector3(15.2, 1.60, -0.6), Vector3(18.2, 1.60, 2.6)]
			enemies = [["keylogger", 4, 0], ["backlog", 5, 1]]
	return {
		"area_name": area_name,
		"waypoints": wps,
		"battle_config": {
			"id": "home_daily_glitch",
			"area": "task",
			"name": "HOME BASE // STRAY GLITCH",
			"enemies": enemies,
			"traps": {"1,1": "overclock"},
			"reward": "Spread",
			"tokens": 60,
			"exp": 150,
		},
	}

static func mark_daily_glitch_cleared() -> void:
	Global.p2["net_daily_glitch_day"] = Global.today_key()
	PetManager.add_synapse(10.0)
	SaveManager.save_game()

static func get_district_banner_info(node_id: String, floor_label: String) -> Dictionary:
	match node_id:
		"net_2_0_home":
			match floor_label:
				"MKT":
					return {"title": "WEST MARKET STREET", "sub": "PROMPT MART • MOD FORGE • BOUTIQUE", "color": NetPalette.GOLD_MID}
				"PLAZA":
					return {"title": "CRYSTAL AMPHITHEATER", "sub": "NET 2.0 SYNC SHRINE", "color": NetPalette.TEAL_LIGHT}
				"GATE":
					return {"title": "NORTH GATE DAIS", "sub": "QUARANTINE FIREWALL LINK", "color": NetPalette.GOLD_LIGHT}
				"PARK":
					return {"title": "EAST POCKET PARK", "sub": "DATA CANAL • CEDAR BRIDGE", "color": NetPalette.GREEN_LIGHT}
				"2F":
					return {"title": "2F // BYTE & BREW TERRACE", "sub": "PRE-BATTLE BREWS • BOUNTY BOARD", "color": NetPalette.CORAL_LIGHT}
				_:
					return {"title": "NET 2.0 // CENTRAL PLAZA", "sub": "GUILD TASK HALL • PIXELPOP ARCADE", "color": NetPalette.TEAL_MID}
		"net_b1_undercroft":
			match floor_label:
				"B1-W":
					return {"title": "WEST COOLING SUMP", "sub": "GATE BYPASS SWITCH", "color": NetPalette.TEAL_LIGHT}
				"B1-E":
					return {"title": "EAST SECURITY VAULT", "sub": "ALPHA SENTINEL • SHORTCUT", "color": NetPalette.CRIMSON}
				_:
					return {"title": "B1 // SERVICE SPINE", "sub": "COOLANT TRENCHES", "color": NetPalette.GOLD_MID}
		"net_dmz":
			match floor_label:
				"DMZ-W":
					return {"title": "WEST RELAY CRATER", "sub": "TIMED LASER • OVERRIDE SWITCH", "color": NetPalette.TEAL_LIGHT}
				"DMZ-E":
					return {"title": "EAST SUPPLY RIDGE", "sub": "SEALED CACHE • PATROL ROUTE", "color": NetPalette.GOLD_MID}
				"CONDUIT":
					return {"title": "OLD NET CONDUIT", "sub": "BREACH THRESHOLD • ARCHIVE LINK", "color": NetPalette.CRIMSON}
				_:
					return {"title": "NO MAN'S LAND // DMZ", "sub": "CONTESTED BUFFER • ROGUE AI BREACH", "color": NetPalette.CRIMSON}
		"net_undernet_alley":
			match floor_label:
				"UN-W":
					return {"title": "WEST DRAINAGE SUMP", "sub": "LASER HAZARD • GOLD DATA", "color": Color(0.75, 0.45, 0.96)}
				"UN-E":
					return {"title": "EAST BLACK-MARKET CATWALK", "sub": "BROKER PACKS • CACHE", "color": Color(0.95, 0.72, 0.35)}
				"NOIR":
					return {"title": "NOIR'S SAFEHOUSE TERRACE", "sub": "BACK-ALLEY INTEL", "color": NetPalette.GOLD_LIGHT}
				_:
					return {"title": "NET 2.0 // UNDERNET ALLEY", "sub": "SHADOW BROKERS • NOIR'S SAFEHOUSE", "color": Color(0.75, 0.52, 0.98)}
		"quarantine_firewall":
			if floor_label == "GATE":
				return {"title": "FIREWALL BASTION", "sub": "ARCHIVE 01 THRESHOLD", "color": Color(1.0, 0.52, 0.25)}
			return {"title": "QUARANTINE OUTPOST", "sub": "SECURITY TRENCHES", "color": Color(1.0, 0.56, 0.34)}
		"old_net_archive":
			match floor_label:
				"B1":
					return {"title": "ARCHIVE B1 // DATA STACKS", "sub": "POWER RELAY A", "color": Color(0.75, 0.55, 1.0)}
				"B2":
					return {"title": "ARCHIVE B2 // DEEP INDEX", "sub": "POWER RELAY B • CORE", "color": Color(0.95, 0.42, 0.65)}
				_:
					return {"title": "ARCHIVE 01 // RECEPTION", "sub": "2037 PUBLIC QUEUE", "color": Color(0.78, 0.52, 1.0)}
	return {}

static func resolve_wayfinder_target(zone: Node, node_id: String) -> Node3D:
	if zone == null or not is_instance_valid(zone):
		return null
	var qid: String = QuestManager.get_tracked_quest_id()
	var mode: String = str(Global.p2.get("net_track_mode", "main"))
	if mode == "side" and qid != "":
		var side_tgt: Node3D = _resolve_tracked_side_quest_target(zone, node_id, qid)
		if side_tgt != null:
			return side_tgt
		return NetStoryWayfinder.resolve_main_wayfinder_target(zone, node_id)
	var main_tgt: Node3D = NetStoryWayfinder.resolve_main_wayfinder_target(zone, node_id)
	if main_tgt != null:
		return main_tgt
	if qid != "":
		return _resolve_tracked_side_quest_target(zone, node_id, qid)
	return null

static func _resolve_tracked_side_quest_target(zone: Node, node_id: String, qid: String) -> Node3D:
	var qstate: String = QuestManager.get_state(qid)
	var qdef: Dictionary = QuestDB.get_quest(qid)
	if qdef.is_empty():
		return null

	if qstate == "ready" or qstate == "available":
		var giver: String = str(qdef.get("giver", ""))
		var gnode: Node3D = _find_interactable_by_id(zone, "npc:" + giver)
		if gnode != null:
			return gnode
		var target_zone: String = "net_2_0_home"
		if giver == "sentinel":
			target_zone = "quarantine_firewall"
		elif giver == "archivist":
			target_zone = "old_net_archive"
		elif giver == "noir":
			target_zone = "net_undernet_alley"
		return _find_portal_toward(zone, node_id, target_zone)

	if qstate == "active":
		var objs: Array = qdef.get("objectives", []) as Array
		var prog: Array = QuestManager.get_progress(qid)
		for i in range(objs.size()):
			var obj: Dictionary = objs[i] as Dictionary
			var cap: int = maxi(1, int(obj.get("count", 1)))
			if int(prog[i]) >= cap:
				continue
			var ozone: String = str(obj.get("zone", ""))
			var otgt: String = str(obj.get("target", ""))
			if ozone != "" and ozone != node_id:
				return _find_portal_toward(zone, node_id, ozone)
			# Search current zone for matching objective node
			for ch in zone.get_children():
				if ch is NetInteractable:
					var inter := ch as NetInteractable
					if str(inter.get_meta("obj_target", "")) == otgt:
						return inter
					if inter.interact_id == "npc:" + otgt:
						return inter
					if otgt == "q_pop_arcade_battle" and inter.interact_id == "q_pop_arcade_node":
						return inter
					if otgt == "q_drone_down_battle" and inter.interact_id == "q_drone_down_node":
						return inter
			var nested_npc: Node3D = NetStoryWayfinder.find_target_node(zone, "npc:" + otgt)
			if nested_npc != null:
				return nested_npc
			break
	return null

static func _find_interactable_by_id(zone: Node, iid: String) -> Node3D:
	return NetStoryWayfinder.find_target_node(zone, iid)

static func _find_portal_toward(zone: Node, from_zone: String, to_zone: String) -> Node3D:
	return NetStoryWayfinder.find_portal_toward(zone, from_zone, to_zone)

static func get_map_telemetry_summary() -> String:
	var gold_found: int = 0
	for k in GOLD_MD_KEYS:
		if bool(Global.p2.get(k, false)):
			gold_found += 1
	var ready: Array[String] = []
	if not NetHubBuffService.is_crystal_claimed_today():
		ready.append("SHRINE")
	if not NetHubBuffService.is_daily_tea_claimed():
		ready.append("TEA")
	if str(Global.p2.get("pixelpop_free_day", "")) != Global.today_key():
		ready.append("FREE PULL")
	if is_daily_glitch_available():
		ready.append("GLITCH")
	var ready_str: String = ("READY: " + ", ".join(ready)) if not ready.is_empty() else "ALL DAILIES DONE"
	return "GOLD DATA %d/%d  •  CACHES %d/%d  •  %s" % [gold_found, GOLD_MD_KEYS.size(), get_found_cache_count(), get_total_cache_count(), ready_str]
