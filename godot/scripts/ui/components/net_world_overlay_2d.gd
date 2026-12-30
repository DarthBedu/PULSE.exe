extends Control
class_name NetWorldOverlay2D

## Crisp screen-space 2D overlay projecting world nameplates, proximity status signs,
## and active NPC/IRIS speech bubbles from the 3D SubViewport camera.
## Strictly enforces proximity filtering, a 2-sign cap, and priority-ordered anti-overlap
## so the open-world Net never feels cluttered.

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

const MAX_BUBBLE_WIDTH: float = 196.0
const MAX_STATUS_SIGNS: int = 2
const BUBBLE_MAX_DIST: float = 4.6
const SIGN_MAX_DIST: float = 6.0
const SIGN_SUPPRESS_RADIUS: float = 1.6

const CLAMP_LEFT: float = 10.0
const CLAMP_RIGHT_PAD: float = 10.0
const CLAMP_TOP: float = 64.0
const CLAMP_BOTTOM_PAD: float = 140.0

var _zone_root: Node3D = null
var _cam: Camera3D = null
var _vp: SubViewport = null
var _player: Node3D = null
var _badge_pool: Array[PanelContainer] = []
var _bubble_pool: Array[PanelContainer] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup(zone_root: Node3D, cam: Camera3D, vp: SubViewport, player_node: Node3D = null) -> void:
	_zone_root = zone_root
	_cam = cam
	_vp = vp
	_player = player_node

func _process(_delta: float) -> void:
	if not is_visible_in_tree() or _zone_root == null or _cam == null or _vp == null or DialogueManager.is_playing():
		_hide_all()
		return
	var active_zone: Node3D = null
	for ch in _zone_root.get_children():
		if ch is NetZoneBase:
			active_zone = ch as Node3D
			break
	if active_zone == null:
		_hide_all()
		return

	var clamp_top: float = CLAMP_TOP
	var overlay_parent: Node = get_parent()
	if overlay_parent != null:
		var banner := overlay_parent.get_node_or_null("TourBanner") as Control
		if banner != null and banner.is_visible_in_tree():
			clamp_top = maxf(CLAMP_TOP, banner.position.y + banner.size.y + 8.0)

	var has_player := _player != null and is_instance_valid(_player)
	var player_xz := Vector2(_player.global_position.x, _player.global_position.z) if has_player else Vector2.ZERO
	var badge_idx := 0
	var bubble_idx := 0
	var placed_rects: Array[Rect2] = []
	var speaking_npcs: Dictionary = {}
	var suppress_xz: Array[Vector2] = []

	# Resolve the single nearest interactable from the player controller
	var nearest_inter: NetInteractable = null
	if has_player and _player.has_method("get_nearest_interactable"):
		var ni = _player.call("get_nearest_interactable")
		if ni != null and is_instance_valid(ni) and ni is NetInteractable:
			nearest_inter = ni as NetInteractable
			if _zone_root.is_ancestor_of(nearest_inter) and nearest_inter.display_name != "":
				suppress_xz.append(Vector2(nearest_inter.global_position.x, nearest_inter.global_position.z))
			else:
				nearest_inter = null

	# 1. Active speech bubbles (highest priority — proximity gated unless IRIS tour guide)
	for ch in active_zone.get_children():
		if ch is Node3D and ch.has_method("get_active_chatter"):
			var chatter: String = str(ch.call("get_active_chatter"))
			if chatter == "":
				continue
			var is_guide: bool = (ch is NetIrisGuide) or ch.name.contains("IrisGuide")
			if has_player and not is_guide:
				var d_npc := player_xz.distance_to(Vector2(ch.global_position.x, ch.global_position.z))
				if d_npc > BUBBLE_MAX_DIST:
					continue
			speaking_npcs[ch] = true
			suppress_xz.append(Vector2(ch.global_position.x, ch.global_position.z))
			var anchor_y: float = float(ch.call("get_bubble_anchor_y")) if ch.has_method("get_bubble_anchor_y") else 1.45
			var accent: Color = ch.call("get_accent_color") if ch.has_method("get_accent_color") else NetPalette.TEAL_LIGHT
			var body_pos := _project_to_hud(ch.global_position + Vector3(0.0, 0.55, 0.0))
			if body_pos.x < 16.0 or body_pos.x > size.x - 16.0 or body_pos.y < clamp_top - 6.0 or body_pos.y > size.y - 30.0:
				continue
			var hud_pos := _project_to_hud(ch.global_position + Vector3(0.0, anchor_y, 0.0))
			if hud_pos.x >= -20.0 and hud_pos.x <= size.x + 20.0 and hud_pos.y >= clamp_top - 16.0 and hud_pos.y <= size.y + 20.0:
				var panel := _acquire_bubble(bubble_idx)
				_style_panel(panel, accent, true)
				var lbl := panel.get_node("Lbl") as Label
				lbl.text = chatter
				var r := _place_clamped(panel, hud_pos, true, placed_rects, true, clamp_top)
				if r.size.x > 0.0:
					placed_rects.append(r)
					bubble_idx += 1
				else:
					panel.visible = false

	# 2. Single highlighted interactable nameplate (second priority; hidden if parent NPC is speaking)
	if nearest_inter != null and not speaking_npcs.has(nearest_inter.get_parent()):
		var np_y := nearest_inter.get_nameplate_y()
		var npos := _project_to_hud(nearest_inter.global_position + Vector3(0.0, np_y, 0.0))
		if npos.x > -9000.0:
			var npanel := _acquire_badge(badge_idx)
			var nacc := nearest_inter.get_accent_color()
			_style_panel(npanel, nacc, false)
			var nlbl := npanel.get_node("Lbl") as Label
			nlbl.text = nearest_inter.display_name
			nlbl.add_theme_color_override("font_color", NetPalette.BUBBLE_TEXT)
			var nr := _place_clamped(npanel, npos, false, placed_rects, true, clamp_top)
			if nr.size.x > 0.0:
				placed_rects.append(nr)
				badge_idx += 1
			else:
				npanel.visible = false

	# 2.5 Crisp 2D NPC quest markers (! / ? / ★) — replaces shrinking 3D billboards
	var quest_markers_shown: int = 0
	for ch in active_zone.get_children():
		if quest_markers_shown >= 4:
			break
		if not (ch is Node3D) or speaking_npcs.has(ch):
			continue
		var qm: Node = ch.get_node_or_null("QuestMarker")
		if qm == null or not qm.has_method("is_marker_active") or not bool(qm.call("is_marker_active")):
			continue
		var q_world: Vector3 = qm.call("get_marker_world_pos") as Vector3
		var q_pos: Vector2 = _project_to_hud(q_world)
		if q_pos.x < 14.0 or q_pos.x > size.x - 14.0 or q_pos.y < clamp_top + 4.0 or q_pos.y > size.y - 44.0:
			continue
		var qcol: Color = qm.call("get_marker_color") as Color
		var qtxt: String = str(qm.call("get_marker_text"))
		var qpanel: PanelContainer = _acquire_badge(badge_idx)
		_style_panel(qpanel, qcol, false)
		var qlbl := qpanel.get_node("Lbl") as Label
		qlbl.text = qtxt
		qlbl.add_theme_color_override("font_color", qcol)
		var qr := _place_clamped(qpanel, q_pos, false, placed_rects, false, clamp_top)
		if qr.size.x > 0.0:
			placed_rects.append(qr)
			badge_idx += 1
			quest_markers_shown += 1
		else:
			qpanel.visible = false

	# 3. Proximity-filtered status signs (lowest priority, max 2 nearest, never stacked)
	var sign_candidates: Array[Dictionary] = []
	for ch in active_zone.get_children():
		if not (ch is Label3D) or not ch.has_meta("is_status_sign"):
			continue
		var s_lbl := ch as Label3D
		if s_lbl.text == "":
			continue
		var s_xz := Vector2(s_lbl.global_position.x, s_lbl.global_position.z)
		var dist := player_xz.distance_to(s_xz) if has_player else 0.0
		if has_player and dist > SIGN_MAX_DIST:
			continue
		var suppressed := false
		for sxz in suppress_xz:
			if s_xz.distance_to(sxz) < SIGN_SUPPRESS_RADIUS:
				suppressed = true
				break
		if suppressed:
			continue
		var s_pos := _project_to_hud(s_lbl.global_position)
		if s_pos.x < 10.0 or s_pos.x > size.x - 10.0 or s_pos.y < clamp_top - 6.0 or s_pos.y > size.y - 36.0:
			continue
		sign_candidates.append({"dist": dist, "lbl": s_lbl, "pos": s_pos})

	sign_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["dist"]) < float(b["dist"])
	)

	var signs_shown := 0
	for sc in sign_candidates:
		if signs_shown >= MAX_STATUS_SIGNS:
			break
		var s_lbl: Label3D = sc["lbl"]
		var s_pos: Vector2 = sc["pos"]
		var spanel := _acquire_badge(badge_idx)
		_style_panel(spanel, s_lbl.modulate, false)
		var blbl := spanel.get_node("Lbl") as Label
		blbl.text = s_lbl.text
		blbl.add_theme_color_override("font_color", s_lbl.modulate.lerp(Color.WHITE, 0.25))
		var sr := _place_clamped(spanel, s_pos, false, placed_rects, false, clamp_top)
		if sr.size.x > 0.0:
			placed_rects.append(sr)
			badge_idx += 1
			signs_shown += 1
		else:
			spanel.visible = false

	for i in range(badge_idx, _badge_pool.size()):
		_badge_pool[i].visible = false
	for i in range(bubble_idx, _bubble_pool.size()):
		_bubble_pool[i].visible = false

func _hide_all() -> void:
	for p in _badge_pool:
		p.visible = false
	for p in _bubble_pool:
		p.visible = false

func _project_to_hud(world_pos: Vector3) -> Vector2:
	if _cam.is_position_behind(world_pos):
		return Vector2(-9999.0, -9999.0)
	var vp_size := Vector2(_vp.size)
	if vp_size.x < 1.0 or vp_size.y < 1.0 or size.x < 1.0 or size.y < 1.0:
		return Vector2(-9999.0, -9999.0)
	var vp_pt := _cam.unproject_position(world_pos)
	return Vector2(vp_pt.x * size.x / vp_size.x, vp_pt.y * size.y / vp_size.y)

func _acquire_badge(idx: int) -> PanelContainer:
	while _badge_pool.size() <= idx:
		var pc := PanelContainer.new()
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := Label.new()
		lbl.name = "Lbl"
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", FONT_MONO)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", NetPalette.BUBBLE_TEXT)
		pc.add_child(lbl)
		add_child(pc)
		_badge_pool.append(pc)
	var out := _badge_pool[idx]
	out.visible = true
	return out

func _acquire_bubble(idx: int) -> PanelContainer:
	while _bubble_pool.size() <= idx:
		var pc := PanelContainer.new()
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := Label.new()
		lbl.name = "Lbl"
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(0.0, 0.0)
		lbl.add_theme_font_override("font", FONT_BODY)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", NetPalette.BUBBLE_TEXT)
		pc.add_child(lbl)
		add_child(pc)
		_bubble_pool.append(pc)
	var out := _bubble_pool[idx]
	out.visible = true
	return out

func _style_panel(pc: PanelContainer, accent: Color, is_bubble: bool) -> void:
	var sb: StyleBoxFlat = null
	if pc.has_theme_stylebox_override("panel"):
		var existing := pc.get_theme_stylebox("panel")
		if existing is StyleBoxFlat:
			sb = existing as StyleBoxFlat
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6 if is_bubble else 5)
		sb.content_margin_left = 8.0 if is_bubble else 7.0
		sb.content_margin_right = 8.0 if is_bubble else 7.0
		sb.content_margin_top = 4.0 if is_bubble else 2.0
		sb.content_margin_bottom = 4.0 if is_bubble else 2.0
		pc.add_theme_stylebox_override("panel", sb)
	sb.bg_color = NetPalette.BUBBLE_BG
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.90)

func _place_clamped(pc: PanelContainer, hud_pt: Vector2, is_bubble: bool, placed_rects: Array[Rect2], allow_nudge: bool, clamp_top: float = CLAMP_TOP) -> Rect2:
	var lbl := pc.get_node("Lbl") as Label
	if is_bubble:
		var text_w := FONT_BODY.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		if text_w > MAX_BUBBLE_WIDTH:
			lbl.custom_minimum_size.x = MAX_BUBBLE_WIDTH
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		else:
			lbl.custom_minimum_size.x = 0.0
			lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	pc.reset_size()
	var psize := pc.get_combined_minimum_size()
	pc.size = psize
	var x := hud_pt.x - psize.x * 0.5
	var y := hud_pt.y - psize.y - (8.0 if is_bubble else 4.0)
	var max_x := maxf(CLAMP_LEFT, size.x - psize.x - CLAMP_RIGHT_PAD)
	var max_y := maxf(clamp_top, size.y - psize.y - CLAMP_BOTTOM_PAD)
	var cx := clampf(x, CLAMP_LEFT, max_x)
	var cy := clampf(y, clamp_top, max_y)

	# Keep bubbles & badges from covering the player's head/torso sprite
	if _player != null and is_instance_valid(_player):
		var p_hud := _project_to_hud(_player.global_position + Vector3(0.0, 0.55, 0.0))
		if p_hud.x > -9000.0:
			var p_rect := Rect2(p_hud.x - 28.0, p_hud.y - 44.0, 56.0, 74.0)
			if Rect2(Vector2(cx, cy), psize).intersects(p_rect):
				if not allow_nudge:
					return Rect2()
				cy = clampf(p_hud.y - 44.0 - psize.y - 8.0, clamp_top, max_y)

	# Dynamically avoid the actual top-left minimap & top-right zoom pill screen rects
	var par := get_parent()
	if par != null:
		for ui_name in ["NetMinimap", "ZoomPill"]:
			var ui_ctrl := par.get_node_or_null(ui_name) as Control
			if ui_ctrl != null and ui_ctrl.is_visible_in_tree():
				var ui_rect := Rect2(ui_ctrl.position, ui_ctrl.size).grow(6.0)
				if Rect2(Vector2(cx, cy), psize).intersects(ui_rect):
					if not allow_nudge:
						return Rect2()
					cy = maxf(cy, ui_rect.end.y)

	var cand := Rect2(Vector2(cx, cy), psize)
	for er in placed_rects:
		if cand.grow(3.0).intersects(er):
			if not allow_nudge:
				return Rect2()
			var nudged_y := er.position.y - psize.y - 6.0
			if nudged_y < clamp_top:
				return Rect2()
			cy = nudged_y
			cand.position.y = cy

	for er in placed_rects:
		if cand.grow(2.0).intersects(er):
			return Rect2()

	pc.position = Vector2(cx, cy)
	return cand
