extends VBoxContainer
class_name AgentModsPanel

## Reusable Agent MODs Loadout & RAM Budget panel.
## Used inside AGENT > MODS and embedded inside Hex's Mod Forge modal.

signal mods_changed

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func refresh() -> void:
	for ch in get_children():
		ch.queue_free()

	_build_ram_header()
	_build_passes_strip()
	_build_equipped_section()
	_build_inventory_section()

func _make_card_style(border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.095, 0.145, 0.94)
	sb.border_color = Color(border_col.r, border_col.g, border_col.b, 0.72)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb

func _build_ram_header() -> void:
	var max_ram: int = ModService.get_max_ram_kb()
	var used_ram: int = ModService.get_used_ram_kb()
	var eq_count: int = ModService.get_equipped_ids().size()
	var pct: float = clampf(float(used_ram) / maxf(1.0, float(max_ram)), 0.0, 1.0)
	var ram_col := Color(0.35, 0.92, 0.65) if pct < 0.8 else Color(1.0, 0.78, 0.32)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_card_style(ram_col))
	add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)

	var ram_lbl := Label.new()
	ram_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ram_lbl.text = "RAM: %d / %d KB (Lv %d)" % [used_ram, max_ram, Global.level]
	ram_lbl.add_theme_font_override("font", FONT_MONO)
	ram_lbl.add_theme_font_size_override("font_size", 13)
	ram_lbl.add_theme_color_override("font_color", ram_col)
	top.add_child(ram_lbl)

	var slot_lbl := Label.new()
	slot_lbl.text = "SLOTS: %d / %d" % [eq_count, ModDB.MAX_COMBAT_SLOTS]
	slot_lbl.add_theme_font_override("font", FONT_MONO)
	slot_lbl.add_theme_font_size_override("font_size", 12)
	slot_lbl.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	top.add_child(slot_lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(max_ram)
	bar.value = float(used_ram)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.14, 0.16, 0.24, 0.9)
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = ram_col
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	vb.add_child(bar)

	var tip := Label.new()
	tip.text = "Max RAM increases by +16 KB per Agent Level. Stacking same-category MODs applies 75% effectiveness."
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_override("font", FONT_BODY)
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84))
	vb.add_child(tip)

func _build_passes_strip() -> void:
	var passes: Array[String] = ModService.get_owned_passes()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_card_style(Color(0.95, 0.84, 0.42)))
	add_child(card)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	card.add_child(hb)

	var title := Label.new()
	title.text = "ACCESS PASSES (0 KB):"
	title.add_theme_font_override("font", FONT_MONO)
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(0.95, 0.84, 0.42))
	hb.add_child(title)

	var val := Label.new()
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if passes.is_empty():
		val.text = "None"
		val.add_theme_color_override("font_color", Color(0.55, 0.60, 0.70))
	else:
		var names: Array[String] = []
		for pid in passes:
			names.append(str(ModDB.get_mod(pid).get("name", pid)))
		val.text = ", ".join(names)
		val.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	val.add_theme_font_override("font", FONT_BODY)
	val.add_theme_font_size_override("font_size", 12)
	hb.add_child(val)

func _build_equipped_section() -> void:
	var hdr := Label.new()
	hdr.text = "EQUIPPED COMBAT MODS"
	hdr.add_theme_font_override("font", FONT_MONO)
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color(0.72, 0.86, 1.0))
	add_child(hdr)

	var eq: Array[String] = ModService.get_equipped_ids()
	var dim_map: Dictionary = ModService.get_equipped_dim_map()
	for i in range(ModDB.MAX_COMBAT_SLOTS):
		if i < eq.size():
			var mid: String = eq[i]
			var dim: float = float(dim_map.get(mid, 1.0))
			add_child(_build_mod_row(mid, true, dim))
		else:
			var empty_card := PanelContainer.new()
			empty_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.28, 0.34, 0.45)))
			var lbl := Label.new()
			lbl.text = "SLOT %d — [ EMPTY ]" % (i + 1)
			lbl.add_theme_font_override("font", FONT_MONO)
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.add_theme_color_override("font_color", Color(0.45, 0.52, 0.65))
			empty_card.add_child(lbl)
			add_child(empty_card)

func _build_inventory_section() -> void:
	var hdr := Label.new()
	hdr.text = "OWNED MODS INVENTORY"
	hdr.add_theme_font_override("font", FONT_MONO)
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color(0.72, 0.86, 1.0))
	add_child(hdr)

	var unequipped: Array[String] = []
	for mid in ModService.get_owned_combat_ids():
		if not ModService.is_equipped(mid):
			unequipped.append(mid)

	if unequipped.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No unequipped MODs. Visit Hex's Mod Forge in Net 2.0 to buy or upgrade MODs."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_override("font", FONT_BODY)
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", Color(0.58, 0.64, 0.76))
		add_child(empty_lbl)
		return

	for mid in unequipped:
		add_child(_build_mod_row(mid, false, 1.0))

func _build_mod_row(mid: String, equipped: bool, dim_mult: float) -> PanelContainer:
	var m: Dictionary = ModDB.get_mod(mid)
	var cat: String = str(m.get("category", "stats"))
	var cat_info: Dictionary = ModDB.CATEGORIES.get(cat, {})
	var col: Color = cat_info.get("color", Color(0.55, 0.85, 1.0)) as Color
	var lvl: int = ModService.get_owned_level(mid)
	var ram_kb: int = int(m.get("ram_kb", 0))

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_card_style(col))

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	card.add_child(hb)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hb.add_child(info)

	var title_txt := "[%s] %s · Lv %d · %d KB" % [str(cat_info.get("label", cat.to_upper())), str(m.get("name", mid)), lvl, ram_kb]
	if equipped and dim_mult < 0.99:
		title_txt += "  (75% DIM)"
	var title := Label.new()
	title.text = title_txt
	title.add_theme_font_override("font", FONT_MONO)
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", col)
	info.add_child(title)

	var fx := Label.new()
	fx.text = ModDB.format_effects(mid, lvl, dim_mult)
	fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fx.add_theme_font_override("font", FONT_BODY)
	fx.add_theme_font_size_override("font_size", 12)
	fx.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	info.add_child(fx)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(82, 36)
	btn.add_theme_font_override("font", FONT_MONO)
	btn.add_theme_font_size_override("font_size", 11)
	if equipped:
		btn.text = "UNEQUIP"
		btn.pressed.connect(func():
			SoundManager.play_select()
			ModService.unequip_mod(mid)
			refresh()
			mods_changed.emit()
		)
	else:
		var can_fit: bool = ModService.get_equipped_ids().size() < ModDB.MAX_COMBAT_SLOTS and ModService.get_free_ram_kb() >= ram_kb
		btn.text = "EQUIP" if can_fit else "NO RAM"
		btn.disabled = not can_fit
		btn.pressed.connect(func():
			var res: Dictionary = ModService.equip_mod(mid)
			if bool(res.get("ok", false)):
				SoundManager.play_confirm()
				refresh()
				mods_changed.emit()
			else:
				SoundManager.play_cancel()
				UIManager.show_toast(str(res.get("msg", "Cannot equip.")))
		)
	hb.add_child(btn)
	return card
