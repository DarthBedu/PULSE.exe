extends Panel

signal tab_selected(tab_index: int)
signal help_requested

@onready var op_label: Label = $StatusStrip/OpLabel
@onready var hp_bar: ProgressBar = $StatusStrip/HpContainer/HpBar
@onready var hp_text: Label = $StatusStrip/HpContainer/HpText
@onready var lvl_label: Label = $StatusStrip/LvlContainer/LvlLabel
@onready var exp_bar: ProgressBar = $StatusStrip/LvlContainer/ExpBar
@onready var token_label: Label = $StatusStrip/TokenLabel
@onready var charge_label: Label = $StatusStrip/ChargeLabel
@onready var help_btn: Button = $StatusStrip/HelpBtn

@onready var tab_main: Button = $TabBar/TabMain
@onready var tab_talk: Button = $TabBar/TabTalk
@onready var tab_grid: Button = $TabBar/TabGrid
@onready var tab_shop: Button = $TabBar/TabShop
@onready var tab_agent: Button = $TabBar/TabAgent

var tab_buttons: Array[Button] = []
var active_tab_index: int = 0

func _ready() -> void:
	tab_buttons = [tab_main, tab_talk, tab_grid, tab_shop, tab_agent]
	for i in range(tab_buttons.size()):
		var idx = i
		tab_buttons[idx].pressed.connect(func(): _on_tab_pressed(idx))
	
	help_btn.pressed.connect(func(): help_requested.emit())
	
	Global.stats_changed.connect(_on_stats_changed)
	Global.compute_charge_changed.connect(_on_charges_changed)
	Global.tab_changed.connect(set_active_tab)
	Global.theme_changed.connect(_apply_theme)
	
	_update_all_stats()
	_apply_theme(Global.theme_id)
	set_active_tab(Global.current_tab)

func _apply_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var acc: Color = th.get("accent", Color(0.1, 0.5, 0.9))
	var bg: Color = th.get("bg", Color(0.04, 0.08, 0.16))
	var panel_sb := get_theme_stylebox("panel")
	if panel_sb is StyleBoxFlat:
		var dup := panel_sb.duplicate() as StyleBoxFlat
		dup.bg_color = bg.darkened(0.28)
		dup.border_color = acc.lerp(pri, 0.4)
		add_theme_stylebox_override("panel", dup)
	if op_label:
		op_label.add_theme_color_override("font_color", pri)
	set_active_tab(active_tab_index)

func _update_all_stats() -> void:
	var agent_txt = Global.agent_name if Global.agent_name != "" else Global.persona_name
	op_label.text = "%s // %s" % [Global.operator_name, agent_txt]
	hp_bar.max_value = Global.max_hp
	hp_bar.value = Global.hp
	hp_text.text = "%d/%d" % [Global.hp, Global.max_hp]
	lvl_label.text = "Lv.%d" % Global.level
	exp_bar.max_value = Global.get_required_exp(Global.level)
	exp_bar.value = Global.exp_points
	token_label.text = "🪙 %d Tk" % Global.tokens
	_on_charges_changed(Global.p2.get("charges", 1))

func _on_stats_changed(_hp: int, _max_hp: int, tokens: int, exp_pts: int) -> void:
	var agent_txt = Global.agent_name if Global.agent_name != "" else Global.persona_name
	op_label.text = "%s // %s" % [Global.operator_name, agent_txt]
	hp_bar.max_value = _max_hp
	hp_bar.value = _hp
	hp_text.text = "%d/%d" % [_hp, _max_hp]
	lvl_label.text = "Lv.%d" % Global.level
	exp_bar.max_value = Global.get_required_exp(Global.level)
	exp_bar.value = exp_pts
	token_label.text = "🪙 %d Tk" % tokens

func _on_charges_changed(charges: int) -> void:
	charge_label.text = "⚡ %d/3" % charges
	if charges >= 3:
		charge_label.modulate = Color(1.0, 0.85, 0.2) # Gold full
	elif charges > 0:
		charge_label.modulate = Color(0.2, 0.9, 1.0) # Cyan ready
	else:
		charge_label.modulate = Color(0.6, 0.6, 0.7) # Muted

func _on_tab_pressed(idx: int) -> void:
	SoundManager.play_select()
	set_active_tab(idx)
	tab_selected.emit(idx)

func set_active_tab(idx: int) -> void:
	active_tab_index = idx
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var acc: Color = th.get("accent", Color(0.1, 0.5, 0.9))
	for i in range(tab_buttons.size()):
		var btn = tab_buttons[i]
		if i == idx:
			btn.modulate = Color(1.0, 1.0, 1.0)
			btn.add_theme_color_override("font_color", pri)
			var active_sb := StyleBoxFlat.new()
			active_sb.bg_color = acc.lerp(Color(0.04, 0.07, 0.13), 0.65)
			active_sb.border_width_left = 1
			active_sb.border_width_top = 1
			active_sb.border_width_right = 1
			active_sb.border_width_bottom = 3
			active_sb.border_color = pri
			active_sb.set_corner_radius_all(4)
			active_sb.content_margin_left = 4
			active_sb.content_margin_right = 4
			active_sb.content_margin_top = 4
			active_sb.content_margin_bottom = 4
			btn.add_theme_stylebox_override("normal", active_sb)
			btn.add_theme_stylebox_override("hover", active_sb)
		else:
			btn.modulate = Color(0.7, 0.7, 0.8)
			btn.add_theme_color_override("font_color", Color(0.65, 0.7, 0.8))
			btn.remove_theme_stylebox_override("normal")
			btn.remove_theme_stylebox_override("hover")
