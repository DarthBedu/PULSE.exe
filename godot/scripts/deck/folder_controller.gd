extends Control
class_name FolderController

signal folder_closed

@onready var modal_panel: PanelContainer = get_node_or_null("PanelContainer")
@onready var folder_count_label: Label = $PanelContainer/Margin/VBox/HeaderHBox/CountLabel
@onready var folder_grid: GridContainer = $PanelContainer/Margin/VBox/FolderScroll/FolderGrid
@onready var pack_grid: GridContainer = $PanelContainer/Margin/VBox/PackScroll/PackGrid
@onready var close_btn: Button = $PanelContainer/Margin/VBox/HeaderHBox/CloseBtn
@onready var optimize_btn: Button = $PanelContainer/Margin/VBox/FooterHBox/OptimizeBtn
@onready var pa_memo_btn: Button = get_node_or_null("PanelContainer/Margin/VBox/FooterHBox/PaMemoBtn")
@onready var pa_memo_modal: PanelContainer = get_node_or_null("PaMemoModal")
@onready var close_pa_btn: Button = get_node_or_null("PaMemoModal/Margin/VBox/HBox/ClosePaBtn")
@onready var memo_list: VBoxContainer = get_node_or_null("PaMemoModal/Margin/VBox/Scroll/MemoList")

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

func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close_folder)
	if optimize_btn:
		optimize_btn.pressed.connect(_optimize_deck)
	if pa_memo_btn:
		pa_memo_btn.pressed.connect(_open_pa_memo)
	if close_pa_btn:
		close_pa_btn.pressed.connect(func():
			if pa_memo_modal:
				pa_memo_modal.visible = false
				SoundManager.play_confirm()
		)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String) -> void:
	if not modal_panel:
		return
	var th = Global.get_current_theme()
	var pri = th.get("primary", Color(0.2, 0.8, 0.9))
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

func _open_pa_memo() -> void:
	if not pa_memo_modal or not memo_list:
		return
	SoundManager.play_confirm()
	pa_memo_modal.visible = true

	for child in memo_list.get_children():
		child.queue_free()

	for adv in ProgramAdvanceEngine.get_all_recipes():
		var card = PanelContainer.new()
		var csb = StyleBoxFlat.new()
		csb.bg_color = Color(0.06, 0.08, 0.14, 0.95)
		csb.border_width_left = 3
		csb.border_color = adv.get("color", Color(1.0, 0.85, 0.2))
		csb.set_corner_radius_all(6)
		card.add_theme_stylebox_override("panel", csb)

		var margin = MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_bottom", 8)

		var card_box = VBoxContainer.new()
		card_box.add_theme_constant_override("separation", 3)

		var title_lbl = Label.new()
		title_lbl.text = "⚡ %s  [%d DMG]" % [adv["title"], adv["dmg"]]
		title_lbl.modulate = adv.get("color", Color(1.0, 0.85, 0.2))
		title_lbl.add_theme_font_size_override("font_size", 13)
		card_box.add_child(title_lbl)

		var rec = adv["recipe"]
		var recipe_lbl = Label.new()
		recipe_lbl.text = "Formula: [%s] + [%s] + [%s]" % [rec[0], rec[1], rec[2]]
		recipe_lbl.modulate = Color(0.3, 0.95, 1.0)
		recipe_lbl.add_theme_font_size_override("font_size", 11)
		card_box.add_child(recipe_lbl)

		var desc_lbl = Label.new()
		desc_lbl.text = adv["description"]
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.modulate = Color(0.85, 0.88, 0.92)
		desc_lbl.add_theme_font_size_override("font_size", 10)
		card_box.add_child(desc_lbl)

		margin.add_child(card_box)
		card.add_child(margin)
		memo_list.add_child(card)

func open_folder() -> void:
	visible = true
	SoundManager.play_confirm()
	_apply_theme(Global.theme_id)
	_refresh_display()
	_refresh_display()

func close_folder() -> void:
	SoundManager.play_confirm()
	visible = false
	SaveManager.save_game()
	folder_closed.emit()

func _optimize_deck() -> void:
	SoundManager.play_confirm()
	Global.folder.clear()
	# Fill with balanced 30-card deck
	var recipes = [
		{"id": "Cannon", "name": "Cannon", "dmg": 40, "type": "buster"},
		{"id": "Spread", "name": "Spread Gun", "dmg": 30, "type": "spread"},
		{"id": "Sword", "name": "Holo-Blade", "dmg": 80, "type": "sword"},
		{"id": "Grab", "name": "Area Grab", "dmg": 0, "type": "grab"},
		{"id": "Heal", "name": "Sys-Heal 50", "dmg": 50, "type": "heal"},
		{"id": "Barrier", "name": "Aura Barrier", "dmg": 0, "type": "defense"}
	]
	for i in range(5):
		for item in recipes:
			Global.folder.append(item.duplicate())
	SaveManager.save_game()
	_refresh_display()

func _refresh_display() -> void:
	if folder_count_label:
		folder_count_label.text = "FOLDER: %d/30 CHIPS" % Global.folder.size()
		if Global.folder.size() == 30:
			folder_count_label.modulate = Color(0.3, 1.2, 0.6)
		else:
			folder_count_label.modulate = Color(1.0, 0.85, 0.2)

	# Render Folder Grid
	if folder_grid:
		for child in folder_grid.get_children():
			child.queue_free()

		for i in range(Global.folder.size()):
			var chip = Global.folder[i]
			var btn = _create_chip_button(chip, true, i)
			folder_grid.add_child(btn)

	# Render Pack Grid
	if pack_grid:
		for child in pack_grid.get_children():
			child.queue_free()

		for i in range(Global.chip_pack.size()):
			var chip = Global.chip_pack[i]
			var btn = _create_chip_button(chip, false, i)
			pack_grid.add_child(btn)

func _create_chip_button(chip: Dictionary, is_in_folder: bool, index: int) -> Button:
	var btn = Button.new()
	btn.custom_minimum_size = Vector2(130, 46)
	btn.add_theme_font_size_override("font_size", 11)
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT

	var sb = StyleBoxFlat.new()
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_right = 4
	sb.corner_radius_bottom_left = 4
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.95)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.25, 0.85, 1.0) if is_in_folder else Color(0.35, 0.4, 0.5)
	btn.add_theme_stylebox_override("normal", sb)

	var icon_tex = _get_chip_icon(chip.name)
	if icon_tex:
		btn.icon = icon_tex

	var label_text = " %s" % chip.name
	if chip.dmg > 0:
		label_text += " (%d)" % chip.dmg

	btn.text = label_text

	if is_in_folder:
		btn.modulate = Color(0.3, 0.95, 1.1)
		btn.pressed.connect(func():
			_remove_from_folder(index)
		)
	else:
		btn.modulate = Color(0.85, 0.85, 0.85)
		btn.pressed.connect(func():
			_add_to_folder(index)
		)

	return btn

func _remove_from_folder(index: int) -> void:
	if index >= 0 and index < Global.folder.size():
		var chip = Global.folder[index]
		Global.folder.remove_at(index)
		Global.chip_pack.append(chip)
		SoundManager.play_confirm()
		_refresh_display()

func _add_to_folder(index: int) -> void:
	if Global.folder.size() >= 30:
		SoundManager.play_hit()
		return
	if index >= 0 and index < Global.chip_pack.size():
		var chip = Global.chip_pack[index]
		Global.chip_pack.remove_at(index)
		Global.folder.append(chip)
		SoundManager.play_confirm()
		_refresh_display()
