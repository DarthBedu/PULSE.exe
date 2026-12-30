extends Control

## Automated Playtest & Visual Audit Harness (Phases 1-5).
## Never modifies the player's save file (SaveManager.saves_blocked = true).
## Run:
##   Godot --rendering-driver opengl3 --path c:\Work\pulse\godot res://tools/playtest_audit.tscn

const SHOT_DIR: String = "C:/Users/haika/.gemini/antigravity/brain/8f3629c0-849e-4f05-9a15-600702ba83e7/playtest_shots"
const RESULT_FILE: String = "C:/Users/haika/.gemini/antigravity/brain/8f3629c0-849e-4f05-9a15-600702ba83e7/scratch/playtest_results.txt"
const VIEW: Vector2i = Vector2i(480, 854)

var _lines: PackedStringArray = PackedStringArray()
var _passed: int = 0
var _failed: int = 0
var _warns: int = 0

func _ready() -> void:
	SaveManager.saves_blocked = true
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	DirAccess.make_dir_recursive_absolute(RESULT_FILE.get_base_dir())
	var win: Window = get_window()
	if win:
		win.size = VIEW
	call_deferred("_run_all")

func _record(section: String, label: String, ok: bool, detail: String = "") -> void:
	var tag: String = "PASS" if ok else "FAIL"
	if ok:
		_passed += 1
	else:
		_failed += 1
	var line: String = "[%s] %s :: %s%s" % [tag, section, label, (" — " + detail if detail != "" else "")]
	_lines.append(line)
	print(line)

func _warn(section: String, label: String, detail: String) -> void:
	_warns += 1
	var line: String = "[WARN] %s :: %s — %s" % [section, label, detail]
	_lines.append(line)
	print(line)

func _wait_frames(n: int = 8) -> void:
	for _i in range(n):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw

func _save_shot(sv: SubViewport, filename: String) -> void:
	if sv == null:
		return
	var tex: ViewportTexture = sv.get_texture()
	if tex == null:
		_warn("SHOT", filename, "ViewportTexture null")
		return
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		_warn("SHOT", filename, "Image empty")
		return
	var err: Error = img.save_png("%s/%s" % [SHOT_DIR, filename])
	if err == OK:
		_lines.append("[SHOT] %s (%dx%d)" % [filename, img.get_width(), img.get_height()])
	else:
		_warn("SHOT", filename, "save_png err=%d" % int(err))

func _make_vp() -> SubViewport:
	var sv := SubViewport.new()
	sv.size = VIEW
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.own_world_3d = true
	add_child(sv)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	sv.add_child(bg)
	return sv

func _run_all() -> void:
	_lines.append("=== PULSE AUTOMATED PLAYTEST & VISUAL AUDIT ===")
	_lines.append("Viewport: %dx%d | SavesBlocked: %s" % [VIEW.x, VIEW.y, str(SaveManager.saves_blocked)])
	_lines.append("")

	_test_phase1()
	_test_phase2()
	await _test_phase3_and_4_live()
	await _test_ui_screens()
	await _test_phase5_net()

	_lines.append("")
	_lines.append("=== SUMMARY ===")
	_lines.append("PASSED: %d | FAILED: %d | WARNS: %d" % [_passed, _failed, _warns])

	var f := FileAccess.open(RESULT_FILE, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_lines))
		f.close()
	print("PLAYTEST_AUDIT_DONE passed=%d failed=%d warns=%d" % [_passed, _failed, _warns])
	get_tree().quit(0)

# ---------------------------------------------------------------------------
# PHASE 1
# ---------------------------------------------------------------------------
func _test_phase1() -> void:
	var hps: Dictionary = {}
	var crits: Dictionary = {}
	var defs: Dictionary = {}
	for cid in ["irene", "sera", "rook"]:
		Global.set_character_id(cid)
		hps[cid] = ModService.get_battle_max_hp()
		crits[cid] = Global.stat_crit_chance()
		defs[cid] = Global.stat_def_mult()
	var distinct: bool = (int(hps["irene"]) != int(hps["sera"]) or int(hps["sera"]) != int(hps["rook"]) or float(crits["irene"]) != float(crits["rook"]) or float(defs["irene"]) != float(defs["rook"]))
	_record("P1", "Agent base stats distinct in battle", distinct, "HP=%s CRIT=%s DEF=%s" % [str(hps), str(crits), str(defs)])

	var r_bs: Dictionary = PromptData.evaluate_combo("Boost", "Strike")
	var r_ds: Dictionary = PromptData.evaluate_combo("Disrupt", "Strike")
	var r_gp: Dictionary = PromptData.evaluate_combo("Guard", "Patch")
	var combo_ok: bool = is_equal_approx(float(r_bs.get("mult", 0.0)), 1.35) and is_equal_approx(float(r_ds.get("mult", 0.0)), 1.25) and is_equal_approx(float(r_ds.get("stun_sec", 0.0)), 1.2) and int(r_gp.get("heal_bonus", 0)) == 25
	_record("P1", "Unified 3-way combo rules", combo_ok, "BS=%s DS=%s GP=%s" % [str(r_bs.get("mult")), str(r_ds.get("mult")), str(r_gp.get("heal_bonus"))])

	var alias: String = DialogueManager.format_text("{NOIR_ALIAS}")
	_record("P1", "Noir alias resolves to Tally", alias == "Tally", "got='%s'" % alias)

	var scan_bad: Array[String] = []
	var gp_src: String = FileAccess.get_file_as_string("res://scripts/ui/helpers/grid_patrol_modes.gd")
	for bad_id in ["mettaur", "canodumb"]:
		if bad_id in gp_src:
			scan_bad.append(bad_id)
	_record("P1", "GridPatrolModes retired enemy IDs removed", scan_bad.is_empty(), "found=%s" % str(scan_bad))

	# Check core prompt existence
	var prompts_ok: bool = PromptData.PROMPTS.has("Recall") and PromptData.PROMPTS.has("Keepsake") and PromptData.PROMPTS.has("Streak") and PromptData.PROMPTS.has("Tick") and PromptData.PROMPTS.has("Done")
	_record("P1", "Recall/Keepsake/Streak/Tick/Done in PromptData", prompts_ok)

# ---------------------------------------------------------------------------
# PHASE 2
# ---------------------------------------------------------------------------
func _test_phase2() -> void:
	Global.p2["prompt_selected_grades"] = {}
	Global.p2["prompt_grades"] = {}
	var c_can: float = PromptData.get_compute_cost("Cannon")
	var c_spr: float = PromptData.get_compute_cost("Spread")
	var c_brk: float = PromptData.get_compute_cost("Breaker")
	_record("P2", "Compute cost tiers 40/70/100", is_equal_approx(c_can, 40.0) and is_equal_approx(c_spr, 70.0) and is_equal_approx(c_brk, 100.0), "Cannon=%.0f Spread=%.0f Breaker=%.0f" % [c_can, c_spr, c_brk])

	# Stock-aware spawning (3 Cannon in loadout, only 1 in stock)
	Global.loadouts[0] = {"name": "Test", "prompts": ["Cannon", "Cannon", "Cannon"]}
	Global.active_loadout_index = 0
	Global.collection["Cannon"] = 1
	var sp_enforced: Array = Global.get_battle_spawnable_loadout_prompts(true)
	var sp_free: Array = Global.get_battle_spawnable_loadout_prompts(false)
	_record("P2", "Loadout x3 with stock 1 spawns 1 (enforced) / 3 (free)", sp_enforced.size() == 1 and sp_free.size() == 3, "enforced=%d free=%d" % [sp_enforced.size(), sp_free.size()])

	# Upgrade Mk I -> Mk II -> Mk III + downgrade selectable
	Global.tokens = 5000
	for m in PromptUpgradeService.MATERIAL_ORDER:
		PromptUpgradeService.add_material(m, 20)
	PromptUpgradeService.unlock_prompt("Cannon")
	var u2: Dictionary = PromptUpgradeService.upgrade_prompt("Cannon")
	var u3: Dictionary = PromptUpgradeService.upgrade_prompt("Cannon")
	var max_g: int = PromptUpgradeService.get_max_grade("Cannon")
	var down_ok: bool = PromptUpgradeService.set_active_grade("Cannon", 1)
	var active_g: int = PromptUpgradeService.get_active_grade("Cannon")
	var mk3_ok: bool = bool(u2.get("ok", false)) and bool(u3.get("ok", false)) and max_g == 3 and down_ok and active_g == 1
	_record("P2", "Prompt Upgrade Mk I->III & downgrade to Mk I", mk3_ok, "u2=%s u3=%s max=%d active=%d" % [str(u2.get("ok")), str(u3.get("ok")), max_g, active_g])
	PromptUpgradeService.set_active_grade("Cannon", 2) # Keep Mk II active for UI shot

	# Recycler 5 spares -> rare roll + Flux Coil
	var spare_ids: Array[String] = ["Cannon", "QuickShot", "Spread", "Barrier", "Jump"]
	for sp in spare_ids:
		Global.collection[sp] = 3
	var flux_before: int = PromptUpgradeService.get_material_count("flux_coil")
	var rec: Dictionary = PromptUpgradeService.recycle_prompts(spare_ids)
	var flux_after: int = PromptUpgradeService.get_material_count("flux_coil")
	_record("P2", "Prompt Recycler 5-for-1 + Flux Coil", bool(rec.get("ok", false)) and flux_after == flux_before + 1, "got=%s flux=%d->%d" % [str(rec.get("reward", "")), flux_before, flux_after])

	# Super Combo rebalance check
	var pa_dmgs: Array[int] = []
	for r in ProgramAdvanceEngine.ADVANCE_RECIPES:
		pa_dmgs.append(int((r as Dictionary).get("dmg", 0)))
	_record("P2", "Super Combos rebalanced (115/145/85/75)", pa_dmgs == [115, 145, 85, 75], "dmgs=%s" % str(pa_dmgs))

	# Standalone PixelLab sprites
	var sprite_errs: Array[String] = []
	for vid in ["gatekeeper", "nightjar", "undone", "trojan"]:
		var sf: SpriteFrames = BnAtlas.get_virus_frames(vid)
		if sf == null or not sf.has_animation("idle") or not sf.has_animation("attack"):
			sprite_errs.append(vid + ":missing_anim")
			continue
		var itex: Texture2D = sf.get_frame_texture("idle", 0)
		var atex: Texture2D = sf.get_frame_texture("attack", 0)
		if itex == null or atex == null:
			sprite_errs.append(vid + ":null_tex")
		elif itex is AtlasTexture:
			sprite_errs.append(vid + ":still_atlas")
	_record("P3", "Standalone PixelLab sprites loaded (4 enemies)", sprite_errs.is_empty(), "errs=%s" % str(sprite_errs))

# ---------------------------------------------------------------------------
# PHASE 3 & 4 LIVE ARENA
# ---------------------------------------------------------------------------
func _test_phase3_and_4_live() -> void:
	Global.set_character_id("irene")
	Global.p2["ch1_stage"] = "done"
	Global.p2["story_chapter"] = 2
	Global.p2["charges"] = 2
	Global.collection["Cannon"] = 3
	Global.collection["Spread"] = 2
	Global.collection["Breaker"] = 2
	Global.loadouts[0] = {"name": "AuditDeck", "prompts": ["Cannon", "Spread", "Breaker", "Barrier", "Heal", "Jump"]}

	var sv: SubViewport = _make_vp()
	var hud_scene: PackedScene = load("res://scenes/battle/battle_hud.tscn")
	var hud: Control = hud_scene.instantiate() as Control
	sv.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _wait_frames(4)
	var arena: Node3D = hud.arena_3d as Node3D

	# --- 1) Gatekeeper boss + Shot 01 (PixelLab boss, High Ground/Cover, HeroTileOutline, OD btn) ---
	hud.call("start_battle", {
		"id": "audit_gk", "area": "task", "name": "AUDIT // GATEKEEPER",
		"enemies": [["gatekeeper", 4, 1]],
		"traps": {}, "reward": "", "tokens": 0, "exp": 0, "boss": true, "skip_intro": true
	})
	await _wait_frames(10)
	var outline: Node = arena.panels_root.get_node_or_null("HeroTileOutline")
	var has_high: bool = false
	var has_cover: bool = false
	for r in range(int(arena.player_max_row) + 1):
		for c in range(int(arena.lanes)):
			var st: String = str(arena.panel_nodes[r][c].get("state", "normal"))
			if st == "high": has_high = true
			if st == "cover": has_cover = true
	_record("P4", "HeroTileOutline + real battle High Ground & Cover", outline != null and has_high and has_cover, "outline=%s high=%s cover=%s" % [str(outline != null), str(has_high), str(has_cover)])
	_record("P4", "Tile tooltip lookup non-empty", str(ArenaGridTiles.get_tile_tooltip("high").get("desc", "")) != "")

	var od_btn: Control = hud.find_child("OverdriveBtn", true, false) as Control
	var od_y: float = od_btn.global_position.y if od_btn != null else -1.0
	_record("P4", "Thumb-reach Overdrive button present (lower half)", od_btn != null and od_btn.visible and od_y >= 420.0, "visible=%s y=%.1f" % [str(od_btn != null and od_btn.visible), od_y])

	# Boss summon & Gatekeeper signature Firewall Barrage
	var gk_e: Dictionary = arena.enemies[0]
	var specials: ArenaEnemySpecials = arena.call("_ensure_enemy_specials") as ArenaEnemySpecials
	specials.tick_enemy_specials(gk_e, 15.0)
	_record("P3", "Boss summon spawns helper virus", arena.enemies.size() >= 2, "enemies=%d" % arena.enemies.size())
	gk_e["attack_count"] = 1 # match _start_enemy_attack() odd-turn signature attack
	arena.call("_execute_boss_sweep", gk_e)
	await _wait_frames(10)
	var row_tele: int = 0
	for c in range(int(arena.lanes)):
		if arena.active_telegraphs.has("%d_%d" % [int(arena.hero_row), c]):
			row_tele += 1
	_record("P3", "Gatekeeper Firewall Barrage hits full hero row", row_tele == int(arena.lanes), "telegraphs=%d/%d" % [row_tele, int(arena.lanes)])
	await _save_shot(sv, "01_battle_gatekeeper.png")

	# --- 2) Trojan Disguise + Shot 02 with Hold-to-View Tile Tooltip ---
	hud.call("start_battle", {
		"id": "audit_trojan", "area": "task", "name": "AUDIT // TROJAN",
		"enemies": [["trojan", 4, 1]],
		"traps": {"1,0": "high", "1,2": "cover", "0,1": "ice"},
		"reward": "", "tokens": 0, "exp": 0, "skip_intro": true
	})
	await _wait_frames(8)
	var t_e: Dictionary = arena.enemies[0]
	var hp_before: int = int(t_e["hp"])
	var had_disguise: bool = bool(t_e.get("disguise", false))
	var p4: HudPhase4Helper = hud.call("_ensure_p4") as HudPhase4Helper
	var tile_wp: Vector3 = arena.call("grid_to_world_3d", 1, 0)
	var tile_sp: Vector2 = arena.camera.unproject_position(tile_wp)
	p4.show_tile_tooltip_at(tile_sp)
	await _wait_frames(8)
	await _save_shot(sv, "02_battle_trojan_tooltip.png")
	p4.hide_tile_tooltip()
	arena.call("_damage_enemy", 0, 15)
	_record("P3", "Trojan disguise absorbs 1st normal hit", had_disguise and not bool(t_e.get("disguise", false)) and int(t_e["hp"]) == hp_before, "before=%d after=%d" % [hp_before, int(t_e["hp"])])

	# --- 3) Worm Clone & Backlog Growth ---
	hud.call("start_battle", {
		"id": "audit_worm_backlog", "area": "task", "name": "AUDIT // WORM & BACKLOG",
		"enemies": [["worm", 4, 0], ["backlog", 4, 2]],
		"traps": {}, "reward": "", "tokens": 0, "exp": 0, "skip_intro": true
	})
	await _wait_frames(6)
	var worm_e: Dictionary = arena.enemies[0]
	var back_e: Dictionary = arena.enemies[1]
	var b_hp0: int = int(back_e["max_hp"])
	var b_dmg0: int = int(back_e["dmg"])
	var sp2: ArenaEnemySpecials = arena.call("_ensure_enemy_specials") as ArenaEnemySpecials
	sp2.tick_enemy_specials(worm_e, 10.0)
	sp2.tick_enemy_specials(back_e, 10.0)
	var clone_ok: bool = arena.enemies.size() >= 3 and int(arena.enemies[2].get("clones_left", -1)) == 0
	_record("P3", "Worm clones once (clone has clones_left=0)", clone_ok, "enemies=%d" % arena.enemies.size())
	_record("P3", "Backlog grows HP & DMG over time", int(back_e["max_hp"]) > b_hp0 and int(back_e["dmg"]) > b_dmg0 and int(back_e.get("grow_stacks", 0)) >= 1, "hp=%d->%d dmg=%d->%d" % [b_hp0, int(back_e["max_hp"]), b_dmg0, int(back_e["dmg"])])

	# --- 4) Lacuna Memory Voids + Dismissed + Retreat at Half + Shot 03 ---
	hud.call("start_battle", {
		"id": "audit_lacuna", "area": "memory", "name": "AUDIT // LACUNA",
		"enemies": [["lacuna", 4, 1]], "retreat_at_half": true,
		"traps": {}, "reward": "", "tokens": 0, "exp": 0, "boss": true, "skip_intro": true
	})
	await _wait_frames(6)
	var lac_e: Dictionary = arena.enemies[0]
	var sp3: ArenaEnemySpecials = arena.call("_ensure_enemy_specials") as ArenaEnemySpecials
	sp3.tick_enemy_specials(lac_e, 16.0)
	var void_cnt: int = 0
	for r in range(int(arena.rows)):
		for c in range(int(arena.lanes)):
			if str(arena.panel_nodes[r][c].get("state", "")) == "void":
				void_cnt += 1
	# Also place 1 visual void on player side for clear screenshot check
	arena.call("set_panel_state", 1, 0, "void")
	await _wait_frames(8)
	await _save_shot(sv, "03_battle_lacuna_void.png")
	var dis_set: bool = bool(arena.dismissed_debuff_active)
	arena.compute_pct = 100.0
	arena.call("cast_prompt", "Cannon")
	var fizzled_ok: bool = dis_set and not bool(arena.dismissed_debuff_active)
	_record("P3", "Lacuna Memory Voids & Dismissed fizzle", void_cnt >= 1 and fizzled_ok, "voids=%d dismissed=%s cleared=%s" % [void_cnt, str(dis_set), str(not bool(arena.dismissed_debuff_active))])

	lac_e["hp"] = int(float(lac_e["max_hp"]) * 0.45)
	arena.call("_damage_enemy", 0, 10)
	_record("P3", "Lacuna retreat_at_half exits cleanly", not bool(arena.is_battle_active), "active=%s" % str(arena.is_battle_active))

	# --- 5) Knockback, Invaded Turf, Wall Slam, Agent Traits, PET Overdrive ---
	hud.call("start_battle", {
		"id": "audit_kb", "area": "task", "name": "AUDIT // KNOCKBACK & TRAITS",
		"enemies": [["tank", 3, 1], ["blob", 5, 2]],
		"traps": {}, "reward": "", "tokens": 0, "exp": 0, "skip_intro": true
	})
	await _wait_frames(6)
	arena.call("knockback_enemy", 0, 1)
	var kb_ok: bool = int(arena.enemies[0]["row"]) == 4 and str(arena.panel_nodes[3][1].get("state", "")) == "invaded"
	_record("P4", "Knockback pushes enemy & claims invaded turf", kb_ok, "row=%d tile=%s" % [int(arena.enemies[0]["row"]), str(arena.panel_nodes[3][1].get("state", ""))])

	var blob_hp0: int = int(arena.enemies[1]["hp"])
	arena.call("knockback_enemy", 1, 1)
	_record("P4", "Back-wall knockback triggers Wall Slam", int(arena.enemies[1]["hp"]) < blob_hp0, "hp=%d->%d" % [blob_hp0, int(arena.enemies[1]["hp"])])

	# Irene shot timestamp
	Global.set_character_id("irene")
	arena.call("_fire_irene_quickshot")
	_record("P4", "Irene Run-and-Gun shot timestamp armed", int(arena._irene_last_shot_ms) > 0)

	# Sera 6-card hand + Chess Trap
	Global.set_character_id("sera")
	hud.current_hand.clear()
	hud._battle_deck_queue = ["Cannon", "Spread", "Barrier", "Heal", "Jump", "Sword"]
	hud.call("_prune_depleted_hand_and_refill")
	arena.call("_ensure_kits").call("trigger_sera_chess_trap")
	var has_ct: bool = false
	for r in range(int(arena.rows)):
		for c in range(int(arena.lanes)):
			if str(arena.panel_nodes[r][c].get("state", "")) == "chess_trap":
				has_ct = true
	_record("P4", "Sera 6-card hand preview & Chess Trap", hud.current_hand.size() == 6 and has_ct, "hand=%d chess_trap=%s" % [hud.current_hand.size(), str(has_ct)])

	# Rook Parry Shockwave
	Global.set_character_id("rook")
	arena.enemies[0]["row"] = int(arena.enemy_min_row)
	var r_hp0: int = int(arena.enemies[0]["hp"])
	arena.call("_ensure_kits").call("trigger_rook_parry_shockwave")
	_record("P4", "Rook Parry Shockwave hits & pushes front row", int(arena.enemies[0]["hp"]) < r_hp0 and int(arena.enemies[0]["row"]) > int(arena.enemy_min_row), "hp=%d->%d row=%d" % [r_hp0, int(arena.enemies[0]["hp"]), int(arena.enemies[0]["row"])])

	# PET Daily Synapse Settle + Pulse Overdrive
	Global.sync_rate = 94.0
	Global.p2["last_synapse_day"] = "2000-01-01"
	PetOrganizerService.ensure_daily_quests(Global)
	_record("P4", "Daily Synapse gently settles to 65%", is_equal_approx(float(Global.sync_rate), 65.0), "sync=%.1f" % float(Global.sync_rate))

	arena.compute_pct = 15.0
	arena.prompt_lock_timer = 3.0
	Global.p2["charges"] = 2
	var od_ok: bool = bool(arena.call("trigger_pulse_overdrive"))
	_record("P4", "Pulse Overdrive fills CMP 100%, clears lock, spends charge", od_ok and is_equal_approx(float(arena.compute_pct), 100.0) and is_equal_approx(float(arena.prompt_lock_timer), 0.0) and int(Global.p2["charges"]) == 1)

	# --- 6) Practice Room Pause Card + Shot 04 ---
	hud.call("start_battle", GridSandboxController.build_agent_trial_config())
	await _wait_frames(8)
	hud.call("open_pause_menu")
	await _wait_frames(8)
	var pa_card: Node = hud.get_node_or_null("PauseOverlay/Center/PauseCard/Margin/VBox/PauseAgentCard")
	var ret_btn: Button = hud.btn_pause_retreat as Button
	_record("P4", "Practice Room Pause Agent Card & LOCK IN button", pa_card != null and ret_btn != null and "LOCK IN" in ret_btn.text, "card=%s btn='%s'" % [str(pa_card != null), ret_btn.text if ret_btn else ""])
	await _save_shot(sv, "04_pause_practice_room.png")

	# --- 7) Battle Audit Passes A-C + Option A + 5 Token Sinks ---
	_record("BA", "Boss HP re-curved (GK=560, Lacuna=1350)", int(VirusDatabase.get_virus("gatekeeper").get("hp", 0)) == 560 and int(VirusDatabase.get_virus("lacuna").get("hp", 0)) == 1350, "gk=%d lac=%d" % [int(VirusDatabase.get_virus("gatekeeper").get("hp", 0)), int(VirusDatabase.get_virus("lacuna").get("hp", 0))])

	# Dynamic lanes: 3 for standard 1-3 virus fight; 4 for Boss fight
	hud.call("start_battle", {
		"id": "audit_lanes_3", "area": "task", "name": "AUDIT // 3 LANES",
		"enemies": [["drone", 4, 1], ["blob", 5, 2]],
		"traps": {}, "reward": "", "tokens": 0, "exp": 0, "skip_intro": true
	})
	await _wait_frames(6)
	var l_norm: int = int(arena.lanes)
	hud.call("start_battle", {
		"id": "audit_lanes_4", "area": "task", "name": "AUDIT // 4 LANES BOSS",
		"enemies": [["gatekeeper", 4, 1]],
		"traps": {}, "reward": "", "tokens": 0, "exp": 0, "boss": true, "skip_intro": true
	})
	await _wait_frames(6)
	var l_boss: int = int(arena.lanes)
	_record("BA", "Dynamic lane width (3 normal / 4 boss)", l_norm == 3 and l_boss == 4, "norm=%d boss=%d" % [l_norm, l_boss])

	# Option A: casting Prompts never deletes stock from Global.collection
	Global.collection["Cannon"] = 3
	hud.current_hand = ["Cannon", "Spread", "Heal", "Barrier", "Jump"]
	arena.compute_pct = 100.0
	hud.call("_on_slot_cast", 0)
	_record("BA", "Option A free deck recharge preserves collection stock", int(Global.collection.get("Cannon", 0)) == 3, "stock=%d" % int(Global.collection.get("Cannon", 0)))

	# Hold-to-auto-fire + 1-tile orthogonal move_hero_to + OrderBtn multi-touch
	arena.hero_row = 0
	arena.hero_col = 0
	arena.is_hero_moving = false
	arena.is_warp_slashing = false
	arena.call("move_hero_to", 2, 2)
	var step_dist: int = absi(int(arena.hero_row) - 0) + absi(int(arena.hero_col) - 0)
	var hit_order: Button = hud.call("_hit_battle_button", hud.btn_order.get_global_rect().get_center()) as Button
	arena.charge_gauge = 0.0
	arena.buster_cooldown_timer = 0.0
	arena.call("start_charging_buster")
	var held_on: bool = bool(arena._buster_held)
	arena.call("release_buster")
	_record("BA", "Hold-to-autofire, 1-tile tap step & OrderBtn multi-touch", held_on and step_dist == 1 and hit_order == hud.btn_order, "held=%s dist=%d hit_order=%s" % [str(held_on), step_dist, str(hit_order == hud.btn_order)])

	# Post-hit i-frames & Grace Block (-50% DMG)
	Global.hp = 100
	arena.hero_iframe_timer = 0.0
	arena.hero_barrier_timer = 0.0
	arena.hero_shield_active = false
	arena.hero_grace_block_timer = 0.0
	arena.call("_damage_hero", 20)
	var hp_after_1: int = int(Global.hp)
	arena.call("_damage_hero", 20)
	var iframe_ok: bool = (int(Global.hp) == hp_after_1) and float(arena.hero_iframe_timer) > 0.0
	arena.hero_iframe_timer = 0.0
	arena.active_telegraphs["0_0"] = {"row": int(arena.hero_row), "col": int(arena.hero_col), "time": 0.78, "max": 1.3, "damage": 20, "deals_damage": true, "owner_idx": 0}
	arena.guard_cooldown_timer = 0.0
	arena.call("trigger_guard")
	var grace_ok: bool = float(arena.hero_grace_block_timer) > 0.0
	arena.active_telegraphs.erase("0_0")
	_record("BA", "0.55s post-hit i-frames & -50% Grace Block", iframe_ok and grace_ok, "iframe=%s grace=%s" % [str(iframe_ok), str(grace_ok)])

	# All 5 Token Sinks + Ch1 Tutorial Copy
	Global.tokens = 2000
	var b_ok: bool = bool(TokenEconomyService.buy_booster("backup_patch").get("ok", false))
	Global.hp = 10
	arena.hero_iframe_timer = 0.0
	arena.hero_grace_block_timer = 0.0
	arena.call("_damage_hero", 99)
	var patch_saved: bool = int(Global.hp) > 0
	var sc_buy: bool = bool(TokenEconomyService.buy_scrap_offer(0).get("ok", false))
	var sc_reroll: bool = bool(TokenEconomyService.reroll_scrap_offers().get("ok", false))
	var ram0: int = ModService.get_max_ram_kb()
	var ram_buy: bool = bool(TokenEconomyService.buy_ram_chip().get("ok", false))
	var ram1: int = ModService.get_max_ram_kb()
	ModService.buy_mod("vital_patch")
	var tune_ok: bool = bool(TokenEconomyService.tune_mod_perk("vital_patch").get("ok", false))
	var k_ok: bool = bool(TokenEconomyService.buy_keepsake("pixel_bonsai").get("ok", false))
	var t_ok: bool = bool(TokenEconomyService.buy_or_equip_buster_trail("lantern_gold").get("ok", false))
	Global.p2["story_chapter"] = 2
	var raid_res: Dictionary = TokenEconomyService.start_raid_contract("raid_gatekeeper_ex")
	var ch1_txt: String = str(DialogueManager.get_lines("ch1_3_loadout_explain")[1].get("text", ""))
	var tut_updated: bool = ("FREE" in ch1_txt)
	_record("BA", "All 5 Token Sinks + Backup Patch save + Ch1 tutorial text", b_ok and patch_saved and sc_buy and sc_reroll and ram_buy and ram1 == ram0 + 8 and tune_ok and k_ok and t_ok and bool(raid_res.get("ok", false)) and tut_updated, "patch=%s ram=%d->%d raid=%s ch1=%s" % [str(patch_saved), ram0, ram1, str(raid_res.get("ok", false)), str(tut_updated)])

	# Shot 10: TokenGuideModal visual check
	var sv_tg: SubViewport = _make_vp()
	var tg: TokenGuideModal = TokenGuideModal.new()
	sv_tg.add_child(tg)
	tg.open_modal()
	await _wait_frames(10)
	await _save_shot(sv_tg, "10_token_guide_modal.png")
	sv_tg.queue_free()
	await _wait_frames(2)

	sv.queue_free()
	await _wait_frames(2)

# ---------------------------------------------------------------------------
# UI SCREEN SHOTS (Think Mode + Shop Upgrade)
# ---------------------------------------------------------------------------
func _test_ui_screens() -> void:
	# Shot 05: OrderDrawer (Think Mode) with Sera's 6-card hand + helper
	Global.set_character_id("sera")
	Global.battle_helper_enabled = true
	var sv1: SubViewport = _make_vp()
	var od_scene: PackedScene = load("res://scenes/battle/order_drawer.tscn")
	var od: Control = od_scene.instantiate() as Control
	sv1.add_child(od)
	od.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _wait_frames(4)
	od.call("open", ["Cannon", "Spread", "Breaker", "Barrier", "Heal", "Jump"])
	await _wait_frames(12)
	await _save_shot(sv1, "05_think_mode_sera.png")
	sv1.queue_free()
	await _wait_frames(2)

	# Shot 06: ShopTab UPGRADE tab (Mk I -> Mk III)
	var sv2: SubViewport = _make_vp()
	var sh_scene: PackedScene = load("res://scenes/tabs/shop_tab.tscn")
	var sh: Control = sh_scene.instantiate() as Control
	sv2.add_child(sh)
	sh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _wait_frames(4)
	sh.call("_switch_view", "upgrade")
	await _wait_frames(12)
	await _save_shot(sv2, "06_shop_upgrade_tab.png")
	sv2.queue_free()
	await _wait_frames(2)

# ---------------------------------------------------------------------------
# PHASE 5 NET MAP, DMZ, UNDERNET ALLEY & BOUNTIES
# ---------------------------------------------------------------------------
func _test_phase5_net() -> void:
	Global.p2["ch1_stage"] = "done"
	Global.p2["story_chapter"] = 2
	Global.p2["ch2_2_sentinel_briefed"] = true
	Global.p2["ch2_dmz_cleared"] = []
	Global.p2["dmz_east_barrier_open"] = false
	Global.p2["net_hidden_caches_found"] = []
	Global.p2["net_bounties"] = {}
	ModService.grant_pass("undernet_pass")

	var sv: SubViewport = _make_vp()
	var net_scene: PackedScene = load("res://scenes/tabs/net.tscn")
	var net_tab: Control = net_scene.instantiate() as Control
	sv.add_child(net_tab)
	net_tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _wait_frames(6)
	net_tab.call("refresh_net_tab")
	await _wait_frames(12)

	var fw_btn: NetNodeBtn = net_tab.call("get_node_button", "quarantine_firewall") as NetNodeBtn
	var dmz_btn: NetNodeBtn = net_tab.call("get_node_button", "net_dmz") as NetNodeBtn
	var arch_btn: NetNodeBtn = net_tab.call("get_node_button", "old_net_archive") as NetNodeBtn
	var topo_ok: bool = fw_btn != null and dmz_btn != null and arch_btn != null and dmz_btn.is_unlocked() and not arch_btn.is_unlocked()
	_record("P5", "Node Map has DMZ unlocked & Archive 01 parked", topo_ok, "fw=%s dmz=%s arch_locked=%s" % [str(fw_btn != null), str(dmz_btn != null and dmz_btn.is_unlocked()), str(arch_btn != null and not arch_btn.is_unlocked())])
	await _save_shot(sv, "07_net_node_map.png")

	# Enter rebuilt DMZ
	net_tab.call("enter_node", "net_dmz")
	await _wait_frames(14)
	var z_dmz: Node = net_tab._active_zone
	var dmz_ok: bool = z_dmz != null and z_dmz.get_node_or_null("DmzCentralSpine") != null and z_dmz.get_node_or_null("DmzConduitDais") != null and z_dmz.get_node_or_null("DmzWestCrater") != null and z_dmz.get_node_or_null("DmzEastRidge") != null and z_dmz.get_node_or_null("DmzWestLaserPulse") != null and z_dmz.get_node_or_null("HiddenCache_hc_dmz_west_crater") != null and z_dmz.get_node_or_null("HiddenCache_hc_dmz_east_ridge") != null
	_record("P5", "Rebuilt DMZ 4 decks, laser & 2 hidden caches", dmz_ok)
	await _save_shot(sv, "08_net_dmz_3d.png")

	# Flip DMZ relay switch & check barrier opens
	z_dmz.call("on_interact", "dmz_relay_switch")
	_record("P5", "DMZ Relay Switch opens East Supply Ridge", bool(Global.p2.get("dmz_east_barrier_open", false)))

	# Post-2.2 respawning patrols
	Global.p2["ch2_dmz_cleared"] = ["dmz_pack_1", "dmz_pack_2", "dmz_pack_3"]
	net_tab.call("enter_node", "net_dmz")
	await _wait_frames(6)
	var z_dmz2: Node = net_tab._active_zone
	var has_respawns: bool = z_dmz2.get_node_or_null("Virus_dmz_patrol_west") != null and z_dmz2.get_node_or_null("Virus_dmz_patrol_center") != null and z_dmz2.get_node_or_null("Virus_dmz_patrol_east") != null
	_record("P5", "DMZ spawns 3 respawning patrols after Ch 2.2", has_respawns)

	# Enter enriched Undernet Alley
	net_tab.call("enter_node", "net_undernet_alley")
	await _wait_frames(14)
	var z_un: Node = net_tab._active_zone
	var un_ok: bool = z_un != null and z_un.get_node_or_null("AlleyCentral") != null and z_un.get_node_or_null("NoirTerrace") != null and z_un.get_node_or_null("AlleyWestSump") != null and z_un.get_node_or_null("AlleyEastCatwalk") != null and z_un.get_node_or_null("AlleyWestLaserPulse") != null and z_un.get_node_or_null("HiddenCache_hc_undernet_west_sump") != null and z_un.get_node_or_null("HiddenCache_hc_undernet_east_catwalk") != null
	_record("P5", "Enriched Undernet Alley 4 decks, laser & 2 hidden caches", un_ok)
	await _save_shot(sv, "09_net_undernet_alley_3d.png")

	# Bounties awarding upgrade materials
	var ec0: int = PromptUpgradeService.get_material_count("echo_core")
	var vp0: int = PromptUpgradeService.get_material_count("void_prism")
	NetBountyService.record_zone_win("net_dmz")
	NetBountyService.record_zone_win("net_dmz")
	var c_dmz: Dictionary = NetBountyService.claim_contract("bounty_dmz")
	NetBountyService.record_zone_win("net_undernet_alley")
	NetBountyService.record_zone_win("net_undernet_alley")
	var c_un: Dictionary = NetBountyService.claim_contract("bounty_undernet")
	var ec1: int = PromptUpgradeService.get_material_count("echo_core")
	var vp1: int = PromptUpgradeService.get_material_count("void_prism")
	_record("P5", "DMZ & Undernet Bounties award Echo Core + Void Prism", bool(c_dmz.get("ok", false)) and bool(c_un.get("ok", false)) and ec1 == ec0 + 2 and vp1 == vp0 + 2, "echo=%d->%d prism=%d->%d" % [ec0, ec1, vp0, vp1])

	sv.queue_free()
	await _wait_frames(2)
