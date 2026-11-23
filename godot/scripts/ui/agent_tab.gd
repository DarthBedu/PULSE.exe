extends Control

signal open_creator_requested

@onready var subnav_persona: Button = $VBox/SubNav/PersonaBtn
@onready var subnav_look: Button = $VBox/SubNav/LookBtn
@onready var subnav_loadouts: Button = $VBox/SubNav/LoadoutsBtn
@onready var subnav_case: Button = $VBox/SubNav/CaseBtn
@onready var subnav_settings: Button = $VBox/SubNav/SettingsBtn

@onready var page_persona: VBoxContainer = $VBox/Scroll/Content/PersonaPage
@onready var page_look: VBoxContainer = $VBox/Scroll/Content/LookPage
@onready var page_loadouts: VBoxContainer = $VBox/Scroll/Content/LoadoutsPage
@onready var page_case: VBoxContainer = $VBox/Scroll/Content/CasePage
@onready var page_settings: VBoxContainer = $VBox/Scroll/Content/SettingsPage

# Persona elements
@onready var op_input: LineEdit = $VBox/Scroll/Content/PersonaPage/OpInput
@onready var agent_input: LineEdit = $VBox/Scroll/Content/PersonaPage/AgentInput
@onready var save_persona_btn: Button = $VBox/Scroll/Content/PersonaPage/SaveBtn

# Look elements
@onready var look_portrait: TextureRect = $VBox/Scroll/Content/LookPage/PortraitRect
@onready var edit_appearance_btn: Button = $VBox/Scroll/Content/LookPage/EditBtn

# Loadout elements
@onready var loadout_list: VBoxContainer = $VBox/Scroll/Content/LoadoutsPage/LoadoutList

# Case elements
@onready var scraps_list: VBoxContainer = $VBox/Scroll/Content/CasePage/ScrapsList

# Settings elements
@onready var chirp_chk: CheckBox = $VBox/Scroll/Content/SettingsPage/ChirpChk
@onready var battery_chk: CheckBox = $VBox/Scroll/Content/SettingsPage/BatteryChk
@onready var theme_btn_cyan: Button = $VBox/Scroll/Content/SettingsPage/Themes/CyanBtn
@onready var theme_btn_gold: Button = $VBox/Scroll/Content/SettingsPage/Themes/GoldBtn
@onready var theme_btn_crimson: Button = $VBox/Scroll/Content/SettingsPage/Themes/CrimsonBtn
@onready var theme_btn_undernet: Button = $VBox/Scroll/Content/SettingsPage/Themes/UndernetBtn

var subnav_buttons: Array[Button] = []
var pages: Array[VBoxContainer] = []

func _ready() -> void:
	subnav_buttons = [subnav_persona, subnav_look, subnav_loadouts, subnav_case, subnav_settings]
	pages = [page_persona, page_look, page_loadouts, page_case, page_settings]
	
	for i in range(subnav_buttons.size()):
		var idx = i
		subnav_buttons[idx].pressed.connect(func(): _switch_page(idx))
	
	save_persona_btn.pressed.connect(_on_save_persona)
	edit_appearance_btn.pressed.connect(func(): open_creator_requested.emit())
	
	chirp_chk.button_pressed = Global.chirp_enabled
	chirp_chk.toggled.connect(func(val):
		Global.chirp_enabled = val
		SaveManager.save_game()
	)
	
	battery_chk.button_pressed = Global.battery_saver
	battery_chk.toggled.connect(func(val):
		Global.battery_saver = val
		OS.low_processor_usage_mode = val
		SaveManager.save_game()
	)
	
	theme_btn_cyan.pressed.connect(func(): Global.set_theme("cyan"))
	theme_btn_gold.pressed.connect(func(): Global.set_theme("gold"))
	theme_btn_crimson.pressed.connect(func(): Global.set_theme("crimson"))
	theme_btn_undernet.pressed.connect(func(): Global.set_theme("undernet"))
	
	_switch_page(0)
	refresh_agent_tab()

func _switch_page(idx: int) -> void:
	for i in range(pages.size()):
		pages[i].visible = (i == idx)
		if i == idx:
			subnav_buttons[i].modulate = Color(0.2, 0.9, 1.0)
		else:
			subnav_buttons[i].modulate = Color(0.7, 0.7, 0.7)

func refresh_agent_tab() -> void:
	op_input.text = Global.operator_name
	agent_input.text = Global.agent_name if Global.agent_name != "" else Global.persona_name
	
	# Refresh look portrait
	var tex = AgentLookCompositor.compose_bust_portrait(Global.hero_look, "normal")
	if tex:
		look_portrait.texture = tex
	
	_refresh_loadouts_page()
	_refresh_case_page()

func _on_save_persona() -> void:
	var op = op_input.text.strip_edges()
	var ag = agent_input.text.strip_edges()
	if op != "":
		Global.operator_name = op
		Global.player_name = op
	if ag != "":
		Global.agent_name = ag
		Global.persona_name = ag
	SaveManager.save_game()
	SoundManager.play_confirm()

func _refresh_loadouts_page() -> void:
	for child in loadout_list.get_children():
		child.queue_free()
	
	for i in range(Global.loadouts.size()):
		var idx = i
		var lo = Global.loadouts[idx]
		var hbox = HBoxContainer.new()
		hbox.custom_minimum_size = Vector2(0, 36)
		
		var select_btn = Button.new()
		select_btn.text = "ACTIVE" if idx == Global.active_loadout_index else "EQUIP"
		if idx == Global.active_loadout_index:
			select_btn.modulate = Color(0.2, 0.9, 1.0)
		select_btn.pressed.connect(func():
			Global.set_active_loadout(idx)
			SoundManager.play_confirm()
			_refresh_loadouts_page()
		)
		hbox.add_child(select_btn)
		
		var name_lbl = Label.new()
		name_lbl.text = "%d. %s" % [idx + 1, lo.get("name", "Slot %d" % (idx + 1))]
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 11)
		hbox.add_child(name_lbl)
		
		var prompts = lo.get("prompts", [])
		var p_str = ", ".join(prompts)
		var p_lbl = Label.new()
		p_lbl.text = "[%s]" % p_str
		p_lbl.modulate = Color(0.7, 0.8, 0.9)
		p_lbl.add_theme_font_size_override("font_size", 9)
		hbox.add_child(p_lbl)
		
		loadout_list.add_child(hbox)

func _refresh_case_page() -> void:
	for child in scraps_list.get_children():
		child.queue_free()
	
	for s_id in Global.scraps_found:
		var panel = PanelContainer.new()
		panel.custom_minimum_size = Vector2(0, 48)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.06, 0.1, 0.18, 0.9)
		style.set_corner_radius_all(4)
		panel.add_theme_stylebox_override("panel", style)
		
		var vbox = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		
		var id_lbl = Label.new()
		id_lbl.text = "SCRAP %s // RECOVERED" % s_id.to_upper()
		id_lbl.modulate = Color(1.0, 0.85, 0.25)
		id_lbl.add_theme_font_size_override("font_size", 10)
		vbox.add_child(id_lbl)
		
		var text_lbl = Label.new()
		text_lbl.text = "Fractured reminder fragment: 'Wake up, 06:40. Dismissed. -L.'"
		text_lbl.add_theme_font_size_override("font_size", 10)
		vbox.add_child(text_lbl)
		
		panel.add_child(vbox)
		scraps_list.add_child(panel)
