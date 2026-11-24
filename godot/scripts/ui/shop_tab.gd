extends Control

@onready var buy_tab_btn: Button = $VBox/TopRow/BuyTabBtn
@onready var inv_tab_btn: Button = $VBox/TopRow/InvTabBtn
@onready var token_label: Label = $VBox/TopRow/TokenLabel

@onready var filter_all: Button = $VBox/FilterScroll/FilterRow/AllBtn
@onready var filter_strike: Button = $VBox/FilterScroll/FilterRow/StrikeBtn
@onready var filter_guard: Button = $VBox/FilterScroll/FilterRow/GuardBtn
@onready var filter_patch: Button = $VBox/FilterScroll/FilterRow/PatchBtn
@onready var filter_boost: Button = $VBox/FilterScroll/FilterRow/BoostBtn
@onready var filter_disrupt: Button = $VBox/FilterScroll/FilterRow/DisruptBtn
@onready var filter_upgrades: Button = $VBox/FilterScroll/FilterRow/UpgradesBtn

@onready var items_grid: GridContainer = $VBox/Scroll/ItemsGrid

# Detail Modal
@onready var modal: Control = $DetailModal
@onready var modal_name: Label = $DetailModal/CenterContainer/PanelContainer/Margin/Box/Name
@onready var modal_tag: Label = $DetailModal/CenterContainer/PanelContainer/Margin/Box/Tag
@onready var modal_desc: Label = $DetailModal/CenterContainer/PanelContainer/Margin/Box/Desc
@onready var modal_owned: Label = $DetailModal/CenterContainer/PanelContainer/Margin/Box/Owned
@onready var modal_buy1: Button = $DetailModal/CenterContainer/PanelContainer/Margin/Box/BtnRow/Buy1Btn
@onready var modal_buy5: Button = $DetailModal/CenterContainer/PanelContainer/Margin/Box/BtnRow/Buy5Btn
@onready var modal_close: Button = $DetailModal/CenterContainer/PanelContainer/Margin/Box/CloseBtn

var current_view_mode: String = "buy" # "buy" or "inventory"
var current_filter: String = "ALL"
var selected_item_id: String = ""

# Subroutines catalog
const UPGRADE_ITEMS = [
	{"id": "hp_memory", "name": "HP Memory +20", "price": 100, "desc": "Permanently increases maximum HP by 20."},
	{"id": "buster_up", "name": "Buster Power +2", "price": 120, "desc": "Increases Pulse Shot damage by +2."},
	{"id": "charge_up", "name": "Compute Booster", "price": 150, "desc": "Fills Compute Dial 15% faster in battle."}
]

func _get_accent_color() -> Color:
	if Global.theme_id == "cyan":
		return Color(0.2, 0.9, 1.0)
	return Global.get_current_theme().get("primary", Color(0.2, 0.9, 1.0))

func _ready() -> void:
	# Item list on top; filters and Buy/Inventory sit at the bottom, right above the dock (thumb zone).
	var vb: Node = get_node_or_null("VBox")
	if vb:
		for nm in ["FilterScroll", "TopRow"]:
			var n: Node = vb.get_node_or_null(nm)
			if n:
				vb.move_child(n, vb.get_child_count() - 1)
	SheetKit.dock_bottom($DetailModal)   # item details open as a bottom sheet
	buy_tab_btn.pressed.connect(func(): _switch_view("buy"))
	inv_tab_btn.pressed.connect(func(): _switch_view("inventory"))
	
	filter_all.pressed.connect(func(): _set_filter("ALL"))
	filter_strike.pressed.connect(func(): _set_filter("Strike"))
	filter_guard.pressed.connect(func(): _set_filter("Guard"))
	filter_patch.pressed.connect(func(): _set_filter("Patch"))
	filter_boost.pressed.connect(func(): _set_filter("Boost"))
	filter_disrupt.pressed.connect(func(): _set_filter("Disrupt"))
	filter_upgrades.pressed.connect(func(): _set_filter("UPGRADES"))
	
	modal_buy1.pressed.connect(func(): _buy_item(1))
	modal_buy5.pressed.connect(func(): _buy_item(5))
	modal_close.pressed.connect(func(): modal.visible = false)
	
	Global.stats_changed.connect(func(_hp, _max_hp, tokens, _exp):
		token_label.text = "🪙 %d Tk" % tokens
	)
	Global.theme_changed.connect(func(_tid):
		_switch_view(current_view_mode)
	)
	
	token_label.text = "🪙 %d Tk" % Global.tokens
	_switch_view("buy")

func _switch_view(mode: String) -> void:
	current_view_mode = mode
	var accent := _get_accent_color()
	if mode == "buy":
		buy_tab_btn.modulate = accent
		inv_tab_btn.modulate = Color(0.7, 0.7, 0.7)
	else:
		buy_tab_btn.modulate = Color(0.7, 0.7, 0.7)
		inv_tab_btn.modulate = accent
	_update_filter_styles()
	refresh_shop()

func _set_filter(flt: String) -> void:
	current_filter = flt
	_update_filter_styles()
	refresh_shop()

func _update_filter_styles() -> void:
	var accent := _get_accent_color()
	var btns: Dictionary = {
		"ALL": filter_all,
		"Strike": filter_strike,
		"Guard": filter_guard,
		"Patch": filter_patch,
		"Boost": filter_boost,
		"Disrupt": filter_disrupt,
		"UPGRADES": filter_upgrades
	}
	for k in btns.keys():
		var b: Button = btns[k]
		if b:
			b.modulate = accent if k == current_filter else Color(0.7, 0.7, 0.7)

func refresh_shop() -> void:
	token_label.text = "🪙 %d Tk" % Global.tokens
	for child in items_grid.get_children():
		child.queue_free()
	
	if current_view_mode == "buy":
		if current_filter == "UPGRADES":
			_render_upgrades_catalog()
		else:
			_render_prompts_catalog()
	else:
		_render_inventory()

	if items_grid.get_child_count() == 0:
		var empty_lbl = Label.new()
		empty_lbl.text = "No items in this category yet."
		empty_lbl.modulate = Color(0.65, 0.75, 0.85)
		empty_lbl.add_theme_font_size_override("font_size", 11)
		items_grid.add_child(empty_lbl)

func _render_prompts_catalog() -> void:
	for pid in PromptData.ORDER:
		var pinfo = PromptData.get_prompt(pid)
		var p_tag = pinfo.get("tag", "Strike")
		if current_filter != "ALL" and p_tag != current_filter:
			continue
		
		var card = _create_item_card(pid, pinfo.get("name", pid), p_tag, int(pinfo.get("price", 15)), false)
		items_grid.add_child(card)

func _render_upgrades_catalog() -> void:
	for up in UPGRADE_ITEMS:
		var card = _create_item_card(up["id"], up["name"], "Boost", int(up["price"]), true)
		items_grid.add_child(card)

func _get_upgrade_count(up_id: String) -> int:
	match up_id:
		"hp_memory": return Global.hp_memory_count
		"buster_up": return Global.buster_power_count
		"charge_up": return Global.compute_boost_count
	return 0

func _render_inventory() -> void:
	Global.normalize_collection()
	if current_filter != "UPGRADES":
		var ordered_ids: Array[String] = []
		for pid in PromptData.ORDER:
			ordered_ids.append(pid)
		for k in Global.collection.keys():
			var sk := str(k)
			if not ordered_ids.has(sk):
				ordered_ids.append(sk)
		for pid in ordered_ids:
			var count := int(Global.collection.get(pid, 0))
			if count <= 0:
				continue
			var pinfo = PromptData.get_prompt(pid)
			var p_tag = pinfo.get("tag", "Strike")
			if current_filter != "ALL" and p_tag != current_filter:
				continue
			var card = _create_inventory_card(pid, pinfo.get("name", pid), p_tag, count, false)
			items_grid.add_child(card)

	if current_filter == "ALL" or current_filter == "UPGRADES":
		for up in UPGRADE_ITEMS:
			var installed := _get_upgrade_count(up["id"])
			if installed > 0:
				var u_card = _create_inventory_card(up["id"], up["name"], "Boost", installed, true)
				items_grid.add_child(u_card)

func _create_item_card(id: String, item_name: String, tag: String, price: int, is_upgrade: bool) -> PanelContainer:
	return _create_grid_card(id, item_name, tag, "🪙 %d Tk" % price, Color(1.0, 0.85, 0.25), is_upgrade)

func _create_inventory_card(id: String, item_name: String, tag: String, count: int, is_upgrade: bool = false) -> PanelContainer:
	return _create_grid_card(id, item_name, tag, "x%d" % count, Color(0.3, 0.9, 0.5), is_upgrade)

func _create_grid_card(id: String, item_name: String, tag: String, bottom_text: String, bottom_color: Color, is_upgrade: bool) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 96)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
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
	vbox.add_theme_constant_override("separation", 2)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var chip_tex = BnAtlas.get_chip_texture(id)
	if chip_tex:
		var tr = TextureRect.new()
		tr.texture = chip_tex
		tr.custom_minimum_size = Vector2(28, 24)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(tr)
	
	var name_lbl = Label.new()
	name_lbl.text = item_name
	name_lbl.clip_text = true
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)
	
	var tag_lbl = Label.new()
	tag_lbl.text = tag
	tag_lbl.modulate = p_color
	tag_lbl.add_theme_font_size_override("font_size", 11)
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(tag_lbl)
	
	var sub_lbl = Label.new()
	sub_lbl.text = bottom_text
	sub_lbl.modulate = bottom_color
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub_lbl)
	
	panel.add_child(vbox)
	
	var tap_state := {"active": false, "pos": Vector2.ZERO}
	panel.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if (event is InputEventScreenTouch) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
			if event.pressed:
				tap_state["active"] = true
				tap_state["pos"] = event.position
			elif tap_state["active"]:
				tap_state["active"] = false
				if (event.position - tap_state["pos"]).length() < 16.0:
					_show_detail_modal(id, is_upgrade)
	)
	return panel

func _show_detail_modal(id: String, is_upgrade: bool) -> void:
	var canon_id := id if is_upgrade else PromptData.normalize_name(id)
	selected_item_id = canon_id
	var unit_price: int = 15
	if is_upgrade:
		for up in UPGRADE_ITEMS:
			if up["id"] == canon_id:
				unit_price = int(up["price"])
				modal_name.text = up["name"]
				modal_tag.text = "Permanent Subroutine"
				modal_tag.modulate = PromptData.TAG_COLORS.get("Boost", Color.WHITE)
				modal_desc.text = up["desc"]
				modal_owned.text = "Installed: %d | Price: %d Tk" % [_get_upgrade_count(canon_id), unit_price]
				modal_buy1.text = "BUY (🪙 %d Tk)" % unit_price
				modal_buy1.disabled = (Global.tokens < unit_price)
				modal_buy5.visible = false
				modal_buy5.disabled = true
				break
	else:
		var pinfo = PromptData.get_prompt(canon_id)
		modal_name.text = str(pinfo.get("name", canon_id))
		var tag = str(pinfo.get("tag", "Strike"))
		var kind = str(pinfo.get("kind", "Attack"))
		var effect = str(pinfo.get("effect", ""))
		var what = str(pinfo.get("what", "Standard battle prompt."))
		modal_tag.text = "Tag: %s | %s" % [tag, kind]
		modal_tag.modulate = PromptData.TAG_COLORS.get(tag, Color.WHITE)
		modal_desc.text = ("%s — %s" % [effect, what]) if effect != "" else what
		var owned = int(Global.collection.get(canon_id, 0))
		modal_owned.text = "Owned: %d in inventory" % owned
		unit_price = int(pinfo.get("price", 15))
		modal_buy1.text = "BUY 1 (🪙 %d Tk)" % unit_price
		modal_buy5.text = "BUY 5 (🪙 %d Tk)" % (unit_price * 5)
		modal_buy1.disabled = (Global.tokens < unit_price)
		modal_buy5.disabled = (Global.tokens < unit_price * 5)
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
			elif selected_item_id == "charge_up":
				Global.compute_boost_count += 1
		else:
			Global.add_prompt_to_collection(selected_item_id, qty)
		
		SoundManager.play_confirm()
		token_label.text = "🪙 %d Tk" % Global.tokens
		Global.stats_changed.emit(Global.hp, Global.max_hp, Global.tokens, Global.exp_points)
		SaveManager.save_game()
		modal.visible = false
		refresh_shop()
	else:
		SoundManager.play_hurt()
