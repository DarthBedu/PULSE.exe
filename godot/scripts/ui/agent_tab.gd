extends Control

signal open_creator_requested

@onready var subnav_persona: Button = $VBox/SubNav/PersonaBtn
@onready var subnav_look: Button = $VBox/SubNav/LookBtn
@onready var subnav_loadouts: Button = $VBox/SubNav/LoadoutsBtn
@onready var subnav_case: Button = $VBox/SubNav/CaseBtn
@onready var subnav_settings: Button = $VBox/SubNav/SettingsBtn

@onready var page_persona: VBoxContainer = $VBox/Scroll/Content/PersonaPage
@onready var page_look: VBoxContainer = $VBox/Scroll/Content/LookPage
@onready var page_loadouts: VBoxContainer = $VBox/Scroll/Content/LoadoutsPage
@onready var page_case: VBoxContainer = $VBox/Scroll/Content/CasePage
@onready var page_settings: VBoxContainer = $VBox/Scroll/Content/SettingsPage

# Persona elements
@onready var op_input: LineEdit = $VBox/Scroll/Content/PersonaPage/OpInput
@onready var agent_input: LineEdit = $VBox/Scroll/Content/PersonaPage/AgentInput
@onready var save_persona_btn: Button = $VBox/Scroll/Content/PersonaPage/SaveBtn

# Look elements
@onready var look_portrait: TextureRect = $VBox/Scroll/Content/LookPage/PortraitRect
@onready var edit_appearance_btn: Button = $VBox/Scroll/Content/LookPage/EditBtn

# Loadout elements
@onready var synergy_label: Label = $VBox/Scroll/Content/LoadoutsPage/SynergyLabel
@onready var slot_editor: VBoxContainer = $VBox/Scroll/Content/LoadoutsPage/SlotEditor
@onready var picker_panel: PanelContainer = $VBox/Scroll/Content/LoadoutsPage/PickerPanel
@onready var picker_title: Label = $VBox/Scroll/Content/LoadoutsPage/PickerPanel/Margin/VBox/Header/PickerTitle
@onready var picker_cancel_btn: Button = $VBox/Scroll/Content/LoadoutsPage/PickerPanel/Margin/VBox/Header/CancelBtn
@onready var picker_list: VBoxContainer = $VBox/Scroll/Content/LoadoutsPage/PickerPanel/Margin/VBox/PickerList
@onready var loadout_list: VBoxContainer = $VBox/Scroll/Content/LoadoutsPage/LoadoutList

# Case elements
@onready var scraps_list: VBoxContainer = $VBox/Scroll/Content/CasePage/ScrapsList

# Settings elements
@onready var chirp_chk: CheckBox = $VBox/Scroll/Content/SettingsPage/ChirpChk
@onready var battery_chk: CheckBox = $VBox/Scroll/Content/SettingsPage/BatteryChk
@onready var theme_btn_cyan: Button = $VBox/Scroll/Content/SettingsPage/Themes/CyanBtn
@onready var theme_btn_gold: Button = $VBox/Scroll/Content/SettingsPage/Themes/GoldBtn
@onready var theme_btn_crimson: Button = $VBox/Scroll/Content/SettingsPage/Themes/CrimsonBtn
@onready var theme_btn_undernet: Button = $VBox/Scroll/Content/SettingsPage/Themes/UndernetBtn

var subnav_buttons: Array[Button] = []
var pages: Array[VBoxContainer] = []
var _editing_slot_idx: int = -1
var _current_page_idx: int = 0

## Index of the CHIPS page (the shop). It uses the SETTINGS sub-tab button slot.
const CHIPS_PAGE := 4
var shop_tab: Control
var _chips_host: Control

func _get_accent_color() -> Color:
	if Global.theme_id == "cyan":
		return Color(0.2, 0.9, 1.0)
	return Global.get_current_theme().get("primary", Color(0.2, 0.9, 1.0))

func _ready() -> void:
	# Sub-tabs sit at the bottom, right above the dock, so one thumb reaches them.
	var vb: Node = get_node_or_null("VBox")
	var sub_nav: Node = get_node_or_null("VBox/SubNav")
	if vb and sub_nav:
		vb.move_child(sub_nav, vb.get_child_count() - 1)
	subnav_buttons = [subnav_persona, subnav_look, subnav_loadouts, subnav_case, subnav_settings]
	pages = [page_persona, page_look, page_loadouts, page_case]
	# The old SETTINGS page moved to the system settings sheet (dock SETTINGS). This slot is CHIPS now.
	page_settings.visible = false
	subnav_settings.text = "CHIPS"
	var sub_nav_box := get_node_or_null("VBox/SubNav") as Control
	if sub_nav_box:
		sub_nav_box.move_child(subnav_settings, 0)
	
	for i in range(subnav_buttons.size()):
		var idx = i
		subnav_buttons[idx].pressed.connect(func(): _switch_page(idx))
	
	save_persona_btn.pressed.connect(_on_save_persona)
	edit_appearance_btn.pressed.connect(func(): open_creator_requested.emit())
	if picker_cancel_btn:
		picker_cancel_btn.pressed.connect(func():
			_editing_slot_idx = -1
			picker_panel.visible = false
		)
	
	chirp_chk.set_pressed_no_signal(Global.chirp_enabled)
	chirp_chk.toggled.connect(func(val):
		Global.chirp_enabled = val
		SaveManager.save_game()
	)
	
	battery_chk.set_pressed_no_signal(Global.battery_saver)
	battery_chk.toggled.connect(func(val):
		Global.battery_saver = val
		OS.low_processor_usage_mode = val
		SaveManager.save_game()
	)
	
	theme_btn_cyan.pressed.connect(func(): Global.set_theme("cyan"))
	theme_btn_gold.pressed.connect(func(): Global.set_theme("gold"))
	theme_btn_crimson.pressed.connect(func(): Global.set_theme("crimson"))
	theme_btn_undernet.pressed.connect(func(): Global.set_theme("undernet"))
	Global.theme_changed.connect(func(_t):
		var accent := _get_accent_color()
		for i in range(subnav_buttons.size()):
			subnav_buttons[i].modulate = accent if i == _current_page_idx else Color(0.7, 0.7, 0.7)
		_update_theme_buttons()
		_refresh_persona_card()
		if _current_page_idx == 2:
			_refresh_loadouts_page()
	)
	
	_build_persona_card()
	# The scroll content is at least as tall as the screen, so pages can pin their main button to the bottom.
	var scroll := get_node_or_null("VBox/Scroll") as ScrollContainer
	var content := get_node_or_null("VBox/Scroll/Content") as Control
	if scroll and content:
		# A scroll box stretches a child that has "expand" set to the full box height (no size hacks needed).
		content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	_switch_page(0)
	refresh_agent_tab()

var _persona_portrait: TextureRect
var _persona_name_lbl: Label
var _persona_info_lbl: Label

## Persona page: an agent card on top (who you are editing), the two inputs in the middle,
## SAVE IDENTITY pinned to the bottom of the screen, where the thumb is.
func _build_persona_card() -> void:
	var page: VBoxContainer = page_persona
	if page == null:
		return
	var card := PanelContainer.new()
	card.name = "AgentCard"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.18, 0.95)
	sb.border_color = Color(0.2, 0.5, 0.9, 0.8)
	sb.set_border_width_all(1)
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", sb)
	
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	
	_persona_portrait = TextureRect.new()
	_persona_portrait.custom_minimum_size = Vector2(140, 170)
	_persona_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_persona_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_persona_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(_persona_portrait)
	
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	row.add_child(col)
	
	_persona_name_lbl = Label.new()
	_persona_name_lbl.add_theme_font_size_override("font_size", 20)
	_persona_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_persona_name_lbl)
	
	_persona_info_lbl = Label.new()
	_persona_info_lbl.add_theme_font_size_override("font_size", 14)
	_persona_info_lbl.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	_persona_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_persona_info_lbl)
	
	page.add_child(card)
	page.move_child(card, 0)
	
	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	page.move_child(spacer, save_persona_btn.get_index())
	save_persona_btn.custom_minimum_size.y = 56.0
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL

func _refresh_persona_card() -> void:
	if _persona_name_lbl == null:
		return
	var ag: String = Global.shown_agent_name()
	_persona_name_lbl.text = ag
	_persona_name_lbl.add_theme_color_override("font_color", _get_accent_color())
	_persona_info_lbl.text = "OPERATOR: %s\nINTEGRITY: %d / %d\nTOKENS: %d" % [Global.shown_operator_name(), Global.hp, Global.max_hp, Global.tokens]
	var tex = AgentLookCompositor.compose_bust_portrait(Global.hero_look, "normal")   # always the look the player created
	if tex:
		_persona_portrait.texture = tex

## The shop (CHIPS) is hosted in this tab: it takes the place of the page scroll while CHIPS is open.
func attach_shop(shop: Control) -> void:
	shop_tab = shop
	var vb := get_node_or_null("VBox") as VBoxContainer
	var scroll_node := get_node_or_null("VBox/Scroll") as Control
	if vb == null or scroll_node == null:
		return
	_chips_host = Control.new()
	_chips_host.name = "ChipsHost"
	_chips_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chips_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chips_host.visible = false
	vb.add_child(_chips_host)
	vb.move_child(_chips_host, scroll_node.get_index())
	shop.get_parent().remove_child(shop)
	_chips_host.add_child(shop)
	shop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shop.visible = true

func _switch_page(idx: int) -> void:
	_current_page_idx = idx
	var accent := _get_accent_color()
	var chips_on := idx == CHIPS_PAGE
	for i in range(pages.size()):
		pages[i].visible = (i == idx)
	for i in range(subnav_buttons.size()):
		subnav_buttons[i].modulate = accent if i == idx else Color(0.7, 0.7, 0.7)
	if _chips_host:
		_chips_host.visible = chips_on
	var scroll_box := get_node_or_null("VBox/Scroll") as Control
	if scroll_box:
		scroll_box.visible = not chips_on
	if chips_on and shop_tab:
		shop_tab.refresh_shop()
	_editing_slot_idx = -1
	if picker_panel:
		picker_panel.visible = false
	if idx == 2:
		_refresh_loadouts_page()
	elif idx == 3:
		_refresh_case_page()
	elif idx == 4:
		_sync_settings_controls()

func _sync_settings_controls() -> void:
	if chirp_chk:
		chirp_chk.set_pressed_no_signal(Global.chirp_enabled)
	if battery_chk:
		battery_chk.set_pressed_no_signal(Global.battery_saver)
	_update_theme_buttons()

func _update_theme_buttons() -> void:
	var accent := _get_accent_color()
	var map := {
		"cyan": theme_btn_cyan,
		"gold": theme_btn_gold,
		"crimson": theme_btn_crimson,
		"undernet": theme_btn_undernet
	}
	for tid in map.keys():
		var btn: Button = map[tid]
		if btn:
			btn.modulate = accent if Global.theme_id == tid else Color.WHITE


func refresh_agent_tab() -> void:
	op_input.text = Global.shown_operator_name()
	agent_input.text = Global.shown_agent_name()
	
	# Refresh look portrait
	var tex = AgentLookCompositor.compose_bust_portrait(Global.hero_look, "normal")   # always the look the player created
	if tex:
		look_portrait.texture = tex
	
	_refresh_persona_card()
	_sync_settings_controls()
	_refresh_loadouts_page()
	_refresh_case_page()

func _on_save_persona() -> void:
	var op = op_input.text.strip_edges()
	var ag = agent_input.text.strip_edges()
	if op != "":
		Global.operator_name = op
		Global.player_name = op
	if ag != "":
		Global.agent_name = ag
		Global.persona_name = ag
	SaveManager.save_game()
	Global.stats_changed.emit(Global.hp, Global.max_hp, Global.tokens, Global.exp_points)
	_refresh_persona_card()
	SoundManager.play_confirm()
	save_persona_btn.text = "✓ SAVED!"
	get_tree().create_timer(1.2).timeout.connect(func():
		if is_instance_valid(save_persona_btn):
			save_persona_btn.text = "SAVE IDENTITY"
	)

func _get_normalized_active_prompts() -> Array:
	var raw: Array = Global.get_active_loadout().get("prompts", [])
	var out: Array = []
	for p in raw:
		out.append(PromptData.normalize_name(str(p)))
	var defaults := ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"]
	for d in defaults:
		if out.size() >= 5:
			break
		if not out.has(d):
			out.append(d)
	while out.size() < 5:
		out.append("Cannon")
	if out.size() > 5:
		out = out.slice(0, 5)
	return out

func _refresh_loadouts_page() -> void:
	var prompts := _get_normalized_active_prompts()
	var lo := Global.get_active_loadout()
	var lo_name := str(lo.get("name", "Standard"))
	
	if synergy_label:
		var pa := ProgramAdvanceEngine.check_head_stack(prompts)
		if not pa.is_empty():
			synergy_label.text = "★ SUPER COMBO READY: %s (%d DMG) — %s" % [str(pa["title"]), int(pa["dmg"]), str(pa["description"])]
			synergy_label.modulate = Color(1.0, 0.85, 0.2)
		else:
			var hint := PromptData.pair_hint(str(prompts[0]), str(prompts[1]))
			if hint != "":
				synergy_label.text = "⚡ %s" % hint
				synergy_label.modulate = Color(0.3, 0.9, 1.0)
			else:
				synergy_label.text = "Tip: put 3 Cannons, 3 Swords or 3 Spreads (or Barrier, Heal, Jump) in slots 1-3 for a SUPER COMBO!"
				synergy_label.modulate = Color(0.7, 0.82, 0.92)
	
	if slot_editor:
		for child in slot_editor.get_children():
			child.queue_free()
		for i in range(5):
			var s_idx := i
			var pid := str(prompts[s_idx])
			var pinfo := PromptData.get_prompt(pid)
			var tag := str(pinfo.get("tag", "Strike"))
			var tag_col: Color = PromptData.TAG_COLORS.get(tag, Color.WHITE)
			
			var card := PanelContainer.new()
			var st := StyleBoxFlat.new()
			st.bg_color = Color(0.06, 0.1, 0.18, 0.95)
			st.border_width_left = 3
			st.border_width_top = 1
			st.border_width_right = 1
			st.border_width_bottom = 1
			st.border_color = tag_col
			st.set_corner_radius_all(4)
			st.content_margin_left = 8
			st.content_margin_right = 8
			st.content_margin_top = 6
			st.content_margin_bottom = 6
			card.add_theme_stylebox_override("panel", st)
			
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			
			var slot_lbl := Label.new()
			slot_lbl.text = "#%d" % (s_idx + 1)
			slot_lbl.custom_minimum_size = Vector2(22, 0)
			slot_lbl.modulate = Color(0.6, 0.75, 0.9)
			slot_lbl.add_theme_font_size_override("font_size", 11)
			row.add_child(slot_lbl)
			
			var tex := BnAtlas.get_chip_texture(pid)
			if tex:
				var tr := TextureRect.new()
				tr.texture = tex
				tr.custom_minimum_size = Vector2(26, 22)
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				row.add_child(tr)
			
			var info_box := VBoxContainer.new()
			info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_box.add_theme_constant_override("separation", 1)
			var nm := Label.new()
			nm.text = str(pinfo.get("name", pid))
			nm.add_theme_font_size_override("font_size", 12)
			info_box.add_child(nm)
			var eff := Label.new()
			eff.text = "%s • %s" % [tag.to_upper(), str(pinfo.get("effect", ""))]
			eff.modulate = tag_col
			eff.add_theme_font_size_override("font_size", 10)
			info_box.add_child(eff)
			row.add_child(info_box)
			
			var up_btn := Button.new()
			up_btn.text = "▲"
			up_btn.custom_minimum_size = Vector2(36, 40)
			up_btn.disabled = (s_idx == 0)
			up_btn.pressed.connect(func():
				var cur := _get_normalized_active_prompts()
				var tmp = cur[s_idx - 1]
				cur[s_idx - 1] = cur[s_idx]
				cur[s_idx] = tmp
				Global.save_loadout(Global.active_loadout_index, lo_name, cur)
				SoundManager.play_select()
				_editing_slot_idx = -1
				if picker_panel: picker_panel.visible = false
				_refresh_loadouts_page()
			)
			row.add_child(up_btn)
			
			var down_btn := Button.new()
			down_btn.text = "▼"
			down_btn.custom_minimum_size = Vector2(36, 40)
			down_btn.disabled = (s_idx == 4)
			down_btn.pressed.connect(func():
				var cur := _get_normalized_active_prompts()
				var tmp = cur[s_idx + 1]
				cur[s_idx + 1] = cur[s_idx]
				cur[s_idx] = tmp
				Global.save_loadout(Global.active_loadout_index, lo_name, cur)
				SoundManager.play_select()
				_editing_slot_idx = -1
				if picker_panel: picker_panel.visible = false
				_refresh_loadouts_page()
			)
			row.add_child(down_btn)
			
			var swap_btn := Button.new()
			swap_btn.text = "SWAP"
			swap_btn.custom_minimum_size = Vector2(58, 40)
			swap_btn.add_theme_font_size_override("font_size", 11)
			swap_btn.pressed.connect(func(): _open_slot_picker(s_idx))
			row.add_child(swap_btn)
			
			card.add_child(row)
			slot_editor.add_child(card)
	
	for child in loadout_list.get_children():
		child.queue_free()
	
	for i in range(Global.loadouts.size()):
		var idx = i
		var cur_lo = Global.loadouts[idx]
		var card := PanelContainer.new()
		var card_sb := StyleBoxFlat.new()
		var is_active: bool = (idx == Global.active_loadout_index)
		card_sb.bg_color = Color(0.08, 0.14, 0.24, 0.95) if is_active else Color(0.05, 0.08, 0.15, 0.9)
		card_sb.border_width_left = 2 if is_active else 1
		card_sb.border_width_top = 1
		card_sb.border_width_right = 1
		card_sb.border_width_bottom = 1
		card_sb.border_color = _get_accent_color() if is_active else Color(0.2, 0.35, 0.55)
		card_sb.set_corner_radius_all(4)
		card_sb.content_margin_left = 8
		card_sb.content_margin_right = 8
		card_sb.content_margin_top = 6
		card_sb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", card_sb)
		
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		
		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		
		var select_btn = Button.new()
		select_btn.text = "ACTIVE" if is_active else "EQUIP"
		select_btn.custom_minimum_size = Vector2(74, 40)
		select_btn.add_theme_font_size_override("font_size", 11)
		if is_active:
			select_btn.modulate = _get_accent_color()
		select_btn.pressed.connect(func():
			Global.set_active_loadout(idx)
			SoundManager.play_confirm()
			_editing_slot_idx = -1
			if picker_panel: picker_panel.visible = false
			_refresh_loadouts_page()
		)
		hbox.add_child(select_btn)
		
		var name_lbl = Label.new()
		name_lbl.text = "%d. %s" % [idx + 1, Global.shown_loadout_name(str(cur_lo.get("name", "Slot %d" % (idx + 1))))]
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 12)
		hbox.add_child(name_lbl)
		vbox.add_child(hbox)
		
		var raw_prompts: Array = cur_lo.get("prompts", [])
		var disp_prompts: Array[String] = []
		for rp in raw_prompts:
			disp_prompts.append(PromptData.normalize_name(str(rp)))
		var p_lbl = Label.new()
		p_lbl.text = "[%s]" % ", ".join(disp_prompts)
		p_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p_lbl.modulate = Color(0.75, 0.85, 0.95)
		p_lbl.add_theme_font_size_override("font_size", 11)
		vbox.add_child(p_lbl)
		
		card.add_child(vbox)
		loadout_list.add_child(card)

func _open_slot_picker(slot_idx: int) -> void:
	if not picker_panel or not picker_list:
		return
	Global.normalize_collection()
	_editing_slot_idx = slot_idx
	if picker_title:
		picker_title.text = "CHOOSE PROMPT FOR SLOT #%d:" % (slot_idx + 1)
	for c in picker_list.get_children():
		c.queue_free()
	
	var cur_prompts := _get_normalized_active_prompts()
	var lo := Global.get_active_loadout()
	var lo_name := str(lo.get("name", "Standard"))
	
	for pid in PromptData.ORDER:
		var owned := int(Global.collection.get(pid, 0))
		if owned <= 0:
			continue
		var used_other := 0
		for j in range(cur_prompts.size()):
			if j != slot_idx and str(cur_prompts[j]) == pid:
				used_other += 1
		var pinfo := PromptData.get_prompt(pid)
		var tag := str(pinfo.get("tag", "Strike"))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 44)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 11)
		btn.clip_text = true
		var eff := str(pinfo.get("effect", ""))
		btn.text = "%s [%s] %s (%d/%d avail)" % [str(pinfo.get("name", pid)), tag.to_upper(), eff, maxi(0, owned - used_other), owned]
		btn.disabled = (used_other >= owned)
		btn.modulate = PromptData.TAG_COLORS.get(tag, Color.WHITE) if not btn.disabled else Color(0.55, 0.55, 0.55)
		btn.pressed.connect(func():
			var updated := _get_normalized_active_prompts()
			updated[slot_idx] = pid
			Global.save_loadout(Global.active_loadout_index, lo_name, updated)
			SoundManager.play_confirm()
			_editing_slot_idx = -1
			picker_panel.visible = false
			_refresh_loadouts_page()
		)
		picker_list.add_child(btn)
	
	picker_panel.visible = true
	SoundManager.play_select()

func _refresh_case_page() -> void:
	for child in scraps_list.get_children():
		child.queue_free()
	
	var scrap_map: Dictionary = {}
	for sc in CaseFileController.ALL_SCRAPS:
		scrap_map[sc["id"]] = sc
	
	if Global.scraps_found.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No story scraps decoded yet. Clear sectors to recover fragments."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.modulate = Color(0.65, 0.75, 0.85)
		empty_lbl.add_theme_font_size_override("font_size", 11)
		scraps_list.add_child(empty_lbl)
		return
	
	for s_id in Global.scraps_found:
		var sid := str(s_id)
		var info: Dictionary = scrap_map.get(sid, {})
		var panel = PanelContainer.new()
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.06, 0.1, 0.18, 0.9)
		style.border_width_left = 2
		style.border_color = Color(1.0, 0.85, 0.25, 0.8)
		style.set_corner_radius_all(4)
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		panel.add_theme_stylebox_override("panel", style)
		
		var vbox = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 3)
		
		var id_lbl = Label.new()
		if not info.is_empty():
			id_lbl.text = "[CH.%d] %s" % [int(info.get("ch", 1)), str(info.get("title", sid))]
		else:
			id_lbl.text = "SCRAP %s // RECOVERED" % sid.to_upper()
		id_lbl.modulate = Color(1.0, 0.85, 0.25)
		id_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		id_lbl.add_theme_font_size_override("font_size", 11)
		vbox.add_child(id_lbl)
		
		var text_lbl = Label.new()
		text_lbl.text = str(info.get("text", "Recovered encrypted memory fragment."))
		text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_lbl.add_theme_font_size_override("font_size", 11)
		vbox.add_child(text_lbl)
		
		panel.add_child(vbox)
		scraps_list.add_child(panel)
