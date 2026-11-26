class_name ParryReticle
extends Control
## Round reticle that follows the agent during battle.
## - A ring closes in while an attack is coming. When it reaches the green target circle, PARRY NOW.
## - A cyan arc shows the time left.
## - A short tip (if tips are on in Settings) sits just below it.
## Replaces the old PARRY NOW banner card.

const R_MIN := 34.0
const R_MAX := 108.0

var mode: int = 0                  # 0 hidden, 1 incoming, 2 parry window
var progress: float = 0.0          # time_left / max_time (1 = just started, 0 = impact)
var zone_ratio: float = 0.3        # where the parry window starts on that scale
var hint: String = ""
var _tip: String = ""
var _tip_t: float = 0.0
var _flash_t: float = 0.0
var _pulse: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20
	set_process(true)

func set_threat(active: bool, in_window: bool, prog: float, zone: float, tip: String) -> void:
	mode = 0 if not active else (2 if in_window else 1)
	progress = clampf(prog, 0.0, 1.0)
	zone_ratio = clampf(zone, 0.14, 0.88)
	hint = tip if Global.battle_tips_enabled else ""
	queue_redraw()

func flash_success() -> void:
	_flash_t = 0.65
	mode = 0
	queue_redraw()

func show_tip(text: String, secs: float = 2.4) -> void:
	if not Global.battle_tips_enabled:
		return
	_tip = text
	_tip_t = secs
	queue_redraw()

func clear_all() -> void:
	mode = 0
	_tip_t = 0.0
	_flash_t = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	_pulse += delta
	var dirty := mode != 0
	if _tip_t > 0.0:
		_tip_t = maxf(0.0, _tip_t - delta)
		dirty = true
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
		dirty = true
	if dirty:
		queue_redraw()

func _font() -> Font:
	return Global.font_tech if Global.font_tech else ThemeDB.fallback_font

func _text_centered(txt: String, y: float, size: int, col: Color) -> void:
	var f := _font()
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(-w * 0.5, y)
	var gx := global_position.x
	var vw := get_viewport_rect().size.x
	p.x = clampf(p.x, 14.0 - gx, vw - 14.0 - gx - w)   # keep long tips on screen
	draw_string_outline(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(0.01, 0.03, 0.08, 0.95))
	draw_string(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _draw() -> void:
	var tip_y := R_MAX + 40.0
	if mode != 0:
		var zone_r := lerpf(R_MIN, R_MAX, zone_ratio)
		var ring_r := lerpf(R_MIN, R_MAX, progress)
		var beat := 0.5 + 0.5 * sin(_pulse * 22.0)
		if mode == 2:
			var g := Color(0.35, 1.0, 0.58)
			draw_circle(Vector2.ZERO, zone_r, Color(g.r, g.g, g.b, 0.04 + beat * 0.05))   # light fill so the hero stays visible
			draw_arc(Vector2.ZERO, zone_r, 0.0, TAU, 72, Color(g.r, g.g, g.b, 0.98), 8.0, true)
			draw_arc(Vector2.ZERO, maxf(R_MIN * 0.6, ring_r), 0.0, TAU, 72, Color(1, 1, 1, 0.95), 5.0, true)
			# no PARRY! text here: the hero ring + bottom bar already say it
		else:
			var warm := Color(1.0, 0.40, 0.22).lerp(Color(1.0, 0.85, 0.25), 1.0 - progress)
			draw_arc(Vector2.ZERO, zone_r, 0.0, TAU, 72, Color(0.35, 1.0, 0.58, 0.55), 4.0, true)
			draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 72, Color(warm.r, warm.g, warm.b, 0.95), 5.0, true)
			_text_centered("!", 12.0, 30, Color(1.0, 0.82, 0.4, 0.9))
		# time-left arc around the outside
		var a0 := -PI * 0.5
		draw_arc(Vector2.ZERO, R_MAX + 10.0, a0, a0 + TAU * progress, 64, Color(0.2, 0.9, 1.0, 0.95), 6.0, true)
		# crosshair ticks
		for i in 4:
			var d := Vector2.RIGHT.rotated(i * PI * 0.5)
			draw_line(d * (R_MIN * 0.45), d * (R_MIN * 0.8), Color(1, 1, 1, 0.7), 3.0)
	if _flash_t > 0.0:
		var k := 1.0 - _flash_t / 0.65
		draw_arc(Vector2.ZERO, lerpf(R_MIN, R_MAX * 1.2, k), 0.0, TAU, 72, Color(0.4, 1.0, 0.7, 1.0 - k), 8.0, true)
		_text_centered("PARRY +25%", -R_MAX - 6.0 - k * 26.0, 28, Color(0.6, 1.0, 0.8, 1.0 - k * 0.7))
	var shown_tip := hint if (mode != 0 and hint != "") else ""
	if shown_tip == "" and _tip_t > 0.0:
		shown_tip = _tip
	if shown_tip != "":
		var a := 1.0 if (mode != 0 or _tip_t > 0.5) else (_tip_t / 0.5)
		_text_centered(shown_tip, tip_y, 22, Color(1.0, 0.92, 0.5, a))
