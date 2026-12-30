extends Control

const SHOP_ITEM_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/agent_shop_item_card.tscn")
const ShopItemCardScript = preload("res://scripts/ui/components/agent_shop_item_card.gd")

@onready var buy_tab_btn: Button = %BuyTabBtn
@onready var inv_tab_btn: Button = %InvTabBtn
@onready var token_label: Label = %TokenLabel

@onready var filter_all: Button = %AllBtn
@onready var filter_strike: Button = %StrikeBtn
@onready var filter_guard: Button = %GuardBtn
@onready var filter_patch: Button = %PatchBtn
@onready var filter_boost: Button = %BoostBtn
@onready var filter_disrupt: Button = %DisruptBtn
@onready var filter_upgrades: Button = %UpgradesBtn

@onready var items_grid: GridContainer = %ItemsGrid
@onready var _offline_lbl: Label = %OfflineLabel
@onready var _empty_lbl: Label = %EmptyLabel

# Detail Modal
@onready var modal: Control = %DetailModal
@onready var modal_name: Label = %Name
@onready var modal_tag: Label = %Tag
@onready var modal_desc: Label = %Desc
@onready var modal_owned: Label = %Owned
@onready var modal_buy1: Button = %Buy1Btn
@onready var modal_buy5: Button = %Buy5Btn
@onready var modal_close: Button = %CloseBtn

@onready var _shopkeeper_stage: PanelContainer = %ShopkeeperStage
@onready var _shopkeeper_name_pill: PanelContainer = %NamePill
@onready var _shopkeeper_name_lbl: Label = %ShopkeeperNameLbl
@onready var _shopkeeper_dlg_card: PanelContainer = %DlgCard
@onready var _shopkeeper_bg_tex: TextureRect = %BgTex
@onready var _shopkeeper_emotion_lbl: Label = %EmotionLbl
@onready var _shopkeeper_text_lbl: RichTextLabel = %DialogueText
@onready var _shopkeeper_next_btn: Button = %NextBtn
@onready var _shopkeeper_chat_btn: Button = %ChatBtn

var current_view_mode: String = "buy" # "buy" or "inventory"
var current_filter: String = "ALL"
var selected_item_id: String = ""
var _shop_persona: String = "kairo" # "kairo" or "hex"

# Shopkeeper Stage (compact banner + emotional dialogue + first-time tutorial)
const SHOPKEEPER_ART_PATH := "res://assets/sprites/shop/shopkeeper_counter.png"

var _tutorial_active: bool = false
var _tutorial_idx: int = 0
var _banter_idx: int = 0
var _upgrade_recycler: ShopUpgradeRecyclerHelper = null

func _ensure_upgrade_recycler() -> ShopUpgradeRecyclerHelper:
	if _upgrade_recycler == null:
		_upgrade_recycler = ShopUpgradeRecyclerHelper.new(self)
	return _upgrade_recycler

func _get_accent_color() -> Color:
	if _shop_persona == "hex":
		return Color(0.45, 0.72, 1.0)
	return Color(0.95, 0.74, 0.34)

func configure_shop_persona(persona: String) -> void:
	_shop_persona = persona if persona in ["kairo", "hex"] else "kairo"
	var accent := _get_accent_color()
	if _shopkeeper_name_lbl:
		_shopkeeper_name_lbl.text = "HEX // MOD FORGE" if _shop_persona == "hex" else "KAIRO // PROMPT MART"
		_shopkeeper_name_lbl.add_theme_color_override("font_color", accent)
	if _shopkeeper_bg_tex:
		_shopkeeper_bg_tex.modulate = Color(0.76, 0.84, 1.0, 1.0) if _shop_persona == "hex" else Color(1.0, 0.96, 0.92, 1.0)
	for panel: PanelContainer in [_shopkeeper_stage, _shopkeeper_name_pill, _shopkeeper_dlg_card]:
		if panel:
			var sb: StyleBox = panel.get_theme_stylebox("panel")
			if sb is StyleBoxFlat:
				var dup := (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
				dup.border_color = Color(accent.r, accent.g, accent.b, 0.85)
				panel.add_theme_stylebox_override("panel", dup)
	if not _tutorial_active and Global.is_net_shop_online():
		if _shop_persona == "hex":
			_set_shopkeeper_dialogue("⌘ FORGE", Color(0.45, 0.78, 1.0), "Core boost bench is hot. Permanent HP, Buster, and Compute upgrades—tuned straight into your Agent.")
		else:
			_set_shopkeeper_dialogue("◆ WARM", Color(1.0, 0.85, 0.35), "Fresh Prompts on the counter! Tap any card below to inspect or restock.")
	_update_filter_styles()

func _ready() -> void:
	SheetKit.dock_bottom(modal, false, 56.0, func(): modal.visible = false)   # item details open as a bottom sheet
	if _shopkeeper_bg_tex and _shopkeeper_bg_tex.texture is Texture2D:
		var atlas := AtlasTexture.new()
		atlas.atlas = _shopkeeper_bg_tex.texture
		atlas.region = Rect2(10, 20, 172, 166)
		_shopkeeper_bg_tex.texture = atlas
	if _shopkeeper_chat_btn:
		_shopkeeper_chat_btn.pressed.connect(_on_chat_pressed)
	if _shopkeeper_next_btn:
		_shopkeeper_next_btn.pressed.connect(_advance_shop_tutorial)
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
		token_label.text = "◈ %d Tk" % tokens
	)
	Global.theme_changed.connect(func(_tid):
		_switch_view(current_view_mode)
	)
	
	token_label.text = "◈ %d Tk" % Global.tokens
	_switch_view("buy")

func _switch_view(mode: String) -> void:
	current_view_mode = mode
	var accent := _get_accent_color()
	_ensure_upgrade_recycler().update_tab_styles(mode, accent)
	if mode == "buy":
		if not _tutorial_active and Global.is_net_shop_online():
			_set_shopkeeper_dialogue("◆ WARM", Color(1.0, 0.85, 0.35), "Your Battle Deck recharges FREE every fight! Collect up to 3 copies per Prompt to stack Super Combos.")
	elif mode == "inventory":
		if not _tutorial_active:
			_set_shopkeeper_dialogue("≡ COLLECTION", Color(0.65, 0.85, 1.0), "Your owned Prompts & Core Upgrades. Extra copies are great fuel for Recycling into Rare Prompts & Flux Coils!")
	elif mode == "upgrade":
		if not _tutorial_active:
			_set_shopkeeper_dialogue("⌘ UPGRADE", Color(0.45, 0.88, 1.0), "Grab today's rotating Scrap & Mystery Crate up top, or forge Mk II & Mk III perks below (lower grades stay selectable!).")
	elif mode == "recycle":
		if not _tutorial_active:
			_set_shopkeeper_dialogue("♻ RECYCLE", Color(1.0, 0.78, 0.30), "Got spare duplicates? Trade 5 stocked Prompts + 20 Tk for a Rare Prompt and a Flux Coil!")
	_update_filter_styles()
	refresh_shop()

func _set_filter(flt: String) -> void:
	current_filter = flt
	_update_filter_styles()
	if not _tutorial_active and current_view_mode == "buy" and Global.is_net_shop_online():
		if flt == "UPGRADES":
			_set_shopkeeper_dialogue("▲ PROUD", Color(1.0, 0.55, 0.3), "Permanent hardware mods! These stay wired into your Agent across every sector.")
		elif flt != "ALL":
			_set_shopkeeper_dialogue("⚡ HYPED", Color(0.25, 0.92, 1.0), "Filtering by %s! Smart—matching enemy weaknesses melts their HP." % flt.to_upper())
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
	PulseUiKit.style_filter_pills(btns, current_filter, accent)

func refresh_shop() -> void:
	token_label.text = "◈ %d Tk" % Global.tokens
	if Global.is_net_shop_online() and not StoryManager.has_seen("shop_intro_seen") and not _tutorial_active:
		_start_shop_tutorial()
	elif not Global.is_net_shop_online() and not _tutorial_active:
		_set_shopkeeper_dialogue("≡ CONCERNED", Color(1.0, 0.55, 0.45), "Signal's still jammed... Clear the Gatekeeper virus in the PULSE app to bring my counter back online!")
	for child in items_grid.get_children():
		items_grid.remove_child(child)
		child.queue_free()

	if _ensure_upgrade_recycler().render_mode(current_view_mode):
		return
	if current_view_mode == "buy":
		if not Global.is_net_shop_online():
			if _offline_lbl:
				_offline_lbl.visible = true
			if _empty_lbl:
				_empty_lbl.visible = false
			items_grid.visible = false
			return
		if _offline_lbl:
			_offline_lbl.visible = false
		if current_filter == "UPGRADES":
			_render_upgrades_catalog()
		else:
			_render_prompts_catalog()
	else:
		if _offline_lbl:
			_offline_lbl.visible = false
		_render_inventory()

	var is_empty := items_grid.get_child_count() == 0
	items_grid.visible = not is_empty
	if _empty_lbl:
		_empty_lbl.visible = is_empty

func _render_prompts_catalog() -> void:
	for pid in PromptData.ORDER:
		var pinfo: Dictionary = PromptData.get_effective_prompt(pid)
		var p_tag: String = str(pinfo.get("tag", "Strike"))
		if current_filter != "ALL" and p_tag != current_filter:
			continue
		var owned: int = int(Global.collection.get(pid, 0))
		var eff: String = str(pinfo.get("perk", pinfo.get("effect", "")))
		var g_lbl: String = str(pinfo.get("grade_label", "Mk I"))
		var cost_pct: int = int(round(float(pinfo.get("compute_cost", 70.0))))
		var short_desc: String = "⚡%d%% · %s" % [cost_pct, eff]
		var owned_str: String = ("x%d" % owned) if owned > 0 else ("UNLOCKED" if PromptUpgradeService.is_unlocked(pid) else "")
		var unit_price: int = InventoryManager.get_prompt_price(pid, 1)
		var card = _create_item_card(pid, "%s %s" % [str(pinfo.get("name", pid)), g_lbl], p_tag, unit_price, false, short_desc, owned_str)
		items_grid.add_child(card)

func _get_upgrade_price(up: Dictionary) -> int:
	return InventoryManager.get_upgrade_price(str(up.get("id", "")))

func _render_upgrades_catalog() -> void:
	for up in InventoryManager.UPGRADE_ITEMS:
		var cnt := _get_upgrade_count(up["id"])
		var max_lv := int(up.get("max_level", 10))
		var lv_str := "Lv %d/%d" % [cnt, max_lv]
		var udesc := str(up.get("desc", "Permanent hardware upgrade."))
		if cnt >= max_lv:
			var card = _create_grid_card(up["id"], up["name"], "Boost", "MAXED", Color(0.42, 0.92, 0.62), true, udesc, lv_str)
			items_grid.add_child(card)
		else:
			var card = _create_item_card(up["id"], up["name"], "Boost", _get_upgrade_price(up), true, udesc, lv_str)
			items_grid.add_child(card)

func _get_upgrade_count(up_id: String) -> int:
	return InventoryManager.get_upgrade_count(up_id)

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
			var p_tag = str(pinfo.get("tag", "Strike"))
			if current_filter != "ALL" and p_tag != current_filter:
				continue
			var eff := str(pinfo.get("effect", pinfo.get("what", "")))
			var card = _create_inventory_card(pid, str(pinfo.get("name", pid)), p_tag, count, false, eff)
			items_grid.add_child(card)

	if current_filter == "ALL" or current_filter == "UPGRADES":
		for up in InventoryManager.UPGRADE_ITEMS:
			var installed := _get_upgrade_count(up["id"])
			if installed > 0:
				var u_card = _create_inventory_card(up["id"], up["name"], "Boost", installed, true, str(up.get("desc", "")))
				items_grid.add_child(u_card)

func _create_item_card(id: String, item_name: String, tag: String, price: int, is_upgrade: bool, desc_text: String = "", owned_text: String = "") -> PanelContainer:
	return _create_grid_card(id, item_name, tag, "◈ %d Tk" % price, Color(1.0, 0.84, 0.38), is_upgrade, desc_text, owned_text)

func _create_inventory_card(id: String, item_name: String, tag: String, count: int, is_upgrade: bool = false, desc_text: String = "") -> PanelContainer:
	return _create_grid_card(id, item_name, tag, "OWNED x%d" % count, Color(0.42, 0.92, 0.62), is_upgrade, desc_text, "x%d" % count)

func _create_grid_card(id: String, item_name: String, tag: String, bottom_text: String, bottom_color: Color, is_upgrade: bool, desc_text: String = "", owned_text: String = "") -> PanelContainer:
	var card := SHOP_ITEM_CARD_SCENE.instantiate() as ShopItemCardScript
	card.setup(id, item_name, tag, bottom_text, bottom_color, is_upgrade, desc_text, owned_text)
	card.tapped.connect(_show_detail_modal)
	return card

func _show_detail_modal(id: String, is_upgrade: bool) -> void:
	var canon_id := id if is_upgrade else PromptData.normalize_name(id)
	selected_item_id = canon_id
	var unit_price: int = 15
	if is_upgrade:
		for up in InventoryManager.UPGRADE_ITEMS:
			if up["id"] == canon_id:
				var cnt := _get_upgrade_count(canon_id)
				var max_lv := int(up.get("max_level", 10))
				unit_price = _get_upgrade_price(up)
				modal_name.text = up["name"]
				modal_tag.text = "Permanent Subroutine"
				modal_tag.modulate = PromptData.TAG_COLORS.get("Boost", Color.WHITE)
				modal_desc.text = up["desc"]
				if cnt >= max_lv:
					modal_owned.text = "Installed: %d / %d (MAXED)" % [cnt, max_lv]
					modal_buy1.text = "MAXED"
					modal_buy1.disabled = true
				else:
					modal_owned.text = "Installed: %d / %d | Price: %d Tk" % [cnt, max_lv, unit_price]
					modal_buy1.text = "BUY (◈ %d Tk)" % unit_price
					modal_buy1.disabled = (Global.tokens < unit_price)
				modal_buy5.visible = false
				modal_buy5.disabled = true
				break
	else:
		var pinfo: Dictionary = PromptData.get_effective_prompt(canon_id)
		var g_lbl: String = str(pinfo.get("grade_label", "Mk I"))
		var cost_pct: int = int(round(float(pinfo.get("compute_cost", 70.0))))
		modal_name.text = "%s (%s) %s" % [str(pinfo.get("name", canon_id)), PromptData.get_ai_name(canon_id), g_lbl]
		var tag: String = str(pinfo.get("tag", "Strike"))
		var kind: String = str(pinfo.get("kind", "Attack"))
		var perk: String = str(pinfo.get("perk", pinfo.get("effect", "")))
		var helper: String = PromptData.get_helper_text(canon_id)
		modal_tag.text = "Tag: %s | %s | ⚡%d%% Compute" % [tag, kind, cost_pct]
		modal_tag.modulate = PromptData.TAG_COLORS.get(tag, Color.WHITE)
		modal_desc.text = "%s\n%s: %s" % [helper, g_lbl, perk]
		var owned: int = int(Global.collection.get(canon_id, 0))
		var max_owned: int = int(pinfo.get("max_owned", 99))
		modal_owned.text = "Stock: %d / %d  (%s)" % [owned, max_owned, "Unlocked Forever" if PromptUpgradeService.is_unlocked(canon_id) else "Unlocks on buy"]
		unit_price = InventoryManager.get_prompt_price(canon_id, 1)
		var bulk_price: int = InventoryManager.get_prompt_price(canon_id, 5)
		if owned >= max_owned:
			modal_buy1.text = "MAXED"
			modal_buy5.text = "BUY 5 (◈ %d Tk)" % bulk_price
			modal_buy1.disabled = true
			modal_buy5.disabled = true
		else:
			modal_buy1.text = "BUY 1 (◈ %d Tk)" % unit_price
			modal_buy5.text = "BUY 5 (◈ %d Tk)" % bulk_price
			modal_buy1.disabled = (Global.tokens < unit_price)
			modal_buy5.disabled = (owned + 5 > max_owned or Global.tokens < bulk_price)
		modal_buy5.visible = true
	
	modal.visible = true
	SoundManager.play_select()

func _buy_item(qty: int) -> void:
	var is_upgrade := not InventoryManager.get_upgrade_def(selected_item_id).is_empty()
	var res: Dictionary = InventoryManager.buy_upgrade(selected_item_id) if is_upgrade else InventoryManager.buy_prompt(selected_item_id, qty)
	if bool(res.get("ok", false)):
		SoundManager.play_confirm()
		token_label.text = "◈ %d Tk" % InventoryManager.get_tokens()
		modal.visible = false
		if not _tutorial_active:
			if is_upgrade:
				_set_shopkeeper_dialogue("▲ PROUD", Color(0.35, 0.95, 0.65), "Mod installed! Feel that? Your Agent's already running hotter!")
			else:
				_set_shopkeeper_dialogue("✦ EXCITED", Color(0.25, 0.92, 1.0), "Pleasure doing business! Packed x%d straight into your battle bag." % qty)
		refresh_shop()
	else:
		SoundManager.play_hurt()
		if not _tutorial_active and str(res.get("reason", "")) == "tokens":
			_set_shopkeeper_dialogue("◇ SHEEPISH", Color(1.0, 0.75, 0.45), "Ooh, looks like you're short on Tokens for that one. Clear a sector or two and come right back!")

func _set_shopkeeper_dialogue(emotion: String, color: Color, line: String) -> void:
	if _shopkeeper_emotion_lbl:
		_shopkeeper_emotion_lbl.text = emotion
		_shopkeeper_emotion_lbl.add_theme_color_override("font_color", color)
	if _shopkeeper_text_lbl:
		_shopkeeper_text_lbl.text = DialogueManager.highlight_keywords(line)

func _start_shop_tutorial() -> void:
	_tutorial_active = true
	_tutorial_idx = 0
	if _shopkeeper_next_btn:
		_shopkeeper_next_btn.visible = true
	if _shopkeeper_chat_btn:
		_shopkeeper_chat_btn.disabled = true
	_show_tutorial_beat()

func _get_tutorial_beats() -> Array:
	return DialogueManager.get_lines("shop_tutorial")

func _get_banter_lines() -> Array:
	return DialogueManager.get_lines("shop_banter")

func _show_tutorial_beat() -> void:
	var beats := _get_tutorial_beats()
	if _tutorial_idx < 0 or _tutorial_idx >= beats.size():
		return
	var beat: Dictionary = beats[_tutorial_idx]
	_set_shopkeeper_dialogue(str(beat["emotion"]), beat["color"], DialogueManager.format_text(str(beat["text"])))
	if _shopkeeper_next_btn:
		_shopkeeper_next_btn.text = "GOT IT ✓" if _tutorial_idx == beats.size() - 1 else "NEXT ▸"

func _advance_shop_tutorial() -> void:
	if not _tutorial_active:
		return
	SoundManager.play_select()
	var beats := _get_tutorial_beats()
	_tutorial_idx += 1
	if _tutorial_idx >= beats.size():
		_tutorial_active = false
		if _shopkeeper_next_btn:
			_shopkeeper_next_btn.visible = false
		if _shopkeeper_chat_btn:
			_shopkeeper_chat_btn.disabled = false
		StoryManager.mark_seen("shop_intro_seen")
		_set_shopkeeper_dialogue("◆ WARM", Color(1.0, 0.85, 0.35), "Take your time! Tap any Prompt or Upgrade below whenever you're ready.")
	else:
		_show_tutorial_beat()

func _on_chat_pressed() -> void:
	if _tutorial_active:
		return
	SoundManager.play_select()
	var banter := _get_banter_lines()
	var b: Dictionary = banter[_banter_idx % banter.size()]
	_banter_idx += 1
	_set_shopkeeper_dialogue(str(b["emotion"]), b["color"], DialogueManager.format_text(str(b["text"])))
