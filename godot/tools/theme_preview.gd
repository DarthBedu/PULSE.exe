extends Control

## Renders a sheet of sample panels and buttons in all 8 styles and saves it as a PNG.
## Run: godot --path godot res://tools/theme_preview.tscn   (needs a display)

const IDS: Array = ["hyper_pop", "acid_rave", "synthwave", "neo_pet", "tactical_rig", "eva_mecha", "one_bit", "void_archive"]
const OUT: String = "C:/Work/pulse/office/theme_shapes_preview.png"

func _flat(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(bw)
	sb.border_color = border
	sb.set_corner_radius_all(radius)
	return sb

func _ready() -> void:
	printerr("PREVIEW start")
	var win := get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	win.size = Vector2i(1840, 900)
	var bgrect := ColorRect.new()
	bgrect.color = Color(0.02, 0.03, 0.05)
	bgrect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bgrect)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for id in IDS:
		Global.theme_id = id
		var th: Dictionary = Global.get_current_theme()
		var pri: Color = th["primary"]
		var acc: Color = th["accent"]
		var bg: Color = th["bg"]
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(440, 430)
		cell.set_meta("tk_skip", true)
		var cell_sb := StyleBoxFlat.new()
		cell_sb.bg_color = bg
		cell.add_theme_stylebox_override("panel", cell_sb)
		grid.add_child(cell)
		var pad := MarginContainer.new()
		for s in ["left", "right", "top", "bottom"]:
			pad.add_theme_constant_override("margin_" + s, 14)
		cell.add_child(pad)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 14)
		pad.add_child(v)
		var title := Label.new()
		title.text = str(th["name"])
		title.add_theme_color_override("font_color", pri)
		title.add_theme_font_size_override("font_size", 22)
		v.add_child(title)
		# status strip + threat badge
		var strip := Panel.new()
		strip.custom_minimum_size = Vector2(0, 54)
		strip.add_theme_stylebox_override("panel", _flat(bg.lerp(Color.BLACK, 0.25).lightened(0.06), acc.lerp(pri, 0.45), 2, 6))
		var tl := Label.new()
		tl.text = "  ⚠ CANNON  0.8s"
		tl.add_theme_color_override("font_color", pri)
		tl.set_anchors_preset(Control.PRESET_FULL_RECT)
		tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		strip.add_child(tl)
		v.add_child(strip)
		# order card
		var card := Panel.new()
		card.custom_minimum_size = Vector2(0, 110)
		card.add_theme_stylebox_override("panel", _flat(bg.lerp(Color(0.1, 0.12, 0.2), 0.5), pri, 2, 8))
		var cl := Label.new()
		cl.text = "  ORDER: BREAKER\n  DMG 40  ·  tap to cast"
		cl.add_theme_color_override("font_color", Color.WHITE)
		cl.set_anchors_preset(Control.PRESET_FULL_RECT)
		cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		card.add_child(cl)
		v.add_child(card)
		# SHOOT / GUARD row
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		for label in ["SHOOT", "GUARD"]:
			var b := Button.new()
			b.text = label
			b.custom_minimum_size = Vector2(0, 90)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var is_a: bool = label == "SHOOT"
			var n := _flat(bg.lerp(pri, 0.22) if is_a else bg.lerp(acc, 0.22), pri if is_a else acc, 2, 10)
			b.add_theme_stylebox_override("normal", n)
			b.add_theme_stylebox_override("hover", n)
			b.add_theme_stylebox_override("pressed", n)
			b.add_theme_font_size_override("font_size", 22)
			row.add_child(b)
		var orders := Button.new()
		orders.text = "ORDERS  tap to think"
		orders.custom_minimum_size = Vector2(0, 64)
		var on := _flat(pri.darkened(0.35), pri, 2, 10)
		orders.add_theme_stylebox_override("normal", on)
		orders.add_theme_stylebox_override("hover", on)
		orders.add_theme_stylebox_override("pressed", on)
		v.add_child(orders)
		ThemeKit.apply_tree(cell)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	var err: int = img.save_png(OUT)
	printerr("PREVIEW SAVED err=", err, " size=", img.get_size())
	get_tree().quit()
