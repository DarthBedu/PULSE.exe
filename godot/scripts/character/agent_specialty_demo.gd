extends Control
class_name AgentSpecialtyDemo

## Live animated mini-arena showcasing each Agent's Class & Combat Specialty
## using their real AgentRoster battle SpriteFrames and procedural move VFX.

const CYCLE_LEN: float = 3.4
const PHASE_TIMES: Array[float] = [0.0, 0.5, 1.45, 2.15]

var _cid: String = AgentRoster.DEFAULT_ID
var _accent: Color = Color("#FF9E3D")
var _phase_t: float = 0.0
var _phase_idx: int = -1

var _hero_anim: AnimatedSprite2D = null
var _move_lbl: Label = null


func _ready() -> void:
	custom_minimum_size = Vector2(132, 116)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_hero_anim = AnimatedSprite2D.new()
	_hero_anim.position = Vector2(36, 66)
	_hero_anim.scale = Vector2(0.46, 0.46)
	_hero_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_hero_anim)

	_move_lbl = Label.new()
	_move_lbl.anchor_left = 0.0
	_move_lbl.anchor_right = 1.0
	_move_lbl.offset_left = 6.0
	_move_lbl.offset_top = 4.0
	_move_lbl.offset_right = -6.0
	_move_lbl.offset_bottom = 22.0
	_move_lbl.clip_text = true
	_move_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_move_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_move_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_move_lbl.add_theme_font_size_override("font_size", 11)
	add_child(_move_lbl)

	set_character(_cid)


func set_character(cid: String) -> void:
	_cid = AgentRoster.resolve_id(cid)
	var info := AgentRoster.get_character(_cid)
	_accent = info.get("accent", Color("#00E5FF"))
	_phase_t = 0.0
	_phase_idx = -1
	if _hero_anim:
		_hero_anim.sprite_frames = AgentRoster.get_battle_frames(_cid)
	_apply_phase(0)
	queue_redraw()


func get_current_move_label() -> String:
	return _move_lbl.text if _move_lbl else ""


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_phase_t = fmod(_phase_t + delta, CYCLE_LEN)
	var next_phase: int = 0
	for i in range(PHASE_TIMES.size() - 1, -1, -1):
		if _phase_t >= PHASE_TIMES[i]:
			next_phase = i
			break
	if next_phase != _phase_idx:
		_apply_phase(next_phase)
	queue_redraw()


func _apply_phase(idx: int) -> void:
	_phase_idx = idx
	var anim_name: String = "idle"
	var label_txt: String = ""
	var label_col: Color = _accent

	match _cid:
		"irene":
			match idx:
				0:
					anim_name = "idle"
					label_txt = "CLASS: GUNNER"
				1:
					anim_name = "shoot"
					label_txt = "QUICKSHOT 4×"
				2:
					anim_name = "charge"
					label_txt = "CHARGING CRIT"
					label_col = Color("#FFD700")
				3:
					anim_name = "shoot"
					label_txt = "GUNBLAZED 8×!"
					label_col = Color("#FFD700")
		"sera":
			match idx:
				0:
					anim_name = "idle"
					label_txt = "STRATEGIST"
				1:
					anim_name = "shoot"
					label_txt = "MARK (+25%)"
				2:
					anim_name = "charge"
					label_txt = "MASTERMIND"
					label_col = Color("#00E5FF")
				3:
					anim_name = "shoot"
					label_txt = "CHECKMATE AOE"
					label_col = Color("#FF6B81")
		"rook":
			match idx:
				0:
					anim_name = "idle"
					label_txt = "CLASS: GUARD"
				1:
					anim_name = "shoot"
					label_txt = "ANCHOR SHOT"
				2:
					anim_name = "charge"
					label_txt = "IRON GUARD"
					label_col = Color("#76FF03")
				3:
					anim_name = "sword"
					label_txt = "BULWARK SWEEP"
					label_col = Color("#46C8B4")

	if _move_lbl:
		_move_lbl.text = label_txt
		_move_lbl.add_theme_color_override("font_color", label_col)
	if _hero_anim and _hero_anim.sprite_frames and _hero_anim.sprite_frames.has_animation(anim_name):
		_hero_anim.play(anim_name)


func _draw() -> void:
	var w: float = size.x if size.x > 0.0 else 132.0
	var h: float = size.y if size.y > 0.0 else 116.0

	# Backdrop & 1px accent border
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.06, 0.12, 0.96), true)
	draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color(_accent.r, _accent.g, _accent.b, 0.55), false, 1.0)

	# Perspective 3x2 mini Tensor Grid tiles along the bottom (y = 78..106)
	var tile_w: float = 34.0
	var tile_h: float = 12.0
	var start_x: float = 12.0
	var start_y: float = 80.0
	for row in range(2):
		for col in range(3):
			var tx: float = start_x + col * (tile_w + 3.0)
			var ty: float = start_y + row * (tile_h + 2.0)
			var is_hero_side: bool = (col == 0)
			var fill_col: Color = Color(0.12, 0.42, 0.82, 0.35) if is_hero_side else Color(0.75, 0.18, 0.25, 0.30)
			var edge_col: Color = Color(0.30, 0.85, 1.0, 0.70) if is_hero_side else Color(1.0, 0.30, 0.40, 0.65)
			if _cid == "sera" and _phase_idx == 3 and not is_hero_side:
				fill_col = Color(0.92, 0.25, 0.42, 0.55)
			draw_rect(Rect2(tx, ty, tile_w, tile_h), fill_col, true)
			draw_rect(Rect2(tx, ty, tile_w, tile_h), edge_col, false, 1.0)

	# Target holographic virus diamond on the right
	var target_pos := Vector2(102.0, 66.0)
	var hit_active: bool = (_phase_idx == 1 or _phase_idx == 3)
	var shake_x: float = sin(_phase_t * 48.0) * 2.5 if hit_active else 0.0
	var t_center := target_pos + Vector2(shake_x, sin(_phase_t * 3.5) * 1.5)
	var d_col: Color = Color.WHITE if (hit_active and fmod(_phase_t, 0.22) < 0.1) else Color(1.0, 0.32, 0.42, 0.9)
	var diamond := PackedVector2Array([
		t_center + Vector2(0, -11),
		t_center + Vector2(9, 0),
		t_center + Vector2(0, 11),
		t_center + Vector2(-9, 0),
	])
	draw_colored_polygon(diamond, Color(d_col.r, d_col.g, d_col.b, 0.32))
	draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), d_col, 1.5)

	# Character-specific procedural VFX per phase
	var phase_dur: float = CYCLE_LEN - PHASE_TIMES[_phase_idx] if _phase_idx == 3 else (PHASE_TIMES[_phase_idx + 1] - PHASE_TIMES[_phase_idx])
	var u: float = clampf((_phase_t - PHASE_TIMES[_phase_idx]) / maxf(0.01, phase_dur), 0.0, 1.0)

	match _cid:
		"irene":
			if _phase_idx == 1:
				for i in range(4):
					var bx: float = lerpf(46.0, 98.0, fmod(u * 2.2 + i * 0.25, 1.0))
					draw_line(Vector2(bx, 63.0 + (i % 2) * 3.0), Vector2(bx + 10.0, 63.0 + (i % 2) * 3.0), Color("#FF9E3D"), 2.0)
			elif _phase_idx == 2:
				var rad: float = lerpf(22.0, 10.0, u)
				draw_arc(Vector2(36.0, 66.0), rad, 0.0, TAU, 20, Color(1.0, 0.85, 0.2, 0.85), 1.5)
			elif _phase_idx == 3:
				for i in range(8):
					var bx: float = lerpf(46.0, 102.0, fmod(u * 3.0 + i * 0.12, 1.0))
					var by: float = 61.0 + (i % 3) * 3.5
					draw_line(Vector2(bx, by), Vector2(bx + 12.0, by), Color("#FFD700"), 2.2)
				draw_circle(t_center, 8.0 + sin(u * PI * 4.0) * 3.0, Color(1.0, 0.85, 0.25, 0.45))
		"sera":
			if _phase_idx == 1:
				var rot: float = _phase_t * 3.5
				draw_arc(t_center, 14.0, rot, rot + PI * 1.4, 16, Color("#E84A5F"), 1.6)
				draw_line(t_center + Vector2(-16, 0), t_center + Vector2(16, 0), Color(0.91, 0.29, 0.37, 0.65), 1.0)
			elif _phase_idx == 2:
				for i in range(2):
					var a0: float = _phase_t * 4.0 + i * PI
					draw_arc(Vector2(36.0, 66.0), 17.0, a0, a0 + 1.4, 12, Color("#00E5FF"), 1.8)
			elif _phase_idx == 3:
				for col_x in [68.0, 104.0]:
					draw_rect(Rect2(col_x - 5.0, 32.0, 10.0, 66.0), Color(0.91, 0.29, 0.37, 0.42), true)
					draw_line(Vector2(col_x, 32.0), Vector2(col_x, 98.0), Color("#FF8FA3"), 2.0)
		"rook":
			if _phase_idx == 1:
				var bx: float = lerpf(46.0, 98.0, u)
				draw_circle(Vector2(bx, 66.0), 4.5, Color("#46C8B4"))
				if u > 0.7:
					draw_arc(t_center, (u - 0.7) * 45.0, 0.0, TAU, 16, Color("#46C8B4"), 1.5)
			elif _phase_idx == 2:
				draw_arc(Vector2(48.0, 66.0), 18.0, -0.9, 0.9, 14, Color("#46C8B4"), 2.5)
				var inc_x: float = lerpf(98.0, 56.0, u)
				draw_circle(Vector2(inc_x, 66.0), 3.0, Color("#FF4D6D"))
			elif _phase_idx == 3:
				var sweep_x: float = lerpf(58.0, 118.0, u)
				draw_arc(Vector2(sweep_x - 14.0, 66.0), 24.0, -0.85, 0.85, 18, Color("#46C8B4"), 3.5)
				draw_arc(Vector2(sweep_x - 18.0, 66.0), 20.0, -0.7, 0.7, 14, Color.WHITE, 1.5)
