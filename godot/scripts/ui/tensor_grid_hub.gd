extends Control

signal start_battle_requested(fight_config: Dictionary)
signal open_sector_nav_requested
signal open_agent_stats_requested
signal open_enemy_library_requested
signal open_loadout_requested
signal open_shop_requested
signal open_story_requested
signal open_story_chapter_requested(chapter_id: int)
signal go_to_desk_requested
signal open_deep_scan_requested
signal open_net_requested
signal open_net_node_requested(node_id: String)
signal start_story_sector_requested(wave_idx: int)

const CHAPTER_BTN_SCENE: PackedScene = preload("res://scenes/ui/components/grid_chapter_btn.tscn")
const SUBCHAPTER_BTN_SCENE: PackedScene = preload("res://scenes/ui/components/grid_subchapter_btn.tscn")
const LOADOUT_MINI_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/grid_loadout_mini_card.tscn")
const COOP_BOSS_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/grid_coop_boss_card.tscn")
const GridChapterBtnScript = preload("res://scripts/ui/components/grid_chapter_btn.gd")
const GridSubchapterBtnScript = preload("res://scripts/ui/components/grid_subchapter_btn.gd")
const GridLoadoutMiniCardScript = preload("res://scripts/ui/components/grid_loadout_mini_card.gd")
const GridCoopBossCardScript = preload("res://scripts/ui/components/grid_coop_boss_card.gd")
const GridSandboxOptionRowScript = preload("res://scripts/ui/components/grid_sandbox_option_row.gd")
const STORY_ROADMAP_SCRIPT = preload("res://scripts/ui/components/story_roadmap_view.gd")

@onready var banner_title: Label = %Title
@onready var banner_desc: Label = %Desc
@onready var banner_reqs: Label = %StoryReqs
@onready var story_btn: Button = %StoryBtn
@onready var port_in_btn: Button = %PortInBtn
@onready var daily_btn: Button = %DailyBtn
@onready var daily_hard_btn: Button = %DailyHardBtn
@onready var sandbox_btn: Button = %SandboxBtn
@onready var tutorial_btn: Button = %TutorialBtn
@onready var enemy_library_btn: Button = %EnemyLibraryBtn
@onready var loadout_row: HBoxContainer = %PromptRow
@onready var loadout_name_lbl: Label = %NameLabel
@onready var edit_loadout_btn: Button = %EditBtn
@onready var shop_shortcut_btn: Button = %ShopShortcutBtn
@onready var deep_scan_btn: Button = %DeepScanBtn

@onready var _story_banner: PanelContainer = %StoryBanner
@onready var _loadout_card: PanelContainer = %LoadoutCard
@onready var _modes_header: Label = %ModesHeader
@onready var _mode_grid: GridContainer = %ModeGrid
@onready var _vitals_banner: Button = %HubVitalsBanner
@onready var _chapter_row: HBoxContainer = %ChapterReplayRow
@onready var _subchapter_grid: GridContainer = %SubchapterGrid
@onready var _s_rank_lbl: Label = %SRankProgress
@onready var _patrol_gatekeeper_btn: Button = %GatekeeperPatrolBtn
@onready var _coop_raid_btn: Button = %CoopRaidBtn
@onready var _sector_scan_btn: Button = %SectorScanSweepBtn

@onready var _story_tab_btn: Button = %StoryTabBtn
@onready var _patrol_tab_btn: Button = %PatrolTabBtn
@onready var _modes_tab_btn: Button = %ModesTabBtn

@onready var _coop_overlay: PanelContainer = %CoopBossSelectOverlay
@onready var _coop_close_btn: Button = %CloseBtn
@onready var _coop_boss_list: VBoxContainer = %BossList

@onready var _celebration_overlay: PanelContainer = %ChapterCompleteOverlay
@onready var _celebration_title: Label = %CelebrationTitle
@onready var _celebration_desc: Label = %CelebrationDesc
@onready var _celebration_btn: Button = %ContinueBtn

@onready var _sb_overlay: Control = %SandboxSetupOverlay
@onready var _sb_enemy1_row: GridSandboxOptionRowScript = %Enemy1Row
@onready var _sb_enemy2_row: GridSandboxOptionRowScript = %Enemy2Row
@onready var _sb_enemy3_row: GridSandboxOptionRowScript = %Enemy3Row
@onready var _sb_lanes_row: GridSandboxOptionRowScript = %LanesRow
@onready var _sb_rows_row: GridSandboxOptionRowScript = %RowsRow
@onready var _sb_diff_row: GridSandboxOptionRowScript = %DiffRow
@onready var _sb_cancel_btn: Button = %CancelBtn
@onready var _sb_start_btn: Button = %StartBtn

var _selected_story_chapter: int = 1
var _last_synced_chapter: int = -1
var _hub_tab: String = "story"
var _hub_tab_btns: Dictionary = {}
var _sandbox_ctrl: GridSandboxController = null
var _roadmap_view: StoryRoadmapView = null
var _booster_strip: PanelContainer = null
var _booster_btns: Dictionary = {}

func _ensure_sandbox_ctrl() -> GridSandboxController:
	if _sandbox_ctrl == null:
		_sandbox_ctrl = GridSandboxController.new(self)
	return _sandbox_ctrl

func _ready() -> void:
	# Port In (sector map) is disabled: battle modes are Story, Scan and Battle Simulation.
	port_in_btn.disabled = true

	daily_btn.pressed.connect(_on_daily_pressed)
	daily_hard_btn.pressed.connect(_on_daily_hard_pressed)
	sandbox_btn.pressed.connect(_on_sandbox_pressed)
	tutorial_btn.pressed.connect(_on_tutorial_pressed)
	edit_loadout_btn.pressed.connect(func(): open_loadout_requested.emit())
	shop_shortcut_btn.pressed.connect(func():
		SoundManager.play_confirm()
		open_shop_requested.emit()
	)
	story_btn.pressed.connect(_on_story_btn_pressed)
	deep_scan_btn.pressed.connect(func():
		SoundManager.play_confirm()
		open_deep_scan_requested.emit()
	)
	enemy_library_btn.pressed.connect(func():
		SoundManager.play_confirm()
		open_enemy_library_requested.emit()
	)
	_vitals_banner.pressed.connect(func():
		if not Global.can_afford_port_in():
			SoundManager.play_confirm()
			go_to_desk_requested.emit()
	)
	_patrol_gatekeeper_btn.pressed.connect(func():
		var gk_ok := StoryManager.get_chapter() >= 2 or Global.wave_records.has("0")
		if not gk_ok:
			SoundManager.play_cancel()
			UIManager.show_toast("⊘ Defeat the Gatekeeper in Subchapter 1.6 to unlock farming.")
			return
		SoundManager.play_confirm()
		_launch_gatekeeper_miniboss(true)
	)
	_coop_raid_btn.pressed.connect(func():
		SoundManager.play_confirm()
		_open_coop_boss_select()
	)
	_sector_scan_btn.pressed.connect(_on_sector_scan_sweep_pressed)

	_hub_tab_btns = {
		"story": _story_tab_btn,
		"patrol": _patrol_tab_btn,
		"modes": _modes_tab_btn
	}
	for tid in _hub_tab_btns.keys():
		var t_key: String = str(tid)
		var b: Button = _hub_tab_btns[tid]
		b.pressed.connect(func():
			if t_key == "patrol" and not _is_patrol_tab_unlocked():
				SoundManager.play_cancel()
				UIManager.show_toast("⊘ Daily Patrols unlock during Subchapter 1.4 (Reach Level 4).")
				return
			SoundManager.play_select()
			_hub_tab = t_key
			_apply_hub_tab()
		)

	_coop_close_btn.pressed.connect(func():
		SoundManager.play_cancel()
		_coop_overlay.visible = false
	)
	_celebration_btn.pressed.connect(func():
		SoundManager.play_confirm()
		_celebration_overlay.visible = false
	)
	_sb_cancel_btn.pressed.connect(func():
		SoundManager.play_cancel()
		_sb_overlay.visible = false
	)
	_sb_start_btn.pressed.connect(_on_sandbox_start_pressed)
	_ensure_roadmap_view()
	if not QuestManager.quest_changed.is_connected(_on_roadmap_state_changed):
		QuestManager.quest_changed.connect(_on_roadmap_state_changed)
	if not QuestManager.clearance_changed.is_connected(_on_roadmap_clearance_changed):
		QuestManager.clearance_changed.connect(_on_roadmap_clearance_changed)
	if not StoryManager.subchapter_cleared.is_connected(_on_roadmap_sub_cleared):
		StoryManager.subchapter_cleared.connect(_on_roadmap_sub_cleared)

	refresh_hub()
	if OS.is_debug_build():
		_start_autotest_poll()

func _target_wave_for_chapter(ch: int) -> int:
	if not StoryManager.is_chapter_released(ch):
		return -1
	return -1

func _on_story_btn_pressed() -> void:
	SoundManager.play_confirm()
	var active_ch := int(Global.p2.get("story_chapter", 1))
	if active_ch >= 2 and not StoryManager.is_net_tour_done():
		open_net_node_requested.emit("net_2_0_home")
		return
	var target_ch := _selected_story_chapter
	if not StoryManager.is_chapter_released(target_ch):
		SoundManager.play_cancel()
		return
	if target_ch < active_ch:
		open_story_chapter_requested.emit(target_ch)
		return
	if target_ch == 1:
		var st := Global.get_ch1_stage()
		if st in ["1.1_boot", "1.2_scan", "1.2_worm"]:
			open_deep_scan_requested.emit()
			return
		elif st == "1.3_loadout":
			open_loadout_requested.emit()
			return
		elif st == "1.4_levelup":
			open_deep_scan_requested.emit()
			return
		elif st == "1.3_breach":
			start_story_sector_requested.emit(0)
			return
	else:
		var active_sub := StoryManager.get_active_subchapter(target_ch)
		if StoryManager.get_subchapter_lock_reason(target_ch, active_sub) != "":
			open_net_node_requested.emit("net_2_0_home")
			return
		if _launch_data_subchapter(target_ch, active_sub, false):
			return
		var tw := _target_wave_for_chapter(target_ch)
		if tw >= 0:
			start_story_sector_requested.emit(tw)
			return
	open_story_chapter_requested.emit(target_ch)

func refresh_hub() -> void:
	var active_ch := int(Global.p2.get("story_chapter", 1))
	var effective_unlocked := mini(active_ch, StoryManager.MAX_RELEASED_CHAPTER)
	if _last_synced_chapter != active_ch:
		_last_synced_chapter = active_ch
		_selected_story_chapter = maxi(1, effective_unlocked)
	elif _selected_story_chapter > effective_unlocked or _selected_story_chapter < 1:
		_selected_story_chapter = maxi(1, effective_unlocked)

	_refresh_story_banner(active_ch, _selected_story_chapter)
	if _vitals_banner:
		var stake := Global.get_port_in_stake()
		var sync_str := "+15% ⚡" if Global.sync_rate >= 80.0 else ("-15% ▲" if Global.sync_rate < 50.0 else "NORMAL")
		if Global.can_afford_port_in():
			_vitals_banner.text = "PET HP: %d/%d (Stake -%d)  ·  SYNAPSE: %d%% (%s)" % [Global.pet_hp, Global.max_hp, stake, int(Global.sync_rate), sync_str]
			_vitals_banner.modulate = Color(0.75, 0.92, 1.0)
		else:
			_vitals_banner.text = "▲ LOW PET HP (%d/%d) — TAP HERE TO FEED SNACK ON DESK" % [Global.pet_hp, Global.max_hp]
			_vitals_banner.modulate = Color(1.0, 0.55, 0.35)
	_ensure_deep_scan_button()
	_refresh_daily_patrol_buttons()
	_refresh_chapter_replay_row(active_ch)
	_refresh_loadout_display()
	_ensure_booster_strip()
	_refresh_booster_strip()

func _ensure_booster_strip() -> void:
	if _booster_strip != null or _loadout_card == null or _loadout_card.get_parent() == null:
		return
	var host: Node = _loadout_card.get_parent()
	_booster_strip = PanelContainer.new()
	_booster_strip.name = "OverclockBoosterStrip"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.145, 0.153, 0.220, 0.96)
	sb.border_color = Color(0.941, 0.678, 0.302, 0.78)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 7.0
	_booster_strip.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	_booster_strip.add_child(vb)
	var hdr := Label.new()
	hdr.text = "⚡ OVERCLOCK BOOSTERS (NEXT FIGHT · CH 1+)"
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.add_theme_color_override("font_color", Color(0.941, 0.678, 0.302))
	vb.add_child(hdr)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)
	for bid in TokenEconomyService.OVERCLOCK_ORDER:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 10)
		var cap_bid: String = bid
		btn.pressed.connect(func():
			var res: Dictionary = TokenEconomyService.buy_booster(cap_bid)
			if bool(res.get("ok", false)):
				SoundManager.play_confirm()
				UIManager.show_toast("⚡ " + str(res.get("msg", "Armed!")))
			else:
				SoundManager.play_cancel()
				UIManager.show_toast(str(res.get("msg", "")))
			_refresh_booster_strip()
		)
		row.add_child(btn)
		_booster_btns[bid] = btn
	host.add_child(_booster_strip)
	host.move_child(_booster_strip, _loadout_card.get_index() + 1)

func _refresh_booster_strip() -> void:
	if _booster_strip == null:
		return
	for bid in TokenEconomyService.OVERCLOCK_ORDER:
		var btn: Button = _booster_btns.get(bid, null) as Button
		if btn == null:
			continue
		var bdef: Dictionary = TokenEconomyService.OVERCLOCK_BOOSTERS[bid] as Dictionary
		var active: bool = TokenEconomyService.has_booster(bid)
		var cost: int = int(bdef.get("cost", 35))
		var short_nm: String = str(bdef.get("short", bid))
		if active:
			btn.text = "%s\nACTIVE ✓" % short_nm
			btn.disabled = true
			btn.modulate = Color(0.55, 1.15, 0.78)
		else:
			btn.text = "%s\n%d Tk" % [short_nm, cost]
			btn.disabled = (Global.tokens < cost)
			btn.modulate = Color.WHITE

func _refresh_daily_patrol_buttons() -> void:
	if daily_btn:
		daily_btn.text = GridPatrolModes.format_daily_button_text(false)
		daily_btn.modulate = Color(0.68, 0.90, 0.78) if GridPatrolModes.daily_claimed_today() else Color.WHITE
	if daily_hard_btn:
		daily_hard_btn.text = GridPatrolModes.format_daily_button_text(true)
		daily_hard_btn.modulate = Color(0.68, 0.90, 0.78) if GridPatrolModes.daily_hard_claimed_today() else Color.WHITE

func _refresh_story_banner(active_ch: int, display_ch: int) -> void:
	if active_ch >= 2 and not StoryManager.is_net_tour_done():
		banner_title.text = "STORY // CH 1.6 COMPLETE — TOUR NET 2.0"
		banner_desc.text = "The Gatekeeper virus is gone and your PULSE app is online! Join IRIS inside Net 2.0 for your plaza tour and investigate what happened."
		banner_reqs.text = "Objective: Complete IRIS's Net 2.0 Home Base tour"
		if story_btn:
			story_btn.disabled = false
			story_btn.text = "◎ JACK INTO NET 2.0 (TOUR WITH IRIS)"
		return

	if not StoryManager.is_chapter_released(active_ch) and display_ch >= StoryManager.MAX_RELEASED_CHAPTER:
		var max_ch := StoryManager.MAX_RELEASED_CHAPTER
		banner_title.text = "STORY // CHAPTER %d COMPLETE" % max_ch
		banner_desc.text = "Chapter %d is currently in development! Replay cleared subchapters for S-Ranks or farm Gatekeeper in Daily Patrol." % (max_ch + 1)
		banner_reqs.text = "Status: Chapter %d locked until story release." % (max_ch + 1)
		if story_btn:
			story_btn.text = "⊘ CHAPTER %d COMING SOON" % (max_ch + 1)
			story_btn.disabled = true
		return

	var ch_def: Dictionary = StoryManager.get_chapter_def(display_ch)
	if display_ch < active_ch:
		banner_title.text = "STORY // CH %d: %s (CLEARED)" % [display_ch, str(ch_def.get("title", "CHAPTER %d" % display_ch))]
		banner_desc.text = str(ch_def.get("desc", ""))
		banner_reqs.text = "Status: Cleared — Tap LOG on any milestone below to review what happened."
		if story_btn:
			story_btn.disabled = true
			story_btn.text = "✓ CHAPTER %d COMPLETE (SEE LOG)" % display_ch
		return

	if display_ch == 2 and int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= StoryManager.MAX_RELEASED_CH2_SUB:
		banner_title.text = "STORY // CH 2 ACT I COMPLETE"
		banner_desc.text = "Noir's meetup is set! Explore Net 2.0 Side Quests, Bounties, and Hex's Mod Forge while Subchapters 2.6–2.10 are in development."
		banner_reqs.text = "Status: Subchapter 2.6+ coming in the next story update."
		if story_btn:
			story_btn.disabled = true
			story_btn.text = "⊘ CH 2.6+ COMING SOON"
		return

	banner_title.text = "STORY // CH %d: %s" % [display_ch, str(ch_def.get("title", "CHAPTER %d" % display_ch))]
	banner_desc.text = str(ch_def.get("desc", ""))
	banner_reqs.text = "Objective: %s" % str(ch_def.get("objective", ""))

	if display_ch == 1:
		var st := Global.get_ch1_stage()
		if st == "1.1_boot":
			banner_title.text = "STORY // CH 1.1: FIRST BOOT"
			banner_desc.text = "Clear the calibration Trojan to initialize your PULSE Desk."
		elif st in ["1.2_scan", "1.2_worm"]:
			banner_title.text = "STORY // CH 1.2: APP CORE ANOMALY"
			banner_desc.text = "External Net blocked. Tap SCAN CORE! below to sweep the App Core and find the Worm."
			banner_reqs.text = "Objective: Run SCAN CORE! in the Tensor Grid"
		elif st == "1.3_loadout":
			banner_title.text = "STORY // CH 1.3: BATTLE PROMPTS"
			banner_desc.text = "Open AGENT > LOADOUTS to check your Battle Prompts and inspect Loadout #1."
			banner_reqs.text = "Objective: Inspect Loadout #1 in AGENT > LOADOUTS"
		elif st == "1.4_levelup":
			banner_title.text = "STORY // CH 1.4 PREP: POWER UP"
			banner_desc.text = "IRIS is scanning why the Net is unreachable. Reach Level %d via Daily Quests & Deep Scan!" % Global.STORY_GATE_LEVEL
			banner_reqs.text = "Objective: Reach Level %d (now Lv %d) to unlock Subchapter 1.4." % [Global.STORY_GATE_LEVEL, Global.level]
		elif st == "1.3_breach":
			if not bool(Global.p2.get("ch1_4_cleared", false)):
				banner_title.text = "STORY // CH 1.4: GRID BONUSES & HAZARDS"
				banner_desc.text = "Level %d reached! Learn Bonus & Hazard panels in the Tensor Grid arena." % Global.STORY_GATE_LEVEL
				banner_reqs.text = "Objective: Clear the Subchapter 1.4 Grid Tile Trial"
			elif not bool(Global.p2.get("ch1_5_cleared", false)):
				banner_title.text = "STORY // CH 1.5: STATS & ELEMENTS TRIAL"
				banner_desc.text = "Test your upgrades against Rootkit & Keylogger in an elemental tile arena."
				banner_reqs.text = "Objective: Clear the Subchapter 1.5 Elemental Trial"
			else:
				banner_title.text = "STORY // CH 1.6: GATEKEEPER VIRUS"
				banner_desc.text = "Elemental Trial cleared! Defeat the Gatekeeper virus blocking your PULSE app to open the external Net."
				banner_reqs.text = "Objective: Defeat the Gatekeeper virus"
	if story_btn:
		story_btn.disabled = false
		story_btn.text = "▶ PLAY CHAPTER %d BRIEFING" % display_ch
		if display_ch == 1:
			var st := Global.get_ch1_stage()
			if st in ["1.2_scan", "1.2_worm"]:
				story_btn.text = "◎ SCAN CORE!"
			elif st == "1.3_loadout":
				story_btn.text = "≡ OPEN AGENT LOADOUTS"
			elif st == "1.3_breach":
				if not bool(Global.p2.get("ch1_4_cleared", false)):
					if Global.has_method("is_ch1_4_stats_alloc_required") and Global.is_ch1_4_stats_alloc_required():
						story_btn.text = "★ ALLOCATE STAT POINTS (AGENT > STATS) ➔"
					else:
						story_btn.text = "◆ START CH 1.4: GRID TILES"
				elif not bool(Global.p2.get("ch1_5_cleared", false)):
					story_btn.text = "◆ START CH 1.5: ELEMENTS TRIAL"
				else:
					story_btn.text = "◆ START CH 1.6: GATEKEEPER"
			elif st == "1.4_levelup":
				story_btn.text = "★ LEVEL UP: LV %d / %d (DEEP SCAN)" % [Global.level, Global.STORY_GATE_LEVEL]
		else:
			var active_sub := StoryManager.get_active_subchapter(display_ch)
			var sub_def := StoryManager.get_subchapter_def(display_ch, active_sub)
			var lock_reason := StoryManager.get_subchapter_lock_reason(display_ch, active_sub)
			if not sub_def.is_empty():
				if str(sub_def.get("title", "")) != "":
					banner_title.text = "STORY // CH %d.%d: %s" % [display_ch, active_sub, str(sub_def["title"]).to_upper()]
				if str(sub_def.get("desc", "")) != "":
					banner_desc.text = str(sub_def["desc"])
				if lock_reason != "":
					banner_reqs.text = lock_reason
					if "Level" in lock_reason:
						story_btn.text = "◎ TRAIN IN NET 2.0 (LV %d / 10)" % Global.level
					else:
						story_btn.text = "◎ EARN CLEARANCE IN NET 2.0 (%d/%d CP)" % [QuestManager.get_clearance_cp(), QuestManager.get_next_clearance_cp()]
					return
				if str(sub_def.get("objective", "")) != "":
					banner_reqs.text = "Objective: %s" % str(sub_def["objective"])
				if str(sub_def.get("cta_label", "")) != "":
					story_btn.text = str(sub_def["cta_label"])
					return
			story_btn.text = "▶ PLAY CHAPTER %d BRIEFING" % display_ch

func _ensure_deep_scan_button() -> void:
	if deep_scan_btn == null or not is_instance_valid(deep_scan_btn):
		return
	var is_scan_stage := (int(Global.p2.get("story_chapter", 1)) == 1 and Global.get_ch1_stage() in ["1.2_scan", "1.2_worm"])
	deep_scan_btn.text = "◎ SCAN CORE!" if is_scan_stage else "◎ DEEP SCAN"
	deep_scan_btn.modulate = Color(1.0, 0.90, 0.35) if is_scan_stage else Color.WHITE

const MAX_SCAN_SWEEPS: int = 3
const SCAN_REFRESH_SECONDS: int = 3600
const SCAN_ENEMY_POOL: Array[String] = ["spike", "drone", "trojan", "blotch", "adware", "snoozle"]

const SUBCHAPTER_NAMES: Array[String] = ["Boot", "Anomaly", "Prompts", "Grid/Hazard", "Stats/Elem", "Gatekeeper"]

func _refresh_chapter_replay_row(unlocked_ch: int) -> void:
	if not _chapter_row or not _subchapter_grid:
		return
	var effective_unlocked := mini(unlocked_ch, StoryManager.MAX_RELEASED_CHAPTER)
	if _selected_story_chapter > effective_unlocked:
		_selected_story_chapter = maxi(1, effective_unlocked)
	for c in _chapter_row.get_children():
		c.queue_free()
	for ci in range(1, 7):
		var c_idx: int = ci
		var is_unlocked := c_idx <= effective_unlocked
		var is_sel := c_idx == _selected_story_chapter
		var b: GridChapterBtnScript = CHAPTER_BTN_SCENE.instantiate() as GridChapterBtnScript
		_chapter_row.add_child(b)
		b.setup(c_idx, is_unlocked, is_sel)
		if is_unlocked:
			b.chapter_selected.connect(func(picked_ch: int):
				SoundManager.play_select()
				_selected_story_chapter = picked_ch
				_refresh_story_banner(unlocked_ch, _selected_story_chapter)
				_refresh_chapter_replay_row(unlocked_ch)
			)

	for c in _subchapter_grid.get_children():
		c.queue_free()
	_subchapter_grid.visible = false
	_s_rank_lbl.visible = false
	_ensure_roadmap_view()
	if _roadmap_view:
		_roadmap_view.visible = true
		_roadmap_view.render_chapter(_selected_story_chapter)

	_ensure_gatekeeper_patrol_button()
	_ensure_coop_raid_button()
	_apply_hub_tab()

func _ensure_roadmap_view() -> void:
	if _roadmap_view != null and is_instance_valid(_roadmap_view):
		return
	if _subchapter_grid == null:
		return
	var host_vbox := _subchapter_grid.get_parent()
	if host_vbox == null:
		return
	_roadmap_view = STORY_ROADMAP_SCRIPT.new() as StoryRoadmapView
	_roadmap_view.name = "StoryRoadmapView"
	host_vbox.add_child(_roadmap_view)
	host_vbox.move_child(_roadmap_view, _subchapter_grid.get_index())
	_roadmap_view.subchapter_activated.connect(func(ch: int, sub: int): _on_subchapter_pressed(ch, sub))
	_roadmap_view.subchapter_replay_requested.connect(func(ch: int, sub: int): _on_subchapter_replay_pressed(ch, sub))
	_roadmap_view.open_net_node_requested.connect(func(node_id: String): open_net_node_requested.emit(node_id))

func _on_roadmap_state_changed(_qid: String = "") -> void:
	if is_visible_in_tree() and _roadmap_view != null:
		_refresh_story_banner(int(Global.p2.get("story_chapter", 1)), _selected_story_chapter)
		_roadmap_view.render_chapter(_selected_story_chapter)

func _on_roadmap_clearance_changed(_lvl: int) -> void:
	_on_roadmap_state_changed()

func _on_roadmap_sub_cleared(_ch: int, _sub: int) -> void:
	_on_roadmap_state_changed()

func _launch_data_subchapter(ch: int, sub: int, is_cleared: bool) -> bool:
	var sub_def := StoryManager.get_subchapter_def(ch, sub)
	if sub_def.is_empty():
		return false
	var etype := str(sub_def.get("entry_type", ""))
	match etype:
		"net_zone":
			open_net_node_requested.emit(str(sub_def.get("net_node_id", "net_2_0_home")))
			return true
		"battle":
			var cfg: Dictionary = sub_def.get("battle_config", {})
			var r_cfg = sub_def.get("replay_config", {})
			if is_cleared and r_cfg is Dictionary and not (r_cfg as Dictionary).is_empty():
				cfg = r_cfg as Dictionary
			if cfg.is_empty():
				return false
			var out := cfg.duplicate(true)
			out["story_chapter"] = ch
			out["story_subchapter"] = sub
			if is_cleared:
				out["reward"] = ""
				out["tokens"] = 0
				out["exp"] = 0
				out["scrap"] = ""
				out["next_chapter"] = 0
				out["is_replay"] = true
			start_battle_requested.emit(out)
			return true
		"dialogue":
			var did := str(sub_def.get("dialogue_id", ""))
			if did != "":
				DialogueManager.play(did)
				return true
	return false

func _on_subchapter_replay_pressed(ch: int, sub: int) -> void:
	if ch == 1:
		match sub:
			1:
				start_battle_requested.emit({
					"id": "tutorial_trojan_replay", "area": "task", "name": "REPLAY // CH 1.1 TROJAN",
					"enemies": [["trojan_tut", 4, 1]], "traps": {}, "reward": "Cannon", "tokens": 25, "exp": 60, "is_replay": true
				})
				return
			2:
				start_battle_requested.emit({
					"id": "ch1_2_worm_replay", "area": "task", "name": "REPLAY // CH 1.2 WORM",
					"enemies": [["worm", 4, 0], ["worm", 5, 2]], "traps": {}, "reward": "Cannon", "tokens": 30, "exp": 85, "is_replay": true
				})
				return
			3:
				start_battle_requested.emit({
					"id": "ch1_3_loadout_replay", "area": "task", "name": "REPLAY // CH 1.3 CACHE",
					"enemies": [["snoozle", 4, 0], ["adware", 5, 2]], "traps": {}, "reward": "Snooze", "tokens": 35, "exp": 100, "is_replay": true
				})
				return
			4:
				start_battle_requested.emit({
					"id": "ch1_4_tile_replay", "area": "task", "name": "REPLAY // CH 1.4 TILES",
					"enemies": [["spike", 4, 1], ["drone", 5, 2]],
					"traps": {"0,1": "heal", "1,1": "overclock", "2,0": "spike", "2,2": "cracked", "1,0": "lava"},
					"reward": "Spread", "tokens": 40, "exp": 115, "is_replay": true
				})
				return
			5:
				start_battle_requested.emit({
					"id": "ch1_5_stats_replay", "area": "task", "name": "REPLAY // CH 1.5 ELEMENTS",
					"enemies": [["rootkit", 4, 0], ["keylogger", 5, 2]],
					"traps": {"0,1": "heal", "1,1": "overclock", "2,0": "spike", "2,2": "cracked", "1,0": "lava"},
					"hp_mult": 1.45, "dmg_mult": 0.90, "reward": "Clearout", "tokens": 45, "exp": 140, "is_replay": true
				})
				return
			6:
				var cfg: Dictionary = GridPatrolModes.build_gatekeeper_config(false)
				cfg["id"] = "ch1_6_gatekeeper_replay"
				cfg["name"] = "REPLAY // CH 1.6 GATEKEEPER"
				cfg["tokens"] = 65
				cfg["exp"] = 200
				cfg["is_replay"] = true
				start_battle_requested.emit(cfg)
				return
	var sdef: Dictionary = StoryManager.get_subchapter_def(ch, sub)
	var rcfg: Variant = sdef.get("replay_config", {})
	var base: Dictionary = (rcfg as Dictionary) if (rcfg is Dictionary and not (rcfg as Dictionary).is_empty()) else (sdef.get("battle_config", {}) as Dictionary)
	if not base.is_empty():
		var out: Dictionary = base.duplicate(true)
		out["is_replay"] = true
		out["story_chapter"] = ch
		out["story_subchapter"] = sub
		out["tokens"] = maxi(35, int(out.get("tokens", 35)))
		out["exp"] = maxi(120, int(out.get("exp", 120)))
		out["scrap"] = ""
		out["next_chapter"] = 0
		start_battle_requested.emit(out)

func _on_subchapter_pressed(ch: int, sub: int) -> void:
	var prog := StoryManager.get_subchapter_progress(ch)
	var is_cleared := sub <= int(prog.get("cleared", 0))
	if is_cleared:
		# Finished story milestones open Chronicle Log instead of replaying battles
		SoundManager.play_select()
		if _roadmap_view != null:
			_roadmap_view.toggle_log_key("sub_%d_%d" % [ch, sub])
		return
	SoundManager.play_confirm()
	if ch == 1:
		match sub:
			1:
				start_battle_requested.emit({
					"id": "tutorial_trojan", "area": "task", "name": "CH 1.1 // TROJAN CALIBRATION",
					"enemies": [["trojan_tut", 4, 1]], "traps": {}, "reward": "", "tokens": 0, "exp": 0,
					"is_tutorial": not is_cleared, "is_replay": is_cleared
				})
				return
			2:
				start_battle_requested.emit({
					"id": "ch1_2_worm_tut", "area": "task", "name": "CH 1.2 // APP CORE WORM",
					"enemies": [["worm", 4, 0], ["worm", 5, 2]], "traps": {},
					"reward": "" if is_cleared else "Cannon", "tokens": 0 if is_cleared else 30, "exp": 0 if is_cleared else 50,
					"is_replay": is_cleared
				})
				return
			3:
				start_battle_requested.emit({
					"id": "ch1_3_loadout_purge", "area": "task", "name": "CH 1.3 // LOADOUT CACHE PURGE",
					"enemies": [["snoozle", 4, 0], ["adware", 5, 2]], "traps": {},
					"reward": "" if is_cleared else "Snooze", "tokens": 0 if is_cleared else 40, "exp": 0 if is_cleared else 80,
					"is_replay": is_cleared
				})
				return
			4:
				start_battle_requested.emit({
					"id": "ch1_4_tile_tut",
					"area": "task",
					"name": "CH 1.4 // GRID BONUSES & HAZARDS",
					"enemies": [["spike", 4, 1], ["drone", 5, 2]],
					"traps": {"0,1": "heal", "1,1": "overclock", "2,0": "spike", "2,2": "cracked", "1,0": "lava"},
					"reward": "" if is_cleared else "Spread",
					"tokens": 0 if is_cleared else 45,
					"exp": 0 if is_cleared else 90,
					"is_tile_tutorial": not is_cleared,
					"is_replay": is_cleared
				})
				return
			5:
				if is_cleared:
					start_battle_requested.emit({
						"id": "ch1_5_stats_trial",
						"area": "task",
						"name": "CH 1.5 // ELEMENTS & STATS TRIAL",
						"enemies": [["rootkit", 4, 0], ["keylogger", 5, 2]],
						"traps": {"0,1": "heal", "1,1": "overclock", "2,0": "spike", "2,2": "cracked", "1,0": "lava"},
						"hp_mult": 1.65,
						"dmg_mult": 0.90,
						"reward": "",
						"tokens": 0,
						"exp": 0,
						"is_replay": true
					})
				else:
					start_story_sector_requested.emit(0)
				return
			6:
				if is_cleared:
					var cfg := EnemyManager.build_story_trial_config(0)
					cfg["reward"] = ""
					cfg["tokens"] = 0
					cfg["exp"] = 0
					cfg["scrap"] = ""
					cfg["next_chapter"] = 0
					cfg["is_replay"] = true
					start_battle_requested.emit(cfg)
				else:
					start_story_sector_requested.emit(0)
				return
	var lock_reason := StoryManager.get_subchapter_lock_reason(ch, sub)
	if lock_reason != "":
		SoundManager.play_cancel()
		UIManager.show_toast(lock_reason)
		return
	if _launch_data_subchapter(ch, sub, is_cleared):
		return
	open_story_chapter_requested.emit(ch)

func _launch_gatekeeper_miniboss(is_patrol: bool) -> void:
	start_battle_requested.emit(GridPatrolModes.build_gatekeeper_config(is_patrol))

func _ensure_gatekeeper_patrol_button() -> void:
	if _patrol_gatekeeper_btn == null or not is_instance_valid(_patrol_gatekeeper_btn):
		return
	var gk_unlocked := StoryManager.get_chapter() >= 2 or Global.wave_records.has("0")
	_patrol_gatekeeper_btn.disabled = false
	_patrol_gatekeeper_btn.modulate = Color.WHITE if gk_unlocked else Color(0.68, 0.72, 0.78)
	_patrol_gatekeeper_btn.text = ("◆ PATROL // GATEKEEPER (%s)" % str(Global.get_gatekeeper_patrol_tier().get("label", "3/3 FULL"))) if gk_unlocked else "⊘ PATROL // GATEKEEPER (Clear 1.6)"

func _ensure_coop_raid_button() -> void:
	if _coop_raid_btn == null or not is_instance_valid(_coop_raid_btn):
		return
	var gk_done: bool = StoryManager.get_chapter() >= 2 or Global.wave_records.has("0")
	_coop_raid_btn.disabled = false
	_coop_raid_btn.text = "◎ BOSS RAID CONTRACTS" if gk_done else "⊘ BOSS RAIDS (Clear 1.6)"

func _open_coop_boss_select() -> void:
	for c in _coop_boss_list.get_children():
		c.queue_free()
	for rid in TokenEconomyService.RAID_ORDER:
		var rdef: Dictionary = TokenEconomyService.RAID_CONTRACTS[rid] as Dictionary
		var unlocked: bool = TokenEconomyService.is_raid_unlocked(rid)
		var fee: int = int(rdef.get("fee", 60))
		var card := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.14, 0.145, 0.22, 0.96)
		sb.border_color = Color(0.95, 0.68, 0.30, 0.85) if unlocked else Color(0.35, 0.38, 0.48, 0.7)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 10.0
		sb.content_margin_right = 10.0
		sb.content_margin_top = 8.0
		sb.content_margin_bottom = 8.0
		card.add_theme_stylebox_override("panel", sb)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tl := Label.new()
		tl.text = str(rdef.get("title", rid))
		tl.add_theme_font_size_override("font_size", 12)
		tl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.38))
		vb.add_child(tl)
		var dl := Label.new()
		dl.text = str(rdef.get("desc", ""))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", Color(0.84, 0.84, 0.88))
		vb.add_child(dl)
		hb.add_child(vb)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 40)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 11)
		if not unlocked:
			btn.text = "LOCKED"
			btn.disabled = true
		else:
			btn.text = "CONTRACT\n%d Tk" % fee
			btn.disabled = (Global.tokens < fee)
			var cap_rid: String = rid
			btn.pressed.connect(func():
				var res: Dictionary = TokenEconomyService.start_raid_contract(cap_rid)
				if bool(res.get("ok", false)):
					SoundManager.play_confirm()
					_coop_overlay.visible = false
					start_battle_requested.emit(res["config"] as Dictionary)
				else:
					SoundManager.play_cancel()
					UIManager.show_toast(str(res.get("msg", "")))
			)
		hb.add_child(btn)
		_coop_boss_list.add_child(card)
	_coop_overlay.visible = true

func _is_patrol_tab_unlocked() -> bool:
	return StoryManager.get_chapter() >= 2 or Global.get_ch1_stage() in ["1.4_levelup", "1.3_breach"]

func _apply_hub_tab() -> void:
	var patrol_unlocked := _is_patrol_tab_unlocked()
	if not patrol_unlocked and _hub_tab == "patrol":
		_hub_tab = "story"
	var hub_order: Array[String] = ["story", "patrol", "modes"]
	var hub_btns: Array = []
	var hub_active: int = maxi(0, hub_order.find(_hub_tab))
	for tid in hub_order:
		var b: Button = _hub_tab_btns.get(tid, null)
		if is_instance_valid(b):
			if tid == "patrol":
				b.disabled = false
				b.text = "◆ PATROL" if patrol_unlocked else "⊘ PATROL (Ch.1.4)"
		hub_btns.append(b)
	PulseUiKit.style_segmented_tabs(hub_btns, hub_active)
	var is_story := (_hub_tab == "story")
	var is_patrol := (_hub_tab == "patrol")
	var is_modes := (_hub_tab == "modes")
	if is_patrol:
		_refresh_daily_patrol_buttons()
	if _story_banner:
		_story_banner.visible = is_story
	if deep_scan_btn and is_instance_valid(deep_scan_btn):
		deep_scan_btn.visible = is_story
	if _loadout_card:
		_loadout_card.visible = is_story
	if _booster_strip:
		_booster_strip.visible = is_story or is_patrol
		if _booster_strip.visible:
			_refresh_booster_strip()
	if _modes_header:
		_modes_header.visible = is_patrol or is_modes
		_modes_header.text = "DAILY PATROLS & FARMING" if is_patrol else "CO-OP RAID & SIMULATIONS"
	if _mode_grid:
		_mode_grid.visible = is_patrol or is_modes
		for ch in _mode_grid.get_children():
			if not (ch is Control):
				continue
			var nm := ch.name.to_lower()
			var is_patrol_item := ("daily" in nm or "gatekeeper" in nm or "scan" in nm)
			(ch as Control).visible = is_patrol_item if is_patrol else (not is_patrol_item)

func show_chapter_complete_banner(chapter_id: int) -> void:
	_celebration_title.text = "★ CHAPTER %d COMPLETE! ★" % chapter_id
	var next_released := StoryManager.is_chapter_released(chapter_id + 1)
	if chapter_id == 1:
		if next_released:
			_celebration_desc.text = "Daily Patrol & Gatekeeper Mini-Boss farming are now open! Chapter %d is unlocked." % (chapter_id + 1)
		else:
			_celebration_desc.text = "Daily Patrol & Gatekeeper Mini-Boss farming are now open! Chapter %d is coming soon." % (chapter_id + 1)
	else:
		var suffix := "unlocked." if next_released else "coming soon."
		_celebration_desc.text = "Chapter %d cleared! Replay subchapters for S-Ranks or keep exploring the Net. Chapter %d is %s" % [chapter_id, chapter_id + 1, suffix]
	_celebration_btn.text = ("CONTINUE TO CHAPTER %d ▸" % (chapter_id + 1)) if next_released else "RETURN TO HUB ▸"
	_celebration_overlay.visible = true

func _refresh_loadout_display() -> void:
	for child in loadout_row.get_children():
		child.queue_free()

	var lo = Global.get_active_loadout()
	var full_prompts: Array = Global.get_active_loadout_prompts()
	loadout_name_lbl.text = "LOADOUT: %s (%d/10)" % [Global.shown_loadout_name(str(lo.get("name", "Standard"))), full_prompts.size()]
	var prompts = full_prompts.slice(0, 5)

	for pid in prompts:
		var pinfo: Dictionary = PromptData.get_prompt(pid)
		var p_tag := str(pinfo.get("tag", "Strike"))
		var p_color: Color = PromptData.TAG_COLORS.get(p_tag, Color.WHITE)
		var chip_tex: Texture2D = BnAtlas.get_chip_texture(pid)
		var card: GridLoadoutMiniCardScript = LOADOUT_MINI_CARD_SCENE.instantiate() as GridLoadoutMiniCardScript
		loadout_row.add_child(card)
		card.setup(str(pid), pinfo, chip_tex, p_color)

func _on_daily_pressed() -> void:
	SoundManager.play_confirm()
	start_battle_requested.emit(GridPatrolModes.build_daily_config())

func _on_daily_hard_pressed() -> void:
	SoundManager.play_confirm()
	start_battle_requested.emit(GridPatrolModes.build_daily_hard_config())

## True when today's DAILY PATROL reward was already won. A save without the key = not claimed.
static func daily_claimed_today() -> bool:
	return GridPatrolModes.daily_claimed_today()

static func daily_hard_claimed_today() -> bool:
	return GridPatrolModes.daily_hard_claimed_today()

## True when the tutorial already paid its reward once (or was finished in an older build).
static func tutorial_reward_done() -> bool:
	return GridPatrolModes.tutorial_reward_done()

func _on_sandbox_pressed() -> void:
	SoundManager.play_confirm()
	_ensure_sandbox_ctrl().open_setup()

func _on_sandbox_start_pressed() -> void:
	_ensure_sandbox_ctrl().on_start_pressed()

## DEBUG TEST HOOK: a test script drops user://sandbox_cmd.json and this starts that sandbox fight.
func _start_autotest_poll() -> void:
	_ensure_sandbox_ctrl().start_autotest_poll()

func _on_tutorial_pressed() -> void:
	SoundManager.play_confirm()
	start_battle_requested.emit(GridPatrolModes.build_tutorial_config())

func _ensure_sector_scan_button() -> void:
	if _sector_scan_btn == null or not is_instance_valid(_sector_scan_btn):
		return
	_sector_scan_btn.visible = true
	_refresh_sector_scan_button()

func _refresh_sector_scan_button() -> void:
	if _sector_scan_btn == null or not is_instance_valid(_sector_scan_btn):
		return
	var st: Dictionary = GridPatrolModes.format_scan_button_state()
	_sector_scan_btn.disabled = bool(st["disabled"])
	_sector_scan_btn.text = str(st["text"])

func _on_sector_scan_sweep_pressed() -> void:
	var config: Dictionary = GridPatrolModes.consume_scan_sweep_and_build_config()
	if config.is_empty():
		SoundManager.play_cancel()
		_refresh_sector_scan_button()
		return
	SoundManager.play_confirm()
	_refresh_sector_scan_button()
	start_battle_requested.emit(config)
