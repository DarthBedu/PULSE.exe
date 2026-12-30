extends PanelContainer
class_name NetModForgeModal

## Hex's 100% MODs Forge modal in Net 2.0 Home Base.
## Hosts Forge Market (Buy / Upgrade Lv 1->3 + Undernet Pass claim) and Equip MODs.

signal mods_updated
signal closed

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

var _tokens_lbl: Label = null
var _ram_lbl: Label = null
var _tut_banner_lbl: Label = null
var _market_btn: Button = null
var _equip_btn: Button = null
var _market_scroll: ScrollContainer = null
var _market_list: VBoxContainer = null
var _equip_scroll: ScrollContainer = null
var _equip_panel: AgentModsPanel = null
var _active_tab: String = "market"

func _ready() -> void:
	visible = false
	set_meta("modal_opaque", true)
	set_meta("tk_skip", true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 12
	offset_right = -12
	offset_top = 42
	offset_bottom = -42

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.075, 0.115, 0.97)
	bg.border_color = Color(0.45, 0.78, 1.0, 0.85)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(12)
	bg.content_margin_left = 12.0
	bg.content_margin_right = 12.0
	bg.content_margin_top = 12.0
	bg.content_margin_bottom = 12.0
	add_theme_stylebox_override("panel", bg)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	root.add_child(hdr)

	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = "HEX'S MOD FORGE"
	title.add_theme_font_override("font", FONT_MONO)
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.55, 0.82, 1.0))
	hdr.add_child(title)

	_tokens_lbl = Label.new()
	_tokens_lbl.add_theme_font_override("font", FONT_MONO)
	_tokens_lbl.add_theme_font_size_override("font_size", 12)
	_tokens_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.38))
	hdr.add_child(_tokens_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 36)
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	_ram_lbl = Label.new()
	_ram_lbl.add_theme_font_override("font", FONT_MONO)
	_ram_lbl.add_theme_font_size_override("font_size", 11)
	_ram_lbl.add_theme_color_override("font_color", Color(0.38, 0.94, 0.68))
	root.add_child(_ram_lbl)

	_tut_banner_lbl = Label.new()
	_tut_banner_lbl.visible = false
	_tut_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tut_banner_lbl.add_theme_font_override("font", FONT_MONO)
	_tut_banner_lbl.add_theme_font_size_override("font_size", 11)
	_tut_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	root.add_child(_tut_banner_lbl)

	# Sub-tabs
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)

	_market_btn = Button.new()
	_market_btn.text = "FORGE MARKET"
	_market_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_btn.custom_minimum_size = Vector2(0, 38)
	_market_btn.pressed.connect(func(): _switch_tab("market"))
	tabs.add_child(_market_btn)

	_equip_btn = Button.new()
	_equip_btn.text = "EQUIP MODS"
	_equip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equip_btn.custom_minimum_size = Vector2(0, 38)
	_equip_btn.pressed.connect(func(): _switch_tab("equip"))
	tabs.add_child(_equip_btn)

	# Market Scroll
	_market_scroll = ScrollContainer.new()
	_market_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_market_scroll)

	_market_list = VBoxContainer.new()
	_market_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_list.add_theme_constant_override("separation", 8)
	_market_scroll.add_child(_market_list)

	# Equip Scroll
	_equip_scroll = ScrollContainer.new()
	_equip_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_equip_scroll.visible = false
	root.add_child(_equip_scroll)

	_equip_panel = AgentModsPanel.new()
	_equip_panel.mods_changed.connect(_refresh_headers)
	_equip_scroll.add_child(_equip_panel)

func open_modal() -> void:
	visible = true
	_switch_tab("market")
	SoundManager.play_select()

func close_modal() -> void:
	visible = false
	SoundManager.play_cancel()
	closed.emit()

func _switch_tab(tab: String) -> void:
	_active_tab = tab
	_market_scroll.visible = (tab == "market")
	_equip_scroll.visible = (tab == "equip")
	if _market_btn:
		_market_btn.modulate = Color(0.55, 0.85, 1.0) if tab == "market" else Color(0.68, 0.72, 0.8)
	if _equip_btn:
		_equip_btn.modulate = Color(0.55, 0.85, 1.0) if tab == "equip" else Color(0.68, 0.72, 0.8)
	_refresh_headers()
	if tab == "market":
		_rebuild_market()
	else:
		_equip_panel.refresh()

func _refresh_headers() -> void:
	if _tokens_lbl:
		_tokens_lbl.text = "%d Tk" % Global.tokens
	if _ram_lbl:
		_ram_lbl.text = "AGENT RAM: %d / %d KB  ·  SLOTS: %d / %d" % [
			ModService.get_used_ram_kb(),
			ModService.get_max_ram_kb(),
			ModService.get_equipped_ids().size(),
			ModDB.MAX_COMBAT_SLOTS,
		]
	if _tut_banner_lbl:
		var tut_txt: String = NetStoryWayfinder.get_mod_tutorial_checklist_text()
		_tut_banner_lbl.visible = tut_txt != ""
		if tut_txt != "":
			_tut_banner_lbl.text = tut_txt
			_tut_banner_lbl.add_theme_color_override("font_color", Color(0.38, 0.96, 0.65) if tut_txt.begins_with("★") else Color(1.0, 0.86, 0.34))
	mods_updated.emit()

func _rebuild_market() -> void:
	for ch in _market_list.get_children():
		ch.queue_free()

	# Undernet Pass grant card
	_market_list.add_child(_build_pass_card())
	# +8 KB RAM Expansion Chips (Token Sink #3)
	_market_list.add_child(_build_ram_expansion_card())

	for mid in ModDB.get_combat_mod_ids():
		_market_list.add_child(_build_market_row(mid))

func _build_ram_expansion_card() -> PanelContainer:
	var bought: int = TokenEconomyService.get_ram_chips_bought()
	var max_chips: int = TokenEconomyService.RAM_CHIP_COSTS.size()
	var next_cost: int = TokenEconomyService.get_next_ram_chip_cost()
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.16, 0.96)
	sb.border_color = Color(0.28, 0.88, 0.82, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	card.add_child(hb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	var t := Label.new()
	t.text = "[RAM] +%d KB Expansion Chip (%d/%d)" % [TokenEconomyService.RAM_PER_CHIP_KB, bought, max_chips]
	t.add_theme_font_override("font", FONT_MONO)
	t.add_theme_font_size_override("font_size", 12)
	t.add_theme_color_override("font_color", Color(0.38, 0.94, 0.88))
	vb.add_child(t)

	var d := Label.new()
	d.text = "Permanently expands Agent RAM (+%d KB bonus active)." % TokenEconomyService.get_bonus_ram_kb()
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_override("font", FONT_BODY)
	d.add_theme_font_size_override("font_size", 11)
	d.add_theme_color_override("font_color", Color(0.85, 0.88, 0.94))
	vb.add_child(d)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(104, 36)
	btn.add_theme_font_override("font", FONT_MONO)
	btn.add_theme_font_size_override("font_size", 11)
	if next_cost <= 0:
		btn.text = "MAXED"
		btn.disabled = true
	else:
		btn.text = "BUY %d Tk" % next_cost
		btn.disabled = Global.tokens < next_cost
		btn.pressed.connect(func():
			var res: Dictionary = TokenEconomyService.buy_ram_chip()
			if bool(res.get("ok", false)):
				SoundManager.play_victory()
				UIManager.show_toast("◈ " + str(res.get("msg", "")))
				_refresh_headers()
				_rebuild_market()
			else:
				SoundManager.play_cancel()
				UIManager.show_toast(str(res.get("msg", "")))
		)
	hb.add_child(btn)
	return card

func _build_pass_card() -> PanelContainer:
	var has_pass: bool = ModService.has_pass("undernet_pass")
	var has_combat_mod: bool = not ModService.get_owned_combat_ids().is_empty()
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.09, 0.14, 0.95)
	sb.border_color = Color(0.95, 0.84, 0.42, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	card.add_child(hb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	var t := Label.new()
	t.text = "[PASS] Undernet Pass · 0 KB"
	t.add_theme_font_override("font", FONT_MONO)
	t.add_theme_font_size_override("font_size", 12)
	t.add_theme_color_override("font_color", Color(0.95, 0.84, 0.42))
	vb.add_child(t)

	var d := Label.new()
	d.text = "Hex grants this key for free once you own at least 1 combat MOD."
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_override("font", FONT_BODY)
	d.add_theme_font_size_override("font_size", 11)
	d.add_theme_color_override("font_color", Color(0.85, 0.88, 0.94))
	vb.add_child(d)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(96, 36)
	btn.add_theme_font_override("font", FONT_MONO)
	btn.add_theme_font_size_override("font_size", 11)
	if has_pass:
		btn.text = "CLAIMED"
		btn.disabled = true
	elif not has_combat_mod:
		btn.text = "BUY 1 MOD"
		btn.disabled = true
	else:
		btn.text = "CLAIM FREE"
		btn.pressed.connect(func():
			if ModService.grant_pass("undernet_pass"):
				SoundManager.play_confirm()
				UIManager.show_toast("◈ Received Undernet Pass (0 KB)!")
				_rebuild_market()
		)
	hb.add_child(btn)
	return card

func _build_market_row(mid: String) -> PanelContainer:
	var m: Dictionary = ModDB.get_mod(mid)
	var cat: String = str(m.get("category", "stats"))
	var cat_info: Dictionary = ModDB.CATEGORIES.get(cat, {})
	var col: Color = cat_info.get("color", Color(0.55, 0.85, 1.0)) as Color
	var lvl: int = ModService.get_owned_level(mid)
	var ram_kb: int = int(m.get("ram_kb", 0))

	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.095, 0.145, 0.94)
	sb.border_color = Color(col.r, col.g, col.b, 0.72)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	card.add_child(hb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	var hdr_txt := "[%s] %s · %d KB" % [str(cat_info.get("label", cat.to_upper())), str(m.get("name", mid)), ram_kb]
	if lvl > 0:
		hdr_txt += " · Lv %d/%d" % [lvl, ModDB.MAX_MOD_LEVEL]
	var t := Label.new()
	t.text = hdr_txt
	t.add_theme_font_override("font", FONT_MONO)
	t.add_theme_font_size_override("font_size", 12)
	t.add_theme_color_override("font_color", col)
	vb.add_child(t)

	var fx := Label.new()
	var perk_dict: Dictionary = TokenEconomyService.get_mod_perk(mid)
	var perk_txt: String = ("\n⌘ Bonus: " + str(perk_dict.get("label", ""))) if not perk_dict.is_empty() else ""
	fx.text = ModDB.format_effects(mid, maxi(1, lvl), 1.0) + perk_txt
	fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fx.add_theme_font_override("font", FONT_BODY)
	fx.add_theme_font_size_override("font_size", 12)
	fx.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	vb.add_child(fx)

	var btn_col := VBoxContainer.new()
	btn_col.add_theme_constant_override("separation", 4)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(104, 34)
	btn.add_theme_font_override("font", FONT_MONO)
	btn.add_theme_font_size_override("font_size", 11)
	if lvl <= 0:
		var price: int = int(m.get("price", 0))
		btn.text = "BUY %d Tk" % price
		btn.disabled = Global.tokens < price
		btn.pressed.connect(func():
			var res: Dictionary = ModService.buy_mod(mid)
			if bool(res.get("ok", false)):
				SoundManager.play_confirm()
				UIManager.show_toast(str(res.get("msg", "")))
				_refresh_headers()
				_rebuild_market()
			else:
				SoundManager.play_cancel()
				UIManager.show_toast(str(res.get("msg", "")))
		)
	elif lvl < ModDB.MAX_MOD_LEVEL:
		var ucost: int = ModDB.get_upgrade_cost(mid, lvl)
		btn.text = "UPG %d Tk" % ucost
		btn.disabled = Global.tokens < ucost
		btn.pressed.connect(func():
			var res: Dictionary = ModService.upgrade_mod(mid)
			if bool(res.get("ok", false)):
				SoundManager.play_confirm()
				UIManager.show_toast(str(res.get("msg", "")))
				_refresh_headers()
				_rebuild_market()
			else:
				SoundManager.play_cancel()
				UIManager.show_toast(str(res.get("msg", "")))
		)
	else:
		btn.text = "MAXED"
		btn.disabled = true
	btn_col.add_child(btn)
	if lvl > 0:
		var tune_btn := Button.new()
		tune_btn.custom_minimum_size = Vector2(104, 28)
		tune_btn.add_theme_font_override("font", FONT_MONO)
		tune_btn.add_theme_font_size_override("font_size", 10)
		tune_btn.text = "⌘ TUNE %d" % TokenEconomyService.MOD_TUNE_COST
		tune_btn.disabled = (Global.tokens < TokenEconomyService.MOD_TUNE_COST)
		var cap_mid: String = mid
		tune_btn.pressed.connect(func():
			var tr: Dictionary = TokenEconomyService.tune_mod_perk(cap_mid)
			if bool(tr.get("ok", false)):
				SoundManager.play_confirm()
				UIManager.show_toast("⌘ " + str(tr.get("msg", "")))
				_refresh_headers()
				_rebuild_market()
			else:
				SoundManager.play_cancel()
		)
		btn_col.add_child(tune_btn)
	hb.add_child(btn_col)
	return card
