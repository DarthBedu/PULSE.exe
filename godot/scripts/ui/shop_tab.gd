extends Control

@onready var buy_tab_btn: Button = $VBox/TopRow/BuyTabBtn
@onready var inv_tab_btn: Button = $VBox/TopRow/InvTabBtn
@onready var token_label: Label = $VBox/TopRow/TokenLabel

@onready var filter_all: Button = $VBox/FilterRow/AllBtn
@onready var filter_strike: Button = $VBox/FilterRow/StrikeBtn
@onready var filter_guard: Button = $VBox/FilterRow/GuardBtn
@onready var filter_patch: Button = $VBox/FilterRow/PatchBtn
@onready var filter_upgrades: Button = $VBox/FilterRow/UpgradesBtn

@onready var items_grid: GridContainer = $VBox/Scroll/ItemsGrid

# Detail Modal
@onready var modal: Panel = $DetailModal
@onready var modal_name: Label = $DetailModal/Box/Name
@onready var modal_tag: Label = $DetailModal/Box/Tag
@onready var modal_desc: Label = $DetailModal/Box/Desc
@onready var modal_owned: Label = $DetailModal/Box/Owned
@onready var modal_buy1: Button = $DetailModal/Box/BtnRow/Buy1Btn
@onready var modal_buy5: Button = $DetailModal/Box/BtnRow/Buy5Btn
@onready var modal_close: Button = $DetailModal/Box/CloseBtn

var current_view_mode: String = "buy" # "buy" or "inventory"
var current_filter: String = "ALL"
var selected_item_id: String = ""

# Subroutines catalog
const UPGRADE_ITEMS = [
	{"id": "hp_memory", "name": "HP Memory +20", "price": 100, "desc": "Permanently increases maximum HP by 20."},
	{"id": "buster_up", "name": "Buster Power +2", "price": 120, "desc": "Increases Pulse Shot damage by +2."},
	{"id": "charge_up", "name": "Compute Booster", "price": 150, "desc": "Fills Compute Dial 15% faster in battle."}
]

func _ready() -> void:
	buy_tab_btn.pressed.connect(func(): _switch_view("buy"))
	inv_tab_btn.pressed.connect(func(): _switch_view("inventory"))
	
	filter_all.pressed.connect(func(): _set_filter("ALL"))
	filter_strike.pressed.connect(func(): _set_filter("Strike"))
	filter_guard.pressed.connect(func(): _set_filter("Guard"))
	filter_patch.pressed.connect(func(): _set_filter("Patch"))
	filter_upgrades.pressed.connect(func(): _set_filter("UPGRADES"))
	
	modal_buy1.pressed.connect(func(): _buy_item(1))
	modal_buy5.pressed.connect(func(): _buy_item(5))
	modal_close.pressed.connect(func(): modal.visible = false)
	
	Global.stats_changed.connect(func(_hp, _max_hp, tokens, _exp):
		token_label.text = "🪙 %dz" % tokens
	)
	
	token_label.text = "🪙 %dz" % Global.tokens
	refresh_shop()

func _switch_view(mode: String) -> void:
	current_view_mode = mode
	if mode == "buy":
		buy_tab_btn.modulate = Color(0.2, 0.9, 1.0)
		inv_tab_btn.modulate = Color(0.7, 0.7, 0.7)
	else:
		buy_tab_btn.modulate = Color(0.7, 0.7, 0.7)
		inv_tab_btn.modulate = Color(0.2, 0.9, 1.0)
	refresh_shop()

func _set_filter(flt: String) -> void:
	current_filter = flt
	refresh_shop()

func refresh_shop() -> void:
	for child in items_grid.get_children():
		child.queue_free()
	
	if current_view_mode == "buy":
		if current_filter == "UPGRADES":
			_render_upgrades_catalog()
		else:
			_render_prompts_catalog()
	else:
		_render_inventory()

func _render_prompts_catalog() -> void:
	for pid in PromptData.PROMPTS.keys():
		var pinfo = PromptData.get_prompt(pid)
		var p_tag = pinfo.get("tag", "Strike")
		if current_filter != "ALL" and p_tag != current_filter:
			continue
		
		var card = _create_item_card(pid, pinfo.get("name", pid), pinfo.get("tag", "Strike"), pinfo.get("price", 15), false)
		items_grid.add_child(card)

func _render_upgrades_catalog() -> void:
	for up in UPGRADE_ITEMS:
		var card = _create_item_card(up["id"], up["name"], "Boost", up["price"], true)
		items_grid.add_child(card)

func _render_inventory() -> void:
	for pid in Global.collection.keys():
		var count = Global.collection.get(pid, 0)
		if count <= 0:
			continue
		var pinfo = PromptData.get_prompt(pid)
		var p_tag = pinfo.get("tag", "Strike")
		if current_filter != "ALL" and current_filter != "UPGRADES" and p_tag != current_filter:
			continue
		
		var card = _create_inventory_card(pid, pinfo.get("name", pid), p_tag, count)
		items_grid.add_child(card)

func _create_item_card(id: String, item_name: String, tag: String, price: int, is_upgrade: bool) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(90, 80)
	var p_color = PromptData.TAG_COLORS.get(tag, Color.WHITE)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.1, 0.18, 0.95)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 2
	style.border_color = p_color
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 1)
	
	var chip_tex = BnAtlas.get_chip_texture(id)
	if chip_tex:
		var tr = TextureRect.new()
		tr.texture = chip_tex
		tr.custom_minimum_size = Vector2(28, 24)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vbox.add_child(tr)
	
	var name_lbl = Label.new()
	name_lbl.text = item_name
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)
	
	var tag_lbl = Label.new()
	tag_lbl.text = tag
	tag_lbl.modulate = p_color
	tag_lbl.add_theme_font_size_override("font_size", 9)
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(tag_lbl)
	
	var price_lbl = Label.new()
	price_lbl.text = "🪙 %dz" % price
	price_lbl.modulate = Color(1.0, 0.85, 0.25)
	price_lbl.add_theme_font_size_override("font_size", 9)
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(price_lbl)
	
	panel.add_child(vbox)
	
	panel.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_show_detail_modal(id, is_upgrade)
	)
	return panel

func _create_inventory_card(id: String, item_name: String, tag: String, count: int) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(90, 80)
	var p_color = PromptData.TAG_COLORS.get(tag, Color.WHITE)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.1, 0.18, 0.95)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 2
	style.border_color = p_color
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 1)
	
	var chip_tex = BnAtlas.get_chip_texture(id)
	if chip_tex:
		var tr = TextureRect.new()
		tr.texture = chip_tex
		tr.custom_minimum_size = Vector2(28, 24)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vbox.add_child(tr)
	
	var name_lbl = Label.new()
	name_lbl.text = item_name
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)
	
	var tag_lbl = Label.new()
	tag_lbl.text = tag
	tag_lbl.modulate = p_color
	tag_lbl.add_theme_font_size_override("font_size", 9)
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(tag_lbl)
	
	var qty_lbl = Label.new()
	qty_lbl.text = "x%d" % count
	qty_lbl.modulate = Color(0.3, 0.9, 0.5)
	qty_lbl.add_theme_font_size_override("font_size", 10)
	qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(qty_lbl)
	
	panel.add_child(vbox)
	return panel

func _show_detail_modal(id: String, is_upgrade: bool) -> void:
	selected_item_id = id
	if is_upgrade:
		for up in UPGRADE_ITEMS:
			if up["id"] == id:
				modal_name.text = up["name"]
				modal_tag.text = "Permanent Subroutine"
				modal_desc.text = up["desc"]
				modal_owned.text = "Price: %dz" % up["price"]
				modal_buy1.text = "BUY (🪙 %dz)" % up["price"]
				modal_buy5.visible = false
				break
	else:
		var pinfo = PromptData.get_prompt(id)
		modal_name.text = pinfo.get("name", id)
		var tag = pinfo.get("tag", "Strike")
		modal_tag.text = "Tag: %s | Type: %s" % [tag, pinfo.get("type", "buster")]
		var dmg = pinfo.get("damage", 0)
		modal_desc.text = "%d DMG. %s" % [dmg, pinfo.get("desc", "Standard battle subroutine.")]
		var owned = Global.collection.get(id, 0)
		modal_owned.text = "Owned: %d in inventory" % owned
		var p = pinfo.get("price", 15)
		modal_buy1.text = "BUY 1 (🪙 %dz)" % p
		modal_buy5.text = "BUY 5 (🪙 %dz)" % (p * 5)
		modal_buy5.visible = true
	
	modal.visible = true
	SoundManager.play_select()

func _buy_item(qty: int) -> void:
	var price = 0
	var is_upgrade = false
	for up in UPGRADE_ITEMS:
		if up["id"] == selected_item_id:
			price = up["price"]
			is_upgrade = true
			break
	
	if not is_upgrade:
		var pinfo = PromptData.get_prompt(selected_item_id)
		price = pinfo.get("price", 15) * qty
	
	if Global.tokens >= price:
		Global.tokens -= price
		if is_upgrade:
			if selected_item_id == "hp_memory":
				Global.max_hp += 20
				Global.hp = Global.max_hp
				Global.hp_memory_count += 1
			elif selected_item_id == "buster_up":
				Global.buster_power += 2
				Global.buster_power_count += 1
		else:
			Global.add_prompt_to_collection(selected_item_id, qty)
		
		SoundManager.play_confirm()
		token_label.text = "🪙 %dz" % Global.tokens
		Global.stats_changed.emit(Global.hp, Global.max_hp, Global.tokens, Global.exp_points)
		SaveManager.save_game()
		modal.visible = false
		refresh_shop()
	else:
		SoundManager.play_hurt()
