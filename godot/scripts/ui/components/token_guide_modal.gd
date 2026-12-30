extends Control
class_name TokenGuideModal

## Tap-the-Token-Pill Quick Sheet ("What Can I Buy?")
## Hosts 1-tap Chapter 1 Overclock Boosters, smart upgrade/raid recommendations,
## and Prisma Style Boutique Desk Keepsakes & Buster Shot Trails.

signal navigate_requested(target: String)
signal closed

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

var _panel: PanelContainer = null
var _tokens_lbl: Label = null
var _list_vb: VBoxContainer = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	Global.stats_changed.connect(func(_hp, _mx, _tk, _xp):
		if visible:
			refresh()
	)

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.025, 0.05, 0.78)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed):
			close_modal()
	)
	add_child(backdrop)

	_panel = PanelContainer.new()
	_panel.name = "TokenGuidePanel"
	_panel.set_meta("modal_opaque", true)
	_panel.set_meta("tk_skip", true)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = 14.0
	_panel.offset_right = -14.0
	_panel.offset_top = 46.0
	_panel.offset_bottom = -46.0

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.118, 0.122, 0.176, 0.98)
	sb.border_color = Color(0.941, 0.678, 0.302, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_panel.add_child(root)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	root.add_child(hdr)

	_tokens_lbl = Label.new()
	_tokens_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tokens_lbl.add_theme_font_override("font", FONT_MONO)
	_tokens_lbl.add_theme_font_size_override("font_size", 16)
	_tokens_lbl.add_theme_color_override("font_color", Color(0.941, 0.678, 0.302))
	hdr.add_child(_tokens_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(44, 40)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	var intro := PanelContainer.new()
	intro.add_theme_stylebox_override("panel", _card_sb(Color(0.941, 0.678, 0.302, 0.72)))
	var intro_lbl := Label.new()
	intro_lbl.text = "Your 10-card Battle Deck recharges FREE every fight! Use Tokens for Overclock Boosters, upgrades, keepsakes & Boss Raids:"
	intro_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_lbl.add_theme_font_override("font", FONT_BODY)
	intro_lbl.add_theme_font_size_override("font_size", 13)
	intro_lbl.add_theme_color_override("font_color", Color(0.929, 0.902, 0.851))
	intro.add_child(intro_lbl)
	root.add_child(intro)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	_list_vb = VBoxContainer.new()
	_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vb.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_vb)

func open_modal() -> void:
	visible = true
	refresh()
	SoundManager.play_select()

func close_modal() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _card_sb(border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.157, 0.165, 0.231, 0.97)
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.border_width_left = 4
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb

func _section_hdr(txt: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_override("font", FONT_MONO)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", col)
	_list_vb.add_child(lbl)

func refresh() -> void:
	if _tokens_lbl:
		_tokens_lbl.text = "◈ TOKEN GUIDE  ·  %d Tk" % Global.tokens
	if _list_vb == null:
		return
	for ch in _list_vb.get_children():
		_list_vb.remove_child(ch)
		ch.queue_free()

	# 1. Pre-Battle Overclock Boosters (Available in Chapter 1!)
	_section_hdr("⚡ PRE-BATTLE OVERCLOCK BOOSTERS (CH 1+)", Color(0.24, 0.88, 0.96))
	for bid in TokenEconomyService.OVERCLOCK_ORDER:
		var bdef: Dictionary = TokenEconomyService.OVERCLOCK_BOOSTERS[bid] as Dictionary
		var active: bool = TokenEconomyService.has_booster(bid)
		var cost: int = int(bdef.get("cost", 35))
		var bcol: Color = bdef.get("color", Color(0.24, 0.88, 0.96)) as Color
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _card_sb(bcol))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		var t_lbl := Label.new()
		t_lbl.text = "%s — %s" % [str(bdef.get("short", bid)), str(bdef.get("name", bid))]
		t_lbl.add_theme_font_override("font", FONT_MONO)
		t_lbl.add_theme_font_size_override("font_size", 12)
		t_lbl.add_theme_color_override("font_color", bcol.lerp(Color.WHITE, 0.25))
		info.add_child(t_lbl)
		var d_lbl := Label.new()
		d_lbl.text = str(bdef.get("desc", ""))
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_override("font", FONT_BODY)
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.78))
		info.add_child(d_lbl)
		row.add_child(info)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(98, 42)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", FONT_MONO)
		btn.add_theme_font_size_override("font_size", 11)
		if active:
			btn.text = "ACTIVE ✓"
			btn.disabled = true
		else:
			btn.text = "BUY %d Tk" % cost
			btn.disabled = (Global.tokens < cost)
			var cap_bid: String = bid
			btn.pressed.connect(func():
				var res: Dictionary = TokenEconomyService.buy_booster(cap_bid)
				if bool(res.get("ok", false)):
					SoundManager.play_confirm()
					UIManager.show_toast("⚡ " + str(res.get("msg", "Booster armed!")))
					refresh()
				else:
					SoundManager.play_cancel()
					UIManager.show_toast(str(res.get("msg", "Cannot buy.")))
			)
		row.add_child(btn)
		_list_vb.add_child(card)

	# 2. Desk Keepsakes & Shot Trails (Available in Chapter 1!)
	_section_hdr("✦ DESK KEEPSAKES & SHOT TRAILS (CH 1+)", Color(0.95, 0.76, 0.34))
	for k in TokenEconomyService.DESK_KEEPSAKES:
		var kd: Dictionary = k as Dictionary
		var kid: String = str(kd.get("id", ""))
		var owned: bool = TokenEconomyService.owns_keepsake(kid)
		var cost: int = int(kd.get("cost", 150))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _card_sb(Color(0.95, 0.76, 0.34)))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t_lbl := Label.new()
		t_lbl.text = "%s %s" % [str(kd.get("icon", "✦")), str(kd.get("name", kid))]
		t_lbl.add_theme_font_override("font", FONT_MONO)
		t_lbl.add_theme_font_size_override("font_size", 12)
		t_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.56))
		info.add_child(t_lbl)
		var d_lbl := Label.new()
		d_lbl.text = str(kd.get("desc", ""))
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_override("font", FONT_BODY)
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.78))
		info.add_child(d_lbl)
		row.add_child(info)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(98, 42)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", FONT_MONO)
		btn.add_theme_font_size_override("font_size", 11)
		if owned:
			btn.text = "OWNED ✓"
			btn.disabled = true
		else:
			btn.text = "BUY %d Tk" % cost
			btn.disabled = (Global.tokens < cost)
			var cap_kid: String = kid
			btn.pressed.connect(func():
				var res: Dictionary = TokenEconomyService.buy_keepsake(cap_kid)
				if bool(res.get("ok", false)):
					SoundManager.play_victory()
					UIManager.show_toast("✦ " + str(res.get("msg", "Keepsake added!")))
					refresh()
				else:
					SoundManager.play_cancel()
			)
		row.add_child(btn)
		_list_vb.add_child(card)

	var trail_card := PanelContainer.new()
	trail_card.add_theme_stylebox_override("panel", _card_sb(Color(0.24, 0.88, 0.82)))
	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 6)
	trail_card.add_child(tvb)
	var t_hdr := Label.new()
	t_hdr.text = "◎ BUSTER SHOT TRAILS"
	t_hdr.add_theme_font_override("font", FONT_MONO)
	t_hdr.add_theme_font_size_override("font_size", 12)
	t_hdr.add_theme_color_override("font_color", Color(0.45, 0.94, 0.88))
	tvb.add_child(t_hdr)
	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 6)
	tvb.add_child(t_row)
	var active_tid: String = TokenEconomyService.get_active_buster_trail_id()
	for tr in TokenEconomyService.BUSTER_TRAILS:
		var td: Dictionary = tr as Dictionary
		var tid: String = str(td.get("id", "default"))
		var owned_t: bool = TokenEconomyService.owns_buster_trail(tid)
		var tcost: int = int(td.get("cost", 0))
		var tbtn := Button.new()
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.custom_minimum_size = Vector2(0, 42)
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.add_theme_font_override("font", FONT_MONO)
		tbtn.add_theme_font_size_override("font_size", 10)
		var short_nm: String = str(td.get("name", tid)).split(" ")[0].to_upper()
		if tid == active_tid:
			tbtn.text = "★ %s" % short_nm
		elif owned_t:
			tbtn.text = short_nm
		else:
			tbtn.text = "%s\n%d Tk" % [short_nm, tcost]
			tbtn.disabled = (Global.tokens < tcost)
		var cap_tid: String = tid
		tbtn.pressed.connect(func():
			var res: Dictionary = TokenEconomyService.buy_or_equip_buster_trail(cap_tid)
			if bool(res.get("ok", false)):
				SoundManager.play_select()
				UIManager.show_toast("◎ " + str(res.get("msg", "")))
				refresh()
			else:
				SoundManager.play_cancel()
		)
		t_row.add_child(tbtn)
	_list_vb.add_child(trail_card)

	# 3. Shops, Upgrades & Raids Roadmap
	_section_hdr("◆ WHERE ELSE TO SPEND TOKENS", Color(0.75, 0.86, 1.0))
	for rec in TokenEconomyService.get_token_guide_recommendations():
		var rd: Dictionary = rec as Dictionary
		var unlocked: bool = bool(rd.get("unlocked", false))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _card_sb(Color(0.38, 0.72, 0.96) if unlocked else Color(0.40, 0.42, 0.52)))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)
		var title := Label.new()
		title.text = str(rd.get("title", ""))
		title.add_theme_font_override("font", FONT_MONO)
		title.add_theme_font_size_override("font_size", 12)
		title.add_theme_color_override("font_color", Color(0.929, 0.902, 0.851) if unlocked else Color(0.68, 0.70, 0.76))
		vb.add_child(title)
		var desc := Label.new()
		desc.text = str(rd.get("desc", ""))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_override("font", FONT_BODY)
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", Color(0.80, 0.80, 0.84))
		vb.add_child(desc)
		var go_btn := Button.new()
		go_btn.text = str(rd.get("cta", "OPEN ▸"))
		go_btn.custom_minimum_size = Vector2(0, 38)
		go_btn.focus_mode = Control.FOCUS_NONE
		go_btn.disabled = not unlocked
		go_btn.add_theme_font_override("font", FONT_MONO)
		go_btn.add_theme_font_size_override("font_size", 11)
		if unlocked:
			var target_id: String = str(rd.get("target", ""))
			go_btn.pressed.connect(func():
				SoundManager.play_select()
				close_modal()
				navigate_requested.emit(target_id)
			)
		vb.add_child(go_btn)
		_list_vb.add_child(card)
