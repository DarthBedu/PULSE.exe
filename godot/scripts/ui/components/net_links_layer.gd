extends Control
class_name NetLinksLayer

## Draws Tokyo-transit-style double-track active links with junction rings
## and clean dashed severed/locked routes between MapView nodes.

var _links: Array[Dictionary] = []
var _time: float = 0.0

func set_links(links: Array[Dictionary]) -> void:
	_links = links
	queue_redraw()

func _process(delta: float) -> void:
	if Global.battery_saver or not is_visible_in_tree() or _links.is_empty():
		return
	_time += delta
	queue_redraw()

func _build_pcb_points(from_pt: Vector2, to_pt: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(from_pt)
	if absf(to_pt.x - from_pt.x) > 8.0 and absf(to_pt.y - from_pt.y) > 8.0:
		var mid_y := (from_pt.y + to_pt.y) * 0.5
		pts.append(Vector2(from_pt.x, mid_y))
		pts.append(Vector2(to_pt.x, mid_y))
	pts.append(to_pt)
	return pts

func _draw_dashed_polyline(pts: PackedVector2Array, col: Color, width: float, dash_len: float = 8.0, gap_len: float = 7.0) -> void:
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg_vec: Vector2 = b - a
		var seg_len: float = seg_vec.length()
		if seg_len < 0.01:
			continue
		var dir: Vector2 = seg_vec / seg_len
		var cursor: float = 0.0
		while cursor < seg_len:
			var end_d: float = minf(seg_len, cursor + dash_len)
			draw_line(a + dir * cursor, a + dir * end_d, col, width)
			cursor += dash_len + gap_len

func _sample_polyline(pts: PackedVector2Array, t: float) -> Vector2:
	if pts.size() < 2:
		return Vector2.ZERO
	var total := 0.0
	var seg_lens: Array[float] = []
	for i in range(pts.size() - 1):
		var l := pts[i].distance_to(pts[i + 1])
		seg_lens.append(l)
		total += l
	if total < 0.001:
		return pts[0]
	var target := clampf(t, 0.0, 1.0) * total
	var acc := 0.0
	for i in range(seg_lens.size()):
		var l := seg_lens[i]
		if acc + l >= target or i == seg_lens.size() - 1:
			var local_t := (target - acc) / maxf(0.001, l)
			return pts[i].lerp(pts[i + 1], local_t)
		acc += l
	return pts[pts.size() - 1]

func _draw() -> void:
	for lk in _links:
		var from_pt: Vector2 = lk.get("from", Vector2.ZERO)
		var to_pt: Vector2 = lk.get("to", Vector2.ZERO)
		var col: Color = lk.get("color", Color("#D99338"))
		var active: bool = bool(lk.get("active", false))

		var pts := _build_pcb_points(from_pt, to_pt)
		if active:
			# Double-line transit track casing + inner line
			draw_polyline(pts, Color(0.06, 0.06, 0.10, 0.85), 8.0)
			draw_polyline(pts, Color(col.r, col.g, col.b, 0.28), 6.0)
			draw_polyline(pts, Color(col.r, col.g, col.b, 0.90), 2.2)

			if pts.size() > 2:
				for i in range(1, pts.size() - 1):
					draw_circle(pts[i], 4.8, Color(0.09, 0.09, 0.14, 1.0))
					draw_arc(pts[i], 4.8, 0.0, TAU, 20, Color(col.r, col.g, col.b, 0.92), 1.6)

			for p_idx in 2:
				var t := fmod(_time * 0.36 + float(p_idx) * 0.5, 1.0)
				var pt := _sample_polyline(pts, t)
				draw_circle(pt, 4.4, Color(col.r, col.g, col.b, 0.38))
				draw_circle(pt, 2.0, Color(1.0, 0.95, 0.82, 0.96))
		else:
			# Severed / locked dashed transit route
			var dash_col := Color(0.46, 0.44, 0.56, 0.58)
			_draw_dashed_polyline(pts, dash_col, 2.0, 8.0, 7.0)
			if pts.size() > 2:
				for i in range(1, pts.size() - 1):
					draw_circle(pts[i], 3.5, Color(0.11, 0.10, 0.16, 1.0))
					draw_arc(pts[i], 3.5, 0.0, TAU, 16, dash_col, 1.2)
