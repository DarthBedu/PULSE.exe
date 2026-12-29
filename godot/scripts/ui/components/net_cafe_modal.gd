extends Control
class_name NetCafeModal

## 2F Byte & Brew Cafe menu modal: daily free Data Tea, 3 pre-battle specialty drinks,
## and quick cafe pastry snacks.

signal closed
signal drink_ordered(popup_text: String)

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

var _panel: PanelContainer = null
var _tokens_lbl: Label = null
var _barista_tex_rect: TextureRect = null
var _barista_line_lbl: Label = null
var _active_badge_lbl: Label = null
var _discount_lbl: Label = null
var _menu_box: VBoxContainer = null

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
	_panel.custom_minimum_size = Vector2(436.0, 600.0)
	_panel.offset_left = -218.0
	_panel.offset_top = -300.0
	_panel.offset_right = 218.0
	_panel.offset_bottom = 300.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color("#181A24")
	psb.border_color = Color("#E38C9C")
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
	title.text = "2F // BYTE & BREW CAFE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", FONT_MONO)
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#E38C9C"))
	hdr.add_child(title)

	var tk_pill := PanelContainer.new()
	var tk_sb := StyleBoxFlat.new()
	tk_sb.bg_color = Color(0.14, 0.13, 0.11, 0.96)
	tk_sb.border_color = Color("#D99338")
	tk_sb.set_border_width_all(1)
	tk_sb.set_corner_radius_all(6)
	tk_sb.content_margin_left = 8.0
	tk_sb.content_margin_right = 8.0
	tk_sb.content_margin_top = 4.0
	tk_sb.content_margin_bottom = 4.0
	tk_pill.add_theme_stylebox_override("panel", tk_sb)
	hdr.add_child(tk_pill)

	_tokens_lbl = Label.new()
	_tokens_lbl.add_theme_font_override("font", FONT_MONO)
	_tokens_lbl.add_theme_font_size_override("font_size", 12)
	_tokens_lbl.add_theme_color_override("font_color", Color("#FFD078"))
	tk_pill.add_child(_tokens_lbl)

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

	# Barista Counter Strip
	var b_card := PanelContainer.new()
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.125, 0.115, 0.165, 0.96)
	b_sb.border_color = Color("#B55469")
	b_sb.set_border_width_all(1)
	b_sb.set_corner_radius_all(8)
	b_sb.content_margin_left = 10.0
	b_sb.content_margin_right = 10.0
	b_sb.content_margin_top = 8.0
	b_sb.content_margin_bottom = 8.0
	b_card.add_theme_stylebox_override("panel", b_sb)
	root.add_child(b_card)

	var b_hb := HBoxContainer.new()
	b_hb.add_theme_constant_override("separation", 10)
	b_card.add_child(b_hb)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(62.0, 62.0)
	var pf_sb := StyleBoxFlat.new()
	pf_sb.bg_color = Color(0.08, 0.08, 0.12, 1.0)
	pf_sb.border_color = Color("#E38C9C")
	pf_sb.set_border_width_all(1)
	pf_sb.set_corner_radius_all(6)
	p_frame.add_theme_stylebox_override("panel", pf_sb)
	b_hb.add_child(p_frame)

	_barista_tex_rect = TextureRect.new()
	_barista_tex_rect.custom_minimum_size = Vector2(56.0, 56.0)
	_barista_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_barista_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_barista_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var binfo: Dictionary = CharacterManager.get_npc_portrait_info("barista")
	if binfo.has("texture"):
		_barista_tex_rect.texture = binfo["texture"] as Texture2D
	p_frame.add_child(_barista_tex_rect)

	var b_vb := VBoxContainer.new()
	b_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_vb.add_theme_constant_override("separation", 3)
	b_hb.add_child(b_vb)

	_barista_line_lbl = Label.new()
	_barista_line_lbl.text = "Evening, you two. Pull up a stool — fresh pot's steeped."
	_barista_line_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_barista_line_lbl.add_theme_font_override("font", FONT_BODY)
	_barista_line_lbl.add_theme_font_size_override("font_size", 13)
	_barista_line_lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.96))
	b_vb.add_child(_barista_line_lbl)

	_active_badge_lbl = Label.new()
	_active_badge_lbl.add_theme_font_override("font", FONT_MONO)
	_active_badge_lbl.add_theme_font_size_override("font_size", 11)
	_active_badge_lbl.add_theme_color_override("font_color", Color("#FFD078"))
	b_vb.add_child(_active_badge_lbl)

	_discount_lbl = Label.new()
	_discount_lbl.text = "★ 20% REGULARS' DISCOUNT ACTIVE"
	_discount_lbl.add_theme_font_override("font", FONT_MONO)
	_discount_lbl.add_theme_font_size_override("font_size", 11)
	_discount_lbl.add_theme_color_override("font_color", Color("#7CE0DB"))
	b_vb.add_child(_discount_lbl)

	# Scroll Menu
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	_menu_box = VBoxContainer.new()
	_menu_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_menu_box)

	var foot := Label.new()
	foot.text = "Pre-battle drink charges only spend on Victory • Stacks with Crystal Shrine!"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_theme_font_override("font", FONT_BODY)
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", Color(0.75, 0.77, 0.85))
	root.add_child(foot)

func open_modal() -> void:
	_refresh_ui()
	visible = true
	SoundManager.play_select()
	UIManager.push_overlay(&"net_cafe_menu", self, close_modal)

func close_modal() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _add_menu_card(title_txt: String, desc_txt: String, accent: Color, btn_txt: String, btn_disabled: bool, is_active: bool, cb: Callable) -> void:
	if _menu_box == null:
		return
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.13, 0.14, 0.19, 0.96) if is_active else Color(0.115, 0.12, 0.165, 0.94)
	csb.border_color = accent if is_active else Color(accent.r, accent.g, accent.b, 0.55)
	csb.set_border_width_all(2 if is_active else 1)
	csb.border_width_left = 4
	csb.set_corner_radius_all(8)
	csb.content_margin_left = 10.0
	csb.content_margin_right = 10.0
	csb.content_margin_top = 8.0
	csb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", csb)
	_menu_box.add_child(card)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	card.add_child(hb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)
	hb.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.add_theme_font_override("font", FONT_MONO)
	t_lbl.add_theme_font_size_override("font_size", 12)
	t_lbl.add_theme_color_override("font_color", accent)
	vb.add_child(t_lbl)

	var d_lbl := Label.new()
	d_lbl.text = desc_txt
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_override("font", FONT_BODY)
	d_lbl.add_theme_font_size_override("font_size", 12)
	d_lbl.add_theme_color_override("font_color", Color(0.86, 0.88, 0.94))
	vb.add_child(d_lbl)

	var btn := Button.new()
	btn.text = btn_txt
	btn.disabled = btn_disabled
	btn.custom_minimum_size = Vector2(114.0, 44.0)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", FONT_MONO)
	btn.add_theme_font_size_override("font_size", 11)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.15, 0.16, 0.22, 0.96) if not btn_disabled else Color(0.12, 0.12, 0.16, 0.85)
	bsb.border_color = accent if not btn_disabled else Color("#3D3B56")
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", bsb)
	btn.add_theme_stylebox_override("hover", bsb)
	btn.add_theme_stylebox_override("pressed", bsb)
	btn.add_theme_stylebox_override("disabled", bsb)
	btn.add_theme_color_override("font_color", Color("#FFD078"))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.65))
	if not btn_disabled:
		btn.pressed.connect(cb)
	hb.add_child(btn)

func _refresh_ui() -> void:
	if _tokens_lbl:
		_tokens_lbl.text = "%d Tk" % Global.tokens
	var has_disc: bool = NetHubBuffService.has_cafe_discount()
	if _discount_lbl:
		_discount_lbl.visible = has_disc
	var active: Dictionary = NetHubBuffService.get_active_cafe_buff()
	var active_id: String = str(active.get("id", ""))
	var active_charges: int = int(active.get("charges", 0))
	if _active_badge_lbl:
		if not active.is_empty():
			var adef: Dictionary = active["def"] as Dictionary
			_active_badge_lbl.text = "ACTIVE: %s (%d wins left)" % [str(adef.get("title", "")), active_charges]
			_active_badge_lbl.visible = true
		else:
			_active_badge_lbl.text = "NO ACTIVE DRINK BUFF"
			_active_badge_lbl.visible = true

	if _menu_box == null:
		return
	for ch in _menu_box.get_children():
		ch.queue_free()

	# 1. Daily Free House Data Tea
	var tea_claimed: bool = NetHubBuffService.is_daily_tea_claimed()
	var tea_title: String = "MIDNIGHT MINT DAILY TEA" if has_disc else "HOUSE DATA TEA"
	var tea_hp: int = 25 if has_disc else 15
	var tea_syn: int = 20 if has_disc else 10
	_add_menu_card(
		tea_title,
		"+%d HP, +%d Synapse & +10%% Compute Rate (2 wins)" % [tea_hp, tea_syn],
		NetPalette.CORAL_LIGHT,
		"✓ CLAIMED" if tea_claimed else "FREE TEA",
		tea_claimed,
		active_id == "house_tea" and active_charges > 0,
		_on_daily_tea_pressed
	)

	# 2. 3 Pre-Battle Specialty Drinks
	for did in NetHubBuffService.CAFE_ORDER:
		var ddef: Dictionary = NetHubBuffService.CAFE_DRINKS[did] as Dictionary
		var cost: int = NetHubBuffService.get_drink_cost(did)
		var is_act: bool = (did == active_id and active_charges > 0)
		var btn_label: String = ("RE-ORDER (%d Tk)" % cost) if is_act else ("ORDER (%d Tk)" % cost)
		var desc_str: String = "%s • +%d HP" % [str(ddef.get("desc", "")), int(ddef.get("hp", 10))]
		var chosen_id: String = did
		_add_menu_card(
			str(ddef.get("title", did)),
			desc_str,
			ddef.get("color", NetPalette.GOLD_MID) as Color,
			btn_label,
			false,
			is_act,
			func(): _on_order_drink_pressed(chosen_id)
		)

	# 3. Byte & Brew Pastry Snack
	_add_menu_card(
		"BYTE & BREW PASTRY",
		"+30 PET HP • Quick Cafe Snack",
		NetPalette.GOLD_LIGHT,
		"SNACK (15 Tk)",
		false,
		false,
		_on_snack_pressed
	)

func _on_daily_tea_pressed() -> void:
	var res: Dictionary = NetHubBuffService.claim_daily_tea()
	if not bool(res.get("ok", false)):
		SoundManager.play_cancel()
		return
	SoundManager.play_heal()
	var hp_g: int = int(res.get("hp", 15))
	var syn_g: int = int(round(float(res.get("syn", 10.0))))
	if _barista_line_lbl:
		_barista_line_lbl.text = "Steeped fresh for you! Enjoy the Data Tea."
	UIManager.show_toast("⊕ Daily Data Tea: +%d HP, +%d Synapse & +10%% Compute Rate!" % [hp_g, syn_g])
	drink_ordered.emit("⊕ +%d HP & +%d SYN!" % [hp_g, syn_g])
	_refresh_ui()

func _on_order_drink_pressed(drink_id: String) -> void:
	var res: Dictionary = NetHubBuffService.buy_cafe_drink(drink_id)
	if not bool(res.get("ok", false)):
		SoundManager.play_cancel()
		var cost: int = int(res.get("cost", 25))
		UIManager.show_toast("⊕ Need %d Tokens for that drink!" % cost)
		return
	SoundManager.play_heal()
	var ddef: Dictionary = res.get("drink", {}) as Dictionary
	var short_n: String = str(ddef.get("short", "DRINK"))
	if _barista_line_lbl:
		_barista_line_lbl.text = "One %s coming right up! Stay sharp out there." % str(ddef.get("title", short_n))
	UIManager.show_toast("⊕ %s Active! (%s)" % [str(ddef.get("title", short_n)), str(ddef.get("desc", ""))])
	drink_ordered.emit("⊕ %s!" % short_n)
	_refresh_ui()

func _on_snack_pressed() -> void:
	var snack: Dictionary = PetManager.feed_snack(15, 30)
	if bool(snack.get("ok", false)):
		SoundManager.play_heal()
		if _barista_line_lbl:
			_barista_line_lbl.text = "Warm pastry right out of the oven!"
		UIManager.show_toast("⊕ Byte & Brew Pastry: +30 PET HP (-15 Tk)!")
		drink_ordered.emit("⊕ +30 PET HP!")
		_refresh_ui()
	elif str(snack.get("reason", "")) == "full":
		SoundManager.play_cancel()
		UIManager.show_toast("⊕ Your PET is already at full HP!")
	else:
		SoundManager.play_cancel()
		UIManager.show_toast("⊕ Cafe pastries cost 15 Tokens.")
