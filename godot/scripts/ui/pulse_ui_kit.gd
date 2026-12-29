extends RefCounted
class_name PulseUiKit

## Reusable Warm Dusk UI helpers (segmented tabs, filter pills, tactile primary CTAs).
## Keeps active/inactive states crisp and high-contrast without muddy `modulate` dimming.

static func _palette() -> Dictionary:
	var th: Dictionary = Global.get_current_theme()
	var bg: Color = th.get("bg", Color(0.118, 0.122, 0.176))
	var surface: Color = th.get("surface", bg.lightened(0.06))
	var ink: Color = th.get("ink", Color(0.106, 0.118, 0.212))
	var text_col: Color = th.get("text", Color(0.929, 0.902, 0.851))
	var muted: Color = th.get("text_muted", Color(0.710, 0.690, 0.765))
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var acc: Color = th.get("accent", Color(0.239, 0.722, 0.690))
	return {
		"bg": bg,
		"surface": surface,
		"ink": ink,
		"text": text_col,
		"muted": muted,
		"primary": pri,
		"accent": acc,
		"rad": int(th.get("corner_radius", 6)),
	}


static func _make_box(bg_col: Color, border_col: Color, rad: int, bw_all: int = 1, bw_bar: int = 0, bar_top: bool = false, pad_x: float = 8.0, pad_y: float = 6.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(bw_all)
	if bw_bar > 0:
		if bar_top:
			sb.border_width_top = bw_bar
		else:
			sb.border_width_bottom = bw_bar
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func style_segmented_tabs(buttons: Array, active_idx: int, accent: Color = Color(0, 0, 0, 0), bar_top: bool = false) -> void:
	var p: Dictionary = _palette()
	var eff_accent: Color = accent if accent.a > 0.01 else (p["primary"] as Color)
	var bg: Color = p["bg"] as Color
	var surface: Color = p["surface"] as Color
	var text_col: Color = p["text"] as Color
	var muted: Color = p["muted"] as Color
	var rad: int = int(p["rad"])

	for i in range(buttons.size()):
		var raw_b = buttons[i]
		if raw_b == null or not is_instance_valid(raw_b) or not (raw_b is Button):
			continue
		var btn: Button = raw_b as Button
		btn.modulate = Color.WHITE
		var is_active: bool = (i == active_idx)
		if is_active:
			var act_bg: Color = surface.lerp(eff_accent, 0.22)
			var act_sb: StyleBoxFlat = _make_box(act_bg, eff_accent, rad, 1, 3, bar_top, 6.0, 5.0)
			var act_hov: StyleBoxFlat = _make_box(act_bg.lightened(0.06), eff_accent.lightened(0.12), rad, 1, 3, bar_top, 6.0, 5.0)
			var act_fc: Color = eff_accent.lerp(text_col, 0.42)
			btn.add_theme_stylebox_override("normal", act_sb)
			btn.add_theme_stylebox_override("hover", act_hov)
			btn.add_theme_stylebox_override("pressed", act_hov)
			btn.add_theme_stylebox_override("focus", act_sb)
			btn.add_theme_color_override("font_color", act_fc)
			btn.add_theme_color_override("font_hover_color", text_col)
			btn.add_theme_color_override("font_pressed_color", text_col)
			btn.add_theme_color_override("font_focus_color", act_fc)
		else:
			var off_bg: Color = bg.darkened(0.08)
			var off_border: Color = Color(0.26, 0.25, 0.36, 0.90)
			var off_sb: StyleBoxFlat = _make_box(off_bg, off_border, rad, 1, 0, bar_top, 6.0, 5.0)
			var off_hov: StyleBoxFlat = _make_box(surface, eff_accent.darkened(0.25), rad, 1, 0, bar_top, 6.0, 5.0)
			btn.add_theme_stylebox_override("normal", off_sb)
			btn.add_theme_stylebox_override("hover", off_hov)
			btn.add_theme_stylebox_override("pressed", off_hov)
			btn.add_theme_stylebox_override("focus", off_sb)
			btn.add_theme_color_override("font_color", muted)
			btn.add_theme_color_override("font_hover_color", text_col)
			btn.add_theme_color_override("font_pressed_color", text_col)
			btn.add_theme_color_override("font_focus_color", muted)


static func style_filter_pills(buttons_by_key: Dictionary, active_key: String, accent: Color = Color(0, 0, 0, 0)) -> void:
	var p: Dictionary = _palette()
	var eff_accent: Color = accent if accent.a > 0.01 else (p["accent"] as Color)
	var bg: Color = p["bg"] as Color
	var surface: Color = p["surface"] as Color
	var ink: Color = p["ink"] as Color
	var text_col: Color = p["text"] as Color
	var muted: Color = p["muted"] as Color
	var rad: int = mini(int(p["rad"]), 8)

	for k in buttons_by_key.keys():
		var raw_b = buttons_by_key[k]
		if raw_b == null or not is_instance_valid(raw_b) or not (raw_b is Button):
			continue
		var btn: Button = raw_b as Button
		btn.modulate = Color.WHITE
		var is_active: bool = (str(k) == active_key)
		if is_active:
			var act_bg: Color = eff_accent.darkened(0.08)
			var act_sb: StyleBoxFlat = _make_box(act_bg, ink.lerp(eff_accent, 0.35), rad, 1, 0, false, 6.0, 4.0)
			btn.add_theme_stylebox_override("normal", act_sb)
			btn.add_theme_stylebox_override("hover", act_sb)
			btn.add_theme_stylebox_override("pressed", act_sb)
			btn.add_theme_stylebox_override("focus", act_sb)
			btn.add_theme_color_override("font_color", ink)
			btn.add_theme_color_override("font_hover_color", ink)
			btn.add_theme_color_override("font_pressed_color", ink)
			btn.add_theme_color_override("font_focus_color", ink)
		else:
			var off_sb: StyleBoxFlat = _make_box(bg.darkened(0.04), Color(0.28, 0.27, 0.38, 0.88), rad, 1, 0, false, 6.0, 4.0)
			var hov_sb: StyleBoxFlat = _make_box(surface, eff_accent.darkened(0.2), rad, 1, 0, false, 6.0, 4.0)
			btn.add_theme_stylebox_override("normal", off_sb)
			btn.add_theme_stylebox_override("hover", hov_sb)
			btn.add_theme_stylebox_override("pressed", hov_sb)
			btn.add_theme_stylebox_override("focus", off_sb)
			btn.add_theme_color_override("font_color", muted)
			btn.add_theme_color_override("font_hover_color", text_col)
			btn.add_theme_color_override("font_pressed_color", text_col)
			btn.add_theme_color_override("font_focus_color", muted)


static func style_primary_cta(btn: Button, accent: Color = Color(0, 0, 0, 0)) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var p: Dictionary = _palette()
	var eff_accent: Color = accent if accent.a > 0.01 else (p["primary"] as Color)
	var ink: Color = p["ink"] as Color
	var rad: int = int(p["rad"])
	var fill_norm: Color = eff_accent.darkened(0.06)
	var fill_hov: Color = eff_accent.lightened(0.08)
	var fill_prs: Color = eff_accent.darkened(0.16)
	var sb_norm: StyleBoxFlat = _make_box(fill_norm, ink, rad, 2, 0, false, 12.0, 8.0)
	var sb_hov: StyleBoxFlat = _make_box(fill_hov, ink, rad, 2, 0, false, 12.0, 8.0)
	var sb_prs: StyleBoxFlat = _make_box(fill_prs, ink, rad, 2, 0, false, 12.0, 8.0)
	btn.modulate = Color.WHITE
	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_hov)
	btn.add_theme_stylebox_override("pressed", sb_prs)
	btn.add_theme_stylebox_override("focus", sb_norm)
	btn.add_theme_color_override("font_color", ink)
	btn.add_theme_color_override("font_hover_color", ink)
	btn.add_theme_color_override("font_pressed_color", ink)
	btn.add_theme_color_override("font_focus_color", ink)


static func style_secondary_btn(btn: Button, border_accent: Color = Color(0, 0, 0, 0)) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var p: Dictionary = _palette()
	var surface: Color = p["surface"] as Color
	var text_col: Color = p["text"] as Color
	var pri: Color = border_accent if border_accent.a > 0.01 else (p["accent"] as Color)
	var rad: int = int(p["rad"])
	var sb_norm: StyleBoxFlat = _make_box(surface, pri.lerp(Color(0.32, 0.30, 0.42), 0.35), rad, 1, 0, false, 10.0, 6.0)
	var sb_hov: StyleBoxFlat = _make_box(surface.lightened(0.08), pri, rad, 2, 0, false, 10.0, 6.0)
	btn.modulate = Color.WHITE
	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_hov)
	btn.add_theme_stylebox_override("pressed", sb_hov)
	btn.add_theme_stylebox_override("focus", sb_norm)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
