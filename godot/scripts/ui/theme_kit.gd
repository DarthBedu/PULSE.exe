extends RefCounted
class_name ThemeKit

## Shape layer for the 8 PULSE styles (see office/stylized-theme-mockup.html).
## Colours already come from Global.THEMES. This adds the SHAPES: slanted panels, cut corners,
## hard drop shadows, neon glow and double borders.
##
## Use: ThemeKit.apply_tree(some_node) after a theme change (screens call it from their _apply_theme).
## It swaps every Panel / PanelContainer / Button StyleBoxFlat for a themed one that keeps pointing at the
## original box, so code that later changes colours on the original box still works.
## Skip a node with node.set_meta("tk_skip", true).

const ALIASES: Dictionary = {
	"cyan": "neo_pet",
	"crimson": "eva_mecha",
	"undernet": "synthwave",
	"gold": "hyper_pop",
}

## kind: "skew" (slanted parallelogram), "chamfer" (cut corners top-right + bottom-left), "flat" (rounded / square)
const SHAPES: Dictionary = {
	"warm_dusk": {"kind": "chamfer", "chamfer": 8.0, "border": 1.5, "border_alpha": 0.88,
		"panel_alpha": 0.95, "corner_ticks": true, "keycap_buttons": true,
		"shadow": Color(0.082, 0.090, 0.165, 0.95), "shadow_off": Vector2(0, 3)},
	"hyper_pop": {"kind": "skew", "skew": 0.08, "border": 2.5,
		"shadow": Color(0, 0, 0, 1), "shadow_off": Vector2(4, 4)},
	"acid_rave": {"kind": "skew", "skew": 0.09, "border": 2.5,
		"shadow": Color(0.83, 0.0, 1.0, 1), "shadow_off": Vector2(4, 4)},
	"synthwave": {"kind": "skew", "skew": 0.05, "border": 2.0,
		"shadow": Color(0.0, 0.94, 1.0, 1), "shadow_off": Vector2(3, 3),
		"glow": Color(1.0, 0.0, 0.5, 1)},
	"neo_pet": {"kind": "flat", "radius": 12, "border": 2.0,
		"shadow": Color(0.016, 0.035, 0.07, 1), "shadow_off": Vector2(0, 4)},
	"tactical_rig": {"kind": "chamfer", "chamfer": 12.0, "border": 1.5, "border_alpha": 0.7},
	"eva_mecha": {"kind": "chamfer", "chamfer": 14.0, "border": 2.0,
		"glow": Color(1.0, 0.231, 0.0, 1)},
	"one_bit": {"kind": "flat", "radius": 0, "border": 2.0,
		"shadow": Color(0, 0, 0, 1), "shadow_off": Vector2(4, 4)},
	"void_archive": {"kind": "flat", "radius": 2, "border": 1.5, "double": true},
}

static func shape_for(theme_id: String) -> Dictionary:
	var id: String = ALIASES.get(theme_id, theme_id)
	return SHAPES.get(id, SHAPES["warm_dusk"])

## Walks `root` and gives every panel and button the shape of the current theme.
static func apply_tree(root: Node) -> void:
	if root == null or not is_instance_valid(root):
		return
	var shape: Dictionary = shape_for(Global.theme_id)
	_walk(root, shape)

## Screens that read a node's stylebox to recolour it should pass it through here first,
## so they get the plain StyleBoxFlat back instead of the shaped wrapper.
static func unwrap(sb: StyleBox) -> StyleBox:
	if sb is Themed:
		return (sb as Themed).src
	return sb

## Restyles one node (used for nodes that appear after the theme was applied).
static func apply_node(n: Node) -> void:
	if n == null or not is_instance_valid(n) or not n.is_inside_tree():
		return
	_apply_one(n, shape_for(Global.theme_id))

static func _apply_one(n: Node, shape: Dictionary) -> void:
	if n is Control and not n.has_meta("tk_skip"):
		var c := n as Control
		if c is Button:
			for st in ["normal", "hover", "pressed", "disabled"]:
				_wrap(c, st, shape)
		elif c is Panel or c is PanelContainer:
			_wrap(c, "panel", shape)

static func _walk(n: Node, shape: Dictionary) -> void:
	_apply_one(n, shape)
	for ch in n.get_children():
		_walk(ch, shape)

static func _is_modal_opaque(c: Control) -> bool:
	var n: Node = c
	for _i in range(5):
		if n == null:
			break
		if n.has_meta("modal_opaque"):
			return true
		n = n.get_parent()
	return false

static func _wrap(c: Control, state: String, shape: Dictionary) -> void:
	var cur: StyleBox = c.get_theme_stylebox(state)
	var src: StyleBoxFlat = null
	if cur is Themed:
		src = (cur as Themed).src
	elif cur is StyleBoxFlat:
		src = cur as StyleBoxFlat
	if src == null:
		return
	# Fully transparent boxes with no border are layout helpers, leave them alone.
	if src.bg_color.a < 0.02 and src.border_width_left == 0 and src.border_width_top == 0:
		return
	var tb := Themed.new()
	tb.setup(src, shape)
	tb.is_button = (c is Button)
	tb.btn_state = state
	var is_modal: bool = (state == "panel") and _is_modal_opaque(c)
	tb.opaque_modal = is_modal
	tb.see_through = (state == "panel") and not is_modal
	c.add_theme_stylebox_override(state, tb)


class Themed extends StyleBox:
	var src: StyleBoxFlat
	var shape: Dictionary = {}
	var see_through: bool = false
	var opaque_modal: bool = false
	var is_button: bool = false
	var btn_state: String = "normal"
	var _flat: StyleBoxFlat = StyleBoxFlat.new()

	func _bg() -> Color:
		var c: Color = src.bg_color
		if opaque_modal:
			c.a = maxf(c.a, 0.96)
		elif see_through:
			if shape.has("panel_alpha"):
				c.a = maxf(c.a, float(shape["panel_alpha"]))
			elif c.a > 0.62:
				c.a = 0.62  # let the animated menu background show
		return c

	func setup(source: StyleBoxFlat, sh: Dictionary) -> void:
		src = source
		shape = sh
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			set_content_margin(side, src.get_margin(side))
		if not src.changed.is_connected(emit_changed):
			src.changed.connect(emit_changed)

	func _border_w() -> float:
		var has_border: bool = src.border_width_left > 0 or src.border_width_top > 0 or src.border_width_right > 0 or src.border_width_bottom > 0
		if not has_border:
			return 0.0
		return float(shape.get("border", maxi(src.border_width_left, 1)))

	func _border_col() -> Color:
		var col: Color = src.border_color
		col.a *= float(shape.get("border_alpha", 1.0))
		return col

	func _poly(r: Rect2) -> PackedVector2Array:
		var x: float = r.position.x
		var y: float = r.position.y
		var w: float = r.size.x
		var h: float = r.size.y
		var kind: String = str(shape.get("kind", "flat"))
		if kind == "skew":
			var s: float = clampf(h * float(shape.get("skew", 0.08)), 0.0, w * 0.25)
			return PackedVector2Array([Vector2(x + s, y), Vector2(x + w, y), Vector2(x + w - s, y + h), Vector2(x, y + h)])
		var c: float = minf(float(shape.get("chamfer", 12.0)), minf(w, h) * 0.33)
		return PackedVector2Array([
			Vector2(x, y), Vector2(x + w - c, y), Vector2(x + w, y + c),
			Vector2(x + w, y + h), Vector2(x + c, y + h), Vector2(x, y + h - c)])

	func _draw(ci: RID, rect: Rect2) -> void:
		if src == null:
			return
		var kind: String = str(shape.get("kind", "flat"))
		var bw: float = _border_w()
		var shadow_col: Color = shape.get("shadow", Color(0, 0, 0, 0))
		var off: Vector2 = shape.get("shadow_off", Vector2.ZERO)
		if kind == "flat":
			_draw_flat(ci, rect, bw, shadow_col, off)
			return
		var use_keycap: bool = is_button and bool(shape.get("keycap_buttons", false))
		var draw_rect: Rect2 = rect
		var draw_off: Vector2 = off
		if use_keycap:
			if btn_state == "pressed":
				draw_rect.position.y += 2.0
				draw_off = Vector2(0.0, 1.0)
			else:
				draw_off = Vector2(0.0, 3.0)
		elif not is_button and shadow_col.a > 0.01:
			draw_off = Vector2(0.0, minf(off.y, 2.0))
		var pts: PackedVector2Array = _poly(draw_rect)
		if shadow_col.a > 0.01:
			var sp := PackedVector2Array()
			for p in pts:
				sp.append(p + draw_off)
			RenderingServer.canvas_item_add_polygon(ci, sp, PackedColorArray([shadow_col]))
		if shape.has("glow"):
			var gc: Color = shape["glow"]
			var closed_g: PackedVector2Array = pts.duplicate()
			closed_g.append(pts[0])
			for i in range(3):
				gc.a = 0.16 - float(i) * 0.04
				RenderingServer.canvas_item_add_polyline(ci, closed_g, PackedColorArray([gc]), bw + 3.0 + float(i) * 3.0, true)
		RenderingServer.canvas_item_add_polygon(ci, pts, PackedColorArray([_bg()]))
		if use_keycap and btn_state != "pressed" and btn_state != "disabled" and draw_rect.size.x > 24.0:
			var ch: float = minf(float(shape.get("chamfer", 8.0)), minf(draw_rect.size.x, draw_rect.size.y) * 0.33)
			var hl_y: float = draw_rect.position.y + 2.0
			var hl_a: Vector2 = Vector2(draw_rect.position.x + 3.0, hl_y)
			var hl_b: Vector2 = Vector2(draw_rect.end.x - ch - 2.0, hl_y)
			if hl_b.x > hl_a.x + 4.0:
				RenderingServer.canvas_item_add_line(ci, hl_a, hl_b, Color(1.0, 0.95, 0.88, 0.16), 1.0, true)
		if bw > 0.0:
			var bc: Color = _border_col()
			var closed: PackedVector2Array = pts.duplicate()
			closed.append(pts[0])
			RenderingServer.canvas_item_add_polyline(ci, closed, PackedColorArray([bc]), bw, true)
			if not is_button and bool(shape.get("corner_ticks", false)) and rect.size.x >= 80.0 and rect.size.y >= 44.0:
				var tick_col: Color = Color(bc.r, bc.g, bc.b, bc.a * 0.68)
				var tl: Vector2 = rect.position + Vector2(3.0, 3.0)
				RenderingServer.canvas_item_add_line(ci, tl, tl + Vector2(7.0, 0.0), tick_col, 1.5, false)
				RenderingServer.canvas_item_add_line(ci, tl, tl + Vector2(0.0, 7.0), tick_col, 1.5, false)

	func _draw_flat(ci: RID, rect: Rect2, bw: float, shadow_col: Color, off: Vector2) -> void:
		var f := _flat
		f.bg_color = _bg()
		var wi: int = int(round(bw))
		f.set_border_width_all(wi)
		f.border_color = _border_col()
		f.set_corner_radius_all(int(shape.get("radius", 4)))
		if shadow_col.a > 0.01:
			f.shadow_color = shadow_col
			f.shadow_size = 1
			f.shadow_offset = off
		else:
			f.shadow_size = 0
		f.draw(ci, rect)
		if shape.get("double", false) and bw > 0.0:
			var inner := _flat_inner(rect.grow(-4.0))
			inner.draw(ci, rect.grow(-4.0))

	var _inner: StyleBoxFlat = null
	func _flat_inner(_r: Rect2) -> StyleBoxFlat:
		if _inner == null:
			_inner = StyleBoxFlat.new()
			_inner.bg_color = Color(0, 0, 0, 0)
			_inner.set_border_width_all(1)
		_inner.border_color = Color(src.border_color.r, src.border_color.g, src.border_color.b, 0.55)
		_inner.set_corner_radius_all(1)
		return _inner
