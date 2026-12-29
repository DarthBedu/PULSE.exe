extends VBoxContainer
class_name AbilityDemoPanel

## Interactive, animated Ability Explanation & Mini-Arena Demo for the Agent Tab.
## Shows the active agent's Standard Attack, Charged Ultimate, and Passive with
## real looping battle animations, projectiles, marks, shields, and floating callouts.

const ABILITY_DATA := {
	"irene": {
		"standard": {
			"title": "QUICKSHOT (4-BURST)",
			"tag": "BASIC  •  SETUP & CHARGE",
			"desc": "Fires 4 rapid SMG rounds down your lane for light chip damage. Landing all 4 hits builds +20% Charge fast.",
			"anim": "shoot",
		},
		"charged": {
			"title": "GUNBLAZED (8-BURST)",
			"tag": "CHARGED 100%  •  SHATTERS ARMOR",
			"desc": "Unleashes 8 blazing rounds with up to 5% chance per shot to trigger a 5× CRITICAL HIT with shoulder-cam impact.",
			"anim": "charge",
		},
		"passive": {
			"title": "PROMPT CRIT (5% ×5)",
			"tag": "PASSIVE  •  SYNERGY WITH PROMPTS",
			"desc": "Every Prompt (Order) attack has a 5% chance to land a CRITICAL HIT for 5× damage. Cast Prompts often for huge spikes!",
			"anim": "sword",
		},
	},
	"sera": {
		"standard": {
			"title": "TACTICAL MARK (+25% DMG)",
			"tag": "BASIC  •  MARK & CHARGE",
			"desc": "Fires a grimoire sigil bolt that applies MARKED for 4s. Marked enemies take +25% bonus damage from all follow-up hits & Prompts.",
			"anim": "shoot",
		},
		"charged": {
			"title": "CHECKMATE! (ALL-BOARD)",
			"tag": "CHARGED 100%  •  BOARD-WIDE",
			"desc": "Strikes every living enemy on the grid at once! Deals +40% bonus damage to MARKED targets, breaks Armor, and reveals Cloaked foes.",
			"anim": "charge",
		},
		"passive": {
			"title": "MASTERMIND (+15% COMPUTE)",
			"tag": "PASSIVE  •  TEMPO CONTROL",
			"desc": "Parrying or casting any Prompt boosts Compute Gauge +15%. Hitting a MARKED enemy with a Prompt refunds +12% Charge.",
			"anim": "sword",
		},
	},
	"rook": {
		"standard": {
			"title": "ANCHOR SHOT",
			"tag": "BASIC  •  HEAVY & CHARGE",
			"desc": "Fires a steady heavy bolt down your lane with reliable stagger and strong hit-based Charge build.",
			"anim": "shoot",
		},
		"charged": {
			"title": "BULWARK SWEEP",
			"tag": "CHARGED 100%  •  SHIELD + 2-DEEP",
			"desc": "Projects a temporary protective shield while sweeping a heavy shockwave 2 rows deep that shatters enemy Armor.",
			"anim": "charge",
		},
		"passive": {
			"title": "IRON GUARD (-15% DMG)",
			"tag": "PASSIVE  •  DEFENSIVE",
			"desc": "Reduces all incoming enemy damage by 15%, keeping Rook steady on the frontline during boss barrages.",
			"anim": "idle",
		},
	},
}

var _cid: String = AgentRoster.DEFAULT_ID
var _mode: String = "standard"  # "standard" | "charged" | "passive"
var _time: float = 0.0
var _accent: Color = Color("#FF9E3D")

@onready var _stage: Control = %DemoStage
@onready var _title_lbl: Label = %TitleLbl
@onready var _tag_lbl: Label = %TagLbl
@onready var _desc_lbl: Label = %DescLbl
@onready var _standard_btn: Button = %StandardBtn
@onready var _charged_btn: Button = %ChargedBtn
@onready var _passive_btn: Button = %PassiveBtn

var _mode_btns: Dictionary = {}
var _battle_frames: SpriteFrames = null


func _ready() -> void:
	if _stage and not _stage.draw.is_connected(_on_stage_draw):
		_stage.draw.connect(_on_stage_draw)
	_mode_btns = {
		"standard": _standard_btn,
		"charged": _charged_btn,
		"passive": _passive_btn,
	}
	for m_key in _mode_btns.keys():
		var btn: Button = _mode_btns[m_key]
		if btn:
			var key_copy: String = m_key
			btn.pressed.connect(func():
				SoundManager.play_confirm()
				_select_mode(key_copy)
			)
	refresh_for_character(Global.get_character_id())
	Global.character_changed.connect(refresh_for_character)


func refresh_for_character(cid: String) -> void:
	_cid = AgentRoster.resolve_id(cid)
	var info := AgentRoster.get_character(_cid)
	_accent = info.get("accent", Color("#FF9E3D"))
	_battle_frames = AgentRoster.get_battle_frames(_cid)
	_select_mode(_mode)


func _select_mode(m_key: String) -> void:
	_mode = m_key
	_time = 0.0
	var kit: Dictionary = ABILITY_DATA.get(_cid, ABILITY_DATA["irene"])
	var entry: Dictionary = kit.get(_mode, kit["standard"])
	if _title_lbl:
		_title_lbl.text = str(entry.get("title", ""))
		_title_lbl.add_theme_color_override("font_color", _accent)
	if _tag_lbl:
		_tag_lbl.text = str(entry.get("tag", ""))
	if _desc_lbl:
		_desc_lbl.text = str(entry.get("desc", ""))
	for k in _mode_btns.keys():
		var b: Button = _mode_btns[k]
		var on: bool = (k == _mode)
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(6)
		sb.bg_color = Color(_accent.r, _accent.g, _accent.b, 0.25) if on else Color(0.06, 0.09, 0.16, 0.90)
		sb.border_color = _accent if on else Color(0.24, 0.34, 0.48, 0.70)
		sb.set_border_width_all(2 if on else 1)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_color_override("font_color", Color.WHITE if on else Color(0.75, 0.82, 0.90))
	if _stage:
		_stage.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time = fmod(_time + delta, 2.4)
	if _stage:
		_stage.queue_redraw()


func _get_demo_sprite(anim_name: String) -> Texture2D:
	if _battle_frames == null or not _battle_frames.has_animation(anim_name):
		return AgentRoster.get_model(_cid)
	var cnt: int = _battle_frames.get_frame_count(anim_name)
	if cnt <= 0:
		return AgentRoster.get_model(_cid)
	var fps: float = maxf(4.0, _battle_frames.get_animation_speed(anim_name))
	var idx: int = int(floor(_time * fps)) % cnt
	return _battle_frames.get_frame_texture(anim_name, idx)


func _on_stage_draw() -> void:
	if _stage == null:
		return
	var sz: Vector2 = _stage.size
	var w: float = sz.x
	var h: float = sz.y
	if w < 20.0 or h < 20.0:
		return
	var font: Font = Global.font_mono if Global.font_mono else ThemeDB.fallback_font
	var cy: float = h * 0.62

	# 1. Mini cyber grid floor (blue player tiles left, red enemy tiles right)
	var tile_w: float = (w - 28.0) / 4.0
	var tile_h: float = 34.0
	for c in range(4):
		var tx: float = 14.0 + float(c) * tile_w
		var is_p: bool = (c < 2)
		var fill_c: Color = Color(0.06, 0.22, 0.42, 0.85) if is_p else Color(0.36, 0.08, 0.14, 0.85)
		var rim_c: Color = Color(0.22, 0.85, 1.0, 0.75) if is_p else Color(1.0, 0.30, 0.42, 0.75)
		var rect := Rect2(tx + 3.0, cy + 12.0, tile_w - 6.0, tile_h)
		_stage.draw_rect(rect, fill_c, true)
		_stage.draw_rect(rect, rim_c, false, 1.5)

	# 2. Agent sprite on left tile
	var hero_x: float = 14.0 + tile_w * 0.75
	var kit: Dictionary = ABILITY_DATA.get(_cid, ABILITY_DATA["irene"])
	var anim_name: String = str(kit.get(_mode, {}).get("anim", "idle"))
	var h_tex: Texture2D = _get_demo_sprite(anim_name if _time > 0.25 else "idle")
	var recoil: float = -4.0 if (_time > 0.35 and _time < 1.35 and int(_time * 12.0) % 2 == 0 and _mode != "passive") else 0.0
	if h_tex:
		var spr_h: float = 104.0
		var spr_w: float = spr_h * (float(h_tex.get_width()) / maxf(1.0, float(h_tex.get_height())))
		var dst := Rect2(hero_x - spr_w * 0.5 + recoil, cy + 30.0 - spr_h, spr_w, spr_h)
		_stage.draw_texture_rect(h_tex, dst, false)

	# 3. Target dummy enemy(ies) on right tiles
	var e1_x: float = 14.0 + tile_w * 2.55
	var e2_x: float = 14.0 + tile_w * 3.45
	var show_two: bool = (_cid == "sera" and _mode == "charged") or (_cid == "rook" and _mode == "charged")
	var hit_flash: bool = (_time >= 0.75 and _time <= 1.75)
	_draw_dummy(e1_x, cy + 10.0, hit_flash, _cid == "sera" and (_mode == "standard" or _mode == "passive"))
	if show_two:
		_draw_dummy(e2_x, cy + 10.0, _time >= 0.95 and _time <= 1.85, false)

	# 4. Ability-specific animated VFX & floating callouts
	var t_norm: float = clampf((_time - 0.30) / 0.55, 0.0, 1.0)
	if _cid == "irene":
		if _mode == "standard":
			# 4 rapid Quickshot pellets
			for i in range(4):
				var pt: float = clampf((_time - (0.25 + i * 0.16)) / 0.38, 0.0, 1.0)
				if pt > 0.0 and pt < 1.0:
					var px: float = lerpf(hero_x + 28.0, e1_x - 14.0, pt)
					_stage.draw_line(Vector2(px - 10.0, cy - 12.0), Vector2(px + 6.0, cy - 12.0), Color(0.25, 0.95, 1.0), 3.5)
			if hit_flash:
				_stage.draw_string(font, Vector2(e1_x - 36.0, cy - 42.0), "-2  -2  -2  -2", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.95, 0.35))
				_stage.draw_string(font, Vector2(hero_x - 34.0, 22.0), "+20% CHARGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.30, 0.95, 1.0))
		elif _mode == "charged":
			# 8 rapid Gunblazed golden rounds + CRITICAL x5 burst!
			for i in range(8):
				var pt: float = clampf((_time - (0.20 + i * 0.10)) / 0.32, 0.0, 1.0)
				if pt > 0.0 and pt < 1.0:
					var px: float = lerpf(hero_x + 28.0, e1_x - 12.0, pt)
					var py: float = cy - 14.0 + sin(float(i) * 1.9) * 8.0
					_stage.draw_line(Vector2(px - 14.0, py), Vector2(px + 8.0, py), Color(1.0, 0.72, 0.20), 4.0)
			if _time >= 0.95 and _time <= 2.0:
				var r_rad: float = 14.0 + (_time - 0.95) * 26.0
				_stage.draw_arc(Vector2(e1_x, cy - 10.0), minf(38.0, r_rad), 0.0, TAU, 24, Color(1.0, 0.85, 0.20, 0.9), 2.5)
				_stage.draw_string(font, Vector2(e1_x - 56.0, cy - 46.0), "★ CRITICAL x5! ★", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.88, 0.18))
		else:
			# Passive: Prompt card flying -> 5% x5 CRIT!
			if t_norm > 0.0 and t_norm < 1.0:
				var cx: float = lerpf(hero_x + 26.0, e1_x - 16.0, t_norm)
				_stage.draw_rect(Rect2(cx - 10.0, cy - 22.0, 20.0, 24.0), Color(1.0, 0.65, 0.20), true)
				_stage.draw_rect(Rect2(cx - 10.0, cy - 22.0, 20.0, 24.0), Color.WHITE, false, 1.5)
			if _time >= 0.85 and _time <= 2.05:
				_stage.draw_string(font, Vector2(e1_x - 56.0, cy - 44.0), "★ PROMPT 5x CRIT!", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.88, 0.20))

	elif _cid == "sera":
		if _mode == "standard":
			if t_norm > 0.0 and t_norm < 1.0:
				var px: float = lerpf(hero_x + 26.0, e1_x - 12.0, t_norm)
				_stage.draw_circle(Vector2(px, cy - 12.0), 6.0, Color(1.0, 0.80, 0.25))
				_stage.draw_arc(Vector2(px, cy - 12.0), 10.0, 0.0, TAU, 16, Color(0.95, 0.30, 0.45), 2.0)
			if hit_flash:
				_stage.draw_string(font, Vector2(e1_x - 46.0, cy - 44.0), "◆ MARKED +25%", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.85, 0.25))
		elif _mode == "charged":
			# All-board golden crosshairs dropping on both dummies!
			for tx in [e1_x, e2_x]:
				if _time >= 0.45 and _time <= 1.95:
					_stage.draw_arc(Vector2(tx, cy - 10.0), 22.0, 0.0, TAU, 24, Color(1.0, 0.82, 0.25), 2.5)
					_stage.draw_line(Vector2(tx - 26.0, cy - 10.0), Vector2(tx + 26.0, cy - 10.0), Color(0.95, 0.30, 0.45), 2.0)
					_stage.draw_line(Vector2(tx, cy - 36.0), Vector2(tx, cy + 16.0), Color(0.95, 0.30, 0.45), 2.0)
			if _time >= 0.85:
				_stage.draw_string(font, Vector2(e1_x - 36.0, 22.0), "◆ CHECKMATE ALL! +40%", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.88, 0.22))
		else:
			if t_norm > 0.0 and t_norm < 1.0:
				var cx: float = lerpf(hero_x + 26.0, e1_x - 16.0, t_norm)
				_stage.draw_rect(Rect2(cx - 10.0, cy - 22.0, 20.0, 24.0), Color(0.95, 0.30, 0.45), true)
			if _time >= 0.85:
				_stage.draw_string(font, Vector2(hero_x - 30.0, 22.0), "+15% COMPUTE ⚡", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.86, 0.28))
				_stage.draw_string(font, Vector2(e1_x - 34.0, cy - 44.0), "+12 CHARGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.30, 0.95, 1.0))

	else:
		# Rook / Default
		if _mode == "standard":
			if t_norm > 0.0 and t_norm < 1.0:
				var px: float = lerpf(hero_x + 26.0, e1_x - 14.0, t_norm)
				_stage.draw_rect(Rect2(px - 10.0, cy - 16.0, 20.0, 8.0), _accent, true)
			if hit_flash:
				_stage.draw_string(font, Vector2(e1_x - 24.0, cy - 42.0), "HEAVY HIT!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, _accent)
		elif _mode == "charged":
			_stage.draw_arc(Vector2(hero_x, cy - 10.0), 32.0, 0.0, TAU, 24, Color(0.28, 0.85, 0.78, 0.85), 3.0)
			if _time >= 0.65:
				_stage.draw_rect(Rect2(e1_x - 24.0, cy - 24.0, (e2_x - e1_x) + 48.0, 32.0), Color(0.28, 0.85, 0.78, 0.35), true)
				_stage.draw_string(font, Vector2(e1_x - 20.0, 22.0), "◇ BULWARK SWEEP!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.35, 0.95, 0.85))
		else:
			if t_norm > 0.0 and t_norm < 1.0:
				var px: float = lerpf(e1_x - 16.0, hero_x + 26.0, t_norm)
				_stage.draw_circle(Vector2(px, cy - 12.0), 5.0, Color(1.0, 0.30, 0.38))
			_stage.draw_arc(Vector2(hero_x, cy - 10.0), 32.0, -PI * 0.45, PI * 0.45, 18, Color(0.35, 0.95, 0.85), 3.5)
			if _time >= 0.85:
				_stage.draw_string(font, Vector2(hero_x - 32.0, 22.0), "◇ -15% DMG", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.35, 0.95, 0.85))


func _draw_dummy(x: float, y: float, flashing: bool, marked: bool) -> void:
	var shake: float = 3.0 * sin(_time * 45.0) if flashing else 0.0
	var col: Color = Color(1.0, 0.92, 0.85) if flashing else Color(0.90, 0.26, 0.38)
	var body := Rect2(x - 16.0 + shake, y - 36.0, 32.0, 38.0)
	_stage.draw_rect(body, col, true)
	_stage.draw_rect(body, Color(0.08, 0.04, 0.10), false, 2.0)
	# Glowing visor eyes
	_stage.draw_rect(Rect2(x - 10.0 + shake, y - 26.0, 7.0, 5.0), Color(1.0, 0.92, 0.25), true)
	_stage.draw_rect(Rect2(x + 3.0 + shake, y - 26.0, 7.0, 5.0), Color(1.0, 0.92, 0.25), true)
	if marked:
		_stage.draw_arc(Vector2(x, y - 18.0), 22.0, 0.0, TAU, 20, Color(1.0, 0.84, 0.22, 0.85), 2.0)
