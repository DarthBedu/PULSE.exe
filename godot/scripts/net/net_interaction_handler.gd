extends RefCounted
class_name NetInteractionHandler

## Centralized Net 2.0 / Old Net interaction, Mystery Data, and Net -> Tensor Grid battle router.

static var _npc_talk_counts: Dictionary = {}

static func _format_quest_reward_hint(qdef: Dictionary) -> String:
	var rew: Dictionary = qdef.get("rewards", {}) as Dictionary
	var parts: Array[String] = []
	var tok: int = int(rew.get("tokens", 0))
	if tok > 0:
		parts.append("%d Tk" % tok)
	var prompts = rew.get("prompts", {})
	if prompts is Dictionary:
		for pid in (prompts as Dictionary).keys():
			parts.append("+%d %s" % [int(prompts[pid]), str(pid)])
	var cp: int = int(rew.get("cp", 0))
	if cp > 0:
		parts.append("+%d Clearance" % cp)
	var xp: int = int(rew.get("exp", 0))
	if xp > 0 and parts.size() < 3:
		parts.append("+%d EXP" % xp)
	return ("REWARD: " + " • ".join(parts)) if not parts.is_empty() else ""

static func get_today_claimed_md() -> Array:
	var today := Time.get_date_string_from_system()
	var md_state = Global.p2.get("net_mystery_data_claimed", {})
	if typeof(md_state) != TYPE_DICTIONARY or str(md_state.get("date", "")) != today:
		return []
	var ids = md_state.get("ids", [])
	return ids if typeof(ids) == TYPE_ARRAY else []

static func has_unclaimed_home_md() -> bool:
	var claimed := get_today_claimed_md()
	return not (claimed.has("md_west") and claimed.has("md_east"))

static func collect_mystery_data(zone: Node, md_id: String) -> void:
	var today := Time.get_date_string_from_system()
	var claimed := get_today_claimed_md()
	if not claimed.has(md_id):
		claimed.append(md_id)
	Global.p2["net_mystery_data_claimed"] = {"date": today, "ids": claimed}

	var md_pos := Vector3.ZERO
	var md_node := zone.get_node_or_null(md_id) as Node3D if zone else null
	if md_node:
		md_pos = md_node.position

	var popup_txt := ""
	if md_id == "md_west":
		InventoryManager.add_tokens(25, "net_mystery_data")
		UIManager.show_toast("Mystery Data: +25 Tokens!")
		popup_txt = "+25 TOKENS!"
	else:
		var pool := ["Cannon", "Spread", "Sword", "Heal", "Barrier"]
		var pid: String = pool[randi() % pool.size()]
		InventoryManager.add_prompt(pid, 1)
		InventoryManager.add_tokens(15, "net_mystery_data")
		UIManager.show_toast("Mystery Data: +1 %s & +15 Tokens!" % pid)
		popup_txt = "+1 %s & +15 Tk!" % pid

	SoundManager.play_tile_pickup()
	SaveManager.save_game()
	if zone and zone.has_method("spawn_collect_burst"):
		zone.spawn_collect_burst(md_pos, Color(0.28, 0.98, 0.62), popup_txt)
	if md_node:
		md_node.queue_free()

static func collect_gold_mystery_data(zone: Node, gold_id: String) -> void:
	if bool(Global.p2.get(gold_id, false)):
		return
	Global.p2[gold_id] = true
	var rewards := {
		"gold_md_2f_rooftop": ["Heal", 45],
		"gold_md_b1_north": ["Spread", 50],
		"gold_md_b1_vault": ["Barrier", 65],
		"gold_md_quarantine_cache": ["Breaker", 55],
		"gold_md_dmz_ridge": ["Breaker", 65],
		"gold_md_undernet_sump": ["Recall", 70],
		"gold_md_archive_b1": ["Lantern", 60],
		"gold_md_archive_b2": ["Heal", 75]
	}
	var spec: Array = rewards.get(gold_id, ["Cannon", 50])
	var pid: String = str(spec[0])
	var tk: int = int(spec[1])
	if not PromptData.PROMPTS.has(pid):
		pid = "Cannon"
	InventoryManager.add_prompt(pid, 1)
	InventoryManager.add_tokens(tk, "gold_mystery_data")
	Global.add_exp(80)
	SoundManager.play_victory()
	SaveManager.save_game()
	var gnode := zone.get_node_or_null(gold_id) as Node3D if zone else null
	var gpos := gnode.position if gnode else Vector3.ZERO
	if zone and zone.has_method("spawn_collect_burst"):
		zone.spawn_collect_burst(gpos, NetPalette.GOLD_LIGHT, "★ +%s, +%d Tk, +80 EXP!" % [pid.to_upper(), tk])
	UIManager.show_toast("★ Gold Mystery Data: +1 %s, +%d Tk & +80 EXP!" % [pid, tk])
	if gnode:
		gnode.queue_free()

static func award_discovery_exp(disc_id: String, amount: int, label: String) -> void:
	var seen: Array = Global.p2.get("net_discoveries", []).duplicate() if Global.p2.get("net_discoveries") is Array else []
	if seen.has(disc_id):
		return
	seen.append(disc_id)
	Global.p2["net_discoveries"] = seen
	Global.add_exp(amount)
	SaveManager.save_game()
	UIManager.show_toast("✦ Discovery: %s (+%d EXP)" % [label, amount])

static func is_qspot_collected(spot_key: String) -> bool:
	var arr = Global.p2.get("net_qspots_collected", [])
	return (arr is Array) and (arr as Array).has(spot_key)

static func mark_qspot_collected(spot_key: String) -> void:
	if spot_key == "":
		return
	var arr: Array = Global.p2.get("net_qspots_collected", []).duplicate() if Global.p2.get("net_qspots_collected") is Array else []
	if not arr.has(spot_key):
		arr.append(spot_key)
		Global.p2["net_qspots_collected"] = arr
		SaveManager.save_game()

static func trigger_net_battle(zone: NetZoneBase, _net_tab: Control, config: Dictionary, pre_dialogue_id: String = "") -> void:
	if zone == null:
		return
	if pre_dialogue_id != "":
		var started := DialogueManager.play(pre_dialogue_id, func():
			if is_instance_valid(zone):
				zone.request_battle(config)
		)
		if started:
			return
	zone.request_battle(config)

static func _check_ch2_5_completion() -> void:
	if bool(Global.p2.get("ch2_5_sentinel_ready", false)) and bool(Global.p2.get("ch2_5_iris_ready", false)) and StoryManager.get_active_subchapter(2) == 5:
		DialogueManager.play("ch2_5_meetup_complete", func():
			StoryManager.mark_subchapter_cleared(2, 5)
			UIManager.show_toast("★ Subchapter 2.5 Complete! Head to Quarantine Gate (2.6).")
		)

static func _find_interactable(zone: Node, interact_id: String) -> NetInteractable:
	if zone == null:
		return null
	var direct := zone.get_node_or_null(interact_id)
	if direct is NetInteractable:
		return direct as NetInteractable
	for ch in zone.get_children():
		if ch is NetInteractable and (ch as NetInteractable).interact_id == interact_id:
			return ch as NetInteractable
		if str(ch.name).begins_with("Npc_"):
			for sub in ch.get_children():
				if sub is NetInteractable and (sub as NetInteractable).interact_id == interact_id:
					return sub as NetInteractable
	return null

static func handle_common_interaction(zone: NetZoneBase, net_tab: Control, interact_id: String) -> bool:
	var net_open := Global.is_net_shop_online()
	var ch := StoryManager.get_chapter() if StoryManager else 1

	if interact_id.begins_with("npc:"):
		var npc_id := interact_id.substr(4)
		var npc_node: NetInteractable = _find_interactable(zone, interact_id)
		var npc_body: Node3D = (npc_node.get_parent() as Node3D) if (npc_node != null and npc_node.get_parent() is Node3D) else (zone.get_node_or_null("Npc_" + npc_id) as Node3D)
		if npc_body != null:
			if npc_body.has_method("play_talk_react"):
				npc_body.call("play_talk_react")
			var p_node: Node3D = zone.get_player_node()
			if p_node != null and p_node.has_method("face_toward_world_pos"):
				p_node.call("face_toward_world_pos", npc_body.global_position)
		if npc_id == "noir":
			if ch == 2 and StoryManager.get_active_subchapter(2) == 4:
				DialogueManager.play("ch2_4_noir_briefing", func():
					StoryManager.mark_subchapter_cleared(2, 4)
					UIManager.show_toast("★ Subchapter 2.4 Complete! Meet Sentinel & IRIS for Noir's briefing (2.5).")
				)
				return true
			var noir_talk_idx: int = int(_npc_talk_counts.get("noir", 0))
			_npc_talk_counts["noir"] = noir_talk_idx + 1
			var noir_ctx: Dictionary = {
				"net_open": net_open,
				"chapter": ch,
				"ch2_cleared": int(StoryManager.get_subchapter_progress(2).get("cleared", 0)),
				"active_sub": StoryManager.get_active_subchapter(2) if ch == 2 else 0,
				"mods_unlocked": ModService.is_mods_unlocked(),
				"talk_idx": noir_talk_idx,
				"flags": {}
			}
			DialogueManager.play_lines("npc_chat_noir", NetDialogueDB.get_npc_talk_sequence("noir", noir_ctx))
			return true
		if npc_id == "sentinel" and ch == 2 and StoryManager.get_active_subchapter(2) == 5:
			if bool(Global.p2.get("ch2_5_sentinel_ready", false)):
				DialogueManager.play_lines("ch2_5_sent_wait", [
					{"who": "SENTINEL", "face": "happy", "text": "My line's holding steady now—ready whenever {NOIR_ALIAS} gives the word. Check on IRIS back in Home Base if she's still wrapping her trace.", "system_note": "NEXT: Check in with IRIS in Home Base to finish her log trace."}
				])
			elif not bool(Global.p2.get("ch2_5_sentinel_active", false)):
				DialogueManager.play("ch2_5_sentinel_offer", func():
					Global.p2["ch2_5_sentinel_active"] = true
					SaveManager.save_game()
					UIManager.show_toast("✦ Sentinel's Task: Clear 2 Undernet anomalies in No Man's Land (DMZ).")
				)
			else:
				var c25: Array = Global.p2.get("ch2_5_dmz_cleared", []) if Global.p2.get("ch2_5_dmz_cleared") is Array else []
				if c25.size() >= 2:
					DialogueManager.play("ch2_5_sentinel_done", func():
						Global.p2["ch2_5_sentinel_ready"] = true
						SaveManager.save_game()
						_check_ch2_5_completion()
					)
				else:
					var left_packs: int = maxi(0, 2 - c25.size())
					var pack_suffix: String = "" if left_packs == 1 else "ies"
					var pack_noun: String = "anomaly" if left_packs == 1 else ("anomal" + pack_suffix)
					DialogueManager.play_lines("ch2_5_sent_prog", [
						{"who": "SENTINEL", "face": "alert", "text": "We've still got %d Undernet signal %s bleeding into No Man's Land. Clear them out and I can break away." % [left_packs, pack_noun], "system_note": "SENTINEL'S TASK: %d/2 DMZ anomalies cleared." % c25.size()}
					])
			return true
		if npc_id == "iris" and ch == 2 and StoryManager.get_active_subchapter(2) == 5:
			if bool(Global.p2.get("ch2_5_iris_ready", false)):
				DialogueManager.play_lines("ch2_5_iris_wait", [
					{"who": "IRIS", "face": "happy", "text": "My trace is locked and ready for {NOIR_ALIAS}! Go check on Sentinel up at the Quarantine Firewall if their guards are still pinned.", "system_note": "NEXT: Check in with Sentinel at the Quarantine Firewall."}
				])
			elif not bool(Global.p2.get("ch2_5_iris_active", false)):
				DialogueManager.play("ch2_5_iris_offer", func():
					Global.p2["ch2_5_iris_active"] = true
					SaveManager.save_game()
					UIManager.show_toast("✦ IRIS's Task: Collect 3 memory logs from Kairo, Hex & Mika.")
				)
			else:
				var logs: Array = Global.p2.get("ch2_5_logs", []) if Global.p2.get("ch2_5_logs") is Array else []
				if logs.size() >= 3:
					DialogueManager.play("ch2_5_iris_done", func():
						Global.p2["ch2_5_iris_ready"] = true
						SaveManager.save_game()
						_check_ch2_5_completion()
					)
				else:
					var missing_names: Array[String] = []
					for lk in ["kairo", "hex", "mika"]:
						if not logs.has(lk):
							missing_names.append(lk.capitalize())
					var missing_str: String = ", ".join(missing_names)
					if missing_names.size() == 2:
						missing_str = "%s and %s" % [missing_names[0], missing_names[1]]
					elif missing_names.size() == 3:
						missing_str = "%s, %s, and %s" % [missing_names[0], missing_names[1], missing_names[2]]
					DialogueManager.play_lines("ch2_5_iris_prog", [
						{"who": "IRIS", "face": "neutral", "text": "I still need the memory logs from %s before I can lock this trace." % missing_str, "system_note": "IRIS'S TASK: %d/3 memory logs collected." % logs.size()}
					])
			return true
		if npc_id in ["kairo", "hex", "mika"] and ch == 2 and StoryManager.get_active_subchapter(2) == 5 and bool(Global.p2.get("ch2_5_iris_active", false)):
			var logs: Array = (Global.p2.get("ch2_5_logs", []) as Array).duplicate() if Global.p2.get("ch2_5_logs") is Array else []
			if not logs.has(npc_id):
				logs.append(npc_id)
				Global.p2["ch2_5_logs"] = logs
				SaveManager.save_game()
				DialogueManager.play("ch2_5_log_" + npc_id, func():
					UIManager.show_toast("≡ Collected %s's Memory Log (%d/3)!" % [npc_id.capitalize(), logs.size()])
				)
				return true
		if npc_id == "sentinel" and StoryManager.get_chapter() == 2 and StoryManager.get_active_subchapter(2) == 2 and not bool(Global.p2.get("ch2_2_sentinel_briefed", false)):
			DialogueManager.play("ch2_2_sentinel_briefing", func():
				Global.p2["ch2_2_sentinel_briefed"] = true
				SaveManager.save_game()
				UIManager.show_toast("✦ No Man's Land (DMZ) Portal Open! Clear 3 virus packs.")
			)
			return true
		if npc_id == "iris" and StoryManager.get_chapter() == 2 and StoryManager.get_active_subchapter(2) == 3:
			if not bool(Global.p2.get("ch2_3_iris_reported", false)):
				DialogueManager.play("ch2_3_iris_ask_quarantine", func():
					if net_tab and net_tab.has_method("play_screen_fade"):
						net_tab.play_screen_fade(func(): pass, func():
							DialogueManager.play("ch2_3_iris_rattled", func():
								Global.p2["ch2_3_iris_reported"] = true
								Global.p2["ch2_3_mod_tutorial_active"] = true
								ModService.unlock_mods()
								if Global.tokens < 320:
									InventoryManager.add_tokens(320 - Global.tokens, "IRIS Mod Forge Grant")
								SaveManager.save_game()
								UIManager.show_toast("✦ Hex's Mod Forge Unlocked! Equip 1 MOD, Upgrade 1 MOD & Claim Undernet Pass.")
							)
						)
				)
			else:
				var has_eq: bool = not ModService.get_equipped_ids().is_empty()
				var has_upg: bool = false
				for mid in ModService.get_owned_combat_ids():
					if ModService.get_owned_level(mid) >= 2:
						has_upg = true
						break
				var has_pass: bool = ModService.has_pass("undernet_pass")
				if has_eq and has_upg and has_pass:
					Global.p2["ch2_3_mod_tutorial_active"] = false
					SaveManager.save_game()
					DialogueManager.play("ch2_3_noir_reveal", func():
						StoryManager.mark_subchapter_cleared(2, 3)
						UIManager.show_toast("★ Subchapter 2.3 Complete! Head to the Undernet to meet Noir (2.4).")
					)
				else:
					var c1 := "✓" if has_eq else "○"
					var c2 := "✓" if has_upg else "○"
					var c3 := "✓" if has_pass else "○"
					DialogueManager.play_lines("ch2_3_iris_remind", [
						{"who": "IRIS", "face": "neutral", "text": "Not quite ready for the Undernet yet, {AGENT}. Stop by Hex's Mod Forge up on Market Street and finish gearing up first.", "system_note": "[%s] Equip 1 MOD · [%s] Upgrade 1 MOD · [%s] Claim Undernet Pass" % [c1, c2, c3]}
					])
			return true
		if npc_id == "archivist" and StoryManager.get_chapter() == 2 and StoryManager.get_active_subchapter(2) == 7:
			DialogueManager.play("ch2_4_archivist_meet", func():
				StoryManager.mark_subchapter_cleared(2, 7)
				UIManager.show_toast("✦ Subchapter 2.7 Complete! Restore Relays A & B + Clearance Lv 2.")
			)
			return true
		QuestManager.notify("deliver", npc_id, 1)
		QuestManager.notify("talk", npc_id, 1)
		var qst := QuestManager.get_npc_quest_status(npc_id)
		var qid := str(qst.get("quest_id", ""))
		var qstate := str(qst.get("state", ""))
		if qstate == "ready" and qid != "":
			DialogueManager.play_lines("q_turnin_" + qid, QuestDialogueDB.get_lines(qid, "turn_in"), func():
				QuestManager.turn_in(qid)
				var qdef := QuestDB.get_quest(qid)
				UIManager.show_toast("★ Quest Complete: %s!" % str(qdef.get("title", qid)))
			)
		elif qstate in ["available", "posted"] and qid != "":
			var offer_lines: Array = QuestDialogueDB.get_lines(qid, "offer")
			var qdef_offer: Dictionary = QuestDB.get_quest(qid)
			var r_hint: String = _format_quest_reward_hint(qdef_offer)
			if r_hint != "" and not offer_lines.is_empty() and offer_lines[offer_lines.size() - 1] is Dictionary:
				var last_b: Dictionary = (offer_lines[offer_lines.size() - 1] as Dictionary).duplicate(true)
				last_b["reward_hint"] = r_hint
				offer_lines[offer_lines.size() - 1] = last_b
			DialogueManager.play_lines("q_offer_" + qid, offer_lines, func():
				QuestManager.accept(qid)
				var qdef := QuestDB.get_quest(qid)
				UIManager.show_toast("✦ Quest Accepted: %s" % str(qdef.get("title", qid)))
			)
		elif qstate == "active" and qid != "":
			DialogueManager.play_lines("q_prog_" + qid, QuestDialogueDB.get_lines(qid, "progress"))
		else:
			var talk_idx: int = int(_npc_talk_counts.get(npc_id, 0))
			_npc_talk_counts[npc_id] = talk_idx + 1
			var ctx: Dictionary = {
				"net_open": net_open,
				"chapter": ch,
				"ch2_cleared": int(StoryManager.get_subchapter_progress(2).get("cleared", 0)),
				"active_sub": StoryManager.get_active_subchapter(2) if ch == 2 else 0,
				"mods_unlocked": ModService.is_mods_unlocked(),
				"talk_idx": talk_idx,
				"flags": {
					"kairo_discount": bool(Global.p2.get("kairo_discount", false)),
					"pixel_rescued": bool(Global.p2.get("pixel_rescued", false)),
					"mika_scoop_done": bool(Global.p2.get("mika_scoop_done", false)),
					"b1_shortcut_open": bool(Global.p2.get("b1_shortcut_open", false)),
					"barista_blend_done": QuestManager.get_state("barista_midnight_blend") == "completed",
					"echo_complete": bool(Global.p2.get("echo_fragments_complete", false))
				}
			}
			var seq: Array = NetDialogueDB.get_npc_talk_sequence(npc_id, ctx)
			DialogueManager.play_lines("npc_chat_" + npc_id, seq)
		return true

	if interact_id.begins_with("warp:"):
		var wnode := _find_interactable(zone, interact_id)
		if wnode:
			var target_pos: Variant = wnode.get_meta("warp_target", null)
			if target_pos is Vector3:
				var p := zone.get_player_node()
				if p and p.has_method("warp_to_position"):
					p.warp_to_position(target_pos)
					return true
		return false

	if interact_id.begins_with("portal:"):
		var pnode := _find_interactable(zone, interact_id)
		if pnode and net_tab and net_tab.has_method("change_floor"):
			var tgt := str(pnode.get_meta("target_node_id", ""))
			var sp: Variant = pnode.get_meta("target_spawn", null)
			if tgt != "":
				net_tab.change_floor(tgt, sp)
				return true
		return false

	if interact_id.begins_with("bench:"):
		var bnode := _find_interactable(zone, interact_id)
		var p_bench := zone.get_player_node()
		if bnode and p_bench and p_bench.has_method("toggle_bench_rest"):
			p_bench.call("toggle_bench_rest", bnode.position)
			return true
		return false

	if interact_id.begins_with("qitem:"):
		var qnode := _find_interactable(zone, interact_id)
		if qnode:
			if qnode.has_meta("battle_config"):
				var bcfg: Dictionary = qnode.get_meta("battle_config")
				trigger_net_battle(zone, net_tab, bcfg)
				return true
			var otype := str(qnode.get_meta("obj_type", "collect"))
			var otgt := str(qnode.get_meta("obj_target", ""))
			var skey := str(qnode.get_meta("spot_key", ""))
			if skey != "":
				mark_qspot_collected(skey)
				if otgt == "kairo_crate":
					var carr: Array = Global.p2.get("b1_kairo_crates_found", []).duplicate() if Global.p2.get("b1_kairo_crates_found") is Array else []
					if not carr.has(skey):
						carr.append(skey)
						Global.p2["b1_kairo_crates_found"] = carr
				elif otgt == "glitch_node":
					var sarr: Array = Global.p2.get("mika_scanned_nodes", []).duplicate() if Global.p2.get("mika_scanned_nodes") is Array else []
					if not sarr.has(skey):
						sarr.append(skey)
						Global.p2["mika_scanned_nodes"] = sarr
			QuestManager.notify(otype, otgt, 1)
			SoundManager.play_tile_pickup()
			if otgt == "glitch_node":
				var notes: Dictionary = {
					"glitch_nw": "Voltage drop logged — 6s stutter interval.",
					"glitch_ne": "Same phase dip! Relay matches the SW lamp.",
					"glitch_sw": "Faint static hum echoing up the West pipe.",
					"glitch_se": "East lamp tripped 0.2s after the North Gate."
				}
				var note_txt: String = str(notes.get(skey, "Conduit reading logged."))
				UIManager.show_toast("⚡ " + note_txt)
				if zone and zone.has_method("spawn_collect_burst"):
					zone.spawn_collect_burst(qnode.position, NetPalette.TEAL_LIGHT, "LOGGED!")
				qnode.queue_free()
				return true
			if otgt == "iris_hangout":
				var focus_pos: Vector3 = qnode.position
				var h_lines: Array = []
				match skey:
					"iris_hang_fountain":
						focus_pos = Vector3(0.0, -0.35, 3.0)
						h_lines = [
							{"who": "IRIS", "face": "happy", "text": "Funny how quiet a humming crystal feels once you actually sit still near it."},
							{"who": "AGENT", "face": "neutral", "by_agent": {
								"irene": "Gives your head room to clear before the next run.",
								"sera": "Low ambient resonance. Surprisingly restful.",
								"rook": "Good spot to keep an eye on the whole square.",
								"default": "Nice to pause here for a minute."
							}}
						]
					"iris_hang_cafe":
						focus_pos = Vector3(17.0, 1.6, -2.5)
						h_lines = [
							{"who": "IRIS", "face": "neutral", "text": "You can smell the roasted tea leaves right along this rail after the market closes."},
							{"who": "AGENT", "face": "happy", "by_agent": {
								"irene": "I get why people climb all those cedar stairs now.",
								"sera": "Best vantage point in Net 2.0 by a wide margin.",
								"rook": "Warm lamps, quiet view. Town's worth protecting.",
								"default": "Great view up here."
							}}
						]
					_:
						focus_pos = Vector3(0.0, 0.55, -8.5)
						h_lines = [
							{"who": "IRIS", "face": "think", "text": "Even from here, the north lock feels less like a cage and more like a door waiting for an answer."},
							{"who": "AGENT", "face": "neutral", "by_agent": {
								"irene": "Then let's make sure we're ready when it opens.",
								"sera": "We won't walk in blind. We've got the whole plaza behind us.",
								"rook": "Whenever you're ready, we'll face what's past it together.",
								"default": "We'll be ready when the time comes."
							}}
						]
				if zone and zone.has_method("spawn_collect_burst"):
					zone.spawn_collect_burst(qnode.position, NetPalette.GOLD_LIGHT, "✦")
				qnode.queue_free()
				if net_tab and net_tab.has_method("set_camera_focus"):
					net_tab.set_camera_focus(focus_pos, true)
				DialogueManager.play_lines("hangout_" + skey, h_lines, func():
					if is_instance_valid(net_tab) and net_tab.has_method("set_camera_focus"):
						net_tab.set_camera_focus(Vector3.ZERO, false)
				)
				return true
			UIManager.show_toast("✦ Objective updated!")
			if zone and zone.has_method("spawn_collect_burst"):
				zone.spawn_collect_burst(qnode.position, Color(1.0, 0.85, 0.3), "✦ SCANNED!" if otype == "scan" else "✦ RECOVERED!")
			if otype == "collect" or otype == "scan":
				qnode.queue_free()
			return true
		return false

	if interact_id.begins_with("hcache:"):
		NetExplorationService.collect_hidden_cache(zone, interact_id.substr(7))
		return true

	if interact_id.begins_with("gold_md_"):
		collect_gold_mystery_data(zone, interact_id)
		return true

	if interact_id.begins_with("md_"):
		collect_mystery_data(zone, interact_id)
		return true

	match interact_id:
		"kairo_shop":
			if not net_open:
				DialogueManager.play_lines("kairo_offline", NetDialogueDB.get_landmark_dialogue("kairo_offline", net_open, ch))
			elif net_tab and net_tab.has_method("open_kairo_shop"):
				net_tab.open_kairo_shop("ALL", "KAIRO'S PROMPT MART")
			return true
		"mod_forge":
			if not net_open:
				DialogueManager.play_lines("mod_forge_offline", NetDialogueDB.get_landmark_dialogue("mod_forge_offline", net_open, ch))
			elif not ModService.is_mods_unlocked():
				DialogueManager.play_lines("mod_forge_out_of_stock", [
					{"who": "HEX", "face": "neutral", "text": "Bench is stripped dry right now—parts crate is still tied up in customs. Come back once IRIS clears your file for heavy work.", "system_note": "LOCKED — Report to IRIS after No Man's Land (2.2) to unlock Hex's Mod Forge."}
				])
			elif bool(Global.p2.get("ch2_3_mod_tutorial_active", false)) and not bool(Global.p2.get("ch2_3_hex_tut_seen", false)):
				Global.p2["ch2_3_hex_tut_seen"] = true
				SaveManager.save_game()
				DialogueManager.play("ch2_3_mod_forge_tutorial", func():
					if net_tab and net_tab.has_method("open_mod_forge"):
						net_tab.open_mod_forge()
				)
			elif net_tab and net_tab.has_method("open_mod_forge"):
				net_tab.open_mod_forge()
			return true
		"style_boutique":
			SoundManager.play_select()
			if net_tab and net_tab.has_method("open_style_boutique"):
				net_tab.open_style_boutique()
			return true
		"chip_arcade":
			if not net_open:
				DialogueManager.play_lines("chip_arcade_offline", NetDialogueDB.get_landmark_dialogue("chip_arcade_offline", net_open, ch))
			elif net_tab and net_tab.has_method("open_pixelpop_arcade"):
				net_tab.open_pixelpop_arcade()
			return true
		"vending_machine":
			var soda_cost := 10
			if PetManager.get_pet_hp() >= PetManager.get_max_hp() and PetManager.get_synapse() >= 100.0:
				UIManager.show_toast("⊕ Cyber-Soda: Your PET is already at full HP & Synapse!")
				return true
			if not InventoryManager.spend_tokens(soda_cost):
				SoundManager.play_cancel()
				UIManager.show_toast("⊕ Cyber-Soda costs %d Tokens." % soda_cost)
				return true
			PetManager.restore_hp(10)
			PetManager.add_synapse(5.0)
			SaveManager.save_game()
			SoundManager.play_heal()
			var vnode := zone.get_node_or_null("vending_machine") as Node3D if zone else null
			if vnode and zone.has_method("spawn_collect_burst"):
				zone.spawn_collect_burst(vnode.position, NetPalette.TEAL_LIGHT, "⊕ +10 HP & +5 SYNAPSE!")
			UIManager.show_toast("⊕ Ice-cold Cyber-Soda! +10 HP & +5 Synapse (-10 Tk)")
			return true
		"task_handler":
			DialogueManager.play_lines("net_task_handler", NetDialogueDB.get_landmark_dialogue("task_handler", net_open, ch), func():
				if net_tab and net_tab.has_method("exit_to_map"):
					net_tab.exit_to_map()
				EventManager.tab_requested.emit(int(Global.Tab.GRID))
			)
			return true
		"data_cafe":
			if net_tab and net_tab.has_method("open_data_cafe"):
				net_tab.open_data_cafe()
				return true
			SoundManager.play_heal()
			var today := Time.get_date_string_from_system()
			var last_tea := str(Global.p2.get("net_data_tea_date", ""))
			var popup_txt := "⊕ DATA TEA!"
			if last_tea != today:
				Global.p2["net_data_tea_date"] = today
				var has_blend: bool = QuestManager.get_state("barista_midnight_blend") == "completed"
				var syn_gain: float = 20.0 if has_blend else 10.0
				var hp_gain: int = 25 if has_blend else 15
				if PetManager and PetManager.has_method("add_synapse"):
					PetManager.add_synapse(syn_gain)
				if PetManager and PetManager.has_method("restore_hp"):
					PetManager.restore_hp(hp_gain)
				SaveManager.save_game()
				if has_blend:
					popup_txt = "⊕ MIDNIGHT MINT! +20 SYN & +25 HP!"
					UIManager.show_toast("⊕ Midnight Mint Data Tea: +20 Synapse & +25 PET HP!")
				else:
					popup_txt = "⊕ +10 SYNAPSE & +15 HP!"
					UIManager.show_toast("⊕ Free Daily Data Tea: +10 Synapse & +15 PET HP!")
			elif PetManager.get_pet_hp() < PetManager.get_max_hp():
				var snack := PetManager.feed_snack(15, 30)
				if bool(snack.get("ok", false)):
					popup_txt = "⊕ CAFE SNACK! +30 HP"
					UIManager.show_toast("⊕ Byte & Brew Snack: +30 PET HP (-15 Tk)!")
				else:
					UIManager.show_toast("⊕ Today's free tea claimed! Cafe snacks cost 15 Tk.")
			var cnode := zone.get_node_or_null("data_cafe") as Node3D if zone else null
			if cnode and zone.has_method("spawn_collect_burst"):
				zone.spawn_collect_burst(cnode.position, NetPalette.CORAL_LIGHT, popup_txt)
			DialogueManager.play_lines("net_data_cafe", NetDialogueDB.get_landmark_dialogue("data_cafe", net_open, ch))
			return true
		"newsboard":
			award_discovery_exp("lm_newsboard", 50, "Town Newsboard")
			if net_tab and net_tab.has_method("open_newsboard"):
				net_tab.open_newsboard()
			else:
				DialogueManager.play_lines("net_newsboard", NetDialogueDB.get_landmark_dialogue("newsboard", net_open, ch))
			return true
		"core_fountain":
			award_discovery_exp("lm_" + interact_id, 50, interact_id.replace("_", " ").capitalize())
			if net_tab and net_tab.has_method("open_crystal_shrine"):
				net_tab.open_crystal_shrine()
				return true
			DialogueManager.play_lines("net_" + interact_id, NetDialogueDB.get_landmark_dialogue(interact_id, net_open, ch))
			return true
		"archive_terminal", "home_2f_terminal":
			award_discovery_exp("lm_" + interact_id, 50, interact_id.replace("_", " ").capitalize())
			DialogueManager.play_lines("net_" + interact_id, NetDialogueDB.get_landmark_dialogue(interact_id, net_open, ch))
			return true
		"quarantine_gate":
			if net_open and net_tab and net_tab.has_method("change_floor"):
				net_tab.change_floor("quarantine_firewall", Vector3(0.0, 0.0, 4.8))
				return true
			DialogueManager.play_lines("net_quarantine_gate", NetDialogueDB.get_landmark_dialogue("quarantine_gate", net_open, ch))
			return true
		"firewall_gate":
			if ch == 2:
				var active_sub := StoryManager.get_active_subchapter(2)
				if active_sub == 6:
					var lock_r := StoryManager.get_subchapter_lock_reason(2, 6)
					if lock_r != "":
						UIManager.show_toast(lock_r)
					else:
						var bcfg: Dictionary = StoryManager.get_subchapter_def(2, 6).get("battle_config", {})
						bcfg["story_chapter"] = 2
						bcfg["story_subchapter"] = 6
						trigger_net_battle(zone, net_tab, bcfg, "ch2_3_pre_breach")
					return true
			if (int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 6 or ch >= 3) and net_tab and net_tab.has_method("change_floor"):
				net_tab.change_floor("old_net_archive", Vector3(0.0, 0.0, 5.2))
				return true
			DialogueManager.play_lines("net_firewall_gate", NetDialogueDB.get_landmark_dialogue("firewall_gate", net_open, ch))
			return true
		"relay_a", "relay_b":
			Global.p2["ch2_" + interact_id] = true
			SaveManager.save_game()
			SoundManager.play_prompt_ready()
			var rnode := zone.get_node_or_null(interact_id) as Node3D if zone else null
			if rnode and zone.has_method("spawn_collect_burst"):
				zone.spawn_collect_burst(rnode.position, Color(0.28, 0.98, 1.0), "⚡ RELAY ONLINE!")
			if zone and zone.has_method("refresh_relay_visuals"):
				zone.refresh_relay_visuals()
			UIManager.show_toast("⚡ Power %s Online!" % interact_id.replace("_", " ").to_upper())
			return true
		"archive_core_door":
			var lock_29 := StoryManager.get_subchapter_lock_reason(2, 9)
			if lock_29 != "":
				UIManager.show_toast(lock_29)
				return true
			if not (bool(Global.p2.get("ch2_relay_a", false)) and bool(Global.p2.get("ch2_relay_b", false))):
				SoundManager.play_cancel()
				UIManager.show_toast("⊘ Deep Index Sealed — Activate Power Relay A (B1) and Relay B (B2)!")
				return true
			var sub_now := StoryManager.get_active_subchapter(2)
			if int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 10 or StoryManager.get_chapter() >= 3:
				UIManager.show_toast("✦ Deep Index Core is already purged.")
				return true
			if sub_now <= 9:
				var guard_cfg: Dictionary = StoryManager.get_subchapter_def(2, 9).get("replay_config", {}).duplicate(true)
				guard_cfg["is_replay"] = false
				guard_cfg["reward"] = "Spread"
				guard_cfg["tokens"] = 95
				guard_cfg["exp"] = 300
				guard_cfg["story_chapter"] = 2
				guard_cfg["story_subchapter"] = 9
				trigger_net_battle(zone, net_tab, guard_cfg, "ch2_5_pre_guard")
			else:
				var lock_210 := StoryManager.get_subchapter_lock_reason(2, 10)
				if lock_210 != "":
					SoundManager.play_cancel()
					UIManager.show_toast(lock_210)
					return true
				var boss_cfg: Dictionary = StoryManager.get_subchapter_def(2, 10).get("battle_config", {}).duplicate(true)
				boss_cfg["story_chapter"] = 2
				boss_cfg["story_subchapter"] = 10
				trigger_net_battle(zone, net_tab, boss_cfg, "ch2_6_pre_boss")
			return true
		"q_pop_arcade_node":
			trigger_net_battle(zone, net_tab, {
				"id": "q_pop_arcade_battle",
				"area": "task",
				"name": "ARCADE // SNOOZLE EXHIBITION",
				"enemies": [["snoozle", 4, 0], ["backlog", 5, 1], ["adware", 4, 2]],
				"traps": {"0,1": "overclock", "1,0": "heal"},
				"reward": "Spread",
				"tokens": 60,
				"exp": 180
			})
			return true
		"q_drone_down_node":
			trigger_net_battle(zone, net_tab, {
				"id": "q_drone_down_battle",
				"area": "task",
				"arena_theme": "firewall",
				"name": "FIREWALL // CORRUPTED DRONES",
				"enemies": [["drone", 4, 0], ["klaxon", 5, 1], ["blotch", 4, 2]],
				"traps": {"1,0": "lava", "1,2": "spike", "2,1": "spike"},
				"reward": "Barrier",
				"tokens": 55,
				"exp": 180
			})
			return true
		"archive_virus_spot":
			trigger_net_battle(zone, net_tab, {
				"id": "net_archive_skirmish",
				"area": "task",
				"arena_theme": "archive",
				"name": "ARCHIVE B1 // STRAY VIRUS",
				"enemies": [["blotch", 4, 0], ["klaxon", 5, 2]],
				"traps": {"1,1": "overclock"},
				"reward": "Cannon",
				"tokens": 45,
				"exp": 120
			})
			return true
		"plaza_quest_board":
			if net_tab and net_tab.has_method("open_quest_log"):
				net_tab.open_quest_log("available")
			return true
		"quest_board":
			if net_tab and net_tab.has_method("open_quest_log"):
				var board_tab: String = "available" if QuestManager.get_posted_count() > 0 else "bounties"
				net_tab.open_quest_log(board_tab)
			return true
		"undercroft_virus_spot":
			trigger_net_battle(zone, net_tab, {
				"id": "net_undercroft_skirmish",
				"area": "task",
				"name": "B1 UNDERCROFT // ROGUE PACKET",
				"enemies": [["spike", 4, 0], ["drone", 5, 2]],
				"traps": {"1,1": "overclock"},
				"reward": "Cannon",
				"tokens": 35,
				"exp": 95
			})
			return true

	return false
