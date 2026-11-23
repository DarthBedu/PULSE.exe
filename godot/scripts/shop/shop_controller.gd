extends Control
class_name ShopController

signal shop_closed

@onready var modal_panel: PanelContainer = get_node_or_null("CenterContainer/PanelContainer")
@onready var token_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/HeaderHBox/TokenLabel")
@onready var items_container: VBoxContainer = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ItemsContainer")
@onready var close_button: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/HeaderHBox/CloseButton")
@onready var status_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/StatusLabel")

const BN_ASSETS_TEX = preload("res://assets/sprites/bn_assets.png")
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

const SHOP_ITEMS = [
	{"id": "Cannon", "name": "Cannon", "dmg": 40, "cost": 50, "type": "buster"},
	{"id": "Spread", "name": "Spread Gun", "dmg": 30, "cost": 80, "type": "spread"},
	{"id": "Sword", "name": "Holo-Blade", "dmg": 80, "cost": 120, "type": "sword"},
	{"id": "Barrier", "name": "Aura Barrier", "dmg": 0, "cost": 100, "type": "defense"},
	{"id": "Grab", "name": "Area Grab", "dmg": 0, "cost": 150, "type": "grab"},
	{"id": "Heal", "name": "Sys-Heal 50", "dmg": 50, "cost": 100, "type": "heal"}
]

func _ready() -> void:
	visible = false
	if close_button:
		close_button.pressed.connect(close_shop)
	Global.stats_changed.connect(func(_h, _m, _t, _e):
		_update_token_display()
	)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String) -> void:
	if not modal_panel:
		return
	var th = Global.get_current_theme()
	var pri = th.get("primary", Color(0.2, 0.85, 1.0))
	var bg = th.get("bg", Color(0.04, 0.08, 0.16))
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg.lerp(Color(0.02, 0.03, 0.06), 0.4)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = pri
	sb.set_corner_radius_all(8)
	sb.shadow_color = pri.lerp(Color.BLACK, 0.7)
	sb.shadow_size = 10
	modal_panel.add_theme_stylebox_override("panel", sb)

func open_shop() -> void:
	visible = true
	SoundManager.play_confirm()
	_apply_theme(Global.theme_id)
	_update_token_display()
	_populate_shop()

func close_shop() -> void:
	SoundManager.play_confirm()
	visible = false
	shop_closed.emit()

func _update_token_display() -> void:
	if token_label:
		token_label.text = "🪙 %dz" % Global.tokens

func _populate_shop() -> void:
	if not items_container:
		return
	for child in items_container.get_children():
		child.queue_free()

	# 1. Upgrades Section Header
	_add_section_header("⚡ PET SYSTEM UPGRADES", Color(1.0, 0.85, 0.2))

	# HP Memory
	var hp_cost = 120 + Global.hp_memory_count * 40
	_add_upgrade_row("HP Memory", "+20 Max HP (Total: +%d)" % (Global.hp_memory_count * 20), "🧪", hp_cost, func():
		if Global.tokens >= hp_cost:
			Global.tokens -= hp_cost
			Global.hp_memory_count += 1
			Global.max_hp += 20
			Global.hp = Global.max_hp
			SoundManager.play_confirm()
			Global.award_tokens(0, "HP Memory Upgrade")
			SaveManager.save_game()
			_populate_shop()
			_set_status("HP Memory installed! Max HP is now %d." % Global.max_hp, Color(0.3, 1.2, 0.6))
		else:
			_notify_insufficient_tokens()
	)

	# Buster Power
	var buster_cost = 150 + Global.buster_power_count * 50
	_add_upgrade_row("Buster Power", "+2 Pulse Shot DMG (LV %d)" % (Global.buster_power_count + 1), "💥", buster_cost, func():
		if Global.tokens >= buster_cost:
			Global.tokens -= buster_cost
			Global.buster_power_count += 1
			Global.buster_power += 2
			SoundManager.play_confirm()
			Global.award_tokens(0, "Buster Power Upgrade")
			SaveManager.save_game()
			_populate_shop()
			_set_status("Buster upgraded! Pulse Shot DMG is now %d." % Global.buster_power, Color(0.3, 1.2, 0.6))
		else:
			_notify_insufficient_tokens()
	)

	# Sub-Tank Full Heal
	_add_upgrade_row("Sub-Tank", "Instantly restores PET HP to 100%", "🔋", 50, func():
		if Global.hp >= Global.max_hp:
			_set_status("PET HP already at maximum capacity!", Color(1.0, 0.85, 0.2))
			SoundManager.play_hit()
			return
		if Global.tokens >= 50:
			Global.tokens -= 50
			Global.hp = Global.max_hp
			SoundManager.play_confirm()
			Global.award_tokens(0, "Sub-Tank Heal")
			SaveManager.save_game()
			_populate_shop()
			_set_status("Sub-Tank consumed. Full HP restored!", Color(0.3, 1.2, 0.6))
		else:
			_notify_insufficient_tokens()
	)

	# 2. Battle Prompts Section Header
	_add_section_header("🃏 BATTLE PROMPTS (CHIPS)", Color(0.25, 0.85, 1.0))

	for item in SHOP_ITEMS:
		var card = PanelContainer.new()
		var card_sb = StyleBoxFlat.new()
		card_sb.bg_color = Color(0.06, 0.09, 0.15, 0.95)
		card_sb.border_width_left = 3
		var tag = Global.get_chip_tag(item.name)
		match tag:
			"strike": card_sb.border_color = Color(1.0, 0.3, 0.3)
			"guard": card_sb.border_color = Color(0.2, 0.6, 1.0)
			"patch": card_sb.border_color = Color(0.2, 1.0, 0.5)
			"disrupt": card_sb.border_color = Color(0.8, 0.3, 1.0)
			_: card_sb.border_color = Color(1.0, 0.8, 0.2)
		card_sb.set_corner_radius_all(6)
		card.add_theme_stylebox_override("panel", card_sb)

		var margin = MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_right", 8)
		margin.add_theme_constant_override("margin_bottom", 6)

		var row = HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 44)
		row.add_theme_constant_override("separation", 8)

		var icon_tex = _get_chip_icon(item.name)
		if icon_tex:
			var icon_frame = PanelContainer.new()
			var if_sb = StyleBoxFlat.new()
			if_sb.bg_color = Color(0.02, 0.04, 0.08)
			if_sb.border_width_left = 1
			if_sb.border_width_top = 1
			if_sb.border_width_right = 1
			if_sb.border_width_bottom = 1
			if_sb.border_color = card_sb.border_color
			if_sb.set_corner_radius_all(4)
			icon_frame.add_theme_stylebox_override("panel", if_sb)

			var icon_rect = TextureRect.new()
			icon_rect.custom_minimum_size = Vector2(36, 36)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.texture = icon_tex
			icon_frame.add_child(icon_rect)
			row.add_child(icon_frame)

		var info_vbox = VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.add_theme_constant_override("separation", 1)

		var title_lbl = Label.new()
		title_lbl.text = item.name
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
		info_vbox.add_child(title_lbl)

		var tag_lbl = Label.new()
		var dmg_str = "DMG: %d" % item.dmg if item.dmg > 0 else "SUPPORT"
		tag_lbl.text = "[%s]  %s" % [tag.to_upper(), dmg_str]
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.add_theme_color_override("font_color", card_sb.border_color)
		info_vbox.add_child(tag_lbl)

		row.add_child(info_vbox)

		var can_afford = (Global.tokens >= item.cost)
		var buy_btn = Button.new()
		buy_btn.custom_minimum_size = Vector2(105, 38)
		buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy_btn.text = "%dz [BUY]" % item.cost
		buy_btn.add_theme_font_size_override("font_size", 12)
		_style_buy_button(buy_btn, can_afford)
		buy_btn.pressed.connect(func(): _buy_item(item, buy_btn))

		row.add_child(buy_btn)
		margin.add_child(row)
		card.add_child(margin)
		items_container.add_child(card)

func _add_section_header(title: String, col: Color) -> void:
	var hdr = Label.new()
	hdr.text = title
	hdr.add_theme_color_override("font_color", col)
	hdr.add_theme_font_size_override("font_size", 13)
	items_container.add_child(hdr)

func _add_upgrade_row(title: String, desc: String, icon: String, cost: int, on_buy: Callable) -> void:
	var card = PanelContainer.new()
	var card_sb = StyleBoxFlat.new()
	card_sb.bg_color = Color(0.06, 0.08, 0.14, 0.95)
	card_sb.border_width_left = 3
	card_sb.border_color = Color(1.0, 0.8, 0.2)
	card_sb.set_corner_radius_all(6)
	card.add_theme_stylebox_override("panel", card_sb)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 6)

	var row = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 44)
	row.add_theme_constant_override("separation", 8)

	var icon_lbl = Label.new()
	icon_lbl.text = icon
	icon_lbl.custom_minimum_size = Vector2(32, 32)
	icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_lbl.add_theme_font_size_override("font_size", 18)
	row.add_child(icon_lbl)

	var info_vbox = VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.add_theme_constant_override("separation", 1)

	var title_lbl = Label.new()
	title_lbl.text = title
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	info_vbox.add_child(title_lbl)

	var desc_lbl = Label.new()
	desc_lbl.text = desc
	desc_lbl.add_theme_font_size_override("font_size", 10)
	desc_lbl.add_theme_color_override("font_color", Color(0.7, 0.8, 0.9))
	info_vbox.add_child(desc_lbl)

	row.add_child(info_vbox)

	var can_afford = (Global.tokens >= cost)
	var btn = Button.new()
	btn.custom_minimum_size = Vector2(105, 38)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.text = "%dz [BUY]" % cost
	btn.add_theme_font_size_override("font_size", 12)
	_style_buy_button(btn, can_afford)
	btn.pressed.connect(on_buy)

	row.add_child(btn)
	margin.add_child(row)
	card.add_child(margin)
	items_container.add_child(card)

func _style_buy_button(btn: Button, can_afford: bool) -> void:
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(4)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1

	if can_afford:
		sb.bg_color = Color(0.1, 0.22, 0.35, 0.95)
		sb.border_color = Color(0.3, 0.9, 1.0)
		btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.4))
	else:
		sb.bg_color = Color(0.08, 0.08, 0.1, 0.6)
		sb.border_color = Color(0.35, 0.35, 0.4)
		btn.add_theme_color_override("font_color", Color(0.55, 0.55, 0.6))
	btn.add_theme_stylebox_override("normal", sb)

func _buy_item(item: Dictionary, _btn: Button) -> void:
	if Global.tokens >= item.cost:
		Global.tokens -= item.cost
		Global.folder.append(item.duplicate())
		Global.chip_pack.append(item.duplicate())
		Global.active_loadout.append(item.duplicate())
		SoundManager.play_confirm()
		Global.award_tokens(0, "Bought " + item.name)
		SaveManager.save_game()
		_set_status("Acquired %s! Added to Loadout & Folder." % item.name, Color(0.3, 1.2, 0.6))
		_populate_shop()
	else:
		_notify_insufficient_tokens()

func _notify_insufficient_tokens() -> void:
	SoundManager.play_hit()
	_set_status("Insufficient Tokens! Delete viruses or complete tasks.", Color(1.5, 0.3, 0.3))

func _set_status(msg: String, col: Color) -> void:
	if status_label:
		status_label.text = msg
		status_label.modulate = col

