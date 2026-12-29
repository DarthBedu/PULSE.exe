extends RefCounted
class_name ShellThemeStylist

## Global UI theme & StyleBox builder extracted from MainController.

static func setup_global_theme(mc: Control) -> void:
	# Attach JetBrainsMono-Bold as fallback on Barlow/Anton so cyber glyphs never fall back to OS emoji or tofu.
	for f in [Global.font_tech, Global.font_display]:
		if f is FontFile:
			var ff: FontFile = f as FontFile
			if not ff.fallbacks.has(Global.font_mono):
				var fbs: Array[Font] = ff.fallbacks.duplicate()
				fbs.append(Global.font_mono)
				ff.fallbacks = fbs
	var th := Theme.new()
	th.set_stylebox("normal", "Button", StyleBoxFlat.new())
	th.set_stylebox("hover", "Button", StyleBoxFlat.new())
	th.set_stylebox("pressed", "Button", StyleBoxFlat.new())
	th.set_stylebox("focus", "Button", StyleBoxFlat.new())
	th.set_stylebox("normal", "LineEdit", StyleBoxFlat.new())
	th.set_stylebox("focus", "LineEdit", StyleBoxFlat.new())
	th.set_stylebox("grabber_area", "HSlider", StyleBoxFlat.new())
	th.set_stylebox("grabber_area_highlight", "HSlider", StyleBoxFlat.new())
	th.set_stylebox("fill", "ProgressBar", StyleBoxFlat.new())
	th.set_stylebox("panel", "PanelContainer", StyleBoxFlat.new())
	mc._runtime_theme = th
	mc.theme = th
	apply_global_theme(mc, Global.theme_id)

static func apply_theme_shapes(mc: Control, btn_norm: StyleBoxFlat, btn_press: StyleBoxFlat, btn_hover: StyleBoxFlat, pnl_sb: StyleBoxFlat, line_sb: StyleBoxFlat) -> void:
	var th = mc.theme
	th.set_stylebox("normal", "Button", btn_norm)
	th.set_stylebox("pressed", "Button", btn_press)
	th.set_stylebox("hover", "Button", btn_hover)
	th.set_stylebox("focus", "Button", btn_hover)
	th.set_stylebox("panel", "PanelContainer", pnl_sb)
	th.set_stylebox("normal", "LineEdit", line_sb)
	th.set_stylebox("focus", "LineEdit", line_sb)

static func apply_global_theme(mc: Control, _theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var acc: Color = th.get("accent", Color(0.239, 0.722, 0.690))
	var bg: Color = th.get("bg", Color(0.118, 0.122, 0.176))
	var surface: Color = th.get("surface", bg.lerp(Color(0.05, 0.07, 0.12), 0.45))
	var text_col: Color = th.get("text", Color(0.929, 0.902, 0.851))
	var rad: int = int(th.get("corner_radius", 6))
	var bw: int = int(th.get("border_width", 2))
	var is_dusk: bool = (str(Global.theme_id) == "warm_dusk")
	if mc.app_background:
		var c: Color = Color(0.098, 0.102, 0.149, 1.0) if is_dusk else bg.darkened(0.58)
		c.a = 1.0
		mc.app_background.color = c
	if not mc._runtime_theme:
		return
	var rth: Theme = mc._runtime_theme
	rth.set_color("font_color", "Label", text_col)
	rth.set_color("font_color", "Button", text_col)
	rth.set_color("font_hover_color", "Button", text_col.lightened(0.08))
	rth.set_color("font_pressed_color", "Button", pri)
	rth.set_color("font_focus_color", "Button", text_col)
	rth.set_color("font_color", "CheckBox", text_col)
	rth.set_color("font_hover_color", "CheckBox", text_col.lightened(0.08))
	rth.set_color("font_pressed_color", "CheckBox", pri)
	rth.set_color("font_color", "LineEdit", text_col)
	rth.set_color("default_color", "RichTextLabel", text_col)
	var btn_norm := rth.get_stylebox("normal", "Button") as StyleBoxFlat
	if btn_norm:
		btn_norm.bg_color = surface if is_dusk else bg.lerp(Color(0.03, 0.05, 0.09), 0.35)
		btn_norm.border_color = acc.lerp(Color(0.28, 0.27, 0.38), 0.45) if is_dusk else acc.lerp(pri, 0.35)
		btn_norm.set_corner_radius_all(rad)
		btn_norm.border_width_left = bw
		btn_norm.border_width_top = bw
		btn_norm.border_width_right = bw
		btn_norm.border_width_bottom = bw
		btn_norm.shadow_color = Color(0.07, 0.08, 0.14, 0.85) if is_dusk else Color(0, 0, 0, 0.75)
		btn_norm.shadow_size = 2 if is_dusk else 4
		btn_norm.shadow_offset = Vector2(0, 3) if is_dusk else Vector2(2, 3)
	var btn_hov := rth.get_stylebox("hover", "Button") as StyleBoxFlat
	if btn_hov:
		btn_hov.bg_color = surface.lightened(0.08) if is_dusk else acc.lerp(Color(0.05, 0.08, 0.14), 0.55)
		btn_hov.border_color = pri
		btn_hov.set_corner_radius_all(rad)
		btn_hov.border_width_left = bw
		btn_hov.border_width_top = bw
		btn_hov.border_width_right = bw
		btn_hov.border_width_bottom = bw
	var btn_prs := rth.get_stylebox("pressed", "Button") as StyleBoxFlat
	if btn_prs:
		btn_prs.bg_color = surface.lerp(pri, 0.18) if is_dusk else acc.lerp(Color(0.08, 0.12, 0.2), 0.35)
		btn_prs.border_color = pri.lightened(0.18)
		btn_prs.set_corner_radius_all(rad)
		btn_prs.border_width_left = bw
		btn_prs.border_width_top = bw
		btn_prs.border_width_right = bw
		btn_prs.border_width_bottom = bw
	var btn_foc := rth.get_stylebox("focus", "Button") as StyleBoxFlat
	if btn_foc:
		btn_foc.border_color = pri
		btn_foc.set_corner_radius_all(rad)
	var ed_norm := rth.get_stylebox("normal", "LineEdit") as StyleBoxFlat
	if ed_norm:
		ed_norm.bg_color = bg.darkened(0.18) if is_dusk else bg.darkened(0.45)
		ed_norm.border_color = acc.lerp(Color(0.32, 0.31, 0.44), 0.45) if is_dusk else acc
		ed_norm.set_corner_radius_all(rad)
	var ed_foc := rth.get_stylebox("focus", "LineEdit") as StyleBoxFlat
	if ed_foc:
		ed_foc.border_color = pri
		ed_foc.set_corner_radius_all(rad)
	var sl_grab := rth.get_stylebox("grabber_area", "HSlider") as StyleBoxFlat
	if sl_grab:
		sl_grab.bg_color = acc
	var sl_hi := rth.get_stylebox("grabber_area_highlight", "HSlider") as StyleBoxFlat
	if sl_hi:
		sl_hi.bg_color = pri
	var pb_fill := rth.get_stylebox("fill", "ProgressBar") as StyleBoxFlat
	if pb_fill:
		pb_fill.bg_color = pri
		pb_fill.set_corner_radius_all(mini(rad, 4))
	var pnl := rth.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	if pnl:
		pnl.bg_color = surface if is_dusk else bg.lerp(Color(0.03, 0.05, 0.1), 0.45)
		pnl.border_color = Color(0.29, 0.28, 0.40, 0.92) if is_dusk else acc.lerp(Color.WHITE, 0.15)
		pnl.set_corner_radius_all(rad)
		pnl.border_width_left = bw
		pnl.border_width_top = bw
		pnl.border_width_right = bw
		pnl.border_width_bottom = bw
		pnl.shadow_color = Color(0.06, 0.07, 0.13, 0.65) if is_dusk else Color(0, 0, 0, 0.65)
		pnl.shadow_size = 2 if is_dusk else 6

