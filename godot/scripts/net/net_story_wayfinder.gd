extends RefCounted
class_name NetStoryWayfinder

## Stateless service computing live Chapter 2.1–2.5 signposting state:
## step-by-step objective banners, target zone & node IDs, NPC ★ markers,
## Mod Forge tutorial checklist, and multi-hop portal/target resolution.

static func get_active_step(current_node_id: String = "") -> Dictionary:
	if StoryManager.get_chapter() != 2:
		return {}
	var cleared: int = int(StoryManager.get_subchapter_progress(2).get("cleared", 0))
	if cleared >= StoryManager.MAX_RELEASED_CH2_SUB:
		return {
			"sub": cleared,
			"banner": "[MAIN] Ch 2 Act I Complete — Explore Side Quests & Bounties (2.6 Soon)",
			"short_obj": "Ch 2 Act I Complete — 2.6+ Coming Soon",
			"zone": "net_2_0_home",
			"map_node": "net_2_0_home",
			"target_ids": [],
			"npc_markers": []
		}
	var sub: int = cleared + 1
	var short_obj: String = ""
	var zone: String = "net_2_0_home"
	var map_node: String = "net_2_0_home"
	var target_ids: Array[String] = []
	var npc_markers: Array[String] = []

	match sub:
		1:
			if not StoryManager.is_net_tour_done():
				short_obj = "Follow IRIS on the Net 2.0 Plaza Tour"
			else:
				short_obj = "Enter Net 2.0 Home Base"
			zone = "net_2_0_home"
			map_node = "net_2_0_home"
			npc_markers = ["iris"]
		2:
			if not bool(Global.p2.get("ch2_2_sentinel_briefed", false)):
				short_obj = "Go north to Quarantine Firewall → Talk to Sentinel"
				zone = "quarantine_firewall"
				map_node = "quarantine_firewall"
				target_ids = ["npc:sentinel"]
				npc_markers = ["sentinel"]
			else:
				var dmz_arr: Variant = Global.p2.get("ch2_dmz_cleared", [])
				var dmz_cnt: int = mini(3, (dmz_arr as Array).size()) if dmz_arr is Array else 0
				short_obj = "Clear virus packs in No Man's Land (DMZ) (%d/3)" % dmz_cnt
				zone = "net_dmz"
				map_node = "net_dmz"
				target_ids = ["Virus_dmz_pack_1", "Virus_dmz_pack_2", "Virus_dmz_pack_3"]
		3:
			if not bool(Global.p2.get("ch2_3_iris_reported", false)):
				short_obj = "Report the DMZ intruder to IRIS in Home Base"
				zone = "net_2_0_home"
				map_node = "net_2_0_home"
				target_ids = ["npc:iris"]
				npc_markers = ["iris"]
			else:
				var prog: Dictionary = _get_mod_tutorial_progress()
				var has_eq: bool = bool(prog["equipped"])
				var has_upg: bool = bool(prog["upgraded"])
				var has_pass: bool = bool(prog["pass"])
				if has_eq and has_upg and has_pass:
					short_obj = "MODs ready! Return to IRIS in Home Base"
					zone = "net_2_0_home"
					map_node = "net_2_0_home"
					target_ids = ["npc:iris"]
					npc_markers = ["iris"]
				else:
					short_obj = "Hex's Mod Forge: [%s] Equip · [%s] Lv2 · [%s] Pass" % [
						"✓" if has_eq else "○",
						"✓" if has_upg else "○",
						"✓" if has_pass else "○"
					]
					zone = "net_2_0_home"
					map_node = "net_2_0_home"
					target_ids = ["mod_forge"]
					npc_markers = ["hex"]
		4:
			short_obj = "Enter Undernet Alley (SE Home Base) → Meet Noir"
			zone = "net_undernet_alley"
			map_node = "net_2_0_home"
			target_ids = ["npc:noir"]
			npc_markers = ["noir"]
		5:
			var sent_ready: bool = bool(Global.p2.get("ch2_5_sentinel_ready", false))
			var sent_active: bool = bool(Global.p2.get("ch2_5_sentinel_active", false))
			var dmz25_raw: Variant = Global.p2.get("ch2_5_dmz_cleared", [])
			var dmz25_cnt: int = mini(2, (dmz25_raw as Array).size()) if dmz25_raw is Array else 0
			var iris_ready: bool = bool(Global.p2.get("ch2_5_iris_ready", false))
			var iris_active: bool = bool(Global.p2.get("ch2_5_iris_active", false))
			var logs_raw: Variant = Global.p2.get("ch2_5_logs", [])
			var logs: Array = logs_raw as Array if logs_raw is Array else []

			var rem_ids: Array[String] = []
			var rem_labels: Array[String] = []
			for pair in [["kairo", "Kairo"], ["hex", "Hex"], ["mika", "Mika"]]:
				var lid: String = str(pair[0])
				if not logs.has(lid):
					rem_ids.append(lid)
					rem_labels.append(str(pair[1]))

			var iris_txt: String = ""
			if iris_ready:
				iris_txt = "IRIS ✓"
			elif iris_active and logs.size() >= 3:
				iris_txt = "Report IRIS"
			elif iris_active:
				iris_txt = "Logs %d/3 (%s)" % [logs.size(), "/".join(rem_labels)]
			else:
				iris_txt = "Talk IRIS"

			var sent_txt: String = ""
			if sent_ready:
				sent_txt = "Sentinel ✓"
			elif sent_active and dmz25_cnt >= 2:
				sent_txt = "Report Sentinel"
			elif sent_active:
				sent_txt = "DMZ %d/2" % dmz25_cnt
			else:
				sent_txt = "Talk Sentinel"

			short_obj = "%s  |  %s" % [iris_txt, sent_txt]

			if not iris_ready:
				if not iris_active or logs.size() >= 3:
					npc_markers.append("iris")
				else:
					for rid in rem_ids:
						npc_markers.append(rid)
			if not sent_ready and (not sent_active or dmz25_cnt >= 2):
				npc_markers.append("sentinel")

			var prefer_sentinel: bool = iris_ready or (current_node_id in ["quarantine_firewall", "net_dmz"] and not sent_ready)
			if prefer_sentinel:
				if not sent_active or dmz25_cnt >= 2:
					zone = "quarantine_firewall"
					map_node = "quarantine_firewall"
					target_ids = ["npc:sentinel"]
				else:
					zone = "net_dmz"
					map_node = "net_dmz"
					target_ids = ["Virus_dmz_25_pack_1", "Virus_dmz_25_pack_2"]
			else:
				zone = "net_2_0_home"
				map_node = "net_2_0_home"
				if not iris_active or logs.size() >= 3:
					target_ids = ["npc:iris"]
				else:
					for rid in rem_ids:
						target_ids.append("npc:" + rid)

	return {
		"sub": sub,
		"banner": "[MAIN 2.%d] %s" % [sub, short_obj],
		"short_obj": short_obj,
		"zone": zone,
		"map_node": map_node,
		"target_ids": target_ids,
		"npc_markers": npc_markers
	}

static func _get_mod_tutorial_progress() -> Dictionary:
	var has_eq: bool = not ModService.get_equipped_ids().is_empty()
	var has_upg: bool = false
	for mid in ModService.get_owned_combat_ids():
		if ModService.get_owned_level(mid) >= 2:
			has_upg = true
			break
	var has_pass: bool = ModService.has_pass("undernet_pass")
	return {"equipped": has_eq, "upgraded": has_upg, "pass": has_pass}

static func get_npc_story_marker(npc_id: String) -> String:
	var step: Dictionary = get_active_step()
	if step.is_empty():
		return ""
	var markers: Array = step.get("npc_markers", []) as Array
	return "★" if markers.has(npc_id) else ""

static func get_mod_tutorial_checklist_text() -> String:
	if StoryManager.get_chapter() != 2 or StoryManager.get_active_subchapter(2) != 3:
		return ""
	if not bool(Global.p2.get("ch2_3_iris_reported", false)):
		return ""
	var prog: Dictionary = _get_mod_tutorial_progress()
	var has_eq: bool = bool(prog["equipped"])
	var has_upg: bool = bool(prog["upgraded"])
	var has_pass: bool = bool(prog["pass"])
	if has_eq and has_upg and has_pass:
		return "★ 2.3 MOD GOAL COMPLETE — Return to IRIS!"
	return "2.3 GOAL: [%s] Equip MOD · [%s] Upgrade Lv2 · [%s] Claim Pass" % [
		"✓" if has_eq else "○",
		"✓" if has_upg else "○",
		"✓" if has_pass else "○"
	]

static func find_target_node(zone: Node, target_id: String) -> Node3D:
	if zone == null or not is_instance_valid(zone) or target_id == "":
		return null
	var direct: Node = zone.get_node_or_null(target_id)
	if direct is Node3D:
		return direct as Node3D
	var portal_alt: String = "portal:" + target_id
	for ch in zone.get_children():
		if ch is NetInteractable:
			var inter: NetInteractable = ch as NetInteractable
			if inter.interact_id == target_id or inter.interact_id == portal_alt:
				return inter
		elif str(ch.name).begins_with("Npc_"):
			for sub in ch.get_children():
				if sub is NetInteractable:
					var sub_inter: NetInteractable = sub as NetInteractable
					if sub_inter.interact_id == target_id or sub_inter.interact_id == portal_alt:
						return sub_inter
	if target_id.begins_with("npc:"):
		var npc_node: Node = zone.get_node_or_null("Npc_" + target_id.substr(4))
		if npc_node is Node3D:
			return npc_node as Node3D
	return null

static func find_portal_toward(zone: Node, from_zone: String, to_zone: String) -> Node3D:
	var portal_id: String = ""
	match from_zone:
		"net_2_0_home":
			if to_zone == "net_b1_undercroft":
				portal_id = "portal:to_b1_undercroft"
			elif to_zone == "net_undernet_alley":
				portal_id = "portal:home_to_undernet"
			elif to_zone in ["quarantine_firewall", "net_dmz", "old_net_archive"]:
				portal_id = "quarantine_gate"
		"net_b1_undercroft":
			portal_id = "portal:b1_to_home"
		"net_undernet_alley":
			portal_id = "portal:undernet_to_home"
		"quarantine_firewall":
			if to_zone in ["net_dmz", "old_net_archive"]:
				portal_id = "portal:fw_to_dmz"
			else:
				portal_id = "portal:fw_to_home"
		"net_dmz":
			if to_zone == "old_net_archive":
				portal_id = "dmz_oldnet_conduit"
			else:
				portal_id = "portal:dmz_to_fw"
		"old_net_archive":
			portal_id = "portal:archive_to_fw"
	if portal_id == "":
		return null
	return find_target_node(zone, portal_id)

static func resolve_main_wayfinder_target(zone: Node, node_id: String) -> Node3D:
	if zone == null or not is_instance_valid(zone):
		return null
	var step: Dictionary = get_active_step(node_id)
	if step.is_empty():
		return null
	var target_zone: String = str(step.get("zone", ""))
	if target_zone != "" and target_zone != node_id:
		return find_portal_toward(zone, node_id, target_zone)
	var target_ids: Array = step.get("target_ids", []) as Array
	if target_ids.is_empty():
		return null
	var player_pos: Vector3 = Vector3.ZERO
	var has_player: bool = false
	if zone.has_method("get_player_node"):
		var p_var: Variant = zone.call("get_player_node")
		if p_var is Node3D and is_instance_valid(p_var):
			player_pos = (p_var as Node3D).global_position
			has_player = true
	var best: Node3D = null
	var best_d: float = 1e9
	for tid in target_ids:
		var cand: Node3D = find_target_node(zone, str(tid))
		if cand == null or not is_instance_valid(cand):
			continue
		if not has_player:
			return cand
		var d: float = cand.global_position.distance_squared_to(player_pos)
		if d < best_d:
			best_d = d
			best = cand
	return best
