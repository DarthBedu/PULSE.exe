extends Control
class_name NetMapBackdrop

## Warm Dusk Tokyo two-sector arcology transit schematic backdrop for NetTab's MapView.

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")

var _time: float = 0.0

func _process(delta: float) -> void:
	if Global.battery_saver or not is_visible_in_tree():
		return
	_time += delta
	queue_redraw()

func _draw() -> void:
	var split_y: float = size.y * 0.48

	# Top 48%: Old Net (Deep Twilight Violet)
	draw_rect(Rect2(0.0, 0.0, size.x, split_y), Color("#171329"))
	draw_rect(Rect2(0.0, split_y * 0.50, size.x, split_y * 0.50), Color(0.145, 0.112, 0.245, 0.52))

	# Bottom 52%: Net 2.0 (Warm Dusk Slate-Plum)
	draw_rect(Rect2(0.0, split_y, size.x, size.y - split_y), Color("#1F1B29"))
	draw_rect(Rect2(0.0, split_y, size.x, (size.y - split_y) * 0.45), Color(0.165, 0.14, 0.215, 0.48))

	# Subtle horizontal latitude hairlines (clean, non-scrolling schematic grid)
	var lat_step: float = 52.0
	var ly: float = lat_step
	while ly < size.y:
		var lc: Color = Color(0.62, 0.48, 0.80, 0.06) if ly < split_y else Color(0.84, 0.72, 0.56, 0.055)
		draw_line(Vector2(18.0, ly), Vector2(size.x - 18.0, ly), lc, 1.0)
		ly += lat_step

	# Quiet radial rings anchored around Net 2.0 Home Base hub
	var hub := Vector2(size.x * 0.5, size.y * 0.72)
	for rad in [104.0, 162.0, 224.0]:
		draw_arc(hub, rad, 0.0, TAU, 64, Color(0.85, 0.68, 0.42, 0.075), 1.0)

	# Slow understated amber radar pulse centered on Home Base
	var pulse_t: float = fmod(_time * 0.22, 1.0)
	var pulse_r: float = 56.0 + pulse_t * 170.0
	var pulse_a: float = (1.0 - pulse_t) * 0.14
	draw_arc(hub, pulse_r, 0.0, TAU, 56, Color(1.0, 0.80, 0.44, pulse_a), 1.5)

	# Clean dashed Quarantine Firewall boundary band at split_y
	var fw_pulse: float = 0.76 + 0.24 * sin(_time * 2.6)
	var dash_w: float = 14.0
	var gap_w: float = 9.0
	var dx: float = 0.0
	while dx < size.x:
		var x_end: float = minf(size.x, dx + dash_w)
		draw_line(Vector2(dx, split_y), Vector2(x_end, split_y), Color(0.79, 0.24, 0.34, 0.36 * fw_pulse), 6.0)
		draw_line(Vector2(dx, split_y), Vector2(x_end, split_y), Color(0.85, 0.60, 0.28, 0.86 * fw_pulse), 1.8)
		dx += dash_w + gap_w

	# Muted sector labels
	draw_string(FONT_MONO, Vector2(18.0, 102.0), "OLD NET // SEVERED 2037", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.68, 0.56, 0.86, 0.55))
	draw_string(FONT_MONO, Vector2(18.0, size.y - 24.0), "NET 2.0 // AIR-GAPPED ARCOLOGY", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.84, 0.70, 0.50, 0.52))
	draw_string(FONT_MONO, Vector2(size.x - 166.0, split_y - 10.0), "QUARANTINE FIREWALL", HORIZONTAL_ALIGNMENT_RIGHT, 148.0, 10, Color(0.92, 0.66, 0.38, 0.72))
