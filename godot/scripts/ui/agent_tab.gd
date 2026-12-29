extends Control

signal open_creator_requested
signal corrupted_loadout_tapped
signal stats_applied(points_spent: int)

const SLOT_BTN_SCENE: PackedScene = preload("res://scenes/ui/components/agent_loadout_slot_btn.tscn")
const PRESET_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/agent_loadout_preset_card.tscn")
const PICKER_ROW_SCENE: PackedScene = preload("res://scenes/ui/components/agent_picker_row.tscn")
const CASE_SCRAP_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/agent_case_scrap_card.tscn")
const SlotBtnScript = preload("res://scripts/ui/components/agent_loadout_slot_btn.gd")
const PresetCardScript = preload("res://scripts/ui/components/agent_loadout_preset_card.gd")
const PickerRowScript = preload("res://scripts/ui/components/agent_picker_row.gd")
const CaseScrapCardScript = preload("res://scripts/ui/components/agent_case_scrap_card.gd")
const StatCardScript = preload("res://scripts/ui/components/agent_stat_card.gd")

@onready var _scroll: ScrollContainer = %Scroll
var _chips_host: Control = null
var shop_tab: Control = null

@onready var subnav_persona: Button = %PersonaBtn
@onready var subnav_look: Button = %LookBtn
@onready var subnav_loadouts: Button = %LoadoutsBtn
@onready var subnav_case: Button = %CaseBtn
var subnav_settings: Button = null
@onready var subnav_stats: Button = %StatsBtn
@onready var subnav_elements: Button = %ElementsBtn
@onready var subnav_quests: Button = %QuestsBtn

@onready var page_persona: VBoxContainer = %PersonaPage
@onready var page_look: VBoxContainer = %LookPage
@onready var page_loadouts: VBoxContainer = %LoadoutsPage
@onready var page_case: VBoxContainer = %CasePage
@onready var page_settings: VBoxContainer = %SettingsPage
@onready var _stats_page: VBoxContainer = %StatsPage
@onready var _elements_page: VBoxContainer = %ElementsPage
@onready var _quests_page: VBoxContainer = %QuestsPage
@onready var _quests_panel: QuestLogPanel = %QuestLogPanel

# Persona elements
@onready var _persona_portrait: CharacterPortrait = %PersonaPortrait
@onready var _persona_name_lbl: Label = %PersonaNameLbl
@onready var _persona_info_lbl: Label = %PersonaInfoLbl
@onready var _switch_agent_btn: Button = %SwitchAgentBtn
@onready var _case_file_btn: Button = %CaseFileBtn
@onready var op_input: LineEdit = %OpInput
@onready var agent_input: LineEdit = %AgentInput
@onready var save_persona_btn: Button = %SaveBtn

# Look elements
@onready var _look_model: CharacterModel = %LookModel
@onready var edit_appearance_btn: Button = %EditBtn
@onready var _ability_demo: AbilityDemoPanel = %AbilityDemoPanel

# Loadout elements
@onready var _loadouts_title: Label = %Title
@onready var synergy_label: Label = %SynergyLabel
@onready var slot_editor: VBoxContainer = %SlotEditor
@onready var _slot_grid: GridContainer = %SlotGrid
@onready var _add_prompt_btn: Button = %AddPromptBtn
@onready var _slots_full_lbl: Label = %SlotsFullLbl
@onready var picker_panel: PanelContainer = %PickerPanel
@onready var picker_title: Label = %PickerTitle
@onready var picker_cancel_btn: Button = %CancelBtn
@onready var picker_list: VBoxContainer = %PickerList
@onready var _remove_slot_btn: Button = %RemoveSlotBtn
@onready var loadout_list: VBoxContainer = %LoadoutList

# Case elements
@onready var _case_back_btn: Button = %CaseBackBtn
@onready var _case_empty_lbl: Label = %CaseEmptyLbl
@onready var scraps_list: VBoxContainer = %ScrapsList

# Settings elements (kept for compatibility; tab now hosts SHOP)
@onready var chirp_chk: CheckBox = %ChirpChk
@onready var battery_chk: CheckBox = %BatteryChk
@onready var theme_btn_cyan: Button = %CyanBtn
@onready var theme_btn_gold: Button = %GoldBtn
@onready var theme_btn_crimson: Button = %CrimsonBtn
@onready var theme_btn_undernet: Button = %UndernetBtn

# Stats elements
@onready var _stats_story_banner: PanelContainer = %StatsStoryBanner
@onready var _head_card: PanelContainer = %HeadCard
@onready var _stats_portrait: CharacterPortrait = %StatsPortrait
@onready var _stats_lvl_lbl: Label = %StatsLvlLbl
@onready var _stats_exp_bar: ProgressBar = %StatsExpBar
@onready var _stats_exp_lbl: Label = %StatsExpLbl
@onready var _stats_pts_lbl: Label = %StatsPtsLbl
@onready var _recommend_btn: Button = %RecommendBtn
@onready var _elements_guide_btn: Button = %ElementsGuideBtn
@onready var _profile_title_lbl: Label = %ProfileTitleLbl
@onready var _prof_hp_val: Label = %ProfHpVal
@onready var _prof_atk_val: Label = %ProfAtkVal
@onready var _prof_crit_val: Label = %ProfCritVal
@onready var _prof_def_val: Label = %ProfDefVal
@onready var _prof_strike_val: Label = %ProfStrikeVal
@onready var _prof_disrupt_val: Label = %ProfDisruptVal
@onready var _draft_bar_card: PanelContainer = %DraftBarCard
@onready var _apply_btn: Button = %ApplyBtn
@onready var _clear_draft_btn: Button = %ClearDraftBtn
@onready var _core_attr_title: Label = %CoreAttrTitle
@onready var _elem_mastery_title: Label = %ElemMasteryTitle
@onready var _reset_all_btn: Button = %ResetAllBtn

# Elements guide elements
@onready var _elements_back_btn: Button = %ElementsBackBtn
@onready var _elements_header_lbl: Label = %ElementsHeaderLbl
@onready var _elem_sec4_card: PanelContainer = %ElemSec4Card
@onready var _elem_sec4_title: Label = %ElemSec4Title
@onready var _elem_sec4_body: Label = %ElemSec4Body

var subnav_buttons: Array[Button] = []
var pages: Array[VBoxContainer] = []
var _editing_slot_idx: int = -1
var _current_page_idx: int = 0
var _loadout_ctrl: AgentLoadoutController = null
var _stats_ctrl: AgentStatsController = null
var subnav_mods: Button = null
var _mods_page: AgentModsPanel = null

func _ensure_loadout_ctrl() -> AgentLoadoutController:
	if _loadout_ctrl == null:
		_loadout_ctrl = AgentLoadoutController.new(self)
	return _loadout_ctrl

func _ensure_stats_ctrl() -> AgentStatsController:
	if _stats_ctrl == null:
		_stats_ctrl = AgentStatsController.new(self)
	return _stats_ctrl

## Index of the CHIPS page (the shop). It uses the SETTINGS sub-tab button slot.
const CHIPS_PAGE := 4
## Index of the STATS page (agent attributes and upgrades).
const STATS_PAGE := 5
## Index of the ELEMENTS page (guide to Strike / Disrupt, weakness, resist).
const ELEMENTS_PAGE := 6
## Index of the QUESTS page (reusable QuestLogPanel).
const QUESTS_PAGE := 7
## Index of the MODS page (Agent MODs loadout & RAM budget).
const MODS_PAGE := 8


func _get_accent_color() -> Color:
	if Global.theme_id == "cyan":
		return Color(0.2, 0.9, 1.0)
	return Global.get_current_theme().get("primary", Color(0.2, 0.9, 1.0))


func _ready() -> void:
	if subnav_stats and subnav_stats.get_parent():
		subnav_mods = Button.new()
		subnav_mods.name = "ModsBtn"
		subnav_mods.text = "MODS"
		subnav_mods.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		subnav_stats.get_parent().add_child(subnav_mods)
	if _stats_page and _stats_page.get_parent():
		_mods_page = AgentModsPanel.new()
		_mods_page.name = "ModsPage"
		_mods_page.visible = false
		_mods_page.mods_changed.connect(func():
			if _current_page_idx == STATS_PAGE:
				_refresh_stats_page()
		)
		_stats_page.get_parent().add_child(_mods_page)

	subnav_buttons = [subnav_persona, subnav_look, subnav_loadouts, subnav_case, subnav_settings, subnav_stats, subnav_elements, subnav_quests, subnav_mods]
	pages = [page_persona, page_look, page_loadouts, page_case]
	for i in range(subnav_buttons.size()):
		var idx := i
		if subnav_buttons[idx]:
			subnav_buttons[idx].pressed.connect(func(): _switch_page(idx))

	save_persona_btn.pressed.connect(_on_save_persona)
	if _switch_agent_btn:
		_switch_agent_btn.pressed.connect(func(): open_creator_requested.emit())
	if _case_file_btn:
		_case_file_btn.pressed.connect(func():
			SoundManager.play_select()
			_switch_page(3)
		)
	edit_appearance_btn.pressed.connect(func(): open_creator_requested.emit())

	if picker_cancel_btn:
		picker_cancel_btn.pressed.connect(func():
			_ensure_loadout_ctrl().cancel_picker()
		)
	if _add_prompt_btn:
		_add_prompt_btn.pressed.connect(func():
			_open_slot_picker(_get_normalized_active_prompts().size())
		)
	if _remove_slot_btn:
		_remove_slot_btn.pressed.connect(_on_remove_slot_pressed)
	if _case_back_btn:
		_case_back_btn.pressed.connect(func():
			SoundManager.play_select()
			_switch_page(0)
		)

	if chirp_chk:
		chirp_chk.set_pressed_no_signal(Global.chirp_enabled)
		chirp_chk.toggled.connect(func(val):
			Global.chirp_enabled = val
			SaveManager.save_game()
		)
	if battery_chk:
		battery_chk.set_pressed_no_signal(Global.battery_saver)
		battery_chk.toggled.connect(func(val):
			Global.battery_saver = val
			OS.low_processor_usage_mode = val
			SaveManager.save_game()
		)
	# Legacy 4-theme buttons hidden; 8-theme styling lives solely in ThemeDrawer / SettingsController.
	for legacy_btn in [theme_btn_cyan, theme_btn_gold, theme_btn_crimson, theme_btn_undernet]:
		if legacy_btn:
			legacy_btn.visible = false
	if page_settings:
		page_settings.visible = false

	_bind_stats_and_elements()

	Global.stats_changed.connect(func(_h, _m, _t, _e):
		if _current_page_idx == STATS_PAGE:
			_refresh_stats_page()
	)
	Global.theme_changed.connect(func(_t):
		var accent := _get_accent_color()
		PulseUiKit.style_segmented_tabs(subnav_buttons, _current_page_idx, accent)
		_update_theme_buttons()
		_refresh_persona_card()
		if _current_page_idx == 2:
			_refresh_loadouts_page()
		elif _current_page_idx == STATS_PAGE:
			_refresh_stats_page()
		elif _current_page_idx == ELEMENTS_PAGE:
			_refresh_elements_page()
	)

	_switch_page(0)
	refresh_agent_tab()


func _bind_stats_and_elements() -> void:
	_ensure_stats_ctrl().bind_stats_and_elements()


func _refresh_persona_card() -> void:
	if _persona_name_lbl == null:
		return
	var ag: String = Global.shown_agent_name()
	_persona_name_lbl.text = ag
	_persona_name_lbl.add_theme_color_override("font_color", _get_accent_color())
	_persona_info_lbl.text = "OPERATOR: %s\nPET HP: %d / %d\nTOKENS: %d" % [Global.shown_operator_name(), Global.pet_hp, Global.max_hp, Global.tokens]
	if _persona_portrait:
		_persona_portrait.set_active_agent("neutral", false)


## Kept for backwards compatibility; ShopTab is now instanced directly inside VBox/ChipsHost.
func attach_shop(shop: Control) -> void:
	if shop != null:
		shop_tab = shop


func _switch_page(idx: int) -> void:
	if idx == CHIPS_PAGE and not Global.is_net_shop_online():
		SoundManager.play_cancel()
		UIManager.show_toast("⊘ Prompt Shop unlocks after defeating the Gatekeeper (Subchapter 1.6).")
		return
	if idx == STATS_PAGE and Global.has_method("is_stats_tab_unlocked") and not Global.is_stats_tab_unlocked():
		SoundManager.play_cancel()
		UIManager.show_toast("⊘ Agent Stats unlock at Level %d (Subchapter 1.4)." % Global.STORY_GATE_LEVEL)
		return
	if idx == MODS_PAGE and not ModService.is_mods_unlocked():
		SoundManager.play_cancel()
		UIManager.show_toast("⊘ MODs Menu unlocks at Hex's Mod Forge in Subchapter 2.3.")
		return
	if idx != CHIPS_PAGE and shop_tab and shop_tab.get("modal") and shop_tab.modal.visible:
		shop_tab.modal.visible = false
	_current_page_idx = idx
	var accent := _get_accent_color()
	var chips_on := idx == CHIPS_PAGE
	for i in range(pages.size()):
		pages[i].visible = (i == idx)
	if _stats_page:
		_stats_page.visible = (idx == STATS_PAGE)
	if _elements_page:
		_elements_page.visible = (idx == ELEMENTS_PAGE)
	if _quests_page:
		_quests_page.visible = (idx == QUESTS_PAGE)
	if _mods_page:
		_mods_page.visible = (idx == MODS_PAGE)
		if idx == MODS_PAGE:
			_mods_page.refresh()
	PulseUiKit.style_segmented_tabs(subnav_buttons, idx, accent)
	if _chips_host:
		_chips_host.visible = chips_on
	if _scroll:
		_scroll.visible = not chips_on
		_scroll.scroll_vertical = 0
	if chips_on and shop_tab:
		shop_tab.refresh_shop()
	_ensure_loadout_ctrl().cancel_picker()
	if idx == 2:
		_refresh_loadouts_page()
	elif idx == 3:
		_refresh_case_page()
	elif idx == 4:
		_sync_settings_controls()
	elif idx == STATS_PAGE:
		_refresh_stats_page()
	elif idx == ELEMENTS_PAGE:
		_refresh_elements_page()
	elif idx == QUESTS_PAGE and _quests_panel:
		_quests_panel.refresh()


func _sync_settings_controls() -> void:
	if chirp_chk:
		chirp_chk.set_pressed_no_signal(Global.chirp_enabled)
	if battery_chk:
		battery_chk.set_pressed_no_signal(Global.battery_saver)
	_update_theme_buttons()


func _update_theme_buttons() -> void:
	# Kept as no-op for compatibility; 8-theme selection is owned by ThemeDrawer.
	pass


func refresh_agent_tab() -> void:
	if subnav_settings:
		subnav_settings.text = "SHOP" if Global.is_net_shop_online() else "⊘ SHOP"
	if subnav_stats:
		var stats_ok: bool = Global.is_stats_tab_unlocked() if Global.has_method("is_stats_tab_unlocked") else true
		subnav_stats.text = "STATS" if stats_ok else "⊘ STATS"
	if _current_page_idx == CHIPS_PAGE and not Global.is_net_shop_online():
		_switch_page(0)
	elif _current_page_idx == STATS_PAGE and Global.has_method("is_stats_tab_unlocked") and not Global.is_stats_tab_unlocked():
		_switch_page(0)
	op_input.text = Global.shown_operator_name()
	agent_input.text = Global.shown_agent_name()

	if _look_model:
		_look_model.set_character("active")
	if _ability_demo:
		_ability_demo.refresh_for_character(Global.get_character_id())

	_refresh_persona_card()
	_sync_settings_controls()
	_refresh_loadouts_page()
	_refresh_case_page()
	_refresh_stats_page()


func _on_save_persona() -> void:
	var op := op_input.text.strip_edges().replace("[", "").replace("]", "").left(16).strip_edges()
	var ag := agent_input.text.strip_edges().replace("[", "").replace("]", "").left(16).strip_edges()
	if op != "":
		Global.operator_name = op
		Global.player_name = op
	if ag != "":
		Global.agent_name = ag
		Global.persona_name = ag
	SaveManager.save_game()
	Global.stats_changed.emit(Global.hp, Global.max_hp, Global.tokens, Global.exp_points)
	_refresh_persona_card()
	SoundManager.play_confirm()
	save_persona_btn.text = "✓ SAVED!"
	get_tree().create_timer(1.2).timeout.connect(func():
		if is_instance_valid(save_persona_btn):
			save_persona_btn.text = "SAVE IDENTITY"
	)


func get_loadout1_button() -> Button:
	return _ensure_loadout_ctrl().get_loadout1_button()


func ensure_control_visible(ctrl: Control) -> void:
	if _scroll and ctrl:
		_scroll.ensure_control_visible(ctrl)


func _get_normalized_active_prompts() -> Array:
	return _ensure_loadout_ctrl().get_normalized_active_prompts()


func _refresh_loadouts_page() -> void:
	_ensure_loadout_ctrl().refresh_loadouts_page()


func _open_slot_picker(slot_idx: int) -> void:
	_ensure_loadout_ctrl().open_slot_picker(slot_idx)


func _on_remove_slot_pressed() -> void:
	_ensure_loadout_ctrl().on_remove_slot_pressed()


func _refresh_case_page() -> void:
	_clear_children(scraps_list)

	var scrap_map: Dictionary = {}
	for sc in CaseFileController.ALL_SCRAPS:
		scrap_map[sc["id"]] = sc

	if Global.scraps_found.is_empty():
		if _case_empty_lbl:
			_case_empty_lbl.visible = true
		scraps_list.visible = false
		return

	if _case_empty_lbl:
		_case_empty_lbl.visible = false
	scraps_list.visible = true
	for s_id in Global.scraps_found:
		var sid := str(s_id)
		var info: Dictionary = scrap_map.get(sid, {})
		var card := CASE_SCRAP_CARD_SCENE.instantiate() as CaseScrapCardScript
		scraps_list.add_child(card)
		card.setup(sid, info)
	_finalize_scroll_page(page_case)


func _clear_children(container: Node) -> void:
	if container == null:
		return
	for c in container.get_children():
		container.remove_child(c)
		c.queue_free()


## Ensures dynamically built scroll-page controls pass touch drags up to ScrollContainer
## and receive the standard UiFloor/ThemeKit styling.
func _finalize_scroll_page(page: Control) -> void:
	if page == null:
		return
	if UIManager and UIManager.has_method("style_ui_subtree"):
		UIManager.style_ui_subtree(page)
	_pass_scroll_input_tree(page)


func _pass_scroll_input_tree(n: Node) -> void:
	if n is Control and not (n is Slider or n is LineEdit or n is TextEdit):
		var ctrl := n as Control
		if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for ch in n.get_children():
		_pass_scroll_input_tree(ch)


# ---------------------------------------------------------------------------
# STATS page: inspect the agent closely (HP, damage, crit, defense, elements) and spend level points.
# ---------------------------------------------------------------------------
func open_stats_page() -> void:
	_ensure_stats_ctrl().open_stats_page()


func get_stats_apply_area() -> Control:
	return _ensure_stats_ctrl().get_stats_apply_area()


func _refresh_stats_page() -> void:
	_ensure_stats_ctrl().refresh_stats_page()


func _refresh_elements_page() -> void:
	_ensure_stats_ctrl().refresh_elements_page()
