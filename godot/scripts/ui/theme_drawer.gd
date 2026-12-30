extends Control
class_name ThemeDrawer

## Slide-Down 8-Style Theme Workbench (Exact match to stylized-theme-mockup.html)

signal theme_drawer_closed
signal settings_requested

const THEME_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/desk_theme_card.tscn")
const DeskThemeCardScript = preload("res://scripts/ui/components/desk_theme_card.gd")

@onready var backdrop: ColorRect = %Backdrop
@onready var panel: PanelContainer = %PanelContainer
@onready var title_lbl: Label = %TitleLbl
@onready var close_btn: Button = %CloseBtn
@onready var sound_btn: Button = %SoundBtn
@onready var open_settings_btn: Button = %OpenSettingsBtn
@onready var grid_action: GridContainer = %GridAction
@onready var grid_tactical: GridContainer = %GridTactical

const THEME_DEFS: Array[Dictionary] = [
	# Kinetic & Action
	{
		"id": "hyper_pop",
		"tag": "KINETIC / POP-PUNK",
		"name": "1. HYPER-POP",
		"desc": "-6° angled slabs, comic ink shadows, electric gold & hot pink.",
		"group": "action"
	},
	{
		"id": "acid_rave",
		"tag": "STREET / VELOCITY",
		"name": "2. ACID RAVE",
		"desc": "Toxic green + purple, curved pill blisters, racing checkerboard.",
		"group": "action"
	},
	{
		"id": "synthwave",
		"tag": "NEON / VHS-84",
		"name": "3. SYNTHWAVE",
		"desc": "Hot magenta vector grid, cassette tape labels, 80s VHS glow.",
		"group": "action"
	},
	{
		"id": "neo_pet",
		"tag": "HANDHELD / SYNTH-DECK",
		"name": "4. NEO-PET",
		"desc": "Chunky plastic handheld shell, candy keys, physical drop ledges.",
		"group": "action"
	},
	# Tactical & Hardware
	{
		"id": "warm_dusk",
		"tag": "SIGNATURE / EYE-COMFORT",
		"name": "★ WARM DUSK (DEFAULT)",
		"desc": "Dusk Tokyo slate, warm lantern amber & dusk teal. Built for zero eye strain.",
		"group": "tactical"
	},
	{
		"id": "tactical_rig",
		"tag": "CARBON / SPEC-OPS",
		"name": "5. TACTICAL RIG",
		"desc": "45° chamfer polygons, carbon plates, hazard chevrons.",
		"group": "tactical"
	},
	{
		"id": "eva_mecha",
		"tag": "ALERT / COMMAND HUD",
		"name": "6. REDLINE MECHA",
		"desc": "Emergency alarm red-orange, tactical telemetry, tension HUD.",
		"group": "tactical"
	},
	{
		"id": "one_bit",
		"tag": "DITHER / MONO-INK",
		"name": "7. 1-BIT PUNK",
		"desc": "Bayer dither dots, stark negative space, crisp monochrome.",
		"group": "tactical"
	},
	{
		"id": "void_archive",
		"tag": "CRT / AMBER TERMINAL",
		"name": "8. VOID ARCHIVE",
		"desc": "PC-98 wireframes, CRT scanlines, amber phosphor, dossier tape.",
		"group": "tactical"
	}
]

var _cards: Dictionary = {}
var _boutique_box: VBoxContainer = null

func _ready() -> void:
	visible = false
	if panel:
		panel.set_meta("modal_opaque", true)
	backdrop.gui_input.connect(_on_backdrop_input)
	close_btn.pressed.connect(close)
	sound_btn.pressed.connect(_on_sound_toggle)
	if open_settings_btn:
		open_settings_btn.pressed.connect(func():
			close()
			settings_requested.emit()
		)

	if Global.font_display and title_lbl:
		title_lbl.add_theme_font_override("font", Global.font_display)
	if Global.font_tech:
		close_btn.add_theme_font_override("font", Global.font_tech)
		sound_btn.add_theme_font_override("font", Global.font_tech)

	_build_cards()
	_ensure_boutique_section()
	Global.theme_changed.connect(_on_theme_changed)
	_update_sound_btn()

func _ensure_boutique_section() -> void:
	if _boutique_box != null or grid_tactical == null or grid_tactical.get_parent() == null:
		return
	var host: Node = grid_tactical.get_parent()
	_boutique_box = VBoxContainer.new()
	_boutique_box.name = "PrismaBoutiqueSection"
	_boutique_box.add_theme_constant_override("separation", 6)
	host.add_child(_boutique_box)
	_refresh_boutique_section()

func _refresh_boutique_section() -> void:
	if _boutique_box == null:
		return
	for ch in _boutique_box.get_children():
		ch.queue_free()
	var hdr := Label.new()
	hdr.text = "✦ PRISMA BOUTIQUE · KEEPSAKES & SHOT TRAILS (%d Tk)" % Global.tokens
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.add_theme_color_override("font_color", Color(0.95, 0.76, 0.34))
	_boutique_box.add_child(hdr)

	var k_row := HBoxContainer.new()
	k_row.add_theme_constant_override("separation", 5)
	_boutique_box.add_child(k_row)
	for k in TokenEconomyService.DESK_KEEPSAKES:
		var kd: Dictionary = k as Dictionary
		var kid: String = str(kd.get("id", ""))
		var owned: bool = TokenEconomyService.owns_keepsake(kid)
		var cost: int = int(kd.get("cost", 150))
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 10)
		b.text = ("%s ✓" % str(kd.get("icon", "✦"))) if owned else ("%s %dTk" % [str(kd.get("icon", "✦")), cost])
		b.tooltip_text = str(kd.get("name", kid))
		b.disabled = owned or (Global.tokens < cost)
		var cap_kid: String = kid
		b.pressed.connect(func():
			var res: Dictionary = TokenEconomyService.buy_keepsake(cap_kid)
			if bool(res.get("ok", false)):
				SoundManager.play_victory()
				UIManager.show_toast("✦ " + str(res.get("msg", "")))
				_refresh_boutique_section()
		)
		k_row.add_child(b)

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 5)
	_boutique_box.add_child(t_row)
	var active_tid: String = TokenEconomyService.get_active_buster_trail_id()
	for tr in TokenEconomyService.BUSTER_TRAILS:
		var td: Dictionary = tr as Dictionary
		var tid: String = str(td.get("id", "default"))
		var owned_t: bool = TokenEconomyService.owns_buster_trail(tid)
		var tcost: int = int(td.get("cost", 0))
		var sn: String = str(td.get("name", tid)).split(" ")[0].to_upper()
		var tb := Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 38)
		tb.focus_mode = Control.FOCUS_NONE
		tb.add_theme_font_size_override("font_size", 9)
		if tid == active_tid:
			tb.text = "★ %s" % sn
		elif owned_t:
			tb.text = sn
		else:
			tb.text = "%s\n%dTk" % [sn, tcost]
			tb.disabled = (Global.tokens < tcost)
		var cap_tid: String = tid
		tb.pressed.connect(func():
			var res: Dictionary = TokenEconomyService.buy_or_equip_buster_trail(cap_tid)
			if bool(res.get("ok", false)):
				SoundManager.play_select()
				UIManager.show_toast("◎ " + str(res.get("msg", "")))
				_refresh_boutique_section()
		)
		t_row.add_child(tb)

func _build_cards() -> void:
	for grid in [grid_action, grid_tactical]:
		if grid:
			for c in grid.get_children():
				c.queue_free()
	_cards.clear()
	for def in THEME_DEFS:
		var parent: GridContainer = grid_action if def.group == "action" else grid_tactical
		var card: DeskThemeCardScript = THEME_CARD_SCENE.instantiate() as DeskThemeCardScript
		parent.add_child(card)
		card.setup(def)
		card.pressed_theme.connect(_on_card_pressed)
		_cards[def.id] = card

func open() -> void:
	visible = true
	_update_card_styles()
	_update_sound_btn()
	_refresh_boutique_section()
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
	var norm_id: String = Global.theme_id
	if norm_id == "cyan": norm_id = "neo_pet"
	elif norm_id == "crimson": norm_id = "eva_mecha"
	elif norm_id == "undernet": norm_id = "synthwave"
	elif norm_id == "gold": norm_id = "hyper_pop"
	elif norm_id == "": norm_id = "warm_dusk"
	for theme_id in _cards:
		var card: DeskThemeCardScript = _cards[theme_id]
		if is_instance_valid(card):
			card.set_active(theme_id == norm_id, th)

func _on_sound_toggle() -> void:
	Global.chirp_enabled = not Global.chirp_enabled
	SaveManager.save_game()
	_update_sound_btn()
	if Global.chirp_enabled:
		SoundManager.play_confirm()

func _update_sound_btn() -> void:
	if Global.chirp_enabled:
		sound_btn.text = "CHIRPS: ON ◈"
		sound_btn.add_theme_color_override("font_color", Color(0.2, 0.95, 0.5))
	else:
		sound_btn.text = "CHIRPS: OFF ⊗"
		sound_btn.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
