extends Control

signal battle_finished(victory: bool, rewards: Dictionary)
signal open_order_drawer_requested
signal pause_requested
signal pause_resumed
signal restart_battle_requested
signal retreat_battle_requested

@onready var root_vbox: VBoxContainer = $RootVBox
@onready var vp_cont: SubViewportContainer = $RootVBox/ViewportContainer
@onready var subviewport: SubViewport = $RootVBox/ViewportContainer/SubViewport
@onready var arena_3d: TensorArena25D = $RootVBox/ViewportContainer/SubViewport/Arena25D

# Top Status Bar
@onready var btn_pause: Button = $RootVBox/TopBar/HBox/PauseBtn
@onready var compute_bar: ProgressBar = $RootVBox/TopBar/HBox/ComputeContainer/ComputeBar
@onready var compute_status: Label = $RootVBox/TopBar/HBox/ComputeContainer/ComputeStatus
@onready var debug_btn: Button = $RootVBox/TopBar/HBox/DebugBtn

# Fonts
const FONT_BAHN: Font = preload("res://assets/fonts/bahnschrift.ttf")
const FONT_IMPACT: Font = preload("res://assets/fonts/impact.ttf")
const FONT_MONO: Font = preload("res://assets/fonts/consolab.ttf")

# Status Strip
@onready var player_hp_bar: ProgressBar = $RootVBox/StatusStrip/HBox/PlayerHpContainer/HpBar
@onready var player_hp_text: Label = $RootVBox/StatusStrip/HBox/PlayerHpContainer/HpText
@onready var threat_badge: Panel = $RootVBox/StatusStrip/HBox/ThreatBadge
@onready var threat_label: Label = $RootVBox/StatusStrip/HBox/ThreatBadge/ThreatLabel
@onready var threat_bar: ProgressBar = $RootVBox/StatusStrip/HBox/ThreatBadge/ThreatBar

# Dual Top Status Bars (Enemy HP)
@onready var enemy_hp_container: HBoxContainer = get_node_or_null("RootVBox/StatusStrip/HBox/EnemyHpContainer")
@onready var enemy_name_lbl: Label = get_node_or_null("RootVBox/StatusStrip/HBox/EnemyHpContainer/EnemyNameLbl")
@onready var enemy_hp_bar: ProgressBar = get_node_or_null("RootVBox/StatusStrip/HBox/EnemyHpContainer/EnemyHpBar")
@onready var enemy_hp_text: Label = get_node_or_null("RootVBox/StatusStrip/HBox/EnemyHpContainer/EnemyHpText")

# Bottom Combat Deck Actions (D-Pad removed: 3-column tactical ergonomic deck)
@onready var btn_cast_prompt: Button = get_node_or_null("RootVBox/Controls/DeckHBox/RightWing/CastPromptBtn") if get_node_or_null("RootVBox/Controls/DeckHBox/RightWing/CastPromptBtn") else get_node_or_null("RootVBox/Controls/DeckVBox/PromptRow/CastPromptBtn")
@onready var btn_order: Button = get_node_or_null("RootVBox/Controls/DeckHBox/RightWing/OrderBtn") if get_node_or_null("RootVBox/Controls/DeckHBox/RightWing/OrderBtn") else get_node_or_null("RootVBox/Controls/DeckVBox/PromptRow/OrderBtn")
@onready var btn_guard: Button = get_node_or_null("RootVBox/Controls/DeckHBox/LeftWing/GuardBtn") if get_node_or_null("RootVBox/Controls/DeckHBox/LeftWing/GuardBtn") else get_node_or_null("RootVBox/Controls/DeckVBox/CombatRow/GuardBtn")
@onready var btn_shoot: Button = get_node_or_null("RootVBox/Controls/DeckHBox/LeftWing/ShootBtn") if get_node_or_null("RootVBox/Controls/DeckHBox/LeftWing/ShootBtn") else get_node_or_null("RootVBox/Controls/DeckVBox/CombatRow/ShootBtn")

# Holographic Active Chip Preview Card
@onready var center_holo_card: PanelContainer = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard")
@onready var holo_tag_lbl: Label = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard/CardVBox/HoloTag")
@onready var holo_art_rect: TextureRect = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard/CardVBox/HoloArt")
@onready var holo_name_lbl: Label = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard/CardVBox/HoloName")
@onready var holo_dmg_lbl: Label = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard/CardVBox/HoloDmg")
@onready var holo_card_btn: Button = get_node_or_null("RootVBox/Controls/DeckHBox/CenterHoloCard/HoloCardBtn")

# Viewport Parry Timing Overlay
@onready var parry_overlay: Control = get_node_or_null("ParryOverlay")
@onready var parry_edge_flash: Panel = get_node_or_null("ParryOverlay/ParryEdgeFlash")
var _reticle: ParryReticle = null
var _prev_threat_mode: int = 0
@onready var parry_cue_banner: Panel = get_node_or_null("ParryOverlay/ParryCueBanner")
@onready var parry_cue_label: Label = get_node_or_null("ParryOverlay/ParryCueBanner/ParryCueLabel")
@onready var parry_zone_rect: ColorRect = get_node_or_null("ParryOverlay/ParryCueBanner/ParryTimingBar/ParryZoneRect")
@onready var parry_fill_rect: ColorRect = get_node_or_null("ParryOverlay/ParryCueBanner/ParryTimingBar/TimeFillRect")
@onready var parry_zone_divider: ColorRect = get_node_or_null("ParryOverlay/ParryCueBanner/ParryTimingBar/ZoneDivider")

# Pause Overlay
@onready var pause_overlay: Control = get_node_or_null("PauseOverlay")
@onready var pause_card: PanelContainer = get_node_or_null("PauseOverlay/Center/PauseCard")
@onready var pause_sector_label: Label = get_node_or_null("PauseOverlay/Center/PauseCard/Margin/VBox/PauseSectorLabel")
@onready var btn_pause_resume: Button = get_node_or_null("PauseOverlay/Center/PauseCard/Margin/VBox/ResumeBtn")
@onready var btn_pause_order: Button = get_node_or_null("PauseOverlay/Center/PauseCard/Margin/VBox/PauseOrderBtn")
@onready var btn_pause_restart: Button = get_node_or_null("PauseOverlay/Center/PauseCard/Margin/VBox/RestartBtn")
@onready var btn_pause_retreat: Button = get_node_or_null("PauseOverlay/Center/PauseCard/Margin/VBox/RetreatBtn")

# Cyber Battle Debug Panel
@onready var debug_panel: Panel = get_node_or_null("DebugPanel")
@onready var debug_toast: Label = get_node_or_null("DebugPanel/Margin/VBox/DebugToastLabel")
var current_battle_config: Dictionary = {}

# Active combat hand (5 prompt IDs; top 3 float above Iris's head in 3D)
var current_hand: Array = []
var threat_countdown: float = 0.0
var threat_max_dur: float = 1.0
var touch_start: Vector2 = Vector2.ZERO
var touch_active: bool = false
var _touch_finger_id: int = -1
var _active_touch_controls: Dictionary = {}
var _cast_art: TextureRect = null
var _cast_tag_lbl: Label = null
var _cast_name_lbl: Label = null
var _cast_dmg_lbl: Label = null
var _last_cast_ready: bool = false
var _current_threat_name: String = ""
var _guard_cd_bar: ProgressBar = null
var _guard_cd_fill: StyleBoxFlat = null
var _guard_parry_ring: Panel = null
var _guard_ring_sb: StyleBoxFlat = null
var _threat_zone: Control = null        # green parry zone drawn on top of the threat bar
var _threat_zone_fill: ColorRect = null
var _shoot_charge_bar: ProgressBar = null
var _shoot_charge_fill: StyleBoxFlat = null
var _parry_flash_timer: float = 0.0
var _parry_banner_sb: StyleBoxFlat = null
var _parry_edge_sb: StyleBoxFlat = null

# Live Manual Camera Debug Controller
var cam_debug_panel: Panel = null
var _cam_sliders: Dictionary = {}
var _cam_mode_btn: Button = null
var _cam_pause_btn: Button = null
var _cam_readout_lbl: Label = null
var _syncing_cam_ui: bool = false
var _cam_paused_battle: bool = false

var _dbg_taps: Array = []

## UI redesign pass (mockup "Tensor Grid battle UI redesign"): thumb-zone buttons, bigger threat badge,
## SHOOT on the left and GUARD on the right, DBG hidden (5 quick taps on the compute bar toggles it).
func _apply_ux_layout() -> void:
	var controls := get_node_or_null("RootVBox/Controls") as Control
	if controls:
		controls.custom_minimum_size = Vector2(0, 180)
	
	# Apply fonts to all action controls & labels
	if btn_guard:
		btn_guard.add_theme_font_override("font", FONT_IMPACT)
		btn_guard.add_theme_font_size_override("font_size", 14)
	if btn_shoot:
		btn_shoot.add_theme_font_override("font", FONT_IMPACT)
		btn_shoot.add_theme_font_size_override("font_size", 14)
	if btn_cast_prompt:
		btn_cast_prompt.add_theme_font_override("font", FONT_IMPACT)
		btn_cast_prompt.add_theme_font_size_override("font_size", 14)
	if btn_order:
		btn_order.add_theme_font_override("font", FONT_IMPACT)
		btn_order.add_theme_font_size_override("font_size", 13)
	if btn_pause:
		btn_pause.add_theme_font_override("font", FONT_IMPACT)
		# Pause is the most used button in a fight: give it a 56 unit (about 48 dp) touch size.
		btn_pause.custom_minimum_size = Vector2(96.0, 56.0)
		var top_bar: Control = get_node_or_null("RootVBox/TopBar") as Control
		if top_bar:
			top_bar.custom_minimum_size.y = maxf(top_bar.custom_minimum_size.y, 60.0)
	
	if holo_name_lbl:
		holo_name_lbl.add_theme_font_override("font", FONT_BAHN)
		# Long names (e.g. a Program Advance title) use two lines instead of being cut off.
		holo_name_lbl.clip_text = false
		holo_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		holo_name_lbl.max_lines_visible = 2
	if holo_dmg_lbl:
		holo_dmg_lbl.add_theme_font_override("font", FONT_IMPACT)
	if holo_tag_lbl:
		holo_tag_lbl.add_theme_font_override("font", FONT_MONO)
	
	if player_hp_text:
		player_hp_text.add_theme_font_override("font", FONT_MONO)
	if enemy_hp_text:
		enemy_hp_text.add_theme_font_override("font", FONT_MONO)
	if enemy_name_lbl:
		enemy_name_lbl.add_theme_font_override("font", FONT_BAHN)
	if compute_status:
		compute_status.add_theme_font_override("font", FONT_MONO)
	if threat_label:
		threat_label.add_theme_font_override("font", FONT_IMPACT)
	if parry_cue_label:
		parry_cue_label.add_theme_font_override("font", FONT_IMPACT)
	
	if holo_card_btn:
		holo_card_btn.pressed.connect(func():
			if not is_pause_menu_open():
				_on_slot_cast(0)
		)
	
	var strip := get_node_or_null("RootVBox/StatusStrip") as Control
	if strip:
		strip.custom_minimum_size = Vector2(0, 38)
	if threat_badge:
		threat_badge.custom_minimum_size = Vector2(110, 28)
	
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

func _ready() -> void:
	_apply_ux_layout()
	_init_cast_prompt_btn()
	_init_guard_cd_bar()
	_init_guard_parry_ring()
	_init_threat_zone()
	_init_shoot_charge_bar()
	_init_parry_overlay_styles()
	Global.theme_changed.connect(_apply_hud_theme)
	_apply_hud_theme(Global.theme_id)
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
	_reticle = ParryReticle.new()
	_reticle.name = "ParryReticle"
	add_child(_reticle)
	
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

func _init_cast_prompt_btn() -> void:
	set_meta("ui_floor_skip_size", true)   # the battle layout is hand tuned; the text floor still applies
	if not btn_cast_prompt:
		return
	btn_cast_prompt.text = ""   # the card inside the button shows the order; the scene's placeholder text was drawn underneath it
	var hbox = HBoxContainer.new()
	hbox.name = "CastHBox"
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 10.0
	hbox.offset_right = -10.0
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	_cast_art = TextureRect.new()
	_cast_art.name = "CastArt"
	_cast_art.custom_minimum_size = Vector2(44, 44)
	_cast_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cast_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cast_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_cast_art)
	
	var vbox = VBoxContainer.new()
	vbox.name = "CastVBox"
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 1)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	_cast_tag_lbl = Label.new()
	_cast_tag_lbl.name = "CastTag"
	_cast_tag_lbl.add_theme_font_size_override("font_size", 10)
	_cast_tag_lbl.clip_text = true
	_cast_tag_lbl.text = "⚡ CAST!"
	_cast_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_cast_tag_lbl)
	
	_cast_name_lbl = Label.new()
	_cast_name_lbl.name = "CastName"
	_cast_name_lbl.add_theme_font_size_override("font_size", 14)
	_cast_name_lbl.clip_text = true
	_cast_name_lbl.text = "CANNON"
	_cast_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_cast_name_lbl)
	
	_cast_dmg_lbl = Label.new()
	_cast_dmg_lbl.name = "CastDmg"
	_cast_dmg_lbl.add_theme_font_size_override("font_size", 11)
	_cast_dmg_lbl.clip_text = true
	_cast_dmg_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	_cast_dmg_lbl.text = "40 DMG"
	_cast_dmg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_cast_dmg_lbl)
	
	hbox.add_child(vbox)
	btn_cast_prompt.add_child(hbox)

func _init_guard_cd_bar() -> void:
	if not btn_guard:
		return
	_guard_cd_bar = ProgressBar.new()
	_guard_cd_bar.name = "GuardCdBar"
	_guard_cd_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guard_cd_bar.show_percentage = false
	_guard_cd_bar.visible = false
	_guard_cd_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_guard_cd_bar.offset_left = 14.0
	_guard_cd_bar.offset_right = -14.0
	_guard_cd_bar.offset_top = -12.0
	_guard_cd_bar.offset_bottom = -6.0
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.03, 0.06, 0.12, 0.9)
	bg_sb.set_corner_radius_all(3)
	_guard_cd_bar.add_theme_stylebox_override("background", bg_sb)
	_guard_cd_fill = StyleBoxFlat.new()
	_guard_cd_fill.bg_color = Color(0.2, 0.9, 1.0, 1.0)
	_guard_cd_fill.set_corner_radius_all(3)
	_guard_cd_bar.add_theme_stylebox_override("fill", _guard_cd_fill)
	btn_guard.add_child(_guard_cd_bar)

func _init_guard_parry_ring() -> void:
	if not btn_guard:
		return
	_guard_parry_ring = Panel.new()
	_guard_parry_ring.name = "GuardParryRing"
	_guard_parry_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guard_parry_ring.visible = false
	_guard_parry_ring.set_meta("tk_skip", true)   # keeps its own glow, not reshaped by ThemeKit
	_guard_parry_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	var r_sb := StyleBoxFlat.new()
	r_sb.bg_color = Color(0.15, 0.95, 0.45, 0.16)
	r_sb.border_width_left = 3
	r_sb.border_width_top = 3
	r_sb.border_width_right = 3
	r_sb.border_width_bottom = 3
	r_sb.border_color = Color(0.45, 1.0, 0.58, 1.0)
	r_sb.set_corner_radius_all(16)
	r_sb.shadow_color = Color(0.25, 1.0, 0.55, 0.78)
	r_sb.shadow_size = 10
	_guard_parry_ring.add_theme_stylebox_override("panel", r_sb)
	_guard_ring_sb = r_sb
	btn_guard.add_child(_guard_parry_ring)

## Green = tap GUARD now (inside the parry window). Amber = get ready, window is coming.
func _set_guard_ring_green(green: bool) -> void:
	if _guard_ring_sb == null:
		return
	# Green (TAP NOW) ring is drawn BEHIND the button, so only its glow shows around the edge.
	# On top, its glow covered the whole button and washed the dark "TAP NOW! PARRY" text out.
	if _guard_parry_ring:
		_guard_parry_ring.show_behind_parent = green
	if green:
		# No fill: the ring is drawn on top of the label, and a green fill would wash out the dark text.
		_guard_ring_sb.bg_color = Color(0.15, 0.95, 0.45, 0.0)
		_guard_ring_sb.border_color = Color(0.02, 0.30, 0.10, 1.0)
		_guard_ring_sb.shadow_color = Color(0.25, 1.0, 0.55, 0.78)
	else:
		_guard_ring_sb.bg_color = Color(1.0, 0.65, 0.15, 0.10)
		_guard_ring_sb.border_color = Color(1.0, 0.72, 0.25, 1.0)
		_guard_ring_sb.shadow_color = Color(1.0, 0.55, 0.15, 0.55)

## "TAP NOW! PARRY" look: bright green box, dark text, shield icon. Contrast is checked by
## scratch/qw/contrast.py: #04140A on #3DFF85 and on #7DFFAE are both above 4.5:1.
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
			_guard_lit_sb = StyleBoxFlat.new()
			var base: StyleBox = ThemeKit.unwrap(btn_guard.get_theme_stylebox("normal"))
			if base is StyleBoxFlat:
				var bf := base as StyleBoxFlat
				_guard_lit_sb.corner_radius_top_left = bf.corner_radius_top_left
				_guard_lit_sb.corner_radius_top_right = bf.corner_radius_top_right
				_guard_lit_sb.corner_radius_bottom_left = bf.corner_radius_bottom_left
				_guard_lit_sb.corner_radius_bottom_right = bf.corner_radius_bottom_right
				_guard_lit_sb.content_margin_left = bf.content_margin_left
				_guard_lit_sb.content_margin_right = bf.content_margin_right
				_guard_lit_sb.content_margin_top = bf.content_margin_top
				_guard_lit_sb.content_margin_bottom = bf.content_margin_bottom
			else:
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
		# Flat top half, then the sides curve in to a point at the bottom.
		var half: float = cx if t < 0.45 else cx * sqrt(maxf(0.0, 1.0 - pow((t - 0.45) / 0.55, 2.0)))
		if y < 2:
			half = cx - (2 - y)   # rounded top corners
		for x in range(w):
			var dx: float = absf(float(x) - cx)
			if dx <= half:
				# Thin light line down the middle so it reads as a shield, not a blob.
				var col: Color = PARRY_LIT_TEXT
				if dx < 1.0 and y > 3 and y < h - 5:
					col = Color(0.10, 0.55, 0.28, 1.0)
				img.set_pixel(x, y, col)
	_shield_icon_tex = ImageTexture.create_from_image(img)
	return _shield_icon_tex

## Green parry zone on the threat bar. The bar drains to the left, so the last
## PARRY_WINDOW_SEC of the countdown is the left slice. Tap GUARD when the bar edge is in the green.
func _init_threat_zone() -> void:
	if threat_bar == null or threat_badge == null:
		return
	_threat_zone = Control.new()
	_threat_zone.name = "ThreatParryZone"
	_threat_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_threat_zone.anchor_left = threat_bar.anchor_left
	_threat_zone.anchor_top = threat_bar.anchor_top
	_threat_zone.anchor_right = threat_bar.anchor_right
	_threat_zone.anchor_bottom = threat_bar.anchor_bottom
	_threat_zone.offset_left = threat_bar.offset_left
	_threat_zone.offset_top = threat_bar.offset_top
	_threat_zone.offset_right = threat_bar.offset_right
	_threat_zone.offset_bottom = threat_bar.offset_bottom
	_threat_zone.visible = false
	_threat_zone_fill = ColorRect.new()
	_threat_zone_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_threat_zone_fill.color = Color(0.25, 1.0, 0.52, 0.55)
	_threat_zone_fill.anchor_left = 0.0
	_threat_zone_fill.anchor_top = 0.0
	_threat_zone_fill.anchor_bottom = 1.0
	_threat_zone_fill.anchor_right = 0.3
	_threat_zone.add_child(_threat_zone_fill)
	threat_badge.add_child(_threat_zone)

func _init_shoot_charge_bar() -> void:
	if not btn_shoot:
		return
	_shoot_charge_bar = ProgressBar.new()
	_shoot_charge_bar.name = "ShootChargeBar"
	_shoot_charge_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shoot_charge_bar.show_percentage = false
	_shoot_charge_bar.visible = false
	_shoot_charge_bar.max_value = 100.0
	_shoot_charge_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_shoot_charge_bar.offset_left = 14.0
	_shoot_charge_bar.offset_right = -14.0
	_shoot_charge_bar.offset_top = -12.0
	_shoot_charge_bar.offset_bottom = -6.0
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.03, 0.06, 0.12, 0.9)
	bg_sb.set_corner_radius_all(3)
	_shoot_charge_bar.add_theme_stylebox_override("background", bg_sb)
	_shoot_charge_fill = StyleBoxFlat.new()
	_shoot_charge_fill.bg_color = Color(0.25, 0.9, 1.0, 1.0)
	_shoot_charge_fill.set_corner_radius_all(3)
	_shoot_charge_bar.add_theme_stylebox_override("fill", _shoot_charge_fill)
	btn_shoot.add_child(_shoot_charge_bar)

func _init_parry_overlay_styles() -> void:
	if parry_edge_flash:
		parry_edge_flash.set_meta("tk_skip", true)   # full-screen border flash stays a plain rectangle
	if parry_cue_banner:
		var base_b: StyleBox = parry_cue_banner.get_theme_stylebox("panel")
		if base_b is StyleBoxFlat:
			_parry_banner_sb = (base_b as StyleBoxFlat).duplicate() as StyleBoxFlat
		else:
			_parry_banner_sb = StyleBoxFlat.new()
			_parry_banner_sb.set_corner_radius_all(10)
			_parry_banner_sb.set_border_width_all(2)
		parry_cue_banner.add_theme_stylebox_override("panel", _parry_banner_sb)
	if parry_edge_flash:
		var base_e: StyleBox = parry_edge_flash.get_theme_stylebox("panel")
		if base_e is StyleBoxFlat:
			_parry_edge_sb = (base_e as StyleBoxFlat).duplicate() as StyleBoxFlat
		else:
			_parry_edge_sb = StyleBoxFlat.new()
			_parry_edge_sb.bg_color = Color(0, 0, 0, 0)
			_parry_edge_sb.set_border_width_all(6)
		parry_edge_flash.add_theme_stylebox_override("panel", _parry_edge_sb)

func clear_active_touches() -> void:
	touch_active = false
	_touch_finger_id = -1
	_active_touch_controls.clear()
	if arena_3d and arena_3d.is_charging_buster:
		arena_3d.is_charging_buster = false
		arena_3d.buster_charge_timer = 0.0

func is_pause_menu_open() -> bool:
	return pause_overlay != null and pause_overlay.visible

func open_pause_menu() -> void:
	clear_active_touches()
	if debug_panel and debug_panel.visible:
		debug_panel.visible = false
	if cam_debug_panel and cam_debug_panel.visible:
		_close_camera_debug_panel()
	if pause_sector_label:
		pause_sector_label.text = str(current_battle_config.get("name", "TENSOR ARENA")).to_upper()
	if pause_overlay:
		pause_overlay.visible = true

func close_pause_menu(emit_resume: bool = true) -> void:
	if pause_overlay and pause_overlay.visible:
		pause_overlay.visible = false
	if emit_resume:
		pause_resumed.emit()

func _apply_hud_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var acc: Color = th.get("accent", Color(0.1, 0.5, 0.9))
	for p_path in ["RootVBox/TopBar", "RootVBox/StatusStrip", "RootVBox/Controls"]:
		var pnl := get_node_or_null(p_path) as Panel
		if pnl:
			var psb: StyleBox = ThemeKit.unwrap(pnl.get_theme_stylebox("panel"))
			if psb is StyleBoxFlat:
				var pdup := (psb as StyleBoxFlat).duplicate() as StyleBoxFlat
				pdup.border_color = acc.lerp(pri, 0.45)
				pnl.add_theme_stylebox_override("panel", pdup)
	if pause_card:
		var pcsb: StyleBox = ThemeKit.unwrap(pause_card.get_theme_stylebox("panel"))
		if pcsb is StyleBoxFlat:
			var pcdup := (pcsb as StyleBoxFlat).duplicate() as StyleBoxFlat
			pcdup.border_color = pri.lerp(acc, 0.25)
			pause_card.add_theme_stylebox_override("panel", pcdup)
	for b_node in [btn_guard, btn_shoot, btn_order, btn_pause, debug_btn, btn_pause_resume, btn_pause_order, btn_pause_restart]:
		var btn := b_node as Button
		if not btn:
			continue
		var nsb: StyleBox = ThemeKit.unwrap(btn.get_theme_stylebox("normal"))
		if nsb is StyleBoxFlat:
			var hsb := (nsb as StyleBoxFlat).duplicate() as StyleBoxFlat
			hsb.bg_color = hsb.bg_color.lerp(pri, 0.18)
			hsb.border_color = hsb.border_color.lerp(Color.WHITE, 0.35)
			btn.add_theme_stylebox_override("hover", hsb)
			var psb := (nsb as StyleBoxFlat).duplicate() as StyleBoxFlat
			psb.bg_color = psb.bg_color.lerp(pri, 0.32)
			psb.border_color = Color.WHITE
			btn.add_theme_stylebox_override("pressed", psb)

func _punch_btn(btn: Button) -> void:
	if not btn: return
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
			_touch_finger_id = event.index if event is InputEventScreenTouch else -2
		return

	if (event is InputEventScreenDrag and touch_active and event.index == _touch_finger_id) or (event is InputEventMouseMotion and touch_active and _touch_finger_id == -2):
		# Swiping left no longer opens the order drawer: it moves the hero left on release. The ORDER DECK button opens it.
		return

	if (event is InputEventScreenTouch and not event.pressed and touch_active and event.index == _touch_finger_id) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and touch_active and _touch_finger_id == -2):
		var drag: Vector2 = event.position - touch_start
		touch_active = false
		_touch_finger_id = -1
		if drag.length() > 28.0:
			# Responsive Swipe gesture (3rd Person: Swipe Up = Forward, Swipe Down = Back, Left / Right = lane)
			if abs(drag.x) > abs(drag.y):
				if drag.x > 0:
					arena_3d.step_hero(0, 1)
				else:
					arena_3d.step_hero(0, -1)
			else:
				if drag.y < 0:
					arena_3d.step_hero(1, 0) # Swipe UP moves forward towards enemy
				else:
					arena_3d.step_hero(-1, 0) # Swipe DOWN moves back towards camera
		else:
			# Direct tap on player grid area via 3D camera raycast (resolution independent)
			var grid_coord = arena_3d.screen_to_grid(event.position)
			if grid_coord.x >= 0 and grid_coord.x <= arena_3d.player_max_row and grid_coord.y >= 0 and grid_coord.y < arena_3d.lanes:
				arena_3d.move_hero_to(grid_coord.x, grid_coord.y)

func _hit_battle_button(pos: Vector2) -> Button:
	for btn in [btn_shoot, btn_guard, btn_cast_prompt]:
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
		elif _active_touch_controls.has(event.index):
			var released_btn: Button = _active_touch_controls[event.index]
			_active_touch_controls.erase(event.index)
			get_viewport().set_input_as_handled()
			if released_btn == btn_shoot:
				arena_3d.release_buster()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active or arena_3d.is_paused or arena_3d.think_mode or is_pause_menu_open():
		return
	
	# Movement: WASD or Arrow Keys (3rd Person: W/Up = Forward, S/Down = Back)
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
	
	# Buster Shoot & Charge: Space or J
	if event.is_action_pressed("battle_shoot") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_J)):
		arena_3d.start_charging_buster()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("battle_shoot") or (event is InputEventKey and not event.pressed and (event.keycode == KEY_SPACE or event.keycode == KEY_J)):
		arena_3d.release_buster()
		get_viewport().set_input_as_handled()
	
	# Guard / Parry Shield: Shift or K
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SHIFT or event.keycode == KEY_K):
		arena_3d.trigger_guard()
		get_viewport().set_input_as_handled()
	
	# Prompt Cast: 1, E, F
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1 or event.keycode == KEY_E or event.keycode == KEY_F:
			_on_slot_cast(0)
			get_viewport().set_input_as_handled()
	
	# Order Drawer: Tab, O, Enter
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_TAB or event.keycode == KEY_O or event.keycode == KEY_ENTER):
		open_order_drawer_requested.emit()
		get_viewport().set_input_as_handled()
	
	# Pause Menu: P
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P:
		pause_requested.emit()
		get_viewport().set_input_as_handled()

func start_battle(config: Dictionary) -> void:
	visible = true
	close_pause_menu(false)
	_sync_parry_overlay_rect()
	if threat_badge:
		threat_badge.visible = false
		threat_badge.modulate = Color.WHITE
	if _reticle:
		_reticle.clear_all()
	if parry_cue_banner:
		parry_cue_banner.visible = false
		parry_cue_banner.scale = Vector2.ONE
	if parry_edge_flash:
		parry_edge_flash.visible = false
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
		btn_guard.text = "PARRY\nTAP TO BLOCK"   # plain words (was PARRY / SHIELD); tips and the pause card still say PARRY
	if _guard_cd_bar:
		_guard_cd_bar.visible = false
	if _guard_parry_ring:
		_guard_parry_ring.visible = false
	if btn_shoot:
		btn_shoot.modulate = Color.WHITE
		btn_shoot.text = "PULSE SHOT\nHOLD: CHARGE"
	if _shoot_charge_bar:
		_shoot_charge_bar.visible = false
	if debug_panel:
		debug_panel.visible = false
	if cam_debug_panel and cam_debug_panel.visible:
		_close_camera_debug_panel()
	current_battle_config = config.duplicate(true)
	# Initialize hand from active loadout
	var lo_prompts = Global.get_active_loadout_prompts()
	current_hand = lo_prompts.duplicate()
	if current_hand.size() < 5:
		var starters = ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"]
		for p in starters:
			if current_hand.size() >= 5: break
			if not current_hand.has(p):
				current_hand.append(p)
		while current_hand.size() < 5:
			current_hand.append("Cannon")
	if current_hand.size() > 5:
		current_hand = current_hand.slice(0, 5)
	
	arena_3d.setup_battle(config)
	_refresh_hand_ui()
	_update_player_hp()

func _place_reticle() -> void:
	if _reticle == null or arena_3d == null or not is_instance_valid(arena_3d.hero_sprite) or arena_3d.camera == null:
		return
	var p: Vector2 = arena_3d.camera.unproject_position(arena_3d.hero_sprite.global_position + Vector3(0.0, 0.55, 0.0))
	var ratio := Vector2(vp_cont.size.x / maxf(1.0, float(subviewport.size.x)), vp_cont.size.y / maxf(1.0, float(subviewport.size.y)))
	_reticle.global_position = vp_cont.global_position + p * ratio

func _process(delta: float) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active or arena_3d.is_paused:
		return
	
	_sync_parry_overlay_rect()
	if _parry_flash_timer > 0.0:
		_parry_flash_timer = maxf(0.0, _parry_flash_timer - delta)
	
	# Update single unified compute gauge
	var cp = arena_3d.compute_pct
	if compute_bar:
		compute_bar.value = cp
	
	var is_locked = (arena_3d.prompt_lock_timer > 0.0)
	var allow_restore = (current_hand.size() > 0 and PromptData.normalize_name(str(current_hand[0])) == "Restore")
	var pa_head = ProgramAdvanceEngine.check_head_stack(current_hand)
	var is_ready = (cp >= 50.0) and (not is_locked or allow_restore)
	if is_ready:
		var pulse = sin(Time.get_ticks_msec() * 0.008) * 0.15 + 0.85
		if compute_bar:
			compute_bar.modulate = Color(0.2 * pulse, 1.0 * pulse, 0.4 * pulse)
		if compute_status:
			compute_status.text = "%d%% READY" % int(cp)
			compute_status.modulate = Color(0.3 * pulse, 1.2 * pulse, 0.5 * pulse)
	else:
		if compute_bar:
			compute_bar.modulate = Color(0.3, 0.75, 1.0)
		if compute_status:
			compute_status.text = "%d%%" % int(cp)
			compute_status.modulate = Color(0.65, 0.85, 1.0)
	
	if is_ready != _last_cast_ready or is_locked:
		_update_cast_btn_ready_state(is_ready, is_locked and not allow_restore, not pa_head.is_empty())
	
	# Update Enemy HP in StatusStrip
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
						enemy_name_lbl.text = ":" + ename
					if enemy_hp_bar:
						enemy_hp_bar.max_value = emax
						enemy_hp_bar.value = ehp
					if enemy_hp_text:
						enemy_hp_text.text = "%d/%d" % [ehp, emax]
					break
		enemy_hp_container.visible = has_alive_enemy
	
	# Query live arena telegraph state relative to hero tile, with fallback to synthetic countdown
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
	
	# Update StatusStrip ThreatBadge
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
					threat_label.text = "⚠ %s %.1fs" % [t_name, t_left]
				threat_badge.modulate = Color.WHITE
			else:
				if threat_label:
					threat_label.text = "%s %.1fs" % [t_name, t_left]
				threat_badge.modulate = Color(0.68, 0.80, 0.94, 0.85)
		else:
			threat_badge.modulate = Color.WHITE
	
	# Update Line-of-Sight Viewport ParryCueBanner & EdgeFlash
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
				parry_cue_label.text = "⚠ INCOMING: %s  %.1fs" % [t_name, t_left]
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
	
	# Round reticle on the agent replaces the old PARRY NOW banner card.
	if parry_cue_banner:
		parry_cue_banner.visible = false
	if _reticle:
		_reticle.visible = arena_3d.is_battle_active   # no reticle over the win or defeat sheet
		_place_reticle()
		var _show_ret: bool = active_threat and on_hero_tile
		_reticle.set_threat(_show_ret, in_parry_window, clampf(t_left / t_max, 0.0, 1.0), clampf(arena_3d.PARRY_WINDOW_SEC / t_max, 0.14, 0.88), str(hts.get("hint", "")))
		var _m: int = 0 if not _show_ret else (2 if in_parry_window else 1)
		if _m == 1 and _prev_threat_mode == 0:
			SoundManager.play_sfx("chirp", 1.25, -8.0)   # soft warning tick when an attack is coming
		_prev_threat_mode = _m

	# Update Guard / Parry Shield button
	if btn_guard:
		# Only the "TAP NOW! PARRY" state uses the bright green button with dark text and a shield icon.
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
			btn_guard.text = "PARRY\nREADY IN %.1fs" % arena_3d.guard_cooldown_timer   # was "CD"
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
				# Was a green modulate over the whole button (light green text on bright green, about 1.3-2.4:1).
				# Now: no tint, a bright green box and dark text (about 14:1). The box pulses a little but stays light.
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
					# Amber pulse that speeds up as the green window gets close.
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
	
	# Buster Auto-Charge + Manual Charge visual on Shoot button
	if btn_shoot:
		var auto_pct = clampf(arena_3d.auto_charge_timer / maxf(0.01, arena_3d.AUTO_CHARGE_DURATION), 0.0, 1.0)
		var manual_pct = clampf(arena_3d.buster_charge_timer / maxf(0.01, arena_3d.BUSTER_CHARGE_MAX), 0.0, 1.0) if arena_3d.is_charging_buster else 0.0
		var charge_pct = maxf(auto_pct, manual_pct)
		if _shoot_charge_bar:
			_shoot_charge_bar.visible = (charge_pct > 0.05)
			_shoot_charge_bar.value = charge_pct * 100.0
			if _shoot_charge_fill:
				_shoot_charge_fill.bg_color = Color(1.0, 0.88, 0.25, 1.0) if charge_pct >= 1.0 else Color(0.25, 0.9, 1.0, 1.0)
		if charge_pct >= 1.0:
			var p = sin(ticks_ms * 0.02) * 0.2 + 1.2
			btn_shoot.modulate = Color(p * 1.5, p * 1.3, 0.3)
			btn_shoot.text = "⚡ FULL SHOT\nRELEASE!"
		elif arena_3d.is_charging_buster or charge_pct > 0.12:
			btn_shoot.modulate = Color(0.55 + charge_pct * 0.65, 1.0, 1.0)
			btn_shoot.text = "CHARGING\n%d%%" % int(round(charge_pct * 100.0))
		else:
			btn_shoot.modulate = Color.WHITE
			btn_shoot.text = "PULSE SHOT\nHOLD: CHARGE"

func _on_prompts_locked_changed(_lock_time: float) -> void:
	_refresh_hand_ui()

func _update_cast_btn_ready_state(is_ready: bool, is_locked: bool = false, is_pa: bool = false) -> void:
	_last_cast_ready = is_ready
	if not btn_cast_prompt:
		return
	btn_cast_prompt.disabled = not is_ready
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
			_cast_tag_lbl.text = "🔒 LOCKED %.1fs" % arena_3d.prompt_lock_timer
			_cast_tag_lbl.modulate = Color(1.0, 0.55, 0.25)
		elif is_ready and is_pa:
			_cast_tag_lbl.text = "★ SUPER COMBO!"
			_cast_tag_lbl.modulate = Color(1.0, 0.92, 0.25)
		elif is_ready:
			_cast_tag_lbl.text = "⚡ CAST!"
			_cast_tag_lbl.modulate = Color(0.4, 1.2, 0.6)
		else:
			_cast_tag_lbl.text = "NEEDS 50%"
			_cast_tag_lbl.modulate = Color(0.65, 0.72, 0.82)

func _refresh_hand_ui() -> void:
	if arena_3d:
		arena_3d.set_prompt_queue(current_hand.slice(0, 3))
	
	if not btn_cast_prompt or current_hand.is_empty():
		return
	
	var pid = str(current_hand[0])
	var pinfo = PromptData.get_prompt(pid)
	var p_name = str(pinfo.get("name", pid))
	var p_tag = str(pinfo.get("tag", "Strike"))
	var p_color: Color = PromptData.TAG_COLORS.get(p_tag, Color(0.2, 0.85, 1.0))
	var dmg = int(pinfo.get("dmg", pinfo.get("damage", 0)))
	var is_heal := (str(pinfo.get("kind", "")) == "Heal")
	var dmg_str := ""
	if is_heal and dmg > 0:
		dmg_str = "+%d HP" % dmg
	elif dmg > 0:
		dmg_str = "%d DMG" % dmg
	else:
		dmg_str = str(pinfo.get("effect", "UTIL")).to_upper()
	
	var pa = ProgramAdvanceEngine.check_head_stack(current_hand)
	var is_pa := not pa.is_empty()
	if is_pa:
		p_name = "★ " + str(pa.get("title", "ADVANCE"))
		p_color = pa.get("color", Color(1.0, 0.85, 0.2)).lerp(Color(1.0, 0.90, 0.25), 0.45)
		dmg_str = "%d DMG COMBO" % int(pa.get("dmg", 200))
	
	if _cast_art:
		_cast_art.texture = BnAtlas.get_chip_texture(pid)
	if _cast_name_lbl:
		_cast_name_lbl.text = p_name.to_upper()
		_cast_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.45) if is_pa else Color.WHITE)
	if _cast_dmg_lbl:
		_cast_dmg_lbl.text = dmg_str
		_cast_dmg_lbl.add_theme_color_override("font_color", p_color.lerp(Color(1.0, 0.92, 0.35), 0.5))
	
	if holo_tag_lbl:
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
		var hsb = StyleBoxFlat.new()
		hsb.bg_color = Color(0.08, 0.06, 0.02, 0.96) if is_pa else Color(0.03, 0.07, 0.14, 0.96)
		hsb.border_width_left = 2
		hsb.border_width_top = 2
		hsb.border_width_right = 2
		hsb.border_width_bottom = 2
		hsb.border_color = p_color
		hsb.set_corner_radius_all(8)
		hsb.shadow_color = Color(p_color.r, p_color.g, p_color.b, 0.4)
		hsb.shadow_size = 6
		center_holo_card.add_theme_stylebox_override("panel", hsb)
	if btn_order:
		btn_order.text = "◀ MY CHIPS\n(%d)" % current_hand.size()
	
	var sb = StyleBoxFlat.new()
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
	
	var sb_hover = sb.duplicate()
	sb_hover.bg_color = Color(0.09, 0.18, 0.32, 0.98)
	sb_hover.border_color = Color.WHITE
	btn_cast_prompt.add_theme_stylebox_override("hover", sb_hover)
	
	var sb_pressed = sb.duplicate()
	sb_pressed.bg_color = Color(0.15, 0.28, 0.48, 0.98)
	btn_cast_prompt.add_theme_stylebox_override("pressed", sb_pressed)
	
	var sb_disabled = sb.duplicate()
	sb_disabled.bg_color = Color(0.03, 0.05, 0.10, 0.85)
	sb_disabled.border_color = Color(p_color.r * 0.45, p_color.g * 0.45, p_color.b * 0.45, 0.65)
	sb_disabled.shadow_size = 0
	btn_cast_prompt.add_theme_stylebox_override("disabled", sb_disabled)
	
	var is_locked := (arena_3d != null and arena_3d.prompt_lock_timer > 0.0 and PromptData.normalize_name(pid) != "Restore")
	var is_ready := (arena_3d != null and arena_3d.compute_pct >= 50.0 and not is_locked)
	_update_cast_btn_ready_state(is_ready, is_locked, is_pa)

func _on_slot_cast(idx: int) -> void:
	if idx < 0 or idx >= current_hand.size():
		return
	if idx == 0 and current_hand.size() >= 3:
		var pa = ProgramAdvanceEngine.check_head_stack(current_hand)
		if not pa.is_empty():
			if arena_3d and arena_3d.cast_program_advance(pa):
				SoundManager.play_advance()
				for _k in range(3):
					current_hand.remove_at(0)
				var pa_pool = Global.get_active_loadout_prompts()
				if pa_pool.is_empty():
					pa_pool = ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"]
				for _k in range(3):
					current_hand.append(pa_pool.pick_random())
				_refresh_hand_ui()
			return
	var pid = current_hand[idx]
	if arena_3d.cast_prompt(pid):
		SoundManager.play_advance()
		# Draw next prompt from deck / recycle
		current_hand.remove_at(idx)
		var pool = Global.get_active_loadout_prompts()
		if pool.is_empty():
			pool = ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"]
		var next_pid = pool.pick_random()
		current_hand.append(next_pid)
		_refresh_hand_ui()

func _update_player_hp() -> void:
	# The HP bar label shows the player's own Agent (it used to say "IRIS:" for everyone).
	var hp_name_lbl := get_node_or_null("RootVBox/StatusStrip/HBox/PlayerHpContainer/HpLbl") as Label
	if hp_name_lbl:
		var ag_up: String = Global.shown_agent_name().to_upper()
		if ag_up.length() > 10:
			ag_up = ag_up.substr(0, 9) + "…"
		hp_name_lbl.text = ag_up + ":"
	if player_hp_bar:
		player_hp_bar.max_value = Global.max_hp
		player_hp_bar.value = Global.hp
	if player_hp_text:
		player_hp_text.text = "%d/%d" % [Global.hp, Global.max_hp]

func _on_player_hit(_dmg: int, _rem_hp: int) -> void:
	_update_player_hp()

func _on_threat_telegraphed(threat_name: String, duration: float) -> void:
	_current_threat_name = threat_name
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
	if _reticle:
		_reticle.clear_all()
		_reticle.visible = false
	battle_finished.emit(true, rewards)

func _on_battle_lost() -> void:
	if _reticle:
		_reticle.clear_all()
		_reticle.visible = false
	battle_finished.emit(false, {})

# --- CYBER BATTLE DEBUG CONTROLLER ---
var tuning_panel: BattleTuningPanel = null

## Adds the TUNING button (next to CAMERA) and builds the tuning panel. All in code, no scene change.
func _setup_tuning_panel(cam_btn: Button) -> void:
	if tuning_panel != null or arena_3d == null:
		return
	tuning_panel = BattleTuningPanel.new()
	tuning_panel.name = "TuningPanel"
	tuning_panel.arena = arena_3d
	tuning_panel.recorder = arena_3d.battle_recorder
	add_child(tuning_panel)
	tuning_panel.restart_requested.connect(func():
		tuning_panel.close()
		debug_panel.visible = false
		start_battle(current_battle_config)
	)
	tuning_panel.camera_editor_requested.connect(func():
		tuning_panel.close()
		debug_panel.visible = false
		if cam_debug_panel:
			cam_debug_panel.visible = true
		arena_3d.enable_manual_camera(true)
		_sync_cam_debug_ui()
	)
	var parent: Node = cam_btn.get_parent() if cam_btn else debug_panel.get_node_or_null("Margin/VBox")
	if parent == null:
		return
	var tb := Button.new()
	tb.name = "TuningBtn"
	tb.text = "TUNING (speed, damage, enemies, video)"
	tb.custom_minimum_size = Vector2(0, 44)
	parent.add_child(tb)
	if cam_btn:
		parent.move_child(tb, cam_btn.get_index() + 1)
	tb.pressed.connect(func():
		_punch_btn(tb)
		debug_panel.visible = false
		tuning_panel.recorder = arena_3d.battle_recorder
		tuning_panel.open()
		SoundManager.play_select()
	)

func _setup_debug_panel() -> void:
	if not debug_panel:
		return
	
	if debug_btn:
		debug_btn.pressed.connect(func():
			_punch_btn(debug_btn)
			if cam_debug_panel and cam_debug_panel.visible:
				_close_camera_debug_panel()
			debug_panel.visible = not debug_panel.visible
			SoundManager.play_select()
			if debug_panel.visible and arena_3d:
				var hb := debug_panel.find_child("HeroModelBtn", true, false) as Button
				if hb:
					hb.text = "Hero: CUSTOM" if arena_3d.hero_model_mode == "custom" else "Hero: IRIS"
				var gb := debug_panel.find_child("GodModeBtn", true, false) as Button
				if gb:
					gb.text = "God: ON" if Global.god_mode else "God: OFF"
				_set_debug_toast("DEBUG ACTIVE: %d LANES x %d ROWS" % [arena_3d.lanes, arena_3d.rows])
		)
	
	var cam_btn = debug_panel.get_node_or_null("Margin/VBox/CameraBtn") as Button
	if cam_btn:
		cam_btn.pressed.connect(func():
			_punch_btn(cam_btn)
			debug_panel.visible = false
			if cam_debug_panel:
				cam_debug_panel.visible = true
			if arena_3d:
				arena_3d.enable_manual_camera(true)
			_sync_cam_debug_ui()
			SoundManager.play_select()
		)
	
	_setup_tuning_panel(cam_btn)
	
	var close_btn = debug_panel.get_node_or_null("Margin/VBox/HeaderHBox/CloseBtn") as Button
	if close_btn:
		close_btn.pressed.connect(func():
			_punch_btn(close_btn)
			debug_panel.visible = false
			SoundManager.play_select()
		)
	
	# Action buttons
	var reset_btn = debug_panel.get_node_or_null("Margin/VBox/ActionRow/ResetBtn") as Button
	if reset_btn:
		reset_btn.pressed.connect(func():
			_punch_btn(reset_btn)
			SoundManager.play_confirm()
			start_battle(current_battle_config)
			_set_debug_toast("🔄 BATTLE RESET COMPLETE!")
		)
	
	var comp_btn = debug_panel.get_node_or_null("Margin/VBox/ActionRow/MaxComputeBtn") as Button
	if comp_btn:
		comp_btn.pressed.connect(func():
			_punch_btn(comp_btn)
			SoundManager.play_charged()
			if arena_3d: arena_3d.compute_pct = 100.0
			_set_debug_toast("⚡ COMPUTE CHARGED TO 100%!")
		)
	
	var heal_btn = debug_panel.get_node_or_null("Margin/VBox/ActionRow/FullHealBtn") as Button
	if heal_btn:
		heal_btn.pressed.connect(func():
			_punch_btn(heal_btn)
			SoundManager.play_advance()
			Global.hp = Global.max_hp
			_update_player_hp()
			_set_debug_toast("❤️ FULL HEAL! HP RESTORED.")
		)
	
	var kill_btn = debug_panel.get_node_or_null("Margin/VBox/ActionRow/KillBtn") as Button
	if kill_btn:
		kill_btn.pressed.connect(func():
			_punch_btn(kill_btn)
			if arena_3d and arena_3d.enemies.size() > 0:
				arena_3d._damage_enemy(0, 9999)
				_set_debug_toast("💀 ENEMY DEFEATED!")
		)
	
	# Hero model switch: player's custom look or the fixed IRIS model
	var action_row = debug_panel.get_node_or_null("Margin/VBox/ActionRow")
	if action_row and arena_3d:
		var hero_btn := Button.new()
		hero_btn.name = "HeroModelBtn"
		hero_btn.text = "Hero: CUSTOM" if arena_3d.hero_model_mode == "custom" else "Hero: IRIS"
		hero_btn.custom_minimum_size = Vector2(0, 40)
		action_row.get_parent().add_child(hero_btn)
		action_row.get_parent().move_child(hero_btn, action_row.get_index() + 1)
		hero_btn.pressed.connect(func():
			_punch_btn(hero_btn)
			SoundManager.play_confirm()
			var to_iris: bool = arena_3d.hero_model_mode == "custom"
			arena_3d.set_hero_model("iris" if to_iris else "custom")
			hero_btn.text = "Hero: IRIS" if to_iris else "Hero: CUSTOM"
			_set_debug_toast("HERO MODEL: IRIS" if to_iris else "HERO MODEL: CUSTOM LOOK")
		)

	# Random look: gives the hero a random custom look (for testing; saved to Global but not to disk)
	if action_row and arena_3d:
		var rand_btn := Button.new()
		rand_btn.text = "Random look"
		rand_btn.custom_minimum_size = Vector2(0, 40)
		action_row.get_parent().add_child(rand_btn)
		action_row.get_parent().move_child(rand_btn, action_row.get_index() + 2)
		rand_btn.pressed.connect(func():
			_punch_btn(rand_btn)
			SoundManager.play_confirm()
			_set_debug_toast(arena_3d.debug_random_look())
			var hb := debug_panel.find_child("HeroModelBtn", true, false) as Button
			if hb:
				hb.text = "Hero: CUSTOM"
		)
	# God mode: same shared flag as the field debug overlay
	if action_row:
		var god_btn := Button.new()
		god_btn.name = "GodModeBtn"
		god_btn.text = "God: ON" if Global.god_mode else "God: OFF"
		god_btn.custom_minimum_size = Vector2(0, 40)
		action_row.get_parent().add_child(god_btn)
		action_row.get_parent().move_child(god_btn, action_row.get_index() + 3)
		god_btn.pressed.connect(func():
			_punch_btn(god_btn)
			SoundManager.play_confirm()
			Global.god_mode = not Global.god_mode
			god_btn.text = "God: ON" if Global.god_mode else "God: OFF"
			_set_debug_toast("GOD MODE: ON" if Global.god_mode else "GOD MODE: OFF")
		)

	# Grid Topology Presets
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid3x6Btn", 3, 6, "3x6 Standard")
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid5x6Btn", 5, 6, "5x6 Wide")
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid3x8Btn", 3, 8, "3x8 Deep")
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid5x8Btn", 5, 8, "5x8 Overdrive")
	
	# Enemy Selection
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyTrojanBtn", "trojan_tut", "Trojan")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyOverlordBtn", "overlord", "OVERLORD (Boss)")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyLacunaBtn", "lacuna", "LACUNA (Boss)")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyNightjarBtn", "nightjar", "NIGHTJAR (Boss)")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyTankBtn", "tank", "TankVirus")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemySpikeBtn", "spike", "SpikeBug")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyDroneBtn", "drone", "DroneVirus")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyWormBtn", "worm", "Worm")
	
	var dbg_vbox = debug_panel.get_node_or_null("Margin/VBox") as VBoxContainer
	if dbg_vbox and not dbg_vbox.has_node("Phase3Row"):
		var p3_row = HBoxContainer.new()
		p3_row.name = "Phase3Row"
		p3_row.add_theme_constant_override("separation", 4)
		var toast_node = dbg_vbox.get_node_or_null("DebugToastLabel")
		dbg_vbox.add_child(p3_row)
		if toast_node:
			dbg_vbox.move_child(p3_row, toast_node.get_index())

		var btn_sb = StyleBoxFlat.new()
		btn_sb.bg_color = Color(0.06, 0.14, 0.28, 0.95)
		btn_sb.border_width_left = 1
		btn_sb.border_width_top = 1
		btn_sb.border_width_right = 1
		btn_sb.border_width_bottom = 1
		btn_sb.border_color = Color(0.25, 0.85, 1.0, 0.75)
		btn_sb.set_corner_radius_all(4)

		var traps_btn = _make_cam_btn("⚡ TRAPS", Color(1.0, 0.55, 0.30), Vector2(0, 26), btn_sb)
		traps_btn.name = "Phase3TrapsBtn"
		traps_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		traps_btn.pressed.connect(func():
			_punch_btn(traps_btn)
			SoundManager.play_confirm()
			if arena_3d:
				arena_3d.set_panel_state(0, 0, "heal")
				arena_3d.set_panel_state(0, 2, "spike")
				arena_3d.set_panel_state(1, 0, "cracked")
			_set_debug_toast("⚡ SPAWNED 3D HEAL / SPIKE / CRACKED TRAPS!")
		)
		p3_row.add_child(traps_btn)

		var pa_btn = _make_cam_btn("★ COMBO", Color(1.0, 0.90, 0.25), Vector2(0, 26), btn_sb)
		pa_btn.name = "Phase3PABtn"
		pa_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pa_btn.pressed.connect(func():
			_punch_btn(pa_btn)
			SoundManager.play_charged()
			current_hand = ["Cannon", "Cannon", "Cannon", "Sword", "Heal"]
			if arena_3d:
				arena_3d.compute_pct = 100.0
			_refresh_hand_ui()
			_set_debug_toast("★ GIGA CANNON SUPER COMBO READY!")
		)
		p3_row.add_child(pa_btn)

		var moth_btn = _make_cam_btn("Mothball", Color(0.85, 0.55, 1.0), Vector2(0, 26), btn_sb)
		moth_btn.name = "Phase3MothballBtn"
		moth_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		moth_btn.pressed.connect(func():
			_punch_btn(moth_btn)
			SoundManager.play_confirm()
			current_battle_config["name"] = "MOTHBALL SIMULATION"
			current_battle_config["enemies"] = [["mothball", 4, 1]]
			current_battle_config["traps"] = {"0,2": "heal", "1,0": "spike"}
			current_battle_config["wave"] = 2
			start_battle(current_battle_config)
			_set_debug_toast("🦋 SPAWNED MOTHBALL (BOSS) + TRAPS!")
		)
		p3_row.add_child(moth_btn)

		var duo_btn = _make_cam_btn("Klaxon+Husk", Color(1.0, 0.45, 0.45), Vector2(0, 26), btn_sb)
		duo_btn.name = "Phase3DuoBtn"
		duo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		duo_btn.pressed.connect(func():
			_punch_btn(duo_btn)
			SoundManager.play_confirm()
			current_battle_config["name"] = "KLAXON + HUSK SIMULATION"
			current_battle_config["enemies"] = [["klaxon", 4, 0], ["husk", 5, 2]]
			current_battle_config["traps"] = {"1,1": "spike", "0,2": "heal"}
			current_battle_config["wave"] = 1
			start_battle(current_battle_config)
			_set_debug_toast("👾 SPAWNED KLAXON (ECHO) + HUSK (ARMOR)!")
		)
		p3_row.add_child(duo_btn)
	_setup_camera_debug_panel()

func _setup_camera_debug_panel() -> void:
	if is_instance_valid(cam_debug_panel):
		return
	
	cam_debug_panel = Panel.new()
	cam_debug_panel.name = "CameraDebugPanel"
	cam_debug_panel.visible = false
	cam_debug_panel.anchor_left = 0.0
	cam_debug_panel.anchor_right = 1.0
	cam_debug_panel.anchor_top = 1.0
	cam_debug_panel.anchor_bottom = 1.0
	cam_debug_panel.offset_left = 6.0
	cam_debug_panel.offset_right = -6.0
	cam_debug_panel.offset_top = -236.0
	cam_debug_panel.offset_bottom = -4.0
	
	var panel_sb = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.03, 0.06, 0.14, 0.90)
	panel_sb.border_width_left = 2
	panel_sb.border_width_top = 2
	panel_sb.border_width_right = 2
	panel_sb.border_width_bottom = 2
	panel_sb.border_color = Color(0.25, 0.85, 1.0, 0.9)
	panel_sb.set_corner_radius_all(8)
	cam_debug_panel.add_theme_stylebox_override("panel", panel_sb)
	
	var btn_sb = StyleBoxFlat.new()
	btn_sb.bg_color = Color(0.06, 0.15, 0.28, 0.95)
	btn_sb.border_width_left = 1
	btn_sb.border_width_top = 1
	btn_sb.border_width_right = 1
	btn_sb.border_width_bottom = 1
	btn_sb.border_color = Color(0.25, 0.9, 1.0, 0.8)
	btn_sb.set_corner_radius_all(4)
	
	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	cam_debug_panel.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)
	
	# 1. Header Row
	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	vbox.add_child(header)
	
	var title = Label.new()
	title.text = "📷 CAMERA"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	header.add_child(title)
	
	_cam_mode_btn = _make_cam_btn("LOCK: ON", Color(0.3, 1.0, 0.5), Vector2(72, 24), btn_sb)
	_cam_mode_btn.pressed.connect(func():
		if not arena_3d:
			return
		var st = arena_3d.get_camera_state()
		arena_3d.enable_manual_camera(not bool(st["manual"]))
		_sync_cam_debug_ui()
		SoundManager.play_select()
	)
	header.add_child(_cam_mode_btn)
	
	_cam_pause_btn = _make_cam_btn("⏸ PAUSE", Color(1.0, 0.85, 0.3), Vector2(68, 24), btn_sb)
	_cam_pause_btn.pressed.connect(func():
		if not arena_3d:
			return
		_cam_paused_battle = not _cam_paused_battle
		arena_3d.set_paused(_cam_paused_battle)
		_cam_pause_btn.text = "▶ PLAY" if _cam_paused_battle else "⏸ PAUSE"
		SoundManager.play_select()
	)
	header.add_child(_cam_pause_btn)
	
	var reset_cam_btn = _make_cam_btn("↺ RST", Color(0.25, 0.9, 1.0), Vector2(54, 24), btn_sb)
	reset_cam_btn.pressed.connect(func():
		if arena_3d:
			arena_3d.reset_camera_default()
		_sync_cam_debug_ui()
		SoundManager.play_confirm()
	)
	header.add_child(reset_cam_btn)
	
	var copy_cam_btn = _make_cam_btn("📋 COPY", Color(0.9, 0.85, 1.0), Vector2(60, 24), btn_sb)
	copy_cam_btn.pressed.connect(func():
		if not arena_3d:
			return
		var st = arena_3d.get_camera_state()
		var p: Vector3 = st["pos"]
		var r: Vector3 = st["rot"]
		var txt = "POS(%.2f, %.2f, %.2f) ROT(%.1f, %.1f, %.1f) FOV(%.0f)" % [p.x, p.y, p.z, r.x, r.y, r.z, float(st["fov"])]
		DisplayServer.clipboard_set(txt)
		print("[CameraDebug] ", txt)
		if _cam_readout_lbl:
			_cam_readout_lbl.text = "COPIED: " + txt
		SoundManager.play_confirm()
	)
	header.add_child(copy_cam_btn)
	
	var close_cam_btn = _make_cam_btn("✕", Color(1.0, 0.4, 0.45), Vector2(28, 24), btn_sb)
	close_cam_btn.pressed.connect(func():
		_close_camera_debug_panel()
		SoundManager.play_select()
	)
	header.add_child(close_cam_btn)
	
	# 2. Presets Row
	var presets = HBoxContainer.new()
	presets.add_theme_constant_override("separation", 4)
	vbox.add_child(presets)
	
	var preset_defs = [
		["Top-Down", Callable()],
		["High", [Vector3(0.0, 7.2, 8.6), Vector3(-43.0, 0.0, 0.0), 60.0]],
		["Close", [Vector3(0.0, 3.2, 7.6), Vector3(-24.0, 0.0, 0.0), 68.0]],
		["Side 3D", [Vector3(-4.5, 5.2, 8.8), Vector3(-30.0, -24.0, 0.0), 60.0]]
	]
	for pdef in preset_defs:
		var p_btn = _make_cam_btn(str(pdef[0]), Color(0.85, 0.95, 1.0), Vector2(0, 22), btn_sb)
		p_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if pdef[0] == "Top-Down":
			p_btn.pressed.connect(func():
				if arena_3d:
					arena_3d.reset_camera_default()
				_sync_cam_debug_ui()
				SoundManager.play_confirm()
			)
		else:
			var vals = pdef[1]
			p_btn.pressed.connect(func():
				if arena_3d:
					arena_3d.set_manual_camera(vals[0], vals[1], float(vals[2]))
				_sync_cam_debug_ui()
				SoundManager.play_confirm()
			)
		presets.add_child(p_btn)
	
	# 3. 2-Column x 3-Row Axis Control Grid
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 3)
	vbox.add_child(grid)
	
	var axes = [
		["x", "X", -10.0, 10.0, 0.1, "%.1f"],
		["pitch", "PITCH", -75.0, 15.0, 0.5, "%.1f"],
		["y", "Y", 0.5, 16.0, 0.1, "%.1f"],
		["yaw", "YAW", -60.0, 60.0, 0.5, "%.1f"],
		["z", "Z", 1.5, 20.0, 0.1, "%.1f"],
		["fov", "FOV", 25.0, 90.0, 1.0, "%.0f"]
	]
	for ax in axes:
		var key: String = ax[0]
		var lbl_txt: String = ax[1]
		var min_v: float = ax[2]
		var max_v: float = ax[3]
		var step_v: float = ax[4]
		var fmt_s: String = ax[5]
		
		var row = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 3)
		
		var name_lbl = Label.new()
		name_lbl.text = lbl_txt
		name_lbl.custom_minimum_size = Vector2(36, 0)
		name_lbl.add_theme_font_size_override("font_size", 9)
		name_lbl.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
		row.add_child(name_lbl)
		
		var slider = HSlider.new()
		slider.min_value = min_v
		slider.max_value = max_v
		slider.step = step_v
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.custom_minimum_size = Vector2(44, 20)
		slider.value_changed.connect(_on_cam_slider_changed)
		
		var minus_btn = _make_cam_btn("-", Color.WHITE, Vector2(22, 22), btn_sb)
		minus_btn.pressed.connect(func():
			slider.value = clampf(slider.value - step_v, min_v, max_v)
		)
		row.add_child(minus_btn)
		row.add_child(slider)
		
		var plus_btn = _make_cam_btn("+", Color.WHITE, Vector2(22, 22), btn_sb)
		plus_btn.pressed.connect(func():
			slider.value = clampf(slider.value + step_v, min_v, max_v)
		)
		row.add_child(plus_btn)
		
		var val_lbl = Label.new()
		val_lbl.custom_minimum_size = Vector2(34, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 9)
		val_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.65))
		val_lbl.text = fmt_s % 0.0
		row.add_child(val_lbl)
		
		_cam_sliders[key] = {"slider": slider, "val_lbl": val_lbl, "fmt": fmt_s}
		grid.add_child(row)
	
	# 4. Footer Readout
	_cam_readout_lbl = Label.new()
	_cam_readout_lbl.custom_minimum_size = Vector2(0, 16)
	_cam_readout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cam_readout_lbl.add_theme_font_size_override("font_size", 9)
	_cam_readout_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.70))
	_cam_readout_lbl.text = "POS(0.0, 3.6, 6.8)  ROT(-12.5, 0.0, 0.0)  FOV:62"
	vbox.add_child(_cam_readout_lbl)
	
	add_child(cam_debug_panel)

func _make_cam_btn(text_val: String, font_col: Color, min_sz: Vector2, sb: StyleBoxFlat) -> Button:
	var btn = Button.new()
	btn.text = text_val
	btn.custom_minimum_size = min_sz
	btn.add_theme_font_size_override("font_size", 9)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_stylebox_override("normal", sb)
	return btn

func _close_camera_debug_panel() -> void:
	if is_instance_valid(cam_debug_panel):
		cam_debug_panel.visible = false
	if _cam_paused_battle and arena_3d:
		_cam_paused_battle = false
		arena_3d.set_paused(false)
		if is_instance_valid(_cam_pause_btn):
			_cam_pause_btn.text = "⏸ PAUSE"

func _on_cam_slider_changed(_val: float) -> void:
	if _syncing_cam_ui or not arena_3d or _cam_sliders.is_empty():
		return
	var x = (_cam_sliders["x"]["slider"] as HSlider).value
	var y = (_cam_sliders["y"]["slider"] as HSlider).value
	var z = (_cam_sliders["z"]["slider"] as HSlider).value
	var pitch = (_cam_sliders["pitch"]["slider"] as HSlider).value
	var yaw = (_cam_sliders["yaw"]["slider"] as HSlider).value
	var fov_v = (_cam_sliders["fov"]["slider"] as HSlider).value
	
	arena_3d.set_manual_camera(Vector3(x, y, z), Vector3(pitch, yaw, 0.0), fov_v)
	_update_cam_readout_only()

func _sync_cam_debug_ui() -> void:
	if not arena_3d or _cam_sliders.is_empty():
		return
	_syncing_cam_ui = true
	var st = arena_3d.get_camera_state()
	var pos: Vector3 = st["pos"]
	var rot: Vector3 = st["rot"]
	var fov_v: float = float(st["fov"])
	
	(_cam_sliders["x"]["slider"] as HSlider).value = pos.x
	(_cam_sliders["y"]["slider"] as HSlider).value = pos.y
	(_cam_sliders["z"]["slider"] as HSlider).value = pos.z
	(_cam_sliders["pitch"]["slider"] as HSlider).value = rot.x
	(_cam_sliders["yaw"]["slider"] as HSlider).value = rot.y
	(_cam_sliders["fov"]["slider"] as HSlider).value = fov_v
	
	_update_cam_readout_only()
	_syncing_cam_ui = false

func _update_cam_readout_only() -> void:
	if not arena_3d or _cam_sliders.is_empty():
		return
	var st = arena_3d.get_camera_state()
	var pos: Vector3 = st["pos"]
	var rot: Vector3 = st["rot"]
	var fov_v: float = float(st["fov"])
	var is_manual: bool = bool(st["manual"])
	
	for key in _cam_sliders.keys():
		var item = _cam_sliders[key]
		var s: HSlider = item["slider"]
		var lbl: Label = item["val_lbl"]
		lbl.text = item["fmt"] % s.value
	
	if is_instance_valid(_cam_mode_btn):
		_cam_mode_btn.text = "LOCK: ON" if is_manual else "AUTO"
		_cam_mode_btn.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5) if is_manual else Color(0.6, 0.85, 1.0))
	if is_instance_valid(_cam_readout_lbl):
		_cam_readout_lbl.text = "POS(%.1f, %.1f, %.1f)  ROT(%.1f, %.1f, %.1f)  FOV:%.0f" % [pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, fov_v]

func _bind_dbg_grid(path: String, lanes: int, rows: int, desc: String) -> void:
	var btn = debug_panel.get_node_or_null(path) as Button
	if btn:
		btn.pressed.connect(func():
			_punch_btn(btn)
			SoundManager.play_confirm()
			current_battle_config["lanes"] = lanes
			current_battle_config["rows"] = rows
			current_battle_config["player_max_row"] = (rows / 2) - 1
			current_battle_config["enemy_min_row"] = rows / 2
			
			# Re-clamp enemy spawn coordinates to new grid
			if current_battle_config.has("enemies") and current_battle_config["enemies"].size() > 0:
				for e in current_battle_config["enemies"]:
					e[1] = clampi(e[1], rows / 2, rows - 1)
					e[2] = clampi(e[2], 0, lanes - 1)
			
			start_battle(current_battle_config)
			_set_debug_toast("📐 GRID: %s!" % desc.to_upper())
		)

func _bind_dbg_enemy(path: String, v_id: String, desc: String) -> void:
	var btn = debug_panel.get_node_or_null(path) as Button
	if btn:
		btn.pressed.connect(func():
			_punch_btn(btn)
			SoundManager.play_confirm()
			var mid_r = arena_3d.enemy_min_row + 1 if arena_3d else 4
			var mid_c = arena_3d.lanes / 2 if arena_3d else 1
			current_battle_config["name"] = "%s SIMULATION" % desc.to_upper()
			current_battle_config["enemies"] = [[v_id, mid_r, mid_c]]
			
			# Background & traps per virus/boss preset
			var v_low := v_id.to_lower()
			if "lacuna" in v_low:
				current_battle_config["wave"] = 3
				current_battle_config["traps"] = {"0,1": "heal", "1,0": "cracked"}
			elif "overlord" in v_low:
				current_battle_config["wave"] = 4
				current_battle_config["traps"] = {"0,2": "heal", "3,0": "spike"}
			elif "nightjar" in v_low:
				current_battle_config["wave"] = 4
				current_battle_config["traps"] = {"0,0": "heal", "1,2": "spike"}
			elif v_low == "trojan_tut":
				current_battle_config["wave"] = 0
				current_battle_config["traps"] = {}
			else:
				current_battle_config["wave"] = 0
				current_battle_config["traps"] = {"0,2": "heal", "1,0": "spike"}
			
			start_battle(current_battle_config)
			_set_debug_toast("👾 SPAWNED %s!" % desc.to_upper())
		)

func _set_debug_toast(msg: String) -> void:
	if debug_toast:
		debug_toast.text = "● " + msg
		debug_toast.modulate = Color(1.5, 1.2, 0.4)
		var tw = create_tween()
		tw.tween_property(debug_toast, "modulate", Color(0.3, 1.0, 0.6), 0.35)
