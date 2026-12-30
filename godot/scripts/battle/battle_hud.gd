extends Control

signal battle_finished(victory: bool, rewards: Dictionary)
signal open_order_drawer_requested
signal pause_requested
signal pause_resumed
signal restart_battle_requested
signal retreat_battle_requested

@onready var root_vbox: VBoxContainer = %RootVBox
@onready var vp_cont: SubViewportContainer = %ViewportContainer
@onready var subviewport: SubViewport = %SubViewport
@onready var arena_3d: TensorArena25D = %Arena25D

# Top Status Bar
@onready var btn_pause: Button = %PauseBtn
@onready var compute_bar: ProgressBar = %ComputeBar
@onready var compute_status: Label = %ComputeStatus
@onready var debug_btn: Button = %DebugBtn
@onready var _exp_label: Label = %ExpLabel
@onready var _exp_bar: ProgressBar = %ExpBar

const TILE_GUIDE_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/tile_guide_overlay.tscn")
var _tile_guide: Control = null

# Status Strip
@onready var _player_hp_lbl: Label = %HpLbl
@onready var player_hp_bar: ProgressBar = %HpBar
@onready var player_hp_text: Label = %HpText
@onready var _vs_divider: Label = get_node_or_null("%VsDivider")
@onready var threat_badge: Panel = %ThreatBadge
@onready var threat_label: Label = %ThreatLabel
@onready var threat_bar: ProgressBar = %ThreatBar
@onready var _threat_zone: Control = %ThreatParryZone
@onready var _threat_zone_fill: ColorRect = %Fill

# Dual Top Status Bars (Enemy HP)
@onready var enemy_hp_container: HBoxContainer = %EnemyHpContainer
@onready var enemy_name_lbl: Label = %EnemyNameLbl
@onready var enemy_hp_bar: ProgressBar = %EnemyHpBar
@onready var enemy_hp_text: Label = %EnemyHpText

# Passive Strip
@onready var _passive_strip: PanelContainer = %PassiveStrip
@onready var _passive_lbl: Label = %PassiveLabel

# Bottom Combat Deck Actions
@onready var btn_cast_prompt: Button = %CastPromptBtn
@onready var btn_order: Button = %OrderBtn
@onready var btn_guard: Button = %GuardBtn
@onready var btn_shoot: Button = %ShootBtn
@onready var _guard_cd_bar: ProgressBar = %GuardCdBar
@onready var _guard_parry_ring: Panel = %GuardParryRing
@onready var _shoot_charge_bar: ProgressBar = %ShootChargeBar
@onready var _cast_art: TextureRect = %CastArt
@onready var _cast_tag_lbl: Label = %CastTag
@onready var _cast_name_lbl: Label = %CastName
@onready var _cast_dmg_lbl: Label = %CastDmg

# Holographic Active Chip Preview Card (optional legacy layout)
@onready var center_holo_card: PanelContainer = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard")
@onready var holo_tag_lbl: Label = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard/CardVBox/HoloTag")
@onready var holo_art_rect: TextureRect = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard/CardVBox/HoloArt")
@onready var holo_name_lbl: Label = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard/CardVBox/HoloName")
@onready var holo_dmg_lbl: Label = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard/CardVBox/HoloDmg")
@onready var holo_card_btn: Button = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard/HoloCardBtn")

# Viewport Overlays
@onready var _tut_banner: PanelContainer = %TutorialBanner
@onready var _tut_step_lbl: Label = %StepLbl
@onready var _tut_desc_lbl: Label = %DescLbl
@onready var _ult_aura_frame: Panel = %UltAuraFrame
@onready var _status_border: Control = %ArenaStatusBorder
@onready var _pa_ready_banner: PanelContainer = %SuperComboBanner
@onready var _pa_ready_lbl: Label = %SuperComboBanner/Label

# Viewport Parry Timing Overlay
@onready var parry_overlay: Control = %ParryOverlay
@onready var parry_edge_flash: Panel = %ParryEdgeFlash
@onready var _reticle: ParryReticle = %ParryReticle
var _prev_threat_mode: int = 0
@onready var parry_cue_banner: Panel = %ParryCueBanner
@onready var parry_cue_label: Label = %ParryCueLabel
@onready var parry_zone_rect: ColorRect = %ParryZoneRect
@onready var parry_fill_rect: ColorRect = %TimeFillRect
@onready var parry_zone_divider: ColorRect = %ZoneDivider

# Guided Tutorial Overlay
@onready var _tut_overlay: Control = %BattleTutorialOverlay

# Pause Overlay
@onready var pause_overlay: Control = %PauseOverlay
@onready var pause_card: PanelContainer = %PauseCard
@onready var pause_sector_label: Label = %PauseSectorLabel
@onready var btn_pause_resume: Button = %ResumeBtn
@onready var btn_pause_order: Button = %PauseOrderBtn
@onready var btn_pause_restart: Button = %RestartBtn
@onready var btn_pause_retreat: Button = %RetreatBtn

# Cyber Battle Debug Panel & Tuning & Camera Debug
@onready var debug_panel: Panel = %DebugPanel
@onready var debug_toast: Label = %DebugToastLabel
@onready var cam_debug_panel: Panel = %CameraDebugPanel
@onready var _cam_mode_btn: Button = %CamModeBtn
@onready var _cam_pause_btn: Button = %CamPauseBtn
@onready var _cam_readout_lbl: Label = %CamReadoutLabel
@onready var _cam_axis_grid: GridContainer = %AxisGrid
@onready var tuning_panel: BattleTuningPanel = %TuningPanel

var current_battle_config: Dictionary = {}

# Active combat hand (5 prompt IDs; top 3 float above Iris's head in 3D)
var current_hand: Array = []
var _battle_deck_queue: Array = []
var threat_countdown: float = 0.0
var threat_max_dur: float = 1.0
var touch_start: Vector2 = Vector2.ZERO
var touch_active: bool = false
var _touch_finger_id: int = -1
var _active_touch_controls: Dictionary = {}
var _last_cast_ready: bool = false
var _low_hp_beep_timer: float = 0.0
var _current_threat_name: String = ""

var _guard_cd_fill: StyleBoxFlat = null
var _guard_ring_sb: StyleBoxFlat = null
var _shoot_charge_fill: StyleBoxFlat = null
var _passive_sb: StyleBoxFlat = null
var _passive_flash_gen: int = 0
var _parry_flash_timer: float = 0.0
var _parry_banner_sb: StyleBoxFlat = null
var _parry_edge_sb: StyleBoxFlat = null
var _tut_banner_sb: StyleBoxFlat = null
var _ult_aura_sb: StyleBoxFlat = null
var _cast_base_sb: StyleBoxFlat = null

# Live Manual Camera Debug Controller
var _cam_rows: Dictionary = {}
var _syncing_cam_ui: bool = false
var _cam_paused_battle: bool = false

var _dbg_taps: Array = []

func _bind_hud_controls() -> void:
	if holo_name_lbl:
		holo_name_lbl.clip_text = false
		holo_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		holo_name_lbl.max_lines_visible = 2

	if holo_card_btn:
		holo_card_btn.pressed.connect(func():
			if not is_pause_menu_open():
				_on_slot_cast(0)
		)

	# Hide DBG for players; 5 quick taps on the compute bar bring it back (debug builds only).
	if debug_btn:
		debug_btn.visible = false
	if compute_bar and OS.is_debug_build():
		compute_bar.mouse_filter = Control.MOUSE_FILTER_STOP
		compute_bar.gui_input.connect(func(ev: InputEvent):
			var is_press: bool = false
			if ev is InputEventMouseButton:
				is_press = (ev as InputEventMouseButton).pressed
			elif ev is InputEventScreenTouch:
				is_press = (ev as InputEventScreenTouch).pressed
			if not is_press:
				return
			var now: int = Time.get_ticks_msec()
			_dbg_taps.append(now)
			_dbg_taps = _dbg_taps.filter(func(t): return now - int(t) < 2500)
			if _dbg_taps.size() >= 5:
				_dbg_taps.clear()
				debug_btn.visible = not debug_btn.visible
		)

func _dup_stylebox(ctrl: Control, slot: String) -> StyleBoxFlat:
	if not ctrl:
		return null
	var base := ThemeKit.unwrap(ctrl.get_theme_stylebox(slot))
	if base is StyleBoxFlat:
		var dup := (base as StyleBoxFlat).duplicate() as StyleBoxFlat
		ctrl.add_theme_stylebox_override(slot, dup)
		return dup
	return null

func _init_runtime_styleboxes() -> void:
	_guard_cd_fill = _dup_stylebox(_guard_cd_bar, "fill")
	_guard_ring_sb = _dup_stylebox(_guard_parry_ring, "panel")
	_shoot_charge_fill = _dup_stylebox(_shoot_charge_bar, "fill")
	if _passive_strip:
		_passive_strip.set_meta("tk_skip", true)
	_passive_sb = _dup_stylebox(_passive_strip, "panel")
	if _passive_sb and _passive_strip:
		_passive_sb.set_corner_radius_all(6)
		_passive_sb.set_border_width_all(2)
		_passive_strip.add_theme_stylebox_override("panel", _passive_sb)
	_tut_banner_sb = _dup_stylebox(_tut_banner, "panel")
	_ult_aura_sb = _dup_stylebox(_ult_aura_frame, "panel")
	_parry_banner_sb = _dup_stylebox(parry_cue_banner, "panel")
	_parry_edge_sb = _dup_stylebox(parry_edge_flash, "panel")
	if btn_cast_prompt:
		var cb := ThemeKit.unwrap(btn_cast_prompt.get_theme_stylebox("normal"))
		if cb is StyleBoxFlat:
			_cast_base_sb = (cb as StyleBoxFlat).duplicate() as StyleBoxFlat

func _bind_status_border() -> void:
	_status_tapes.clear()
	_status_labels.clear()
	if not _status_border:
		return
	for bar_name in ["TopBar", "BotBar", "LeftBar", "RightBar"]:
		var bar := _status_border.get_node_or_null(bar_name) as ColorRect
		if bar:
			_status_tapes.append(bar)
			var lbl := bar.get_node_or_null("TapeLabel") as Label
			if lbl:
				_status_labels.append(lbl)

func _apply_graphics_profile(_tier: String = "") -> void:
	pass

func _ready() -> void:
	_bind_hud_controls()
	_init_runtime_styleboxes()
	_bind_status_border()
	_update_battle_exp_bar()
	_reset_passive_strip()
	Global.theme_changed.connect(_apply_hud_theme)
	if not Global.character_changed.is_connected(_on_character_changed):
		Global.character_changed.connect(_on_character_changed)
	_apply_graphics_profile()
	if Global.has_signal("graphics_quality_changed") and not Global.graphics_quality_changed.is_connected(_apply_graphics_profile):
		Global.graphics_quality_changed.connect(_apply_graphics_profile)
	Global.stats_changed.connect(func(_hp: int, _mhp: int, _tk: int, _xp: int): _update_battle_exp_bar())
	if arena_3d and arena_3d.has_signal("passive_triggered"):
		arena_3d.passive_triggered.connect(_on_passive_triggered)
	_apply_hud_theme(Global.theme_id)
	if Global.has_signal("combat_layout_changed") and not Global.combat_layout_changed.is_connected(_apply_combat_button_layout):
		Global.combat_layout_changed.connect(_apply_combat_button_layout)
	_apply_combat_button_layout(bool(Global.get("swap_combat_buttons")))
	resized.connect(_sync_parry_overlay_rect)
	call_deferred("_sync_parry_overlay_rect")

	# Action buttons
	if btn_shoot:
		btn_shoot.button_down.connect(func():
			arena_3d.start_charging_buster()
			_punch_btn(btn_shoot)
		)
		btn_shoot.button_up.connect(func(): arena_3d.release_buster())
	if btn_guard:
		btn_guard.button_down.connect(func():
			arena_3d.trigger_guard()
			_punch_btn(btn_guard)
		)
	if btn_cast_prompt:
		btn_cast_prompt.pressed.connect(func():
			_punch_btn(btn_cast_prompt)
			_on_slot_cast(0)
		)
	if btn_order:
		btn_order.pressed.connect(func():
			_punch_btn(btn_order)
			clear_active_touches()
			open_order_drawer_requested.emit()
		)
	if btn_pause:
		btn_pause.pressed.connect(func():
			_punch_btn(btn_pause)
			SoundManager.play_select()
			pause_requested.emit()
		)
	if btn_pause_resume:
		btn_pause_resume.pressed.connect(func():
			SoundManager.play_confirm()
			close_pause_menu(true)
		)
	if btn_pause_order:
		btn_pause_order.pressed.connect(func():
			SoundManager.play_select()
			close_pause_menu(false)
			open_order_drawer_requested.emit()
		)
	if btn_pause_restart:
		btn_pause_restart.pressed.connect(func():
			SoundManager.play_confirm()
			close_pause_menu(false)
			restart_battle_requested.emit()
		)
	if btn_pause_retreat:
		btn_pause_retreat.pressed.connect(func():
			SoundManager.play_cancel()
			close_pause_menu(false)
			retreat_battle_requested.emit()
		)

	# Viewport Touch & Swipe Gesture bindings
	if vp_cont:
		vp_cont.gui_input.connect(_on_viewport_gui_input)
		vp_cont.resized.connect(_sync_parry_overlay_rect)

	# Arena events
	if arena_3d:
		arena_3d.player_hit.connect(_on_player_hit)
		arena_3d.threat_telegraphed.connect(_on_threat_telegraphed)
		if arena_3d.has_signal("parry_window_entered"):
			arena_3d.parry_window_entered.connect(_on_parry_window_entered)
		arena_3d.parry_success.connect(_on_parry_success)
		arena_3d.counter_hit_triggered.connect(_on_counter_hit)
		arena_3d.prompts_locked_changed.connect(_on_prompts_locked_changed)
		arena_3d.battle_won.connect(_on_battle_won)
		arena_3d.battle_lost.connect(_on_battle_lost)
		if arena_3d.has_signal("battle_tip"):
			arena_3d.battle_tip.connect(func(t: String): if _reticle: _reticle.show_tip(t))
		if arena_3d.has_signal("tutorial_step_changed"):
			arena_3d.tutorial_step_changed.connect(_on_tutorial_step_changed)
		if arena_3d.has_signal("intro_finished"):
			arena_3d.intro_finished.connect(_on_arena_intro_finished)

	if _tut_overlay:
		_tut_overlay.step_target_tapped.connect(_on_guided_tut_tapped)

	if threat_badge:
		threat_badge.visible = false

	_setup_debug_panel()

	# Auto-start battle if opened directly or running standalone
	if current_hand.is_empty() and get_tree().current_scene == self:
		start_battle({
			"name": "Trojan Simulation",
			"enemies": [["trojan_tut", 4, 1]],
			"tokens": 25,
			"exp": 50,
			"reward": "Token Stream"
		})

func apply_safe_area(top_px: float, bottom_px: float, left_px: float, right_px: float) -> void:
	if root_vbox:
		root_vbox.offset_left = left_px
		root_vbox.offset_top = top_px
		root_vbox.offset_right = -right_px
		root_vbox.offset_bottom = -bottom_px
	call_deferred("_sync_parry_overlay_rect")

func _sync_parry_overlay_rect() -> void:
	if parry_overlay and vp_cont:
		parry_overlay.position = vp_cont.position + Vector2(0.0, 84.0)   # start below the pause and charge bar
		parry_overlay.size = vp_cont.size - Vector2(0.0, 84.0)

## Green = tap GUARD now (inside the parry window). Amber = get ready, window is coming.
func _set_guard_ring_green(green: bool) -> void:
	if _guard_ring_sb == null:
		return
	if _guard_parry_ring:
		_guard_parry_ring.show_behind_parent = green
	if green:
		_guard_ring_sb.bg_color = Color(0.15, 0.95, 0.45, 0.0)
		_guard_ring_sb.border_color = Color(0.02, 0.30, 0.10, 1.0)
		_guard_ring_sb.shadow_color = Color(0.25, 1.0, 0.55, 0.78)
	else:
		_guard_ring_sb.bg_color = Color(1.0, 0.65, 0.15, 0.10)
		_guard_ring_sb.border_color = Color(1.0, 0.72, 0.25, 1.0)
		_guard_ring_sb.shadow_color = Color(1.0, 0.55, 0.15, 0.55)

## "TAP NOW! PARRY" look: bright green box, dark text, shield icon.
const PARRY_LIT_BG := Color("#3DFF85")
const PARRY_LIT_BG_HI := Color("#7DFFAE")
const PARRY_LIT_TEXT := Color("#04140A")
const _GUARD_SB_STATES: Array = ["normal", "hover", "pressed", "focus", "hover_pressed"]
const _GUARD_TEXT_COLORS: Array = ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]
var _guard_lit: bool = false
var _guard_lit_sb: StyleBoxFlat = null
var _guard_saved_sb: Dictionary = {}
var _guard_saved_col: Dictionary = {}
var _guard_saved_outline: int = -1
var _guard_saved_icon: Texture2D = null
var _shield_icon_tex: ImageTexture = null

func _set_guard_lit(on: bool) -> void:
	if btn_guard == null or on == _guard_lit:
		return
	_guard_lit = on
	if on:
		_guard_saved_sb.clear()
		_guard_saved_col.clear()
		for st in _GUARD_SB_STATES:
			_guard_saved_sb[st] = btn_guard.get_theme_stylebox(st) if btn_guard.has_theme_stylebox_override(st) else null
		for cn in _GUARD_TEXT_COLORS:
			_guard_saved_col[cn] = btn_guard.get_theme_color(cn) if btn_guard.has_theme_color_override(cn) else null
		_guard_saved_outline = btn_guard.get_theme_constant("outline_size") if btn_guard.has_theme_constant_override("outline_size") else -1
		_guard_saved_icon = btn_guard.icon
		if _guard_lit_sb == null:
			var base: StyleBox = ThemeKit.unwrap(btn_guard.get_theme_stylebox("normal"))
			if base is StyleBoxFlat:
				_guard_lit_sb = (base as StyleBoxFlat).duplicate() as StyleBoxFlat
			else:
				_guard_lit_sb = StyleBoxFlat.new()
				_guard_lit_sb.set_corner_radius_all(12)
			_guard_lit_sb.set_border_width_all(3)
			_guard_lit_sb.border_color = Color(0.85, 1.0, 0.90, 1.0)
		_guard_lit_sb.bg_color = PARRY_LIT_BG
		for st in _GUARD_SB_STATES:
			btn_guard.add_theme_stylebox_override(st, _guard_lit_sb)
		for cn in _GUARD_TEXT_COLORS:
			btn_guard.add_theme_color_override(cn, PARRY_LIT_TEXT)
		btn_guard.add_theme_constant_override("outline_size", 0)
		btn_guard.icon = _get_shield_icon()
	else:
		for st in _GUARD_SB_STATES:
			var sb = _guard_saved_sb.get(st, null)
			if sb != null:
				btn_guard.add_theme_stylebox_override(st, sb)
			else:
				btn_guard.remove_theme_stylebox_override(st)
		for cn in _GUARD_TEXT_COLORS:
			var c = _guard_saved_col.get(cn, null)
			if c != null:
				btn_guard.add_theme_color_override(cn, c)
			else:
				btn_guard.remove_theme_color_override(cn)
		if _guard_saved_outline >= 0:
			btn_guard.add_theme_constant_override("outline_size", _guard_saved_outline)
		else:
			btn_guard.remove_theme_constant_override("outline_size")
		btn_guard.icon = _guard_saved_icon

## Small dark shield drawn in code (no image file needed), same colour as the lit text.
func _get_shield_icon() -> ImageTexture:
	if _shield_icon_tex:
		return _shield_icon_tex
	var w: int = 22
	var h: int = 26
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx: float = (w - 1) * 0.5
	for y in range(h):
		var t: float = float(y) / float(h - 1)
		var half: float = cx if t < 0.45 else cx * sqrt(maxf(0.0, 1.0 - pow((t - 0.45) / 0.55, 2.0)))
		if y < 2:
			half = cx - (2 - y)
		for x in range(w):
			var dx: float = absf(float(x) - cx)
			if dx <= half:
				var col: Color = PARRY_LIT_TEXT
				if dx < 1.0 and y > 3 and y < h - 5:
					col = Color(0.10, 0.55, 0.28, 1.0)
				img.set_pixel(x, y, col)
	_shield_icon_tex = ImageTexture.create_from_image(img)
	return _shield_icon_tex

func _update_battle_exp_bar() -> void:
	if _exp_bar == null or _exp_label == null:
		return
	var req: int = maxi(1, Global.get_required_exp(Global.level))
	var cur: int = clampi(Global.exp_points, 0, req)
	_exp_bar.value = (float(cur) / float(req)) * 100.0
	var sync_tag := ""
	if Global.sync_rate >= 80.0:
		sync_tag = "  |  ⚡SYNC +15%"
	elif Global.sync_rate < 50.0:
		sync_tag = "  |  ▲SYNC -15%"
	_exp_label.text = "LV %d EXP %d/%d%s" % [Global.level, cur, req, sync_tag]

func _on_character_changed(_cid: String) -> void:
	_update_player_hp()
	_reset_passive_strip()

func _reset_passive_strip() -> void:
	if _passive_lbl == null or _passive_sb == null:
		return
	var cid := Global.get_character_id()
	_passive_lbl.add_theme_constant_override("outline_size", 2)
	_passive_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.95))
	if cid == "irene":
		_passive_lbl.text = "IRENE: QUICKSHOT → GUNBLAZED | PROMPTS 12% ×2.25 CRIT"
		_passive_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.52))
		_passive_sb.bg_color = Color(0.06, 0.06, 0.12, 0.94)
		_passive_sb.border_color = Color(1.0, 0.62, 0.24, 0.70)
	elif cid == "sera":
		_passive_lbl.text = "SERA: MARK +20% → PROMPTS +12%⚡ → CHECKMATE ALL"
		_passive_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.82))
		_passive_sb.bg_color = Color(0.08, 0.05, 0.11, 0.94)
		_passive_sb.border_color = Color(0.91, 0.29, 0.37, 0.75)
	elif cid == "rook":
		_passive_lbl.text = "ROOK: ANCHOR → BULWARK SWEEP | IRON GUARD -15%"
		_passive_lbl.add_theme_color_override("font_color", Color(0.65, 0.96, 0.90))
		_passive_sb.bg_color = Color(0.04, 0.08, 0.11, 0.94)
		_passive_sb.border_color = Color(0.27, 0.78, 0.71, 0.75)
	else:
		_passive_lbl.text = "HITS BUILD CHARGE | PROMPTS BREAK ARMOR & 1.5X WEAK"
		_passive_lbl.add_theme_color_override("font_color", Color(0.82, 0.94, 1.0))
		_passive_sb.bg_color = Color(0.04, 0.07, 0.14, 0.94)
		_passive_sb.border_color = Color(0.25, 0.85, 1.0, 0.65)

func _on_passive_triggered(text: String, col: Color) -> void:
	if _passive_lbl == null or _passive_sb == null:
		return
	_passive_flash_gen += 1
	var my_gen := _passive_flash_gen
	_passive_lbl.text = text
	_passive_lbl.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.62))
	_passive_lbl.add_theme_constant_override("outline_size", 2)
	_passive_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.06, 0.98))
	_passive_sb.bg_color = Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 0.96)
	_passive_sb.border_color = col.lerp(Color.WHITE, 0.35)
	_passive_lbl.pivot_offset = _passive_lbl.size * 0.5
	_passive_lbl.scale = Vector2(1.04, 1.04)
	var tw_p := create_tween()
	tw_p.tween_property(_passive_lbl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(1.8).timeout.connect(func():
		if is_instance_valid(self) and my_gen == _passive_flash_gen:
			_reset_passive_strip()
	)

func clear_active_touches() -> void:
	touch_active = false
	_touch_finger_id = -1
	_active_touch_controls.clear()
	if arena_3d and arena_3d.is_charging_buster:
		arena_3d.is_charging_buster = false
		arena_3d.buster_charge_timer = 0.0

func is_pause_menu_open() -> bool:
	return pause_overlay != null and pause_overlay.visible

func is_ch1_tutorial_battle() -> bool:
	return bool(current_battle_config.get("is_tutorial", false)) or str(current_battle_config.get("id", "")) == "tutorial_trojan"

func open_pause_menu() -> void:
	clear_active_touches()
	_cancel_guided_tutorial(false)
	if debug_panel and debug_panel.visible:
		debug_panel.visible = false
	if cam_debug_panel and cam_debug_panel.visible:
		_close_camera_debug_panel()
	if pause_sector_label:
		pause_sector_label.text = str(current_battle_config.get("name", "TENSOR ARENA")).to_upper()
	if btn_pause_retreat:
		var in_tut := is_ch1_tutorial_battle()
		btn_pause_retreat.visible = not in_tut
		btn_pause_retreat.disabled = in_tut
	_ensure_p4().sync_pause_agent_panel()
	if pause_overlay:
		pause_overlay.visible = true

func close_pause_menu(emit_resume: bool = true) -> void:
	if pause_overlay and pause_overlay.visible:
		pause_overlay.visible = false
	if emit_resume:
		pause_resumed.emit()

func _apply_hud_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var acc: Color = th.get("accent", Color(0.239, 0.722, 0.690))
	var bg: Color = th.get("bg", Color(0.118, 0.122, 0.176))
	var text_col: Color = th.get("text", Color(0.929, 0.902, 0.851))
	var is_dusk: bool = (str(Global.theme_id) == "warm_dusk")
	for p_path in ["RootVBox/TopBar", "RootVBox/StatusStrip", "RootVBox/Controls"]:
		var pnl := get_node_or_null(p_path) as Panel
		if pnl:
			var psb: StyleBox = ThemeKit.unwrap(pnl.get_theme_stylebox("panel"))
			if psb is StyleBoxFlat:
				var pdup := (psb as StyleBoxFlat).duplicate() as StyleBoxFlat
				if is_dusk:
					pdup.bg_color = Color(bg.r, bg.g, bg.b, 0.97).darkened(0.08)
					pdup.border_color = Color(0.30, 0.29, 0.42, 0.95)
				else:
					pdup.border_color = acc.lerp(pri, 0.45)
				pnl.add_theme_stylebox_override("panel", pdup)
	if pause_card:
		var pcsb: StyleBox = ThemeKit.unwrap(pause_card.get_theme_stylebox("panel"))
		if pcsb is StyleBoxFlat:
			var pcdup := (pcsb as StyleBoxFlat).duplicate() as StyleBoxFlat
			pcdup.bg_color = th.get("surface", pcdup.bg_color) if is_dusk else pcdup.bg_color
			pcdup.border_color = pri.lerp(acc, 0.25)
			pause_card.add_theme_stylebox_override("panel", pcdup)
	if is_dusk:
		_style_deck_keycap(btn_guard, Color(0.11, 0.21, 0.24, 0.98), Color(0.28, 0.78, 0.73), text_col, 10)
		_style_deck_keycap(btn_shoot, Color(0.19, 0.16, 0.22, 0.98), pri, text_col, 10)
		_style_deck_keycap(btn_order, Color(0.15, 0.16, 0.25, 0.98), acc.lerp(pri, 0.35), text_col, 8)
		_style_deck_keycap(btn_pause, Color(0.16, 0.17, 0.24, 0.98), Color(0.45, 0.44, 0.58), text_col, 6)
		if _cast_base_sb:
			_cast_base_sb.bg_color = Color(0.09, 0.095, 0.14, 0.98)
			_cast_base_sb.border_width_left = 5
			_cast_base_sb.set_corner_radius_all(8)
	for b_node in [btn_guard, btn_shoot, btn_order, btn_pause, debug_btn, btn_pause_resume, btn_pause_order, btn_pause_restart]:
		var btn := b_node as Button
		if not btn:
			continue
		var nsb: StyleBox = ThemeKit.unwrap(btn.get_theme_stylebox("normal"))
		if nsb is StyleBoxFlat:
			var hsb := (nsb as StyleBoxFlat).duplicate() as StyleBoxFlat
			hsb.bg_color = hsb.bg_color.lerp(pri, 0.16)
			hsb.border_color = hsb.border_color.lerp(text_col, 0.30)
			btn.add_theme_stylebox_override("hover", hsb)
			var psb := (nsb as StyleBoxFlat).duplicate() as StyleBoxFlat
			psb.bg_color = hsb.bg_color.lerp(pri, 0.24)
			psb.border_color = text_col
			btn.add_theme_stylebox_override("pressed", psb)

func _style_deck_keycap(btn: Button, bg_col: Color, border_col: Color, txt_col: Color, radius: int) -> void:
	if btn == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.06, 0.07, 0.12, 0.72)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 2)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("focus", sb)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col.lightened(0.06))
	btn.add_theme_color_override("font_pressed_color", txt_col)

func _punch_btn(btn: Button) -> void:
	if not btn:
		return
	btn.pivot_offset = btn.size / 2.0
	var tw = create_tween()
	btn.scale = Vector2(0.88, 0.88)
	tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_viewport_gui_input(event: InputEvent) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active or arena_3d.is_paused or arena_3d.think_mode or is_pause_menu_open():
		return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		if is_instance_valid(arena_3d) and arena_3d.intro_active:
			arena_3d.skip_intro()
			return
		if not touch_active:
			touch_start = event.position
			touch_active = true
			_hold_timer = 0.0
			_hold_moved = false
			_drag_stepped = false
			_hold_tooltip_shown = false
			_touch_finger_id = event.index if event is InputEventScreenTouch else -2
		return

	if (event is InputEventScreenDrag and touch_active and event.index == _touch_finger_id) or (event is InputEventMouseMotion and touch_active and _touch_finger_id == -2):
		var drag_now: Vector2 = event.position - touch_start
		if drag_now.length() >= 24.0:
			_hold_moved = true
			_drag_stepped = true
			if _hold_tooltip_shown:
				_hold_tooltip_shown = false
				_ensure_p4().hide_tile_tooltip()
			if absf(drag_now.x) > absf(drag_now.y):
				arena_3d.step_hero(0, 1 if drag_now.x > 0.0 else -1)
			else:
				arena_3d.step_hero(-1 if drag_now.y > 0.0 else 1, 0)
			touch_start = event.position
		return

	if (event is InputEventScreenTouch and not event.pressed and touch_active and event.index == _touch_finger_id) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and touch_active and _touch_finger_id == -2):
		var did_drag: bool = _drag_stepped
		touch_active = false
		_touch_finger_id = -1
		_drag_stepped = false
		if did_drag:
			return
		if _hold_tooltip_shown:
			_hold_tooltip_shown = false
			_ensure_p4().hide_tile_tooltip()
			return
		var grid_coord = arena_3d.screen_to_grid(event.position)
		if grid_coord.x >= 0 and grid_coord.x <= arena_3d.player_max_row and grid_coord.y >= 0 and grid_coord.y < arena_3d.lanes:
			arena_3d.move_hero_to(grid_coord.x, grid_coord.y)

func _hit_battle_button(pos: Vector2) -> Button:
	var od_btn: Button = _ensure_p4().get_overdrive_btn()
	for btn in [btn_shoot, btn_guard, btn_cast_prompt, btn_order, od_btn]:
		if btn and btn.visible and not btn.disabled and btn.get_global_rect().has_point(pos):
			return btn
	return null

func _input(event: InputEvent) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active or arena_3d.is_paused or arena_3d.think_mode or is_pause_menu_open():
		return
	if (debug_panel and debug_panel.visible) or (cam_debug_panel and cam_debug_panel.visible) or (tuning_panel and tuning_panel.visible):
		return

	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		if _hit_battle_button(event.position) != null:
			get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			var btn := _hit_battle_button(event.position)
			if btn:
				_active_touch_controls[event.index] = btn
				get_viewport().set_input_as_handled()
				_punch_btn(btn)
				if btn == btn_shoot:
					arena_3d.start_charging_buster()
				elif btn == btn_guard:
					arena_3d.trigger_guard()
				elif btn == btn_cast_prompt:
					_on_slot_cast(0)
				elif btn == btn_order:
					open_order_drawer_requested.emit()
				elif btn == _ensure_p4().get_overdrive_btn():
					_ensure_p4().trigger_overdrive()
		elif _active_touch_controls.has(event.index):
			var released_btn: Button = _active_touch_controls[event.index]
			_active_touch_controls.erase(event.index)
			get_viewport().set_input_as_handled()
			if released_btn == btn_shoot:
				arena_3d.release_buster()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active or arena_3d.is_paused or arena_3d.think_mode or is_pause_menu_open():
		return

	if event.is_action_pressed("ui_up") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_W):
		arena_3d.step_hero(1, 0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_S):
		arena_3d.step_hero(-1, 0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_A):
		arena_3d.step_hero(0, -1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_D):
		arena_3d.step_hero(0, 1)
		get_viewport().set_input_as_handled()

	if event.is_action_pressed("battle_shoot") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_J)):
		arena_3d.start_charging_buster()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("battle_shoot") or (event is InputEventKey and not event.pressed and (event.keycode == KEY_SPACE or event.keycode == KEY_J)):
		arena_3d.release_buster()
		get_viewport().set_input_as_handled()

	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SHIFT or event.keycode == KEY_K):
		arena_3d.trigger_guard()
		get_viewport().set_input_as_handled()

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1 or event.keycode == KEY_E or event.keycode == KEY_F:
			_on_slot_cast(0)
			get_viewport().set_input_as_handled()

	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_TAB or event.keycode == KEY_O or event.keycode == KEY_ENTER):
		open_order_drawer_requested.emit()
		get_viewport().set_input_as_handled()

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P:
		pause_requested.emit()
		get_viewport().set_input_as_handled()

func set_viewport_rendering_enabled(enabled: bool) -> void:
	if is_instance_valid(subviewport):
		subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
	if is_instance_valid(arena_3d):
		arena_3d.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED

func start_battle(config: Dictionary) -> void:
	visible = true
	set_viewport_rendering_enabled(true)
	UIManager.set_battle_active(true)
	close_pause_menu(false)
	_apply_combat_button_layout(bool(Global.get("swap_combat_buttons")))
	_sync_parry_overlay_rect()
	if threat_badge:
		threat_badge.visible = false
		threat_badge.modulate = Color.WHITE
	if _reticle:
		_reticle.clear_all()
	if _tut_banner:
		_tut_banner.visible = false
	if parry_cue_banner:
		parry_cue_banner.visible = false
		parry_cue_banner.scale = Vector2.ONE
	if parry_edge_flash:
		parry_edge_flash.visible = false
	if not bool(config.get("is_tutorial", false)) and Global.sync_rate >= 80.0:
		_on_passive_triggered("⚡ SYNAPSE OVERDRIVE (%d%%): +15%% COMPUTE & ULTIMATE CHARGE" % int(Global.sync_rate), Color(0.20, 0.92, 1.0))
	if not bool(config.get("is_tutorial", false)):
		for pill in NetHubBuffService.get_active_buff_pills():
			_on_passive_triggered(str(pill.get("full", "")), pill.get("color", Color.WHITE) as Color)
	threat_countdown = 0.0
	_parry_flash_timer = 0.0
	_current_threat_name = ""
	_last_cast_ready = false
	touch_active = false
	_touch_finger_id = -1
	_active_touch_controls.clear()
	_set_guard_lit(false)
	if btn_guard:
		btn_guard.modulate = Color.WHITE
		btn_guard.text = "PARRY\nTAP TO BLOCK"
	if _guard_cd_bar:
		_guard_cd_bar.visible = false
	if _guard_parry_ring:
		_guard_parry_ring.visible = false
	if btn_shoot:
		btn_shoot.modulate = Color.WHITE
		var cid_now: String = Global.get_character_id()
		if cid_now == "irene":
			btn_shoot.text = "QUICKSHOT\nHOLD: AUTO"
		elif cid_now == "sera":
			btn_shoot.text = "MARK SHOT\nHOLD: AUTO"
		elif cid_now == "rook":
			btn_shoot.text = "ANCHOR SHOT\nHOLD: AUTO"
		else:
			btn_shoot.text = "PULSE SHOT\nHOLD: AUTO"
	_update_player_hp()
	_reset_passive_strip()
	if _shoot_charge_bar:
		_shoot_charge_bar.visible = false
	if debug_panel:
		debug_panel.visible = false
	if cam_debug_panel and cam_debug_panel.visible:
		_close_camera_debug_panel()
	current_battle_config = config.duplicate(true)
	_battle_deck_queue.clear()
	current_hand.clear()
	var guaranteed = config.get("guaranteed_prompts", [])
	var is_free_deck: bool = bool(config.get("is_tutorial", false)) or bool(config.get("is_chip_tutorial", false)) or bool(config.get("is_sandbox", false))
	var enforce_stock: bool = (not is_free_deck) and Global.is_net_shop_online()
	if guaranteed is Array:
		for gp in guaranteed:
			var gnorm := PromptData.normalize_name(str(gp))
			if (not enforce_stock) or Global.get_prompt_stock(gnorm) > 0:
				_battle_deck_queue.append(gnorm)
	var lo_prompts: Array = Global.get_battle_spawnable_loadout_prompts(enforce_stock)
	if not is_free_deck and lo_prompts.size() > 1:
		lo_prompts.shuffle()
	for p in lo_prompts:
		var norm := PromptData.normalize_name(str(p))
		_battle_deck_queue.append(norm)
	_prune_depleted_hand_and_refill()

	arena_3d.setup_battle(config)
	_no_chips_mode = bool(config.get("no_chips", false))
	_chip_tut_step = 0
	_tut_run_gen += 1
	_tut_waiting_order_drawer = false
	_tut_wait_phase = ""
	if _tut_overlay:
		_tut_overlay.cancel()
	if bool(config.get("is_tutorial", false)):
		_tut_mode = "basic"
	elif bool(config.get("is_chip_tutorial", false)):
		_tut_mode = "chip"
	elif bool(config.get("is_tile_tutorial", false)):
		_tut_mode = "tile"
	elif bool(config.get("is_element_tutorial", false)):
		_tut_mode = "element"
	else:
		_tut_mode = ""
	if compute_bar and compute_bar.get_parent():
		compute_bar.get_parent().visible = not _no_chips_mode
	if btn_cast_prompt:
		btn_cast_prompt.visible = not _no_chips_mode
	if btn_order:
		btn_order.visible = not _no_chips_mode
	if center_holo_card:
		center_holo_card.visible = not _no_chips_mode
	if btn_pause_order:
		btn_pause_order.visible = not _no_chips_mode
	_refresh_hand_ui()
	_update_player_hp()
	_ensure_p4().update_overdrive_btn()
	if _tut_mode != "" and not arena_3d.intro_active:
		call_deferred("_begin_guided_tutorial", _tut_run_gen)

func _place_reticle() -> void:
	if _reticle == null or arena_3d == null or not is_instance_valid(arena_3d.hero_sprite) or arena_3d.camera == null:
		return
	var p: Vector2 = arena_3d.camera.unproject_position(arena_3d.hero_sprite.global_position + Vector3(0.0, 0.55, 0.0))
	var ratio := Vector2(vp_cont.size.x / maxf(1.0, float(subviewport.size.x)), vp_cont.size.y / maxf(1.0, float(subviewport.size.y)))
	_reticle.global_position = vp_cont.global_position + p * ratio
	if _pa_ready_banner and _pa_ready_banner.visible:
		_reticle.safe_bottom_y = _pa_ready_banner.global_position.y - 8.0
	else:
		_reticle.safe_bottom_y = vp_cont.global_position.y + vp_cont.size.y - 16.0

func _process(delta: float) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active or arena_3d.is_paused:
		if _status_border and is_instance_valid(_status_border):
			_status_border.visible = false
		return
	_update_status_warning_border(delta)

	if _tut_mode == "basic" and _tut_wait_phase == "wait_parry":
		var p_hts: Dictionary = arena_3d.get_hero_threat_state() if arena_3d.has_method("get_hero_threat_state") else {}
		if bool(p_hts.get("active", false)) and bool(p_hts.get("on_hero_tile", false)) and bool(p_hts.get("in_parry_window", false)) and float(p_hts.get("time_left", 9.0)) <= 0.17:
			_tut_wait_phase = ""
			_on_tutorial_step_changed(0, "", "")
			_show_basic_tut_step_3(_tut_run_gen)
			return

	if _tut_mode == "basic" and _tut_wait_phase == "wait_ult" and arena_3d.get_charge_pct() >= 1.0:
		_tut_wait_phase = ""
		_on_tutorial_step_changed(0, "", "")
		_show_basic_tut_step_4(_tut_run_gen)
		return

	_sync_parry_overlay_rect()
	if _parry_flash_timer > 0.0:
		_parry_flash_timer = maxf(0.0, _parry_flash_timer - delta)
	_ensure_p4().update_overdrive_btn()
	if touch_active and not _hold_moved and not _hold_tooltip_shown:
		_hold_timer += delta
		if _hold_timer >= 0.55:
			_hold_tooltip_shown = _ensure_p4().show_tile_tooltip_at(touch_start)

	var cp = arena_3d.compute_pct
	if compute_bar:
		compute_bar.value = cp
	_update_battle_exp_bar()

	var req_cost: float = _get_head_compute_cost()
	var is_locked: bool = (arena_3d.prompt_lock_timer > 0.0)
	var allow_restore: bool = (current_hand.size() > 0 and PromptData.normalize_name(str(current_hand[0])) == "Restore")
	var pa_head: Dictionary = ProgramAdvanceEngine.check_head_stack(current_hand)
	var is_ready: bool = (not _no_chips_mode) and (not current_hand.is_empty()) and (cp >= req_cost) and (not is_locked or allow_restore)
	if _chip_tut_step == 1 and btn_order and cp >= req_cost:
		var op := 1.0 + sin(Time.get_ticks_msec() * 0.014) * 0.08
		btn_order.pivot_offset = btn_order.size * 0.5
		btn_order.scale = Vector2(op, op)
	elif btn_order and btn_order.scale != Vector2.ONE:
		btn_order.scale = Vector2.ONE
	if _chip_tut_step == 2 and btn_cast_prompt:
		var cpulse := 1.0 + sin(Time.get_ticks_msec() * 0.014) * 0.08
		btn_cast_prompt.pivot_offset = btn_cast_prompt.size * 0.5
		btn_cast_prompt.scale = Vector2(cpulse, cpulse)
	elif btn_cast_prompt and btn_cast_prompt.scale != Vector2.ONE:
		btn_cast_prompt.scale = Vector2.ONE
	if is_ready:
		var pulse = sin(Time.get_ticks_msec() * 0.008) * 0.15 + 0.85
		if compute_bar:
			compute_bar.modulate = Color(0.2 * pulse, 1.0 * pulse, 0.4 * pulse)
		if compute_status:
			compute_status.text = "%d%% READY" % int(req_cost)
			compute_status.modulate = Color(0.3 * pulse, 1.2 * pulse, 0.5 * pulse)
	else:
		if compute_bar:
			compute_bar.modulate = Color(0.3, 0.75, 1.0)
		if compute_status:
			compute_status.text = "%d/%d%%" % [int(cp), int(req_cost)] if not current_hand.is_empty() else "EMPTY"
			compute_status.modulate = Color(0.65, 0.85, 1.0)

	if is_ready != _last_cast_ready or is_locked:
		var became_ready: bool = (is_ready and not _last_cast_ready)
		_update_cast_btn_ready_state(is_ready, is_locked and not allow_restore, not pa_head.is_empty())
		if became_ready:
			if not pa_head.is_empty():
				SoundManager.play_pa_ready()
			else:
				SoundManager.play_prompt_ready()
			if btn_cast_prompt:
				_punch_btn(btn_cast_prompt)
	_update_super_combo_banner(pa_head)

	var is_low_hp: bool = (Global.hp > 0 and float(Global.hp) / float(maxi(1, ModService.get_battle_max_hp())) <= 0.25)
	if is_low_hp:
		_low_hp_beep_timer -= delta
		if _low_hp_beep_timer <= 0.0:
			_low_hp_beep_timer = 2.2
			SoundManager.play_low_hp_beep()
	else:
		_low_hp_beep_timer = 0.0

	var charge_pct_now: float = arena_3d.get_charge_pct() if arena_3d else 0.0
	var hype_lvl: float = 0.0
	if charge_pct_now >= 1.0 or not pa_head.is_empty() or is_low_hp:
		hype_lvl = 1.0
	elif is_ready or charge_pct_now >= 0.75:
		hype_lvl = 0.40
	var is_muffled_now: bool = (arena_3d.think_mode or (is_locked and not allow_restore))
	SoundManager.set_bgm_state(hype_lvl, is_low_hp, is_muffled_now)
	_update_ult_aura_frame(charge_pct_now >= 1.0 and arena_3d != null and arena_3d.is_battle_active)

	if enemy_hp_container:
		var has_alive_enemy: bool = false
		if arena_3d and arena_3d.enemies.size() > 0:
			for en in arena_3d.enemies:
				if en.get("alive", true):
					has_alive_enemy = true
					var ehp: int = int(en.get("hp", 0))
					var emax: int = int(en.get("max_hp", 100))
					var ename: String = str(en.get("name", "VIRUS")).to_upper()
					if enemy_name_lbl:
						enemy_name_lbl.text = ename
					if enemy_hp_bar:
						enemy_hp_bar.max_value = emax
						enemy_hp_bar.value = ehp
					if enemy_hp_text:
						enemy_hp_text.text = "%d/%d" % [ehp, emax]
					break
		enemy_hp_container.visible = has_alive_enemy
		if _vs_divider:
			_vs_divider.visible = has_alive_enemy and (threat_badge == null or not threat_badge.visible)

	var hts: Dictionary = arena_3d.get_hero_threat_state() if arena_3d.has_method("get_hero_threat_state") else {}
	var active_threat: bool = bool(hts.get("active", false))
	var on_hero_tile: bool = bool(hts.get("on_hero_tile", false))
	var in_parry_window: bool = bool(hts.get("in_parry_window", false))
	var t_left: float = float(hts.get("time_left", 0.0))
	var t_max: float = maxf(0.01, float(hts.get("max_time", 1.0)))
	var t_name: String = str(hts.get("threat_name", _current_threat_name))

	if active_threat:
		threat_countdown = t_left
		threat_max_dur = t_max
		if t_name != "":
			_current_threat_name = t_name
	elif threat_countdown > 0.0:
		threat_countdown = maxf(0.0, threat_countdown - delta)
		if threat_countdown > 0.0:
			active_threat = true
			on_hero_tile = true
			t_left = threat_countdown
			t_max = maxf(0.01, threat_max_dur)
			t_name = _current_threat_name if _current_threat_name != "" else "ATTACK"
			in_parry_window = (t_left <= arena_3d.PARRY_WINDOW_SEC)
		else:
			_current_threat_name = ""

	if threat_badge:
		threat_badge.visible = active_threat
		if active_threat:
			if threat_bar:
				threat_bar.max_value = t_max
				threat_bar.value = t_left
			if _threat_zone and _threat_zone_fill:
				_threat_zone.visible = true
				_threat_zone_fill.anchor_right = clampf(arena_3d.PARRY_WINDOW_SEC / t_max, 0.1, 0.9)
				var zp: float = sin(Time.get_ticks_msec() * 0.012) * 0.5 + 0.5
				_threat_zone_fill.color = Color(0.25, 1.0, 0.52, (0.80 + zp * 0.20) if in_parry_window else 0.45)
			if on_hero_tile and in_parry_window:
				if threat_label:
					threat_label.text = "★ PARRY! %.1fs" % t_left
				threat_badge.modulate = Color(0.35, 1.35, 0.55)
			elif on_hero_tile:
				if threat_label:
					var parts: PackedStringArray = t_name.strip_edges().split(" ", false)
					var short_t: String = parts[parts.size() - 1].substr(0, 7) if not parts.is_empty() else "ATK"
					threat_label.text = "◆ %s %.1fs" % [short_t, t_left]
				threat_badge.modulate = Color(1.0, 0.55, 0.45)
			else:
				if threat_label:
					var parts_o: PackedStringArray = t_name.strip_edges().split(" ", false)
					var short_o: String = parts_o[parts_o.size() - 1].substr(0, 7) if not parts_o.is_empty() else "ATK"
					threat_label.text = "◇ %s %.1fs" % [short_o, t_left]
				threat_badge.modulate = Color(0.68, 0.80, 0.94, 0.85)
		else:
			threat_badge.modulate = Color.WHITE

	var ticks_ms: float = float(Time.get_ticks_msec())
	var parry_pulse: float = sin(ticks_ms * 0.028) * 0.5 + 0.5
	if active_threat and on_hero_tile:
		_parry_flash_timer = 0.0
		var zone_ratio: float = clampf(arena_3d.PARRY_WINDOW_SEC / t_max, 0.14, 0.88)
		var time_ratio: float = clampf(t_left / t_max, 0.0, 1.0)
		if parry_zone_rect:
			parry_zone_rect.anchor_right = zone_ratio
		if parry_zone_divider:
			parry_zone_divider.anchor_left = zone_ratio
			parry_zone_divider.anchor_right = zone_ratio
		if parry_fill_rect:
			parry_fill_rect.anchor_right = time_ratio
		if parry_cue_banner:
			parry_cue_banner.visible = true
			parry_cue_banner.pivot_offset = parry_cue_banner.size * 0.5
		if in_parry_window:
			if parry_cue_label:
				parry_cue_label.text = "★ PARRY NOW!  %.1fs ★" % t_left
				parry_cue_label.modulate = Color(0.55, 1.0, 0.65)
			if parry_fill_rect:
				parry_fill_rect.color = Color(0.28, 1.0, 0.52, 1.0)
			if _parry_banner_sb:
				_parry_banner_sb.bg_color = Color(0.03, 0.18, 0.10, 0.96)
				_parry_banner_sb.border_color = Color(0.32, 1.0, 0.55, 1.0)
			if parry_cue_banner:
				var s: float = 1.03 + parry_pulse * 0.04
				parry_cue_banner.scale = Vector2(s, s)
			if parry_edge_flash and _parry_edge_sb:
				parry_edge_flash.visible = true
				_parry_edge_sb.set_border_width_all(6)
				_parry_edge_sb.border_color = Color(0.25, 1.0, 0.52, 0.62 + parry_pulse * 0.30)
		else:
			var windup_span: float = maxf(0.05, t_max - arena_3d.PARRY_WINDOW_SEC)
			var w_prog: float = clampf(1.0 - (t_left - arena_3d.PARRY_WINDOW_SEC) / windup_span, 0.0, 1.0)
			if parry_cue_label:
				parry_cue_label.text = "▲ INCOMING: %s  %.1fs" % [t_name, t_left]
				parry_cue_label.modulate = Color(1.0, 0.88, 0.55)
			if parry_fill_rect:
				parry_fill_rect.color = Color(1.0, 0.36, 0.22, 0.95).lerp(Color(1.0, 0.82, 0.22, 1.0), w_prog)
			if _parry_banner_sb:
				_parry_banner_sb.bg_color = Color(0.14, 0.04, 0.06, 0.92)
				_parry_banner_sb.border_color = Color(1.0, 0.45, 0.22, 0.95)
			if parry_cue_banner:
				parry_cue_banner.scale = Vector2.ONE
			if parry_edge_flash and _parry_edge_sb:
				parry_edge_flash.visible = true
				_parry_edge_sb.set_border_width_all(3)
				_parry_edge_sb.border_color = Color(1.0, 0.30, 0.22, 0.25 + parry_pulse * 0.15)
	elif _parry_flash_timer > 0.0:
		if parry_edge_flash:
			parry_edge_flash.visible = false
		if parry_cue_banner:
			parry_cue_banner.visible = true
			parry_cue_banner.scale = Vector2.ONE
		if parry_cue_label:
			parry_cue_label.text = "★ PARRY COUNTER! +25% ⚡"
			parry_cue_label.modulate = Color(0.55, 1.0, 0.80)
		if parry_fill_rect:
			parry_fill_rect.anchor_right = 1.0
			parry_fill_rect.color = Color(0.35, 1.0, 0.72, 1.0)
		if _parry_banner_sb:
			_parry_banner_sb.bg_color = Color(0.03, 0.16, 0.20, 0.95)
			_parry_banner_sb.border_color = Color(0.35, 1.0, 0.75, 1.0)
	else:
		if parry_edge_flash:
			parry_edge_flash.visible = false
		if parry_cue_banner:
			parry_cue_banner.visible = false
			parry_cue_banner.scale = Vector2.ONE

	if parry_cue_banner:
		parry_cue_banner.visible = false
	if _reticle:
		var order_drawer := get_node_or_null("../OrderDrawer") as CanvasItem
		var drawer_open: bool = order_drawer != null and order_drawer.visible
		_reticle.visible = arena_3d.is_battle_active and not drawer_open
		_place_reticle()
		var _show_ret: bool = active_threat and on_hero_tile
		_reticle.set_threat(_show_ret, in_parry_window, clampf(t_left / t_max, 0.0, 1.0), clampf(arena_3d.PARRY_WINDOW_SEC / t_max, 0.14, 0.88), str(hts.get("hint", "")))
		var _m: int = 0 if not _show_ret else (2 if in_parry_window else 1)
		if _m == 1 and _prev_threat_mode == 0:
			SoundManager.play_sfx("chirp", 1.25, -8.0)
		_prev_threat_mode = _m

	if btn_guard:
		_set_guard_lit(arena_3d.hero_barrier_timer <= 0.0 and arena_3d.guard_cooldown_timer <= 0.0 and on_hero_tile and in_parry_window)
		if arena_3d.hero_barrier_timer > 0.0:
			btn_guard.text = "SHIELD ON\n%.1fs" % arena_3d.hero_barrier_timer
			if _guard_parry_ring:
				_guard_parry_ring.visible = false
			if _guard_cd_bar:
				_guard_cd_bar.visible = true
				_guard_cd_bar.max_value = 5.0 if arena_3d.hero_barrier_timer > 3.5 else (3.5 if arena_3d.hero_barrier_timer > 0.65 else 0.65)
				_guard_cd_bar.value = arena_3d.hero_barrier_timer
				if _guard_cd_fill:
					_guard_cd_fill.bg_color = Color(0.25, 0.92, 1.0, 1.0)
			btn_guard.modulate = Color(0.55, 1.25, 1.45)
		elif arena_3d.guard_cooldown_timer > 0.0:
			btn_guard.text = "PARRY\nREADY IN %.1fs" % arena_3d.guard_cooldown_timer
			if _guard_parry_ring:
				_guard_parry_ring.visible = false
			if _guard_cd_bar:
				_guard_cd_bar.visible = true
				_guard_cd_bar.max_value = arena_3d.GUARD_COOLDOWN
				_guard_cd_bar.value = arena_3d.guard_cooldown_timer
				if _guard_cd_fill:
					_guard_cd_fill.bg_color = Color(1.0, 0.72, 0.25, 1.0)
			btn_guard.modulate = Color(0.55, 0.65, 0.78, 0.85)
		else:
			if _guard_cd_bar:
				_guard_cd_bar.visible = false
				_guard_cd_bar.max_value = 0.65
			if on_hero_tile and in_parry_window:
				btn_guard.text = "TAP NOW!\nPARRY"
				btn_guard.modulate = Color.WHITE
				if _guard_lit_sb:
					var flash: float = sin(ticks_ms * 0.03) * 0.5 + 0.5
					_guard_lit_sb.bg_color = PARRY_LIT_BG.lerp(PARRY_LIT_BG_HI, flash)
				if _guard_parry_ring:
					_set_guard_ring_green(true)
					_guard_parry_ring.visible = true
					_guard_parry_ring.modulate.a = 0.65 + parry_pulse * 0.35
			elif on_hero_tile and active_threat:
				btn_guard.text = "GET READY\n%.1fs" % t_left
				btn_guard.modulate = Color(1.25, 0.8, 0.45)
				if _guard_parry_ring:
					_set_guard_ring_green(false)
					_guard_parry_ring.visible = true
					var near: float = clampf(1.0 - (t_left - arena_3d.PARRY_WINDOW_SEC) / maxf(0.2, t_max), 0.0, 1.0)
					var amber_pulse: float = sin(Time.get_ticks_msec() * (0.008 + near * 0.02)) * 0.5 + 0.5
					_guard_parry_ring.modulate.a = 0.30 + amber_pulse * 0.50
			else:
				btn_guard.text = "PARRY\nTAP TO BLOCK"
				btn_guard.modulate = Color.WHITE
				if _guard_parry_ring:
					_guard_parry_ring.visible = false

	if btn_shoot:
		var charge_pct: float = arena_3d.get_charge_pct()
		var cid: String = Global.get_character_id()
		var is_irene: bool = (cid == "irene")
		var is_sera: bool = (cid == "sera")
		if _shoot_charge_bar:
			_shoot_charge_bar.visible = (charge_pct > 0.01)
			_shoot_charge_bar.value = charge_pct * 100.0
			if _shoot_charge_fill:
				if charge_pct >= 1.0:
					_shoot_charge_fill.bg_color = Color(1.0, 0.68, 0.18, 1.0) if is_irene else (Color(0.95, 0.30, 0.42, 1.0) if is_sera else Color(1.0, 0.88, 0.25, 1.0))
				else:
					_shoot_charge_fill.bg_color = Color(0.25, 0.9, 1.0, 1.0)
		if charge_pct >= 1.0:
			var p = sin(ticks_ms * 0.02) * 0.2 + 1.2
			btn_shoot.modulate = Color(p * 1.5, p * 0.65, p * 0.78) if is_sera else Color(p * 1.5, p * 1.25, 0.35)
			btn_shoot.text = "★ GUNBLAZED!\nTAP ULTIMATE" if is_irene else ("★ CHECKMATE!\nTAP ULTIMATE" if is_sera else "★ FULL SHOT!\nTAP ULTIMATE")
		elif charge_pct > 0.01:
			btn_shoot.modulate = Color(0.65 + charge_pct * 0.45, 0.95, 1.0)
			btn_shoot.text = ("QUICKSHOT %d%%\nHOLD: AUTO" if is_irene else ("MARK SHOT %d%%\nHOLD: AUTO" if is_sera else "PULSE SHOT %d%%\nHOLD: AUTO")) % int(round(charge_pct * 100.0))
		else:
			btn_shoot.modulate = Color.WHITE
			btn_shoot.text = "QUICKSHOT\nHOLD: AUTO" if is_irene else ("MARK SHOT\nHOLD: AUTO" if is_sera else "PULSE SHOT\nHOLD: AUTO")
		if cid == "rook":
			if charge_pct >= 1.0:
				btn_shoot.text = "★ BULWARK!\nTAP ULTIMATE"
			elif charge_pct > 0.01:
				btn_shoot.text = "ANCHOR %d%%\nHOLD: AUTO" % int(round(charge_pct * 100.0))
			else:
				btn_shoot.text = "ANCHOR SHOT\nHOLD: AUTO"
	var tut_st: Dictionary = arena_3d.get_tutorial_state() if arena_3d.has_method("get_tutorial_state") else {}
	var tut_active: bool = bool(tut_st.get("active", false))
	var tut_step_cur: int = int(tut_st.get("step", 0))
	if btn_guard:
		if tut_active and tut_step_cur == 2 and on_hero_tile and in_parry_window:
			btn_guard.pivot_offset = btn_guard.size * 0.5
			var gp_s: float = 1.0 + sin(ticks_ms * 0.028) * 0.06
			btn_guard.scale = Vector2(gp_s, gp_s)
		elif btn_guard.scale != Vector2.ONE:
			btn_guard.scale = Vector2.ONE
	if btn_shoot:
		var c_pct_now: float = arena_3d.get_charge_pct()
		if tut_active and tut_step_cur == 3 and c_pct_now >= 1.0:
			btn_shoot.pivot_offset = btn_shoot.size * 0.5
			var sp_s: float = 1.0 + sin(ticks_ms * 0.025) * 0.07
			btn_shoot.scale = Vector2(sp_s, sp_s)
		elif tut_active and tut_step_cur == 3 and bool(tut_st.get("enemy_low", false)) and c_pct_now < 1.0:
			btn_shoot.text = "TAP TO CHARGE\n%d%%" % int(round(c_pct_now * 100.0))
			btn_shoot.scale = Vector2.ONE
		elif btn_shoot.scale != Vector2.ONE:
			btn_shoot.scale = Vector2.ONE

func _on_prompts_locked_changed(_lock_time: float) -> void:
	_refresh_hand_ui()

func _update_cast_btn_ready_state(is_ready: bool, is_locked: bool = false, is_pa: bool = false) -> void:
	_last_cast_ready = is_ready
	if not btn_cast_prompt:
		return
	btn_cast_prompt.disabled = false
	if is_locked:
		btn_cast_prompt.modulate = Color(0.75, 0.48, 0.42, 0.85)
	elif is_ready and is_pa:
		btn_cast_prompt.modulate = Color(1.18, 1.12, 0.72)
	elif is_ready:
		btn_cast_prompt.modulate = Color(1.08, 1.08, 1.08)
	else:
		btn_cast_prompt.modulate = Color(0.55, 0.60, 0.70, 0.85)
	if _cast_tag_lbl:
		if is_locked and arena_3d:
			_cast_tag_lbl.text = "⊘ LOCKED %.1fs" % arena_3d.prompt_lock_timer
			_cast_tag_lbl.modulate = Color(1.0, 0.55, 0.25)
		elif is_ready and is_pa:
			_cast_tag_lbl.text = "★ SUPER COMBO!"
			_cast_tag_lbl.modulate = Color(1.0, 0.92, 0.25)
		elif is_ready:
			_cast_tag_lbl.text = "⚡ CAST!"
			_cast_tag_lbl.modulate = Color(0.4, 1.2, 0.6)
		else:
			_cast_tag_lbl.text = "NEEDS %d%%" % int(round(_get_head_compute_cost()))
			_cast_tag_lbl.modulate = Color(0.65, 0.72, 0.82)

func _refresh_hand_ui() -> void:
	if arena_3d:
		arena_3d.set_prompt_queue([] if _no_chips_mode else current_hand.slice(0, 3))

	if not btn_cast_prompt:
		return
	if current_hand.is_empty():
		if _cast_art:
			_cast_art.texture = null
		if _cast_name_lbl:
			_cast_name_lbl.text = "NO PROMPTS"
			_cast_name_lbl.add_theme_color_override("font_color", Color(0.65, 0.72, 0.82))
		if _cast_dmg_lbl:
			_cast_dmg_lbl.text = "STOCK 0"
			_cast_dmg_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
		if _cast_tag_lbl:
			_cast_tag_lbl.text = "EMPTY"
			_cast_tag_lbl.modulate = Color(0.65, 0.72, 0.82)
		if holo_tag_lbl:
			holo_tag_lbl.text = "[EMPTY]"
		if holo_name_lbl:
			holo_name_lbl.text = "NO PROMPTS"
		if holo_dmg_lbl:
			holo_dmg_lbl.text = "STOCK 0"
		if holo_art_rect:
			holo_art_rect.texture = null
		btn_cast_prompt.disabled = true
		if btn_order:
			btn_order.text = "MY PROMPTS\nPICK 3"
		return

	var pid: String = str(current_hand[0])
	var pinfo: Dictionary = PromptData.get_effective_prompt(pid)
	var g_num: int = int(pinfo.get("grade", 1))
	var g_tag: String = (" %s" % PromptUpgradeService.grade_roman(g_num).substr(3)) if g_num > 1 else ""
	var p_cost: int = int(round(float(pinfo.get("compute_cost", 70.0))))
	var p_name: String = PromptData.short_name(pid) + g_tag
	var p_tag: String = str(pinfo.get("tag", "Strike"))
	var p_color: Color = PromptData.TAG_COLORS.get(p_tag, Color(0.2, 0.85, 1.0))
	var dmg: int = int(pinfo.get("dmg", pinfo.get("damage", 0)))
	var is_heal: bool = (str(pinfo.get("kind", "")) == "Heal")
	var dmg_str: String = ""
	if is_heal and dmg > 0:
		dmg_str = "+%d HP · ⚡%d%%" % [dmg, p_cost]
	elif dmg > 0:
		dmg_str = "%d DMG · ⚡%d%%" % [dmg, p_cost]
	else:
		dmg_str = "%s · ⚡%d%%" % [p_tag.to_upper(), p_cost]

	var pa: Dictionary = ProgramAdvanceEngine.check_head_stack(current_hand)
	var is_pa: bool = not pa.is_empty()
	var combo_badge: String = ""
	if not is_pa and arena_3d != null and str(arena_3d.last_chip_tag) != "":
		var c_rule: Dictionary = PromptData.evaluate_combo(str(arena_3d.last_chip_tag), p_tag)
		if not c_rule.is_empty():
			if int(c_rule.get("heal_bonus", 0)) > 0:
				combo_badge = "⚡ +%d HP!" % int(c_rule.get("heal_bonus", 25))
			elif float(c_rule.get("stun_sec", 0.0)) > 0.0:
				combo_badge = "⚡ STUN +25%!"
			else:
				combo_badge = "⚡ COMBO +35%!"
			p_color = Color(1.0, 0.85, 0.24)
	if is_pa:
		p_name = "★ PA"
		p_color = pa.get("color", Color(1.0, 0.85, 0.2)).lerp(Color(1.0, 0.90, 0.25), 0.45)
		dmg_str = "%d DMG · ⚡100%%" % int(pa.get("dmg", 115))
	elif combo_badge != "":
		dmg_str = combo_badge

	if _cast_art:
		_cast_art.texture = BnAtlas.get_chip_texture(pid)
	if _cast_name_lbl:
		_cast_name_lbl.text = p_name.to_upper()
		_cast_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.45) if is_pa else Color.WHITE)
	if _cast_dmg_lbl:
		_cast_dmg_lbl.text = dmg_str
		_cast_dmg_lbl.add_theme_color_override("font_color", p_color.lerp(Color(1.0, 0.92, 0.35), 0.5))
	if _cast_tag_lbl and not is_pa:
		if combo_badge != "":
			_cast_tag_lbl.text = "⚡ COMBO READY"
			_cast_tag_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.26))
		else:
			_cast_tag_lbl.text = "[%s]" % p_tag.to_upper()
			_cast_tag_lbl.add_theme_color_override("font_color", p_color)

	if holo_tag_lbl:
		if _is_inventory_consuming_battle():
			holo_tag_lbl.text = "[%s] x%d" % [p_tag.to_upper(), Global.get_prompt_stock(pid)]
		else:
			holo_tag_lbl.text = "[%s]" % p_tag.to_upper()
		holo_tag_lbl.add_theme_color_override("font_color", p_color)
	if holo_art_rect:
		holo_art_rect.texture = BnAtlas.get_chip_texture(pid)
	if holo_name_lbl:
		holo_name_lbl.text = p_name.to_upper()
		holo_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.45) if is_pa else Color.WHITE)
	if holo_dmg_lbl:
		holo_dmg_lbl.text = dmg_str
		holo_dmg_lbl.add_theme_color_override("font_color", p_color.lerp(Color(1.0, 0.92, 0.35), 0.5))
	if center_holo_card:
		var base_h := ThemeKit.unwrap(center_holo_card.get_theme_stylebox("panel"))
		var hsb := (base_h as StyleBoxFlat).duplicate() as StyleBoxFlat if (base_h is StyleBoxFlat) else StyleBoxFlat.new()
		hsb.bg_color = Color(0.08, 0.06, 0.02, 0.96) if is_pa else Color(0.03, 0.07, 0.14, 0.96)
		hsb.set_border_width_all(2)
		hsb.border_color = p_color
		hsb.set_corner_radius_all(8)
		hsb.shadow_color = Color(p_color.r, p_color.g, p_color.b, 0.4)
		hsb.shadow_size = 6
		center_holo_card.add_theme_stylebox_override("panel", hsb)
	if btn_order:
		btn_order.text = "MY PROMPTS\nPICK 3"

	var sb := _cast_base_sb.duplicate() as StyleBoxFlat if _cast_base_sb else StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.08, 0.03, 0.96) if is_pa else Color(0.04, 0.09, 0.19, 0.96)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 3
	sb.border_color = p_color
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(p_color.r, p_color.g, p_color.b, 0.55 if is_pa else 0.35)
	sb.shadow_size = 7 if is_pa else 5
	btn_cast_prompt.add_theme_stylebox_override("normal", sb)

	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color(0.09, 0.18, 0.32, 0.98)
	sb_hover.border_color = Color.WHITE
	btn_cast_prompt.add_theme_stylebox_override("hover", sb_hover)

	var sb_pressed := sb.duplicate() as StyleBoxFlat
	sb_pressed.bg_color = Color(0.15, 0.28, 0.48, 0.98)
	btn_cast_prompt.add_theme_stylebox_override("pressed", sb_pressed)

	var sb_disabled := sb.duplicate() as StyleBoxFlat
	sb_disabled.bg_color = Color(0.03, 0.05, 0.10, 0.85)
	sb_disabled.border_color = Color(p_color.r * 0.45, p_color.g * 0.45, p_color.b * 0.45, 0.65)
	sb_disabled.shadow_size = 0
	btn_cast_prompt.add_theme_stylebox_override("disabled", sb_disabled)

	var req_cost: float = _get_head_compute_cost()
	var is_locked: bool = (arena_3d != null and arena_3d.prompt_lock_timer > 0.0 and PromptData.normalize_name(pid) != "Restore")
	var is_ready: bool = (arena_3d != null and arena_3d.compute_pct >= req_cost and not is_locked)
	_update_cast_btn_ready_state(is_ready, is_locked, is_pa)

func _trigger_prompt_not_ready_feedback() -> void:
	SoundManager.play_prompt_not_ready()
	if btn_cast_prompt and is_instance_valid(btn_cast_prompt):
		var base_mod: Color = btn_cast_prompt.modulate
		btn_cast_prompt.modulate = Color(1.25, 0.42, 0.42, 1.0)
		var base_x: float = btn_cast_prompt.position.x
		var tw := create_tween()
		tw.tween_property(btn_cast_prompt, "position:x", base_x - 6.0, 0.035)
		tw.tween_property(btn_cast_prompt, "position:x", base_x + 6.0, 0.045)
		tw.tween_property(btn_cast_prompt, "position:x", base_x - 4.0, 0.035)
		tw.tween_property(btn_cast_prompt, "position:x", base_x, 0.035)
		tw.parallel().tween_property(btn_cast_prompt, "modulate", base_mod, 0.14)

func _get_head_compute_cost() -> float:
	if current_hand.is_empty():
		return 100.0
	if current_hand.size() >= 3 and not ProgramAdvanceEngine.check_head_stack(current_hand).is_empty():
		return 100.0
	return PromptData.get_compute_cost(str(current_hand[0]))

func _is_inventory_consuming_battle() -> bool:
	# Option A: 10-card Battle Deck recharges FREE every battle so players never hoard fun cards!
	# Backpack stock still controls how many copies can be slotted (max 3) & fuels Upgrades/Recycler.
	return false

func _has_prompt_stock(pid: String) -> bool:
	if not _is_inventory_consuming_battle():
		return true
	return Global.get_prompt_stock(pid) > 0

func _prune_depleted_hand_and_refill() -> void:
	if _is_inventory_consuming_battle():
		var kept_hand: Array = []
		var seen_counts: Dictionary = {}
		for raw_p in current_hand:
			var p := PromptData.normalize_name(str(raw_p))
			var stock := Global.get_prompt_stock(p)
			var cnt := int(seen_counts.get(p, 0))
			if cnt < stock:
				kept_hand.append(p)
				seen_counts[p] = cnt + 1
		current_hand = kept_hand
		var kept_queue: Array = []
		for raw_q in _battle_deck_queue:
			var q := PromptData.normalize_name(str(raw_q))
			if Global.get_prompt_stock(q) > 0:
				kept_queue.append(q)
		_battle_deck_queue = kept_queue

	var hand_cap: int = 6 if Global.get_character_id() == "sera" else 5
	var safety := _battle_deck_queue.size() + 12
	while current_hand.size() < hand_cap and not _battle_deck_queue.is_empty() and safety > 0:
		safety -= 1
		var cand := PromptData.normalize_name(str(_battle_deck_queue.pop_front()))
		if not _has_prompt_stock(cand):
			continue
		if _is_inventory_consuming_battle():
			var in_hand := 0
			for h in current_hand:
				if PromptData.normalize_name(str(h)) == cand:
					in_hand += 1
			if in_hand >= Global.get_prompt_stock(cand):
				_battle_deck_queue.append(cand)
				continue
		current_hand.append(cand)

func _on_slot_cast(idx: int) -> void:
	if idx < 0 or idx >= current_hand.size():
		return
	if idx == 0 and current_hand.size() >= 3:
		var pa = ProgramAdvanceEngine.check_head_stack(current_hand)
		if not pa.is_empty():
			var cast_ids: Array = [str(current_hand[0]), str(current_hand[1]), str(current_hand[2])]
			if arena_3d and arena_3d.cast_program_advance(pa):
				Global.record_quest_progress("prompt_cast", 3)
				if _chip_tut_step == 2:
					_chip_tut_step = 0
					_on_tutorial_step_changed(0, "", "")
				for _k in range(3):
					current_hand.remove_at(0)
				for cpid in cast_ids:
					if _is_inventory_consuming_battle():
						Global.consume_prompt_from_collection(cpid, 1)
					if _has_prompt_stock(cpid):
						_battle_deck_queue.append(PromptData.normalize_name(cpid))
				_prune_depleted_hand_and_refill()
				_refresh_hand_ui()
			else:
				_trigger_prompt_not_ready_feedback()
			return
	var pid = str(current_hand[idx])
	if arena_3d and arena_3d.cast_prompt(pid):
		Global.record_quest_progress("prompt_cast", 1)
		if _chip_tut_step == 2:
			_chip_tut_step = 0
			_on_tutorial_step_changed(0, "", "")
		if _is_inventory_consuming_battle():
			Global.consume_prompt_from_collection(pid, 1)
		current_hand.remove_at(idx)
		if _has_prompt_stock(pid):
			_battle_deck_queue.append(PromptData.normalize_name(pid))
		_prune_depleted_hand_and_refill()
		_refresh_hand_ui()
	else:
		_trigger_prompt_not_ready_feedback()

func _update_player_hp() -> void:
	if _player_hp_lbl:
		var ag_up: String = Global.shown_agent_name().to_upper()
		if ag_up.length() > 10:
			ag_up = ag_up.substr(0, 9) + "…"
		_player_hp_lbl.text = ag_up
	var bmax: int = ModService.get_battle_max_hp()
	if player_hp_bar:
		player_hp_bar.max_value = bmax
		player_hp_bar.value = Global.hp
	if player_hp_text:
		player_hp_text.text = "%d/%d" % [Global.hp, bmax]

func _on_player_hit(_dmg: int, _rem_hp: int) -> void:
	_update_player_hp()

func _apply_combat_button_layout(swapped: bool) -> void:
	var deck_hbox := get_node_or_null("RootVBox/Controls/DeckHBox") as HBoxContainer
	if deck_hbox == null:
		return
	var left_wing := deck_hbox.get_node_or_null("LeftWing") as Control
	var right_wing := deck_hbox.get_node_or_null("RightWing") as Control
	if left_wing == null or right_wing == null:
		return
	if swapped:
		deck_hbox.move_child(right_wing, 0)
		deck_hbox.move_child(left_wing, 1)
	else:
		deck_hbox.move_child(left_wing, 0)
		deck_hbox.move_child(right_wing, 1)

func _on_threat_telegraphed(threat_name: String, duration: float) -> void:
	_current_threat_name = threat_name
	SoundManager.play_telegraph_warn()
	if threat_badge:
		threat_badge.visible = true
		threat_badge.modulate = Color.WHITE
	if threat_label:
		threat_label.text = "! %s %.1fs" % [threat_name, duration]
	threat_max_dur = duration
	threat_countdown = duration
	if threat_bar:
		threat_bar.max_value = duration
		threat_bar.value = duration

func _on_parry_window_entered(threat_name: String, time_left: float) -> void:
	_current_threat_name = threat_name
	threat_countdown = time_left

func _on_parry_success() -> void:
	if _tut_mode == "basic" and _tut_wait_phase == "wait_parry":
		_tut_wait_phase = "wait_ult"
		_on_tutorial_step_changed(3, "BUILD CHARGE", "Nice parry! Keep firing to fill Charge to 100% for your Ultimate!")
	if _reticle:
		_reticle.flash_success()
	_current_threat_name = ""
	_parry_flash_timer = 0.65
	if threat_badge:
		threat_badge.visible = false
		threat_badge.modulate = Color.WHITE
	if parry_edge_flash:
		parry_edge_flash.visible = false
	threat_countdown = 0.0
	if _guard_parry_ring:
		_guard_parry_ring.visible = false
	if btn_guard:
		btn_guard.modulate = Color.WHITE

func _on_counter_hit(_enemy_name: String) -> void:
	_current_threat_name = ""
	if threat_badge:
		threat_badge.visible = false
		threat_badge.modulate = Color.WHITE
	if parry_edge_flash:
		parry_edge_flash.visible = false
	threat_countdown = 0.0
	if _guard_parry_ring:
		_guard_parry_ring.visible = false
	if btn_guard:
		btn_guard.modulate = Color.WHITE

func _on_battle_won(rewards: Dictionary) -> void:
	_cancel_guided_tutorial()
	if _reticle:
		_reticle.clear_all()
		_reticle.visible = false
	if _tut_banner:
		_tut_banner.visible = false
	if btn_guard:
		btn_guard.scale = Vector2.ONE
	if btn_shoot:
		btn_shoot.scale = Vector2.ONE
	battle_finished.emit(true, rewards)

func _on_battle_lost() -> void:
	_cancel_guided_tutorial()
	if _reticle:
		_reticle.clear_all()
		_reticle.visible = false
	if _tut_banner:
		_tut_banner.visible = false
	if btn_guard:
		btn_guard.scale = Vector2.ONE
	if btn_shoot:
		btn_shoot.scale = Vector2.ONE
	battle_finished.emit(false, {})

var _tut_mode: String = ""
var _tut_run_gen: int = 0
var _tut_move_rc: Vector2i = Vector2i(-1, -1)
var _tut_waiting_order_drawer: bool = false
var _tut_wait_phase: String = ""
var _no_chips_mode: bool = false
var _chip_tut_step: int = 0
var _tut_director: HudTutorialDirector = null
var _dbg_ctrl: HudDebugController = null
var _p4_helper: HudPhase4Helper = null
var _hold_timer: float = 0.0
var _hold_moved: bool = false
var _drag_stepped: bool = false
var _hold_tooltip_shown: bool = false

func _ensure_p4() -> HudPhase4Helper:
	if _p4_helper == null:
		_p4_helper = HudPhase4Helper.new(self)
	return _p4_helper

func _ensure_tut() -> HudTutorialDirector:
	if _tut_director == null:
		_tut_director = HudTutorialDirector.new(self)
	return _tut_director

func _ensure_dbg() -> HudDebugController:
	if _dbg_ctrl == null:
		_dbg_ctrl = HudDebugController.new(self)
	return _dbg_ctrl

func _cancel_guided_tutorial(clear_pause: bool = true) -> void:
	_ensure_tut()._cancel_guided_tutorial(clear_pause)

func is_chip_tutorial_waiting_drawer() -> bool:
	return _ensure_tut().is_chip_tutorial_waiting_drawer()

func notify_order_drawer_closed() -> void:
	_ensure_tut().notify_order_drawer_closed()

func _on_arena_intro_finished() -> void:
	_ensure_tut()._on_arena_intro_finished()

func _begin_guided_tutorial(gen: int) -> void:
	_ensure_tut()._begin_guided_tutorial(gen)

func _on_guided_tut_tapped(step_id: String) -> void:
	_ensure_tut()._on_guided_tut_tapped(step_id)

func _on_tutorial_step_changed(step: int, title: String = "", instruction: String = "") -> void:
	_ensure_tut()._on_tutorial_step_changed(step, title, instruction)

func _show_basic_tut_step_3(gen: int) -> void:
	_ensure_tut()._show_basic_tut_step_3(gen)

func _show_basic_tut_step_4(gen: int) -> void:
	_ensure_tut()._show_basic_tut_step_4(gen)

func _close_camera_debug_panel() -> void:
	_ensure_dbg()._close_camera_debug_panel()

func _sync_shoot_ultimate_visual() -> void:
	_ensure_tut()._sync_shoot_ultimate_visual()

func _setup_tuning_panel() -> void:
	_ensure_dbg()._setup_tuning_panel()

func _setup_debug_panel() -> void:
	_ensure_dbg()._setup_debug_panel()

func _sync_cam_debug_ui() -> void:
	_ensure_dbg()._sync_cam_debug_ui()

func _update_cam_readout_only() -> void:
	_ensure_dbg()._update_cam_readout_only()

func _update_ult_aura_frame(active: bool) -> void:
	if _ult_aura_frame == null:
		return
	_ult_aura_frame.visible = active
	if not active or _ult_aura_sb == null:
		return
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.001 * 14.451)
	var col := Color(1.0, 0.85, 0.25)
	match Global.get_character_id():
		"irene": col = Color(1.0, 0.55, 0.16)
		"sera": col = Color(1.0, 0.24, 0.55)
		"rook": col = Color(0.18, 0.94, 0.72)
	_ult_aura_sb.bg_color = Color(col.r, col.g, col.b, 0.06 + pulse * 0.07)
	_ult_aura_sb.border_color = Color(col.r, col.g, col.b, 0.65 + pulse * 0.35)

# ---------------------------------------------------------------------------
# Arena Status Caution-Tape Border (all 4 sides, full screen width)
# ---------------------------------------------------------------------------
var _status_tapes: Array[ColorRect] = []
var _status_labels: Array[Label] = []
var _status_pulse_t: float = 0.0

func show_arena_status_warning(text: String, color: Color) -> void:
	if _status_border == null:
		return
	var pulse := 0.80 + 0.20 * sin(_status_pulse_t * 9.0)
	var tc := Color(color.r, color.g, color.b, pulse)
	var repeated := "%s   ///   %s   ///   %s" % [text, text, text]
	for bar in _status_tapes:
		if is_instance_valid(bar):
			bar.color = tc
	for lbl in _status_labels:
		if is_instance_valid(lbl):
			lbl.text = repeated
	_status_border.visible = true

func _update_status_warning_border(delta: float) -> void:
	if arena_3d == null:
		return
	_status_pulse_t += delta
	var prompt_lock: float = float(arena_3d.get("prompt_lock_timer")) if arena_3d.get("prompt_lock_timer") != null else 0.0
	var stun_t: float = float(arena_3d.get("hero_stun_timer")) if arena_3d.get("hero_stun_timer") != null else 0.0
	var poison_t: float = float(arena_3d.get("hero_poison_timer")) if arena_3d.get("hero_poison_timer") != null else 0.0
	var burn_t: float = float(arena_3d.get("hero_burn_timer")) if arena_3d.get("hero_burn_timer") != null else 0.0

	if stun_t > 0.0:
		show_arena_status_warning("⚡ AGENT STUNNED (%.1fs)" % stun_t, Color(1.0, 0.82, 0.15))
	elif prompt_lock > 0.0:
		show_arena_status_warning("▲ PROMPT DISABLED (%.1fs)" % prompt_lock, Color(1.0, 0.22, 0.25))
	elif poison_t > 0.0:
		show_arena_status_warning("⊗ AGENT POISONED (%.1fs)" % poison_t, Color(0.75, 0.25, 1.0))
	elif burn_t > 0.0:
		show_arena_status_warning("▲ AGENT BURNING (%.1fs)" % burn_t, Color(1.0, 0.45, 0.12))
	elif _status_border and is_instance_valid(_status_border):
		_status_border.visible = false

func _update_super_combo_banner(pa_head: Dictionary) -> void:
	if _pa_ready_banner == null or _pa_ready_lbl == null:
		return
	if pa_head.is_empty():
		_pa_ready_banner.visible = false
	else:
		_pa_ready_lbl.text = "★ SUPER COMBO: %s (%d DMG) ★" % [str(pa_head.get("title", "ADVANCE")), int(pa_head.get("dmg", 0))]
		var pulse := 0.82 + 0.18 * sin(Time.get_ticks_msec() * 0.01)
		_pa_ready_banner.modulate = Color(1.0, 1.0, 1.0, pulse)
		_pa_ready_banner.visible = true
