extends Panel
class_name BottomDock

## Mobile-First Thumb-Friendly 5-Tab Bottom Dock (Matches stylized-theme-mockup.html)

signal tab_selected(tab_index: int)
signal settings_requested

@onready var btn_pet: Button = %TabPet
@onready var btn_battle: Button = %TabBattle
@onready var btn_net: Button = %TabNet
@onready var btn_talk: Button = %TabTalk
@onready var btn_chips: Button = %TabChips

# Mapping 5 spacious dock buttons to Global.Tab enum:
# 0 -> Tab.MAIN (Pet Hub)
# 1 -> Tab.GRID (Arena / Tensor Grid)
# 2 -> Tab.NET (Net 2.0)
# 3 -> Tab.TALK (Visual Novel / Dialogue)
# 4 -> Tab.AGENT (Agent: profile, loadouts, stats, quests, mods)
# Settings lives in the top-right ⌘ button in TopNavBar.
var _buttons: Array[Button] = []
# Match the order of buttons in HBox!
var _tab_indices: Array[int] = [Global.Tab.MAIN, Global.Tab.GRID, Global.Tab.NET, Global.Tab.TALK, Global.Tab.AGENT]
const ICON_IDS: Array[String] = ["pet", "arena", "net", "talk", "agent"]
var active_tab: int = Global.Tab.MAIN

func _ready() -> void:
	_buttons = [btn_pet, btn_battle, btn_net, btn_talk, btn_chips]
	for i in range(_buttons.size()):
		var idx: int = _tab_indices[i]
		var btn: Button = _buttons[i]
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.expand_icon = false
		btn.pressed.connect(func(): _on_tab_pressed(idx))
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
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var text_col: Color = th.get("text", Color(0.929, 0.902, 0.851))
	var muted: Color = th.get("text_muted", Color(0.710, 0.690, 0.765))

	for i in range(_buttons.size()):
		var btn: Button = _buttons[i]
		var idx: int = _tab_indices[i]
		var is_active: bool = (idx == active_tab)
		var icon_key: String = ICON_IDS[i] if i < ICON_IDS.size() else "token"
		var icon_col: Color = pri.lerp(text_col, 0.22) if is_active else muted
		btn.icon = PulsePixelIcons.get_icon(icon_key, icon_col)

		var base := ThemeKit.unwrap(btn.get_theme_stylebox("normal"))
		var sb: StyleBoxFlat = (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else StyleBoxFlat.new()
		sb.content_margin_top = 6.0
		sb.content_margin_bottom = 4.0
		if is_active:
			sb.bg_color = Color(pri.r, pri.g, pri.b, 0.16)
			sb.border_width_top = 3
			sb.border_color = pri
			btn.add_theme_color_override("font_color", pri.lerp(text_col, 0.28))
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
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var bg: Color = th.get("bg", Color(0.118, 0.122, 0.176))

	var base := ThemeKit.unwrap(get_theme_stylebox("panel"))
	if base is StyleBoxFlat:
		var sb := base.duplicate() as StyleBoxFlat
		sb.bg_color = bg.darkened(0.12)
		sb.border_width_top = 2
		sb.border_color = Color(0.29, 0.28, 0.40, 0.95) if str(Global.theme_id) == "warm_dusk" else pri.lerp(Color.WHITE, 0.2)
		add_theme_stylebox_override("panel", sb)

	set_active_tab(active_tab)
