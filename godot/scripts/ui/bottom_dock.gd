extends Panel
class_name BottomDock

## Mobile-First Thumb-Friendly 5-Tab Bottom Dock (Matches stylized-theme-mockup.html)

signal tab_selected(tab_index: int)
signal settings_requested

@onready var btn_pet: Button = $HBox/TabPet
@onready var btn_battle: Button = $HBox/TabBattle
@onready var btn_talk: Button = $HBox/TabTalk
@onready var btn_chips: Button = $HBox/TabChips
@onready var btn_settings: Button = $HBox/TabSettings

# Mapping dock buttons to Global.Tab enum:
# 0 -> Tab.MAIN (Pet Hub)
# 1 -> Tab.GRID (Battle Arena)
# 2 -> Tab.TALK (Visual Novel / Dialogue)
# 3 -> Tab.AGENT (Agent: chips, persona, look, loadouts, case)
# -1 -> SETTINGS: opens the system settings sheet, no tab
var _buttons: Array[Button] = []
var _tab_indices: Array[int] = [Global.Tab.MAIN, Global.Tab.GRID, Global.Tab.TALK, Global.Tab.AGENT, Global.Tab.SETTINGS]
var active_tab: int = Global.Tab.MAIN
const TAB_LABELS: Array[String] = ["PET", "BATTLE", "TALK", "AGENT", "SETTINGS"]

func _ready() -> void:
	_buttons = [btn_pet, btn_battle, btn_talk, btn_chips, btn_settings]
	for i in range(_buttons.size()):
		var idx = _tab_indices[i]
		var btn = _buttons[i]
		btn.pressed.connect(func(): _on_tab_pressed(idx))
		# Plain labels: the mixed symbols/emoji sat on different baselines and looked uneven.
		btn.text = TAB_LABELS[i]
		btn.add_theme_font_size_override("font_size", 14)
		btn.custom_minimum_size.y = 56.0
		if Global.font_tech:
			btn.add_theme_font_override("font", Global.font_tech)
	
	Global.tab_changed.connect(set_active_tab)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)
	set_active_tab(Global.current_tab)

func _on_tab_pressed(tab_idx: int) -> void:
	SoundManager.play_select()
	if tab_idx < 0:
		settings_requested.emit()
		return
	set_active_tab(tab_idx)
	tab_selected.emit(tab_idx)

func set_active_tab(tab_idx: int) -> void:
	active_tab = tab_idx
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var muted: Color = Color(0.62, 0.72, 0.84)
	
	for i in range(_buttons.size()):
		var btn = _buttons[i]
		var idx = _tab_indices[i]
		var is_active: bool = (idx == active_tab)
		
		var sb := StyleBoxFlat.new()
		if is_active:
			# Clear at a glance: tinted block plus a thick bar on top.
			sb.bg_color = Color(pri.r, pri.g, pri.b, 0.20)
			sb.border_width_top = 4
			sb.border_color = pri
			btn.add_theme_color_override("font_color", pri)
		else:
			sb.bg_color = Color.TRANSPARENT
			sb.border_width_top = 0
			btn.add_theme_color_override("font_color", muted)
		
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)

func _apply_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var bg: Color = th.get("bg", Color(0.04, 0.05, 0.08))
	
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg.darkened(0.25)
	sb.border_width_top = 2
	sb.border_color = pri.lerp(Color.WHITE, 0.2)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 4
	add_theme_stylebox_override("panel", sb)
	
	set_active_tab(active_tab)
