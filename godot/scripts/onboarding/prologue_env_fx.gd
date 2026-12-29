extends Control
class_name PrologueEnvFX

## Procedural per-panel environmental VFX for the 6-panel Lore Prologue:
## Panel 0: Rising cyan data motes
## Panel 1: Warm golden light shafts & floating dust motes
## Panel 2: Rising crimson embers & glitch scan tears
## Panel 3: 3D-depth perspective rain + procedural thunder/lightning flashes
## Panel 4: Electric spark bursts & jagged mini-arcs at cable break
## Panel 5: Flickering cyan monitor glow & illuminated dust motes

signal lightning_flash(intensity: float, color: Color, shake_px: float)

var _panel_idx: int = -1
var _active: bool = false
var _time: float = 0.0

# Generic motes / embers / sparks: {x, y, vx, vy, size, alpha, phase, life, max_life}
var _particles: Array[Dictionary] = []

# Panel 3: 3D-depth rain drops: {x, y, z, len, speed, width, alpha}
var _rain_drops: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []
var _lightning_timer: float = 2.0
var _bolt_segments: Array[PackedVector2Array] = []
var _bolt_alpha: float = 0.0
var _bolt_flash: float = 0.0

# Panel 2: glitch scan bars: {y, h, alpha, timer}
var _glitch_bars: Array[Dictionary] = []
var _glitch_timer: float = 0.4

# Panel 4: electric mini-arcs: {pts, alpha}
var _arcs: Array[Dictionary] = []
var _arc_timer: float = 0.35


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	visible = false


func set_panel(panel_idx: int) -> void:
	_panel_idx = panel_idx
	_active = true
	_time = 0.0
	visible = true
	_particles.clear()
	_rain_drops.clear()
	_splashes.clear()
	_bolt_segments.clear()
	_bolt_alpha = 0.0
	_bolt_flash = 0.0
	_glitch_bars.clear()
	_arcs.clear()

	var w := maxf(size.x, 480.0)
	var h := maxf(size.y, 500.0)

	match _panel_idx:
		0:
			for i in 28:
				_particles.append(_make_mote(w, h, -24.0, -52.0))
		1:
			for i in 24:
				_particles.append(_make_mote(w, h, -10.0, -28.0))
		2:
			for i in 26:
				_particles.append(_make_mote(w, h, -30.0, -68.0))
			_glitch_timer = 0.35
		3:
			_init_rain(w, h)
			_lightning_timer = 0.65
		4:
			_spawn_spark_burst(w, h, 26)
			_arc_timer = 0.25
		5:
			for i in 18:
				_particles.append(_make_mote(w, h, -6.0, -16.0))

	queue_redraw()


func trigger_lightning_now() -> void:
	if not _active or _panel_idx != 3:
		return
	_fire_lightning()


func clear_all() -> void:
	_active = false
	_panel_idx = -1
	visible = false
	_particles.clear()
	_rain_drops.clear()
	_splashes.clear()
	_bolt_segments.clear()
	_glitch_bars.clear()
	_arcs.clear()
	_bolt_alpha = 0.0
	_bolt_flash = 0.0
	queue_redraw()


func _make_mote(w: float, h: float, vy_min: float, vy_max: float) -> Dictionary:
	return {
		"x": randf_range(0.0, w),
		"y": randf_range(0.0, h),
		"vx": randf_range(-8.0, 8.0),
		"vy": randf_range(vy_max, vy_min),
		"size": randf_range(1.5, 3.5),
		"alpha": randf_range(0.25, 0.78),
		"phase": randf_range(0.0, TAU),
		"life": 0.0,
		"max_life": 1.0,
	}


func _init_rain(w: float, h: float) -> void:
	# 55 far (z=0), 40 mid (z=1), 20 near (z=2)
	for i in 55:
		_rain_drops.append(_make_rain_drop(w, h, 0, true))
	for i in 40:
		_rain_drops.append(_make_rain_drop(w, h, 1, true))
	for i in 20:
		_rain_drops.append(_make_rain_drop(w, h, 2, true))


func _make_rain_drop(w: float, h: float, z: int, random_y: bool) -> Dictionary:
	var length: float
	var speed: float
	var width: float
	var alpha: float
	match z:
		0:
			length = randf_range(10.0, 16.0)
			speed = randf_range(340.0, 460.0)
			width = 1.0
			alpha = randf_range(0.18, 0.28)
		1:
			length = randf_range(20.0, 30.0)
			speed = randf_range(620.0, 780.0)
			width = 1.5
			alpha = randf_range(0.34, 0.48)
		_:
			length = randf_range(36.0, 54.0)
			speed = randf_range(980.0, 1250.0)
			width = randf_range(2.2, 2.8)
			alpha = randf_range(0.55, 0.72)
	return {
		"x": randf_range(-40.0, w + 40.0),
		"y": randf_range(-length, h) if random_y else -randf_range(length, length * 3.0),
		"z": z,
		"len": length,
		"speed": speed,
		"width": width,
		"alpha": alpha,
	}


func _spawn_spark_burst(w: float, h: float, count: int) -> void:
	var origin := Vector2(w * 0.50, h * 0.46)
	for i in count:
		var ang := randf_range(0.0, TAU)
		var spd := randf_range(60.0, 220.0)
		_particles.append({
			"x": origin.x + randf_range(-10.0, 10.0),
			"y": origin.y + randf_range(-10.0, 10.0),
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd - 35.0,
			"size": randf_range(1.6, 3.0),
			"alpha": randf_range(0.65, 1.0),
			"phase": 0.0,
			"life": 0.0,
			"max_life": randf_range(0.45, 1.15),
		})


func _process(delta: float) -> void:
	if not _active or not visible:
		return
	_time += delta
	var w := maxf(size.x, 480.0)
	var h := maxf(size.y, 500.0)

	match _panel_idx:
		0, 1, 5:
			for p in _particles:
				p["x"] += (p["vx"] + sin(_time * 1.6 + p["phase"]) * 8.0) * delta
				p["y"] += p["vy"] * delta
				if p["y"] < -8.0:
					p["y"] = h + 6.0
					p["x"] = randf_range(0.0, w)
		2:
			for p in _particles:
				p["x"] += (p["vx"] + sin(_time * 2.4 + p["phase"]) * 12.0) * delta
				p["y"] += p["vy"] * delta
				if p["y"] < -8.0:
					p["y"] = h + 6.0
					p["x"] = randf_range(0.0, w)
			_glitch_timer -= delta
			if _glitch_timer <= 0.0:
				_glitch_timer = randf_range(0.28, 0.85)
				_glitch_bars.append({
					"y": randf_range(20.0, h - 40.0),
					"h": randf_range(3.0, 12.0),
					"alpha": randf_range(0.35, 0.70),
					"timer": randf_range(0.06, 0.14),
				})
			for i in range(_glitch_bars.size() - 1, -1, -1):
				_glitch_bars[i]["timer"] -= delta
				if _glitch_bars[i]["timer"] <= 0.0:
					_glitch_bars.remove_at(i)
		3:
			_process_rain_and_thunder(delta, w, h)
		4:
			for i in range(_particles.size() - 1, -1, -1):
				var p: Dictionary = _particles[i]
				p["life"] += delta
				p["vy"] += 260.0 * delta
				p["x"] += p["vx"] * delta
				p["y"] += p["vy"] * delta
				if p["life"] >= p["max_life"]:
					_particles.remove_at(i)
			if _particles.size() < 12:
				_spawn_spark_burst(w, h, 14)
			_arc_timer -= delta
			if _arc_timer <= 0.0:
				_arc_timer = randf_range(0.18, 0.55)
				_spawn_mini_arc(w, h)
			for i in range(_arcs.size() - 1, -1, -1):
				_arcs[i]["alpha"] -= delta * 5.5
				if _arcs[i]["alpha"] <= 0.0:
					_arcs.remove_at(i)

	queue_redraw()


func _process_rain_and_thunder(delta: float, w: float, h: float) -> void:
	for i in _rain_drops.size():
		var d: Dictionary = _rain_drops[i]
		var z: int = int(d["z"])
		var depth_scale := 0.08 if z == 0 else (0.18 if z == 1 else 0.34)
		var norm_x: float = (float(d["x"]) / w) - 0.5
		var vx: float = (-0.22 + norm_x * depth_scale) * float(d["speed"])
		d["x"] += vx * delta
		d["y"] += float(d["speed"]) * delta

		if float(d["y"]) > h + 10.0:
			if z >= 1 and randf() < 0.25:
				_splashes.append({
					"x": clampf(float(d["x"]), 10.0, w - 10.0),
					"y": randf_range(h * 0.68, h * 0.88),
					"r": 1.5,
					"alpha": 0.45 if z == 1 else 0.65,
				})
			_rain_drops[i] = _make_rain_drop(w, h, z, false)

	for i in range(_splashes.size() - 1, -1, -1):
		_splashes[i]["r"] += delta * 28.0
		_splashes[i]["alpha"] -= delta * 1.9
		if float(_splashes[i]["alpha"]) <= 0.0:
			_splashes.remove_at(i)

	if _bolt_alpha > 0.0:
		_bolt_alpha = maxf(0.0, _bolt_alpha - delta * 6.5)
	if _bolt_flash > 0.0:
		_bolt_flash = maxf(0.0, _bolt_flash - delta * 3.8)

	_lightning_timer -= delta
	if _lightning_timer <= 0.0:
		_lightning_timer = randf_range(2.4, 4.8)
		_fire_lightning()


func _fire_lightning() -> void:
	var w := maxf(size.x, 480.0)
	var h := maxf(size.y, 500.0)
	_bolt_segments.clear()

	var start_x := randf_range(w * 0.18, w * 0.82)
	var start_y := randf_range(0.0, h * 0.05)
	var end_y := randf_range(h * 0.42, h * 0.62)
	var main_pts := PackedVector2Array()
	var cur := Vector2(start_x, start_y)
	main_pts.append(cur)

	var steps := 9
	var dy := (end_y - start_y) / float(steps)
	for s in steps:
		cur.x += randf_range(-26.0, 26.0)
		cur.y += dy
		main_pts.append(cur)
		# Occasional branch
		if s >= 2 and s <= 6 and randf() < 0.45:
			var branch := PackedVector2Array()
			var bcur := cur
			branch.append(bcur)
			var dir_x := -1.0 if randf() < 0.5 else 1.0
			for bs in 3:
				bcur += Vector2(dir_x * randf_range(12.0, 24.0), randf_range(14.0, 24.0))
				branch.append(bcur)
			_bolt_segments.append(branch)

	_bolt_segments.insert(0, main_pts)
	_bolt_alpha = 1.0
	_bolt_flash = 1.0
	lightning_flash.emit(0.72, Color(1.0, 0.88, 0.90, 1.0), 4.0)
	SoundManager.play_sfx("explode", randf_range(0.32, 0.42), -8.0)

	# Secondary flicker pulse
	get_tree().create_timer(0.11).timeout.connect(func():
		if not _active or _panel_idx != 3:
			return
		_bolt_alpha = 0.65
		_bolt_flash = 0.65
		lightning_flash.emit(0.42, Color(1.0, 0.88, 0.90, 1.0), 2.0)
	)


func _spawn_mini_arc(w: float, h: float) -> void:
	var center := Vector2(w * 0.50, h * 0.46)
	var pts := PackedVector2Array()
	var p := center + Vector2(randf_range(-22.0, 22.0), randf_range(-18.0, 18.0))
	pts.append(p)
	for s in 4:
		p += Vector2(randf_range(-18.0, 18.0), randf_range(-18.0, 18.0))
		pts.append(p)
	_arcs.append({"pts": pts, "alpha": 1.0})


func _draw() -> void:
	if not _active:
		return
	var w := size.x
	var h := size.y

	match _panel_idx:
		0:
			for p in _particles:
				draw_circle(Vector2(p["x"], p["y"]), float(p["size"]), Color(0.2, 0.92, 1.0, float(p["alpha"])))
		1:
			# 3 soft diagonal warm-gold light shafts
			for i in 3:
				var x0 := w * (0.14 + float(i) * 0.28)
				var poly := PackedVector2Array([
					Vector2(x0, 0.0),
					Vector2(x0 + 54.0, 0.0),
					Vector2(x0 + 135.0, h * 0.78),
					Vector2(x0 + 65.0, h * 0.78),
				])
				draw_colored_polygon(poly, Color(1.0, 0.86, 0.48, 0.055))
			for p in _particles:
				draw_circle(Vector2(p["x"], p["y"]), float(p["size"]), Color(1.0, 0.85, 0.45, float(p["alpha"])))
		2:
			for p in _particles:
				draw_circle(Vector2(p["x"], p["y"]), float(p["size"]), Color(1.0, 0.16, 0.28, float(p["alpha"])))
			for g in _glitch_bars:
				draw_rect(Rect2(0.0, float(g["y"]), w, float(g["h"])), Color(1.0, 0.15, 0.28, float(g["alpha"])))
		3:
			_draw_rain_and_thunder(w)
		4:
			for p in _particles:
				var life_frac := 1.0 - (float(p["life"]) / float(p["max_life"]))
				var col := Color(0.45, 0.95, 1.0, float(p["alpha"]) * life_frac)
				if float(p["phase"]) > 0.5:
					col = Color(1.0, 0.82, 0.35, float(p["alpha"]) * life_frac)
				draw_circle(Vector2(p["x"], p["y"]), float(p["size"]), col)
			for a in _arcs:
				var pts: PackedVector2Array = a["pts"]
				if pts.size() >= 2:
					draw_polyline(pts, Color(0.75, 0.96, 1.0, float(a["alpha"])), 1.8)
		5:
			# Flickering cyan monitor glow
			var flicker := 0.12 + 0.05 * sin(_time * 11.0) + 0.03 * cos(_time * 23.0)
			draw_circle(Vector2(w * 0.84, h * 0.34), 72.0, Color(0.18, 0.85, 1.0, flicker))
			for p in _particles:
				draw_circle(Vector2(p["x"], p["y"]), float(p["size"]), Color(0.65, 0.92, 1.0, float(p["alpha"]) * 0.65))


func _draw_rain_and_thunder(w: float) -> void:
	var flash_boost := _bolt_flash * 0.45
	for d in _rain_drops:
		var z: int = int(d["z"])
		var depth_scale := 0.08 if z == 0 else (0.18 if z == 1 else 0.34)
		var norm_x: float = (float(d["x"]) / w) - 0.5
		var dx: float = (-0.22 + norm_x * depth_scale) * float(d["len"])
		var p0 := Vector2(float(d["x"]), float(d["y"]))
		var p1 := p0 + Vector2(dx, float(d["len"]))

		var col: Color
		match z:
			0:
				col = Color(0.75, 0.42, 0.48, float(d["alpha"]) + flash_boost * 0.4)
			1:
				col = Color(0.95, 0.58, 0.62, float(d["alpha"]) + flash_boost * 0.5)
			_:
				col = Color(1.0, 0.82, 0.85, minf(1.0, float(d["alpha"]) + flash_boost * 0.6))
		if _bolt_flash > 0.05:
			col = col.lerp(Color(1.0, 0.92, 0.94, col.a), _bolt_flash * 0.7)
		draw_line(p0, p1, col, float(d["width"]))

	for sp in _splashes:
		draw_arc(Vector2(float(sp["x"]), float(sp["y"])), float(sp["r"]), 0.0, TAU, 10, Color(1.0, 0.72, 0.76, float(sp["alpha"])), 1.2)

	if _bolt_alpha > 0.01:
		for seg in _bolt_segments:
			if seg.size() >= 2:
				draw_polyline(seg, Color(1.0, 0.35, 0.45, _bolt_alpha * 0.45), 6.0)
				draw_polyline(seg, Color(1.0, 0.95, 0.96, _bolt_alpha), 2.0)
