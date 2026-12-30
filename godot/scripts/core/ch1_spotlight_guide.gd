extends RefCounted
class_name Ch1SpotlightGuide

## Chapter 1 guided desk/grid/net/agent spotlight tours and Lv4 Gatekeeper reveal.

var _mc: Control = null

func _init(mc: Control = null) -> void:
	_mc = mc
func _maybe_trigger_pending_ch1_2_debrief() -> void:
	if not Global.setup_done or int(Global.current_tab) != int(Global.Tab.MAIN):
		return
	if _mc._desk_tut_overlay and _mc._desk_tut_overlay.visible:
		return
	if Global.get_ch1_stage() == "1.2_scan" and not bool(Global.p2.get("ch1_2_hp_synapse_tour_seen", false)):
		if _mc.story_dialogue != null and not _mc.story_dialogue.visible and not (_mc.battle_hud and _mc.battle_hud.visible):
			Global.p2["ch1_2_desk_tour_seen"] = true
			Global.p2["ch1_2_hp_synapse_tour_seen"] = true
			SaveManager.save_game()
			if _mc.main_tab:
				_mc.main_tab.refresh_all()
			_mc.story_dialogue.play_sequence("ch1_2_debrief", DialogueManager.get_lines("ch1_2_debrief"))

func _ensure_desk_target_visible(target: Control) -> void:
	if _mc.main_tab == null or target == null:
		return
	var sc: ScrollContainer = _mc.main_tab.get_node_or_null("Scroll") as ScrollContainer
	if sc:
		sc.ensure_control_visible(target)
	await _mc.get_tree().process_frame

func _show_desk_hp_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.main_tab == null or not _mc.main_tab.visible:
		return
	var target: Control = _mc.main_tab.get_node_or_null("Scroll/Content/StatusDossier/VBox/HpRow") as Control
	if target == null:
		target = _mc.main_tab.hero_hp_bar as Control
	if target == null:
		_show_desk_sync_spotlight()
		return
	await _ensure_desk_target_visible(target)
	var r := Rect2(target.global_position - _mc._desk_tut_overlay.global_position, target.size)
	_mc._desk_tut_overlay.show_step({
		"id": "desk_hp",
		"step_index": 1,
		"step_total": 4,
		"title": "PET HP (INTEGRITY)",
		"lines": [
			{"speaker": "iris", "text": "This is %s's PET HP. Every Tensor Grid Port In stakes %d PET HP — ANY Victory refunds 100%% of your stake (and S-Ranks boost Synapse!). Only defeat costs 10 PET HP, and I'll reboot you if you ever run dry." % [Global.shown_agent_name(), Global.get_port_in_stake()]}
		],
		"target_rect": r,
		"pointer_label": "TAP HP BAR",
		"accent": Color(0.28, 1.0, 0.55)
	})

func _show_desk_sync_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.main_tab == null or not _mc.main_tab.visible:
		return
	var target: Control = _mc.main_tab.get_node_or_null("Scroll/Content/StatusDossier/VBox/SynapseRow") as Control
	if target == null:
		target = _mc.main_tab.hero_synapse_bar as Control
	if target == null:
		_on_desk_tut_tapped("desk_sync")
		return
	await _ensure_desk_target_visible(target)
	var r := Rect2(target.global_position - _mc._desk_tut_overlay.global_position, target.size)
	_mc._desk_tut_overlay.show_step({
		"id": "desk_sync",
		"step_index": 2,
		"step_total": 4,
		"title": "SYNAPSE CHARGE",
		"lines": [
			{"speaker": "iris", "text": "Synapse Charge tracks your neural link with %s. Stay at 80%%+ via daily tasks, check-ins, and scans for +15%% faster Compute & Ultimate Charge in combat (ignoring alerts lowers it)." % Global.shown_agent_name()}
		],
		"target_rect": r,
		"pointer_label": "TAP SYNAPSE",
		"accent": Color(0.25, 0.90, 1.0)
	})

func _show_grid_tab_scan_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.bottom_dock == null or _mc.bottom_dock.btn_battle == null:
		return
	var btn: Control = _mc.bottom_dock.btn_battle as Control
	var r := Rect2(btn.global_position - _mc._desk_tut_overlay.global_position, btn.size)
	_mc._desk_tut_overlay.show_step({
		"id": "grid_tab_scan_dock",
		"step_index": 3,
		"step_total": 4,
		"title": "TENSOR GRID",
		"lines": [
			{"speaker": "iris", "text": "Tap TENSOR GRID on the bottom dock to open the combat & scan console."}
		],
		"target_rect": r,
		"pointer_label": "TAP TENSOR GRID",
		"accent": Color(1.0, 0.85, 0.25)
	})

func _show_grid_scan_core_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.grid_tab == null:
		return
	await _mc.get_tree().process_frame
	var btn: Control = _mc.grid_tab.deep_scan_btn as Control
	if btn == null or not _mc.grid_tab.visible:
		return
	var sc := _mc.grid_tab.get_node_or_null("Scroll") as ScrollContainer
	if sc:
		sc.ensure_control_visible(btn)
		await _mc.get_tree().process_frame
	var btn_rect := Rect2(btn.global_position - _mc._desk_tut_overlay.global_position, btn.size)
	_mc._desk_tut_overlay.show_step({
		"id": "grid_scan_core",
		"step_index": 4,
		"step_total": 4,
		"title": "DEEP SCAN",
		"lines": [
			{"speaker": "iris", "text": "Tap SCAN CORE! right here to open the Deep Scan Field and sweep the app core with %s." % Global.shown_agent_name()}
		],
		"target_rect": btn_rect,
		"pointer_label": "TAP SCAN CORE",
		"accent": Color(1.0, 0.85, 0.25)
	})

func _on_desk_tut_tapped(step_id: String) -> void:
	if _mc._desk_tut_overlay:
		_mc._desk_tut_overlay.hide_overlay()
	if step_id == "desk_hp":
		call_deferred("_show_desk_sync_spotlight")
	elif step_id == "desk_sync":
		if _mc.story_dialogue:
			_mc.story_dialogue.play_sequence("ch1_2_backdoor", DialogueManager.get_lines("ch1_2_backdoor"))
		else:
			call_deferred("_show_grid_tab_scan_spotlight")
	elif step_id == "grid_tab_scan_dock":
		_mc.switch_tab(int(Global.Tab.GRID))
		call_deferred("_show_grid_scan_core_spotlight")
	elif step_id in ["grid_scan_core", "desk_scan_core"] and _mc.deep_scan_overlay:
		_mc.deep_scan_overlay.open()
	elif step_id == "agent_tab_dock":
		_mc.switch_tab(int(Global.Tab.AGENT))
		call_deferred("_show_agent_loadouts_spotlight")
	elif step_id == "agent_loadouts_btn":
		if _mc.agent_tab:
			_mc.agent_tab._switch_page(2)
		if _mc.story_dialogue:
			_mc.story_dialogue.play_sequence("ch1_3_loadout_explain", DialogueManager.get_lines("ch1_3_loadout_explain"))
	elif step_id == "agent_loadout1_btn":
		_mc._on_corrupted_loadout_tapped()
	elif step_id == "top_token_guide":
		Global.p2["ch1_token_guide_tut_seen"] = true
		SaveManager.save_game()
		_mc._open_token_guide_modal()
	elif step_id == "top_avatar_levelup":
		_mc.switch_tab(int(Global.Tab.AGENT))
		if _mc.agent_tab:
			_mc.agent_tab.open_stats_page()
		call_deferred("_show_agent_stats_upgrade_spotlight")
	elif step_id == "agent_stats_upgrade":
		pass
	elif step_id == "net_tab_dock":
		_mc.switch_tab(int(Global.Tab.NET))
		call_deferred("_show_net_home_node_spotlight")
	elif step_id == "net_home_node_btn":
		Global.p2["ch1_6_net_connect_tut_seen"] = true
		SaveManager.save_game()
		if _mc.net_tab and _mc.net_tab.has_method("enter_home_base_node"):
			_mc.net_tab.enter_home_base_node()
	elif step_id == "app_tour":
		_tour_idx += 1
		if _tour_idx < APP_TOUR.size():
			call_deferred("_show_app_tour_step")
		elif _mc.story_dialogue:
			_mc.story_dialogue.play_sequence("ch1_4_levelup_gate", DialogueManager.get_lines("ch1_4_levelup_gate"))

func _show_net_tab_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.bottom_dock == null or _mc.bottom_dock.btn_net == null:
		return
	var btn: Control = _mc.bottom_dock.btn_net as Control
	var r := Rect2(btn.global_position - _mc._desk_tut_overlay.global_position, btn.size)
	_mc._desk_tut_overlay.show_step({
		"id": "net_tab_dock",
		"step_index": 1,
		"step_total": 2,
		"title": "CONNECT TO THE NET",
		"lines": [
			{"speaker": "iris", "text": "External Net sync is online! Tap NET on the bottom dock to open the Cyber Net Node Map and explore Net 2.0 first."}
		],
		"target_rect": r,
		"pointer_label": "TAP NET",
		"accent": Color(0.2, 0.92, 1.0)
	})

func _show_net_home_node_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.net_tab == null or not _mc.net_tab.has_method("get_home_node_button"):
		return
	await _mc.get_tree().process_frame
	var btn: Control = _mc.net_tab.get_home_node_button()
	if btn == null or not _mc.net_tab.visible:
		return
	var r := Rect2(btn.global_position - _mc._desk_tut_overlay.global_position, btn.size)
	_mc._desk_tut_overlay.show_step({
		"id": "net_home_node_btn",
		"step_index": 2,
		"step_total": 2,
		"title": "JACK INTO NET 2.0",
		"lines": [
			{"speaker": "iris", "text": "Tap NET 2.0 // HOME BASE to jack in! I'll meet you inside—follow me and let's explore the plaza together!"}
		],
		"target_rect": r,
		"pointer_label": "TAP HOME BASE",
		"accent": Color(0.2, 0.92, 1.0)
	})

func _show_agent_tab_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.bottom_dock == null or _mc.bottom_dock.btn_chips == null:
		return
	var btn: Control = _mc.bottom_dock.btn_chips as Control
	var r := Rect2(btn.global_position - _mc._desk_tut_overlay.global_position, btn.size)
	_mc._desk_tut_overlay.show_step({
		"id": "agent_tab_dock",
		"step_index": 1,
		"step_total": 3,
		"title": "AGENT TAB",
		"lines": [
			{"speaker": "iris", "text": "Tap AGENT on the bottom dock to open %s's Battle Prompt & Loadout console." % Global.shown_agent_name()}
		],
		"target_rect": r,
		"pointer_label": "TAP AGENT",
		"accent": Color(0.25, 0.90, 1.0)
	})

func _show_agent_loadouts_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.agent_tab == null or _mc.agent_tab.subnav_loadouts == null:
		return
	await _mc.get_tree().process_frame
	var btn: Control = _mc.agent_tab.subnav_loadouts as Control
	var r := Rect2(btn.global_position - _mc._desk_tut_overlay.global_position, btn.size)
	_mc._desk_tut_overlay.show_step({
		"id": "agent_loadouts_btn",
		"step_index": 2,
		"step_total": 3,
		"title": "BATTLE PROMPTS",
		"lines": [
			{"speaker": "iris", "text": "Now tap LOADOUTS to inspect %s's 10-slot Battle Prompt setup." % Global.shown_agent_name()}
		],
		"target_rect": r,
		"pointer_label": "TAP LOADOUTS",
		"accent": Color(0.25, 0.90, 1.0)
	})

func _show_loadout1_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.agent_tab == null:
		return
	var btn: Button = _mc.agent_tab.get_loadout1_button()
	if btn == null:
		return
	_mc.agent_tab.ensure_control_visible(btn)
	await _mc.get_tree().process_frame
	var r := Rect2(btn.global_position - _mc._desk_tut_overlay.global_position, btn.size)
	_mc._desk_tut_overlay.show_step({
		"id": "agent_loadout1_btn",
		"step_index": 3,
		"step_total": 3,
		"title": "CORRUPTED LOADOUT",
		"lines": [
			{"speaker": "iris", "text": "Tap LOAD on Loadout #1 to inspect the virus error blocking your default Battle Prompt setup."}
		],
		"target_rect": r,
		"pointer_label": "TAP LOAD #1",
		"accent": Color(1.0, 0.40, 0.35)
	})

# --- CH 1.3 app tour: IRIS highlights each dock tab (5 tabs) ---
const APP_TOUR: Array[Dictionary] = [
	{"btn": "btn_pet", "title": "PET (DESK)", "pointer": "TAP PET", "text": "PET is your Desk: {AGENT}'s HP and Synapse, daily quests, and reminders. Finishing quests here earns Tokens and EXP."},
	{"btn": "btn_battle", "title": "ARENA", "pointer": "TAP ARENA", "text": "ARENA is where you fight: Story, Deep Scan, Patrols, and Simulations. Every fight runs in a sandbox I set up around the virus."},
	{"btn": "btn_talk", "title": "TALK", "pointer": "TAP TALK", "text": "TALK lets you chat with {AGENT} and me. Good conversations keep your Synapse Charge up."},
	{"btn": "btn_chips", "title": "AGENT", "pointer": "TAP AGENT", "text": "AGENT holds {AGENT}'s Profile, Loadouts, Elements, and Case File — plus Stats and the Net Prompt Shop once they unlock."},
	{"btn": "btn_net", "title": "NET 2.0", "pointer": "TAP NET", "text": "NET links out to Net 2.0 once we clear whatever's jamming our gateway. Settings lives in the top-right ⌘ button!"}
]
var _tour_idx: int = 0

func _start_app_tour() -> void:
	_tour_idx = 0
	_show_app_tour_step()

func _show_app_tour_step() -> void:
	if _mc._desk_tut_overlay == null or _mc.bottom_dock == null or _tour_idx >= APP_TOUR.size():
		if _mc.story_dialogue:
			_mc.story_dialogue.play_sequence("ch1_4_levelup_gate", DialogueManager.get_lines("ch1_4_levelup_gate"))
		return
	await _mc.get_tree().process_frame
	var s: Dictionary = APP_TOUR[_tour_idx]
	var btn := _mc.bottom_dock.get(str(s["btn"])) as Control
	if btn == null:
		_tour_idx += 1
		call_deferred("_show_app_tour_step")
		return
	var r := Rect2(btn.global_position - _mc._desk_tut_overlay.global_position, btn.size)
	_mc._desk_tut_overlay.show_step({
		"id": "app_tour",
		"step_index": _tour_idx + 1,
		"step_total": APP_TOUR.size(),
		"title": str(s["title"]),
		"lines": [{"speaker": "iris", "text": str(s["text"]).replace("{AGENT}", Global.shown_agent_name())}],
		"target_rect": r,
		"pointer_label": str(s["pointer"]),
		"accent": Color(0.25, 0.90, 1.0)
	})

## Story button on the BATTLE tab (CH 1.5 trial & Chapters 2-6 boss trials).
func _show_token_guide_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.top_nav_bar == null:
		return
	var pill: Control = _mc.top_nav_bar.get_token_pill() if _mc.top_nav_bar.has_method("get_token_pill") else null
	if pill == null:
		Global.p2["ch1_token_guide_tut_seen"] = true
		SaveManager.save_game()
		return
	await _mc.get_tree().process_frame
	var r := Rect2(pill.global_position - _mc._desk_tut_overlay.global_position, pill.size)
	_mc._desk_tut_overlay.show_step({
		"id": "top_token_guide",
		"step_index": 1,
		"step_total": 1,
		"title": "TOKEN GUIDE & BOOSTERS",
		"lines": [
			{"speaker": "iris", "text": "One more tip before Gatekeeper: your 10-card Battle Deck recharges FREE every fight, so Tokens are pure power-up fuel! Tap your Token Counter right here to open the Token Guide — grab Overclock Boosters (like 100% Start Compute or Backup Patch) and Desk Keepsakes right now in Chapter 1!"}
		],
		"target_rect": r,
		"pointer_label": "TAP TOKENS",
		"accent": Color(0.941, 0.678, 0.302)
	})

func _show_top_avatar_levelup_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.top_nav_bar == null:
		_mc._launch_ch1_5_elements_trial()
		return
	var af: Control = _mc.top_nav_bar.get_avatar_frame() if _mc.top_nav_bar.has_method("get_avatar_frame") else null
	if af == null:
		_mc._launch_ch1_5_elements_trial()
		return
	var r := Rect2(af.global_position - _mc._desk_tut_overlay.global_position, af.size)
	_mc._desk_tut_overlay.show_step({
		"id": "top_avatar_levelup",
		"step_index": 1,
		"step_total": 2,
		"title": "LEVEL UP READY",
		"lines": [
			{"speaker": "iris", "text": "Your Agent Portrait at the top glows gold whenever Stat Upgrade Points are ready! Tap it anytime to open AGENT > STATS."}
		],
		"target_rect": r,
		"pointer_label": "TAP PORTRAIT",
		"accent": Color(1.0, 0.85, 0.22)
	})

func _show_agent_stats_upgrade_spotlight() -> void:
	if _mc._desk_tut_overlay == null or _mc.agent_tab == null:
		_mc._launch_ch1_5_elements_trial()
		return
	await _mc.get_tree().process_frame
	var area: Control = _mc.agent_tab.get_stats_apply_area() if _mc.agent_tab.has_method("get_stats_apply_area") else null
	if area == null:
		_mc._launch_ch1_5_elements_trial()
		return
	var r := Rect2(area.global_position - _mc._desk_tut_overlay.global_position, area.size)
	_mc._desk_tut_overlay.show_step({
		"id": "agent_stats_upgrade",
		"step_index": 2,
		"step_total": 2,
		"title": "UPGRADE STATS",
		"lines": [
			{"speaker": "iris", "text": "Use - / + or ★ AUTO-RECOMMEND to preview your upgrades, then tap ✓ APPLY to lock them in!"}
		],
		"target_rect": r,
		"pointer_label": "GOT IT",
		"accent": Color(0.28, 0.92, 1.0)
	})

func _on_global_level_up(new_lvl: int, _gains: Dictionary) -> void:
	if _mc.top_nav_bar and _mc.top_nav_bar.has_method("_update_level_up_highlight"):
		_mc.top_nav_bar._update_level_up_highlight()
	if _mc.agent_tab and _mc.agent_tab.has_method("refresh_agent_tab"):
		_mc.agent_tab.refresh_agent_tab()
	if new_lvl >= Global.STORY_GATE_LEVEL and int(Global.p2.get("story_chapter", 1)) == 1 and Global.get_ch1_stage() in ["1.4_levelup", "1.3_breach"] and not bool(Global.p2.get("ch1_4_lv4_reveal_seen", false)):
		if (_mc.battle_hud and _mc.battle_hud.visible) or (_mc.victory_banner and _mc.victory_banner.visible) or (_mc.story_dialogue and _mc.story_dialogue.visible) or (_mc.deep_scan_overlay and _mc.deep_scan_overlay.visible) or (_mc._desk_tut_overlay and _mc._desk_tut_overlay.visible):
			_mc._pending_lv4_gatekeeper_reveal = true
		else:
			call_deferred("_trigger_lv4_gatekeeper_reveal")

func _maybe_trigger_lv4_gatekeeper_reveal() -> void:
	if not Global.setup_done:
		return
	if int(Global.p2.get("story_chapter", 1)) != 1 or Global.level < Global.STORY_GATE_LEVEL:
		return
	if not (Global.get_ch1_stage() in ["1.4_levelup", "1.3_breach"]):
		return
	if bool(Global.p2.get("ch1_4_lv4_reveal_seen", false)):
		return
	if (_mc.battle_hud and _mc.battle_hud.visible) or (_mc.victory_banner and _mc.victory_banner.visible) or (_mc.story_dialogue and _mc.story_dialogue.visible) or (_mc.deep_scan_overlay and _mc.deep_scan_overlay.visible) or (_mc._desk_tut_overlay and _mc._desk_tut_overlay.visible):
		_mc._pending_lv4_gatekeeper_reveal = true
		return
	_trigger_lv4_gatekeeper_reveal()

func _trigger_lv4_gatekeeper_reveal() -> void:
	_mc._pending_lv4_gatekeeper_reveal = false
	Global.p2["stats_tab_unlocked"] = true
	Global.p2["ch1_4_lv4_reveal_seen"] = true
	SaveManager.save_game()
	if _mc.agent_tab and _mc.agent_tab.has_method("refresh_agent_tab"):
		_mc.agent_tab.refresh_agent_tab()
	if _mc.top_nav_bar and _mc.top_nav_bar.has_method("_update_level_up_highlight"):
		_mc.top_nav_bar._update_level_up_highlight()
	if _mc.grid_tab and _mc.grid_tab.has_method("refresh_hub"):
		_mc.grid_tab.refresh_hub()
	if _mc.story_dialogue:
		_mc.story_dialogue.play_sequence("ch1_4_gatekeeper_reveal", DialogueManager.get_lines("ch1_4_gatekeeper_reveal"))

