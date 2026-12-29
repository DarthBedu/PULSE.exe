@tool
extends Control
class_name GridTilePreview

## Isometric custom-drawn preview of a Tensor Grid bonus or hazard tile.

@export var tile_id: String = "heal":
	set(value):
		tile_id = value
		queue_redraw()

@export var rim_color: Color = Color(0.25, 1.0, 0.55):
	set(value):
		rim_color = value
		queue_redraw()

@export var bg_color: Color = Color(0.08, 0.36, 0.22):
	set(value):
		bg_color = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(tile_def: Dictionary, p_size: Vector2 = Vector2.ZERO) -> void:
	tile_id = str(tile_def.get("id", "heal"))
	rim_color = tile_def.get("color", Color.CYAN)
	bg_color = tile_def.get("bg", Color(0.1, 0.15, 0.25))
	if p_size != Vector2.ZERO:
		custom_minimum_size = p_size
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return
	var cx := w * 0.5
	var cy := h * 0.54
	var hw := w * 0.42
	var hh := h * 0.32

	var pts := PackedVector2Array([
		Vector2(cx, cy - hh),
		Vector2(cx + hw, cy),
		Vector2(cx, cy + hh),
		Vector2(cx - hw, cy)
	])
	draw_colored_polygon(pts, bg_color)

	var depth := h * 0.12
	var side_l := PackedVector2Array([
		Vector2(cx - hw, cy),
		Vector2(cx, cy + hh),
		Vector2(cx, cy + hh + depth),
		Vector2(cx - hw, cy + depth)
	])
	var side_r := PackedVector2Array([
		Vector2(cx, cy + hh),
		Vector2(cx + hw, cy),
		Vector2(cx + hw, cy + depth),
		Vector2(cx, cy + hh + depth)
	])
	draw_colored_polygon(side_l, bg_color.darkened(0.45))
	draw_colored_polygon(side_r, bg_color.darkened(0.60))
	for i in range(4):
		draw_line(pts[i], pts[(i + 1) % 4], rim_color, 2.5, true)

	match tile_id:
		"heal":
			var arm := minf(hw, hh) * 0.55
			var thick := arm * 0.38
			draw_rect(Rect2(cx - arm, cy - thick * 0.5, arm * 2.0, thick), rim_color)
			draw_rect(Rect2(cx - thick * 0.5, cy - arm, thick, arm * 2.0), rim_color)
		"overclock":
			var bolt := PackedVector2Array([
				Vector2(cx + 4, cy - hh * 0.65),
				Vector2(cx - 8, cy + 2),
				Vector2(cx + 1, cy + 2),
				Vector2(cx - 4, cy + hh * 0.65),
				Vector2(cx + 9, cy - 2),
				Vector2(cx, cy - 2)
			])
			draw_colored_polygon(bolt, rim_color)
		"high":
			var top_pts := PackedVector2Array([
				Vector2(cx, cy - hh * 0.75 - 8),
				Vector2(cx + hw * 0.6, cy - 8),
				Vector2(cx, cy + hh * 0.45 - 8),
				Vector2(cx - hw * 0.6, cy - 8)
			])
			draw_colored_polygon(top_pts, rim_color.lightened(0.15))
		"cover":
			draw_rect(Rect2(cx - hw * 0.35, cy - hh * 0.65, hw * 0.7, hh * 0.9), rim_color)
			draw_rect(Rect2(cx - hw * 0.2, cy - hh * 0.45, hw * 0.16, hh * 0.22), Color(0.05, 0.1, 0.2))
			draw_rect(Rect2(cx + hw * 0.05, cy - hh * 0.45, hw * 0.16, hh * 0.22), Color(0.05, 0.1, 0.2))
		"cracked":
			draw_line(Vector2(cx - hw * 0.5, cy - hh * 0.2), Vector2(cx, cy + 2), rim_color, 2.2)
			draw_line(Vector2(cx, cy + 2), Vector2(cx + hw * 0.45, cy - hh * 0.3), rim_color, 2.2)
			draw_line(Vector2(cx, cy + 2), Vector2(cx + hw * 0.15, cy + hh * 0.55), rim_color, 2.2)
		"spike":
			for ox in [-hw * 0.32, 0.0, hw * 0.32]:
				var sp := PackedVector2Array([
					Vector2(cx + ox - 6, cy + 5),
					Vector2(cx + ox, cy - hh * 0.55),
					Vector2(cx + ox + 6, cy + 5)
				])
				draw_colored_polygon(sp, rim_color)
		"poison":
			draw_circle(Vector2(cx - 8, cy + 2), 6.0, rim_color)
			draw_circle(Vector2(cx + 8, cy - 3), 4.5, rim_color.lightened(0.2))
			draw_circle(Vector2(cx + 2, cy + 7), 3.5, rim_color)
		"lava":
			draw_circle(Vector2(cx, cy), minf(hw, hh) * 0.42, rim_color)
			draw_circle(Vector2(cx - 5, cy - 2), minf(hw, hh) * 0.18, Color(1.0, 0.9, 0.3))
		"ice":
			var r := minf(hw, hh) * 0.52
			draw_line(Vector2(cx - r, cy), Vector2(cx + r, cy), rim_color, 2.5)
			draw_line(Vector2(cx, cy - r), Vector2(cx, cy + r), rim_color, 2.5)
			draw_line(Vector2(cx - r * 0.7, cy - r * 0.7), Vector2(cx + r * 0.7, cy + r * 0.7), rim_color, 2.0)
