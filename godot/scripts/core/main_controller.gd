extends Control
class_name MainController

## Root 5-Tab Cyber-PET Shell & 2.5D Tactical Battle Orchestrator

@onready var top_nav_bar = $TopNavBar
@onready var tab_views = $TabViews

@onready var main_tab = $TabViews/MainTab
@onready var talk_tab = $TabViews/TalkTab
@onready var grid_tab = $TabViews/TensorGridHub
@onready var shop_tab = $TabViews/ShopTab
@onready var agent_tab = $TabViews/AgentTab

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
@onready var boot_splash_overlay = get_node_or_null("BootSplashOverlay")
@onready var character_creator_overlay = $Introduction if has_node("Introduction") else get_node_or_null("CharacterCreatorOverlay")
@onready var agent_creator_overlay: AgentCreator = get_node_or_null("AgentCreatorOverlay")
@onready var debug_overlay = $DebugOverlay

var tabs: Array[Control] = []
var pending_battle_config: Dictionary = {}

func _ready() -> void:
	tabs = [main_tab, talk_tab, grid_tab, shop_tab, agent_tab]
	
	# Top Nav Bar wiring
	top_nav_bar.tab_selected.connect(switch_tab)
	top_nav_bar.help_requested.connect(_on_help_requested)
	
	# Tab 1: Main Tab wiring
	main_tab.open_grid_requested.connect(func(): switch_tab(int(Global.Tab.GRID)))
	main_tab.open_talk_requested.connect(func(): switch_tab(int(Global.Tab.TALK)))
	main_tab.open_story_requested.connect(_on_open_story)
	main_tab.open_case_file_requested.connect(func(): case_overlay.open_case_file())
	main_tab.open_settings_requested.connect(func(): settings_overlay.open())
	
	# Tab 3: Grid Hub wiring
	grid_tab.start_battle_requested.connect(_on_start_battle_requested)
	grid_tab.open_sector_nav_requested.connect(func(): sector_overlay.open())
	grid_tab.open_loadout_requested.connect(func():
		switch_tab(int(Global.Tab.AGENT))
		agent_tab._switch_page(2) # Loadouts page
	)
	
	# Tab 5: Agent Tab wiring
	agent_tab.open_creator_requested.connect(_on_open_creator)
	
	# Battle HUD wiring
	battle_hud.battle_finished.connect(_on_battle_finished)
	battle_hud.open_order_drawer_requested.connect(_on_open_order_drawer)
	
	# Order Drawer wiring
	order_drawer.order_updated.connect(func(new_hand):
		battle_hud.current_hand = new_hand
		battle_hud._refresh_hand_ui()
	)
	order_drawer.resume_battle_requested.connect(_on_order_drawer_resumed)
	
	# Staging & Sector wiring
	if ready_staging_overlay:
		ready_staging_overlay.port_in_confirmed.connect(_on_staging_confirmed)
	if sector_overlay:
		sector_overlay.sector_selected.connect(_on_sector_selected)
	
	# Victory Banner wiring
	if victory_banner:
		victory_banner.continue_pressed.connect(_on_victory_banner_closed)
		victory_banner.return_to_pet_pressed.connect(_on_victory_banner_closed)
	
	# Alerts & Onboarding
	Global.virus_alert.connect(_on_virus_alert)
	if encounter_alert:
		encounter_alert.port_in_requested.connect(_on_alert_port_in)
	if boot_splash_overlay:
		boot_splash_overlay.boot_completed.connect(_on_boot_completed)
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
	
	# Debug Overlay
	if debug_overlay:
		debug_overlay.visible = true
		debug_overlay.main_controller = self
	
	# Default tab
	switch_tab(int(Global.Tab.MAIN))
	
	# Check first-boot onboarding
	if not Global.setup_done:
		if boot_splash_overlay:
			boot_splash_overlay.visible = true
			boot_splash_overlay.start_boot()
		elif character_creator_overlay:
			character_creator_overlay.visible = true
			character_creator_overlay.start_creator()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F12 or event.keycode == KEY_QUOTELEFT:
			if debug_overlay:
				debug_overlay.visible = not debug_overlay.visible
				get_viewport().set_input_as_handled()

func switch_tab(tab_idx: int) -> void:
	Global.set_tab(tab_idx as Global.Tab)
	for i in range(tabs.size()):
		tabs[i].visible = (i == tab_idx)
	
	top_nav_bar.set_active_tab(tab_idx)
	
	# Refresh active tab content
	match tab_idx:
		0: main_tab.refresh_all()
		1: talk_tab._refresh_portrait("normal")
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
	if character_creator_overlay and character_creator_overlay.visible:
		character_creator_overlay.resume_after_customization(look_dict)
	else:
		main_tab.refresh_all()
		top_nav_bar._refresh_player_info()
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
	var sector_id = "task"
	var node_idx = 0
	if arg2 != null:
		sector_id = str(arg1)
		node_idx = int(arg2)
	else:
		var wave = int(arg1)
		match wave:
			0, 1: sector_id = "task"
			2: sector_id = "body"
			3: sector_id = "memory"
			4: sector_id = "undernet"
			5: sector_id = "core"
			_: sector_id = "task"
		node_idx = wave
	
	var v_id = "trojan"
	if sector_id == "body": v_id = "phishing"
	elif sector_id == "memory": v_id = "mothball"
	elif sector_id == "undernet": v_id = "lacuna"
	
	var config = {
		"id": "%s_node_%d" % [sector_id, node_idx],
		"area": sector_id,
		"name": "%s NODE %d" % [sector_id.to_upper(), node_idx + 1],
		"enemies": [[v_id, 4, 1]],
		"traps": {},
		"reward": "Cannon",
		"tokens": 30 + node_idx * 10,
		"exp": 60 + node_idx * 15
	}
	_on_start_battle_requested(config)

func _launch_battle_direct(config: Dictionary) -> void:
	if port_in_overlay:
		port_in_overlay.play_port_in(config.get("name", "Task Sector"), func():
			tab_views.visible = false
			top_nav_bar.visible = false
			battle_hud.start_battle(config)
		)
	else:
		tab_views.visible = false
		top_nav_bar.visible = false
		battle_hud.start_battle(config)

func _on_battle_finished(victory: bool, rewards: Dictionary) -> void:
	battle_hud.visible = false
	if victory and victory_banner:
		victory_banner.show_victory(0, 1, rewards.get("tokens", 25), rewards.get("drop", ""), true, "S", {
			"exp": rewards.get("exp", 50),
			"damage": 0,
			"moves": 6,
			"time": 8.5
		})
	elif not victory and victory_banner:
		victory_banner.show_defeat()
	else:
		_on_victory_banner_closed()

func _on_victory_banner_closed() -> void:
	if victory_banner:
		victory_banner.visible = false
	tab_views.visible = true
	top_nav_bar.visible = true
	switch_tab(int(Global.current_tab))

func _on_open_order_drawer() -> void:
	if battle_hud and battle_hud.arena_3d:
		battle_hud.arena_3d.set_paused(true)
	order_drawer.open(battle_hud.current_hand)

func _on_order_drawer_resumed() -> void:
	if battle_hud and battle_hud.arena_3d:
		battle_hud.arena_3d.set_paused(false)

func _on_virus_alert(virus_name: String, lvl: int) -> void:
	if encounter_alert:
		encounter_alert.trigger_alert(0, lvl - 1, virus_name.to_upper() + " SECTOR")

func _on_alert_port_in(_sec_idx: int = 0, _wave_idx: int = 0) -> void:
	var config = {
		"id": "alert_encounter",
		"area": "task",
		"name": "QUARANTINE ENCOUNTER",
		"enemies": [["trojan", 4, 1]],
		"traps": {},
		"reward": "Spread",
		"tokens": 35,
		"exp": 70
	}
	_on_start_battle_requested(config)

func _on_boot_completed() -> void:
	boot_splash_overlay.visible = false
	character_creator_overlay.visible = true
	character_creator_overlay.start_creator()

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
	if boot_splash_overlay:
		boot_splash_overlay.visible = true
		boot_splash_overlay.start_boot()
	elif character_creator_overlay:
		character_creator_overlay.visible = true
		character_creator_overlay.start_creator()
