extends Control
class_name NetMinimap

## Compact tappable 2D terrain minimap for Net overworld zones.
## Renders real sculpted decks (color-coded by elevation), staircases,
## interior walls/baffles, diamond lift pads, buildings, viruses, and the player.

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const COMPACT_SIZE: Vector2 = Vector2(108.0, 74.0)
const EXPANDED_SIZE: Vector2 = Vector2(196.0, 144.0)

var _zone_root: Node3D = null
var _player: NetPlayerController = null
var _expanded: bool = false
var _t: float = 0.0
var _redraw_accum: float = 0.0

func setup(zone_root: Node3D, player: NetPlayerController) -> void:
	_zone_root = zone_root
	_player = player
	custom_minimum_size = COMPACT_SIZE
	size = COMPACT_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func set_expanded(val: bool) -> void:
	_expanded = val
	var target := EXPANDED_SIZE if _expanded else COMPACT_SIZE
	custom_minimum_size = target
	size = target
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_toggle_size()
			accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_toggle_size()
			accept_event()

func _toggle_size() -> void:
	set_expanded(not _expanded)
	SoundManager.play_select()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_redraw_accum += delta
	if _redraw_accum >= 0.08:
		_redraw_accum = 0.0
		queue_redraw()

func _get_active_rect(bounds: Vector2) -> Rect2:
	if _player and is_instance_valid(_player) and _player.minimap_rect.size.x > 1.0 and _player.minimap_rect.size.y > 1.0:
		return _player.minimap_rect
	return Rect2(-maxf(4.0, bounds.x), -maxf(4.0, bounds.y), maxf(8.0, bounds.x * 2.0), maxf(8.0, bounds.y * 2.0))

func _world_to_map(wx: float, wz: float, bounds: Vector2, pad: float) -> Vector2:
	var arect := _get_active_rect(bounds)
	var avail := Vector2(maxf(8.0, size.x - pad * 2.0), maxf(8.0, size.y - pad * 2.0))
	var scale_fit := minf(avail.x / maxf(1.0, arect.size.x), avail.y / maxf(1.0, arect.size.y))
	var draw_size := arect.size * scale_fit
	var origin := Vector2(pad, pad) + (avail - draw_size) * 0.5
	var nx := clampf((wx - arect.position.x) / maxf(1.0, arect.size.x), 0.0, 1.0)
	var nz := clampf((wz - arect.position.y) / maxf(1.0, arect.size.y), 0.0, 1.0)
	return origin + Vector2(nx * draw_size.x, nz * draw_size.y)

func _map_rect(wr: Rect2, bounds: Vector2, pad: float) -> Rect2:
	var tl: Vector2 = _world_to_map(wr.position.x, wr.position.y, bounds, pad)
	var br: Vector2 = _world_to_map(wr.end.x, wr.end.y, bounds, pad)
	return Rect2(tl, br - tl)

func _draw_diamond(center: Vector2, radius: float, fill: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius, 0.0)
	])
	draw_colored_polygon(pts, fill)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.055, 0.06, 0.092, 0.80), true)
	draw_rect(rect, Color(0.55, 0.50, 0.58, 0.65), false, 1.0)

	if _player == null or not is_instance_valid(_player):
		return
	var bounds: Vector2 = _player.room_bounds
	var pad := 7.0
	var arect := _get_active_rect(bounds)

	# 1. Real sculpted decks & stair regions
	var regions: Array[Dictionary] = _player.get_height_regions() if _player.has_method("get_height_regions") else []
	if regions.is_empty():
		var fallback_r: Rect2 = _map_rect(arect, bounds, pad)
		draw_rect(fallback_r, Color(0.24, 0.27, 0.36, 0.58), true)
		draw_rect(fallback_r, Color(0.52, 0.49, 0.58, 0.45), false, 1.0)
	else:
		# Flat decks first, colored subtly by elevation
		for reg in regions:
			if str(reg.get("axis", "flat")) != "flat":
				continue
			var dr: Rect2 = _map_rect(reg["rect"] as Rect2, bounds, pad)
			if dr.size.x < 1.0 or dr.size.y < 1.0:
				continue
			var ry: float = float(reg.get("y_start", 0.0))
			var fill_col: Color
			if ry >= 1.2:
				fill_col = Color(0.46, 0.33, 0.26, 0.85) # 2F warm cedar
			elif ry >= 0.3:
				fill_col = Color(0.36, 0.32, 0.40, 0.85) # raised stone / terrace / bastion
			elif ry <= -0.2:
				fill_col = Color(0.18, 0.25, 0.34, 0.85) # sunken sump / amphitheater / trench
			else:
				fill_col = Color(0.26, 0.27, 0.35, 0.82) # main level
			draw_rect(dr, fill_col, true)
			draw_rect(dr, fill_col.lightened(0.24), false, 0.9)

		# Stairs drawn on top with subtle step ticks
		for reg in regions:
			var axis: String = str(reg.get("axis", "flat"))
			if axis == "flat":
				continue
			var sr: Rect2 = _map_rect(reg["rect"] as Rect2, bounds, pad)
			if sr.size.x < 1.0 or sr.size.y < 1.0:
				continue
			draw_rect(sr, Color(0.68, 0.54, 0.32, 0.72), true)
			for i in range(1, 4):
				var frac: float = float(i) * 0.25
				if axis == "x":
					var sx: float = sr.position.x + sr.size.x * frac
					draw_line(Vector2(sx, sr.position.y), Vector2(sx, sr.end.y), Color(0.14, 0.12, 0.16, 0.75), 1.0)
				else:
					var sy: float = sr.position.y + sr.size.y * frac
					draw_line(Vector2(sr.position.x, sy), Vector2(sr.end.x, sy), Color(0.14, 0.12, 0.16, 0.75), 1.0)

	# 2. Interior architectural walls & baffles
	var obstacles: Array[Rect2] = _player.get_rect_obstacles() if _player.has_method("get_rect_obstacles") else []
	for obs in obstacles:
		if not arect.intersects(obs):
			continue
		var min_dim: float = minf(obs.size.x, obs.size.y)
		var max_dim: float = maxf(obs.size.x, obs.size.y)
		if min_dim <= 1.1 and max_dim >= 1.8:
			var wr: Rect2 = _map_rect(obs, bounds, pad)
			draw_rect(wr, Color(0.08, 0.08, 0.12, 0.94), true)
			draw_rect(wr, Color(0.45, 0.44, 0.54, 0.55), false, 0.8)

	# 3. Zone interactables, quest NPCs, and roaming viruses
	if _zone_root and is_instance_valid(_zone_root):
		for z in _zone_root.get_children():
			for ch in z.get_children():
				if ch is NetInteractable:
					var inter := ch as NetInteractable
					var iid: String = inter.interact_id
					var pt := _world_to_map(inter.position.x, inter.position.z, bounds, pad)
					if iid.begins_with("portal:") or iid.begins_with("warp:"):
						_draw_diamond(pt, 3.6 if _expanded else 2.8, Color("#7CE0DB"))
					elif iid.begins_with("hcache:"):
						_draw_diamond(pt, 3.3 if _expanded else 2.5, Color(0.45, 0.98, 0.95, 0.75 + 0.25 * sin(_t * 5.0)))
					elif iid.begins_with("gold_md_"):
						draw_circle(pt, 3.0 if _expanded else 2.3, Color("#FFD078"))
					elif iid.begins_with("md_") or iid.begins_with("qitem:"):
						draw_circle(pt, 2.6 if _expanded else 2.0, Color(0.42, 0.88, 0.62, 0.95))
					elif iid in ["kairo_shop", "mod_forge", "style_boutique", "task_handler", "chip_arcade", "data_cafe", "quarantine_gate", "firewall_gate", "archive_core_door"]:
						var bsz: float = 5.4 if _expanded else 3.8
						draw_rect(Rect2(pt - Vector2(bsz * 0.5, bsz * 0.5), Vector2(bsz, bsz)), Color(0.86, 0.66, 0.36, 0.92), true)
					elif iid in ["b1_gate_switch", "relay_a", "relay_b", "fw_sensor_switch"]:
						_draw_diamond(pt, 2.9 if _expanded else 2.2, Color("#339EA6"))
				elif ch is NetNpcWanderer:
					var npc := ch as NetNpcWanderer
					var marker_node := npc.get_node_or_null("QuestMarker") as Label3D
					if marker_node and marker_node.visible:
						var pt := _world_to_map(npc.position.x, npc.position.z, bounds, pad)
						var col := Color(0.42, 0.95, 0.62) if marker_node.text == "?" else Color("#FFD078")
						draw_circle(pt, 3.2 if _expanded else 2.5, col)
				elif ch is Node3D and str(ch.name).begins_with("Virus_"):
					var vnode := ch as Node3D
					var pt := _world_to_map(vnode.position.x, vnode.position.z, bounds, pad)
					if str(ch.name) == "Virus_home_daily_glitch":
						draw_circle(pt, (4.8 if _expanded else 3.8) + sin(_t * 6.0) * 0.9, Color(0.95, 0.25, 0.38, 0.42))
					var tri := PackedVector2Array([
						pt + Vector2(0.0, -3.5 if _expanded else -2.8),
						pt + Vector2(3.2 if _expanded else 2.5, 2.5 if _expanded else 2.0),
						pt + Vector2(-3.2 if _expanded else -2.5, 2.5 if _expanded else 2.0)
					])
					draw_colored_polygon(tri, Color("#E3425B"))

	# 4. Active Quest Wayfinder routed path + ping
	if _player.has_method("get_guide_path"):
		var gpath_var: Variant = _player.call("get_guide_path")
		if gpath_var is Array and (gpath_var as Array).size() >= 2:
			var gpath: Array = gpath_var as Array
			var poly := PackedVector2Array()
			for gp in gpath:
				var gp_v: Vector2 = gp as Vector2
				poly.append(_world_to_map(gp_v.x, gp_v.y, bounds, pad))
			draw_polyline(poly, Color(1.0, 0.84, 0.34, 0.68), 1.4, true)
	if _player.has_method("get_guide_target"):
		var gt: Variant = _player.call("get_guide_target")
		if gt is Node3D and is_instance_valid(gt):
			var gpt := _world_to_map((gt as Node3D).global_position.x, (gt as Node3D).global_position.z, bounds, pad)
			draw_arc(gpt, (5.8 if _expanded else 4.5) + sin(_t * 5.0) * 1.1, 0.0, TAU, 16, Color("#FFD078"), 1.3)

	# 5. Player crisp white-gold dot + subtle pulse
	var ppt := _world_to_map(_player.position.x, _player.position.z, bounds, pad)
	var pulse_r := (5.0 if _expanded else 3.8) + sin(_t * 4.5) * 0.7
	draw_circle(ppt, pulse_r, Color(1.0, 0.84, 0.44, 0.28))
	draw_circle(ppt, 3.0 if _expanded else 2.3, Color(1.0, 0.95, 0.82, 1.0))

	if _expanded:
		if arect.size.x > 25.0:
			draw_string(FONT_MONO, _world_to_map(-7.8, -0.5, bounds, pad) + Vector2(-10.0, 3.0), "MKT", HORIZONTAL_ALIGNMENT_LEFT, 36.0, 8, Color(0.95, 0.82, 0.55, 0.65))
			draw_string(FONT_MONO, _world_to_map(0.0, 3.0, bounds, pad) + Vector2(-14.0, 3.0), "PLAZA", HORIZONTAL_ALIGNMENT_LEFT, 42.0, 8, Color(0.65, 0.92, 0.92, 0.65))
			draw_string(FONT_MONO, _world_to_map(7.8, 7.2, bounds, pad) + Vector2(-12.0, 3.0), "PARK", HORIZONTAL_ALIGNMENT_LEFT, 36.0, 8, Color(0.65, 0.92, 0.72, 0.65))
			draw_string(FONT_MONO, _world_to_map(17.0, 0.0, bounds, pad) + Vector2(-8.0, 3.0), "2F", HORIZONTAL_ALIGNMENT_LEFT, 28.0, 8, Color(0.95, 0.72, 0.78, 0.65))
		draw_string(FONT_MONO, Vector2(6.0, size.y - 6.0), "●YOU ◆GATE ★QST ▲VIRUS", HORIZONTAL_ALIGNMENT_LEFT, size.x - 12.0, 8, Color(0.76, 0.74, 0.82, 0.76))
