class_name UiFloor

## Minimum readable text and minimum touch size for every screen (phone: 480x854 units, 1 unit is about 0.86 dp).
##   Text:    labels 13, button text 14, nothing smaller.
##   Buttons: at least MIN_TARGET tall (and wide, for short icon buttons); also line edits, option lists and sliders.
##   Close:   one style everywhere: a lone cross is a 52x52 icon button, a worded one reads "X CLOSE".
## Applied once to the whole tree at start and to every control that is added later (see main_controller.gd).
## Skip a node (and its children) with node.set_meta("ui_floor_skip", true).
## Keep the text floor but not the size floor with "ui_floor_skip_size" (the battle HUD does this: its layout is hand tuned).

const MIN_FONT: int = TypeScale.CAPTION          # 13 (see type_scale.gd)
const MIN_BUTTON_FONT: int = TypeScale.LABEL     # 14
const MIN_TARGET: float = 52.0
const SHORT_TEXT: int = 6
const CLOSE_WIDE: float = 128.0
# U+2715 .. U+2718 (heavy crosses) and U+00D7 (multiplication sign)
const CLOSE_GLYPHS: Array[int] = [0x2715, 0x2716, 0x2717, 0x2718, 0x00D7]

static func _has_meta_up(n: Node, key: String) -> bool:
	var cur: Node = n
	while cur != null:
		if cur.has_meta(key):
			return true
		cur = cur.get_parent()
	return false

static func _inside_scroll(n: Node) -> bool:
	var cur: Node = n.get_parent()
	while cur != null:
		if cur is ScrollContainer:
			return true
		cur = cur.get_parent()
	return false

static func _letters(s: String) -> String:
	var out: String = ""
	for i in range(s.length()):
		var ch: String = s[i]
		if (ch >= "A" and ch <= "Z") or (ch >= "a" and ch <= "z"):
			out += ch
	return out.to_lower()

static func apply_tree(root: Node) -> void:
	if root == null:
		return
	apply_node(root)
	for ch in root.get_children():
		apply_tree(ch)

static func apply_node(n: Node) -> void:
	if not is_instance_valid(n) or not (n is Control):
		return
	if _has_meta_up(n, "ui_floor_skip"):
		return
	var c: Control = n as Control
	# --- touch scrolling on Android: ensure ScrollContainers have a drag deadzone
	# and children inside them pass drag events up instead of swallowing them.
	if c is ScrollContainer:
		var sc: ScrollContainer = c as ScrollContainer
		if sc.scroll_deadzone < 16:
			sc.scroll_deadzone = 16
	elif _inside_scroll(c) and not (c is Slider or c is LineEdit or c is TextEdit):
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
	# --- text size (+ optional Large Text comfort scaling)
	var can_scale: bool = (not _has_meta_up(n, "ui_floor_skip_size")) and (not _has_meta_up(n, "ui_floor_skip_scale"))
	var g: Node = n.get_tree().root.get_node_or_null("Global") if (n.is_inside_tree() and n.get_tree() != null) else null
	var large_on: bool = (g != null and bool(g.get("large_text_enabled")))
	var boost: int = 2 if (can_scale and large_on) else 0
	if c is RichTextLabel:
		var base_rfs: int = 0
		if c.has_meta("_uf_base_rfs"):
			base_rfs = int(c.get_meta("_uf_base_rfs"))
		else:
			var rs: int = c.get_theme_font_size("normal_font_size")
			base_rfs = maxi(rs, MIN_FONT) if rs > 0 else 0
			if base_rfs > 0:
				c.set_meta("_uf_base_rfs", base_rfs)
		if base_rfs > 0:
			c.add_theme_font_size_override("normal_font_size", mini(base_rfs + boost, 26))
	elif c is Label or c is BaseButton or c is LineEdit or c is TextEdit:
		var floor_px: int = MIN_BUTTON_FONT if c is BaseButton else MIN_FONT
		var base_fs: int = 0
		if c.has_meta("_uf_base_fs"):
			base_fs = int(c.get_meta("_uf_base_fs"))
		else:
			var fs: int = c.get_theme_font_size("font_size")
			base_fs = maxi(fs, floor_px) if fs > 0 else 0
			if base_fs > 0:
				c.set_meta("_uf_base_fs", base_fs)
		if base_fs > 0:
			c.add_theme_font_size_override("font_size", mini(base_fs + boost, 26))
	# --- touch size
	if _has_meta_up(n, "ui_floor_skip_size"):
		return
	if c is HSlider:
		if c.custom_minimum_size.y < MIN_TARGET:
			c.custom_minimum_size.y = MIN_TARGET
		return
	if c is BaseButton or c is LineEdit or c is OptionButton:
		var want_x: float = c.custom_minimum_size.x
		var want_y: float = maxf(c.custom_minimum_size.y, MIN_TARGET)
		var txt: String = ""
		if c is Button:
			txt = (c as Button).text.strip_edges()
			# Close buttons: one look everywhere.
			if txt.length() >= 1 and txt.length() <= 2 and CLOSE_GLYPHS.has(txt.unicode_at(0)):
				want_x = maxf(want_x, MIN_TARGET)
			elif _letters(txt) == "close":
				var wide_txt: String = String.chr(CLOSE_GLYPHS[0]) + " CLOSE"
				if txt != wide_txt:
					(c as Button).text = wide_txt
				want_x = maxf(want_x, CLOSE_WIDE)
			elif txt.length() <= SHORT_TEXT:
				want_x = maxf(want_x, MIN_TARGET)
		if c.custom_minimum_size.x != want_x or c.custom_minimum_size.y != want_y:
			c.custom_minimum_size = Vector2(want_x, want_y)
