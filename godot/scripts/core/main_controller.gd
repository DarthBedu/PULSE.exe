extends Control
class_name MainController

## Root 5-Tab Cyber-PET Shell & 2.5D Tactical Battle Orchestrator

@onready var app_background: ColorRect = get_node_or_null("AppBackground")
var _net_fullscreen_active: bool = false
var _ch1_guide: Ch1SpotlightGuide = null
@onready var shell_vbox: VBoxContainer = $ShellVBox
@onready var top_nav_bar = $ShellVBox/TopNavBar
@onready var tab_views = $ShellVBox/TabViews
@onready var bottom_dock: BottomDock = get_node_or_null("ShellVBox/BottomDock")
@onready var theme_drawer: ThemeDrawer = get_node_or_null("ThemeDrawer")

@onready var main_tab = $ShellVBox/TabViews/MainTab
@onready var talk_tab = $ShellVBox/TabViews/TalkTab
@onready var grid_tab = $ShellVBox/TabViews/TensorGridHub
@onready var net_tab = $ShellVBox/TabViews/net
@onready var shop_tab = $ShellVBox/TabViews/net/ShopOverlay/ShopPanel/VBox/ShopTab
@onready var agent_tab = $ShellVBox/TabViews/AgentTab

@onready var battle_hud = $BattleHUD
@onready var order_drawer = $OrderDrawer

# Overlays
@onready var ready_staging_overlay = $ReadyStagingOverlay
@onready var port_in_overlay = $PortInOverlay
@onready var sector_overlay = $SectorNavOverlay
@onready var case_overlay = $CaseFileOverlay
@onready var story_dialogue = $StoryDialogueOverlay
@onready var settings_overlay = $SettingsOverlay
@onready var encounter_alert = $EncounterAlertOverlay
@onready var victory_banner = $VictoryBannerOverlay
@onready var character_creator_overlay = $Introduction if has_node("Introduction") else get_node_or_null("CharacterCreatorOverlay")
@onready var agent_creator_overlay: CharacterCreation = get_node_or_null("AgentCreatorOverlay")
@onready var debug_overlay = $DebugOverlay
const DEEP_SCAN_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/deep_scan_overlay.tscn")
const ENEMY_LIBRARY_SCENE: PackedScene = preload("res://scenes/ui/enemy_library.tscn")
const BATTLE_TUTORIAL_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/components/battle_tutorial_overlay.tscn")
const INTRO_CUTSCENE_SCENE: PackedScene = preload("res://scenes/intro/intro.tscn")
var _intro_cutscene: IntroCutscene = null
var enemy_library_overlay: EnemyLibrary = null
var deep_scan_overlay: Control = null
var _desk_tut_overlay: Control = null
var _token_guide_modal: TokenGuideModal = null
var _pending_ch1_2_debrief: bool = false
var _pending_ch1_3_agent_tour: bool = false
var _pending_ch1_3_post_worm: bool = false
var _pending_lv4_gatekeeper_reveal: bool = false
var _awaiting_ch1_4_stats_alloc: bool = false
var _pending_ch1_5_transition: bool = false
var _pending_ch1_6_transition: bool = false
var _active_battle_stake: int = 0
var _last_battle_victory: bool = false
var _resume_ch1_2_after_trial: bool = false
var _trial_prompt_overlay: Control = null

var tabs: Array[Control] = []
var pending_battle_config: Dictionary = {}
var last_battle_config: Dictionary = {}
var _pending_tutorial_desk_handoff: bool = false
var _pending_story_chapter: int = 0
var _pending_story_trial_wave: int = -1
var _last_alert_virus: String = "trojan"
var _last_alert_level: int = 1
var _last_non_settings_tab: int = int(Global.Tab.MAIN)
var _runtime_theme: Theme = null

func _setup_global_theme() -> void:
	ShellThemeStylist.setup_global_theme(self)

func _apply_global_theme(theme_id: String) -> void:
	ShellThemeStylist.apply_global_theme(self, theme_id)

func _on_large_text_changed(_enabled: bool) -> void:
	UiFloor.apply_tree(self)

func _ready() -> void:
	visible = true
	_setup_global_theme()
	# Animated menu background, right above the flat colour and below every screen.
	var _bg := UiBg.new()
	_bg.name = "MenuFx"
	add_child(_bg)
	move_child(_bg, (app_background.get_index() + 1) if app_background else 0)
	UIManager.register_shell_nodes(_bg, battle_hud)
	EventManager.tab_requested.connect(switch_tab)
	EventManager.battle_requested.connect(_on_start_battle_requested)
	if EventManager.has_signal("overlay_opened") and not EventManager.overlay_opened.is_connected(_on_any_overlay_opened):
		EventManager.overlay_opened.connect(_on_any_overlay_opened)
	# Shop now lives inside AgentTab (and Net); no ShopSlot needed.
	tabs = [main_tab, talk_tab, grid_tab, net_tab, agent_tab, settings_overlay]
	# SETTINGS is a page now: it lives in the tab area, with no close button and no backdrop.
	if settings_overlay and settings_overlay.get_parent() != tab_views:
		settings_overlay.get_parent().remove_child(settings_overlay)
		tab_views.add_child(settings_overlay)
		settings_overlay.make_page()
		settings_overlay.open_as_page = Callable(self, "switch_tab").bind(int(Global.Tab.SETTINGS))
	# ShopTab now lives inside NetTab; attach_shop keeps the reference if called.
	agent_tab.attach_shop(shop_tab)
	if net_tab and net_tab.has_signal("fullscreen_requested"):
		net_tab.fullscreen_requested.connect(_on_net_fullscreen_requested)
	if net_tab and net_tab.has_signal("battle_requested"):
		net_tab.battle_requested.connect(_on_start_battle_requested)
	UiBg.glow_panels.call_deferred(self)
	
	# Top Nav Bar & Bottom Dock wiring
	top_nav_bar.tab_selected.connect(switch_tab)
	top_nav_bar.help_requested.connect(_on_help_requested)
	if top_nav_bar.has_signal("settings_requested"):
		top_nav_bar.settings_requested.connect(func():
			if int(Global.current_tab) == int(Global.Tab.SETTINGS):
				switch_tab(_last_non_settings_tab)
			else:
				switch_tab(int(Global.Tab.SETTINGS))
		)
	if top_nav_bar.has_signal("open_stats_requested"):
		top_nav_bar.open_stats_requested.connect(func():
			switch_tab(int(Global.Tab.AGENT))
			if agent_tab:
				agent_tab.open_stats_page()
		)
	if top_nav_bar.has_signal("token_guide_requested"):
		top_nav_bar.token_guide_requested.connect(_open_token_guide_modal)
	if bottom_dock:
		bottom_dock.tab_selected.connect(switch_tab)
		if bottom_dock.has_signal("settings_requested"):
			bottom_dock.settings_requested.connect(func():
				if settings_overlay:
					settings_overlay.open()
			)
	if theme_drawer and theme_drawer.has_signal("settings_requested"):
		theme_drawer.settings_requested.connect(func():
			if settings_overlay:
				settings_overlay.open()
		)
	# Settings has one "STYLE" row; the Theme Workbench is where styles are picked.
	if settings_overlay and settings_overlay.has_signal("theme_workbench_requested"):
		settings_overlay.theme_workbench_requested.connect(func():
			if theme_drawer:
				_dismiss_transient_overlays(true)
				theme_drawer.open()
		)
	
	# Tab 1: Main Tab wiring
	main_tab.open_grid_requested.connect(func(): switch_tab(int(Global.Tab.GRID)))
	main_tab.open_talk_requested.connect(func(): switch_tab(int(Global.Tab.TALK)))
	main_tab.open_case_file_requested.connect(func():
		_dismiss_transient_overlays(true)
		case_overlay.open_case_file()
	)
	main_tab.open_settings_requested.connect(func(): settings_overlay.open())
	deep_scan_overlay = DEEP_SCAN_OVERLAY_SCENE.instantiate()
	deep_scan_overlay.name = "DeepScanOverlay"
	if sector_overlay and sector_overlay.get_parent():
		sector_overlay.get_parent().add_child(deep_scan_overlay)
	else:
		add_child(deep_scan_overlay)
	main_tab.open_deep_scan_requested.connect(func():
		_dismiss_transient_overlays(true)
		deep_scan_overlay.open()
	)
	deep_scan_overlay.worm_anomaly_found.connect(func():
		if story_dialogue:
			story_dialogue.play_sequence("ch1_2_worm_found", DialogueManager.get_lines("ch1_2_worm"))
	)
	deep_scan_overlay.intercept_battle_requested.connect(_on_start_battle_requested)
	if deep_scan_overlay.has_signal("closed"):
		deep_scan_overlay.closed.connect(func(): call_deferred("_maybe_trigger_lv4_gatekeeper_reveal"))
	if story_dialogue:
		DialogueManager.register_story_view(story_dialogue)
	if not DialogueManager.dialogue_started.is_connected(_on_any_dialogue_started):
		DialogueManager.dialogue_started.connect(_on_any_dialogue_started)
	if story_dialogue and story_dialogue.has_signal("sequence_completed"):
		story_dialogue.sequence_completed.connect(_on_story_sequence_completed)
	if story_dialogue and story_dialogue.has_signal("story_completed"):
		story_dialogue.story_completed.connect(_on_story_chapter_completed)
	_desk_tut_overlay = BATTLE_TUTORIAL_OVERLAY_SCENE.instantiate()
	_desk_tut_overlay.name = "DeskTutorialOverlay"
	add_child(_desk_tut_overlay)
	_desk_tut_overlay.step_target_tapped.connect(_on_desk_tut_tapped)
	
	# Tab 3: Tensor Grid Hub wiring
	enemy_library_overlay = ENEMY_LIBRARY_SCENE.instantiate()
	enemy_library_overlay.name = "EnemyLibraryOverlay"
	if sector_overlay and sector_overlay.get_parent():
		sector_overlay.get_parent().add_child(enemy_library_overlay)
	else:
		add_child(enemy_library_overlay)
	grid_tab.start_battle_requested.connect(_on_start_battle_requested)
	grid_tab.open_sector_nav_requested.connect(func():
		_dismiss_transient_overlays(true)
		sector_overlay.open()
	)
	grid_tab.open_enemy_library_requested.connect(func():
		_dismiss_transient_overlays(true)
		enemy_library_overlay.open()
	)
	grid_tab.open_story_requested.connect(_on_open_story)
	if grid_tab.has_signal("open_story_chapter_requested"):
		grid_tab.open_story_chapter_requested.connect(_on_open_story_chapter)
	grid_tab.open_loadout_requested.connect(func():
		switch_tab(int(Global.Tab.AGENT))
		agent_tab._switch_page(2) # Loadouts page
	)
	if grid_tab.has_signal("open_net_node_requested"):
		grid_tab.open_net_node_requested.connect(func(node_id: String):
			if not Global.is_net_shop_online():
				SoundManager.play_cancel()
				UIManager.show_toast("⊘ Net 2.0 unlocks after defeating the Gatekeeper (Subchapter 1.6).")
				return
			switch_tab(int(Global.Tab.NET))
			if net_tab and net_tab.has_method("refresh_net_tab"):
				net_tab.refresh_net_tab()
			if node_id != "" and net_tab and net_tab.has_method("enter_node"):
				net_tab.enter_node(node_id)
		)
	if grid_tab.has_signal("open_net_requested"):
		grid_tab.open_net_requested.connect(func():
			if not Global.is_net_shop_online():
				SoundManager.play_cancel()
				UIManager.show_toast("⊘ Net 2.0 unlocks after defeating the Gatekeeper (Subchapter 1.6).")
				return
			switch_tab(int(Global.Tab.NET))
			if net_tab and net_tab.has_method("refresh_net_tab"):
				net_tab.refresh_net_tab()
			if not StoryManager.is_net_tour_done() and net_tab and net_tab.has_method("enter_home_base_node"):
				net_tab.enter_home_base_node()
		)
		grid_tab.open_shop_requested.connect(func():
			if not Global.is_net_shop_online():
				SoundManager.play_cancel()
				UIManager.show_toast("⊘ Prompt Shop unlocks after defeating the Gatekeeper (Subchapter 1.6).")
				return
			switch_tab(int(Global.Tab.NET))
			if net_tab and net_tab.has_method("refresh_net_tab"):
				net_tab.refresh_net_tab()
		)
	if grid_tab.has_signal("go_to_desk_requested"):
		grid_tab.go_to_desk_requested.connect(func(): switch_tab(int(Global.Tab.MAIN)))
	if grid_tab.has_signal("open_deep_scan_requested"):
		grid_tab.open_deep_scan_requested.connect(func():
			_dismiss_transient_overlays(true)
			deep_scan_overlay.open()
		)
	if grid_tab.has_signal("start_story_sector_requested"):
		grid_tab.start_story_sector_requested.connect(_on_story_trial_requested)
	if grid_tab.has_signal("open_agent_stats_requested"):
		grid_tab.open_agent_stats_requested.connect(func():
			switch_tab(int(Global.Tab.AGENT))
			if agent_tab:
				agent_tab.open_stats_page()
		)
	
	# Tab 5: Agent Tab wiring
	agent_tab.open_creator_requested.connect(_on_open_creator)
	if agent_tab.has_signal("corrupted_loadout_tapped"):
		agent_tab.corrupted_loadout_tapped.connect(_on_corrupted_loadout_tapped)
	if agent_tab.has_signal("stats_applied"):
		agent_tab.stats_applied.connect(_on_agent_stats_applied)
	Global.level_up.connect(_on_global_level_up)
	
	# Battle HUD wiring
	battle_hud.battle_finished.connect(_on_battle_finished)
	battle_hud.open_order_drawer_requested.connect(_on_open_order_drawer)
	if battle_hud.has_signal("pause_requested"):
		battle_hud.pause_requested.connect(_on_battle_pause_requested)
	if battle_hud.has_signal("pause_resumed"):
		battle_hud.pause_resumed.connect(_on_battle_pause_resumed)
	if battle_hud.has_signal("restart_battle_requested"):
		battle_hud.restart_battle_requested.connect(_on_battle_restart_requested)
	if battle_hud.has_signal("retreat_battle_requested"):
		battle_hud.retreat_battle_requested.connect(_on_battle_retreat_requested)
	
	# Order Drawer wiring
	order_drawer.order_updated.connect(func(new_hand):
		battle_hud.current_hand = new_hand
		battle_hud._refresh_hand_ui()
	)
	order_drawer.resume_battle_requested.connect(_on_order_drawer_resumed)
	
	# Staging & Sector wiring
	if ready_staging_overlay:
		ready_staging_overlay.port_in_confirmed.connect(_on_staging_confirmed)
		if ready_staging_overlay.has_signal("canceled"):
			ready_staging_overlay.canceled.connect(_on_staging_canceled)
		if ready_staging_overlay.has_signal("go_to_desk_requested"):
			ready_staging_overlay.go_to_desk_requested.connect(func(): switch_tab(int(Global.Tab.MAIN)))
		if ready_staging_overlay.has_signal("edit_folder_requested"):
			ready_staging_overlay.edit_folder_requested.connect(func():
				switch_tab(int(Global.Tab.AGENT))
				agent_tab._switch_page(2)
			)
	if sector_overlay:
		sector_overlay.sector_selected.connect(_on_sector_selected)
	
	# Victory Banner wiring
	if victory_banner:
		victory_banner.continue_pressed.connect(_on_victory_banner_continue)
		victory_banner.return_to_pet_pressed.connect(_on_victory_banner_closed)
	
	# Alerts & Onboarding
	Global.virus_alert.connect(_on_virus_alert)
	if encounter_alert:
		encounter_alert.port_in_requested.connect(_on_alert_port_in)
	if character_creator_overlay:
		character_creator_overlay.customization_completed.connect(_on_customization_completed)
		if character_creator_overlay.has_signal("port_in_tutorial_requested"):
			character_creator_overlay.port_in_tutorial_requested.connect(_on_onboarding_tutorial)
		if character_creator_overlay.has_signal("open_agent_creator_requested"):
			character_creator_overlay.open_agent_creator_requested.connect(_on_intro_open_creator)
	if agent_creator_overlay:
		agent_creator_overlay.appearance_confirmed.connect(_on_appearance_customized)
	if settings_overlay:
		if settings_overlay.has_signal("replay_setup_requested"):
			settings_overlay.replay_setup_requested.connect(replay_setup)
		settings_overlay.switch_agent_requested.connect(_on_open_creator)
		if settings_overlay.has_signal("debug_overlay_toggled"):
			settings_overlay.debug_overlay_toggled.connect(func(enabled: bool):
				if debug_overlay:
					debug_overlay.visible = enabled
			)
	
	# Debug Overlay hidden by default for clean mobile UI (toggle via Settings, F12, backtick, or F9)
	if debug_overlay:
		debug_overlay.visible = false
		debug_overlay.main_controller = self
	if settings_overlay and settings_overlay.has_method("set_debug_toggle_state"):
		settings_overlay.set_debug_toggle_state(false)

	get_tree().set_quit_on_go_back(false)
	get_viewport().size_changed.connect(_apply_safe_area_insets)
	_apply_safe_area_insets()
	
	# Button press animation for UI controls (scoped via UIManager, not global node_added)
	if top_nav_bar:
		top_nav_bar.set_meta("ui_floor_skip_scale", true)
	if bottom_dock:
		bottom_dock.set_meta("ui_floor_skip_scale", true)
	if Global.has_signal("large_text_changed") and not Global.large_text_changed.is_connected(_on_large_text_changed):
		Global.large_text_changed.connect(_on_large_text_changed)
	UIManager.style_ui_subtree.call_deferred(self)
	if main_tab and main_tab.get("hero_portin_btn"):
		UiFx.pulse_glow(main_tab.hero_portin_btn)

	# Default tab
	switch_tab(int(Global.Tab.MAIN))
	
	# Check first-boot onboarding
	if not Global.setup_done:
		tab_views.visible = false
		top_nav_bar.visible = false
		if bottom_dock: bottom_dock.visible = false
		_start_first_boot_intro()
	else:
		# Setup already done: show the normal game screen, not the intro
		tab_views.visible = true
		top_nav_bar.visible = true
		if bottom_dock: bottom_dock.visible = true
		if character_creator_overlay:
			character_creator_overlay.visible = false
		call_deferred("_maybe_trigger_pending_ch1_2_debrief")
		call_deferred("_maybe_trigger_lv4_gatekeeper_reveal")
		SoundManager.start_hub_bgm()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_request()

func _apply_safe_area_insets() -> void:
	var top_px := 0.0
	var bottom_px := 0.0
	var left_px := 0.0
	var right_px := 0.0
	if DisplayServer.get_name() != "headless":
		var win_size := DisplayServer.window_get_size()
		var vp_size := get_viewport_rect().size
		var safe := DisplayServer.get_display_safe_area()
		if win_size.x > 0 and win_size.y > 0 and safe.size.x > 0 and safe.size.y > 0 and vp_size.x > 0.0 and vp_size.y > 0.0:
			var sx := vp_size.x / float(win_size.x)
			var sy := vp_size.y / float(win_size.y)
			left_px = maxf(0.0, float(safe.position.x) * sx)
			top_px = maxf(0.0, float(safe.position.y) * sy)
			right_px = maxf(0.0, float(win_size.x - (safe.position.x + safe.size.x)) * sx)
			bottom_px = maxf(0.0, float(win_size.y - (safe.position.y + safe.size.y)) * sy)
		# Keep the dock and the battle buttons out of the Android swipe-up gesture strip.
		bottom_px = SheetKit.bottom_inset(bottom_px)
	if net_tab and net_tab.has_method("apply_safe_area"):
		net_tab.apply_safe_area(top_px, bottom_px, left_px, right_px)
	if shell_vbox:
		if _net_fullscreen_active:
			shell_vbox.offset_left = 0.0
			shell_vbox.offset_top = 0.0
			shell_vbox.offset_right = 0.0
			shell_vbox.offset_bottom = 0.0
		else:
			shell_vbox.offset_left = left_px
			shell_vbox.offset_top = top_px
			shell_vbox.offset_right = -right_px
			shell_vbox.offset_bottom = -bottom_px
	if battle_hud and battle_hud.has_method("apply_safe_area"):
		battle_hud.apply_safe_area(top_px, bottom_px, left_px, right_px)

func _handle_back_request() -> bool:
	if UIManager.handle_back():
		return true
	if _desk_tut_overlay and _desk_tut_overlay.visible:
		return true
	if debug_overlay and debug_overlay.visible and debug_overlay.main_panel and debug_overlay.main_panel.visible:
		debug_overlay._collapse()
		return true
	if battle_hud and battle_hud.visible:
		if battle_hud.cam_debug_panel and battle_hud.cam_debug_panel.visible:
			battle_hud._close_camera_debug_panel()
			return true
		if battle_hud.debug_panel and battle_hud.debug_panel.visible:
			battle_hud.debug_panel.visible = false
			return true
		if battle_hud.has_method("is_pause_menu_open") and battle_hud.is_pause_menu_open():
			battle_hud.close_pause_menu(true)
			return true
	if order_drawer and order_drawer.visible:
		order_drawer._on_resume()
		return true
	if agent_creator_overlay and agent_creator_overlay.visible and not (character_creator_overlay and character_creator_overlay.visible):
		agent_creator_overlay._on_close_pressed()
		return true
	if theme_drawer and theme_drawer.visible:
		theme_drawer.close()
		return true
	if enemy_library_overlay and enemy_library_overlay.visible:
		enemy_library_overlay.close()
		return true
	if deep_scan_overlay and deep_scan_overlay.visible:
		deep_scan_overlay.close()
		return true
	if settings_overlay and settings_overlay.visible and not settings_overlay.open_as_page.is_valid():
		settings_overlay.close()
		return true
	if case_overlay and case_overlay.visible:
		case_overlay.close_case_file()
		return true
	if sector_overlay and sector_overlay.visible:
		sector_overlay.close()
		return true
	if ready_staging_overlay and ready_staging_overlay.visible:
		ready_staging_overlay._on_cancel_pressed()
		return true
	if encounter_alert and encounter_alert.visible:
		encounter_alert._on_later_pressed()
		return true
	if story_dialogue and story_dialogue.visible:
		story_dialogue.close()
		return true
	if main_tab and main_tab.is_visible_in_tree() and main_tab.add_modal and main_tab.add_modal.visible:
		main_tab._on_modal_cancel()
		return true
	if shop_tab and shop_tab.is_visible_in_tree() and shop_tab.modal and shop_tab.modal.visible:
		shop_tab.modal.visible = false
		return true
	if battle_hud and battle_hud.visible and battle_hud.arena_3d and battle_hud.arena_3d.is_battle_active:
		_on_battle_pause_requested()
		return true
	if tab_views and tab_views.visible and int(Global.current_tab) != int(Global.Tab.MAIN):
		switch_tab(int(Global.Tab.MAIN))
		return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F12 or event.keycode == KEY_QUOTELEFT:
			if debug_overlay:
				debug_overlay.visible = not debug_overlay.visible
				if settings_overlay and settings_overlay.has_method("set_debug_toggle_state"):
					settings_overlay.set_debug_toggle_state(debug_overlay.visible)
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if _handle_back_request():
				get_viewport().set_input_as_handled()

func switch_tab(tab_idx: int) -> void:
	if tab_idx == int(Global.Tab.NET) and not Global.is_net_shop_online():
		UIManager.show_toast("⊘ External Net is offline until Chapter 2.")
		return
	_dismiss_transient_overlays(true)
	if tab_idx != int(Global.Tab.SETTINGS):
		_last_non_settings_tab = tab_idx
	Global.set_tab(tab_idx as Global.Tab)
	var _was_visible: bool = tab_idx >= 0 and tab_idx < tabs.size() and tabs[tab_idx].visible
	for i in range(tabs.size()):
		tabs[i].visible = (i == tab_idx)
	if not _was_visible and tab_idx >= 0 and tab_idx < tabs.size():
		UiFx.enter_screen(tabs[tab_idx])
	top_nav_bar.set_active_tab(tab_idx)
	if bottom_dock:
		bottom_dock.set_active_tab(tab_idx)
	
	# Refresh active tab content
	match tab_idx:
		Global.Tab.MAIN:
			main_tab.refresh_all()
			call_deferred("_maybe_trigger_pending_ch1_2_debrief")
			call_deferred("_maybe_trigger_lv4_gatekeeper_reveal")
		Global.Tab.TALK:
			talk_tab._update_header()
			talk_tab.refresh_portrait("normal")
		Global.Tab.GRID:
			grid_tab.refresh_hub()
			call_deferred("_maybe_trigger_lv4_gatekeeper_reveal")
		Global.Tab.NET:
			if net_tab and net_tab.has_method("refresh_net_tab"):
				net_tab.refresh_net_tab()
		Global.Tab.AGENT:
			agent_tab.refresh_agent_tab()
	if tab_idx != int(Global.Tab.NET) and _net_fullscreen_active:
		_net_fullscreen_active = false
		_apply_safe_area_insets()

func _on_net_fullscreen_requested(enabled: bool) -> void:
	_net_fullscreen_active = enabled
	if top_nav_bar:
		top_nav_bar.visible = not enabled
	if bottom_dock:
		bottom_dock.visible = not enabled
	_apply_safe_area_insets()

func _on_help_requested() -> void:
	SoundManager.play_confirm()
	_on_open_story()

func _on_open_story() -> void:
	var cur_ch := int(Global.p2.get("story_chapter", 1))
	if cur_ch >= 2 and not StoryManager.is_net_tour_done():
		UIManager.show_toast("◎ Head to NET > NET 2.0 HOME BASE to tour the plaza with IRIS!")
		return
	var target_ch := mini(cur_ch, StoryManager.MAX_RELEASED_CHAPTER)
	_on_open_story_chapter(target_ch)

func _on_open_story_chapter(ch_id: int) -> void:
	if not StoryManager.is_chapter_released(ch_id) or DialogueManager.get_chapter(ch_id).is_empty():
		UIManager.show_toast("⊘ Chapter %d story is coming soon!" % ch_id)
		return
	_dismiss_transient_overlays(true)
	if story_dialogue:
		story_dialogue.play_chapter(ch_id)

func _on_story_sequence_completed(seq_id: String) -> void:
	if seq_id == "ch1_2_debrief":
		if main_tab:
			main_tab.refresh_all()
		call_deferred("_show_desk_hp_spotlight")
	elif seq_id == "ch1_2_backdoor":
		if main_tab:
			main_tab.refresh_all()
		call_deferred("_show_grid_tab_scan_spotlight")
	elif seq_id == "ch1_3_agent_intro":
		call_deferred("_show_agent_tab_spotlight")
	elif seq_id == "ch1_3_loadout_explain":
		call_deferred("_show_loadout1_spotlight")
	elif seq_id == "ch1_3_loadout_corrupted":
		_launch_battle_direct({
			"id": "ch1_3_loadout_purge",
			"area": "task",
			"name": "CH 1.3 // LOADOUT CACHE PURGE",
			"enemies": [["snoozle", 4, 0], ["adware", 5, 2]],
			"traps": {},
			"reward": "Cannon",
			"tokens": 45,
			"exp": 210,
			"is_loadout_purge": true
		})
	elif seq_id == "ch1_3_post_worm":
		switch_tab(int(Global.Tab.MAIN))
		call_deferred("_start_app_tour")
	elif seq_id == "ch1_4_levelup_gate":
		if int(Global.p2.get("story_chapter", 1)) == 1 and not bool(Global.p2.get("ch1_token_guide_tut_seen", false)):
			call_deferred("_show_token_guide_spotlight")
		else:
			switch_tab(int(Global.Tab.GRID))
			if grid_tab:
				grid_tab.refresh_hub()
			call_deferred("_maybe_trigger_lv4_gatekeeper_reveal")
	elif seq_id == "ch1_4_gatekeeper_reveal":
		if Global.get_stat_points_available() > 0:
			_awaiting_ch1_4_stats_alloc = true
			call_deferred("_show_top_avatar_levelup_spotlight")
		else:
			Global.p2["ch1_4_tile_intro_seen"] = true
			SaveManager.save_game()
			if story_dialogue:
				story_dialogue.play_sequence("ch1_4_grid_bonus_hazard", DialogueManager.get_lines("ch1_4_grid_bonus_hazard"))
	elif seq_id == "ch1_4_grid_bonus_hazard":
		_launch_ch1_4_tile_tutorial()
	elif seq_id == "ch1_5_trial":
		_launch_ch1_5_elements_trial()
	elif seq_id == "ch1_6_gatekeeper":
		_on_sector_selected(0)
	elif seq_id == "ch1_2_worm_found":
		_launch_battle_direct({
			"id": "ch1_2_worm_tut",
			"area": "task",
			"name": "CH 1.2 // APP CORE WORM",
			"enemies": [["worm", 4, 0], ["worm", 5, 2]],
			"traps": {},
			"reward": "QuickShot",
			"tokens": 40,
			"exp": 180,
			"is_chip_tutorial": true
		})

func _on_intro_open_creator() -> void:
	_dismiss_transient_overlays(true)
	if agent_creator_overlay:
		agent_creator_overlay.open_creator(true)

func _on_open_creator() -> void:
	_dismiss_transient_overlays(true)
	if agent_creator_overlay:
		agent_creator_overlay.open_creator(false)
	elif character_creator_overlay:
		character_creator_overlay.visible = true
		character_creator_overlay.start_creator()

func _on_appearance_customized(look_dict: Dictionary) -> void:
	var old_cid: String = Global.get_character_id()
	var old_name: String = Global.shown_agent_name()
	var cid := AgentRoster.infer_id_from_legacy_look(look_dict)
	Global.set_character_id(cid)
	SaveManager.save_game()
	if old_cid != cid and Global.setup_done:
		UIManager.show_toast("◈ PROPER DISMISSAL: %s safely encrypted & archived on Net 2.0. Syncing %s..." % [old_name, Global.shown_agent_name()], 4.0)
	if battle_hud and battle_hud.arena_3d:
		battle_hud.arena_3d.refresh_hero_model()
	if character_creator_overlay and character_creator_overlay.visible:
		character_creator_overlay.resume_after_customization({"character_id": cid})
	else:
		main_tab.refresh_all()
		top_nav_bar._update_all_stats()
		if agent_tab and agent_tab.has_method("refresh_all"):
			agent_tab.refresh_all()
		if talk_tab and talk_tab.has_method("refresh_portrait"):
			talk_tab.refresh_portrait()
		agent_tab.refresh_agent_tab()

func _on_start_battle_requested(config: Dictionary) -> void:
	_dismiss_transient_overlays(true)
	pending_battle_config = config
	var is_forced: bool = bool(config.get("forced_encounter", false))
	if is_forced or ready_staging_overlay == null:
		_launch_battle_direct(config)
	else:
		ready_staging_overlay.open(config)

func _on_staging_canceled() -> void:
	if net_tab and net_tab.has_method("reset_engaged_viruses"):
		net_tab.reset_engaged_viruses()

func _on_staging_confirmed(_sec_idx: int = 0, _wave_idx: int = 0, _sec_name: String = "") -> void:
	_launch_battle_direct(pending_battle_config)

func _on_sector_selected(arg1, arg2 = null) -> void:
	if arg2 == null:
		var wave := int(arg1)
		if EnemyManager.has_story_trial(wave):
			_on_start_battle_requested(EnemyManager.build_story_trial_config(wave))
			return
	
	_on_start_battle_requested(EnemyManager.build_sector_battle_config(arg1, arg2))

func _battle_requires_stake(config: Dictionary) -> bool:
	if bool(config.get("is_tutorial", false)) or bool(config.get("is_chip_tutorial", false)) or bool(config.get("is_tile_tutorial", false)) or bool(config.get("is_element_tutorial", false)):
		return false
	return true

func _launch_battle_direct(config: Dictionary) -> void:
	_dismiss_transient_overlays(true)
	if _battle_requires_stake(config):
		if not Global.can_afford_port_in():
			if net_tab and net_tab.has_method("reset_engaged_viruses"):
				net_tab.reset_engaged_viruses()
			SoundManager.play_cancel()
			switch_tab(int(Global.Tab.MAIN))
			if main_tab and main_tab.speech_text:
				main_tab.speech_text.text = "\"PET HP is below %d HP! Feed me a SNACK before Porting In.\"" % Global.get_port_in_stake()
			return
		_active_battle_stake = Global.stake_pet_hp_for_port_in()
	else:
		_active_battle_stake = 0
	last_battle_config = config.duplicate(true)
	_start_at_full_hp()
	if port_in_overlay:
		port_in_overlay.play_port_in(config.get("name", "Task Sector"), func():
			_dismiss_transient_overlays(true)
			tab_views.visible = false
			top_nav_bar.visible = false
			if bottom_dock: bottom_dock.visible = false
			battle_hud.start_battle(config)
			if battle_hud and battle_hud.arena_3d:
				battle_hud.arena_3d.set_paused(true)
		, func():
			if battle_hud and battle_hud.arena_3d and not (order_drawer and order_drawer.visible) and not (battle_hud.has_method("is_pause_menu_open") and battle_hud.is_pause_menu_open()):
				battle_hud.arena_3d.set_paused(false)
		)
	else:
		_dismiss_transient_overlays(true)
		tab_views.visible = false
		top_nav_bar.visible = false
		if bottom_dock: bottom_dock.visible = false
		battle_hud.start_battle(config)

## Every fight starts at full HP (sandbox, tutorial, story, BATTLE AGAIN, retry and restart).
## HP used to carry over from the last fight, so a close win made the next fight start low.
func _start_at_full_hp() -> void:
	var bmax: int = ModService.get_battle_max_hp()
	if Global.hp != bmax:
		Global.hp = bmax
		Global.stats_changed.emit(Global.hp, Global.max_hp, Global.tokens, Global.exp_points)
		SaveManager.save_game()

func _on_battle_finished(victory: bool, rewards: Dictionary) -> void:
	_last_battle_victory = victory
	if not victory and not (battle_hud and battle_hud.visible):
		return   # stale defeat with no battle on screen: do not show EMERGENCY PORT-OUT
	get_tree().paused = false
	if battle_hud and battle_hud.arena_3d:
		battle_hud.arena_3d.end_think()
	if order_drawer:
		order_drawer.force_close()
	if battle_hud and battle_hud.has_method("close_pause_menu"):
		battle_hud.close_pause_menu(false)
	if battle_hud and battle_hud.arena_3d:
		battle_hud.arena_3d.set_paused(false)
	# Keep the arena on screen behind the result sheet (it is hidden when the sheet closes)
	if not (victory_banner and victory):
		battle_hud.visible = false
		UIManager.set_battle_active(false)
	EventManager.notify_battle_finished(victory, rewards)

	var stake_cost := _active_battle_stake
	var stake_returned := 0
	if _active_battle_stake > 0:
		if victory:
			# Full 100% PET HP stake refund on ANY Victory + +5 Synapse on Boss or S-Rank wins!
			stake_returned = Global.return_pet_hp_stake(_active_battle_stake, 1.0)
			if bool(rewards.get("is_boss", false)) or str(rewards.get("buster_rank", "")) == "S":
				Global.boost_sync(5.0)
		else:
			# Gentler defeat penalty: refund 50% (only -10 PET HP lost) + never soft-lock below port-in floor
			stake_returned = Global.return_pet_hp_stake(_active_battle_stake, 0.5)
			if Global.pet_hp < Global.get_port_in_stake():
				Global.restore_pet_hp(25 - Global.pet_hp)
				UIManager.show_toast("⊕ IRIS Emergency Reboot: PET HP restored to 25!")
		_active_battle_stake = 0

	if victory:
		Global.record_quest_progress("battle_win", 1)
	if int(rewards.get("parries", 0)) > 0:
		Global.record_quest_progress("parry", int(rewards.get("parries", 0)))

	var is_tut := bool(rewards.get("is_tutorial", last_battle_config.get("is_tutorial", false)))
	var is_sandbox := bool(rewards.get("is_sandbox", last_battle_config.get("is_sandbox", false)))
	print("[AUTOTEST] RESULT victory=%s sandbox=%s name=%s hp=%d" % [str(victory), str(is_sandbox), str(last_battle_config.get("name", "?")), Global.hp])

	# Once-only and once-a-day rewards. Stored in p2 (already saved as a whole), so old saves
	# without these keys simply count as "not claimed yet".
	if victory:
		var won_id := str(last_battle_config.get("id", ""))
		QuestManager.notify("battle", won_id, 1)
		QuestManager.notify("battle", "any", 1)
		if int(rewards.get("pa_count", 0)) > 0:
			QuestManager.notify("pa", "any", int(rewards.get("pa_count", 0)))
		if won_id == "daily_encounter" and int(last_battle_config.get("tokens", 0)) > 0:
			Global.p2["daily_patrol_day"] = Global.today_key()
		elif won_id == "daily_hard_encounter" and int(last_battle_config.get("tokens", 0)) > 0:
			Global.p2["daily_hard_day"] = Global.today_key()
		elif won_id == "ch1_2_worm_tut":
			if Global.get_ch1_stage() in ["1.1_boot", "1.2_scan", "1.2_worm"]:
				Global.set_ch1_stage("1.3_loadout")
			if not bool(Global.p2.get("ch1_3_agent_tour_seen", false)):
				_pending_ch1_3_agent_tour = true
		elif won_id == "ch1_3_loadout_purge":
			if Global.get_ch1_stage() == "1.3_loadout":
				Global.set_ch1_stage("1.4_levelup")
			Global.set_active_loadout(0)
			if agent_tab and agent_tab.has_method("refresh_agent_tab"):
				agent_tab.refresh_agent_tab()
			if not bool(Global.p2.get("ch1_3_post_worm_seen", false)):
				_pending_ch1_3_post_worm = true
		elif won_id == "alert_encounter":
			Global.p2["news_trojan_beaten_day"] = Global.today_key()
		elif won_id.begins_with("scan_intercept") and int(last_battle_config.get("exp", 0)) > 0:
			Global.note_scan_exp_win()
		elif won_id == "gatekeeper_patrol":
			Global.note_gatekeeper_patrol_win()
		var b_rank := str(rewards.get("buster_rank", "7"))
		if is_tut or won_id == "tutorial_trojan":
			StoryManager.set_subchapter_rank(1, 1, b_rank)
		elif won_id == "ch1_2_worm_tut":
			StoryManager.set_subchapter_rank(1, 2, b_rank)
		elif won_id == "ch1_3_loadout_purge":
			StoryManager.set_subchapter_rank(1, 3, b_rank)
		elif won_id == "ch1_4_tile_tut":
			Global.p2["ch1_4_cleared"] = true
			StoryManager.set_subchapter_rank(1, 4, b_rank)
			if not bool(Global.p2.get("ch1_5_cleared", false)):
				_pending_ch1_5_transition = true
		elif won_id == "ch1_5_stats_trial":
			Global.p2["ch1_5_cleared"] = true
			StoryManager.set_subchapter_rank(1, 5, b_rank)
			if not bool(Global.p2.get("ch1_6_trial_seen", false)):
				_pending_ch1_6_transition = true
		elif won_id == "task_wave_0":
			StoryManager.set_subchapter_rank(1, 6, b_rank)
		elif won_id == "gatekeeper_sub1_6" or won_id == "gatekeeper_patrol":
			StoryManager.set_subchapter_rank(1, 6, b_rank)
		var s_ch := int(last_battle_config.get("story_chapter", 0))
		var s_sub := int(last_battle_config.get("story_subchapter", 0))
		if s_ch >= 2 and s_sub >= 1:
			StoryManager.set_subchapter_rank(s_ch, s_sub, b_rank)
			if not bool(last_battle_config.get("is_replay", false)):
				StoryManager.mark_subchapter_cleared(s_ch, s_sub)
		if is_tut and not bool(Global.p2.get("ch1_2_hp_synapse_tour_seen", false)):
			_pending_ch1_2_debrief = true
		if is_tut and int(last_battle_config.get("tokens", 0)) > 0:
			Global.p2["tutorial_reward_paid"] = true
		SaveManager.save_game()

	if victory and is_tut:
		_pending_tutorial_desk_handoff = true
		for ti in range(Global.todos.size()):
			if Global.todos[ti].get("id") == "t2" and not Global.todos[ti].get("done", false):
				Global.toggle_todo(ti)
				break

	var unlocked_scrap_title := ""
	var unlocked_chapter := 0
	var fc_bounty: Dictionary = {}
	var s_bounty: int = 0
	if victory and not is_sandbox:
		var wave_key := str(rewards.get("wave_key", last_battle_config.get("wave_key", "")))
		if wave_key != "":
			Global.record_wave_rank(wave_key, str(rewards.get("buster_rank", "7")))
			fc_bounty = Global.claim_sector_first_clear(wave_key)
			if str(rewards.get("buster_rank", "")) == "S":
				s_bounty = Global.claim_sector_s_bounty(wave_key)
		var target_scrap := str(rewards.get("scrap", last_battle_config.get("scrap", "")))
		var is_daily_practice := (str(last_battle_config.get("id", "")) in ["daily_encounter", "daily_hard_encounter", "scan_intercept"] and int(last_battle_config.get("tokens", 0)) == 0)
		var decoded_id := ""
		if target_scrap != "" and not Global.scraps_found.has(target_scrap):
			Global.unlock_scrap(target_scrap)
			decoded_id = target_scrap
		elif not is_tut and not is_daily_practice:
			var cur_ch := mini(int(Global.p2.get("story_chapter", 1)), StoryManager.MAX_RELEASED_CHAPTER)
			for sc in CaseFileController.ALL_SCRAPS:
				if int(sc["ch"]) <= cur_ch and not Global.scraps_found.has(sc["id"]):
					Global.unlock_scrap(sc["id"])
					decoded_id = str(sc["id"])
					break
		if decoded_id != "":
			for sc in CaseFileController.ALL_SCRAPS:
				if str(sc["id"]) == decoded_id:
					unlocked_scrap_title = str(sc["title"])
					break
		var next_ch := int(rewards.get("next_chapter", last_battle_config.get("next_chapter", 0)))
		if next_ch > int(Global.p2.get("story_chapter", 1)):
			unlocked_chapter = mini(6, next_ch)
			Global.p2["story_chapter"] = unlocked_chapter
			if unlocked_chapter >= 2:
				Global.p2["ch1_stage"] = "done"
				if agent_tab and agent_tab.has_method("refresh_agent_tab"):
					agent_tab.refresh_agent_tab()
			_pending_story_chapter = unlocked_chapter
			SaveManager.save_game()

	if victory and victory_banner:
		var is_boss := bool(rewards.get("is_boss", last_battle_config.get("boss", false)))
		var wave := int(rewards.get("wave", last_battle_config.get("wave", 0)))
		var won_id_str := str(last_battle_config.get("id", ""))
		var is_net_return: bool = str(last_battle_config.get("return_to_net_node", "")) != ""
		var is_story_advance: bool = is_tut or _pending_ch1_2_debrief or _pending_ch1_3_agent_tour or _pending_ch1_3_post_worm or _pending_lv4_gatekeeper_reveal or _pending_ch1_5_transition or _pending_ch1_6_transition or unlocked_chapter > 0 or (won_id_str in ["ch1_2_worm_tut", "ch1_3_loadout_purge", "ch1_4_tile_tut", "ch1_5_stats_trial", "task_wave_0"] and not bool(last_battle_config.get("is_replay", false)))
		victory_banner.show_victory(wave, 1, int(rewards.get("tokens", 0)), str(rewards.get("drop", "")), is_boss, str(rewards.get("buster_rank", "7")), {
			"exp": rewards.get("exp", 0),
			"is_story_advance": is_story_advance,
			"is_net_return": is_net_return,
			"rank_mult": rewards.get("rank_mult", 1.0),
			"lvl_res": rewards.get("lvl_res", {"leveled_up": false, "new_level": Global.level, "hp_gained": 0}),
			"name": str(rewards.get("name", last_battle_config.get("name", "Tensor Sector"))),
			"is_tutorial": is_tut,
			"unlocked_scrap_title": unlocked_scrap_title,
			"unlocked_chapter": unlocked_chapter,
			"damage": rewards.get("damage", 0),
			"moves": rewards.get("moves", 0),
			"time": rewards.get("time", 0.0),
			"parries": rewards.get("parries", 0),
			"counters": rewards.get("counters", 0),
			"style_events": rewards.get("style_events", 0),
			"bonus_loot_label": str(rewards.get("bonus_loot_label", "")),
			"stake_cost": stake_cost,
			"stake_returned": stake_returned,
			"first_clear_label": str(fc_bounty.get("label", "")),
			"s_rank_bounty": s_bounty
		})
	elif not victory and victory_banner:
		victory_banner.show_defeat(stake_cost)
	else:
		_on_victory_banner_closed()

func _on_victory_banner_continue() -> void:
	var was_defeat := false
	if battle_hud:
		battle_hud.visible = false
	if victory_banner:
		was_defeat = victory_banner.is_defeat_mode
		victory_banner.is_defeat_mode = false
		victory_banner.visible = false
	if Global.hp <= 0:
		Global.hp = Global.max_hp
		SaveManager.save_game()
	if not was_defeat and (str(last_battle_config.get("return_to_net_node", "")) != "" or _pending_story_chapter > 0 or _pending_ch1_2_debrief or _pending_ch1_3_agent_tour or _pending_ch1_3_post_worm or _pending_lv4_gatekeeper_reveal or _pending_ch1_5_transition or _pending_ch1_6_transition or (str(last_battle_config.get("id", "")) in ["ch1_2_worm_tut", "ch1_3_loadout_purge", "ch1_4_tile_tut", "ch1_5_stats_trial", "task_wave_0"] and not bool(last_battle_config.get("is_replay", false)))):
		_on_victory_banner_closed()
		return
	if was_defeat and _battle_requires_stake(last_battle_config) and not Global.can_afford_port_in():
		tab_views.visible = true
		top_nav_bar.visible = true
		if bottom_dock: bottom_dock.visible = true
		switch_tab(int(Global.Tab.MAIN))
		return
	if not last_battle_config.is_empty() and (not bool(last_battle_config.get("is_tutorial", false)) or was_defeat):
		var next_cfg := last_battle_config.duplicate(true)
		var cfg_id := str(next_cfg.get("id", ""))
		var already_claimed := false
		if cfg_id == "alert_encounter" and str(Global.p2.get("news_trojan_beaten_day", "")) == Global.today_key():
			already_claimed = true
		elif bool(next_cfg.get("is_tutorial", false)) and grid_tab.tutorial_reward_done():
			already_claimed = true
		if cfg_id == "daily_encounter":
			next_cfg = GridPatrolModes.build_daily_config()
		elif cfg_id == "daily_hard_encounter":
			next_cfg = GridPatrolModes.build_daily_hard_config()
		elif already_claimed:
			next_cfg["tokens"] = 0
			next_cfg["exp"] = 0
			next_cfg["reward"] = ""
			next_cfg["scrap"] = ""
			if not str(next_cfg.get("name", "")).ends_with("// PRACTICE"):
				next_cfg["name"] = str(next_cfg.get("name", "Sector")) + " // PRACTICE"
		_launch_battle_direct(next_cfg)
	else:
		_on_victory_banner_closed()

func _on_victory_banner_closed() -> void:
	if battle_hud:
		battle_hud.visible = false
	UIManager.set_battle_active(false)
	if victory_banner:
		victory_banner.visible = false
	if Global.hp <= 0 or Global.hp > Global.max_hp:
		Global.hp = Global.max_hp
		Global.stats_changed.emit(Global.hp, Global.max_hp, Global.tokens, Global.exp_points)
		SaveManager.save_game()
	tab_views.visible = true
	top_nav_bar.visible = true
	if bottom_dock: bottom_dock.visible = true
	SoundManager.start_hub_bgm()
	if _pending_tutorial_desk_handoff:
		_pending_tutorial_desk_handoff = false
		switch_tab(int(Global.Tab.MAIN))
		var will_play_debrief: bool = _pending_ch1_2_debrief or (Global.get_ch1_stage() in ["1.1_boot", "1.2_scan"] and not bool(Global.p2.get("ch1_2_hp_synapse_tour_seen", false)))
		var continue_to_debrief := func():
			if main_tab and main_tab.has_method("show_post_tutorial_greeting"):
				main_tab.show_post_tutorial_greeting(not will_play_debrief)
			if talk_tab and talk_tab.has_method("show_post_tutorial_greeting"):
				talk_tab.show_post_tutorial_greeting()
			if will_play_debrief:
				_pending_ch1_2_debrief = false
				Global.set_ch1_stage("1.2_scan")
				Global.p2["ch1_2_desk_tour_seen"] = true
				Global.p2["ch1_2_hp_synapse_tour_seen"] = true
				SaveManager.save_game()
				if main_tab:
					main_tab.refresh_all()
				if story_dialogue:
					SoundManager.stop_voice()
					story_dialogue.play_sequence("ch1_2_debrief", DialogueManager.get_lines("ch1_2_debrief"))
		if will_play_debrief and not bool(Global.p2.get("agent_trial_offered", false)):
			Global.p2["agent_trial_offered"] = true
			SaveManager.save_game()
			_show_agent_trial_prompt(continue_to_debrief)
		else:
			continue_to_debrief.call()
	else:
		if _pending_ch1_3_agent_tour:
			_pending_ch1_3_agent_tour = false
			Global.p2["ch1_3_agent_tour_seen"] = true
			SaveManager.save_game()
			switch_tab(int(Global.Tab.MAIN))
			if story_dialogue:
				story_dialogue.play_sequence("ch1_3_agent_intro", DialogueManager.get_lines("ch1_3_agent_intro"))
			return
		var return_net_node := str(last_battle_config.get("return_to_net_node", ""))
		if return_net_node != "" and not _pending_ch1_3_post_worm and _pending_story_chapter <= 0 and not _pending_ch1_5_transition and not _pending_ch1_6_transition and not _pending_lv4_gatekeeper_reveal:
			var return_pos = last_battle_config.get("return_to_net_pos", null)
			var return_bid := str(last_battle_config.get("id", ""))
			last_battle_config["return_to_net_node"] = ""
			switch_tab(int(Global.Tab.NET))
			if _last_battle_victory and net_tab:
				if return_bid != "" and net_tab.has_method("mark_visit_enemy_cleared"):
					net_tab.mark_visit_enemy_cleared(return_net_node, return_bid)
				QuestManager.notify("zone_battle", return_net_node, 1)
				NetBountyService.record_zone_win(return_net_node)
			if net_tab and net_tab.has_method("enter_node"):
				net_tab.enter_node(return_net_node, return_pos, true)
			if net_tab and net_tab.has_method("notify_battle_returned"):
				net_tab.notify_battle_returned(return_bid, _last_battle_victory)
			return
		switch_tab(int(Global.Tab.GRID))  # buttons say BATTLE HUB
		if _pending_ch1_3_post_worm:
			_pending_ch1_3_post_worm = false
			Global.p2["ch1_3_post_worm_seen"] = true
			SaveManager.save_game()
			if grid_tab:
				grid_tab.refresh_hub()
			if story_dialogue:
				story_dialogue.play_sequence("ch1_3_post_worm", DialogueManager.get_lines("ch1_3_post_worm"))
		elif _pending_story_chapter > 0:
			var ch_to_play := _pending_story_chapter
			_pending_story_chapter = 0
			if ch_to_play == 2:
				var shown := DialogueManager.play("ch1_6_daily_patrol_intro", func():
					if not bool(Global.p2.get("ch1_6_net_connect_tut_seen", false)):
						call_deferred("_show_net_tab_spotlight")
					elif grid_tab:
						grid_tab.show_chapter_complete_banner(1)
				)
				if not shown:
					if not bool(Global.p2.get("ch1_6_net_connect_tut_seen", false)):
						call_deferred("_show_net_tab_spotlight")
					elif grid_tab:
						grid_tab.show_chapter_complete_banner(1)
			elif StoryManager.is_chapter_released(ch_to_play):
				if story_dialogue:
					story_dialogue.play_chapter(ch_to_play)
			else:
				if grid_tab:
					grid_tab.show_chapter_complete_banner(ch_to_play - 1)
		elif _pending_ch1_5_transition:
			_pending_ch1_5_transition = false
			if grid_tab:
				grid_tab.refresh_hub()
			if not bool(Global.p2.get("ch1_5_trial_seen", false)) and story_dialogue:
				Global.p2["ch1_5_trial_seen"] = true
				SaveManager.save_game()
				story_dialogue.play_sequence("ch1_5_trial", DialogueManager.get_lines("ch1_5_trial"))
		elif _pending_ch1_6_transition:
			_pending_ch1_6_transition = false
			if grid_tab:
				grid_tab.refresh_hub()
			if not bool(Global.p2.get("ch1_6_trial_seen", false)) and story_dialogue:
				Global.p2["ch1_6_trial_seen"] = true
				SaveManager.save_game()
				story_dialogue.play_sequence("ch1_6_gatekeeper", DialogueManager.get_lines("ch1_6_gatekeeper"))
		elif _pending_lv4_gatekeeper_reveal or (int(Global.p2.get("story_chapter", 1)) == 1 and Global.level >= Global.STORY_GATE_LEVEL and Global.get_ch1_stage() in ["1.4_levelup", "1.3_breach"] and not bool(Global.p2.get("ch1_4_lv4_reveal_seen", false))):
			_pending_lv4_gatekeeper_reveal = false
			_trigger_lv4_gatekeeper_reveal()

func _ensure_ch1_guide() -> Ch1SpotlightGuide:
	if _ch1_guide == null:
		_ch1_guide = Ch1SpotlightGuide.new(self)
	return _ch1_guide

func _maybe_trigger_pending_ch1_2_debrief() -> void:
	_ensure_ch1_guide()._maybe_trigger_pending_ch1_2_debrief()

func _on_desk_tut_tapped(step_id: String = "") -> void:
	_ensure_ch1_guide()._on_desk_tut_tapped(step_id)

func _start_app_tour() -> void:
	_ensure_ch1_guide()._start_app_tour()

func _on_global_level_up(new_level: int, stats_gained: Dictionary) -> void:
	_ensure_ch1_guide()._on_global_level_up(new_level, stats_gained)

func _maybe_trigger_lv4_gatekeeper_reveal() -> void:
	_ensure_ch1_guide()._maybe_trigger_lv4_gatekeeper_reveal()

func _trigger_lv4_gatekeeper_reveal() -> void:
	_ensure_ch1_guide()._trigger_lv4_gatekeeper_reveal()

func _show_desk_hp_spotlight() -> void:
	_ensure_ch1_guide()._show_desk_hp_spotlight()

func _show_grid_tab_scan_spotlight() -> void:
	_ensure_ch1_guide()._show_grid_tab_scan_spotlight()

func _show_agent_tab_spotlight() -> void:
	_ensure_ch1_guide()._show_agent_tab_spotlight()

func _show_loadout1_spotlight() -> void:
	_ensure_ch1_guide()._show_loadout1_spotlight()

func _open_token_guide_modal() -> void:
	if _token_guide_modal == null or not is_instance_valid(_token_guide_modal):
		_token_guide_modal = TokenGuideModal.new()
		_token_guide_modal.name = "TokenGuideModal"
		_token_guide_modal.navigate_requested.connect(_on_token_guide_navigate)
		add_child(_token_guide_modal)
	_token_guide_modal.open_modal()

func _on_token_guide_navigate(target: String) -> void:
	match target:
		"shop_buy":
			switch_tab(int(Global.Tab.NET))
			if net_tab and net_tab.has_method("open_kairo_shop"):
				net_tab.open_kairo_shop("ALL", "KAIRO'S PROMPT MART")
		"shop_upgrade":
			switch_tab(int(Global.Tab.NET))
			if net_tab and net_tab.has_method("open_kairo_shop"):
				net_tab.open_kairo_shop("ALL", "KAIRO'S PROMPT MART")
			if shop_tab and shop_tab.has_method("_switch_view"):
				shop_tab._switch_view("upgrade")
		"agent_mods":
			switch_tab(int(Global.Tab.NET))
			if net_tab and net_tab.has_method("open_mod_forge"):
				net_tab.open_mod_forge()
		"grid_modes":
			switch_tab(int(Global.Tab.GRID))
			if grid_tab:
				grid_tab._hub_tab = "modes"
				grid_tab._apply_hub_tab()
		"net_home":
			switch_tab(int(Global.Tab.NET))
			if net_tab and net_tab.has_method("enter_home_base_node"):
				net_tab.enter_home_base_node()

func _show_token_guide_spotlight() -> void:
	_ensure_ch1_guide()._show_token_guide_spotlight()

func _show_top_avatar_levelup_spotlight() -> void:
	_ensure_ch1_guide()._show_top_avatar_levelup_spotlight()

func _show_net_tab_spotlight() -> void:
	_ensure_ch1_guide()._show_net_tab_spotlight()

func _show_agent_stats_upgrade_spotlight() -> void:
	_ensure_ch1_guide()._show_agent_stats_upgrade_spotlight()

func _on_any_dialogue_started(_id: String) -> void:
	_dismiss_transient_overlays(true)

func _on_any_overlay_opened(_overlay_id: StringName) -> void:
	_dismiss_transient_overlays(false)

func _dismiss_transient_overlays(hide_desk_tut: bool = true) -> void:
	if encounter_alert and encounter_alert.visible:
		if encounter_alert.has_method("force_hide"):
			encounter_alert.force_hide()
		else:
			encounter_alert.visible = false
	if hide_desk_tut and _desk_tut_overlay and _desk_tut_overlay.visible:
		_desk_tut_overlay.hide_overlay()

func _on_agent_stats_applied(_pts: int) -> void:
	if top_nav_bar and top_nav_bar.has_method("_update_level_up_highlight"):
		top_nav_bar._update_level_up_highlight()
	if _awaiting_ch1_4_stats_alloc and not bool(Global.p2.get("ch1_4_tile_intro_seen", false)):
		_awaiting_ch1_4_stats_alloc = false
		Global.p2["ch1_4_tile_intro_seen"] = true
		SaveManager.save_game()
		if story_dialogue:
			story_dialogue.play_sequence("ch1_4_grid_bonus_hazard", DialogueManager.get_lines("ch1_4_grid_bonus_hazard"))

func _launch_ch1_4_tile_tutorial() -> void:
	_launch_battle_direct({
		"id": "ch1_4_tile_tut",
		"area": "task",
		"name": "CH 1.4 // GRID BONUSES & HAZARDS",
		"enemies": [["trojan", 4, 1], ["blob", 5, 2]],
		"traps": {"0,1": "heal", "1,1": "overclock", "2,0": "spike", "2,2": "cracked", "1,0": "lava"},
		"reward": "Spread",
		"tokens": 45,
		"exp": 90,
		"is_tile_tutorial": true
	})

func _launch_ch1_5_elements_trial() -> void:
	if Global.get_prompt_stock("Clearout") < 2:
		Global.add_prompt_to_collection("Clearout", 2 - Global.get_prompt_stock("Clearout"))
	_launch_battle_direct({
		"id": "ch1_5_stats_trial",
		"area": "task",
		"name": "CH 1.5 // ELEMENTS & STATS TRIAL",
		"enemies": [["rootkit", 4, 0], ["keylogger", 5, 2]],
		"traps": {"0,1": "heal", "1,1": "overclock", "2,0": "spike", "2,2": "cracked", "1,0": "lava"},
		"hp_mult": 1.65,
		"dmg_mult": 0.90,
		"reward": "Clearout",
		"tokens": 65,
		"exp": 140,
		"is_element_tutorial": true,
		"guaranteed_prompts": ["Clearout", "Clearout"]
	})

func _on_story_trial_requested(w_idx: int) -> void:
	if w_idx == 0 and Global.get_ch1_stage() == "1.3_breach":
		if not bool(Global.p2.get("ch1_4_cleared", false)):
			if not bool(Global.p2.get("ch1_4_lv4_reveal_seen", false)):
				_trigger_lv4_gatekeeper_reveal()
				return
			if Global.has_method("is_ch1_4_stats_alloc_required") and Global.is_ch1_4_stats_alloc_required():
				_awaiting_ch1_4_stats_alloc = true
				call_deferred("_show_agent_stats_upgrade_spotlight")
				return
			if not bool(Global.p2.get("ch1_4_tile_intro_seen", false)) and story_dialogue:
				Global.p2["ch1_4_tile_intro_seen"] = true
				SaveManager.save_game()
				story_dialogue.play_sequence("ch1_4_grid_bonus_hazard", DialogueManager.get_lines("ch1_4_grid_bonus_hazard"))
				return
			_launch_ch1_4_tile_tutorial()
			return
		if not bool(Global.p2.get("ch1_5_cleared", false)):
			if not bool(Global.p2.get("ch1_5_trial_seen", false)) and story_dialogue:
				Global.p2["ch1_5_trial_seen"] = true
				SaveManager.save_game()
				story_dialogue.play_sequence("ch1_5_trial", DialogueManager.get_lines("ch1_5_trial"))
				return
			_launch_ch1_5_elements_trial()
			return
		if story_dialogue:
			story_dialogue.play_sequence("ch1_6_gatekeeper", DialogueManager.get_lines("ch1_6_gatekeeper"))
			return
		_on_sector_selected(0)
		return
	if w_idx in [2, 3, 4, 5]:
		var ch := w_idx if w_idx != 5 else int(Global.p2.get("story_chapter", 5))
		if not StoryManager.is_chapter_released(ch):
			UIManager.show_toast("⊘ Chapter %d is coming soon!" % ch)
			return
		var seen_map: Dictionary = Global.p2.get("story_briefing_seen", {})
		if not bool(seen_map.get(str(ch), false)) and story_dialogue:
			seen_map[str(ch)] = true
			Global.p2["story_briefing_seen"] = seen_map
			SaveManager.save_game()
			_pending_story_trial_wave = w_idx
			story_dialogue.play_chapter(ch)
			return
	_on_sector_selected(w_idx)

func _on_story_chapter_completed(ch_id: int) -> void:
	var seen_map: Dictionary = Global.p2.get("story_briefing_seen", {})
	if not bool(seen_map.get(str(ch_id), false)):
		seen_map[str(ch_id)] = true
		Global.p2["story_briefing_seen"] = seen_map
		SaveManager.save_game()
	if _pending_story_trial_wave >= 0:
		var w := _pending_story_trial_wave
		_pending_story_trial_wave = -1
		_on_sector_selected(w)

func _on_corrupted_loadout_tapped() -> void:
	if story_dialogue and not story_dialogue.visible:
		story_dialogue.play_sequence("ch1_3_loadout_corrupted", DialogueManager.get_lines("ch1_3_loadout_corrupted"))

func _on_open_order_drawer() -> void:
	if not order_drawer or order_drawer.visible:
		return
	if battle_hud and battle_hud.has_method("close_pause_menu"):
		battle_hud.close_pause_menu(false)
	if battle_hud and battle_hud.has_method("clear_active_touches"):
		battle_hud.clear_active_touches()
	var tut_hold: bool = (battle_hud != null and battle_hud.has_method("is_chip_tutorial_waiting_drawer") and battle_hud.is_chip_tutorial_waiting_drawer())
	# THINK MODE: the fight slows down (it is not paused) while the player edits the order queue.
	if battle_hud and battle_hud.arena_3d:
		order_drawer.arena_ref = battle_hud.arena_3d
		if tut_hold:
			battle_hud.arena_3d.set_paused(true)
			order_drawer.think_source = null
		else:
			battle_hud.arena_3d.begin_think()
			if not battle_hud.arena_3d.think_time_over.is_connected(_on_think_time_over):
				battle_hud.arena_3d.think_time_over.connect(_on_think_time_over)
			order_drawer.think_source = battle_hud.arena_3d
	order_drawer.open(battle_hud.current_hand)

func _on_think_time_over() -> void:
	if order_drawer and order_drawer.visible:
		order_drawer.close_from_timeout()

func _on_order_drawer_resumed() -> void:
	get_tree().paused = false
	if battle_hud and battle_hud.arena_3d:
		battle_hud.arena_3d.end_think()
		battle_hud.arena_3d.set_paused(false)
	if battle_hud and battle_hud.has_method("notify_order_drawer_closed"):
		battle_hud.notify_order_drawer_closed()

func _on_battle_pause_requested() -> void:
	if not battle_hud or not battle_hud.visible or not battle_hud.arena_3d or not battle_hud.arena_3d.is_battle_active:
		return
	if order_drawer and order_drawer.visible:
		order_drawer.force_close()
	battle_hud.arena_3d.end_think()
	battle_hud.arena_3d.set_paused(true)
	get_tree().paused = true
	if battle_hud.has_method("open_pause_menu"):
		battle_hud.open_pause_menu()

func _on_battle_pause_resumed() -> void:
	get_tree().paused = false
	if battle_hud and battle_hud.arena_3d:
		battle_hud.arena_3d.set_paused(false)

func _on_battle_restart_requested() -> void:
	get_tree().paused = false
	if order_drawer:
		order_drawer.force_close()
	_start_at_full_hp()   # every restart starts at full HP (was: sandbox only)
	var cfg: Dictionary = last_battle_config.duplicate(true)
	if cfg.is_empty() and battle_hud:
		cfg = battle_hud.current_battle_config.duplicate(true)
	if battle_hud and not cfg.is_empty():
		battle_hud.start_battle(cfg)

func _on_battle_retreat_requested() -> void:
	_active_battle_stake = 0
	get_tree().paused = false
	if order_drawer:
		order_drawer.force_close()
	if battle_hud:
		if battle_hud.has_method("close_pause_menu"):
			battle_hud.close_pause_menu(false)
		if battle_hud.arena_3d and battle_hud.arena_3d.has_method("abort_battle"):
			battle_hud.arena_3d.abort_battle()
		battle_hud.visible = false
	UIManager.set_battle_active(false)
	if Global.hp <= 0:
		Global.heal_hp(Global.max_hp)
		SaveManager.save_game()
	SoundManager.play_port_out()
	tab_views.visible = true
	top_nav_bar.visible = true
	if bottom_dock: bottom_dock.visible = true
	SoundManager.start_hub_bgm()
	if _resume_ch1_2_after_trial:
		_resume_ch1_2_after_trial = false
		_pending_ch1_2_debrief = false
		Global.set_ch1_stage("1.2_scan")
		Global.p2["ch1_2_desk_tour_seen"] = true
		Global.p2["ch1_2_hp_synapse_tour_seen"] = true
		SaveManager.save_game()
		switch_tab(int(Global.Tab.MAIN))
		if main_tab:
			main_tab.refresh_all()
		if talk_tab and talk_tab.has_method("show_post_tutorial_greeting"):
			talk_tab.show_post_tutorial_greeting()
		if story_dialogue:
			SoundManager.stop_voice()
			story_dialogue.play_sequence("ch1_2_debrief", DialogueManager.get_lines("ch1_2_debrief"))
		return
	switch_tab(int(Global.current_tab))

func _show_agent_trial_prompt(on_skip: Callable) -> void:
	if is_instance_valid(_trial_prompt_overlay):
		_trial_prompt_overlay.queue_free()
	var ov := Control.new()
	ov.name = "AgentTrialPromptOverlay"
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.01, 0.03, 0.08, 0.80)
	ov.add_child(bg)
	var ctr := CenterContainer.new()
	ctr.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(ctr)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 0)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.04, 0.08, 0.16, 0.98)
	csb.set_border_width_all(2)
	csb.border_color = Color(0.32, 0.95, 1.0)
	csb.set_corner_radius_all(10)
	csb.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", csb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "AGENT PRACTICE ROOM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.modulate = Color(0.35, 0.95, 1.0)
	vb.add_child(title)
	var body := Label.new()
	body.text = "Before heading out, want to test all 3 Agents (Irene, Sera, Rook) against a Training Dummy?\n\nPause anytime inside to compare their playstyles and switch freely."
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 13)
	body.modulate = Color(0.90, 0.95, 1.0)
	vb.add_child(body)
	var btn_enter := Button.new()
	btn_enter.text = "ENTER PRACTICE ROOM"
	btn_enter.custom_minimum_size = Vector2(0, 48)
	btn_enter.pressed.connect(func():
		SoundManager.play_confirm()
		ov.queue_free()
		_trial_prompt_overlay = null
		_resume_ch1_2_after_trial = true
		_launch_battle_direct(GridSandboxController.build_agent_trial_config())
	)
	vb.add_child(btn_enter)
	var btn_skip := Button.new()
	btn_skip.text = "KEEP CURRENT AGENT"
	btn_skip.custom_minimum_size = Vector2(0, 42)
	btn_skip.pressed.connect(func():
		SoundManager.play_select()
		ov.queue_free()
		_trial_prompt_overlay = null
		if on_skip.is_valid():
			on_skip.call()
	)
	vb.add_child(btn_skip)
	card.add_child(vb)
	ctr.add_child(card)
	add_child(ov)
	_trial_prompt_overlay = ov

func _on_virus_alert(virus_name: String, lvl: int) -> void:
	if not Global.setup_done:
		return
	if BattleManager.is_in_battle() \
			or (battle_hud and battle_hud.visible) \
			or (port_in_overlay and port_in_overlay.visible) \
			or (ready_staging_overlay and ready_staging_overlay.visible) \
			or (victory_banner and victory_banner.visible) \
			or (story_dialogue and story_dialogue.visible) \
			or (_desk_tut_overlay and _desk_tut_overlay.visible) \
			or (_intro_cutscene and is_instance_valid(_intro_cutscene) and _intro_cutscene.visible) \
			or (agent_creator_overlay and agent_creator_overlay.visible) \
			or (character_creator_overlay and character_creator_overlay.visible) \
			or (theme_drawer and theme_drawer.visible) \
			or (case_overlay and case_overlay.visible) \
			or (sector_overlay and sector_overlay.visible) \
			or (deep_scan_overlay and deep_scan_overlay.visible) \
			or (enemy_library_overlay and enemy_library_overlay.visible) \
			or (net_tab and net_tab.has_method("has_open_modal") and net_tab.has_open_modal()) \
			or (UIManager.has_method("has_open_overlay") and UIManager.has_open_overlay()):
		return
	_last_alert_virus = virus_name.to_lower()
	_last_alert_level = lvl
	if encounter_alert:
		encounter_alert.trigger_alert(0, maxi(0, lvl - 1), virus_name.to_upper() + " SECTOR")

func _on_alert_port_in(_sec_idx: int = 0, _wave_idx: int = 0) -> void:
	var enemies := [["trojan", 4, 1], ["worm", 5, 0]]
	var title := "TROJAN QUARANTINE"
	var traps := {"0,2": "heal"}
	var reward := "Spread"
	if _last_alert_level > 1 and _last_alert_virus != "trojan" and VirusDatabase.TYPES.has(_last_alert_virus):
		enemies = [[_last_alert_virus, 4, 1]]
		title = "%s QUARANTINE" % _last_alert_virus.to_upper()
		traps = {"1,1": "spike", "0,2": "heal"}
	var config := {
		"id": "alert_encounter",
		"area": "task",
		"name": title,
		"enemies": enemies,
		"traps": traps,
		"reward": reward,
		"scrap": "s03",
		"tokens": 35,
		"exp": 70
	}
	_on_start_battle_requested(config)

func _on_customization_completed(look_dict: Dictionary, op_name: String = "", ag_name: String = "") -> void:
	character_creator_overlay.visible = false
	Global.set_character_id(AgentRoster.infer_id_from_legacy_look(look_dict))
	if op_name != "":
		Global.operator_name = op_name
		Global.player_name = op_name
	if ag_name != "":
		Global.agent_name = ag_name
		Global.persona_name = ag_name
	Global.setup_done = true
	SaveManager.save_game()
	tab_views.visible = true
	top_nav_bar.visible = true
	if bottom_dock: bottom_dock.visible = true
	SoundManager.start_hub_bgm()
	top_nav_bar._update_all_stats()
	SoundManager.start_hub_bgm()
	switch_tab(int(Global.Tab.MAIN))

func _on_onboarding_tutorial() -> void:
	character_creator_overlay.visible = false
	Global.setup_done = true
	SaveManager.save_game()
	var already_paid := bool(Global.p2.get("tutorial_reward_paid", false))
	if not already_paid:
		for t in Global.todos:
			if t.get("id") == "t2" and bool(t.get("done", false)):
				already_paid = true
				break
	var tut_config = {
		"id": "tutorial_trojan",
		"area": "task",
		"name": "FIRST BOOT // CALIBRATION",
		"enemies": [["trojan_tut", 4, 1]],
		"hero_row": 1,
		"hero_col": 2,
		"traps": {},
		"reward": "" if already_paid else "Token Stream",
		"tokens": 0 if already_paid else 25,
		"exp": 0 if already_paid else 50,
		"is_tutorial": true,
		"no_chips": true
	}
	_launch_battle_direct(tut_config)

func replay_setup() -> void:
	Global.setup_done = false
	Global.p2["ch1_stage"] = "1.1_boot"
	Global.p2["ch1_2_desk_tour_seen"] = false
	Global.p2["ch1_2_hp_synapse_tour_seen"] = false
	Global.p2["ch1_3_agent_tour_seen"] = false
	Global.p2["ch1_3_post_worm_seen"] = false
	Global.p2["stats_tab_unlocked"] = false
	Global.p2["ch1_4_lv4_reveal_seen"] = false
	Global.p2["ch1_4_tile_intro_seen"] = false
	Global.p2["ch1_4_cleared"] = false
	Global.p2["ch1_5_trial_seen"] = false
	Global.p2["ch1_5_cleared"] = false
	tab_views.visible = false
	top_nav_bar.visible = false
	if bottom_dock: bottom_dock.visible = false
	_start_first_boot_intro()


func _start_first_boot_intro() -> void:
	if _intro_cutscene and is_instance_valid(_intro_cutscene):
		_intro_cutscene.queue_free()
		_intro_cutscene = null
	if INTRO_CUTSCENE_SCENE:
		_intro_cutscene = INTRO_CUTSCENE_SCENE.instantiate() as IntroCutscene
		add_child(_intro_cutscene)
		_intro_cutscene.intro_finished.connect(func():
			if _intro_cutscene and is_instance_valid(_intro_cutscene):
				_intro_cutscene.queue_free()
				_intro_cutscene = null
			if character_creator_overlay:
				character_creator_overlay.start_at_agent_select()
		)
		_intro_cutscene.intro_skipped.connect(func():
			if _intro_cutscene and is_instance_valid(_intro_cutscene):
				_intro_cutscene.queue_free()
				_intro_cutscene = null
			if character_creator_overlay:
				character_creator_overlay.start_at_agent_select()
		)
		_intro_cutscene.start_intro()
	elif character_creator_overlay:
		character_creator_overlay.visible = true
		character_creator_overlay.start_creator()
