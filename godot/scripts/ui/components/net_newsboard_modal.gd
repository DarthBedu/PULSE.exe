extends Control
class_name NetNewsboardModal

## Warm Dusk Tokyo Town Newsboard overlay displaying story-reactive
## street bulletins, Mika's investigative column, and district notices.

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

var _list_box: VBoxContainer = null
var _date_lbl: Label = null

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.02, 0.04, 0.78)
	backdrop.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed):
			close_modal()
	)
	add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_meta("modal_opaque", true)
	panel.set_meta("tk_skip", true)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(436.0, 560.0)
	panel.offset_left = -218.0
	panel.offset_top = -280.0
	panel.offset_right = 218.0
	panel.offset_bottom = 280.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.095, 0.092, 0.135, 0.98)
	psb.border_color = Color("#D99338")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(10)
	psb.content_margin_left = 14.0
	psb.content_margin_right = 14.0
	psb.content_margin_top = 12.0
	psb.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", psb)
	add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	root_vbox.add_child(hdr)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	hdr.add_child(title_box)

	var title := Label.new()
	title.text = "NET 2.0 // TOWN NEWSBOARD"
	title.add_theme_font_override("font", FONT_MONO)
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color("#FFD078"))
	title_box.add_child(title)

	_date_lbl = Label.new()
	_date_lbl.text = "CENTRAL PLAZA BULLETIN • EVENING EDITION"
	_date_lbl.add_theme_font_override("font", FONT_MONO)
	_date_lbl.add_theme_font_size_override("font_size", 11)
	_date_lbl.add_theme_color_override("font_color", Color(0.72, 0.70, 0.80))
	title_box.add_child(_date_lbl)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(82.0, 40.0)
	close_btn.text = "✕ CLOSE"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_override("font", FONT_MONO)
	close_btn.add_theme_font_size_override("font_size", 13)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.15, 0.14, 0.21, 0.96)
	csb.border_color = Color("#5E6885")
	csb.set_border_width_all(1)
	csb.set_corner_radius_all(6)
	close_btn.add_theme_stylebox_override("normal", csb)
	close_btn.add_theme_stylebox_override("hover", csb)
	close_btn.add_theme_stylebox_override("pressed", csb)
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vbox.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_list_box)

func open_modal() -> void:
	_rebuild_clippings()
	visible = true
	SoundManager.play_select()
	UIManager.push_overlay(&"net_newsboard", self, close_modal)

func close_modal() -> void:
	if not visible:
		return
	visible = false
	SoundManager.play_cancel()

func _add_clipping(tag: String, headline: String, body: String, accent: Color) -> void:
	if _list_box == null:
		return
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.125, 0.18, 0.96)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.78)
	sb.set_border_width_all(1)
	sb.border_width_left = 4
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.add_theme_font_override("font", FONT_MONO)
	tag_lbl.add_theme_font_size_override("font_size", 11)
	tag_lbl.add_theme_color_override("font_color", accent)
	vb.add_child(tag_lbl)

	var h_lbl := Label.new()
	h_lbl.text = headline
	h_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_lbl.add_theme_font_override("font", FONT_MONO)
	h_lbl.add_theme_font_size_override("font_size", 13)
	h_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.92))
	vb.add_child(h_lbl)

	var b_lbl := Label.new()
	b_lbl.text = body
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_lbl.add_theme_font_override("font", FONT_BODY)
	b_lbl.add_theme_font_size_override("font_size", 13)
	b_lbl.add_theme_color_override("font_color", Color(0.82, 0.80, 0.88))
	vb.add_child(b_lbl)

	_list_box.add_child(card)

func _rebuild_clippings() -> void:
	if _list_box == null:
		return
	for ch in _list_box.get_children():
		ch.queue_free()

	var net_open: bool = Global.is_net_shop_online()
	var ch2_cleared: int = int(StoryManager.get_subchapter_progress(2).get("cleared", 0))
	var mika_done: bool = bool(Global.p2.get("mika_scoop_done", false))
	var kairo_done: bool = bool(Global.p2.get("kairo_discount", false))
	var blend_done: bool = QuestManager.get_state("barista_midnight_blend") == "completed"
	var pixel_done: bool = bool(Global.p2.get("pixel_rescued", false))

	# 1. Lead Column
	if mika_done:
		_add_clipping(
			"INVESTIGATION • BY MIKA",
			"02:14 VOLTAGE DROPS: PLAZA LAMPS BLINKED TOGETHER",
			"Independent trace logs confirm four main-square conduits dipped on the exact same cycle last night. Guild Desk has not yet commented on possible north-gate resonance.",
			Color("#FFD078")
		)
	else:
		_add_clipping(
			"CIVIC NOTICE • MUNICIPAL DESK",
			"LOCAL RELAYS NOMINAL FOR EVENING SYNC",
			"All public lighting and terrace uplinks remain steady. Residents are reminded to report flickering streetlamps to the Guild Desk instead of opening junction panels.",
			Color("#7CE0DB")
		)

	# 2. Market Street Notice
	if not net_open:
		_add_clipping(
			"MARKET STREET • LOCKDOWN",
			"OUTBOUND SHUTTER DELAY",
			"Prompt Mart, Mod Forge, and PixelPop remain on standby while a gateway breach holds outbound relays shut.",
			Color("#C9324E")
		)
	elif kairo_done:
		_add_clipping(
			"MARKET STREET • RESTOCK",
			"B1 LIFT REPAIRED — FULL SHELVES AT KAIRO MART",
			"Three salvaged supply crates arrived dry off the west lift. Kairo notes regular Operators will see trimmed counter prices while the batch lasts.",
			Color("#D99338")
		)
	else:
		_add_clipping(
			"MARKET STREET • TRADE",
			"EVENING SUPPLY DROP POSTED",
			"Fresh Prompts and spare capacitors have cleared quarantine inspection. Lanterns along the terrace stay lit until late shift.",
			Color("#D99338")
		)

	# 3. Neighborhood Board (Cafe & East Park)
	var cafe_line: String = (
		"Midnight Mint is now pouring every evening on 2F — Hex reportedly finished a whole mug without complaining."
		if blend_done else
		"Byte & Brew pours warm Data Tea on the 2F cedar balcony once the lower market winds down."
	)
	var park_line: String = (
		"Update: Pixel was found in B1 and is happily circling the East Park benches again. Thanks from Nori."
		if pixel_done else
		"Lost companion program near the west stairwell. Responds to soft chimes; dislikes dark vents."
	)
	_add_clipping("NEIGHBORHOOD • 2F & PARK", "BYTE & BREW / EAST PARK BOARD", cafe_line + "\n\n" + park_line, Color("#B55469"))

	# 4. North Gate Advisory
	if ch2_cleared >= 3:
		_add_clipping(
			"FIREWALL WATCH • ADVISORY",
			"ARCHIVE 01 CONDUIT UNSEALED",
			"Authorized Operators may cross the north Quarantine Gate toward Archive 01. Expect damp lower stacks and heavy carrier static.",
			Color("#9E66E8")
		)
	elif net_open:
		_add_clipping(
			"FIREWALL WATCH • ADVISORY",
			"NORTH GATE STATIC ELEVATED",
			"Watch posts report rhythmic hum along the Quarantine rail after dusk. Only cleared personnel may enter the Firewall deck.",
			Color("#C9324E")
		)
