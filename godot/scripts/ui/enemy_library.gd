extends Control
class_name EnemyLibrary

## Full-page Enemy Library (Bestiary) accessible from the Tensor Grid tab.
## Progressively reveals enemy intel as the player interacts in battle:
##   - Seen in battle       -> Silhouette + Name
##   - Hit by player        -> HP, Armor, Weakness / Resist
##   - Damaged player       -> Attack Damage
##   - Skill witnessed      -> Special Skill, Counter Tip + Animated Attack Showcase
##   - Defeated             -> 100% Intel unlocked + full-color sprite + defeat counter

const ENEMY_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/grid_enemy_card.tscn")
const TILE_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/grid_tile_card.tscn")
const GridEnemyCardScript = preload("res://scripts/ui/components/grid_enemy_card.gd")
const GridTileCardScript = preload("res://scripts/ui/components/grid_tile_card.gd")
const TileGuideOverlayScript = preload("res://scripts/ui/tile_guide_overlay.gd")
const EXCLUDED_IDS: Array[String] = ["dummy", "trojan_tut"]

@onready var _panel: PanelContainer = %Panel
@onready var _back_btn: Button = %BackBtn
@onready var _count_lbl: Label = %CountLbl
@onready var _viruses_list: VBoxContainer = %VirusesList
@onready var _tiles_list: VBoxContainer = %TilesList
@onready var _bonus_cards: VBoxContainer = %BonusCards
@onready var _hazard_cards: VBoxContainer = %HazardCards
@onready var _open_tile_guide_btn: Button = %OpenTileGuideBtn
@onready var _tab_viruses_btn: Button = %TabVirusesBtn
@onready var _tab_tiles_btn: Button = %TabTilesBtn
@onready var _tile_guide: Control = %TileGuideOverlay

var _expanded_id: String = ""
var _demo_stage: Control = null
var _demo_virus_id: String = ""
var _demo_time: float = 0.0
var _demo_frames: SpriteFrames = null
var _active_tab: String = "viruses"


func _ready() -> void:
	visible = false
	_back_btn.pressed.connect(close)
	_tab_viruses_btn.pressed.connect(func():
		SoundManager.play_select()
		_active_tab = "viruses"
		_render_list()
	)
	_tab_tiles_btn.pressed.connect(func():
		SoundManager.play_select()
		_active_tab = "tiles"
		_render_list()
	)
	_open_tile_guide_btn.pressed.connect(func():
		if _tile_guide:
			_tile_guide.open(0)
	)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)


func _apply_theme(_theme_id: String = "") -> void:
	if not _panel:
		return
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.15, 0.80, 0.95))
	var bg: Color = th.get("bg", Color(0.04, 0.06, 0.10))
	var unwrapped := ThemeKit.unwrap(_panel.get_theme_stylebox("panel"))
	var sb: StyleBoxFlat = unwrapped.duplicate() if unwrapped is StyleBoxFlat else StyleBoxFlat.new()
	sb.bg_color = bg.lerp(Color(0.01, 0.02, 0.05), 0.35)
	sb.border_color = pri
	_panel.add_theme_stylebox_override("panel", sb)
	if _panel.is_inside_tree():
		ThemeKit.apply_node(_panel)


func open() -> void:
	SoundManager.play_confirm()
	_expanded_id = ""
	visible = true
	_apply_theme(Global.theme_id)
	_render_list()


func close() -> void:
	SoundManager.play_confirm()
	visible = false
	_demo_stage = null


func _process(delta: float) -> void:
	if not visible or _demo_stage == null or not is_instance_valid(_demo_stage):
		return
	_demo_time = fmod(_demo_time + delta, 2.6)
	_demo_stage.queue_redraw()


func _get_sorted_enemy_ids() -> Array[String]:
	return EnemyManager.get_sorted_bestiary_ids()


func _get_virus_tex(vid: String) -> Texture2D:
	return EnemyManager.get_virus_preview_tex(vid)


func _skill_summary(v: Dictionary) -> String:
	return EnemyManager.get_skill_summary(v)


func _render_list() -> void:
	if not _viruses_list or not _tiles_list:
		return
	_demo_stage = null

	if _tab_viruses_btn and _tab_tiles_btn:
		_tab_viruses_btn.modulate = Color(0.28, 0.92, 1.0) if _active_tab == "viruses" else Color(0.68, 0.72, 0.78)
		_tab_tiles_btn.modulate = Color(0.28, 0.92, 1.0) if _active_tab == "tiles" else Color(0.68, 0.72, 0.78)

	_viruses_list.visible = (_active_tab == "viruses")
	_tiles_list.visible = (_active_tab == "tiles")

	if _active_tab == "tiles":
		_render_tiles_tab()
		return

	for c in _viruses_list.get_children():
		c.queue_free()

	var ids := _get_sorted_enemy_ids()
	var defeated_cnt: int = 0
	for vid in ids:
		var intel: Dictionary = Global.get_enemy_intel(vid)
		if bool(intel.get("defeated", false)):
			defeated_cnt += 1
	if _count_lbl:
		_count_lbl.text = "%d / %d DEFEATED" % [defeated_cnt, ids.size()]

	for vid in ids:
		var v: Dictionary = VirusDatabase.get_virus(vid)
		var intel: Dictionary = Global.get_enemy_intel(vid)
		var is_open: bool = (vid == _expanded_id)
		var card: GridEnemyCardScript = ENEMY_CARD_SCENE.instantiate() as GridEnemyCardScript
		_viruses_list.add_child(card)
		card.toggled.connect(_on_enemy_card_toggled)
		var stage: Control = card.setup(vid, v, intel, _get_virus_tex(vid), _skill_summary(v), is_open)
		if stage:
			stage.draw.connect(_on_demo_stage_draw)
			_demo_stage = stage
			_demo_virus_id = vid
			_demo_frames = BnAtlas.get_virus_frames(str(v.get("art", vid)))


func _on_enemy_card_toggled(vid: String) -> void:
	SoundManager.play_select()
	_expanded_id = "" if _expanded_id == vid else vid
	_demo_time = 0.0
	_render_list()


func _on_demo_stage_draw() -> void:
	if _demo_stage == null or _demo_virus_id == "":
		return
	var sz: Vector2 = _demo_stage.size
	var w: float = sz.x
	var h: float = sz.y
	if w < 20.0 or h < 20.0:
		return
	var font: Font = Global.font_mono if Global.font_mono else ThemeDB.fallback_font
	var v: Dictionary = VirusDatabase.get_virus(_demo_virus_id)
	var intel: Dictionary = Global.get_enemy_intel(_demo_virus_id)
	var unlocked: bool = bool(intel.get("skill_seen", false)) or bool(intel.get("defeated", false))

	if not unlocked:
		_demo_stage.draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.05, 0.10, 0.95), true)
		_demo_stage.draw_string(font, Vector2(18.0, h * 0.46), "⊘ SKILL SIMULATION LOCKED", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.65, 0.30))
		_demo_stage.draw_string(font, Vector2(18.0, h * 0.64), "Witness this enemy's attack or defeat it to unlock.", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.65, 0.74, 0.86))
		return

	var cy: float = h * 0.64
	var tile_w: float = (w - 24.0) / 4.0
	var tile_h: float = 30.0
	var tt := str(v.get("tele_type", "STRIKE")).to_upper()
	var is_warn: bool = (_demo_time >= 0.25 and _demo_time < 1.05)
	var is_act: bool = (_demo_time >= 1.05 and _demo_time < 2.10)

	# 1. Mini cyber grid floor
	for c in range(4):
		var tx: float = 12.0 + float(c) * tile_w
		var is_p: bool = (c < 2)
		var fill_c: Color = Color(0.06, 0.22, 0.42, 0.85) if is_p else Color(0.36, 0.08, 0.14, 0.85)
		var rim_c: Color = Color(0.22, 0.85, 1.0, 0.75) if is_p else Color(1.0, 0.30, 0.42, 0.75)
		if is_p and is_warn and (tt == "SWEEP" or c == 1 or c == 0):
			fill_c = Color(0.65, 0.14, 0.12, 0.90)
			rim_c = Color(1.0, 0.85, 0.20, 0.95)
		var rect := Rect2(tx + 3.0, cy + 10.0, tile_w - 6.0, tile_h)
		_demo_stage.draw_rect(rect, fill_c, true)
		_demo_stage.draw_rect(rect, rim_c, false, 1.5)

	# 2. Target Agent dummy on left tile
	var ax: float = 12.0 + tile_w * 0.65
	var hit_agent: bool = (_demo_time >= 1.45 and _demo_time <= 2.05)
	var a_col: Color = Color(1.0, 0.35, 0.35) if hit_agent else Color(0.25, 0.88, 1.0)
	_demo_stage.draw_rect(Rect2(ax - 12.0, cy - 28.0, 24.0, 38.0), a_col.darkened(0.45), true)
	_demo_stage.draw_rect(Rect2(ax - 12.0, cy - 28.0, 24.0, 38.0), a_col, false, 2.0)
	_demo_stage.draw_circle(Vector2(ax, cy - 36.0), 9.0, a_col)

	# 3. Enemy sprite on right tile (animated!)
	var ex: float = 12.0 + tile_w * 3.15
	var e_alpha: float = 1.0
	if (bool(v.get("ram", false)) or tt in ["DASH", "RAM"]) and is_act:
		var dt_n: float = clampf((_demo_time - 1.05) / 0.55, 0.0, 1.0)
		var dash_p: float = sin(dt_n * PI)
		ex = lerpf(ex, ax + 18.0, dash_p)
	elif (float(v.get("dark_every", 0.0)) > 0.0 or float(v.get("fade_for", 0.0)) > 0.0) and is_warn:
		e_alpha = 0.25
	var e_tex: Texture2D = null
	if _demo_frames and _demo_frames.has_animation("idle") and _demo_frames.get_frame_count("idle") > 0:
		var idx: int = int(floor(_demo_time * 6.0)) % _demo_frames.get_frame_count("idle")
		e_tex = _demo_frames.get_frame_texture("idle", idx)
	if e_tex:
		var sh: float = 84.0
		var sw: float = sh * (float(e_tex.get_width()) / maxf(1.0, float(e_tex.get_height())))
		var tint: Color = v.get("tint", Color.WHITE)
		tint.a = e_alpha
		_demo_stage.draw_texture_rect(e_tex, Rect2(ex - sw * 0.5, cy + 22.0 - sh, sw, sh), false, tint)

	# 4. Enemy Skill / Attack VFX & Callouts
	if is_warn:
		_demo_stage.draw_string(font, Vector2(14.0, 20.0), "! TELEGRAPH: %s" % tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.85, 0.22))
		if e_alpha < 0.5:
			_demo_stage.draw_string(font, Vector2(ex - 36.0, cy - 52.0), "◇ CLOAKED!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.55, 0.82, 1.0))

	if is_act:
		var pt: float = clampf((_demo_time - 1.05) / 0.55, 0.0, 1.0)
		if bool(v.get("ram", false)) or tt in ["DASH", "RAM"]:
			_demo_stage.draw_string(font, Vector2(ax - 20.0, 20.0), "★ LANE DASH — PARRY!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.35, 1.0, 0.65))
		elif float(v.get("echo", 0.0)) > 0.0 or tt == "ECHO":
			for k in range(2):
				var p2: float = clampf((_demo_time - (1.05 + k * 0.28)) / 0.45, 0.0, 1.0)
				if p2 > 0.0 and p2 < 1.0:
					var bx: float = lerpf(ex - 20.0, ax + 10.0, p2)
					_demo_stage.draw_circle(Vector2(bx, cy - 14.0), 7.0, Color(1.0, 0.35, 0.45))
			_demo_stage.draw_string(font, Vector2(14.0, 20.0), "⚡ ECHO DOUBLE-SHOT (×2)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.55, 0.35))
		elif float(v.get("mark_every", 0.0)) > 0.0:
			var sx: float = 12.0 + tile_w * 1.5
			_demo_stage.draw_line(Vector2(ex - 16.0, cy - 22.0), Vector2(sx, cy + 16.0), Color(1.0, 0.42, 0.18, 0.85), 2.5)
			_demo_stage.draw_string(font, Vector2(sx - 34.0, cy - 6.0), "▲ SPIKE TRAP!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.45, 0.25))
		elif float(v.get("greys", 0.0)) > 0.0 or tt in ["LOCK", "DRAIN"]:
			var bx: float = lerpf(ex - 20.0, ax + 8.0, pt)
			_demo_stage.draw_circle(Vector2(bx, cy - 14.0), 9.0, Color(0.78, 0.35, 1.0))
			if hit_agent:
				_demo_stage.draw_string(font, Vector2(ax - 24.0, cy - 52.0), "⊘ PROMPTS LOCKED!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.55, 1.0))
		elif tt == "SWEEP":
			_demo_stage.draw_rect(Rect2(12.0, cy - 24.0, (ex - 24.0), 22.0), Color(1.0, 0.25, 0.45, 0.65), true)
			_demo_stage.draw_string(font, Vector2(14.0, 20.0), "▲ WIDE BOSS SWEEP!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.42, 0.55))
		else:
			if pt > 0.0 and pt < 1.0:
				var bx: float = lerpf(ex - 20.0, ax + 10.0, pt)
				_demo_stage.draw_line(Vector2(bx, cy - 14.0), Vector2(bx + 16.0, cy - 14.0), Color(1.0, 0.45, 0.25), 4.0)
			if bool(v.get("armor", false)):
				_demo_stage.draw_string(font, Vector2(ex - 36.0, cy - 52.0), "◇ ARMORED", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.78, 0.88, 1.0))
			elif int(v.get("sleep_every", 0)) > 0:
				_demo_stage.draw_string(font, Vector2(ex - 36.0, cy - 52.0), "◇ 2X WAKE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.82, 0.72, 1.0))
			elif float(v.get("revive", 0.0)) > 0.0:
				_demo_stage.draw_string(font, Vector2(ex - 38.0, cy - 52.0), "⇄ REVIVE 50%", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.55, 0.78))


func _render_tiles_tab() -> void:
	var tiles: Array = TileGuideOverlayScript.TILES
	if _count_lbl:
		_count_lbl.text = "%d / %d TILES" % [tiles.size(), tiles.size()]

	for c in _bonus_cards.get_children():
		c.queue_free()
	for c in _hazard_cards.get_children():
		c.queue_free()

	for i in range(tiles.size()):
		var t: Dictionary = tiles[i]
		var kind := str(t.get("kind", ""))
		var card: GridTileCardScript = TILE_CARD_SCENE.instantiate() as GridTileCardScript
		if kind == "BONUS":
			_bonus_cards.add_child(card)
		else:
			_hazard_cards.add_child(card)
		card.setup(t)
