extends CanvasLayer
class_name DebugOverlay

## Mobile On-Screen Debug & Testing Terminal for PULSE
@onready var root_control: Control = $RootControl
@onready var min_pill: Button = $RootControl/MinPill
@onready var main_panel: PanelContainer = $RootControl/MainPanel

@onready var stats_label: Label = $RootControl/MainPanel/Margin/VBox/StatsLabel
@onready var log_display: RichTextLabel = $RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/LogScroll/LogDisplay
@onready var log_scroll: ScrollContainer = $RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/LogScroll

@onready var tokens_btn: Button = $RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/ActionGrid/TokensBtn
@onready var heal_btn: Button = $RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/ActionGrid/HealBtn
@onready var godmode_btn: Button = $RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/ActionGrid/GodmodeBtn
@onready var copy_btn: Button = $RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/ActionGrid/CopyBtn

@onready var w0_btn: Button = $RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/WaveGrid/W0Btn
@onready var w1_btn: Button = $RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/WaveGrid/W1Btn
@onready var w2_btn: Button = $RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/WaveGrid/W2Btn
@onready var w3_btn: Button = $RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/WaveGrid/W3Btn
@onready var w4_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/WaveGrid/W4Btn")
@onready var w5_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/WaveGrid/W5Btn")

@onready var ch1_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/StoryGrid/Ch1Btn")
@onready var ch2_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/StoryGrid/Ch2Btn")
@onready var ch3_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/StoryGrid/Ch3Btn")
@onready var deck_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/StoryGrid/DeckBtn")
@onready var sector_dbg_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/StoryGrid/SectorBtn")

@onready var close_btn: Button = $RootControl/MainPanel/Margin/VBox/HeaderHBox/CloseBtn

var is_godmode: bool = false
var _logs: Array[String] = []
const MAX_LOGS: int = 120

var main_controller: MainController = null

func _ready() -> void:
	layer = 100 # Topmost canvas layer
	min_pill.pressed.connect(_expand)
	close_btn.pressed.connect(_collapse)

	tokens_btn.pressed.connect(_on_add_tokens)
	heal_btn.pressed.connect(_on_heal)
	godmode_btn.pressed.connect(_on_toggle_godmode)
	copy_btn.pressed.connect(_on_copy_logs)

	w0_btn.pressed.connect(func(): _warp_to_wave(0))
	w1_btn.pressed.connect(func(): _warp_to_wave(1))
	w2_btn.pressed.connect(func(): _warp_to_wave(2))
	w3_btn.pressed.connect(func(): _warp_to_wave(3))
	if w4_btn: w4_btn.pressed.connect(func(): _warp_to_wave(4))
	if w5_btn: w5_btn.pressed.connect(func(): _warp_to_wave(5))

	if ch1_btn: ch1_btn.pressed.connect(func(): _play_story(1))
	if ch2_btn: ch2_btn.pressed.connect(func(): _play_story(2))
	if ch3_btn: ch3_btn.pressed.connect(func(): _play_story(3))
	if deck_btn: deck_btn.pressed.connect(_open_deck_builder)
	if sector_dbg_btn: sector_dbg_btn.pressed.connect(_open_sector_nav)

	_add_hero_model_button()
	_build_story_jump_section()
	_collapse()
	log_event("Debug Terminal initialized on S24+.")
	log_event("Resolution: %dx%d | Renderer: %s" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, RenderingServer.get_rendering_device() if RenderingServer.has_method("get_rendering_device") else "GLES3"])

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_F9:
			if not visible:
				visible = true
				_expand()
			elif main_panel.visible:
				_collapse()
			else:
				_expand()

func _process(_delta: float) -> void:
	if main_panel.visible:
		var fps = Engine.get_frames_per_second()
		var mem_mb = OS.get_static_memory_usage() / 1048576.0
		stats_label.text = "⚡ %d FPS | ◈ %.1f MB | ◈ %d Tk | ⊕ %d/%d HP | LV %d (%s)" % [fps, mem_mb, Global.tokens, Global.hp, Global.max_hp, Global.level, Global.get_ch1_stage()]
	elif min_pill != null:
		var hide_pill := false
		if main_controller != null:
			if (main_controller.battle_hud and main_controller.battle_hud.visible) \
					or (main_controller.ready_staging_overlay and main_controller.ready_staging_overlay.visible) \
					or (main_controller.story_dialogue and main_controller.story_dialogue.visible) \
					or (main_controller.encounter_alert and main_controller.encounter_alert.visible) \
					or (main_controller._desk_tut_overlay and main_controller._desk_tut_overlay.visible) \
					or (main_controller.agent_creator_overlay and main_controller.agent_creator_overlay.visible) \
					or (main_controller.character_creator_overlay and main_controller.character_creator_overlay.visible) \
					or (main_controller.case_overlay and main_controller.case_overlay.visible) \
					or (main_controller.deep_scan_overlay and main_controller.deep_scan_overlay.visible) \
					or (main_controller.enemy_library_overlay and main_controller.enemy_library_overlay.visible) \
					or (main_controller.sector_overlay and main_controller.sector_overlay.visible) \
					or (main_controller.theme_drawer and main_controller.theme_drawer.visible) \
					or (main_controller.victory_banner and main_controller.victory_banner.visible) \
					or (main_controller.port_in_overlay and main_controller.port_in_overlay.visible) \
					or is_instance_valid(main_controller._intro_cutscene):
				hide_pill = true
			elif main_controller.net_tab and main_controller.net_tab.has_method("has_open_modal") and main_controller.net_tab.has_open_modal():
				hide_pill = true
		min_pill.visible = not hide_pill

func log_event(text: String) -> void:
	var time_str = Time.get_time_string_from_system()
	var line = "[%s] %s" % [time_str, text]
	_logs.append(line)
	if _logs.size() > MAX_LOGS:
		_logs.pop_front()

	if log_display:
		log_display.text = "\n".join(_logs)
		if log_scroll:
			log_scroll.scroll_vertical = int(log_scroll.get_v_scroll_bar().max_value)

func _expand() -> void:
	min_pill.visible = false
	_sync_hero_button()
	main_panel.visible = true

func _collapse() -> void:
	min_pill.visible = true
	main_panel.visible = false

## Debug button: switch the battle hero between the player's custom look and the fixed IRIS model.
func _add_hero_model_button() -> void:
	var grid := godmode_btn.get_parent()
	var b := Button.new()
	b.name = "HeroModelBtn"
	b.text = "Hero: CUSTOM"
	b.clip_text = true
	b.custom_minimum_size = godmode_btn.custom_minimum_size
	b.size_flags_horizontal = godmode_btn.size_flags_horizontal
	b.add_theme_font_size_override("font_size", 11)
	grid.add_child(b)
	b.pressed.connect(func():
		if not main_controller:
			main_controller = get_tree().current_scene as MainController
		if not main_controller or not main_controller.battle_hud or not main_controller.battle_hud.arena_3d:
			log_event("Hero switch: arena not found")
			return
		var arena = main_controller.battle_hud.arena_3d
		var to_iris: bool = arena.hero_model_mode == "custom"
		arena.set_hero_model("iris" if to_iris else "custom")
		b.text = "Hero: IRIS" if to_iris else "Hero: CUSTOM"
		log_event("Battle hero model: %s" % ("IRIS" if to_iris else "CUSTOM look"))
	)
	var r := Button.new()
	r.text = "Random look"
	r.clip_text = true
	r.custom_minimum_size = godmode_btn.custom_minimum_size
	r.size_flags_horizontal = godmode_btn.size_flags_horizontal
	r.add_theme_font_size_override("font_size", 11)
	grid.add_child(r)
	r.pressed.connect(func():
		if not main_controller:
			main_controller = get_tree().current_scene as MainController
		if not main_controller or not main_controller.battle_hud or not main_controller.battle_hud.arena_3d:
			log_event("Random look: arena not found")
			return
		log_event(main_controller.battle_hud.arena_3d.debug_random_look())
		b.text = "Hero: CUSTOM"
	)

## Keep the Hero button text in step with the arena (the battle panel can change it too).
func _sync_hero_button() -> void:
	_refresh_god_button()
	var b := main_panel.find_child("HeroModelBtn", true, false) as Button
	if not b:
		return
	if not main_controller:
		main_controller = get_tree().current_scene as MainController
	if main_controller and main_controller.battle_hud and main_controller.battle_hud.arena_3d:
		b.text = "Hero: CUSTOM" if main_controller.battle_hud.arena_3d.hero_model_mode == "custom" else "Hero: IRIS"

func _on_add_tokens() -> void:
	Global.award_tokens(500, "Debug Cheat")
	log_event("Added +500 Tokens (Total: %d)" % Global.tokens)

func _on_heal() -> void:
	Global.heal_hp(Global.max_hp)
	log_event("HP Restored to full (%d/%d)" % [Global.hp, Global.max_hp])

func _on_toggle_godmode() -> void:
	is_godmode = not Global.god_mode
	Global.god_mode = is_godmode
	_refresh_god_button()
	log_event("Godmode toggled: %s" % ("ENABLED" if is_godmode else "DISABLED"))

func _refresh_god_button() -> void:
	is_godmode = Global.god_mode
	godmode_btn.text = "God: ON" if is_godmode else "God: OFF"
	godmode_btn.modulate = Color(1.4, 1.3, 0.4) if is_godmode else Color.WHITE

func _on_copy_logs() -> void:
	var full_text = "\n".join(_logs)
	DisplayServer.clipboard_set(full_text)
	log_event("≡ Log copied to Android Clipboard!")
	copy_btn.text = "COPIED! ✓"
	get_tree().create_timer(1.5).timeout.connect(func():
		copy_btn.text = "≡ Copy Log"
	)

func _warp_to_wave(wave_idx: int) -> void:
	if not main_controller:
		main_controller = get_tree().current_scene as MainController

	if main_controller:
		var v_id = "trojan"
		var is_boss := false
		match wave_idx:
			1: v_id = "phishing"
			2:
				v_id = "mothball"
				is_boss = true
			3:
				v_id = "lacuna"
				is_boss = true
			4:
				v_id = "nightjar"
				is_boss = true
			5:
				v_id = "undone"
				is_boss = true

		var config = {
			"id": "warp_wave_%d" % wave_idx,
			"area": "core" if wave_idx >= 5 else "task",
			"name": "DEBUG 2.5D WAVE %d" % (wave_idx + 1),
			"enemies": [[v_id, 4, 1]],
			"traps": {},
			"reward": "Cannon",
			"boss": is_boss,
			"is_sandbox": true,
			"tokens": 40 + wave_idx * 10,
			"exp": 80 + wave_idx * 20
		}
		main_controller._launch_battle_direct(config)
		log_event("Warped directly to 2.5D Wave %d (%s)!" % [wave_idx + 1, v_id.to_upper()])
		_collapse()

func _play_story(ch_id: int) -> void:
	_collapse()
	if DialogueManager.get_chapter(ch_id).is_empty():
		log_event("Story Chapter %d is not released yet." % ch_id)
		UIManager.show_toast("⊘ Story Chapter %d is not released yet." % ch_id)
		return
	var story = get_tree().root.find_child("StoryDialogueOverlay", true, false)
	if story and story.has_method("play_chapter"):
		story.play_chapter(ch_id)
		log_event("Playing Story Chapter %d" % ch_id)

func _open_deck_builder() -> void:
	_collapse()
	if not main_controller:
		main_controller = get_tree().current_scene as MainController
	if main_controller:
		main_controller.switch_tab(int(Global.Tab.AGENT))
		if main_controller.agent_tab:
			main_controller.agent_tab._switch_page(2)
		log_event("Opened Agent Loadouts Editor")

func _open_sector_nav() -> void:
	_collapse()
	var sector_ui = get_tree().root.find_child("SectorNavOverlay", true, false)
	if sector_ui and sector_ui.has_method("open"):
		sector_ui.open()
		log_event("Opened Sector Navigator")

func _ensure_main_controller() -> MainController:
	if main_controller == null or not is_instance_valid(main_controller):
		main_controller = get_tree().current_scene as MainController
	return main_controller

func _prepare_shell_for_jump() -> MainController:
	var mc := _ensure_main_controller()
	if mc == null:
		return null
	get_tree().paused = false
	UIManager.set_battle_active(false)
	if mc._intro_cutscene and is_instance_valid(mc._intro_cutscene):
		mc._intro_cutscene.queue_free()
		mc._intro_cutscene = null
	if mc.character_creator_overlay:
		mc.character_creator_overlay.visible = false
	if mc.story_dialogue and mc.story_dialogue.visible:
		mc.story_dialogue.visible = false
	if mc._desk_tut_overlay:
		mc._desk_tut_overlay.hide_overlay()
	if mc.victory_banner:
		mc.victory_banner.visible = false
	if mc.order_drawer:
		mc.order_drawer.force_close()
	if mc.battle_hud:
		if mc.battle_hud.visible and mc.battle_hud.arena_3d and mc.battle_hud.arena_3d.has_method("abort_battle"):
			mc.battle_hud.arena_3d.abort_battle()
		mc.battle_hud.visible = false
	if mc.deep_scan_overlay:
		mc.deep_scan_overlay.visible = false
	if mc.ready_staging_overlay:
		mc.ready_staging_overlay.visible = false
	if mc.sector_overlay:
		mc.sector_overlay.visible = false
	Global.setup_done = true
	if mc.tab_views: mc.tab_views.visible = true
	if mc.top_nav_bar: mc.top_nav_bar.visible = true
	if mc.bottom_dock: mc.bottom_dock.visible = true
	for pid in ["Cannon", "QuickShot", "Spread", "Sword", "Barrier", "Heal"]:
		if Global.get_prompt_stock(pid) < 2:
			Global.add_prompt_to_collection(pid, 2 - Global.get_prompt_stock(pid))
	if Global.hp <= 0:
		Global.heal_hp(Global.max_hp)
	_collapse()
	return mc

func _sync_all_shell_ui(mc: MainController) -> void:
	if mc == null:
		return
	SaveManager.save_game()
	if mc.top_nav_bar and mc.top_nav_bar.has_method("_update_all_stats"):
		mc.top_nav_bar._update_all_stats()
	if mc.main_tab and mc.main_tab.has_method("refresh_all"):
		mc.main_tab.refresh_all()
	if mc.grid_tab and mc.grid_tab.has_method("refresh_hub"):
		mc.grid_tab.refresh_hub()
	if mc.agent_tab and mc.agent_tab.has_method("refresh_agent_tab"):
		mc.agent_tab.refresh_agent_tab()

func _build_story_jump_section() -> void:
	var vbox := get_node_or_null("RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox") as VBoxContainer
	var log_lbl := get_node_or_null("RootControl/MainPanel/Margin/VBox/BodyScroll/BodyVBox/LogLabel") as Control
	if vbox == null or log_lbl == null:
		return
	var insert_idx := log_lbl.get_index()

	var lv_lbl := Label.new()
	lv_lbl.text = "LEVEL / STATS CHEATS:"
	lv_lbl.clip_text = true
	lv_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv_lbl.add_theme_font_size_override("font_size", 11)
	lv_lbl.add_theme_color_override("font_color", Color(0.7, 0.8, 0.9))
	vbox.add_child(lv_lbl)
	vbox.move_child(lv_lbl, insert_idx)
	insert_idx += 1

	var lv_grid := GridContainer.new()
	lv_grid.columns = 2
	lv_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv_grid.add_theme_constant_override("h_separation", 6)
	lv_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(lv_grid)
	vbox.move_child(lv_grid, insert_idx)
	insert_idx += 1

	var add_lv_btn := func(txt: String, col: Color, cb: Callable):
		var b := Button.new()
		b.text = txt
		b.clip_text = true
		b.custom_minimum_size = Vector2(0, 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 11)
		b.add_theme_color_override("font_color", col)
		b.pressed.connect(cb)
		lv_grid.add_child(b)

	add_lv_btn.call("⬆ +1 LV", Color(1.0, 0.88, 0.25), func():
		var need := maxi(1, Global.get_required_exp(Global.level) - Global.exp_points)
		var res := Global.add_exp(need)
		log_event("Level Up! Now LV %d (at_cap=%s)" % [Global.level, str(res.get("at_cap", false))])
		_sync_all_shell_ui(_ensure_main_controller())
	)
	add_lv_btn.call("+100 EXP", Color(0.35, 0.95, 1.0), func():
		Global.add_exp(100)
		log_event("+100 EXP -> LV %d (%d/%d)" % [Global.level, Global.exp_points, Global.get_required_exp(Global.level)])
		_sync_all_shell_ui(_ensure_main_controller())
	)
	add_lv_btn.call("↺ Free Reset", Color(0.4, 1.0, 0.65), func():
		var vit := Global.get_stat("vit")
		Global.max_hp = maxi(20, Global.max_hp - vit * Global.STAT_HP_PER_POINT)
		Global.hp = mini(Global.hp, Global.max_hp)
		Global.pet_hp = mini(Global.pet_hp, Global.max_hp)
		Global.p2["stat_alloc"] = {}
		Global.stats_changed.emit(Global.hp, Global.max_hp, Global.tokens, Global.exp_points)
		_sync_all_shell_ui(_ensure_main_controller())
		log_event("Free Stat Reset complete (%d pts available)" % Global.get_stat_points_available())
	)
	add_lv_btn.call("◇ Ch6/Lv20", Color(1.0, 0.55, 0.95), func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 6
		Global.p2["ch1_stage"] = "done"
		Global.p2["stats_tab_unlocked"] = true
		Global.p2["ch1_4_lv4_reveal_seen"] = true
		Global.p2["ch1_4_tile_intro_seen"] = true
		Global.p2["ch1_4_cleared"] = true
		Global.p2["ch1_5_trial_seen"] = true
		Global.p2["ch1_5_cleared"] = true
		Global.level = maxi(Global.level, 20)
		_sync_all_shell_ui(mc)
		if mc: mc.switch_tab(int(Global.Tab.GRID))
		log_event("Unlocked Ch 6 + Lv 20 + Shop!")
	)

	var jmp_lbl := Label.new()
	jmp_lbl.text = "▲ JUMP TO ANY STORY POINT:"
	jmp_lbl.clip_text = true
	jmp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jmp_lbl.add_theme_font_size_override("font_size", 11)
	jmp_lbl.add_theme_color_override("font_color", Color(0.35, 0.95, 1.0))
	vbox.add_child(jmp_lbl)
	vbox.move_child(jmp_lbl, insert_idx)
	insert_idx += 1

	var jmp_grid := GridContainer.new()
	jmp_grid.columns = 3
	jmp_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jmp_grid.add_theme_constant_override("h_separation", 6)
	jmp_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(jmp_grid)
	vbox.move_child(jmp_grid, insert_idx)

	var add_jmp := func(txt: String, cb: Callable):
		var b := Button.new()
		b.text = txt
		b.custom_minimum_size = Vector2(0, 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(cb)
		jmp_grid.add_child(b)

	add_jmp.call("▶ Prologue", func():
		var mc := _ensure_main_controller()
		_collapse()
		if mc: mc.replay_setup()
	)
	add_jmp.call("◎ Agent Pick", func():
		var mc := _prepare_shell_for_jump()
		if mc and mc.character_creator_overlay:
			mc.tab_views.visible = false
			mc.top_nav_bar.visible = false
			if mc.bottom_dock: mc.bottom_dock.visible = false
			mc.character_creator_overlay.start_at_agent_select()
	)
	add_jmp.call("1.1 Boot", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 1
		Global.p2["ch1_stage"] = "1.1_boot"
		Global.p2["tutorial_reward_paid"] = false
		_sync_all_shell_ui(mc)
		if mc: mc._on_onboarding_tutorial()
	)
	add_jmp.call("1.2 Debrief", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 1
		Global.p2["ch1_stage"] = "1.2_scan"
		Global.p2["ch1_2_hp_synapse_tour_seen"] = false
		Global.level = 1
		_sync_all_shell_ui(mc)
		if mc:
			mc.switch_tab(int(Global.Tab.MAIN))
			if mc.story_dialogue:
				mc.story_dialogue.play_sequence("ch1_2_debrief", DialogueManager.get_lines("ch1_2_debrief"))
	)
	add_jmp.call("1.2 Scan Worm", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 1
		Global.p2["ch1_stage"] = "1.2_scan"
		Global.p2["ch1_2_hp_synapse_tour_seen"] = true
		_sync_all_shell_ui(mc)
		if mc: mc.switch_tab(int(Global.Tab.GRID))
	)
	add_jmp.call("1.3 Loadout", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 1
		Global.p2["ch1_stage"] = "1.3_loadout"
		Global.p2["ch1_3_agent_tour_seen"] = false
		Global.level = maxi(Global.level, 2)
		_sync_all_shell_ui(mc)
		if mc:
			mc.switch_tab(int(Global.Tab.MAIN))
			if mc.story_dialogue:
				mc.story_dialogue.play_sequence("ch1_3_agent_intro", DialogueManager.get_lines("ch1_3_agent_intro"))
	)
	add_jmp.call("1.4 LvUp (Lv3)", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 1
		Global.p2["ch1_stage"] = "1.4_levelup"
		Global.level = 3
		Global.exp_points = int(Global.get_required_exp(3) * 0.85)
		Global.p2["stats_tab_unlocked"] = false
		Global.p2["ch1_4_lv4_reveal_seen"] = false
		Global.p2["ch1_4_tile_intro_seen"] = false
		Global.p2["ch1_4_cleared"] = false
		Global.p2["ch1_5_cleared"] = false
		_sync_all_shell_ui(mc)
		if mc: mc.switch_tab(int(Global.Tab.GRID))
	)
	add_jmp.call("1.4 Lv4 Reveal", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 1
		Global.p2["ch1_stage"] = "1.4_levelup"
		Global.level = 4
		Global.exp_points = 0
		Global.p2["stat_alloc"] = {}
		Global.p2["stats_tab_unlocked"] = false
		Global.p2["ch1_4_lv4_reveal_seen"] = false
		Global.p2["ch1_4_tile_intro_seen"] = false
		Global.p2["ch1_4_cleared"] = false
		Global.p2["ch1_5_cleared"] = false
		_sync_all_shell_ui(mc)
		if mc:
			mc.switch_tab(int(Global.Tab.GRID))
			mc._trigger_lv4_gatekeeper_reveal()
	)
	add_jmp.call("1.4 Tile Arena", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 1
		Global.p2["ch1_stage"] = "1.3_breach"
		Global.level = maxi(Global.level, 4)
		Global.p2["stats_tab_unlocked"] = true
		Global.p2["ch1_4_lv4_reveal_seen"] = true
		Global.p2["ch1_4_tile_intro_seen"] = true
		Global.p2["ch1_4_cleared"] = false
		_sync_all_shell_ui(mc)
		if mc and mc.story_dialogue:
			mc.story_dialogue.play_sequence("ch1_4_grid_bonus_hazard", DialogueManager.get_lines("ch1_4_grid_bonus_hazard"))
	)
	add_jmp.call("1.5 Elem Trial", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 1
		Global.p2["ch1_stage"] = "1.3_breach"
		Global.level = maxi(Global.level, 4)
		Global.p2["stats_tab_unlocked"] = true
		Global.p2["ch1_4_lv4_reveal_seen"] = true
		Global.p2["ch1_4_tile_intro_seen"] = true
		Global.p2["ch1_4_cleared"] = true
		Global.p2["ch1_5_trial_seen"] = false
		Global.p2["ch1_5_cleared"] = false
		_sync_all_shell_ui(mc)
		if mc and mc.story_dialogue:
			mc.story_dialogue.play_sequence("ch1_5_trial", DialogueManager.get_lines("ch1_5_trial"))
	)
	add_jmp.call("1.6 Gatekeeper", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 1
		Global.p2["ch1_stage"] = "1.3_breach"
		Global.level = maxi(Global.level, 5)
		Global.p2["stats_tab_unlocked"] = true
		Global.p2["ch1_4_lv4_reveal_seen"] = true
		Global.p2["ch1_4_tile_intro_seen"] = true
		Global.p2["ch1_4_cleared"] = true
		Global.p2["ch1_5_trial_seen"] = true
		Global.p2["ch1_5_cleared"] = true
		_sync_all_shell_ui(mc)
		if mc:
			mc.switch_tab(int(Global.Tab.GRID))
			if mc.grid_tab:
				mc.grid_tab._on_subchapter_pressed(1, 6)
	)
	add_jmp.call("✓ Ch1 Done", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 2
		Global.p2["ch1_stage"] = "done"
		Global.level = maxi(Global.level, 5)
		Global.p2["stats_tab_unlocked"] = true
		Global.p2["ch1_4_cleared"] = true
		Global.p2["ch1_5_cleared"] = true
		_sync_all_shell_ui(mc)
		if mc: mc.switch_tab(int(Global.Tab.GRID))
	)
	add_jmp.call("▲ Ch2 Start", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 2
		Global.p2["ch1_stage"] = "done"
		Global.p2["net_iris_tour_done"] = true
		Global.level = maxi(Global.level, 5)
		Global.p2["stats_tab_unlocked"] = true
		Global.p2["ch1_4_cleared"] = true
		Global.p2["ch1_5_cleared"] = true
		_sync_all_shell_ui(mc)
		if mc:
			mc.switch_tab(int(Global.Tab.NET))
			if mc.net_tab and mc.net_tab.has_method("enter_node"):
				mc.net_tab.enter_node("net_2_0_home")
	)
	add_jmp.call("◈ +3 CP", func():
		QuestManager.add_clearance_cp(3)
		UIManager.show_toast("◈ +3 CP (Lv %d, %d CP)" % [QuestManager.get_clearance_level(), QuestManager.get_clearance_cp()])
	)
	add_jmp.call("✓ All Ch2 Quests", func():
		for qid in QuestDB.get_all_ids():
			var store = Global.p2.get("side_quests", {})
			if not (store is Dictionary):
				store = {}
				Global.p2["side_quests"] = store
			store[qid] = {"state": "completed", "progress": [99, 99]}
		QuestManager.add_clearance_cp(9)
		UIManager.show_toast("✓ All Ch2 Side Quests Completed!")
	)
	add_jmp.call("▼ Go B1", func():
		var mc := _prepare_shell_for_jump()
		if mc:
			mc.switch_tab(int(Global.Tab.NET))
			if mc.net_tab and mc.net_tab.has_method("enter_node"):
				mc.net_tab.enter_node("net_b1_undercroft")
	)
	add_jmp.call("⬆ Go 2F", func():
		var mc := _prepare_shell_for_jump()
		if mc:
			mc.switch_tab(int(Global.Tab.NET))
			if mc.net_tab and mc.net_tab.has_method("enter_node"):
				mc.net_tab.enter_node("net_2_0_home", Vector3(15.6, 1.6, 0.0))
	)
	add_jmp.call("⊞ Archive 01", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 2
		Global.p2["ch1_stage"] = "done"
		Global.p2["net_iris_tour_done"] = true
		StoryManager.mark_subchapter_cleared(2, 3)
		QuestManager.add_clearance_cp(3)
		_sync_all_shell_ui(mc)
		if mc:
			mc.switch_tab(int(Global.Tab.NET))
			if mc.net_tab and mc.net_tab.has_method("enter_node"):
				mc.net_tab.enter_node("old_net_archive")
	)
	add_jmp.call("● 2.6 Lacuna Boss", func():
		var mc := _prepare_shell_for_jump()
		Global.p2["story_chapter"] = 2
		Global.p2["ch1_stage"] = "done"
		Global.p2["net_iris_tour_done"] = true
		StoryManager.mark_subchapter_cleared(2, 5)
		QuestManager.add_clearance_cp(7)
		_sync_all_shell_ui(mc)
		if mc and mc.grid_tab:
			mc.grid_tab._on_subchapter_pressed(2, 6)
	)
