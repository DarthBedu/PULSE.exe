extends Control
class_name ThemeDrawer

## Slide-Down 8-Style Theme Workbench (Exact match to stylized-theme-mockup.html)

signal theme_drawer_closed
signal settings_requested

@onready var backdrop: ColorRect = $Backdrop
@onready var panel: PanelContainer = $Center/PanelContainer
@onready var close_btn: Button = $Center/PanelContainer/VBox/TitleRow/CloseBtn
@onready var sound_btn: Button = $Center/PanelContainer/VBox/SoundRow/SoundBtn
@onready var open_settings_btn: Button = get_node_or_null("Center/PanelContainer/VBox/SettingsRow/OpenSettingsBtn")
@onready var grid_action: GridContainer = $Center/PanelContainer/VBox/GridAction
@onready var grid_tactical: GridContainer = $Center/PanelContainer/VBox/GridTactical

const THEME_DEFS: Array[Dictionary] = [
	# Kinetic & Action
	{
		"id": "hyper_pop",
		"tag": "PERSONA 5 / ZZZ",
		"name": "1. HYPER-POP",
		"desc": "-6° angled slabs, comic ink shadows, electric gold & hot pink.",
		"group": "action"
	},
	{
		"id": "acid_rave",
		"tag": "JET SET / WIPEOUT",
		"name": "2. ACID RAVE",
		"desc": "Toxic green + purple, curved pill blisters, racing checkerboard.",
		"group": "action"
	},
	{
		"id": "synthwave",
		"tag": "KATANA ZERO / OUTRUN",
		"name": "3. SYNTHWAVE",
		"desc": "Hot magenta vector grid, cassette tape labels, 80s VHS glow.",
		"group": "action"
	},
	{
		"id": "neo_pet",
		"tag": "HANDHELD PET / OP-1",   # was a Capcom series name
		"name": "4. NEO-PET",
		"desc": "Chunky plastic handheld shell, candy keys, physical drop ledges.",
		"group": "action"
	},
	# Tactical & Hardware
	{
		"id": "tactical_rig",
		"tag": "ARKNIGHTS / ARMORED CORE",
		"name": "5. TACTICAL RIG",
		"desc": "45° chamfer polygons, carbon plates, hazard chevrons.",
		"group": "tactical"
	},
	{
		"id": "eva_mecha",
		"tag": "EVANGELION / MAGI",
		"name": "6. EVA MECHA",
		"desc": "Emergency alarm red-orange, tactical telemetry, tension HUD.",
		"group": "tactical"
	},
	{
		"id": "one_bit",
		"tag": "PLAYDATE / OBRA DINN",
		"name": "7. 1-BIT PUNK",
		"desc": "Bayer dither dots, stark negative space, crisp monochrome.",
		"group": "tactical"
	},
	{
		"id": "void_archive",
		"tag": "SIGNALIS / VA-11 HALL-A",
		"name": "8. VOID ARCHIVE",
		"desc": "PC-98 wireframes, CRT scanlines, amber phosphor, dossier tape.",
		"group": "tactical"
	}
]

var _cards: Dictionary = {}

func _ready() -> void:
	visible = false
	backdrop.gui_input.connect(_on_backdrop_input)
	close_btn.pressed.connect(close)
	sound_btn.pressed.connect(_on_sound_toggle)
	if open_settings_btn:
		open_settings_btn.pressed.connect(func():
			close()
			settings_requested.emit()
		)
	
	if Global.font_display:
		$Center/PanelContainer/VBox/TitleRow/TitleLbl.add_theme_font_override("font", Global.font_display)
	if Global.font_tech:
		close_btn.add_theme_font_override("font", Global.font_tech)
		sound_btn.add_theme_font_override("font", Global.font_tech)
	
	_build_cards()
	Global.theme_changed.connect(_on_theme_changed)
	_update_sound_btn()

func _build_cards() -> void:
	for def in THEME_DEFS:
		var parent = grid_action if def.group == "action" else grid_tactical
		var card = _create_card_button(def)
		parent.add_child(card)
		_cards[def.id] = card

func _create_card_button(def: Dictionary) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 76)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 10
	vbox.offset_top = 8
	vbox.offset_right = -10
	vbox.offset_bottom = -8
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 2)
	
	var tag_lbl := Label.new()
	tag_lbl.text = def.tag
	tag_lbl.name = "Tag"
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Global.font_mono:
		tag_lbl.add_theme_font_override("font", Global.font_mono)
	tag_lbl.add_theme_font_size_override("font_size", 9)
	vbox.add_child(tag_lbl)
	
	var name_lbl := Label.new()
	name_lbl.text = def.name
	name_lbl.name = "Name"
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Global.font_display:
		name_lbl.add_theme_font_override("font", Global.font_display)
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(name_lbl)
	
	var desc_lbl := Label.new()
	desc_lbl.text = def.desc
	desc_lbl.name = "Desc"
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Global.font_tech:
		desc_lbl.add_theme_font_override("font", Global.font_tech)
	desc_lbl.add_theme_font_size_override("font_size", 9)
	desc_lbl.add_theme_color_override("font_color", Color(0.65, 0.72, 0.85))
	vbox.add_child(desc_lbl)
	
	btn.add_child(vbox)
	btn.pressed.connect(func(): _on_card_pressed(def.id))
	return btn

func open() -> void:
	visible = true
	if not panel:
		panel = get_node_or_null("Center/PanelContainer")
	_update_card_styles()
	_update_sound_btn()
	if panel and is_inside_tree():
		panel.modulate.a = 0.0
		var tw := create_tween()
		if tw:
			tw.tween_property(panel, "modulate:a", 1.0, 0.18)

func close() -> void:
	if panel and is_inside_tree():
		var tw := create_tween()
		if tw:
			tw.tween_property(panel, "modulate:a", 0.0, 0.12)
			await tw.finished
	visible = false
	theme_drawer_closed.emit()

func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close()
	elif event is InputEventScreenTouch and event.pressed:
		close()

func _on_card_pressed(theme_id: String) -> void:
	SoundManager.play_select()
	LoadingOverlay.run(self, "APPLYING THEME", func():
		Global.set_theme(theme_id)
		_update_card_styles())

func _on_theme_changed(_new_theme: String) -> void:
	_update_card_styles()

func _update_card_styles() -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var acc: Color = th.get("accent", Color(1.0, 0.0, 0.33))
	var bg: Color = th.get("bg", Color(0.04, 0.05, 0.08))
	var rad: int = int(th.get("corner_radius", 6))
	var bw: int = int(th.get("border_width", 2))
	
	for theme_id in _cards:
		var btn: Button = _cards[theme_id]
		var is_active: bool = (theme_id == Global.theme_id)
		
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(rad)
		sb.border_width_left = bw
		sb.border_width_top = bw
		sb.border_width_right = bw
		sb.border_width_bottom = bw
		
		if is_active:
			sb.bg_color = bg.lerp(acc, 0.18)
			sb.border_color = pri
			sb.shadow_color = pri.lerp(Color.BLACK, 0.4)
			sb.shadow_size = 6
		else:
			sb.bg_color = bg.darkened(0.2)
			sb.border_color = Color(1, 1, 1, 0.12)
			sb.shadow_size = 0
		
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)
		
		var tag: Label = btn.get_node_or_null("VBox/Tag") as Label
		if tag:
			tag.add_theme_color_override("font_color", pri if is_active else Color(0.5, 0.6, 0.7))

func _on_sound_toggle() -> void:
	Global.chirp_enabled = not Global.chirp_enabled
	_update_sound_btn()
	if Global.chirp_enabled:
		SoundManager.play_confirm()

func _update_sound_btn() -> void:
	if Global.chirp_enabled:
		sound_btn.text = "AUDIO: ON 🔊"
		sound_btn.add_theme_color_override("font_color", Color(0.2, 0.95, 0.5))
	else:
		sound_btn.text = "AUDIO: MUTED 🔇"
		sound_btn.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
