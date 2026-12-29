extends Control
class_name NetCrystalShrineModal

## Daily Sync Shrine modal for the Net 2.0 Crystal Fountain.
## Lets the player tune in once per day for a combat blessing + PET HP/Synapse/Token streak bonus.

signal closed
signal blessing_tuned(blessing_id: String)

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

var _panel: PanelContainer = null
var _streak_lbl: Label = null
var _agent_portrait: CharacterPortrait = null
var _agent_name_lbl: Label = null
var _agent_line_lbl: Label = null
var _pet_stats_lbl: Label = null
var _cards_box: VBoxContainer = null
var _footer_lbl: Label = null

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.02, 0.045, 0.80)
	backdrop.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed):
			close_modal()
	)
	add_child(backdrop)

	_panel = PanelContainer.new()
	_panel.set_meta("modal_opaque", true)
	_panel.set_meta("tk_skip", true)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(436.0, 570.0)
	_panel.offset_left = -218.0
	_panel.offset_top = -285.0
	_panel.offset_right = 218.0
	_panel.offset_bottom = 285.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color("#181A24")
	psb.border_color = Color("#7CE0DB")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(10)
	psb.content_margin_left = 14.0
	psb.content_margin_right = 14.0
	psb.content_margin_top = 12.0
	psb.content_margin_bottom = 12.0
	_panel.add_theme_stylebox_override("panel", psb)
	add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_panel.add_child(root)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	root.add_child(hdr)

	var title := Label.new()
	title.text = "NET 2.0 // CRYSTAL SHRINE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", FONT_MONO)
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#7CE0DB"))
	hdr.add_child(title)

	var streak_pill := PanelContainer.new()
	var sp_sb := StyleBoxFlat.new()
	sp_sb.bg_color = Color(0.11, 0.14, 0.18, 0.96)
	sp_sb.border_color = Color("#D99338")
	sp_sb.set_border_width_all(1)
	sp_sb.set_corner_radius_all(6)
	sp_sb.content_margin_left = 8.0
	sp_sb.content_margin_right = 8.0
	sp_sb.content_margin_top = 4.0
	sp_sb.content_margin_bottom = 4.0
	streak_pill.add_theme_stylebox_override("panel", sp_sb)
	hdr.add_child(streak_pill)

	_streak_lbl = Label.new()
	_streak_lbl.add_theme_font_override("font", FONT_MONO)
	_streak_lbl.add_theme_font_size_override("font_size", 11)
	_streak_lbl.add_theme_color_override("font_color", Color("#FFD078"))
	streak_pill.add_child(_streak_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕ CLOSE"
	close_btn.custom_minimum_size = Vector2(84.0, 44.0)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_override("font", FONT_MONO)
	close_btn.add_theme_font_size_override("font_size", 12)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.15, 0.15, 0.22, 0.96)
	csb.border_color = Color("#5E6885")
	csb.set_border_width_all(1)
	csb.set_corner_radius_all(6)
	close_btn.add_theme_stylebox_override("normal", csb)
	close_btn.add_theme_stylebox_override("hover", csb)
	close_btn.add_theme_stylebox_override("pressed", csb)
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	# Agent Resonance Banner
	var agent_card := PanelContainer.new()
	var ac_sb := StyleBoxFlat.new()
	ac_sb.bg_color = Color(0.11, 0.125, 0.17, 0.96)
	ac_sb.border_color = Color("#339EA6")
	ac_sb.set_border_width_all(1)
	ac_sb.set_corner_radius_all(8)
	ac_sb.content_margin_left = 10.0
	ac_sb.content_margin_right = 10.0
	ac_sb.content_margin_top = 8.0
	ac_sb.content_margin_bottom = 8.0
	agent_card.add_theme_stylebox_override("panel", ac_sb)
	root.add_child(agent_card)

	var ac_hb := HBoxContainer.new()
	ac_hb.add_theme_constant_override("separation", 10)
	agent_card.add_child(ac_hb)

	_agent_portrait = CharacterManager.create_agent_portrait("happy", false, Vector2(62.0, 62.0), true)
	ac_hb.add_child(_agent_portrait)

	var ac_vb := VBoxContainer.new()
	ac_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ac_vb.add_theme_constant_override("separation", 3)
	ac_hb.add_child(ac_vb)

	_agent_name_lbl = Label.new()
	_agent_name_lbl.add_theme_font_override("font", FONT_MONO)
	_agent_name_lbl.add_theme_font_size_override("font_size", 12)
	_agent_name_lbl.add_theme_color_override("font_color", Color("#7CE0DB"))
	ac_vb.add_child(_agent_name_lbl)

	_agent_line_lbl = Label.new()
	_agent_line_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_agent_line_lbl.add_theme_font_override("font", FONT_BODY)
	_agent_line_lbl.add_theme_font_size_override("font_size", 13)
	_agent_line_lbl.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96))
	ac_vb.add_child(_agent_line_lbl)

	_pet_stats_lbl = Label.new()
	_pet_stats_lbl.add_theme_font_override("font", FONT_MONO)
	_pet_stats_lbl.add_theme_font_size_override("font_size", 11)
	_pet_stats_lbl.add_theme_color_override("font_color", Color("#FFD078"))
	ac_vb.add_child(_pet_stats_lbl)

	# Blessing Cards
	_cards_box = VBoxContainer.new()
	_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_box.add_theme_constant_override("separation", 8)
	root.add_child(_cards_box)

	# Footer
	var foot_panel := PanelContainer.new()
	var fp_sb := StyleBoxFlat.new()
	fp_sb.bg_color = Color(0.10, 0.115, 0.155, 0.95)
	fp_sb.border_color = Color("#3D3B56")
	fp_sb.set_border_width_all(1)
	fp_sb.set_corner_radius_all(6)
	fp_sb.content_margin_left = 10.0
	fp_sb.content_margin_right = 10.0
	fp_sb.content_margin_top = 8.0
	fp_sb.content_margin_bottom = 8.0
	foot_panel.add_theme_stylebox_override("panel", fp_sb)
	root.add_child(foot_panel)

	_footer_lbl = Label.new()
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_lbl.add_theme_font_override("font", FONT_BODY)
	_footer_lbl.add_theme_font_size_override("font_size", 13)
	_footer_lbl.add_theme_color_override("font_color", Color("#7CE0DB"))
	foot_panel.add_child(_footer_lbl)

func open_modal() -> void:
	_refresh_ui()
	visible = true
	SoundManager.play_select()
	UIManager.push_overlay(&"net_crystal_shrine", self, close_modal)

func close_modal() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _get_agent_shrine_line() -> String:
	match Global.get_character_id():
		"irene":
			return "Crystal hums nice and steady. Pick a resonance and let's roll."
		"sera":
			return "Clean carrier frequency. Choose which combat profile to amplify."
		"rook":
			return "Solid anchor signal. Tuning in here will hold us steady on the Grid."
		_:
			return "The plaza crystal is resonating. Pick a daily combat blessing."

func _refresh_ui() -> void:
	var streak: int = NetHubBuffService.get_crystal_streak()
	var claimed_today: bool = NetHubBuffService.is_crystal_claimed_today()
	var active: Dictionary = NetHubBuffService.get_active_crystal_blessing()
	var active_id: String = str(active.get("id", ""))
	var active_charges: int = int(active.get("charges", 0))

	if _streak_lbl:
		_streak_lbl.text = "STREAK ×%d" % streak
	if _agent_portrait:
		_agent_portrait.set_active_agent("happy", false)
	if _agent_name_lbl:
		_agent_name_lbl.text = "%s // RESONANCE" % Global.shown_agent_name().to_upper()
	if _agent_line_lbl:
		_agent_line_lbl.text = _get_agent_shrine_line()
	if _pet_stats_lbl:
		_pet_stats_lbl.text = "PET HP %d/%d • SYNAPSE %d%%" % [
			PetManager.get_pet_hp(),
			PetManager.get_max_hp(),
			int(round(PetManager.get_synapse()))
		]

	if _cards_box:
		for ch in _cards_box.get_children():
			ch.queue_free()
		for bid in NetHubBuffService.CRYSTAL_ORDER:
			var bdef: Dictionary = NetHubBuffService.CRYSTAL_BLESSINGS[bid] as Dictionary
			var accent: Color = bdef.get("color", NetPalette.TEAL_LIGHT) as Color
			var is_active_choice: bool = (bid == active_id and active_charges > 0)

			var card := PanelContainer.new()
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var csb := StyleBoxFlat.new()
			csb.bg_color = Color(0.13, 0.145, 0.20, 0.96) if is_active_choice else Color(0.115, 0.12, 0.17, 0.94)
			csb.border_color = accent if is_active_choice else Color(accent.r, accent.g, accent.b, 0.55)
			csb.set_border_width_all(2 if is_active_choice else 1)
			csb.border_width_left = 4
			csb.set_corner_radius_all(8)
			csb.content_margin_left = 12.0
			csb.content_margin_right = 10.0
			csb.content_margin_top = 8.0
			csb.content_margin_bottom = 8.0
			card.add_theme_stylebox_override("panel", csb)
			_cards_box.add_child(card)

			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			card.add_child(hb)

			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.alignment = BoxContainer.ALIGNMENT_CENTER
			vb.add_theme_constant_override("separation", 3)
			hb.add_child(vb)

			var t_lbl := Label.new()
			t_lbl.text = str(bdef.get("title", bid))
			t_lbl.add_theme_font_override("font", FONT_MONO)
			t_lbl.add_theme_font_size_override("font_size", 13)
			t_lbl.add_theme_color_override("font_color", accent)
			vb.add_child(t_lbl)

			var d_lbl := Label.new()
			d_lbl.text = str(bdef.get("desc", ""))
			d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d_lbl.add_theme_font_override("font", FONT_BODY)
			d_lbl.add_theme_font_size_override("font_size", 13)
			d_lbl.add_theme_color_override("font_color", Color(0.86, 0.88, 0.94))
			vb.add_child(d_lbl)

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(114.0, 48.0)
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_override("font", FONT_MONO)
			btn.add_theme_font_size_override("font_size", 11)
			var bsb := StyleBoxFlat.new()
			bsb.bg_color = Color(0.14, 0.20, 0.24, 0.96) if not claimed_today else Color(0.14, 0.14, 0.19, 0.90)
			bsb.border_color = accent if (not claimed_today or is_active_choice) else Color("#3D3B56")
			bsb.set_border_width_all(1)
			bsb.set_corner_radius_all(6)
			btn.add_theme_stylebox_override("normal", bsb)
			btn.add_theme_stylebox_override("hover", bsb)
			btn.add_theme_stylebox_override("pressed", bsb)
			btn.add_theme_stylebox_override("disabled", bsb)

			if not claimed_today:
				btn.text = "TUNE IN"
				btn.disabled = false
				btn.add_theme_color_override("font_color", Color("#FFD078"))
				var chosen_id: String = bid
				btn.pressed.connect(func(): _on_tune_pressed(chosen_id))
			elif is_active_choice:
				btn.text = "ACTIVE\n%d WINS" % active_charges
				btn.disabled = true
				btn.add_theme_color_override("font_disabled_color", accent)
			else:
				btn.text = "USED TODAY"
				btn.disabled = true
				btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.57, 0.65))
			hb.add_child(btn)

	if _footer_lbl:
		if claimed_today:
			_footer_lbl.text = "Next tune-in available tomorrow • Charges only spend on Victory."
			_footer_lbl.add_theme_color_override("font_color", Color(0.80, 0.82, 0.88))
		else:
			var next_tk: int = NetHubBuffService.get_next_streak_bonus_tokens()
			var next_st: int = streak + 1
			_footer_lbl.text = "Daily Tune-In Bonus: +25 PET HP • +15 Synapse • +%d Tk (Streak ×%d)" % [next_tk, next_st]
			_footer_lbl.add_theme_color_override("font_color", Color("#7CE0DB"))

func _on_tune_pressed(blessing_id: String) -> void:
	var res: Dictionary = NetHubBuffService.claim_crystal_blessing(blessing_id)
	if not bool(res.get("ok", false)):
		SoundManager.play_cancel()
		return
	SoundManager.play_victory()
	if _agent_portrait:
		_agent_portrait.set_active_agent("happy", true, 1.0)
	var bdef: Dictionary = res.get("blessing", {}) as Dictionary
	var tk: int = int(res.get("bonus_tk", 0))
	var st: int = int(res.get("streak", 1))
	UIManager.show_toast("✦ %s Active! +25 HP, +15 Synapse & +%d Tk (Streak ×%d)" % [str(bdef.get("title", "SYNC")), tk, st])
	blessing_tuned.emit(blessing_id)
	_refresh_ui()
