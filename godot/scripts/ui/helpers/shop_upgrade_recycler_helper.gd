extends RefCounted
class_name ShopUpgradeRecyclerHelper

## Lazy-bound helper owning ShopTab's Prompt UPGRADE (Mk I -> Mk III with farmed
## virus materials + selectable lower grades) and Prompt RECYCLE (5 spares -> rare roll + Flux Coil).

var _shop: Control = null
var _upgrade_btn: Button = null
var _recycle_btn: Button = null
var _filter_rows: Control = null
var _host: VBoxContainer = null
var _recycle_tray: Array[String] = []

func _init(shop: Control = null) -> void:
	_shop = shop

func ensure_ui() -> void:
	if _shop == null or _host != null:
		return
	var buy_btn: Button = _shop.buy_tab_btn as Button
	var inv_btn: Button = _shop.inv_tab_btn as Button
	if buy_btn == null or inv_btn == null:
		return
	buy_btn.text = "BUY"
	inv_btn.text = "BAG"
	var top_row: Node = buy_btn.get_parent()
	if top_row != null:
		var base_sb: StyleBox = buy_btn.get_theme_stylebox("normal")
		_upgrade_btn = _make_mode_btn("UPGRADE", base_sb)
		_upgrade_btn.pressed.connect(func(): _shop.call("_switch_view", "upgrade"))
		top_row.add_child(_upgrade_btn)
		top_row.move_child(_upgrade_btn, inv_btn.get_index() + 1)

		_recycle_btn = _make_mode_btn("RECYCLE", base_sb)
		_recycle_btn.pressed.connect(func(): _shop.call("_switch_view", "recycle"))
		top_row.add_child(_recycle_btn)
		top_row.move_child(_recycle_btn, _upgrade_btn.get_index() + 1)

	var vbox: Node = top_row.get_parent() if top_row != null else null
	if vbox != null:
		_filter_rows = vbox.get_node_or_null("FilterRows") as Control

	var items_grid: GridContainer = _shop.items_grid as GridContainer
	if items_grid != null and items_grid.get_parent() != null:
		_host = VBoxContainer.new()
		_host.name = "UpgradeRecycleHost"
		_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_host.add_theme_constant_override("separation", 8)
		_host.visible = false
		items_grid.get_parent().add_child(_host)

func _make_mode_btn(label_txt: String, base_sb: StyleBox) -> Button:
	var b := Button.new()
	b.text = label_txt
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	if base_sb != null:
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, base_sb)
	return b

func update_tab_styles(mode: String, accent: Color) -> void:
	ensure_ui()
	var buy_btn: Button = _shop.buy_tab_btn as Button
	var inv_btn: Button = _shop.inv_tab_btn as Button
	var modes: Array[String] = ["buy", "inventory", "upgrade", "recycle"]
	var active_idx: int = maxi(0, modes.find(mode))
	PulseUiKit.style_segmented_tabs([buy_btn, inv_btn, _upgrade_btn, _recycle_btn], active_idx, accent)
	if _filter_rows:
		_filter_rows.visible = (mode in ["buy", "inventory"])

func render_mode(mode: String) -> bool:
	ensure_ui()
	if _host == null:
		return false
	var is_custom: bool = (mode in ["upgrade", "recycle"])
	_host.visible = is_custom
	if not is_custom:
		return false
	var items_grid: GridContainer = _shop.items_grid as GridContainer
	var empty_lbl: Label = _shop._empty_lbl as Label
	var offline_lbl: Label = _shop._offline_lbl as Label
	if items_grid:
		items_grid.visible = false
	if empty_lbl:
		empty_lbl.visible = false
	if offline_lbl:
		offline_lbl.visible = false
	for c in _host.get_children():
		_host.remove_child(c)
		c.queue_free()
	if mode == "upgrade":
		_render_upgrade_page()
	else:
		_render_recycle_page()
	return true

func _card_style(border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.145, 0.153, 0.220, 0.97)
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.border_width_left = 4
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _render_materials_bar() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _card_style(Color(0.239, 0.722, 0.690, 0.90)))
	var parts: Array[String] = []
	for mid in PromptUpgradeService.MATERIAL_ORDER:
		var mdef: Dictionary = PromptUpgradeService.MATERIALS.get(mid, {}) as Dictionary
		parts.append("%s:%d" % [str(mdef.get("short", mid.to_upper())), PromptUpgradeService.get_material_count(mid)])
	var lbl := Label.new()
	lbl.text = "MATS  " + "  ·  ".join(parts)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.929, 0.902, 0.851))
	bar.add_child(lbl)
	_host.add_child(bar)

func _render_scrap_stand() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _card_style(Color(0.95, 0.72, 0.28)))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	vb.add_child(hdr)
	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = "◈ DAILY SCRAP & CRATE STAND"
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36))
	hdr.add_child(title)
	var reroll_btn := Button.new()
	reroll_btn.text = "↻ %d Tk" % TokenEconomyService.REROLL_SCRAP_COST
	reroll_btn.custom_minimum_size = Vector2(82, 30)
	reroll_btn.focus_mode = Control.FOCUS_NONE
	reroll_btn.disabled = (Global.tokens < TokenEconomyService.REROLL_SCRAP_COST)
	reroll_btn.add_theme_font_size_override("font_size", 11)
	reroll_btn.pressed.connect(func():
		var rr: Dictionary = TokenEconomyService.reroll_scrap_offers()
		if bool(rr.get("ok", false)):
			SoundManager.play_select()
			_shop.call("_set_shopkeeper_dialogue", "✦ RESTOCK", Color(1.0, 0.84, 0.35), "Fresh scrap crate rolled out! Take your pick.")
			_shop.call("refresh_shop")
		else:
			SoundManager.play_cancel()
	)
	hdr.add_child(reroll_btn)

	for offer in TokenEconomyService.get_scrap_offers():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		vb.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nl := Label.new()
		nl.text = str(offer.get("name", ""))
		nl.add_theme_font_size_override("font_size", 12)
		nl.add_theme_color_override("font_color", Color(0.929, 0.902, 0.851))
		info.add_child(nl)
		var dl := Label.new()
		dl.text = str(offer.get("desc", ""))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", Color(0.76, 0.78, 0.84))
		info.add_child(dl)
		row.add_child(info)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(88, 34)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 11)
		var slot_i: int = int(offer.get("slot", 0))
		var cost_i: int = int(offer.get("cost", 60))
		if bool(offer.get("bought", false)):
			btn.text = "SOLD"
			btn.disabled = true
		else:
			btn.text = "%d Tk" % cost_i
			btn.disabled = (Global.tokens < cost_i)
			btn.pressed.connect(func():
				var res: Dictionary = TokenEconomyService.buy_scrap_offer(slot_i)
				if bool(res.get("ok", false)):
					SoundManager.play_confirm()
					_shop.call("_set_shopkeeper_dialogue", "◆ DEAL", Color(0.40, 0.94, 0.65), "Packed %s!" % str(res.get("msg", "")))
					_shop.call("refresh_shop")
				else:
					SoundManager.play_cancel()
			)
		row.add_child(btn)
	_host.add_child(panel)

func _render_upgrade_page() -> void:
	PromptUpgradeService.ensure_unlocked_from_inventory()
	_render_materials_bar()
	_render_scrap_stand()
	var unlocked: Array[String] = PromptUpgradeService.get_unlocked_ids()
	for pid in unlocked:
		var pinfo: Dictionary = PromptData.get_prompt(pid)
		var tag: String = str(pinfo.get("tag", "Strike"))
		var tag_col: Color = PromptData.TAG_COLORS.get(tag, Color.WHITE)
		var max_g: int = PromptUpgradeService.get_max_grade(pid)
		var act_g: int = PromptUpgradeService.get_active_grade(pid)
		var act_spec: Dictionary = PromptUpgradeService.get_grade_spec(pid, act_g)

		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _card_style(tag_col))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		panel.add_child(vb)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		vb.add_child(top)

		var title := Label.new()
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.text = "%s (%s)  [%s]" % [str(pinfo.get("name", pid)), PromptData.get_ai_name(pid), PromptUpgradeService.grade_roman(max_g)]
		title.add_theme_font_size_override("font_size", 13)
		title.add_theme_color_override("font_color", tag_col.lerp(Color.WHITE, 0.25))
		top.add_child(title)

		var use_btn := Button.new()
		use_btn.custom_minimum_size = Vector2(98, 30)
		use_btn.focus_mode = Control.FOCUS_NONE
		use_btn.text = "USE: %s" % PromptUpgradeService.grade_roman(act_g)
		use_btn.disabled = (max_g <= 1)
		use_btn.add_theme_font_size_override("font_size", 11)
		var pid_cap: String = pid
		use_btn.pressed.connect(func():
			var ng: int = PromptUpgradeService.cycle_active_grade(pid_cap)
			SoundManager.play_select()
			_shop.call("_set_shopkeeper_dialogue", "⌘ TUNED", Color(0.45, 0.88, 1.0), "%s switched to %s (%d%% Compute)." % [pid_cap, PromptUpgradeService.grade_roman(ng), int(PromptData.get_compute_cost(pid_cap))])
			_shop.call("refresh_shop")
		)
		top.add_child(use_btn)

		var cur_lbl := Label.new()
		cur_lbl.text = "Active %s (⚡%d%% · Stock x%d): %s" % [
			PromptUpgradeService.grade_roman(act_g),
			int(round(float(act_spec.get("compute_cost", 70.0)))),
			Global.get_prompt_stock(pid),
			str(act_spec.get("perk", ""))
		]
		cur_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cur_lbl.add_theme_font_size_override("font_size", 11)
		cur_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		vb.add_child(cur_lbl)

		if max_g < PromptUpgradeService.MAX_GRADE:
			var next_g: int = max_g + 1
			var next_spec: Dictionary = PromptUpgradeService.get_grade_spec(pid, next_g)
			var chk: Dictionary = PromptUpgradeService.can_upgrade(pid)
			var rec: Dictionary = PromptUpgradeService.get_upgrade_recipe(pid, next_g)
			var mat_req: Dictionary = rec.get("materials", {}) as Dictionary
			var req_parts: Array[String] = ["%d Tk" % int(rec.get("tokens", 0))]
			for mk in mat_req.keys():
				var m_id: String = str(mk)
				var m_need: int = int(mat_req[mk])
				req_parts.append("%d %s(%d)" % [m_need, PromptUpgradeService.get_material_name(m_id), PromptUpgradeService.get_material_count(m_id)])

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			vb.add_child(row)

			var nxt_lbl := Label.new()
			nxt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nxt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nxt_lbl.text = "Next %s (⚡%d%%): %s\nCost: %s" % [
				PromptUpgradeService.grade_roman(next_g),
				int(round(float(next_spec.get("compute_cost", 70.0)))),
				str(next_spec.get("perk", "")),
				", ".join(req_parts)
			]
			nxt_lbl.add_theme_font_size_override("font_size", 11)
			nxt_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
			row.add_child(nxt_lbl)

			var upg_btn := Button.new()
			upg_btn.custom_minimum_size = Vector2(96, 36)
			upg_btn.focus_mode = Control.FOCUS_NONE
			upg_btn.text = "UPGRADE" if bool(chk.get("ok", false)) else str(chk.get("reason", "LOCKED"))
			upg_btn.disabled = not bool(chk.get("ok", false))
			upg_btn.add_theme_font_size_override("font_size", 11)
			upg_btn.pressed.connect(func():
				var res: Dictionary = PromptUpgradeService.upgrade_prompt(pid_cap)
				if bool(res.get("ok", false)):
					SoundManager.play_victory()
					_shop.call("_set_shopkeeper_dialogue", "▲ UPGRADED", Color(0.35, 0.95, 0.65), "%s forged to %s! You can toggle back to lower grades anytime." % [pid_cap, str(res.get("grade_label", ""))])
				else:
					SoundManager.play_hurt()
				_shop.call("refresh_shop")
			)
			row.add_child(upg_btn)
		else:
			var max_lbl := Label.new()
			max_lbl.text = "★ MAX GRADE UNLOCKED (Lower grades stay selectable above)"
			max_lbl.add_theme_font_size_override("font_size", 11)
			max_lbl.add_theme_color_override("font_color", Color(0.45, 0.95, 0.65))
			vb.add_child(max_lbl)

		_host.add_child(panel)

func _count_in_tray(pid: String) -> int:
	var n: int = 0
	for item in _recycle_tray:
		if item == pid:
			n += 1
	return n

func _render_recycle_page() -> void:
	_render_materials_bar()
	var tray_panel := PanelContainer.new()
	tray_panel.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.78, 0.30)))
	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 6)
	tray_panel.add_child(tvb)

	var tlbl := Label.new()
	var names: Array[String] = []
	for p in _recycle_tray:
		names.append(p)
	tlbl.text = "RECYCLE TRAY (%d / %d)\n%s" % [
		_recycle_tray.size(), PromptUpgradeService.RECYCLE_COUNT,
		(", ".join(names) if not names.is_empty() else "Tap 5 spare Prompts below -> 1 Rare Prompt + 1 Flux Coil")
	]
	tlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tlbl.add_theme_font_size_override("font_size", 12)
	tlbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	tvb.add_child(tlbl)

	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 8)
	tvb.add_child(trow)

	var clear_btn := Button.new()
	clear_btn.text = "CLEAR"
	clear_btn.custom_minimum_size = Vector2(88, 36)
	clear_btn.focus_mode = Control.FOCUS_NONE
	clear_btn.disabled = _recycle_tray.is_empty()
	clear_btn.pressed.connect(func():
		_recycle_tray.clear()
		SoundManager.play_select()
		_shop.call("refresh_shop")
	)
	trow.add_child(clear_btn)

	var go_btn := Button.new()
	go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_btn.custom_minimum_size = Vector2(0, 36)
	go_btn.focus_mode = Control.FOCUS_NONE
	go_btn.text = "♻ RECYCLE (◈ %d Tk)" % PromptUpgradeService.RECYCLE_FEE_TK
	go_btn.disabled = (_recycle_tray.size() != PromptUpgradeService.RECYCLE_COUNT or Global.tokens < PromptUpgradeService.RECYCLE_FEE_TK)
	go_btn.pressed.connect(func():
		var res: Dictionary = PromptUpgradeService.recycle_prompts(_recycle_tray)
		if bool(res.get("ok", false)):
			var rew_p: String = str(res.get("reward_prompt", "Sword"))
			_recycle_tray.clear()
			SoundManager.play_victory()
			UIManager.show_toast("♻ Recycled! +1 %s & +1 Flux Coil!" % rew_p)
			_shop.call("_set_shopkeeper_dialogue", "✦ JACKPOT", Color(0.35, 0.95, 1.0), "Fresh out of the crusher: +1 %s and a Flux Coil! Nice haul." % rew_p)
		else:
			SoundManager.play_hurt()
		_shop.call("refresh_shop")
	)
	trow.add_child(go_btn)
	_host.add_child(tray_panel)

	Global.normalize_collection()
	for pid in PromptData.ORDER:
		var stock: int = Global.get_prompt_stock(pid)
		var picked: int = _count_in_tray(pid)
		var rem: int = stock - picked
		if stock <= 0:
			continue
		var pinfo: Dictionary = PromptData.get_prompt(pid)
		var tag_col: Color = PromptData.TAG_COLORS.get(str(pinfo.get("tag", "Strike")), Color.WHITE)
		var row_btn := Button.new()
		row_btn.custom_minimum_size = Vector2(0, 38)
		row_btn.focus_mode = Control.FOCUS_NONE
		row_btn.text = "+1  %s   (Stock: %d · Queued: %d)" % [str(pinfo.get("name", pid)), stock, picked]
		row_btn.disabled = (rem <= 0 or _recycle_tray.size() >= PromptUpgradeService.RECYCLE_COUNT)
		row_btn.modulate = tag_col if not row_btn.disabled else Color(tag_col.r, tag_col.g, tag_col.b, 0.45)
		var pid_cap: String = pid
		row_btn.pressed.connect(func():
			if _recycle_tray.size() < PromptUpgradeService.RECYCLE_COUNT and _count_in_tray(pid_cap) < Global.get_prompt_stock(pid_cap):
				_recycle_tray.append(pid_cap)
				SoundManager.play_select()
				_shop.call("refresh_shop")
		)
		_host.add_child(row_btn)
