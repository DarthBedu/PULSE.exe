class_name UiFloor

## Minimum readable text and minimum touch size for every screen (phone: 480x854 units, 1 unit is about 0.86 dp).
##   Text:    labels 13, button text 14, nothing smaller.
##   Buttons: at least MIN_TARGET tall (and wide, for short icon buttons); also line edits, option lists and sliders.
##   Close:   one style everywhere: a lone cross is a 52x52 icon button, a worded one reads "X CLOSE".
## Applied once to the whole tree at start and to every control that is added later (see main_controller.gd).
## Skip a node (and its children) with node.set_meta("ui_floor_skip", true).
## Keep the text floor but not the size floor with "ui_floor_skip_size" (the battle HUD does this: its layout is hand tuned).

const MIN_FONT: int = 13
const MIN_BUTTON_FONT: int = 14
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
	# --- text size
	if c is RichTextLabel:
		var rs: int = c.get_theme_font_size("normal_font_size")
		if rs > 0 and rs < MIN_FONT:
			c.add_theme_font_size_override("normal_font_size", MIN_FONT)
	elif c is Label or c is BaseButton or c is LineEdit or c is TextEdit:
		var floor_px: int = MIN_BUTTON_FONT if c is BaseButton else MIN_FONT
		var fs: int = c.get_theme_font_size("font_size")
		if fs > 0 and fs < floor_px:
			c.add_theme_font_size_override("font_size", floor_px)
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
