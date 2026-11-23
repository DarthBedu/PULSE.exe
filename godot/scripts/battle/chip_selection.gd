extends Control
class_name ChipSelectionMenu

signal chips_confirmed(selected_chips: Array)

@onready var hand_container: HBoxContainer = $VBoxContainer/HandContainer
@onready var selected_container: HBoxContainer = $VBoxContainer/SelectedContainer
@onready var send_button: Button = $VBoxContainer/SendButton
@onready var pa_banner: PanelContainer = get_node_or_null("VBoxContainer/PaBanner")
@onready var pa_label: Label = get_node_or_null("VBoxContainer/PaBanner/PaLabel")

var current_pa: Dictionary = {}
var was_pa_active: bool = false

const BN_ASSETS_TEX = preload("res://assets/sprites/bn_assets.png")
const ProgramAdvanceEngine = preload("res://scripts/battle/program_advance.gd")
const CHIP_ICONS = {
	"Cannon": Rect2(440, 0, 96, 94),
	"Spread Gun": Rect2(636, 0, 96, 93),
	"Holo-Blade": Rect2(98, 130, 96, 92),
	"Sys-Heal 50": Rect2(734, 0, 96, 93),
	"Aura Barrier": Rect2(832, 0, 96, 92),
	"Area Grab": Rect2(538, 0, 96, 94),
	"Bomb": Rect2(0, 130, 96, 92)
}

func _get_chip_icon(chip_name: String) -> Texture2D:
	if CHIP_ICONS.has(chip_name):
		var at = AtlasTexture.new()
		at.atlas = BN_ASSETS_TEX
		at.region = CHIP_ICONS[chip_name]
		return at
	return null

var drawn_hand: Array = []
var selected_chips: Array = []
const MAX_SELECTION: int = 3

func _ready() -> void:
	send_button.pressed.connect(_on_send_pressed)

func open_menu() -> void:
	SoundManager.play_confirm()
	visible = true
	selected_chips.clear()
	current_pa.clear()
	was_pa_active = false
	if pa_banner:
		pa_banner.visible = false
	_draw_hand(5)
	_refresh_ui()

func close_menu() -> void:
	visible = false

func _draw_hand(count: int) -> void:
	drawn_hand.clear()
	var pool = Global.folder.duplicate(true)
	if pool.is_empty():
		pool = Global.default_deck.duplicate(true)
	pool.shuffle()
	for i in range(mini(count, pool.size())):
		drawn_hand.append(pool[i])

const TAG_COLORS = {
	"Strike": Color(0.95, 0.3, 0.28),
	"Guard": Color(0.25, 0.6, 1.0),
	"Patch": Color(0.2, 0.85, 0.45),
	"Disrupt": Color(0.7, 0.4, 0.95),
	"Boost": Color(1.0, 0.75, 0.2)
}

func _refresh_ui() -> void:
	# Program Advance Check
	var adv = ProgramAdvanceEngine.check_advance(selected_chips)
	var is_pa = not adv.is_empty()
	current_pa = adv

	if is_pa:
		if not was_pa_active:
			SoundManager.play_advance()
			was_pa_active = true
		if pa_banner and pa_label:
			pa_banner.visible = true
			pa_label.text = "⚡ PROGRAM ADVANCE: %s!! (%d DMG)" % [current_pa["title"], current_pa["dmg"]]
			pa_label.modulate = current_pa.get("color", Color(1.0, 0.85, 0.2))
		if send_button:
			send_button.text = "⚡ TRANSMIT ADVANCE: %s" % current_pa["title"]
			send_button.modulate = Color(1.4, 1.3, 0.4)
	else:
		was_pa_active = false
		if pa_banner:
			pa_banner.visible = false
		if send_button:
			send_button.text = "TRANSMIT TO AGENT"
			send_button.modulate = Color(0.2, 0.9, 0.8)

	# Render Selected Queue (Top Slots)
	for child in selected_container.get_children():
		child.queue_free()

	for i in range(MAX_SELECTION):
		var slot_panel = PanelContainer.new()
		slot_panel.custom_minimum_size = Vector2(88, 52)
		var ssb = StyleBoxFlat.new()
		ssb.corner_radius_top_left = 4
		ssb.corner_radius_top_right = 4
		ssb.corner_radius_bottom_right = 4
		ssb.corner_radius_bottom_left = 4
		ssb.border_width_left = 2
		ssb.border_width_top = 2
		ssb.border_width_right = 2
		ssb.border_width_bottom = 2

		var slot_vbox = VBoxContainer.new()
		slot_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_vbox.add_theme_constant_override("separation", 2)

		if i < selected_chips.size():
			var c = selected_chips[i]
			var c_tag = c.get("tag", Global.get_chip_tag(c.name))
			var tag_c = TAG_COLORS.get(c_tag, Color(0.2, 0.85, 1.0))

			if is_pa:
				ssb.bg_color = Color(0.18, 0.14, 0.04, 0.95)
				ssb.border_color = Color(1.0, 0.85, 0.2)
			else:
				ssb.bg_color = Color(0.06, 0.1, 0.18, 0.95)
				ssb.border_color = tag_c

			var name_lbl = Label.new()
			name_lbl.text = c.name.to_upper()
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.add_theme_font_size_override("font_size", 10)
			name_lbl.add_theme_color_override("font_color", Color.WHITE)
			slot_vbox.add_child(name_lbl)

			var sub_lbl = Label.new()
			sub_lbl.text = "[%s] %d DMG" % [c_tag.to_upper(), c.dmg]
			sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sub_lbl.add_theme_font_size_override("font_size", 9)
			sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if is_pa else tag_c)
			slot_vbox.add_child(sub_lbl)
		else:
			ssb.bg_color = Color(0.04, 0.06, 0.1, 0.75)
			ssb.border_color = Color(0.2, 0.35, 0.5, 0.6)

			var empty_lbl = Label.new()
			empty_lbl.text = "[ SLOT %d ]" % (i + 1)
			empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_lbl.add_theme_font_size_override("font_size", 10)
			empty_lbl.add_theme_color_override("font_color", Color(0.5, 0.6, 0.7, 0.8))
			slot_vbox.add_child(empty_lbl)

		slot_panel.add_theme_stylebox_override("panel", ssb)
		slot_panel.add_child(slot_vbox)
		selected_container.add_child(slot_panel)

	# Render Hand Cards (Battle Network Authentic Chip Layout)
	for child in hand_container.get_children():
		child.queue_free()

	for chip in drawn_hand:
		var is_selected = selected_chips.has(chip)
		var tag = chip.get("tag", Global.get_chip_tag(chip.name))
		var tag_col = TAG_COLORS.get(tag, Color(0.2, 0.85, 1.0))

		var btn = Button.new()
		btn.custom_minimum_size = Vector2(84, 116)

		# Custom Card StyleBox
		var card_sb = StyleBoxFlat.new()
		card_sb.corner_radius_top_left = 6
		card_sb.corner_radius_top_right = 6
		card_sb.corner_radius_bottom_right = 6
		card_sb.corner_radius_bottom_left = 6
		card_sb.bg_color = Color(0.05, 0.08, 0.14)
		card_sb.border_width_left = 2
		card_sb.border_width_top = 2
		card_sb.border_width_right = 2
		card_sb.border_width_bottom = 2

		if is_selected:
			card_sb.border_color = Color(1.0, 0.85, 0.2)
			card_sb.border_width_left = 3
			card_sb.border_width_top = 3
			card_sb.border_width_right = 3
			card_sb.border_width_bottom = 3
			card_sb.bg_color = Color(0.12, 0.14, 0.08)
		else:
			card_sb.border_color = tag_col

		btn.add_theme_stylebox_override("normal", card_sb)
		btn.add_theme_stylebox_override("hover", card_sb)
		btn.add_theme_stylebox_override("pressed", card_sb)

		var card_vbox = VBoxContainer.new()
		card_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		card_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_vbox.add_theme_constant_override("separation", 2)

		# 1. Header Banner (Tag-colored bar with chip name)
		var hdr_panel = PanelContainer.new()
		hdr_panel.custom_minimum_size = Vector2(0, 18)
		var hsb = StyleBoxFlat.new()
		hsb.bg_color = tag_col
		hsb.corner_radius_top_left = 4
		hsb.corner_radius_top_right = 4
		hdr_panel.add_theme_stylebox_override("panel", hsb)

		var name_lbl = Label.new()
		name_lbl.text = chip.name.to_upper()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 9)
		name_lbl.add_theme_color_override("font_color", Color.BLACK)
		hdr_panel.add_child(name_lbl)
		card_vbox.add_child(hdr_panel)

		# 2. Illustration Inset Window
		var art_frame = PanelContainer.new()
		art_frame.custom_minimum_size = Vector2(74, 58)
		art_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var asb = StyleBoxFlat.new()
		asb.bg_color = Color(0.02, 0.04, 0.08)
		asb.border_width_left = 1
		asb.border_width_top = 1
		asb.border_width_right = 1
		asb.border_width_bottom = 1
		asb.border_color = Color(0.15, 0.25, 0.4)
		art_frame.add_theme_stylebox_override("panel", asb)

		var icon_tex = _get_chip_icon(chip.name)
		if icon_tex:
			var tex_rect = TextureRect.new()
			tex_rect.custom_minimum_size = Vector2(58, 52)
			tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_rect.texture = icon_tex
			tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			art_frame.add_child(tex_rect)
		card_vbox.add_child(art_frame)

		# 3. Footer Bar: Tag badge & DMG
		var footer_hbox = HBoxContainer.new()
		footer_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		footer_hbox.add_theme_constant_override("separation", 6)

		var tag_badge = Label.new()
		tag_badge.text = "[%s]" % tag.substr(0, 4).to_upper()
		tag_badge.add_theme_font_size_override("font_size", 9)
		tag_badge.add_theme_color_override("font_color", tag_col)
		footer_hbox.add_child(tag_badge)

		var dmg_lbl = Label.new()
		dmg_lbl.text = "%d" % chip.dmg
		dmg_lbl.add_theme_font_size_override("font_size", 11)
		dmg_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
		footer_hbox.add_child(dmg_lbl)

		card_vbox.add_child(footer_hbox)
		btn.add_child(card_vbox)

		btn.pressed.connect(func(): _toggle_chip_selection(chip, btn))
		hand_container.add_child(btn)

func _toggle_chip_selection(chip: Dictionary, btn: Button) -> void:
	SoundManager.play_confirm()
	if selected_chips.has(chip):
		selected_chips.erase(chip)
		btn.modulate = Color.WHITE
	else:
		if selected_chips.size() < MAX_SELECTION:
			selected_chips.append(chip)
			btn.modulate = Color(1.4, 1.4, 0.4)
	_refresh_ui()

func _on_send_pressed() -> void:
	SoundManager.play_confirm()
	if not current_pa.is_empty():
		# Program Advance fused!
		SoundManager.play_advance()
		Global.active_loadout = [current_pa.duplicate(true)]
		visible = false
		chips_confirmed.emit([current_pa])
	elif not selected_chips.is_empty():
		Global.active_loadout = selected_chips.duplicate()
		visible = false
		chips_confirmed.emit(selected_chips)
	else:
		visible = false
