extends Control
class_name MainController

## Root 5-Tab Cyber-PET Shell & 2.5D Tactical Battle Orchestrator

@onready var app_background: ColorRect = get_node_or_null("AppBackground")
@onready var shell_vbox: VBoxContainer = $ShellVBox
@onready var top_nav_bar = $ShellVBox/TopNavBar
@onready var tab_views = $ShellVBox/TabViews
@onready var bottom_dock: BottomDock = get_node_or_null("ShellVBox/BottomDock")
@onready var theme_drawer: ThemeDrawer = get_node_or_null("ThemeDrawer")

@onready var main_tab = $ShellVBox/TabViews/MainTab
@onready var talk_tab = $ShellVBox/TabViews/TalkTab
@onready var grid_tab = $ShellVBox/TabViews/TensorGridHub
@onready var shop_tab = $ShellVBox/TabViews/ShopTab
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

const SECTOR_WAVE_PRESETS: Dictionary = {
	0: {
		"area": "task", "name": "TASK SECTOR 1",
		"enemies": [["adware", 3, 0], ["trojan", 5, 2]],
		"traps": {"4,1": "spike", "1,2": "spike"},
		"reward": "Barrier", "boss": false, "wave": 0, "wave_key": "0",
		"scrap": "s02", "next_chapter": 2, "tokens": 30, "exp": 60
	},
	2: {
		"area": "body", "name": "BODY SECTOR // MOTHBALL",
		"enemies": [["mothball", 4, 1]],
		"traps": {"0,0": "heal", "1,2": "spike"},
		"reward": "Lantern", "boss": true, "wave": 2, "wave_key": "2",
		"scrap": "s05", "next_chapter": 3, "tokens": 60, "exp": 110
	},
	3: {
		"area": "memory", "name": "MEMORY SECTOR // LACUNA",
		"enemies": [["lacuna", 4, 1], ["blotch", 3, 0]],
		"traps": {"0,0": "heal", "0,2": "heal"},
		"reward": "Recall", "boss": true, "wave": 3, "wave_key": "3",
		"scrap": "s10", "next_chapter": 4, "tokens": 80, "exp": 140
	},
	4: {
		"area": "undernet", "name": "DEEP NET // NIGHTJAR",
		"enemies": [["nightjar", 4, 1]],
		"traps": {"0,1": "heal", "1,0": "spike"},
		"reward": "Dawn", "boss": true, "wave": 4, "wave_key": "4",
		"scrap": "s16", "next_chapter": 5, "tokens": 100, "exp": 175
	},
	5: {
		"area": "core", "name": "DEEP CORE // UNDONE",
		"enemies": [["undone", 4, 1]],
		"traps": {"0,0": "heal", "0,2": "heal"},
		"reward": "Done", "boss": true, "wave": 5, "wave_key": "5",
		"scrap": "s24", "next_chapter": 6, "tokens": 150, "exp": 250
	}
}

var tabs: Array[Control] = []
var pending_battle_config: Dictionary = {}
var last_battle_config: Dictionary = {}
var _last_alert_virus: String = "trojan"
var _last_alert_level: int = 1
var _runtime_theme: Theme = null

func _setup_global_theme() -> void:
	var base := load("res://assets/theme/pulse_theme.tres") as Theme
	if base:
		_runtime_theme = base.duplicate(true) as Theme
		if Global.font_tech:
			_runtime_theme.default_font = Global.font_tech
		theme = _runtime_theme
	if not Global.theme_changed.is_connected(_apply_global_theme):
		Global.theme_changed.connect(_apply_global_theme)
	_apply_global_theme(Global.theme_id)
	# Shape layer (slanted / cut-corner / hard-shadow panels and buttons for the 8 styles).
	if not Global.theme_changed.is_connected(_apply_theme_shapes):
		Global.theme_changed.connect(_apply_theme_shapes, CONNECT_DEFERRED)
	if not get_tree().node_added.is_connected(_on_node_added_for_shapes):
		get_tree().node_added.connect(_on_node_added_for_shapes)
	call_deferred("_apply_theme_shapes")

func _apply_theme_shapes(_theme_id: String = "") -> void:
	ThemeKit.apply_tree(get_tree().root)
	UiFloor.apply_tree(get_tree().root)

func _on_node_added_for_shapes(n: Node) -> void:
	if n is Button or n is Panel or n is PanelContainer:
		ThemeKit.apply_node.call_deferred(n)
	if n is Label or n is BaseButton or n is LineEdit or n is RichTextLabel or n is TextEdit:
		UiFloor.apply_node.call_deferred(n)

func _apply_global_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var acc: Color = th.get("accent", Color(0.1, 0.5, 0.9))
	var bg: Color = th.get("bg", Color(0.04, 0.08, 0.16))
	var rad: int = int(th.get("corner_radius", 6))
	var bw: int = int(th.get("border_width", 2))
	if app_background:
		var c := bg.darkened(0.58)
		c.a = 1.0
		app_background.color = c
	if not _runtime_theme:
		return
	var btn_norm := _runtime_theme.get_stylebox("normal", "Button") as StyleBoxFlat
	if btn_norm:
		btn_norm.bg_color = bg.lerp(Color(0.03, 0.05, 0.09), 0.35)
		btn_norm.border_color = acc.lerp(pri, 0.35)
		btn_norm.set_corner_radius_all(rad)
		btn_norm.border_width_left = bw
		btn_norm.border_width_top = bw
		btn_norm.border_width_right = bw
		btn_norm.border_width_bottom = bw
		btn_norm.shadow_color = Color(0, 0, 0, 0.75)
		btn_norm.shadow_size = 4
		btn_norm.shadow_offset = Vector2(2, 3)
	var btn_hov := _runtime_theme.get_stylebox("hover", "Button") as StyleBoxFlat
	if btn_hov:
		btn_hov.bg_color = acc.lerp(Color(0.05, 0.08, 0.14), 0.55)
		btn_hov.border_color = pri
		btn_hov.set_corner_radius_all(rad)
		btn_hov.border_width_left = bw
		btn_hov.border_width_top = bw
		btn_hov.border_width_right = bw
		btn_hov.border_width_bottom = bw
	var btn_prs := _runtime_theme.get_stylebox("pressed", "Button") as StyleBoxFlat
	if btn_prs:
		btn_prs.bg_color = acc.lerp(Color(0.08, 0.12, 0.2), 0.35)
		btn_prs.border_color = pri.lightened(0.25)
		btn_prs.set_corner_radius_all(rad)
		btn_prs.border_width_left = bw
		btn_prs.border_width_top = bw
		btn_prs.border_width_right = bw
		btn_prs.border_width_bottom = bw
	var btn_foc := _runtime_theme.get_stylebox("focus", "Button") as StyleBoxFlat
	if btn_foc:
		btn_foc.border_color = pri
		btn_foc.set_corner_radius_all(rad)
	var ed_norm := _runtime_theme.get_stylebox("normal", "LineEdit") as StyleBoxFlat
	if ed_norm:
		ed_norm.bg_color = bg.darkened(0.45)
		ed_norm.border_color = acc
		ed_norm.set_corner_radius_all(rad)
	var ed_foc := _runtime_theme.get_stylebox("focus", "LineEdit") as StyleBoxFlat
	if ed_foc:
		ed_foc.border_color = pri
		ed_foc.set_corner_radius_all(rad)
	var sl_grab := _runtime_theme.get_stylebox("grabber_area", "HSlider") as StyleBoxFlat
	if sl_grab:
		sl_grab.bg_color = acc
	var sl_hi := _runtime_theme.get_stylebox("grabber_area_highlight", "HSlider") as StyleBoxFlat
	if sl_hi:
		sl_hi.bg_color = pri
	var pb_fill := _runtime_theme.get_stylebox("fill", "ProgressBar") as StyleBoxFlat
	if pb_fill:
		pb_fill.bg_color = pri
		pb_fill.set_corner_radius_all(mini(rad, 4))
	var pnl := _runtime_theme.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	if pnl:
		pnl.bg_color = bg.lerp(Color(0.03, 0.05, 0.1), 0.45)
		pnl.border_color = acc.lerp(Color.WHITE, 0.15)
		pnl.set_corner_radius_all(rad)
		pnl.border_width_left = bw
		pnl.border_width_top = bw
		pnl.border_width_right = bw
		pnl.border_width_bottom = bw
		pnl.shadow_color = Color(0, 0, 0, 0.65)
		pnl.shadow_size = 6

func _ready() -> void:
	visible = true
	_setup_global_theme()
	# Animated menu background, right above the flat colour and below every screen.
	var _bg := UiBg.new()
	_bg.name = "MenuFx"
	add_child(_bg)
	move_child(_bg, (app_background.get_index() + 1) if app_background else 0)
	# CHIPS (the shop) now lives inside the AGENT tab. Slot 3 is a hidden stand-in, so switching tabs never shows the shop by itself.
	var shop_slot := Control.new()
	shop_slot.name = "ShopSlot"
	add_child(shop_slot)
	tabs = [main_tab, talk_tab, grid_tab, shop_slot, agent_tab, settings_overlay]
	# SETTINGS is a page now: it lives in the tab area, with no close button and no backdrop.
	if settings_overlay and settings_overlay.get_parent() != tab_views:
		settings_overlay.get_parent().remove_child(settings_overlay)
		tab_views.add_child(settings_overlay)
		settings_overlay.make_page()
		settings_overlay.open_as_page = Callable(self, "switch_tab").bind(int(Global.Tab.SETTINGS))
	agent_tab.attach_shop(shop_tab)
	UiBg.glow_panels.call_deferred(self)
	
	# Top Nav Bar & Bottom Dock wiring
	top_nav_bar.tab_selected.connect(switch_tab)
	top_nav_bar.help_requested.connect(_on_help_requested)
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
				theme_drawer.open()
		)
	
	# Tab 1: Main Tab wiring
	main_tab.open_grid_requested.connect(func(): switch_tab(int(Global.Tab.GRID)))
	main_tab.open_talk_requested.connect(func(): switch_tab(int(Global.Tab.TALK)))
	main_tab.open_case_file_requested.connect(func(): case_overlay.open_case_file())
	main_tab.open_settings_requested.connect(func(): settings_overlay.open())
	
	# Tab 3: Grid Hub wiring
	grid_tab.start_battle_requested.connect(_on_start_battle_requested)
	grid_tab.open_sector_nav_requested.connect(func(): sector_overlay.open())
	grid_tab.open_story_requested.connect(_on_open_story)
	grid_tab.open_loadout_requested.connect(func():
		switch_tab(int(Global.Tab.AGENT))
		agent_tab._switch_page(2) # Loadouts page
	)
	
	# Tab 5: Agent Tab wiring
	agent_tab.open_creator_requested.connect(_on_open_creator)
	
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
		if settings_overlay.has_signal("debug_overlay_toggled"):
			settings_overlay.debug_overlay_toggled.connect(func(enabled: bool):
				if debug_overlay:
					debug_overlay.visible = enabled
			)
	
	# Debug Overlay hidden by default (toggle via F12, backtick, or Settings)
	if debug_overlay:
		debug_overlay.visible = false
		debug_overlay.main_controller = self
	if settings_overlay and settings_overlay.has_method("set_debug_toggle_state"):
		settings_overlay.set_debug_toggle_state(false)

	get_tree().set_quit_on_go_back(false)
	get_viewport().size_changed.connect(_apply_safe_area_insets)
	_apply_safe_area_insets()
	
	# Button press animation for every button, now and later
	get_tree().node_added.connect(func(n: Node):
		if n is Button:
			UiFx.juice_button.call_deferred(n)
		if n is PanelContainer:
			UiBg._glow_one.call_deferred(n)
	)
	for n in find_children("*", "Button", true, false):
		UiFx.juice_button(n as Button)
	if main_tab and main_tab.get("hero_portin_btn"):
		UiFx.pulse_glow(main_tab.hero_portin_btn)

	# Default tab
	switch_tab(int(Global.Tab.MAIN))
	
	# Check first-boot onboarding
	if not Global.setup_done:
		if character_creator_overlay:
			character_creator_overlay.visible = true
			character_creator_overlay.start_creator()
	else:
		# Setup already done: show the normal game screen, not the intro
		tab_views.visible = true
		top_nav_bar.visible = true
		if character_creator_overlay:
			character_creator_overlay.visible = false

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
	if shell_vbox:
		shell_vbox.offset_left = left_px
		shell_vbox.offset_top = top_px
		shell_vbox.offset_right = -right_px
		shell_vbox.offset_bottom = -bottom_px
	if battle_hud and battle_hud.has_method("apply_safe_area"):
		battle_hud.apply_safe_area(top_px, bottom_px, left_px, right_px)

func _handle_back_request() -> bool:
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
	if settings_overlay and settings_overlay.visible:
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
	if main_tab and main_tab.visible and main_tab.add_modal and main_tab.add_modal.visible:
		main_tab._on_modal_cancel()
		return true
	if shop_tab and shop_tab.visible and shop_tab.modal and shop_tab.modal.visible:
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
		0: main_tab.refresh_all()
		1:
			talk_tab._update_header()
			talk_tab._refresh_portrait("normal")
		2: grid_tab.refresh_hub()
		3: shop_tab.refresh_shop()
		4: agent_tab.refresh_agent_tab()

func _on_help_requested() -> void:
	SoundManager.play_confirm()
	if story_dialogue:
		story_dialogue.play_chapter(Global.p2.get("story_chapter", 1))

func _on_open_story() -> void:
	if story_dialogue:
		story_dialogue.play_chapter(Global.p2.get("story_chapter", 1))

func _on_intro_open_creator() -> void:
	if agent_creator_overlay:
		agent_creator_overlay.open_creator(true)

func _on_open_creator() -> void:
	if agent_creator_overlay:
		agent_creator_overlay.open_creator(false)
	elif character_creator_overlay:
		character_creator_overlay.visible = true
		character_creator_overlay.start_creator()

func _on_appearance_customized(look_dict: Dictionary) -> void:
	Global.hero_look = look_dict
	SaveManager.save_game()
	if battle_hud and battle_hud.arena_3d:
		battle_hud.arena_3d.refresh_hero_model()
	if character_creator_overlay and character_creator_overlay.visible:
		character_creator_overlay.resume_after_customization(look_dict)
	else:
		main_tab.refresh_all()
		top_nav_bar._update_all_stats()
		agent_tab.refresh_agent_tab()

func _on_start_battle_requested(config: Dictionary) -> void:
	pending_battle_config = config
	if ready_staging_overlay:
		ready_staging_overlay.open(config)
	else:
		_launch_battle_direct(config)

func _on_staging_confirmed(_sec_idx: int = 0, _wave_idx: int = 0, _sec_name: String = "") -> void:
	_launch_battle_direct(pending_battle_config)

func _on_sector_selected(arg1, arg2 = null) -> void:
	if arg2 == null:
		var wave := int(arg1)
		if SECTOR_WAVE_PRESETS.has(wave):
			var preset: Dictionary = SECTOR_WAVE_PRESETS[wave].duplicate(true)
			preset["id"] = "%s_wave_%d" % [preset["area"], wave]
			_on_start_battle_requested(preset)
			return
	
	var sector_id := "task"
	var node_idx := 0
	if arg2 != null:
		sector_id = str(arg1)
		node_idx = int(arg2)
	else:
		var w := int(arg1)
		match w:
			0, 1: sector_id = "task"
			2: sector_id = "body"
			3: sector_id = "memory"
			4: sector_id = "undernet"
			5: sector_id = "core"
			_: sector_id = "task"
		node_idx = w
	
	var db_sector_id := "boss" if sector_id == "core" else sector_id
	var sec: Dictionary = VirusDatabase.get_sector(db_sector_id)
	var nets: Array = sec.get("nets", [])
	var net: Dictionary = nets[node_idx % nets.size()] if not nets.is_empty() else {}
	var is_boss := bool(net.get("boss", false))
	
	var config := {
		"id": "%s_node_%d" % [sector_id, node_idx],
		"area": "core" if sector_id == "boss" else sector_id,
		"name": str(net.get("name", "%s NODE %d" % [sector_id.to_upper(), node_idx + 1])),
		"enemies": net.get("enemies", [["trojan", 4, 1]]).duplicate(true),
		"traps": net.get("traps", {}).duplicate(true),
		"reward": str(net.get("reward", "Cannon")),
		"boss": is_boss,
		"wave": 4 if is_boss else (node_idx % 4),
		"wave_key": str(node_idx),
		"tokens": 30 + node_idx * 10,
		"exp": 60 + node_idx * 15
	}
	_on_start_battle_requested(config)

func _launch_battle_direct(config: Dictionary) -> void:
	last_battle_config = config.duplicate(true)
	_start_at_full_hp()
	if port_in_overlay:
		port_in_overlay.play_port_in(config.get("name", "Task Sector"), func():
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
		tab_views.visible = false
		top_nav_bar.visible = false
		if bottom_dock: bottom_dock.visible = false
		battle_hud.start_battle(config)

## Every fight starts at full HP (sandbox, tutorial, story, BATTLE AGAIN, retry and restart).
## HP used to carry over from the last fight, so a close win made the next fight start low.
func _start_at_full_hp() -> void:
	if Global.hp < Global.max_hp:
		Global.heal_hp(Global.max_hp)
		SaveManager.save_game()

func _on_battle_finished(victory: bool, rewards: Dictionary) -> void:
	if not victory and not (battle_hud and battle_hud.visible):
		return   # stale defeat with no battle on screen: do not show EMERGENCY PORT-OUT
	get_tree().paused = false
	if battle_hud and battle_hud.arena_3d:
		battle_hud.arena_3d.end_think()
	if order_drawer:
		order_drawer.visible = false
	if battle_hud and battle_hud.has_method("close_pause_menu"):
		battle_hud.close_pause_menu(false)
	if battle_hud and battle_hud.arena_3d:
		battle_hud.arena_3d.set_paused(false)
	# Keep the arena on screen behind the result sheet (it is hidden when the sheet closes)
	if not (victory_banner and victory):
		battle_hud.visible = false

	var is_tut := bool(rewards.get("is_tutorial", last_battle_config.get("is_tutorial", false)))
	var is_sandbox := bool(rewards.get("is_sandbox", last_battle_config.get("is_sandbox", false)))
	print("[AUTOTEST] RESULT victory=%s sandbox=%s name=%s hp=%d" % [str(victory), str(is_sandbox), str(last_battle_config.get("name", "?")), Global.hp])

	# Once-only and once-a-day rewards. Stored in p2 (already saved as a whole), so old saves
	# without these keys simply count as "not claimed yet".
	if victory:
		var won_id := str(last_battle_config.get("id", ""))
		if won_id == "daily_encounter" and int(last_battle_config.get("tokens", 0)) > 0:
			Global.p2["daily_patrol_day"] = Global.today_key()
		elif won_id == "alert_encounter":
			Global.p2["news_trojan_beaten_day"] = Global.today_key()
		if is_tut and int(last_battle_config.get("tokens", 0)) > 0:
			Global.p2["tutorial_reward_paid"] = true
		SaveManager.save_game()

	if victory and is_tut:
		for ti in range(Global.todos.size()):
			if Global.todos[ti].get("id") == "t2" and not Global.todos[ti].get("done", false):
				Global.toggle_todo(ti)
				break

	if victory and not is_sandbox:
		var wave_key := str(rewards.get("wave_key", last_battle_config.get("wave_key", "")))
		if wave_key != "":
			Global.record_wave_rank(wave_key, str(rewards.get("buster_rank", "7")))
		var target_scrap := str(rewards.get("scrap", last_battle_config.get("scrap", "")))
		if target_scrap != "" and not Global.scraps_found.has(target_scrap):
			Global.unlock_scrap(target_scrap)
		elif not is_tut:
			var cur_ch := int(Global.p2.get("story_chapter", 1))
			for sc in CaseFileController.ALL_SCRAPS:
				if int(sc["ch"]) <= cur_ch and not Global.scraps_found.has(sc["id"]):
					Global.unlock_scrap(sc["id"])
					break
		var next_ch := int(rewards.get("next_chapter", last_battle_config.get("next_chapter", 0)))
		if next_ch > int(Global.p2.get("story_chapter", 1)):
			Global.p2["story_chapter"] = mini(6, next_ch)
			SaveManager.save_game()

	if victory and victory_banner:
		var is_boss := bool(rewards.get("is_boss", last_battle_config.get("boss", false)))
		var wave := int(rewards.get("wave", last_battle_config.get("wave", 0)))
		victory_banner.show_victory(wave, 1, int(rewards.get("tokens", 0)), str(rewards.get("drop", "")), is_boss, str(rewards.get("buster_rank", "7")), {
			"exp": rewards.get("exp", 0),
			"rank_mult": rewards.get("rank_mult", 1.0),
			"lvl_res": rewards.get("lvl_res", {"leveled_up": false, "new_level": Global.level, "hp_gained": 0}),
			"name": str(rewards.get("name", last_battle_config.get("name", "Tensor Sector"))),
			"is_tutorial": is_tut,
			"damage": rewards.get("damage", 0),
			"moves": rewards.get("moves", 0),
			"time": rewards.get("time", 0.0),
			"parries": rewards.get("parries", 0),
			"counters": rewards.get("counters", 0)
		})
	elif not victory and victory_banner:
		victory_banner.show_defeat()
	else:
		_on_victory_banner_closed()

func _on_victory_banner_continue() -> void:
	var was_defeat := false
	if battle_hud:
		battle_hud.visible = false
	if victory_banner:
		was_defeat = victory_banner.is_defeat_mode
		victory_banner.visible = false
	if Global.hp <= 0:
		Global.heal_hp(Global.max_hp)
		SaveManager.save_game()
	if not last_battle_config.is_empty() and (not bool(last_battle_config.get("is_tutorial", false)) or was_defeat):
		_launch_battle_direct(last_battle_config.duplicate(true))
	else:
		_on_victory_banner_closed()

func _on_victory_banner_closed() -> void:
	if battle_hud:
		battle_hud.visible = false
	if victory_banner:
		victory_banner.visible = false
	if Global.hp <= 0:
		Global.heal_hp(Global.max_hp)
		SaveManager.save_game()
	tab_views.visible = true
	top_nav_bar.visible = true
	if bottom_dock: bottom_dock.visible = true
	switch_tab(int(Global.Tab.GRID))  # buttons say BATTLE HUB

func _on_open_order_drawer() -> void:
	if not order_drawer or order_drawer.visible:
		return
	if battle_hud and battle_hud.has_method("close_pause_menu"):
		battle_hud.close_pause_menu(false)
	if battle_hud and battle_hud.has_method("clear_active_touches"):
		battle_hud.clear_active_touches()
	# THINK MODE: the fight slows down (it is not paused) while the player edits the order queue.
	if battle_hud and battle_hud.arena_3d:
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

func _on_battle_pause_requested() -> void:
	if not battle_hud or not battle_hud.visible or not battle_hud.arena_3d or not battle_hud.arena_3d.is_battle_active:
		return
	if order_drawer and order_drawer.visible:
		order_drawer.visible = false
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
		order_drawer.visible = false
	_start_at_full_hp()   # every restart starts at full HP (was: sandbox only)
	var cfg: Dictionary = last_battle_config.duplicate(true)
	if cfg.is_empty() and battle_hud:
		cfg = battle_hud.current_battle_config.duplicate(true)
	if battle_hud and not cfg.is_empty():
		battle_hud.start_battle(cfg)

func _on_battle_retreat_requested() -> void:
	get_tree().paused = false
	if order_drawer:
		order_drawer.visible = false
	if battle_hud:
		if battle_hud.has_method("close_pause_menu"):
			battle_hud.close_pause_menu(false)
		if battle_hud.arena_3d and battle_hud.arena_3d.has_method("abort_battle"):
			battle_hud.arena_3d.abort_battle()
		battle_hud.visible = false
	if Global.hp <= 0:
		Global.heal_hp(Global.max_hp)
		SaveManager.save_game()
	SoundManager.play_port_out()
	tab_views.visible = true
	top_nav_bar.visible = true
	if bottom_dock: bottom_dock.visible = true
	switch_tab(int(Global.current_tab))

func _on_virus_alert(virus_name: String, lvl: int) -> void:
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
	Global.hero_look = look_dict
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
	top_nav_bar._update_all_stats()
	switch_tab(int(Global.Tab.MAIN))

func _on_onboarding_tutorial() -> void:
	character_creator_overlay.visible = false
	Global.setup_done = true
	SaveManager.save_game()
	var tut_config = {
		"id": "tutorial_trojan",
		"area": "task",
		"name": "FIRST BOOT // CALIBRATION",
		"enemies": [["trojan_tut", 4, 1]],
		"traps": {},
		"reward": "Token Stream",
		"tokens": 25,
		"exp": 50,
		"is_tutorial": true
	}
	_launch_battle_direct(tut_config)

func replay_setup() -> void:
	Global.setup_done = false
	if character_creator_overlay:
		character_creator_overlay.visible = true
		character_creator_overlay.start_creator()
