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
	return SHAPES.get(id, SHAPES["neo_pet"])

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
	tb.see_through = (state == "panel")
	c.add_theme_stylebox_override(state, tb)


class Themed extends StyleBox:
	var src: StyleBoxFlat
	var shape: Dictionary = {}
	var see_through: bool = false
	var _flat: StyleBoxFlat = StyleBoxFlat.new()

	func _bg() -> Color:
		var c: Color = src.bg_color
		if see_through and c.a > 0.62:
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
		var pts: PackedVector2Array = _poly(rect)
		if shadow_col.a > 0.01:
			var sp := PackedVector2Array()
			for p in pts:
				sp.append(p + off)
			RenderingServer.canvas_item_add_polygon(ci, sp, PackedColorArray([shadow_col]))
		if shape.has("glow"):
			var gc: Color = shape["glow"]
			var closed_g: PackedVector2Array = pts.duplicate()
			closed_g.append(pts[0])
			for i in range(3):
				gc.a = 0.16 - float(i) * 0.04
				RenderingServer.canvas_item_add_polyline(ci, closed_g, PackedColorArray([gc]), bw + 3.0 + float(i) * 3.0, true)
		RenderingServer.canvas_item_add_polygon(ci, pts, PackedColorArray([_bg()]))
		if bw > 0.0:
			var closed: PackedVector2Array = pts.duplicate()
			closed.append(pts[0])
			RenderingServer.canvas_item_add_polyline(ci, closed, PackedColorArray([_border_col()]), bw, true)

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
