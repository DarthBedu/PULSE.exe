extends Node3D
class_name TensorArena25D

signal player_hit(damage: int, remaining_hp: int)
signal enemy_hit(enemy_idx: int, damage: int, remaining_hp: int)
signal enemy_defeated(enemy_idx: int, enemy_name: String)
signal battle_won(rewards: Dictionary)
signal battle_lost
signal combo_triggered(title: String, color: Color)
signal parry_success
signal battle_tip(text: String)   # short how-to tip, shown near the agent by the HUD
signal parry_window_entered(threat_name: String, time_left: float)
signal threat_telegraphed(threat_name: String, duration: float)
signal prompt_hit_triggered(enemy_name: String, enemy_hp: int, damage: int, chip_name: String)
signal counter_hit_triggered(enemy_name: String)
signal prompts_locked_changed(lock_time: float)
signal program_advance_triggered(pa_title: String)

# Grid setup (Mega Man Star Force 3rd-Person Perspective: Dynamic Topologies)
const DEFAULT_LANES: int = 3
const DEFAULT_ROWS: int = 6
const DEFAULT_PLAYER_MAX_ROW: int = 2
const DEFAULT_ENEMY_MIN_ROW: int = 3

# Static compatibility constants
const LANES: int = 3
const COLS: int = 3
const ROWS: int = 6
const PLAYER_MAX_ROW: int = 2
const ENEMY_MIN_ROW: int = 3
const PLAYER_MAX_COL: int = 2
const ENEMY_MIN_COL: int = 0

# Dynamic Topology Configuration (Standard 3x6, Wide 5x6, Deep 3x8, Overdrive 5x8)
var lanes: int = 3
var rows: int = 6
var player_max_row: int = 2 # Rows 0..player_max_row are Player territory
var enemy_min_row: int = 3  # Rows enemy_min_row..rows-1 are Enemy territory

# Mega Man Star Force Scale: Big, chunky, expansive combat panels filling the screen
const TILE_SPACING_X: float = 2.50
const TILE_SPACING_Z: float = 2.40
const HERO_Y_OFFSET: float = 1.15

@export_group("Camera Tuning")
## Tilt angle in degrees (standardized behind-the-back 3rd person perspective)
@export_range(5.0, 60.0, 0.5) var camera_pitch: float = 12.5:
	set(val):
		camera_pitch = val
		_apply_camera_config()

## Distance from camera to battle center
@export_range(4.0, 14.0, 0.1) var camera_distance: float = 8.4:
	set(val):
		camera_distance = val
		_apply_camera_config()

## Vertical target elevation
@export_range(-2.0, 4.0, 0.05) var camera_target_y: float = 2.085:
	set(val):
		camera_target_y = val
		_apply_camera_config()

## Target Z offset
@export_range(-2.0, 4.0, 0.05) var camera_target_z: float = -0.034:
	set(val):
		camera_target_z = val
		_apply_camera_config()

## Camera Field of View (immersive wide Star Force FOV)
@export_range(30.0, 85.0, 0.5) var camera_fov: float = 62.0:
	set(val):
		camera_fov = val
		if is_instance_valid(camera):
			camera.fov = val

const BG_DEFAULT = preload("res://assets/sprites/tensor_grid/tensor_grid_bg/bn_arena.jpg")
const BG_LACUNA_SINGULARITY = preload("res://assets/sprites/tensor_grid/tensor_grid_bg/boss_bg/lacuna/bn_arena_lacuna_singularity.png")
const BG_LACUNA_OVERRUN = preload("res://assets/sprites/tensor_grid/tensor_grid_bg/boss_bg/lacuna/bn_arena_lacuna_overrun.png")

@onready var camera: Camera3D = $Camera3D
@onready var panels_root: Node3D = $PanelsRoot
@onready var entities_root: Node3D = $EntitiesRoot
@onready var projectiles_root: Node3D = $ProjectilesRoot
@onready var telegraphs_root: Node3D = $TelegraphsRoot
@onready var background_root: Node3D = get_node_or_null("BackgroundRoot")
@onready var backdrop_mesh: MeshInstance3D = get_node_or_null("BackgroundRoot/ArenaBackdrop")
@onready var vfx_root: Node3D = get_node_or_null("VfxRoot")

# Hero (Iris Model)
var hero_sprite: AnimatedSprite3D = null
## Which model the hero uses: "custom" = the player's saved look, "iris" = the fixed IRIS model (debug switch)
var hero_model_mode: String = "custom"
var _hero_look_key: String = ""
var hero_stack_y: float = 1.58
const HERO_CUSTOM_PIXEL_SIZE: float = 0.021
## Feet of the custom frames sit at row 119 of 133. This pixel shift (positive = up) lands them where the IRIS feet are. Tune by eye.
const HERO_CUSTOM_FEET_PX: float = 52.5   # feet are 52.5 px below the frame centre (anchor row 119 of 133)
const HERO_CUSTOM_HEAD_PX: float = 48.5
# Hand-drawn sheets: the figure is about 72 px tall (feet row 120, head row 46), the code sprite is about 100 px.
const HERO_ART_SCALE: float = 1.4
const HERO_ART_FEET_PX: float = 53.5
const HERO_ART_HEAD_PX: float = 20.5
# Tile colours (dimmed so the hero stays readable against them; raise to brighten the floor again)
const TILE_PLAYER_PLATE := Color(0.06, 0.25, 0.48, 1.0)
const TILE_ENEMY_PLATE := Color(0.62, 0.11, 0.18, 1.0)
const TILE_PLAYER_RIM := Color(0.17, 0.52, 0.58)
const TILE_ENEMY_RIM := Color(0.68, 0.24, 0.31)   # head top is about 48.5 px above the frame centre
const HERO_FEET_LIFT: float = 0.05        # keep the feet just above the tile surface
## Smallest height (screen units, 480-wide view) of an enemy HP number. Far or small enemies get a bigger number.
const ENEMY_HP_MIN_PX: float = 22.0
var hero_shield_mesh: MeshInstance3D = null
var hero_parry_cue: Node3D = null
var _hero_parry_star: Node3D = null
var hero_charge_aura: Node3D = null
var hero_prompt_stack: Node3D = null
var hero_prompt_slots: Array = []
var hero_prompt_queue: Array = []
var hero_pa_label: Label3D = null
var active_program_advance: Dictionary = {}
var prompt_lock_timer: float = 0.0
var hero_row: int = 1 # Start on mid row of player side
var hero_col: int = 1 # Start on center lane
var is_hero_moving: bool = false
var is_warp_slashing: bool = false
var queued_hero_move: Vector2i = Vector2i.ZERO
var queued_hero_move2: Vector2i = Vector2i.ZERO   # second buffered move (a quick two-step swipe is no longer lost)
var is_charging_buster: bool = false
var buster_charge_timer: float = 0.0
var BUSTER_CHARGE_MAX: float = 0.85   # set from BattleTuning
var buster_cooldown_timer: float = 0.0
var BUSTER_FIRE_COOLDOWN: float = 0.18   # set from BattleTuning
var battle_recorder: BattleRecorder = null
var auto_charge_timer: float = 0.0
const AUTO_CHARGE_DURATION: float = 1.65
var _charge_ready_notified: bool = false
var hero_shield_active: bool = false
var hero_barrier_timer: float = 0.0
var guard_cooldown_timer: float = 0.0
const GUARD_COOLDOWN: float = 1.0
var PARRY_WINDOW_SEC: float = 0.60   # set from BattleTuning (debug TUNING panel)

# 3D Lane Lock-On Reticle
var lock_on_reticle: Node3D = null
var _lock_ring_mat: StandardMaterial3D = null
var _lock_ring_mesh: MeshInstance3D = null
var _lock_crosshair: Node3D = null

# Real Buster Rank Performance Tracking
var battle_elapsed_time: float = 0.0
var battle_damage_taken: int = 0
var battle_moves_count: int = 0
var battle_parries_landed: int = 0
var battle_counters_landed: int = 0

# Enemies: list of enemy dicts
var enemies: Array = []

# Projectiles: list of { "mesh": Node3D, "col": int, "damage": int, "speed": float, "is_charged": bool, "hit_indices": Array }
var active_projectiles: Array = []

# Trauma Camera Shake & Manual Camera Control
var trauma: float = 0.0
var initial_cam_pos: Vector3
var initial_cam_rot: Vector3
var base_cam_pos: Vector3
var base_cam_rot: Vector3
var manual_camera_enabled: bool = false
var manual_cam_pos: Vector3 = Vector3(0.0, 3.60, 6.80)
var manual_cam_rot: Vector3 = Vector3(-12.5, 0.0, 0.0)
var manual_cam_fov: float = 62.0

# Panel Mesh storage [row][col]
var panel_nodes: Array = []
# Telegraph timers: { "key": { "row": r, "col": c, "time": t, "max": m, "damage": d, "mesh": node } }
var active_telegraphs: Dictionary = {}

# Compute dial in combat
var compute_pct: float = 0.0
const COMPUTE_FILL_RATE: float = 0.22 # ~4.5 seconds to 100%

# Current battle configuration
var current_config: Dictionary = {}
var _tut_shield: bool = false        # tutorial: enemy is shielded until the player parries once
var _tut_parry_done: bool = false
var _tut_hint_cd: float = 0.0
var _cur_hit_charged: bool = false
var is_battle_active: bool = false   # set true by setup_battle(); true by default let a hidden battle drain HP at launch
var is_paused: bool = false
var _battle_gen: int = 0

# Combo tracking
var last_chip_tag: String = ""

# Cinematic Attack Zoom & Hit-Stop tracking
var is_prompt_active: bool = false
var active_prompt_name: String = ""
var zoom_offset_pos: Vector3 = Vector3.ZERO
var zoom_offset_fov: float = 0.0
var is_hit_stop_active: bool = false

func _ready() -> void:
	_apply_camera_config()
	get_viewport().size_changed.connect(update_camera_framing)
	_build_cyberspace_backdrop()
	_build_3d_grid_panels()
	_setup_hero_shield_mesh()
	_setup_hero_parry_cue()
	_spawn_hero_billboard()
	_build_lock_on_reticle()
	battle_recorder = BattleRecorder.new()
	battle_recorder.name = "BattleRecorder"
	add_child(battle_recorder)
	apply_tuning()
	
	if current_config.is_empty() and get_tree().current_scene == self:   # standalone test only; inside the app a hidden default fight drained HP at launch
		setup_battle({
			"name": "Trojan Simulation",
			"enemies": [["trojan_tut", 4, 1]],
			"tokens": 25,
			"exp": 50,
			"reward": "Cannon"
		})

## How many enemies one fight may hold. Grows with the enemy side of the arena (lanes x rows), so a bigger
## arena allows more enemies and a small one stays readable. The TUNING panel can force a number (0 = auto).
func enemy_cap_for_arena() -> int:
	var forced: int = int(BattleTuning.get_f("enemy_cap"))
	if forced > 0:
		return forced
	var tiles: int = maxi(1, lanes * maxi(1, rows - enemy_min_row))
	return clampi(tiles / 3, 2, 8)

signal think_time_over

## THINK MODE: while the player edits the order queue the fight runs slowly (not paused) for a limited
## real-time budget. When the budget ends the UI is told to close.
var think_mode: bool = false
var think_left: float = 0.0

func base_time_scale() -> float:
	if not is_battle_active or intro_active:
		return 1.0
	if think_mode:
		return BattleTuning.get_f("think_slow")
	return BattleTuning.time_scale()

func begin_think() -> void:
	if not is_battle_active or intro_active:
		return
	think_mode = true
	think_left = BattleTuning.get_f("think_seconds")
	BattleTuning.log_event("THINK", "start x%.2f for %.1fs" % [BattleTuning.get_f("think_slow"), think_left])
	BattleVoice.play(self, "think_slowdown")
	if not is_hit_stop_active:
		Engine.time_scale = base_time_scale()

func end_think() -> void:
	if not think_mode:
		return
	think_mode = false
	BattleTuning.log_event("THINK", "end")
	if not is_hit_stop_active:
		Engine.time_scale = base_time_scale()

## Reads the live TUNING values (debug panel) into the arena. Safe to call at any time.
func apply_tuning() -> void:
	PARRY_WINDOW_SEC = BattleTuning.get_f("parry_window")
	BUSTER_FIRE_COOLDOWN = BattleTuning.get_f("buster_cooldown")
	BUSTER_CHARGE_MAX = BattleTuning.get_f("buster_charge_max")
	if is_battle_active and not is_hit_stop_active:
		Engine.time_scale = base_time_scale()

func _vibrate(ms: int) -> void:
	if Global.battery_saver:
		return
	if DisplayServer.get_name() != "headless":
		Input.vibrate_handheld(ms)

func set_paused(val: bool) -> void:
	is_paused = val

func abort_battle() -> void:
	_battle_gen += 1
	is_battle_active = false
	intro_active = false
	_intro_hide_card()
	if is_instance_valid(_intro_layer):
		for ch in _intro_layer.get_children():
			if not ch.has_meta("intro_catcher"):
				ch.queue_free()
		_intro_layer.visible = false
	is_paused = false
	is_charging_buster = false
	buster_charge_timer = 0.0
	hero_barrier_timer = 0.0
	hero_shield_active = false
	guard_cooldown_timer = 0.0
	prompt_lock_timer = 0.0
	if is_instance_valid(hero_shield_mesh):
		hero_shield_mesh.visible = false
	if is_instance_valid(hero_parry_cue):
		hero_parry_cue.visible = false
	if is_instance_valid(hero_sprite):
		hero_sprite.modulate = Color.WHITE
	_clear_telegraphs()
	_clear_projectiles()
	_clear_enemies()

func _battle_timer(dur: float, ignore_time_scale: bool = false) -> SceneTreeTimer:
	return get_tree().create_timer(dur, false, false, ignore_time_scale)

func setup_battle(config: Dictionary) -> void:
	refresh_hero_model()
	_battle_gen += 1
	current_config = config
	is_battle_active = true
	is_paused = false
	_tut_shield = bool(config.get("is_tutorial", false))
	_tut_parry_done = false
	_tut_hint_cd = 0.0
	think_mode = false
	intro_active = BattleTuning.get_f("intro_on") >= 0.5 and not bool(config.get("skip_intro", false)) and DisplayServer.get_name() != "headless"
	apply_tuning()
	BattleTuning.log_event("START", "battle '%s'  speed x%.2f" % [str(config.get("name", "?")), BattleTuning.time_scale()])
	compute_pct = 50.0 # start at 50% ready
	last_chip_tag = ""
	queued_hero_move = Vector2i.ZERO
	queued_hero_move2 = Vector2i.ZERO
	guard_cooldown_timer = 0.0
	hero_barrier_timer = 0.0
	hero_shield_active = false
	if is_instance_valid(hero_shield_mesh):
		hero_shield_mesh.visible = false
	if is_instance_valid(hero_parry_cue):
		hero_parry_cue.visible = false
	is_warp_slashing = false
	buster_cooldown_timer = 0.0
	auto_charge_timer = 0.0
	_charge_ready_notified = false
	prompt_lock_timer = 0.0
	active_program_advance = {}
	prompts_locked_changed.emit(0.0)
	battle_elapsed_time = 0.0
	battle_damage_taken = 0
	battle_moves_count = 0
	battle_parries_landed = 0
	battle_counters_landed = 0
	if is_instance_valid(hero_prompt_stack):
		hero_prompt_stack.visible = true
	
	# Extract dynamic grid topology (Standard 3x6 default, or custom per level)
	var prev_lanes = lanes
	var prev_rows = rows
	lanes = config.get("lanes", 3)
	rows = config.get("rows", 6)
	player_max_row = config.get("player_max_row", (rows / 2) - 1)
	enemy_min_row = config.get("enemy_min_row", rows / 2)
	
	if lanes != prev_lanes or rows != prev_rows or panel_nodes.is_empty():
		_apply_camera_config()
		_build_3d_grid_panels()
	else:
		for r_i in range(panel_nodes.size()):
			for c_i in range(panel_nodes[r_i].size()):
				set_panel_state(r_i, c_i, "normal")
	
	var traps_cfg = config.get("traps", {})
	if traps_cfg is Dictionary:
		for t_key in traps_cfg.keys():
			var parts = str(t_key).replace("_", ",").split(",")
			if parts.size() >= 2:
				set_panel_state(int(parts[0]), int(parts[1]), str(traps_cfg[t_key]))
	if bool(config.get("is_sandbox", false)):
		_place_high_ground_sandbox()   # prototype: 2 high-ground tiles on the player side
	
	_clear_telegraphs()
	_clear_projectiles()
	_clear_enemies()
	
	# Update backdrop texture
	var wave_idx = config.get("wave", config.get("wave_index", 0))
	if config.has("background"):
		var custom_bg = config["background"]
		if custom_bg is Texture2D:
			set_backdrop_texture(custom_bg)
		elif custom_bg is String:
			var loaded_bg = load(custom_bg)
			if loaded_bg is Texture2D:
				set_backdrop_texture(loaded_bg)
	else:
		update_background(wave_idx)
	
	# Spawn enemies from config
	var enemy_defs = config.get("enemies", [["trojan_tut", 4, 1]])
	var enemy_cap: int = enemy_cap_for_arena()
	if enemy_defs.size() > enemy_cap:
		BattleTuning.log_event("CAP", "enemy list cut from %d to %d (arena %dx%d)" % [enemy_defs.size(), enemy_cap, lanes, rows])
		enemy_defs = enemy_defs.slice(0, enemy_cap)
	for i in range(enemy_defs.size()):
		var def = enemy_defs[i]
		var v_id = def[0]
		var r = clampi(enemy_min_row + 1, enemy_min_row, rows - 1)
		var c = lanes / 2
		if def.size() >= 3:
			if def[1] >= enemy_min_row:
				r = clampi(def[1], enemy_min_row, rows - 1)
				c = clampi(def[2], 0, lanes - 1)
			else:
				r = clampi(def[1], enemy_min_row, rows - 1)
				c = clampi(def[2], 0, lanes - 1)
		_spawn_enemy(i, v_id, r, c)
	
	# Reset hero pos
	hero_row = clampi(config.get("hero_row", player_max_row / 2), 0, player_max_row)
	hero_col = clampi(config.get("hero_col", lanes / 2), 0, lanes - 1)
	_update_hero_position_immediate()
	if not manual_camera_enabled:
		update_camera_framing()
	if hero_sprite:
		hero_sprite.play("idle")
	if intro_active:
		play_intro()

# ---------------------------------------------------------------- battle intro fly-over
signal intro_finished

var intro_active: bool = false
var _intro_pos: Vector3 = Vector3.ZERO
var _intro_rot: Vector3 = Vector3.ZERO
var _intro_fov: float = 62.0
var _intro_tween: Tween = null
var _intro_layer: CanvasLayer = null
var _intro_card: PanelContainer = null
var _intro_skip_requested: bool = false

func _cam_look_rot(from: Vector3, target: Vector3) -> Vector3:
	var d: Vector3 = target - from
	var pitch: float = rad_to_deg(atan2(d.y, sqrt(d.x * d.x + d.z * d.z)))
	var yaw: float = rad_to_deg(atan2(-d.x, -d.z))
	return Vector3(pitch, yaw, 0.0)

func _apply_intro_camera() -> void:
	if not is_instance_valid(camera):
		return
	camera.position = _intro_pos
	camera.rotation_degrees = _intro_rot
	camera.fov = _intro_fov

func _intro_fly(to_pos: Vector3, look_at_pt: Vector3, fov_to: float, dur: float) -> void:
	_intro_tween = create_tween().set_parallel(true).set_ignore_time_scale(true)
	_intro_tween.tween_property(self, "_intro_pos", to_pos, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_intro_tween.tween_property(self, "_intro_rot", _cam_look_rot(to_pos, look_at_pt), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_intro_tween.tween_property(self, "_intro_fov", fov_to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _intro_wait(sec: float) -> void:
	var t: float = 0.0
	while t < sec and intro_active and not _intro_skip_requested:
		await get_tree().process_frame
		t += get_process_delta_time() / maxf(Engine.time_scale, 0.05)

func _intro_label(txt: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", maxi(2, size / 6))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _intro_show_card(title: String, accent: Color, rows_arr: Array) -> void:
	_intro_hide_card()
	var card := PanelContainer.new()
	card.set_meta("tk_skip", true)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.10, 0.88)
	sb.border_color = accent
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.anchor_left = 0.05
	card.anchor_right = 0.95
	card.anchor_top = 0.50
	card.anchor_bottom = 0.50
	card.grow_vertical = Control.GROW_DIRECTION_END
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)
	vb.add_child(_intro_label(title, 38, accent))
	for r in rows_arr:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var k := _intro_label(str(r[0]), 22, Color(0.62, 0.72, 0.85))
		k.custom_minimum_size = Vector2(130, 0)
		var v := _intro_label(str(r[1]), 24, Color(1, 1, 1))
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(k)
		row.add_child(v)
		vb.add_child(row)
	_intro_layer.add_child(card)
	_intro_card = card
	card.modulate.a = 0.0
	card.scale = Vector2.ONE
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(card, "modulate:a", 1.0, 0.25)

func _intro_hide_card() -> void:
	if is_instance_valid(_intro_card):
		_intro_card.queue_free()
	_intro_card = null

func _enemy_ability_lines(e: Dictionary) -> String:
	var a: Array[String] = []
	var tt: String = str(e.get("tele_type", "STRIKE")).to_upper()
	a.append("%s attack" % tt.capitalize())
	if bool(e.get("boss", false)): a.append("Boss sweep")
	if bool(e.get("ram", false)): a.append("Ram dash")
	if float(e.get("echo", 0.0)) > 0.0: a.append("Echo repeat")
	if float(e.get("dark_every", 0.0)) > 0.0: a.append("Goes dark")
	if float(e.get("fade_for", 0.0)) > 0.0: a.append("Cloaks")
	if float(e.get("greys", 0.0)) > 0.0: a.append("Greys tiles")
	if float(e.get("mark_every", 0.0)) > 0.0: a.append("Marks you")
	if float(e.get("revive", 0.0)) > 0.0: a.append("Revives once")
	if int(e.get("sleep_every", 0)) > 0: a.append("Sleep strike")
	return ", ".join(a)

func skip_intro() -> void:
	if intro_active:
		_intro_skip_requested = true

func play_intro() -> void:
	var gen: int = _battle_gen
	_intro_skip_requested = false
	Engine.time_scale = 1.0
	if not is_instance_valid(_intro_layer):
		_intro_layer = CanvasLayer.new()
		_intro_layer.layer = 5
		add_child(_intro_layer)
		var catcher := Control.new()
		catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
		catcher.mouse_filter = Control.MOUSE_FILTER_STOP
		catcher.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed):
				skip_intro())
		_intro_layer.add_child(catcher)
		catcher.set_meta("intro_catcher", true)
	_intro_layer.visible = true
	var hint := _intro_label("TAP TO SKIP", 22, Color(1, 1, 1, 0.9))
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint.offset_top = 14.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_layer.add_child(hint)
	# 1) top view of the whole battlefield
	_intro_pos = Vector3(0.0, 15.0, 1.5)
	_intro_rot = _cam_look_rot(_intro_pos, Vector3(0.0, 0.0, -0.4))
	_intro_fov = 62.0
	_apply_intro_camera()
	var intro_banner := _intro_label("BATTLEFIELD", 44, Color(0.3, 0.9, 1.0))
	intro_banner.autowrap_mode = TextServer.AUTOWRAP_OFF
	intro_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	intro_banner.offset_top = 70.0
	intro_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_layer.add_child(intro_banner)
	await _intro_wait(1.0)
	if gen != _battle_gen: return
	intro_banner.queue_free()
	# 2) pan down to the hero
	var hero_w: Vector3 = grid_to_world_3d(hero_row, hero_col)
	var hero_cam: Vector3 = hero_w + Vector3(1.5, 1.7, 3.6)
	_intro_fly(hero_cam, hero_w + Vector3(0, 0.1, 0), 55.0, 1.7)
	await _intro_wait(1.5)
	if gen != _battle_gen: return
	var buster_dmg: int = 6 + Global.buster_power_count * 2
	var charged_dmg: int = 45 + Global.buster_power_count * 5
	_intro_show_card(Global.shown_agent_name(), Color(0.3, 0.9, 1.0), [
		["HEALTH", "%d / %d" % [Global.hp, Global.max_hp]],
		["ATTACK", "%d  (charged %d)" % [buster_dmg, charged_dmg]],
		["ARMOR", "0  (use GUARD to block)"],
	])
	await _intro_wait(2.6)
	if gen != _battle_gen: return
	_intro_hide_card()
	# 3) pan to each enemy
	var seen: Dictionary = {}
	var shown: int = 0
	for e in enemies:
		if not intro_active or _intro_skip_requested or gen != _battle_gen: break
		if shown >= 3: break
		var eid: String = str(e.get("id", ""))
		if seen.has(eid): continue
		seen[eid] = true
		shown += 1
		var spr: Node3D = e.get("sprite", null) as Node3D
		var ep: Vector3 = spr.position if is_instance_valid(spr) else grid_to_world_3d(int(e["row"]), int(e["col"]))
		var ecam: Vector3 = ep + Vector3(-1.2, 1.9, 4.2)
		_intro_fly(ecam, ep + Vector3(0, 0.0, 0), 55.0, 1.3)
		await _intro_wait(1.1)
		if gen != _battle_gen: return
		var armor_txt: String = "ARMORED (takes half damage until broken)" if bool(e.get("armor", false)) else "0"
		var weak_txt: String = str(e.get("weak_badge", ""))
		if weak_txt.strip_edges() == "":
			weak_txt = "none"
		_intro_show_card(str(e.get("name", "Virus")).to_upper(), Color(1.0, 0.35, 0.45), [
			["HEALTH", "%d" % int(e["max_hp"])],
			["ARMOR", armor_txt],
			["ATTACK", "%d" % int(e.get("dmg", 10))],
			["ABILITIES", _enemy_ability_lines(e)],
			["WEAKNESS", weak_txt],
		])
		await _intro_wait(3.2)
		if gen != _battle_gen: return
		_intro_hide_card()
	# 4) move behind the hero, normal gameplay view
	_intro_hide_card()
	hint.queue_free()
	var end_target: Vector3 = _get_hero_camera_target()
	var end_rot: Vector3 = initial_cam_rot
	_intro_tween = create_tween().set_parallel(true).set_ignore_time_scale(true)
	var fly_t: float = 0.5 if _intro_skip_requested else 1.4
	_intro_tween.tween_property(self, "_intro_pos", end_target, fly_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_intro_tween.tween_property(self, "_intro_rot", end_rot, fly_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_intro_tween.tween_property(self, "_intro_fov", camera_fov, fly_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(fly_t + 0.05, true, false, true).timeout
	if gen != _battle_gen: return
	# 5) READY! START!
	await _intro_callout("READY!", Color(1.0, 0.85, 0.2), 0.9)
	if gen != _battle_gen: return
	await _intro_callout("START!", Color(0.3, 1.0, 0.5), 0.6)
	if gen != _battle_gen: return
	_end_intro()

func _intro_callout(txt: String, col: Color, hold: float) -> void:
	var l := _intro_label(txt, 110, col)
	l.add_theme_font_override("font", Global.font_display)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.pivot_offset = get_viewport().get_visible_rect().size * 0.5
	l.scale = Vector2(2.2, 2.2)
	l.modulate.a = 0.0
	_intro_layer.add_child(l)
	SoundManager.play_confirm()
	var tw := create_tween().set_parallel(true).set_ignore_time_scale(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	await get_tree().create_timer(hold, true, false, true).timeout
	if is_instance_valid(l):
		l.queue_free()

func _end_intro() -> void:
	if not intro_active:
		return
	intro_active = false
	_intro_hide_card()
	if is_instance_valid(_intro_layer):
		for ch in _intro_layer.get_children():
			if not ch.has_meta("intro_catcher"):
				ch.queue_free()
		_intro_layer.visible = false
	base_cam_pos = _get_hero_camera_target()
	base_cam_rot = initial_cam_rot
	if is_instance_valid(camera):
		camera.fov = camera_fov
	Engine.time_scale = base_time_scale()
	intro_finished.emit()

func _process(delta: float) -> void:
	if intro_active:
		_apply_intro_camera()
		return
	if not is_battle_active and not is_hit_stop_active and not is_equal_approx(Engine.time_scale, 1.0):
		Engine.time_scale = 1.0   # leave the battle speed setting behind when the fight is over
	if think_mode and is_battle_active and not is_paused:
		think_left -= delta / maxf(Engine.time_scale, 0.05)   # real seconds, not slowed game seconds
		if think_left <= 0.0:
			think_left = 0.0
			think_time_over.emit()
	if not is_battle_active or is_paused:
		return
	
	# Performance & cooldown timers
	battle_elapsed_time += delta
	var compute_mult := 1.0 + 0.15 * float(Global.compute_boost_count)
	compute_pct = minf(100.0, compute_pct + delta * BattleTuning.get_f("compute_rate") * compute_mult * 100.0)
	guard_cooldown_timer = maxf(0.0, guard_cooldown_timer - delta)
	if hero_barrier_timer > 0.0:
		hero_barrier_timer = maxf(0.0, hero_barrier_timer - delta)
		hero_shield_active = (hero_barrier_timer > 0.0)
		if is_instance_valid(hero_shield_mesh):
			hero_shield_mesh.visible = hero_shield_active
			if hero_shield_active:
				hero_shield_mesh.rotation.y += delta * 2.2
				var sp := 1.0 + sin(Time.get_ticks_msec() * 0.012) * 0.04
				hero_shield_mesh.scale = Vector3(sp, sp, sp)
		if not hero_shield_active and is_instance_valid(hero_sprite):
			hero_sprite.modulate = Color.WHITE
	buster_cooldown_timer = maxf(0.0, buster_cooldown_timer - delta)
	if prompt_lock_timer > 0.0:
		prompt_lock_timer = maxf(0.0, prompt_lock_timer - delta)
		if prompt_lock_timer <= 0.0:
			prompts_locked_changed.emit(0.0)
	_update_hero_prompt_stack_visuals()
	_scale_enemy_hp_labels()
	_layout_enemy_labels()
	
	# Buster manual & Star Force Auto-Charge update
	if is_charging_buster:
		buster_charge_timer = minf(BUSTER_CHARGE_MAX, buster_charge_timer + delta)
		var is_max = (buster_charge_timer >= BUSTER_CHARGE_MAX) or (auto_charge_timer >= AUTO_CHARGE_DURATION)
		if is_max:
			if hero_sprite and hero_sprite.animation != "charge":
				hero_sprite.play("charge")
			if hero_sprite:
				var pulse = sin(Time.get_ticks_msec() * 0.02) * 0.3 + 1.2
				hero_sprite.modulate = Color(pulse * 1.3, pulse * 1.1, pulse * 0.4)
		if is_instance_valid(hero_charge_aura):
			hero_charge_aura.rotation.y += delta * 12.0
			var ring = hero_charge_aura.get_node_or_null("Ring")
			if ring and ring.material_override:
				var r_mat: StandardMaterial3D = ring.material_override
				if is_max:
					var p = sin(Time.get_ticks_msec() * 0.025) * 0.25 + 1.25
					r_mat.emission = Color(1.3 * p, 1.1 * p, 0.25)
					r_mat.emission_energy_multiplier = 4.2
					ring.scale = Vector3.ONE * (1.1 + sin(Time.get_ticks_msec() * 0.03) * 0.15)
				else:
					var pct = buster_charge_timer / BUSTER_CHARGE_MAX
					r_mat.emission = Color(0.2 + pct * 0.8, 0.85 + pct * 0.2, 1.0)
					r_mat.emission_energy_multiplier = 2.0 + pct * 1.5
					ring.scale = Vector3.ONE * (0.8 + pct * 0.3)
	else:
		auto_charge_timer = minf(AUTO_CHARGE_DURATION, auto_charge_timer + delta)
		if is_instance_valid(hero_sprite) and not hero_shield_active:
			if auto_charge_timer >= AUTO_CHARGE_DURATION:
				var gp = sin(Time.get_ticks_msec() * 0.015) * 0.14 + 1.16
				hero_sprite.modulate = Color(gp * 1.08, gp * 1.02, 0.86)
			elif hero_sprite.modulate != Color.WHITE:
				hero_sprite.modulate = Color.WHITE
	
	var is_fully_charged = (buster_charge_timer >= BUSTER_CHARGE_MAX) or (auto_charge_timer >= AUTO_CHARGE_DURATION)
	if is_fully_charged and not _charge_ready_notified:
		_charge_ready_notified = true
		_vibrate(20)
	
	# Update active projectiles
	_update_projectiles(delta)
	
	# Update telegraphs
	_update_telegraphs(delta)
	
	# Update active enemies AI
	_update_enemies_ai(delta)
	
	# Update 3D lock-on reticle & dynamic panel glows
	_update_lock_on_reticle(delta)
	_update_panel_visuals(delta)
	
	# Dynamic Over-The-Shoulder Camera Tracking (or Manual Camera override)
	if manual_camera_enabled:
		base_cam_pos = manual_cam_pos
		base_cam_rot = manual_cam_rot
	else:
		var target_cam = _get_hero_camera_target()
		var damp = 1.0 - exp(-12.0 * delta)
		base_cam_pos.x = lerpf(base_cam_pos.x, target_cam.x, damp)
		base_cam_pos.y = lerpf(base_cam_pos.y, target_cam.y, damp)
		base_cam_pos.z = lerpf(base_cam_pos.z, target_cam.z, damp)

	# Apply trauma camera shake
	var shake_pos = Vector3.ZERO
	var shake_rot = Vector3.ZERO
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - delta * 3.0)
		var shake = trauma * trauma
		shake_pos = Vector3(
			randf_range(-0.22, 0.22) * shake,
			randf_range(-0.16, 0.16) * shake,
			randf_range(-0.22, 0.22) * shake
		)
		shake_rot = Vector3(
			randf_range(-1.8, 1.8) * shake,
			randf_range(-2.2, 2.2) * shake,
			randf_range(-1.2, 1.2) * shake
		)
	
	if is_instance_valid(camera):
		if manual_camera_enabled:
			camera.position = base_cam_pos + shake_pos
			camera.rotation_degrees = base_cam_rot + shake_rot
			camera.fov = clampf(manual_cam_fov, 25.0, 90.0)
		else:
			camera.position = base_cam_pos + zoom_offset_pos + shake_pos
			camera.rotation_degrees = base_cam_rot + shake_rot
			camera.fov = clampf(camera_fov + zoom_offset_fov, 25.0, 85.0)

func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)

# --- CYBERSPACE BACKDROP & PARTICLES ---
func _build_cyberspace_backdrop() -> void:
	if not background_root:
		background_root = get_node_or_null("BackgroundRoot")
	if not background_root:
		return
	
	backdrop_mesh = background_root.get_node_or_null("ArenaBackdrop")
	if not backdrop_mesh:
		backdrop_mesh = MeshInstance3D.new()
		backdrop_mesh.name = "ArenaBackdrop"
		var q_mesh = QuadMesh.new()
		q_mesh.size = Vector2(38.0, 24.0)
		backdrop_mesh.mesh = q_mesh
		
		var b_mat = StandardMaterial3D.new()
		b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b_mat.albedo_texture = BG_DEFAULT
		backdrop_mesh.material_override = b_mat
		background_root.add_child(backdrop_mesh)
	else:
		var b_mat = backdrop_mesh.material_override as StandardMaterial3D
		if not b_mat:
			b_mat = StandardMaterial3D.new()
			b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			b_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			backdrop_mesh.material_override = b_mat
		if not b_mat.albedo_texture:
			b_mat.albedo_texture = BG_DEFAULT
	
	_update_backdrop_transform()
	
	# Ambient Floating Cyberspace Data Particles across wide arena
	for child in background_root.get_children():
		if child is CPUParticles3D:
			child.queue_free()
	
	var particles = CPUParticles3D.new()
	particles.name = "AmbientDataParticles"
	particles.emitting = true
	particles.amount = 48
	particles.lifetime = 4.0
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(4.0, 0.6, 7.5)
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 15.0
	particles.gravity = Vector3(0, 0.35, 0)
	particles.initial_velocity_min = 0.5
	particles.initial_velocity_max = 1.3
	
	var p_mesh = BoxMesh.new()
	p_mesh.size = Vector3(0.08, 0.08, 0.08)
	particles.mesh = p_mesh
	
	var p_mat = StandardMaterial3D.new()
	p_mat.albedo_color = Color(0.2, 0.85, 1.0, 0.8)
	p_mat.emission_enabled = true
	p_mat.emission = Color(0.1, 0.8, 1.0)
	p_mat.emission_energy_multiplier = 2.5
	particles.material_override = p_mat
	particles.position = Vector3(0.0, -0.2, 0.0)
	background_root.add_child(particles)

	_build_skyline()

func _build_skyline() -> void:
	# Distant data towers along the horizon so the arena does not feel like an empty void.
	if not background_root:
		return
	var old_sky = background_root.get_node_or_null("Skyline")
	if old_sky:
		old_sky.queue_free()
	var sky := Node3D.new()
	sky.name = "Skyline"
	var rng := RandomNumberGenerator.new()
	rng.seed = 4177
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.03, 0.07, 0.14)
	body.emission_enabled = true
	body.emission = Color(0.05, 0.30, 0.45)
	body.emission_energy_multiplier = 0.35
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = Color(0.35, 0.9, 1.0)
	var x := -17.0
	while x < 17.0:
		var w := rng.randf_range(1.0, 2.2)
		var h := rng.randf_range(1.5, 5.5)
		var tower := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, 1.2)
		tower.mesh = bm
		tower.material_override = body
		tower.position = Vector3(x + w * 0.5, h * 0.5 - 0.3, -13.0 - rng.randf_range(0.0, 3.0))
		sky.add_child(tower)
		var top := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(w * 0.9, 0.06, 0.06)
		top.mesh = tm
		top.material_override = lit
		top.position = tower.position + Vector3(0.0, h * 0.5 + 0.02, 0.65)
		sky.add_child(top)
		x += w + rng.randf_range(0.2, 0.9)
	background_root.add_child(sky)

func update_background(wave_idx: int) -> void:
	var target_tex = BG_DEFAULT
	if wave_idx == 3:
		target_tex = BG_LACUNA_SINGULARITY
	elif wave_idx >= 4:
		target_tex = BG_LACUNA_OVERRUN
	set_backdrop_texture(target_tex)

func set_backdrop_texture(tex: Texture2D) -> void:
	if not backdrop_mesh:
		backdrop_mesh = get_node_or_null("BackgroundRoot/ArenaBackdrop")
	if not backdrop_mesh:
		return
	var mat = backdrop_mesh.material_override as StandardMaterial3D
	if not mat:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		backdrop_mesh.material_override = mat
	mat.albedo_texture = tex

## Positions, orients, and scales the backdrop quad behind the deep Star Force arena
func _update_backdrop_transform() -> void:
	if not is_instance_valid(backdrop_mesh):
		backdrop_mesh = get_node_or_null("BackgroundRoot/ArenaBackdrop")
	if not backdrop_mesh:
		return
	
	backdrop_mesh.position = Vector3(0.0, 6.5, -22.0)
	backdrop_mesh.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
	
	var qm = backdrop_mesh.mesh as QuadMesh
	if not qm:
		qm = QuadMesh.new()
		backdrop_mesh.mesh = qm
	qm.size = Vector2(56.0, 36.0)

func _setup_hero_shield_mesh() -> void:
	hero_shield_mesh = MeshInstance3D.new()
	var sph = SphereMesh.new()
	sph.radius = 1.05
	sph.height = 2.10
	hero_shield_mesh.mesh = sph
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.1, 0.85, 1.0, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.9, 1.2)
	mat.emission_energy_multiplier = 2.5
	hero_shield_mesh.material_override = mat
	hero_shield_mesh.visible = false
	entities_root.add_child(hero_shield_mesh)

func _setup_hero_parry_cue() -> void:
	hero_parry_cue = Node3D.new()
	hero_parry_cue.name = "HeroParryCue"
	hero_parry_cue.visible = false
	
	var parry_lbl := Label3D.new()
	parry_lbl.name = "ParryText"
	parry_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parry_lbl.text = "★ PARRY! ★"
	parry_lbl.font_size = 24
	parry_lbl.pixel_size = 0.011
	parry_lbl.modulate = Color(0.45, 1.0, 0.55)
	parry_lbl.outline_modulate = Color(0.01, 0.08, 0.04, 1.0)
	parry_lbl.outline_size = 8
	parry_lbl.render_priority = 5
	parry_lbl.position = Vector3(0.0, 0.85, 0.0)
	parry_lbl.visible = false   # the screen ring already says PARRY!
	hero_parry_cue.add_child(parry_lbl)
	
	_hero_parry_star = Node3D.new()
	_hero_parry_star.name = "ParryStar"
	_hero_parry_star.position = Vector3(0.0, 0.25, 0.42)
	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	star_mat.albedo_color = Color(0.55, 1.0, 0.65, 0.95)
	star_mat.emission_enabled = true
	star_mat.emission = Color(0.4, 1.8, 0.55)
	star_mat.emission_energy_multiplier = 4.5
	
	var bar_h := MeshInstance3D.new()
	var mh := BoxMesh.new()
	mh.size = Vector3(1.15, 0.10, 0.08)
	bar_h.mesh = mh
	bar_h.material_override = star_mat
	_hero_parry_star.add_child(bar_h)
	
	var bar_v := MeshInstance3D.new()
	var mv := BoxMesh.new()
	mv.size = Vector3(0.10, 1.15, 0.08)
	bar_v.mesh = mv
	bar_v.material_override = star_mat
	_hero_parry_star.add_child(bar_v)
	
	hero_parry_cue.add_child(_hero_parry_star)
	entities_root.add_child(hero_parry_cue)

# --- 3D MEGA MAN STAR FORCE GRID PANEL GENERATION ---
func _build_3d_grid_panels() -> void:
	for child in panels_root.get_children():
		child.queue_free()
	panel_nodes.clear()
	
	# Solid Under-Platform Backing Plate
	var backing = MeshInstance3D.new()
	backing.name = "GridBackingPlate"
	var b_box = BoxMesh.new()
	b_box.size = Vector3(float(lanes) * TILE_SPACING_X + 0.80, 0.14, float(rows) * TILE_SPACING_Z + 0.80)
	backing.mesh = b_box
	var back_mat = StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.012, 0.022, 0.048, 1.0)
	back_mat.metallic = 0.0
	back_mat.roughness = 1.0
	backing.material_override = back_mat
	backing.position = Vector3(0.0, -0.22, 0.0)
	panels_root.add_child(backing)
	
	for r in range(rows):
		var row_arr = []
		for c in range(lanes):
			var is_player = (r <= player_max_row)
			var tile_group = Node3D.new()
			tile_group.position = grid_to_world_3d(r, c)
			
			# 1. Solid 3D Base Slab (Star Force heavy combat platform)
			var slab = MeshInstance3D.new()
			var s_box = BoxMesh.new()
			s_box.size = Vector3(2.40, 0.28, 2.25)
			slab.mesh = s_box
			var slab_mat = StandardMaterial3D.new()
			slab_mat.metallic = 0.0
			slab_mat.roughness = 0.88
			slab_mat.albedo_color = Color(0.04, 0.16, 0.38, 1.0) if is_player else Color(0.38, 0.05, 0.09, 1.0)
			slab.material_override = slab_mat
			slab.position = Vector3(0.0, -0.14, 0.0)
			tile_group.add_child(slab)
			
			# 2. Solid Top Face Plate (100% opaque Battle Network / Star Force tile surface)
			var plate = MeshInstance3D.new()
			var box = BoxMesh.new()
			box.size = Vector3(2.32, 0.025, 2.18)
			plate.mesh = box
			var mat = StandardMaterial3D.new()
			mat.metallic = 0.0
			mat.roughness = 0.82
			if is_player:
				mat.albedo_color = TILE_PLAYER_PLATE # Solid cyan-blue
			else:
				mat.albedo_color = TILE_ENEMY_PLATE # Solid ruby-red
			plate.material_override = mat
			plate.position = Vector3(0.0, 0.005, 0.0)
			tile_group.add_child(plate)
			
			# 3. High-Tech Inset Neon Bevel Rim Border
			var rim = MeshInstance3D.new()
			var rim_box = BoxMesh.new()
			rim_box.size = Vector3(2.35, 0.02, 2.21)
			rim.mesh = rim_box
			var rim_mat = StandardMaterial3D.new()
			rim_mat.albedo_color = TILE_PLAYER_RIM if is_player else TILE_ENEMY_RIM
			rim_mat.emission_enabled = true
			rim_mat.emission = Color(0.2, 0.95, 1.0) if is_player else Color(1.0, 0.25, 0.38)
			rim_mat.emission_energy_multiplier = 0.35
			rim.material_override = rim_mat
			rim.position = Vector3(0.0, 0.015, 0.0)
			tile_group.add_child(rim)
			
			# 4. Center Glowing Circuit Core
			var core = MeshInstance3D.new()
			var core_box = BoxMesh.new()
			core_box.size = Vector3(1.65, 0.012, 1.55)
			core.mesh = core_box
			var core_mat = StandardMaterial3D.new()
			core_mat.emission_enabled = true
			core_mat.emission = Color(0.15, 0.75, 1.0) if is_player else Color(1.0, 0.25, 0.38)
			core_mat.emission_energy_multiplier = 0.20
			core.material_override = core_mat
			core.position = Vector3(0.0, 0.022, 0.0)
			tile_group.add_child(core)
			
			panels_root.add_child(tile_group)
			row_arr.append({
				"group": tile_group,
				"slab": slab,
				"plate": plate,
				"mat": mat,
				"rim": rim,
				"rim_mat": rim_mat,
				"core": core,
				"core_mat": core_mat,
				"is_player": is_player,
				"row": r,
				"col": c,
				"state": "normal",
				"regen_timer": 0.0,
				"trap_mesh": null,
				"heal_tick_timer": 0.0
			})
		panel_nodes.append(row_arr)

func _is_tile_occupied(r: int, c: int) -> bool:
	if hero_row == r and hero_col == c:
		return true
	for e in enemies:
		if e["alive"] and int(e["row"]) == r and int(e["col"]) == c:
			return true
	return false

func is_panel_walkable(r: int, c: int) -> bool:
	if r < 0 or r >= panel_nodes.size() or c < 0 or c >= panel_nodes[r].size():
		return false
	return str(panel_nodes[r][c].get("state", "normal")) != "broken"

func set_panel_state(r: int, c: int, state: String) -> void:
	if r < 0 or r >= panel_nodes.size() or c < 0 or c >= panel_nodes[r].size():
		return
	var p = panel_nodes[r][c]
	p["state"] = state
	if is_instance_valid(p.get("trap_mesh", null)):
		p["trap_mesh"].queue_free()
	p["trap_mesh"] = null

	var is_player: bool = bool(p["is_player"])
	var slab = p["slab"] as MeshInstance3D
	var plate = p["plate"] as MeshInstance3D
	var core = p["core"] as MeshInstance3D
	var mat = p["mat"] as StandardMaterial3D
	var rim_mat = p["rim_mat"] as StandardMaterial3D
	var core_mat = p["core_mat"] as StandardMaterial3D

	match state:
		"normal":
			p["regen_timer"] = 0.0
			p["heal_tick_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = TILE_PLAYER_PLATE if is_player else TILE_ENEMY_PLATE
			if rim_mat:
				rim_mat.albedo_color = TILE_PLAYER_RIM if is_player else TILE_ENEMY_RIM
				rim_mat.emission = Color(0.2, 0.95, 1.0) if is_player else Color(1.0, 0.25, 0.38)
				rim_mat.emission_energy_multiplier = 0.35
			if core_mat:
				core_mat.emission = Color(0.15, 0.75, 1.0) if is_player else Color(1.0, 0.25, 0.38)
				core_mat.emission_energy_multiplier = 0.20
		"cracked":
			p["regen_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.28, 0.24, 0.16, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(1.0, 0.72, 0.18)
				rim_mat.emission = Color(1.0, 0.65, 0.12)
				rim_mat.emission_energy_multiplier = 0.55
			var crack_root = Node3D.new()
			crack_root.name = "CrackOverlay"
			var crack_mat = StandardMaterial3D.new()
			crack_mat.albedo_color = Color(0.05, 0.03, 0.02, 1.0)
			crack_mat.emission_enabled = true
			crack_mat.emission = Color(1.0, 0.58, 0.12)
			crack_mat.emission_energy_multiplier = 1.6
			for ang in [32.0, -32.0]:
				var bar = MeshInstance3D.new()
				var bmesh = BoxMesh.new()
				bmesh.size = Vector3(2.15, 0.03, 0.12)
				bar.mesh = bmesh
				bar.material_override = crack_mat
				bar.position = Vector3(0.0, 0.026, 0.0)
				bar.rotation_degrees.y = ang
				crack_root.add_child(bar)
			p["group"].add_child(crack_root)
			p["trap_mesh"] = crack_root
		"broken":
			p["regen_timer"] = 5.5
			if is_instance_valid(slab): slab.visible = false
			if is_instance_valid(plate): plate.visible = false
			if is_instance_valid(core): core.visible = false
			if rim_mat:
				rim_mat.albedo_color = Color(0.16, 0.18, 0.24, 0.45)
				rim_mat.emission = Color(0.12, 0.15, 0.22)
				rim_mat.emission_energy_multiplier = 0.08
		"spike":
			p["regen_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.42, 0.06, 0.24, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(1.0, 0.28, 0.12)
				rim_mat.emission = Color(1.0, 0.25, 0.10)
				rim_mat.emission_energy_multiplier = 0.70
			if core_mat:
				core_mat.emission = Color(1.0, 0.20, 0.15)
			var spike_root = Node3D.new()
			spike_root.name = "SpikeTrap"
			var sp_mat = StandardMaterial3D.new()
			sp_mat.albedo_color = Color(1.0, 0.30, 0.15)
			sp_mat.emission_enabled = true
			sp_mat.emission = Color(1.0, 0.35, 0.10)
			sp_mat.emission_energy_multiplier = 2.6
			for off in [Vector3(-0.55, 0.28, -0.55), Vector3(0.55, 0.28, -0.55), Vector3(-0.55, 0.28, 0.55), Vector3(0.55, 0.28, 0.55)]:
				var cone = MeshInstance3D.new()
				var cmesh = CylinderMesh.new()
				cmesh.top_radius = 0.01
				cmesh.bottom_radius = 0.22
				cmesh.height = 0.56
				cone.mesh = cmesh
				cone.material_override = sp_mat
				cone.position = off
				spike_root.add_child(cone)
			p["group"].add_child(spike_root)
			p["trap_mesh"] = spike_root
		"high":
			# HIGH GROUND (sandbox prototype): raised violet tile. Standing here: +30% damage dealt, +25% damage taken.
			p["regen_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.26, 0.14, 0.52, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.75, 0.55, 1.0)
				rim_mat.emission = Color(0.70, 0.50, 1.0)
				rim_mat.emission_energy_multiplier = 0.80
			if core_mat:
				core_mat.emission = Color(0.6, 0.4, 1.0)
			var hi_root = Node3D.new()
			hi_root.name = "HighGround"
			var hi_mat = StandardMaterial3D.new()
			hi_mat.albedo_color = Color(0.30, 0.16, 0.72)
			hi_mat.emission_enabled = true
			hi_mat.emission = Color(0.55, 0.40, 1.0)
			hi_mat.emission_energy_multiplier = 0.9
			var hi_block = MeshInstance3D.new()
			var hi_mesh = BoxMesh.new()
			hi_mesh.size = Vector3(1.5, 0.45, 1.5)
			hi_block.mesh = hi_mesh
			hi_block.material_override = hi_mat
			hi_block.position = Vector3(0.0, 0.22, 0.0)
			hi_root.add_child(hi_block)
			var hi_lbl = Label3D.new()
			hi_lbl.text = "▲ HIGH"
			# Printed on the front face of the block (facing the camera), not floating above it:
			# a floating label sat behind the agent's legs when the agent stood here.
			hi_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			hi_lbl.font_size = 30
			hi_lbl.pixel_size = 0.010
			hi_lbl.modulate = Color(0.95, 0.88, 1.0)
			hi_lbl.outline_size = 8
			hi_lbl.position = Vector3(0.0, 0.23, 0.77)   # block is 1.5 deep: front face at z = 0.75
			hi_root.add_child(hi_lbl)
			p["group"].add_child(hi_root)
			p["trap_mesh"] = hi_root
		"cover":
			# COVER (sandbox prototype): a small building. Standing here: -40% damage taken, -25% damage dealt.
			p["regen_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.12, 0.22, 0.34, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.35, 0.80, 1.0)
				rim_mat.emission = Color(0.30, 0.75, 1.0)
				rim_mat.emission_energy_multiplier = 0.70
			var cv_root = Node3D.new()
			cv_root.name = "CoverBuilding"
			var wall_mat = StandardMaterial3D.new()
			wall_mat.albedo_color = Color(0.22, 0.36, 0.55)
			wall_mat.emission_enabled = true
			wall_mat.emission = Color(0.20, 0.45, 0.75)
			wall_mat.emission_energy_multiplier = 0.9
			wall_mat.metallic = 0.3
			wall_mat.roughness = 0.7
			var win_mat = StandardMaterial3D.new()
			win_mat.albedo_color = Color(0.5, 0.9, 1.0)
			win_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for spec in [[Vector3(-0.42, 0.55, -0.1), Vector3(0.62, 1.1, 0.62)], [Vector3(0.38, 0.38, 0.1), Vector3(0.7, 0.76, 0.66)]]:
				var bld = MeshInstance3D.new()
				var bm = BoxMesh.new()
				bm.size = spec[1]
				bld.mesh = bm
				bld.material_override = wall_mat
				bld.position = spec[0]
				cv_root.add_child(bld)
				for wy in range(int(spec[1].y / 0.28)):
					var win = MeshInstance3D.new()
					var wm = BoxMesh.new()
					wm.size = Vector3(0.12, 0.08, 0.02)
					win.mesh = wm
					win.material_override = win_mat
					win.position = spec[0] + Vector3(-0.12 if wy % 2 == 0 else 0.12, -spec[1].y * 0.5 + 0.22 + wy * 0.28, spec[1].z * 0.5 + 0.01)
					cv_root.add_child(win)
			var cv_lbl = Label3D.new()
			cv_lbl.text = "■ COVER"
			# Small sign at the front edge of the tile (facing the camera), below the agent's feet.
			# Above the buildings it covered the agent's head when the agent stood here.
			cv_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			cv_lbl.font_size = 28
			cv_lbl.pixel_size = 0.010
			cv_lbl.modulate = Color(0.7, 0.95, 1.0)
			cv_lbl.outline_size = 8
			cv_lbl.position = Vector3(0.0, 0.18, 0.95)
			cv_root.add_child(cv_lbl)
			p["group"].add_child(cv_root)
			p["trap_mesh"] = cv_root
		"heal":
			p["regen_timer"] = 0.0
			p["heal_tick_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.08, 0.52, 0.30, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.25, 1.0, 0.55)
				rim_mat.emission = Color(0.25, 1.0, 0.55)
				rim_mat.emission_energy_multiplier = 0.65
			if core_mat:
				core_mat.emission = Color(0.2, 1.0, 0.5)
			var heal_root = Node3D.new()
			heal_root.name = "HealCross"
			var h_mat = StandardMaterial3D.new()
			h_mat.albedo_color = Color(0.35, 1.0, 0.65)
			h_mat.emission_enabled = true
			h_mat.emission = Color(0.30, 1.0, 0.60)
			h_mat.emission_energy_multiplier = 3.0
			for sz in [Vector3(0.85, 0.14, 0.26), Vector3(0.26, 0.14, 0.85)]:
				var bar = MeshInstance3D.new()
				var bmesh = BoxMesh.new()
				bmesh.size = sz
				bar.mesh = bmesh
				bar.material_override = h_mat
				bar.position = Vector3(0.0, 0.28, 0.0)
				heal_root.add_child(bar)
			p["group"].add_child(heal_root)
			p["trap_mesh"] = heal_root

func crack_panel(r: int, c: int) -> void:
	if r < 0 or r >= panel_nodes.size() or c < 0 or c >= panel_nodes[r].size():
		return
	var st = str(panel_nodes[r][c].get("state", "normal"))
	if st == "broken":
		return
	var w_pos = grid_to_world_3d(r, c) + Vector3(0.0, 0.25, 0.0)
	spawn_impact_sparks(w_pos, Color(1.0, 0.72, 0.18), 10)
	if st == "cracked" and not _is_tile_occupied(r, c):
		set_panel_state(r, c, "broken")
	else:
		set_panel_state(r, c, "cracked")

func break_panel(r: int, c: int) -> void:
	if r < 0 or r >= panel_nodes.size() or c < 0 or c >= panel_nodes[r].size():
		return
	var w_pos = grid_to_world_3d(r, c) + Vector3(0.0, 0.25, 0.0)
	spawn_impact_sparks(w_pos, Color(1.0, 0.60, 0.15), 14)
	if _is_tile_occupied(r, c):
		set_panel_state(r, c, "cracked")
	else:
		set_panel_state(r, c, "broken")

func clear_traps(player_side_only: bool = false) -> int:
	var cleared := 0
	var max_r := (player_max_row + 1) if player_side_only else rows
	for r in range(mini(max_r, panel_nodes.size())):
		for c in range(panel_nodes[r].size()):
			if str(panel_nodes[r][c].get("state", "normal")) == "spike":
				set_panel_state(r, c, "normal")
				spawn_impact_sparks(grid_to_world_3d(r, c) + Vector3(0.0, 0.25, 0.0), Color(0.3, 1.0, 0.85), 10)
				cleared += 1
	return cleared

func _get_locked_enemy() -> Dictionary:
	var best: Dictionary = {}
	var best_row: int = 999
	for e in enemies:
		if e["alive"] and e["col"] == hero_col and e["row"] < best_row:
			best_row = int(e["row"])
			best = e
	return best

func _build_lock_on_reticle() -> void:
	if is_instance_valid(lock_on_reticle):
		lock_on_reticle.queue_free()
	
	lock_on_reticle = Node3D.new()
	lock_on_reticle.name = "LockOnReticle"
	lock_on_reticle.visible = false
	
	_lock_ring_mat = StandardMaterial3D.new()
	_lock_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lock_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lock_ring_mat.no_depth_test = true
	_lock_ring_mat.render_priority = 16
	_lock_ring_mat.albedo_color = Color(0.15, 0.95, 1.0, 0.88)
	
	_lock_ring_mesh = MeshInstance3D.new()
	var t_mesh = TorusMesh.new()
	t_mesh.inner_radius = 0.72
	t_mesh.outer_radius = 0.84
	_lock_ring_mesh.mesh = t_mesh
	_lock_ring_mesh.rotation_degrees.x = 90.0
	_lock_ring_mesh.material_override = _lock_ring_mat
	lock_on_reticle.add_child(_lock_ring_mesh)
	
	_lock_crosshair = Node3D.new()
	_lock_crosshair.name = "Crosshair"
	var tick_specs = [
		[Vector3(0.07, 0.30, 0.04), Vector3(0.0, 0.86, 0.0)],
		[Vector3(0.07, 0.30, 0.04), Vector3(0.0, -0.86, 0.0)],
		[Vector3(0.30, 0.07, 0.04), Vector3(-0.86, 0.0, 0.0)],
		[Vector3(0.30, 0.07, 0.04), Vector3(0.86, 0.0, 0.0)]
	]
	for spec in tick_specs:
		var tick = MeshInstance3D.new()
		var b_mesh = BoxMesh.new()
		b_mesh.size = spec[0]
		tick.mesh = b_mesh
		tick.position = spec[1]
		tick.material_override = _lock_ring_mat
		_lock_crosshair.add_child(tick)
	lock_on_reticle.add_child(_lock_crosshair)
	
	entities_root.add_child(lock_on_reticle)

func _update_lock_on_reticle(delta: float) -> void:
	if not is_instance_valid(lock_on_reticle):
		return
	var target = _get_locked_enemy()
	if target.is_empty() or not is_instance_valid(target.get("sprite", null)):
		lock_on_reticle.visible = false
		return
	
	lock_on_reticle.visible = true
	var t_pos = (target["sprite"] as Node3D).position + Vector3(0.0, 0.12, 0.35)
	lock_on_reticle.position = t_pos
	if is_instance_valid(_lock_crosshair):
		_lock_crosshair.rotation.z += delta * 2.4
	
	var t_ms = Time.get_ticks_msec()
	var is_counter = float(target.get("counter_window", 0.0)) > 0.0
	if is_counter:
		var blink = sin(t_ms * 0.025) * 0.5 + 0.5
		if _lock_ring_mat:
			_lock_ring_mat.albedo_color = Color(1.0, 0.85, 0.15, 0.96).lerp(Color(1.0, 0.25, 0.2, 0.96), blink)
		var s = 1.08 + sin(t_ms * 0.03) * 0.12
		lock_on_reticle.scale = Vector3(s, s, s)
	else:
		if _lock_ring_mat:
			_lock_ring_mat.albedo_color = Color(0.15, 0.95, 1.0, 0.85)
		var s = 1.0 + sin(t_ms * 0.008) * 0.05
		lock_on_reticle.scale = Vector3(s, s, s)

func _update_panel_visuals(delta: float) -> void:
	var t = Time.get_ticks_msec() * 0.006
	var has_locked = not _get_locked_enemy().is_empty()
	for r in range(rows):
		for c in range(lanes):
			if r >= panel_nodes.size() or c >= panel_nodes[r].size():
				continue
			var p = panel_nodes[r][c]
			var st = str(p.get("state", "normal"))
			if st == "broken":
				p["regen_timer"] = float(p.get("regen_timer", 0.0)) - delta
				if p["regen_timer"] <= 0.0:
					set_panel_state(r, c, "normal")
				else:
					p["rim_mat"].emission_energy_multiplier = 0.08
					continue
			elif st == "heal":
				if is_instance_valid(p.get("trap_mesh", null)):
					p["trap_mesh"].rotation.y += delta * 2.2
				if r == hero_row and c == hero_col and Global.hp < Global.max_hp:
					p["heal_tick_timer"] = float(p.get("heal_tick_timer", 0.0)) + delta
					if p["heal_tick_timer"] >= 1.5:
						p["heal_tick_timer"] = 0.0
						Global.heal_hp(6)
						_spawn_heal_vfx(r, c)
						player_hit.emit(0, Global.hp)

			var is_hero_tile = (r == hero_row and c == hero_col)
			var is_enemy_tile = false
			for e in enemies:
				if e["alive"] and e["row"] == r and e["col"] == c:
					is_enemy_tile = true
					break
			
			if is_hero_tile:
				var pulse = sin(t * 2.0) * 0.12 + 0.40
				p["core_mat"].emission_energy_multiplier = pulse
				p["rim_mat"].emission_energy_multiplier = 0.50
			elif is_enemy_tile:
				var pulse = sin(t * 2.0 + 1.2) * 0.12 + 0.40
				p["core_mat"].emission_energy_multiplier = pulse
				p["rim_mat"].emission_energy_multiplier = 0.65 if (has_locked and c == hero_col) else 0.50
			elif st == "spike":
				p["core_mat"].emission_energy_multiplier = 0.55 + sin(t * 3.0) * 0.20
				p["rim_mat"].emission_energy_multiplier = 0.72
			elif st == "heal":
				p["core_mat"].emission_energy_multiplier = 0.50 + sin(t * 2.5) * 0.15
				p["rim_mat"].emission_energy_multiplier = 0.65
			elif st == "cracked":
				p["core_mat"].emission_energy_multiplier = 0.25
				p["rim_mat"].emission_energy_multiplier = 0.55
			elif has_locked and r >= enemy_min_row and c == hero_col:
				p["core_mat"].emission_energy_multiplier = 0.24
				p["rim_mat"].emission_energy_multiplier = 0.65
			else:
				p["core_mat"].emission_energy_multiplier = 0.10
				p["rim_mat"].emission_energy_multiplier = 0.20

## Dynamic Grid Coordinates:
## c = 0..lanes-1 mapped across X centered around 0
## r = 0..player_max_row (Player Territory, closest to camera, +Z)
## r = enemy_min_row..rows-1 (Enemy Territory, further away into distance, -Z)
func grid_to_world_3d(r: int, c: int) -> Vector3:
	var center_c: float = float(lanes - 1) / 2.0
	var center_r: float = float(rows - 1) / 2.0
	var x = (float(c) - center_c) * TILE_SPACING_X
	var z = -(float(r) - center_r) * TILE_SPACING_Z
	return Vector3(x, 0.0, z)

## Convert 2D viewport screen coordinates to (row, col) grid coordinates via 3D raycasting
func screen_to_grid(screen_pos: Vector2) -> Vector2i:
	if not camera:
		return Vector2i(-1, -1)
	
	var ray_origin: Vector3 = camera.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(screen_pos)
	
	if is_zero_approx(ray_dir.y):
		return Vector2i(-1, -1)
	
	var t: float = -ray_origin.y / ray_dir.y
	if t < 0.0:
		return Vector2i(-1, -1)
	
	var hit_world: Vector3 = ray_origin + ray_dir * t
	var center_c: float = float(lanes - 1) / 2.0
	var center_r: float = float(rows - 1) / 2.0
	var c: int = roundi(hit_world.x / TILE_SPACING_X + center_c)
	var r: int = roundi(center_r - hit_world.z / TILE_SPACING_Z)
	
	if r >= 0 and r < rows and c >= 0 and c < lanes:
		return Vector2i(r, c)
	return Vector2i(-1, -1)

func _apply_camera_config() -> void:
	if not is_instance_valid(camera):
		camera = get_node_or_null("Camera3D")
	if not camera:
		return
	
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	
	# Dynamically scale camera FOV and distance to comfortably frame custom grid dimensions
	var eff_fov = camera_fov
	var eff_dist = camera_distance
	var eff_tz = camera_target_z
	var eff_ty = camera_target_y
	
	if lanes > 3:
		eff_fov = camera_fov + (lanes - 3) * 3.5
		eff_dist = camera_distance + (lanes - 3) * 0.45
	if rows > 6:
		eff_dist = eff_dist + (rows - 6) * 0.65
		eff_tz = camera_target_z + (rows - 6) * 0.15
		eff_ty = camera_target_y + (rows - 6) * 0.10
	
	camera.fov = eff_fov
	
	var pitch_rad = deg_to_rad(camera_pitch)
	var offset_y = eff_dist * sin(pitch_rad)
	var offset_z = eff_dist * cos(pitch_rad)
	
	initial_cam_pos = Vector3(0.0, eff_ty + offset_y, eff_tz + offset_z)
	initial_cam_rot = Vector3(-camera_pitch, 0.0, 0.0)
	
	if manual_camera_enabled:
		_apply_manual_camera_immediate()
		_update_backdrop_transform()
	else:
		base_cam_pos = initial_cam_pos
		base_cam_rot = initial_cam_rot
		update_camera_framing()

func _get_hero_camera_target() -> Vector3:
	var center_c: float = float(lanes - 1) / 2.0
	var center_r: float = float(player_max_row) / 2.0
	var col_delta: float = float(hero_col) - center_c
	var row_delta: float = float(hero_row) - center_r
	var hero_tracking_x: float = col_delta * TILE_SPACING_X * 0.38
	# Full 1.0x follow when stepping back toward the camera (e.g. hero_row = 0) so Iris and the 3D prompt stack
	# maintain the exact same 3.20-unit framing distance as the center row; moderate 0.60x push-in when advancing.
	var z_follow_factor: float = 1.0 if row_delta < 0.0 else 0.60
	var hero_tracking_z: float = -row_delta * TILE_SPACING_Z * z_follow_factor
	return Vector3(
		initial_cam_pos.x + hero_tracking_x,
		initial_cam_pos.y,
		initial_cam_pos.z + hero_tracking_z
	)

## Dynamically adapts the Star Force perspective framing to mobile screens
func update_camera_framing() -> void:
	if not is_instance_valid(camera):
		return
	
	if manual_camera_enabled:
		_apply_manual_camera_immediate()
		_update_backdrop_transform()
		return
	
	base_cam_pos = _get_hero_camera_target()
	base_cam_rot = initial_cam_rot
	
	if trauma <= 0.0:
		camera.position = base_cam_pos
		camera.rotation_degrees = base_cam_rot
		camera.fov = camera_fov
	
	_update_backdrop_transform()

func get_camera_state() -> Dictionary:
	return {
		"pos": camera.position if is_instance_valid(camera) else base_cam_pos,
		"rot": camera.rotation_degrees if is_instance_valid(camera) else base_cam_rot,
		"fov": camera.fov if is_instance_valid(camera) else camera_fov,
		"manual": manual_camera_enabled
	}

func enable_manual_camera(enabled: bool) -> void:
	if enabled and not manual_camera_enabled and is_instance_valid(camera):
		manual_cam_pos = camera.position
		manual_cam_rot = camera.rotation_degrees
		manual_cam_fov = camera.fov
	manual_camera_enabled = enabled
	if manual_camera_enabled:
		_apply_manual_camera_immediate()
	else:
		update_camera_framing()

func set_manual_camera(pos: Vector3, rot_deg: Vector3, fov_val: float) -> void:
	manual_camera_enabled = true
	manual_cam_pos = pos
	manual_cam_rot = rot_deg
	manual_cam_fov = clampf(fov_val, 25.0, 90.0)
	_apply_manual_camera_immediate()

func _apply_manual_camera_immediate() -> void:
	base_cam_pos = manual_cam_pos
	base_cam_rot = manual_cam_rot
	if is_instance_valid(camera):
		camera.position = manual_cam_pos
		camera.rotation_degrees = manual_cam_rot
		camera.fov = manual_cam_fov

func reset_camera_default() -> void:
	manual_camera_enabled = false
	camera_pitch = 12.5
	camera_distance = 7.0
	camera_target_y = 2.085
	camera_target_z = -0.034
	camera_fov = 62.0
	_apply_camera_config()
	manual_cam_pos = initial_cam_pos
	manual_cam_rot = initial_cam_rot
	manual_cam_fov = camera_fov

# --- JUICY 3D COMBAT VISUALS ---
## Keep a world-space label inside the screen sides (so "QUICKSHOT" is not cut to "JICKSHOT").
func _clamp_label_x(pos: Vector3, text_len: int, font_px: int, pixel_size: float = 0.005, max_scale: float = 1.0, drift: float = 0.0) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(pos):
		return pos
	var vw: float = get_viewport().get_visible_rect().size.x
	var sp: Vector2 = cam.unproject_position(pos)
	var ppu: float = absf(cam.unproject_position(pos + Vector3(1.0, 0.0, 0.0)).x - sp.x)   # screen px per world unit
	if ppu < 1.0:
		return pos
	# max_scale: biggest scale the label pops to; drift: how far (world units) it can wander sideways after spawning.
	var half_units: float = float(text_len) * float(font_px) * 0.55 * pixel_size * 0.5 * maxf(1.0, max_scale) + maxf(0.0, drift)
	var margin: float = half_units * ppu + 16.0
	if sp.x < margin:
		pos.x += (margin - sp.x) / ppu
	elif sp.x > vw - margin:
		pos.x -= (sp.x - (vw - margin)) / ppu
	return pos

## Enemy HP numbers: far enemies get a bigger number so they stay readable (near ones stay as they are).
func _scale_enemy_hp_labels() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var nearest: float = 1000000.0
	for e in enemies:
		if e.get("alive", false) and is_instance_valid(e.get("hp_bar_root", null)):
			nearest = minf(nearest, cam.global_position.distance_to(e["hp_bar_root"].global_position))
	if nearest > 100000.0:
		return
	var cam_up: Vector3 = cam.global_transform.basis.y
	for e in enemies:
		if e.get("alive", false) and is_instance_valid(e.get("hp_bar_root", null)):
			var d: float = cam.global_position.distance_to(e["hp_bar_root"].global_position)
			var s: float = clampf(d / maxf(nearest, 0.1), 1.0, 2.2)
			e["hp_bar_root"].scale = Vector3(s, s, s)
			# Minimum size on screen: the number must never be smaller than ENEMY_HP_MIN_PX tall
			# (the playtest saw tiny "25" labels on small or far enemies). Only the number grows,
			# not the status text that shares the same root.
			var hp_lbl = e.get("hp_label", null)
			var root_pos: Vector3 = e["hp_bar_root"].global_position
			if is_instance_valid(hp_lbl) and not cam.is_position_behind(root_pos):
				var px_per_unit: float = absf(cam.unproject_position(root_pos + cam_up).y - cam.unproject_position(root_pos).y)
				var root_s: float = maxf(0.01, e["hp_bar_root"].global_transform.basis.get_scale().y)
				var line_px: float = float(hp_lbl.font_size) * hp_lbl.pixel_size * root_s * px_per_unit
				var extra: float = 1.0
				if line_px > 0.5 and line_px < ENEMY_HP_MIN_PX:
					extra = minf(ENEMY_HP_MIN_PX / line_px, 3.0)
				hp_lbl.scale = Vector3(extra, extra, extra)

## Screen rectangle (view units) that a Label3D covers. Width is an estimate from the longest line.
func _label3d_screen_rect(cam: Camera3D, lbl: Label3D, gp: Vector3) -> Rect2:
	if cam.is_position_behind(gp):
		return Rect2()
	var sp: Vector2 = cam.unproject_position(gp)
	var ppu: float = absf(cam.unproject_position(gp + cam.global_transform.basis.x).x - sp.x)
	var gs: float = lbl.global_transform.basis.get_scale().x
	var lines: PackedStringArray = lbl.text.split("\n")
	var longest: int = 0
	for ln in lines:
		longest = maxi(longest, ln.length())
	var unit: float = float(lbl.font_size) * lbl.pixel_size * gs * ppu
	var w: float = float(longest) * unit * 0.58
	var h: float = float(lines.size()) * unit * 1.15
	var top: float = sp.y - h * 0.5
	if lbl.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
		top = sp.y - h
	elif lbl.vertical_alignment == VERTICAL_ALIGNMENT_TOP:
		top = sp.y
	return Rect2(sp.x - w * 0.5, top, w, h)

## Keep enemy status texts ("★ COUNTER!", "[+STR -DIS]") inside the screen and off each other.
## Screen space, every frame: the HP numbers are marked as taken first, then each status text is
## pushed in from the screen sides and lifted above anything it would cover.
func _layout_enemy_labels() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var vw: float = get_viewport().get_visible_rect().size.x
	var cam_right: Vector3 = cam.global_transform.basis.x
	var cam_up: Vector3 = cam.global_transform.basis.y
	var taken: Array[Rect2] = []
	for e in enemies:
		if not e.get("alive", false):
			continue
		var hp_lbl = e.get("hp_label", null)
		if is_instance_valid(hp_lbl) and hp_lbl.is_visible_in_tree():
			# HP number (and its [ARMOR] line): only pushed in from the screen sides.
			if not hp_lbl.has_meta("base_pos"):
				hp_lbl.set_meta("base_pos", hp_lbl.position)
			hp_lbl.position = hp_lbl.get_meta("base_pos")
			var hgp: Vector3 = hp_lbl.global_position
			var hr: Rect2 = _label3d_screen_rect(cam, hp_lbl, hgp)
			if hr.size.x > 0.0:
				var hppu: float = absf(cam.unproject_position(hgp + cam_right).x - cam.unproject_position(hgp).x)
				var hdx: float = 0.0
				if hr.position.x < 6.0:
					hdx = 6.0 - hr.position.x
				elif hr.end.x > vw - 6.0:
					hdx = (vw - 6.0) - hr.end.x
				# Two numbers on top of each other ("9070"): slide this one sideways, away from the other.
				for t in taken:
					var moved_r := Rect2(hr.position + Vector2(hdx, 0.0), hr.size)
					if moved_r.intersects(t):
						if moved_r.get_center().x >= t.get_center().x:
							hdx += t.end.x - moved_r.position.x + 4.0
						else:
							hdx -= moved_r.end.x - t.position.x + 4.0
				if hdx != 0.0 and hppu >= 1.0:
					hp_lbl.global_position = hgp + cam_right * (hdx / hppu)
					hr.position.x += hdx
				taken.append(hr)
	for e in enemies:
		if not e.get("alive", false):
			continue
		var lbl = e.get("status_label", null)
		if not is_instance_valid(lbl):
			continue
		if not lbl.has_meta("base_pos"):
			lbl.set_meta("base_pos", lbl.position)
		lbl.position = lbl.get_meta("base_pos")
		if not lbl.is_visible_in_tree() or str(lbl.text) == "":
			continue
		var gp: Vector3 = lbl.global_position
		if cam.is_position_behind(gp):
			continue
		var ppu: float = absf(cam.unproject_position(gp + cam_right).x - cam.unproject_position(gp).x)
		if ppu < 1.0:
			continue
		var r: Rect2 = _label3d_screen_rect(cam, lbl, gp)
		var shift := Vector2.ZERO
		if r.position.x < 6.0:
			shift.x = 6.0 - r.position.x
		elif r.end.x > vw - 6.0:
			shift.x = (vw - 6.0) - r.end.x
		r.position.x += shift.x
		for _pass in range(4):
			var hit := false
			for t in taken:
				if r.intersects(t):
					var dy: float = r.end.y - t.position.y + 4.0
					r.position.y -= dy
					shift.y -= dy
					hit = true
			if not hit:
				break
		taken.append(r)
		if shift != Vector2.ZERO:
			lbl.global_position = gp + cam_right * (shift.x / ppu) + cam_up * (-shift.y / ppu)

func spawn_floating_text(pos: Vector3, text: String, color: Color, is_crit: bool = false) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var lbl = Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.text = text
	lbl.font_size = 32 if is_crit else 22
	lbl.modulate = color
	lbl.outline_modulate = Color(0, 0, 0, 0.95)
	lbl.outline_size = 6
	lbl.position = _clamp_label_x(pos + Vector3(randf_range(-0.15, 0.15), 0.70, randf_range(-0.10, 0.10)), text.length(), lbl.font_size, 0.005, 1.35 if is_crit else 1.0, 0.25)
	vfx_root.add_child(lbl)
	
	lbl.scale = Vector3(1.65, 0.35, 1.0)
	var tw = create_tween()
	tw.tween_property(lbl, "scale", Vector3(0.72, 1.45, 1.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var final_s = Vector3.ONE * (1.35 if is_crit else 1.0)
	tw.tween_property(lbl, "scale", final_s, 0.14).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	var tw_pos = create_tween().set_parallel(true)
	tw_pos.tween_property(lbl, "position:y", lbl.position.y + 1.10, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_pos.tween_property(lbl, "position:x", lbl.position.x + randf_range(-0.25, 0.25), 0.65)
	
	var tw_fade = create_tween()
	tw_fade.tween_interval(0.44)
	tw_fade.tween_property(lbl, "modulate:a", 0.0, 0.20)
	tw_fade.finished.connect(func(): lbl.queue_free())

func _spawn_tile_step_ring(row: int, col: int, color: Color) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var ring = MeshInstance3D.new()
	var t_mesh = TorusMesh.new()
	t_mesh.inner_radius = 0.45
	t_mesh.outer_radius = 0.60
	ring.mesh = t_mesh
	
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.5
	ring.material_override = mat
	
	var pos = grid_to_world_3d(row, col)
	pos.y = 0.035
	ring.position = pos
	ring.scale = Vector3(0.35, 0.2, 0.35)
	vfx_root.add_child(ring)
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(2.10, 0.2, 2.10), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.finished.connect(func(): ring.queue_free())

func _spawn_muzzle_flash(row: int, col: int, is_charged: bool) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var flash = MeshInstance3D.new()
	var sph = SphereMesh.new()
	sph.radius = 0.35 if is_charged else 0.22
	sph.height = sph.radius * 2.0
	flash.mesh = sph
	
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.95, 0.35, 0.9) if is_charged else Color(0.4, 0.92, 1.0, 0.85)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 4.5
	flash.material_override = mat
	
	var pos = grid_to_world_3d(row, col)
	pos.y += 0.95
	pos.z -= 0.65
	flash.position = pos
	vfx_root.add_child(flash)
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property(flash, "scale", Vector3(1.8, 1.8, 1.8), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.10)
	tw.finished.connect(func(): flash.queue_free())

func _spawn_death_voxels(pos: Vector3, color: Color) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var parts = CPUParticles3D.new()
	parts.emitting = true
	parts.one_shot = true
	parts.explosiveness = 0.95
	parts.amount = 32
	parts.lifetime = 0.60
	parts.direction = Vector3(0, 1, 0)
	parts.spread = 180.0
	parts.initial_velocity_min = 3.5
	parts.initial_velocity_max = 7.5
	parts.gravity = Vector3(0, -9.8, 0)
	parts.position = pos
	
	var bmesh = BoxMesh.new()
	bmesh.size = Vector3(0.14, 0.14, 0.14)
	parts.mesh = bmesh
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.8
	parts.material_override = mat
	vfx_root.add_child(parts)
	_battle_timer(0.70).timeout.connect(func(): parts.queue_free())
	
	# Floor shockwave ring
	var ring = MeshInstance3D.new()
	var t_mesh = TorusMesh.new()
	t_mesh.inner_radius = 0.50
	t_mesh.outer_radius = 0.70
	ring.mesh = t_mesh
	var r_mat = StandardMaterial3D.new()
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.albedo_color = Color(color.r, color.g, color.b, 0.9)
	r_mat.emission_enabled = true
	r_mat.emission = color
	r_mat.emission_energy_multiplier = 4.0
	ring.material_override = r_mat
	var floor_pos = pos
	floor_pos.y = 0.035
	ring.position = floor_pos
	ring.scale = Vector3(0.3, 0.2, 0.3)
	vfx_root.add_child(ring)
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(3.5, 0.2, 3.5), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(r_mat, "albedo_color:a", 0.0, 0.35)
	tw.finished.connect(func(): ring.queue_free())
	
	spawn_floating_text(pos + Vector3(0, 0.5, 0), "DELETED!", Color(1.0, 0.88, 0.2), true)

func _spawn_heal_vfx(row: int, col: int) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	var pos = grid_to_world_3d(row, col)
	pos.y += 0.95
	spawn_floating_text(pos, "+40 HP", Color(0.2, 0.95, 0.5), true)
	
	var ring = MeshInstance3D.new()
	var t_mesh = TorusMesh.new()
	t_mesh.inner_radius = 0.55
	t_mesh.outer_radius = 0.70
	ring.mesh = t_mesh
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.3, 1.2, 0.6, 0.85)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 1.2, 0.5)
	mat.emission_energy_multiplier = 3.0
	ring.material_override = mat
	ring.position = pos
	vfx_root.add_child(ring)
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property(ring, "position:y", pos.y + 1.10, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector3(1.5, 1.0, 1.5), 0.35)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.finished.connect(func(): ring.queue_free())

func spawn_impact_sparks(pos: Vector3, color: Color, count: int = 16) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var parts = CPUParticles3D.new()
	parts.emitting = true
	parts.one_shot = true
	parts.explosiveness = 0.95
	parts.amount = count
	parts.lifetime = 0.35
	parts.direction = Vector3(0, 1, 0)
	parts.spread = 180.0
	parts.initial_velocity_min = 2.6
	parts.initial_velocity_max = 5.6
	parts.damping_min = 4.0
	parts.damping_max = 8.0
	parts.position = pos
	
	var bmesh = BoxMesh.new()
	bmesh.size = Vector3(0.09, 0.09, 0.09)
	parts.mesh = bmesh
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 4.0
	parts.material_override = mat
	
	vfx_root.add_child(parts)
	_battle_timer(0.45).timeout.connect(func(): parts.queue_free())

func _spawn_parry_shockwave(pos: Vector3) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var ring = MeshInstance3D.new()
	var t_mesh = TorusMesh.new()
	t_mesh.inner_radius = 1.10
	t_mesh.outer_radius = 1.35
	ring.mesh = t_mesh
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.3, 1.2, 0.5, 0.9)
	mat.emission_enabled = true
	mat.emission = Color(0.4, 1.4, 0.6)
	mat.emission_energy_multiplier = 4.0
	ring.material_override = mat
	ring.position = pos
	ring.scale = Vector3(0.3, 0.3, 0.3)
	vfx_root.add_child(ring)
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(4.8, 1.0, 4.8), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.finished.connect(func(): ring.queue_free())

# --- HERO BILLBOARD & MOVEMENT (IRIS MODEL) ---
func _spawn_hero_billboard() -> void:
	if hero_sprite:
		hero_sprite.queue_free()
	hero_prompt_stack = null
	hero_prompt_slots.clear()
	
	hero_sprite = AnimatedSprite3D.new()
	hero_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	hero_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	hero_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	hero_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Large, prominent hero scale for 3rd-person Star Force view (feeling one with Iris)
	_apply_hero_model(hero_sprite)
	hero_sprite.animation = "idle"
	hero_sprite.play("idle")
	
	entities_root.add_child(hero_sprite)
	_build_hero_prompt_stack()
	_update_hero_position_immediate()

## Picks the frames and size for the hero: the player's custom look or the fixed IRIS model.
func _apply_hero_model(spr: AnimatedSprite3D) -> void:
	var frames: SpriteFrames = null
	if hero_model_mode == "custom":
		# Cached: built once per look, then loaded from user:// on later launches
		frames = HeroBattleCache.get_frames(Global.hero_look)
		print("[Arena] custom hero frames from %s in %d ms" % [HeroBattleCache.last_source, HeroBattleCache.last_ms])
	if frames != null and frames.has_animation("idle"):
		var is_art: bool = HeroBattleCache.last_is_art
		var px: float = HERO_CUSTOM_PIXEL_SIZE * (HERO_ART_SCALE if is_art else 1.0)
		var feet_px: float = HERO_ART_FEET_PX if is_art else HERO_CUSTOM_FEET_PX
		var head_px: float = HERO_ART_HEAD_PX if is_art else HERO_CUSTOM_HEAD_PX
		spr.pixel_size = px
		# Place the feet on the tile surface whatever the pixel size is (positive offset moves the sprite up)
		var feet_offset_px: float = feet_px - (HERO_Y_OFFSET - HERO_FEET_LIFT) / px
		spr.offset = Vector2(0.0, feet_offset_px)
		spr.sprite_frames = frames
		hero_stack_y = (head_px + feet_offset_px) * px + 0.35
	else:
		if hero_model_mode == "custom":
			push_warning("Custom hero frames failed, using IRIS model")
		spr.pixel_size = 0.032
		spr.offset = Vector2.ZERO
		spr.sprite_frames = _get_iris_sprite_frames()
		hero_stack_y = 1.58
	_hero_look_key = hero_model_mode + "|" + JSON.stringify(Global.hero_look)

## Rebuilds the hero only when the look or model changed (cheap check). Use force to rebuild anyway.
func refresh_hero_model(force: bool = false) -> void:
	var key := hero_model_mode + "|" + JSON.stringify(Global.hero_look)
	if not force and key == _hero_look_key and is_instance_valid(hero_sprite):
		return
	_spawn_hero_billboard()

## Debug switch: "custom" (saved look) or "iris" (fixed IRIS model).
## Debug: give the hero a random custom look and return a one-line report. Both debug panels call this.
func debug_random_look() -> String:
	var look: Dictionary = AgentLookCompositor.randomize_look()
	Global.hero_look = look
	hero_model_mode = "custom"
	refresh_hero_model(true)
	return "LOOK %s/%s/%s  %s %d ms  mem %.0f MB" % [look.get("body"), look.get("outfit"), look.get("hair"), HeroBattleCache.last_source, HeroBattleCache.last_ms, OS.get_static_memory_usage() / 1048576.0]

func set_hero_model(mode: String) -> void:
	hero_model_mode = mode
	refresh_hero_model(true)

func _build_hero_prompt_stack() -> void:
	if not is_instance_valid(hero_sprite):
		return
	if is_instance_valid(hero_prompt_stack):
		hero_prompt_stack.queue_free()
	hero_prompt_slots.clear()
	
	hero_prompt_stack = Node3D.new()
	hero_prompt_stack.name = "HeroPromptStack"
	hero_prompt_stack.position = Vector3(-0.12, hero_stack_y, 0.08)
	hero_sprite.add_child(hero_prompt_stack)
	
	var offsets = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.24, 0.09, -0.04),
		Vector3(0.45, 0.17, -0.08)
	]
	var scales = [
		Vector3(1.0, 1.0, 1.0),
		Vector3(0.82, 0.82, 0.82),
		Vector3(0.68, 0.68, 0.68)
	]
	var frame_prios = [9, 7, 5]
	var sprite_prios = [10, 8, 6]
	
	for i in range(3):
		var slot_root = Node3D.new()
		slot_root.name = "PromptSlot_%d" % i
		slot_root.position = offsets[i]
		slot_root.scale = scales[i]
		slot_root.visible = false
		
		var frame_mesh = MeshInstance3D.new()
		frame_mesh.name = "Frame"
		var quad = QuadMesh.new()
		quad.size = Vector2(0.66, 0.66)
		frame_mesh.mesh = quad
		var frame_mat = StandardMaterial3D.new()
		frame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		frame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		frame_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		frame_mat.billboard_keep_scale = true
		frame_mat.render_priority = frame_prios[i]
		frame_mat.albedo_color = Color(0.05, 0.12, 0.24, 0.92)
		frame_mesh.material_override = frame_mat
		slot_root.add_child(frame_mesh)
		
		var icon_sprite = Sprite3D.new()
		icon_sprite.name = "Icon"
		icon_sprite.pixel_size = 0.0060
		icon_sprite.shaded = false
		icon_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		icon_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon_sprite.render_priority = sprite_prios[i]
		slot_root.add_child(icon_sprite)
		
		hero_prompt_stack.add_child(slot_root)
		hero_prompt_slots.append({
			"root": slot_root,
			"frame": frame_mesh,
			"frame_mat": frame_mat,
			"sprite": icon_sprite,
			"base_offset": offsets[i],
			"base_scale": scales[i],
			"base_color": Color(0.2, 0.85, 1.0),
			"pa_fused": false
		})
	
	hero_pa_label = Label3D.new()
	hero_pa_label.name = "ProgramAdvanceLabel"
	hero_pa_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hero_pa_label.no_depth_test = true
	hero_pa_label.render_priority = 12
	hero_pa_label.font_size = 24
	hero_pa_label.outline_size = 7
	hero_pa_label.outline_modulate = Color(0.02, 0.03, 0.08, 1.0)
	hero_pa_label.modulate = Color(1.0, 0.90, 0.25)
	hero_pa_label.position = Vector3(0.0, 0.56, 0.06)
	hero_pa_label.visible = false
	hero_prompt_stack.add_child(hero_pa_label)
	
	if not hero_prompt_queue.is_empty():
		set_prompt_queue(hero_prompt_queue)

func set_prompt_queue(prompt_ids: Array) -> void:
	hero_prompt_queue = prompt_ids.slice(0, 3)
	if hero_prompt_slots.is_empty():
		return
	
	active_program_advance = ProgramAdvanceEngine.check_head_stack(hero_prompt_queue)
	var is_pa := not active_program_advance.is_empty()
	var pa_col: Color = active_program_advance.get("color", Color(1.0, 0.88, 0.25))
	var fused_offsets := [
		Vector3.ZERO,
		Vector3(0.10, 0.04, -0.05),
		Vector3(-0.10, 0.04, -0.09)
	]
	var fused_scales := [
		Vector3(1.25, 1.25, 1.25),
		Vector3(0.95, 0.95, 0.95),
		Vector3(0.85, 0.85, 0.85)
	]
	
	for i in range(hero_prompt_slots.size()):
		var slot = hero_prompt_slots[i]
		var slot_root = slot["root"] as Node3D
		if not is_instance_valid(slot_root):
			continue
		if i < hero_prompt_queue.size():
			var pid = str(hero_prompt_queue[i])
			var pinfo = PromptData.get_prompt(pid)
			var p_tag = pinfo.get("tag", "Strike")
			var p_color: Color = pa_col.lerp(Color(1.0, 0.90, 0.25), 0.55) if is_pa else PromptData.TAG_COLORS.get(p_tag, Color(0.2, 0.85, 1.0))
			slot["base_color"] = p_color
			slot["pa_fused"] = is_pa
			slot_root.position = fused_offsets[i] if is_pa else slot["base_offset"]
			var target_scale: Vector3 = fused_scales[i] if is_pa else slot["base_scale"]
			
			var icon_spr = slot["sprite"] as Sprite3D
			if is_instance_valid(icon_spr):
				icon_spr.texture = BnAtlas.get_chip_texture(pid)
			
			var f_mat = slot["frame_mat"] as StandardMaterial3D
			if f_mat:
				var alpha = 0.96 if (is_pa or i == 0) else (0.82 if i == 1 else 0.72)
				var dim = 1.0 if (is_pa or i == 0) else (0.72 if i == 1 else 0.55)
				f_mat.albedo_color = Color(p_color.r * dim, p_color.g * dim, p_color.b * dim, alpha)
			
			slot_root.visible = true
			if i == 0:
				slot_root.scale = target_scale * 1.18
				var tw = create_tween()
				tw.set_speed_scale(1.0 / maxf(0.05, Engine.time_scale))
				tw.tween_property(slot_root, "scale", target_scale, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				slot_root.scale = target_scale
		else:
			slot["pa_fused"] = false
			slot_root.visible = false
	
	if is_instance_valid(hero_pa_label):
		hero_pa_label.visible = is_pa
		if is_pa:
			hero_pa_label.text = "★ %s ★" % str(active_program_advance.get("title", "ADVANCE"))
			hero_pa_label.modulate = pa_col.lerp(Color(1.0, 0.95, 0.45), 0.6)
	
	_update_hero_prompt_stack_visuals()

func _update_hero_prompt_stack_visuals() -> void:
	if is_instance_valid(hero_prompt_stack):
		hero_prompt_stack.visible = false   # the next prompt is shown in the bottom bar; keep the agent clear
		return
	if not is_instance_valid(hero_prompt_stack) or hero_prompt_slots.is_empty():
		return
	hero_prompt_stack.position.y = hero_stack_y + sin(Time.get_ticks_msec() * 0.005) * 0.05
	
	var is_ready = (compute_pct >= 50.0) and (prompt_lock_timer <= 0.0)
	var is_pa := not active_program_advance.is_empty()
	var pulse = sin(Time.get_ticks_msec() * (0.015 if is_pa else 0.010)) * 0.14 + (1.22 if is_pa else 1.15)
	
	for i in range(hero_prompt_slots.size()):
		var slot = hero_prompt_slots[i]
		var slot_root = slot["root"] as Node3D
		if not is_instance_valid(slot_root) or not slot_root.visible:
			continue
		var spr = slot["sprite"] as Sprite3D
		var f_mat = slot["frame_mat"] as StandardMaterial3D
		var base_col: Color = slot["base_color"]
		
		if is_ready:
			if is_pa or i == 0:
				if is_instance_valid(spr):
					spr.modulate = Color(pulse, pulse, pulse * (0.92 if is_pa else 1.0), 1.0)
				if f_mat:
					f_mat.albedo_color = Color(minf(1.5, base_col.r * pulse), minf(1.5, base_col.g * pulse), minf(1.4, base_col.b * pulse), 0.96)
			elif i == 1:
				if is_instance_valid(spr):
					spr.modulate = Color(0.82, 0.86, 0.94, 0.92)
				if f_mat:
					f_mat.albedo_color = Color(base_col.r * 0.72, base_col.g * 0.72, base_col.b * 0.72, 0.84)
			else:
				if is_instance_valid(spr):
					spr.modulate = Color(0.65, 0.72, 0.85, 0.82)
				if f_mat:
					f_mat.albedo_color = Color(base_col.r * 0.55, base_col.g * 0.55, base_col.b * 0.55, 0.72)
		else:
			var dim = 0.55 if i == 0 else (0.45 if i == 1 else 0.38)
			if is_instance_valid(spr):
				spr.modulate = Color(dim, dim + 0.06, dim + 0.16, 0.82 if i == 0 else 0.72)
			if f_mat:
				f_mat.albedo_color = Color(base_col.r * 0.35, base_col.g * 0.35, base_col.b * 0.35, 0.68)

## Dynamically builds Iris AnimatedSprite3D frames from the user's Iris sprites (iris_move and iris_shooting)
func _get_iris_sprite_frames() -> SpriteFrames:
	var sf = SpriteFrames.new()
	sf.remove_animation("default")
	
	var walk_0 = _load_texture("res://assets/sprites/agent/iris/iris_walk_0.png")
	var walk_1 = _load_texture("res://assets/sprites/agent/iris/iris_walk_1.png")
	var walk_2 = _load_texture("res://assets/sprites/agent/iris/iris_walk_2.png")
	var walk_3 = _load_texture("res://assets/sprites/agent/iris/iris_walk_3.png")
	
	var shoot_0 = _load_texture("res://assets/sprites/agent/iris/iris_shoot_0.png")
	var shoot_1 = _load_texture("res://assets/sprites/agent/iris/iris_shoot_1.png")
	var shoot_2 = _load_texture("res://assets/sprites/agent/iris/iris_shoot_2.png")
	var shoot_3 = _load_texture("res://assets/sprites/agent/iris/iris_shoot_3.png")
	
	# Stand / Idle
	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", 4.0)
	sf.add_frame("idle", walk_0 if walk_0 else walk_1)
	if walk_1: sf.add_frame("idle", walk_1)
	
	# Move / Walk (4-frame walk cycle)
	sf.add_animation("move")
	sf.set_animation_loop("move", true)
	sf.set_animation_speed("move", 10.0)
	if walk_0: sf.add_frame("move", walk_0)
	if walk_1: sf.add_frame("move", walk_1)
	if walk_2: sf.add_frame("move", walk_2)
	if walk_3: sf.add_frame("move", walk_3)
	
	# Shoot / Buster (4-frame shoot burst)
	sf.add_animation("shoot")
	sf.set_animation_loop("shoot", false)
	sf.set_animation_speed("shoot", 14.0)
	if shoot_0: sf.add_frame("shoot", shoot_0)
	if shoot_1: sf.add_frame("shoot", shoot_1)
	if shoot_2: sf.add_frame("shoot", shoot_2)
	if shoot_3: sf.add_frame("shoot", shoot_3)
	
	# Charge
	sf.add_animation("charge")
	sf.set_animation_loop("charge", true)
	sf.set_animation_speed("charge", 8.0)
	if shoot_1: sf.add_frame("charge", shoot_1)
	if shoot_2: sf.add_frame("charge", shoot_2)
	
	# Hurt
	sf.add_animation("hurt")
	sf.set_animation_loop("hurt", false)
	sf.set_animation_speed("hurt", 6.0)
	if shoot_2: sf.add_frame("hurt", shoot_2)
	elif walk_0: sf.add_frame("hurt", walk_0)
	
	# Sword
	sf.add_animation("sword")
	sf.set_animation_loop("sword", false)
	sf.set_animation_speed("sword", 12.0)
	if shoot_2: sf.add_frame("sword", shoot_2)
	if shoot_3: sf.add_frame("sword", shoot_3)
	
	return sf

static func _load_texture(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var t = load(res_path)
		if t is Texture2D:
			return t
	var global_p = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(global_p):
		var img = Image.load_from_file(global_p)
		if img:
			return ImageTexture.create_from_image(img)
	return null

func _update_hero_position_immediate() -> void:
	if hero_sprite:
		var pos = grid_to_world_3d(hero_row, hero_col)
		pos.y += HERO_Y_OFFSET
		hero_sprite.position = pos
		if hero_shield_mesh and is_instance_valid(hero_shield_mesh):
			hero_shield_mesh.position = pos

func move_hero_to(target_r: int, target_c: int) -> void:
	target_r = clampi(target_r, 0, player_max_row)
	target_c = clampi(target_c, 0, lanes - 1)
	step_hero(target_r - hero_row, target_c - hero_col)

## Step Hero in 3rd person:
## d_row = +1: move forward towards enemy
## d_row = -1: move backward towards camera
## d_col = -1: move left lane
## d_col = +1: move right lane
func step_hero(d_row: int, d_col: int) -> void:
	if intro_active:
		return
	if is_paused:
		return
	if is_hero_moving or is_warp_slashing:
		var want := Vector2i(d_row, d_col)
		if queued_hero_move == Vector2i.ZERO:
			queued_hero_move = want
		elif queued_hero_move2 == Vector2i.ZERO:
			queued_hero_move2 = want
		else:
			queued_hero_move2 = want   # buffer is full: the newest move replaces the second slot
		return
	var nr = clampi(hero_row + d_row, 0, player_max_row)
	var nc = clampi(hero_col + d_col, 0, lanes - 1)
	if nr == hero_row and nc == hero_col:
		return
	if not is_panel_walkable(nr, nc):
		spawn_floating_text(grid_to_world_3d(nr, nc) + Vector3(0.0, 0.75, 0.0), "BROKEN!", Color(1.0, 0.75, 0.25))
		return
	
	var old_row = hero_row
	var old_col = hero_col
	hero_row = nr
	hero_col = nc
	battle_moves_count += 1
	is_hero_moving = true
	SoundManager.play_select()
	_vibrate(10)
	if old_row < panel_nodes.size() and old_col < panel_nodes[old_row].size():
		if str(panel_nodes[old_row][old_col].get("state", "normal")) == "cracked":
			set_panel_state(old_row, old_col, "broken")
			spawn_impact_sparks(grid_to_world_3d(old_row, old_col) + Vector3(0.0, 0.2, 0.0), Color(1.0, 0.72, 0.2), 10)
	
	# Tactile Panel bounce ripple + Cyber step ring
	_spawn_tile_step_ring(hero_row, hero_col, Color(0.25, 0.9, 1.0))
	if hero_row < panel_nodes.size() and hero_col < panel_nodes[hero_row].size():
		var p_group = panel_nodes[hero_row][hero_col]["group"]
		var tw_panel = create_tween()
		p_group.scale.y = 1.35
		tw_panel.tween_property(p_group, "scale:y", 1.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	if hero_sprite:
		hero_sprite.play("move")
	
	var target_pos = grid_to_world_3d(hero_row, hero_col)
	target_pos.y += HERO_Y_OFFSET
	
	var gen = _battle_gen
	var landed_row = hero_row
	var landed_col = hero_col
	var tween = create_tween()
	var step_time: float = BattleTuning.get_f("hero_move_time")
	tween.tween_property(hero_sprite, "position", target_pos, step_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if hero_shield_mesh and is_instance_valid(hero_shield_mesh):
		create_tween().tween_property(hero_shield_mesh, "position", target_pos, step_time)
	
	tween.tween_callback(func():
		is_hero_moving = false
		if gen != _battle_gen or not is_battle_active:
			return
		if hero_sprite and not is_charging_buster:
			hero_sprite.play("idle")
		if landed_row < panel_nodes.size() and landed_col < panel_nodes[landed_row].size():
			var land_p = panel_nodes[landed_row][landed_col]
			var land_st = str(land_p.get("state", "normal"))
			if land_st == "spike":
				var h_pos = grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 0.95, 0.0)
				if hero_shield_active:
					SoundManager.play_barrier()
					spawn_floating_text(h_pos, "BLOCKED!", Color(0.2, 0.9, 1.0))
				else:
					_damage_hero(12)
					spawn_floating_text(h_pos, "SPIKE! -12", Color(1.0, 0.30, 0.18), true)
			elif land_st == "high":
				spawn_floating_text(grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 1.0, 0.0), "HIGH GROUND: +30% DMG, +25% TAKEN", Color(0.8, 0.65, 1.0), true)
			elif land_st == "cover":
				spawn_floating_text(grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 1.0, 0.0), "COVER: -40% TAKEN, -25% DMG", Color(0.55, 0.9, 1.0), true)
			elif land_st == "heal":
				Global.heal_hp(10)
				_spawn_heal_vfx(landed_row, landed_col)
				player_hit.emit(0, Global.hp)
		if queued_hero_move != Vector2i.ZERO and is_battle_active and not is_paused:
			var next_m = queued_hero_move
			queued_hero_move = queued_hero_move2
			queued_hero_move2 = Vector2i.ZERO
			step_hero(next_m.x, next_m.y)
	)

# --- BUSTER ATTACKS ---
func start_charging_buster() -> void:
	if intro_active:
		return
	if is_paused:
		return
	is_charging_buster = true
	buster_charge_timer = 0.0
	
	if is_instance_valid(hero_charge_aura):
		hero_charge_aura.queue_free()
	
	hero_charge_aura = Node3D.new()
	hero_charge_aura.name = "ChargeAura"
	
	var ring = MeshInstance3D.new()
	var t_mesh = TorusMesh.new()
	t_mesh.inner_radius = 0.35
	t_mesh.outer_radius = 0.46
	ring.mesh = t_mesh
	
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.25, 0.9, 1.0, 0.85)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.9, 1.0)
	mat.emission_energy_multiplier = 2.5
	ring.material_override = mat
	ring.name = "Ring"
	ring.position.y = 0.55
	hero_charge_aura.add_child(ring)
	
	if hero_sprite:
		hero_sprite.add_child(hero_charge_aura)

func release_buster() -> void:
	if intro_active:
		return
	if not is_battle_active or not is_charging_buster:
		return
	is_charging_buster = false
	var is_charged = (buster_charge_timer >= BUSTER_CHARGE_MAX) or (auto_charge_timer >= AUTO_CHARGE_DURATION)
	buster_charge_timer = 0.0
	
	if is_instance_valid(hero_charge_aura):
		hero_charge_aura.queue_free()
		hero_charge_aura = null
	
	if not is_charged and buster_cooldown_timer > 0.0:
		if hero_sprite:
			hero_sprite.modulate = Color.WHITE
		return
	
	buster_cooldown_timer = BUSTER_FIRE_COOLDOWN
	auto_charge_timer = 0.0
	_charge_ready_notified = false
	
	if hero_sprite:
		hero_sprite.modulate = Color.WHITE
		hero_sprite.play("shoot")
		
		var orig_pos = hero_sprite.position
		var tw_recoil = create_tween()
		tw_recoil.tween_property(hero_sprite, "position:z", orig_pos.z + (0.12 if is_charged else 0.06), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_recoil.tween_property(hero_sprite, "position:z", orig_pos.z, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
		_battle_timer(0.25).timeout.connect(func():
			if is_battle_active and hero_sprite and not is_hero_moving and not is_warp_slashing:
				hero_sprite.play("idle")
		)
	
	_spawn_muzzle_flash(hero_row, hero_col, is_charged)
	
	var dmg = (45 + Global.buster_power_count * 5) if is_charged else (6 + Global.buster_power_count * 2)
	spawn_3d_buster_projectile(hero_row, hero_col, dmg, is_charged)
	if is_charged:
		add_trauma(0.25)
		_vibrate(32)
		SoundManager.play_charged()
	else:
		_vibrate(12)
		SoundManager.play_shoot()

func spawn_3d_buster_projectile(row: int, col: int, damage: int, is_charged: bool, is_prompt: bool = false, is_spread: bool = false, prompt_name: String = "", prompt_tag: String = "", is_combo: bool = false) -> void:
	var proj_node = Node3D.new()
	var start_pos = grid_to_world_3d(row, col)
	start_pos.y += 0.95
	start_pos.z -= 0.65
	proj_node.position = start_pos
	
	var core_mesh = MeshInstance3D.new()
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 1.0, 1.0)
	mat.emission_enabled = true
	
	if is_charged:
		var sph = SphereMesh.new()
		sph.radius = 0.55
		sph.height = 1.10
		core_mesh.mesh = sph
		mat.emission = Color(1.0, 0.85, 0.15)
		mat.emission_energy_multiplier = 4.5
		
		var ring = MeshInstance3D.new()
		var t_mesh = TorusMesh.new()
		t_mesh.inner_radius = 0.65
		t_mesh.outer_radius = 0.80
		ring.mesh = t_mesh
		var r_mat = StandardMaterial3D.new()
		r_mat.emission_enabled = true
		r_mat.emission = Color(1.0, 0.9, 0.3)
		r_mat.emission_energy_multiplier = 3.5
		ring.material_override = r_mat
		ring.rotation_degrees.x = 90
		proj_node.add_child(ring)
	elif is_spread:
		var sph = SphereMesh.new()
		sph.radius = 0.42
		sph.height = 0.84
		core_mesh.mesh = sph
		mat.emission = Color(1.0, 0.35, 0.85)
		mat.emission_energy_multiplier = 4.0
	else:
		var box = BoxMesh.new()
		box.size = Vector3(0.35, 0.35, 1.10) # Heavy Star Force energy beam
		core_mesh.mesh = box
		mat.emission = Color(0.1, 0.95, 1.0)
		mat.emission_energy_multiplier = 3.8
	
	core_mesh.material_override = mat
	proj_node.add_child(core_mesh)
	projectiles_root.add_child(proj_node)
	
	var proj_speed = (24.0 if is_charged else 20.0) * BattleTuning.get_f("projectile_speed_scale")
	active_projectiles.append({
		"mesh": proj_node,
		"col": col,
		"damage": damage,
		"speed": proj_speed,
		"is_charged": is_charged,
		"is_prompt": is_prompt,
		"is_spread": is_spread,
		"prompt_name": prompt_name,
		"prompt_tag": prompt_tag,
		"is_combo": is_combo,
		"hit_indices": []
	})

func _update_projectiles(delta: float) -> void:
	var to_remove = []
	var min_z = grid_to_world_3d(rows - 1, 0).z - 2.5 # Past enemy back row
	
	for i in range(active_projectiles.size()):
		var p = active_projectiles[i]
		if not is_instance_valid(p["mesh"]):
			to_remove.append(i)
			continue
		
		p["mesh"].position.z -= p["speed"] * delta
		
		# Collision check against enemies in the same lane
		for e in enemies:
			if not e["alive"] or e["col"] != p["col"]:
				continue
			if p["hit_indices"].has(e["index"]):
				continue
			
			var e_world_z = grid_to_world_3d(e["row"], e["col"]).z
			if p["mesh"].position.z <= (e_world_z + 0.65):
				p["hit_indices"].append(e["index"])
				var pname = str(p.get("prompt_name", ""))
				var ptag = str(p.get("prompt_tag", ""))
				var pcombo = bool(p.get("is_combo", false))
				var can_ctr = bool(p.get("is_charged", false) or p.get("is_prompt", false))
				_cur_hit_charged = bool(p.get("is_charged", false))
				_damage_enemy(e["index"], p["damage"], pname, ptag, pcombo, can_ctr)
				_cur_hit_charged = false
				
				# Spread splash damage
				if p.get("is_spread", false):
					for other_e in enemies:
						if other_e["alive"] and other_e["index"] != e["index"]:
							if abs(other_e["col"] - p["col"]) == 1 or abs(other_e["row"] - e["row"]) == 1:
								_damage_enemy(other_e["index"], p["damage"], pname, ptag, pcombo, can_ctr)
					var splash_pos = grid_to_world_3d(e["row"], e["col"])
					splash_pos.y += 1.10
					spawn_impact_sparks(splash_pos, Color(1.0, 0.4, 0.85), 22)
				
				if not (p["is_charged"] and BattleTuning.get_b("charged_pierce")):
					p["mesh"].queue_free()
					to_remove.append(i)
					break
		
		# Out of bounds check -> Miss!
		if p["mesh"].position.z < min_z:
			if p["hit_indices"].is_empty():
				var miss_pos = Vector3(grid_to_world_3d(0, p["col"]).x, 0.85, min_z + 0.8)
				if p.get("is_prompt", false):
					var pname = str(p.get("prompt_name", "PROMPT"))
					spawn_prompt_miss_3d(miss_pos, pname if pname != "" else "PROMPT")
					_restore_camera_from_zoom()
				else:
					spawn_floating_text(miss_pos, "MISS", Color(0.70, 0.85, 0.95, 0.9))
			p["mesh"].queue_free()
			to_remove.append(i)
	
	to_remove.sort()
	to_remove.reverse()
	for idx in to_remove:
		if idx >= 0 and idx < active_projectiles.size():
			active_projectiles.remove_at(idx)

# --- 3D DIEGETIC CALLOUTS & HIT/MISS TEXT ---
func spawn_prompt_callout_3d(prompt_name: String, prompt_tag: String, dmg: int, combo_title: String = "") -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var p_color: Color = PromptData.TAG_COLORS.get(prompt_tag, Color(0.2, 0.85, 1.0))
	var lbl = Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 22
	lbl.text = prompt_name.to_upper()
	lbl.font_size = 42
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.01, 0.03, 0.08, 1.0)
	lbl.modulate = p_color.lerp(Color.WHITE, 0.45)
	lbl.position = _clamp_label_x(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 2.95, 0.20), prompt_name.length(), lbl.font_size)
	vfx_root.add_child(lbl)
	
	var sub = Label3D.new()
	sub.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sub.no_depth_test = true
	sub.render_priority = 22
	sub.font_size = 20
	sub.outline_size = 6
	sub.outline_modulate = Color(0.01, 0.03, 0.08, 1.0)
	sub.position = Vector3(0.0, -0.34, 0.0)
	if combo_title != "":
		sub.text = combo_title
		sub.modulate = Color(1.0, 0.90, 0.25)
	elif dmg > 0:
		sub.text = "%d DMG" % dmg
		sub.modulate = Color(0.95, 0.98, 1.0)
	else:
		sub.text = str(PromptData.get_prompt(prompt_name).get("effect", "")).to_upper()
		sub.modulate = p_color.lerp(Color.WHITE, 0.55)
	lbl.add_child(sub)
	
	var s_scale = 1.0 / maxf(0.05, Engine.time_scale)
	lbl.scale = Vector3(1.85, 0.30, 1.0)
	var tw = create_tween()
	tw.set_speed_scale(s_scale)
	tw.tween_property(lbl, "scale", Vector3(0.90, 1.22, 1.0), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3.ONE, 0.10).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	var tw_pos = create_tween()
	tw_pos.set_speed_scale(s_scale)
	tw_pos.tween_property(lbl, "position:y", lbl.position.y + 0.45, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	_battle_timer(0.42, true).timeout.connect(func():
		if not is_instance_valid(lbl):
			return
		var tw_fade = create_tween().set_parallel(true)
		tw_fade.set_speed_scale(1.0 / maxf(0.05, Engine.time_scale))
		tw_fade.tween_property(lbl, "modulate:a", 0.0, 0.20)
		if is_instance_valid(sub):
			tw_fade.tween_property(sub, "modulate:a", 0.0, 0.20)
		tw_fade.chain().tween_callback(func():
			if is_instance_valid(lbl):
				lbl.queue_free()
		)
	)

func spawn_prompt_hit_3d(pos: Vector3, prompt_name: String, prompt_tag: String, damage: int, is_combo: bool = false) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var p_color: Color = PromptData.TAG_COLORS.get(prompt_tag, Color(0.2, 0.85, 1.0))
	var root = Node3D.new()
	var hdr_len: int = prompt_name.length() + 8   # "⚡ NAME HIT!" / "★ NAME COMBO!"
	root.position = _clamp_label_x(pos + Vector3(randf_range(-0.12, 0.12), 0.85, 0.25), hdr_len, 24, 0.005, 1.15 if is_combo else 1.0)
	vfx_root.add_child(root)
	
	var hdr = Label3D.new()
	hdr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hdr.no_depth_test = true
	hdr.render_priority = 24
	hdr.text = ("★ %s COMBO!" if is_combo else "⚡ %s HIT!") % prompt_name.to_upper()
	hdr.font_size = 24
	hdr.outline_size = 7
	hdr.outline_modulate = Color(0.01, 0.03, 0.08, 1.0)
	hdr.modulate = Color(1.0, 0.92, 0.30) if is_combo else p_color.lerp(Color.WHITE, 0.40)
	root.add_child(hdr)
	
	var dmg_lbl = Label3D.new()
	dmg_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dmg_lbl.no_depth_test = true
	dmg_lbl.render_priority = 24
	dmg_lbl.text = "-%d" % damage
	dmg_lbl.font_size = 72   # big damage number, readable during the slow-mo zoom
	dmg_lbl.outline_size = 12
	dmg_lbl.outline_modulate = Color(0.01, 0.03, 0.08, 1.0)
	dmg_lbl.modulate = Color(1.0, 0.92, 0.20)
	dmg_lbl.position = Vector3(0.0, -0.34, 0.0)
	root.add_child(dmg_lbl)
	
	var s_scale = 1.0 / maxf(0.05, Engine.time_scale)
	root.scale = Vector3(1.80, 0.32, 1.0)
	var tw = create_tween()
	tw.set_speed_scale(s_scale)
	tw.tween_property(root, "scale", Vector3(0.85, 1.25, 1.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", Vector3.ONE * (1.15 if is_combo else 1.0), 0.14).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	var tw_pos = create_tween()
	tw_pos.set_speed_scale(s_scale)
	tw_pos.tween_property(root, "position:y", root.position.y + 0.95, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	_battle_timer(0.55 + BattleTuning.get_f("impact_slow_sec"), true).timeout.connect(func():
		if not is_instance_valid(root):
			return
		var tw_fade = create_tween().set_parallel(true)
		tw_fade.set_speed_scale(1.0 / maxf(0.05, Engine.time_scale))
		if is_instance_valid(hdr):
			tw_fade.tween_property(hdr, "modulate:a", 0.0, 0.22)
		if is_instance_valid(dmg_lbl):
			tw_fade.tween_property(dmg_lbl, "modulate:a", 0.0, 0.22)
		tw_fade.chain().tween_callback(func():
			if is_instance_valid(root):
				root.queue_free()
		)
	)

func spawn_prompt_miss_3d(pos: Vector3, prompt_name: String) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var lbl = Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 23
	lbl.text = "%s MISS" % prompt_name.to_upper()
	lbl.font_size = 28
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.02, 0.04, 0.10, 1.0)
	lbl.modulate = Color(0.68, 0.84, 0.96, 1.0)
	var base_pos = _clamp_label_x(pos + Vector3(0.0, 0.55, 0.15), lbl.text.length(), lbl.font_size, 0.005, 1.0, 0.15)
	lbl.position = base_pos
	vfx_root.add_child(lbl)
	
	var s_scale = 1.0 / maxf(0.05, Engine.time_scale)
	var tw_shake = create_tween()
	tw_shake.set_speed_scale(s_scale)
	tw_shake.tween_property(lbl, "position:x", base_pos.x - 0.14, 0.05)
	tw_shake.tween_property(lbl, "position:x", base_pos.x + 0.14, 0.06)
	tw_shake.tween_property(lbl, "position:x", base_pos.x, 0.05)
	
	var tw_move = create_tween().set_parallel(true)
	tw_move.set_speed_scale(s_scale)
	tw_move.tween_property(lbl, "position:y", base_pos.y + 0.65, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_move.tween_property(lbl, "modulate:a", 0.0, 0.25).set_delay(0.30)
	tw_move.chain().tween_callback(func():
		if is_instance_valid(lbl):
			lbl.queue_free()
	)

# --- PROMPT CHIP CASTING ---
func cast_prompt(prompt_id: String) -> bool:
	if intro_active:
		return false
	if not is_battle_active or is_paused or compute_pct < 50.0:
		return false
	var p_lower = prompt_id.to_lower()
	if prompt_lock_timer > 0.0 and not ("restore" in p_lower):
		spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.35, 0.0), "LOCKED!", Color(1.0, 0.55, 0.25))
		return false
	
	compute_pct = maxf(0.0, compute_pct - 50.0)
	var pinfo = PromptData.get_prompt(prompt_id)
	var p_type = pinfo.get("type", "")
	var p_tag = pinfo.get("tag", "Strike")
	var dmg = pinfo.get("dmg", pinfo.get("damage", 40))
	var p_name = pinfo.get("name", prompt_id)
	BattleVoice.play(self, str(p_name))   # announcer says the order name
	
	if p_type == "":
		if "cannon" in p_lower or "tensor beam" in p_lower or "done" in p_lower: p_type = "buster"
		elif "tick" in p_lower: p_type = "tick"
		elif "breaker" in p_lower: p_type = "breaker"
		elif "lantern" in p_lower: p_type = "lantern"
		elif "clearout" in p_lower: p_type = "clearout"
		elif "priority" in p_lower: p_type = "priority"
		elif "restore" in p_lower: p_type = "restore"
		elif "dawn" in p_lower: p_type = "dawn"
		elif "quickshot" in p_lower or "token stream" in p_lower: p_type = "quickshot"
		elif "spread" in p_lower or "multi-head" in p_lower: p_type = "spread"
		elif "sword" in p_lower or "zero-shot" in p_lower: p_type = "sword"
		elif "heal" in p_lower or "checkpoint" in p_lower: p_type = "heal"
		elif "barrier" in p_lower or "guardrail" in p_lower or "guard" in p_lower: p_type = "defense"
		elif "freeze" in p_lower or "snooze" in p_lower or "lullaby" in p_lower or "rate limit" in p_lower: p_type = "freeze"
		elif "jump" in p_lower or "latent warp" in p_lower: p_type = "jump"
		elif "bomb" in p_lower or "adversarial" in p_lower: p_type = "bomb"
		else: p_type = "buster"
	
	# Activate prompt attack tracking
	is_prompt_active = true
	active_prompt_name = p_name
	
	# Combo evaluation & multiplier application
	var combo_res = _check_prompt_combo(p_tag)
	var is_combo = (combo_res["title"] != "")
	dmg = int(round(float(dmg) * combo_res["mult"]))
	if p_type in ["heal", "restore", "dawn"]:
		dmg += int(combo_res["heal_bonus"])
	
	# 3D Callout directly above Iris's head
	spawn_prompt_callout_3d(p_name, p_tag, dmg, combo_res["title"])
	
	match p_type:
		"buster", "tick", "breaker":
			if hero_sprite:
				hero_sprite.play("shoot")
			spawn_3d_buster_projectile(hero_row, hero_col, dmg, true, true, false, p_name, p_tag, is_combo)
			SoundManager.play_charged()
		"quickshot":
			if hero_sprite:
				hero_sprite.play("shoot")
			var shot_dmg = int(round(16.0 * combo_res["mult"]))
			for shot_i in range(3):
				_battle_timer(shot_i * 0.09).timeout.connect(func():
					if is_battle_active:
						spawn_3d_buster_projectile(hero_row, hero_col, shot_dmg, false, true, false, p_name, p_tag, is_combo and shot_i == 0)
						SoundManager.play_shoot()
				)
		"spread":
			if hero_sprite:
				hero_sprite.play("shoot")
			spawn_3d_buster_projectile(hero_row, hero_col, dmg, false, true, true, p_name, p_tag, is_combo)
			SoundManager.play_charged()
		"sword":
			if hero_sprite:
				hero_sprite.play("sword")
			_execute_sword_slash(hero_row + 1, hero_col, dmg, true, p_name, p_tag, is_combo)
		"lantern":
			if hero_sprite:
				hero_sprite.play("shoot")
			SoundManager.play_charged()
			var hit_l := false
			for e in enemies:
				if e["alive"]:
					e["reveal_timer"] = 4.0
					e["cloak_timer"] = 0.0
					_set_enemy_cloak_visual(e, false)
					_update_enemy_status_label(e)
					_damage_enemy(e["index"], dmg, p_name, p_tag, is_combo, true)
					hit_l = true
			if not hit_l:
				_restore_camera_from_zoom()
		"clearout":
			if hero_sprite:
				hero_sprite.play("shoot")
			SoundManager.play_charged()
			var hit_c := false
			for e in enemies:
				if e["alive"]:
					_damage_enemy(e["index"], dmg, p_name, p_tag, is_combo, true)
					hit_c = true
			if not hit_c:
				_restore_camera_from_zoom()
		"priority":
			if hero_sprite:
				hero_sprite.play("shoot")
			SoundManager.play_charged()
			var best_e: Dictionary = {}
			var best_hp: int = -1
			for e in enemies:
				if e["alive"] and int(e["hp"]) > best_hp:
					best_hp = int(e["hp"])
					best_e = e
			if not best_e.is_empty():
				_damage_enemy(best_e["index"], dmg, p_name, p_tag, is_combo, true)
			else:
				_restore_camera_from_zoom()
		"heal":
			Global.heal_hp(dmg)
			_spawn_heal_vfx(hero_row, hero_col)
			player_hit.emit(0, Global.hp)
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"restore":
			Global.heal_hp(dmg)
			clear_traps(true)
			if prompt_lock_timer > 0.0:
				prompt_lock_timer = 0.0
				prompts_locked_changed.emit(0.0)
			_spawn_heal_vfx(hero_row, hero_col)
			player_hit.emit(0, Global.hp)
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"dawn":
			Global.heal_hp(dmg)
			clear_traps(false)
			_spawn_heal_vfx(hero_row, hero_col)
			player_hit.emit(0, Global.hp)
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"defense":
			_activate_barrier(3.5)
			SoundManager.play_barrier()
			_restore_camera_from_zoom()
		"freeze":
			var freeze_dur := 4.0 if ("lullaby" in p_lower) else 2.5
			_freeze_all_enemies(freeze_dur)
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"jump":
			_execute_latent_warp()
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"bomb":
			_execute_adversarial_bomb(dmg, p_name, p_tag, is_combo)
		_:
			spawn_3d_buster_projectile(hero_row, hero_col, dmg, false, true, false, p_name, p_tag, is_combo)
	
	return true

func cast_program_advance(pa_data: Dictionary) -> bool:
	if intro_active:
		return false
	if not is_battle_active or is_paused or compute_pct < 50.0 or pa_data.is_empty():
		return false
	if prompt_lock_timer > 0.0:
		spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.35, 0.0), "LOCKED!", Color(1.0, 0.55, 0.25))
		return false
	
	compute_pct = maxf(0.0, compute_pct - 50.0)
	var pa_id := str(pa_data.get("id", ""))
	var pa_title := str(pa_data.get("title", "ADVANCE"))
	var pa_tag := str(pa_data.get("tag", "Strike"))
	var pa_dmg := int(pa_data.get("dmg", 200))
	var pa_col: Color = pa_data.get("color", Color(1.0, 0.85, 0.2))
	
	is_prompt_active = true
	active_prompt_name = pa_title
	program_advance_triggered.emit(pa_title)
	SoundManager.play_advance()
	add_trauma(0.65)
	_vibrate(65)
	spawn_prompt_callout_3d("★ " + pa_title, pa_tag, pa_dmg, "SUPER COMBO!")   # own name (no Capcom terms on screen)
	
	match pa_id:
		"pa_giga_cannon":
			if hero_sprite:
				hero_sprite.play("shoot")
			SoundManager.play_charged()
			var start_p := grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 0.95, -0.4)
			var end_p := grid_to_world_3d(rows - 1, hero_col) + Vector3(0.0, 0.95, -1.2)
			var beam_len := absf(start_p.z - end_p.z)
			var beam := MeshInstance3D.new()
			var bbox := BoxMesh.new()
			bbox.size = Vector3(1.15, 0.72, beam_len)
			beam.mesh = bbox
			var bmat := StandardMaterial3D.new()
			bmat.albedo_color = Color(1.0, 0.90, 0.25, 0.92)
			bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bmat.emission_enabled = true
			bmat.emission = Color(1.0, 0.85, 0.15)
			bmat.emission_energy_multiplier = 4.5
			beam.material_override = bmat
			beam.position = Vector3(start_p.x, 0.95, (start_p.z + end_p.z) * 0.5)
			vfx_root.add_child(beam)
			var tw_beam := create_tween()
			tw_beam.set_speed_scale(1.0 / maxf(0.05, Engine.time_scale))
			tw_beam.tween_property(bmat, "albedo_color:a", 0.0, 0.30)
			tw_beam.chain().tween_callback(func():
				if is_instance_valid(beam):
					beam.queue_free()
			)
			for r in range(enemy_min_row, rows):
				crack_panel(r, hero_col)
			var hit_any := false
			for e in enemies:
				if e["alive"] and int(e["col"]) == hero_col:
					_damage_enemy(e["index"], pa_dmg, pa_title, pa_tag, true, true, true)
					hit_any = true
			if not hit_any:
				spawn_prompt_miss_3d(end_p, pa_title)
				_restore_camera_from_zoom()
		"pa_life_sword":
			if is_instance_valid(hero_sprite):
				var gen := _battle_gen
				is_warp_slashing = true
				if is_instance_valid(hero_prompt_stack):
					hero_prompt_stack.visible = false
				var slash_origin := grid_to_world_3d(enemy_min_row, hero_col)
				var warp_pos := slash_origin + Vector3(0.0, HERO_Y_OFFSET, TILE_SPACING_Z * 0.62)
				var tw_dash := create_tween()
				tw_dash.set_speed_scale(1.0 / maxf(0.05, Engine.time_scale))
				tw_dash.tween_property(hero_sprite, "position", warp_pos, 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				tw_dash.tween_callback(func():
					if gen != _battle_gen or not is_instance_valid(hero_sprite):
						is_warp_slashing = false
						return
					hero_sprite.play("sword")
					SoundManager.play_sword()
					add_trauma(0.75)
					var arc := MeshInstance3D.new()
					var abox := BoxMesh.new()
					abox.size = Vector3(6.8, 0.65, 2.8)
					arc.mesh = abox
					var amat := StandardMaterial3D.new()
					amat.albedo_color = Color(0.25, 0.98, 1.0, 0.92)
					amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					amat.emission_enabled = true
					amat.emission = Color(0.35, 1.0, 1.0)
					amat.emission_energy_multiplier = 4.5
					arc.material_override = amat
					arc.position = grid_to_world_3d(enemy_min_row, clampi(lanes / 2, 0, lanes - 1)) + Vector3(0.0, 1.15, -0.6)
					vfx_root.add_child(arc)
					var tw_arc := create_tween()
					tw_arc.set_speed_scale(1.0 / maxf(0.05, Engine.time_scale))
					tw_arc.tween_property(amat, "albedo_color:a", 0.0, 0.25)
					tw_arc.chain().tween_callback(func():
						if is_instance_valid(arc):
							arc.queue_free()
					)
					var hit_any := false
					for e in enemies:
						if e["alive"] and int(e["row"]) <= enemy_min_row + 1:
							_damage_enemy(e["index"], pa_dmg, pa_title, pa_tag, true, true, true)
							hit_any = true
					if not hit_any:
						spawn_prompt_miss_3d(slash_origin + Vector3(0.0, 1.3, 0.0), pa_title)
						_restore_camera_from_zoom()
					_battle_timer(0.12, true).timeout.connect(func():
						if gen != _battle_gen or not is_instance_valid(hero_sprite):
							is_warp_slashing = false
							return
						var return_pos := grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, HERO_Y_OFFSET, 0.0)
						var tw_back := create_tween()
						tw_back.set_speed_scale(1.0 / maxf(0.05, Engine.time_scale))
						tw_back.tween_property(hero_sprite, "position", return_pos, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
						tw_back.tween_callback(func():
							if gen != _battle_gen:
								return
							is_warp_slashing = false
							if is_instance_valid(hero_prompt_stack):
								hero_prompt_stack.visible = true
							if is_battle_active and is_instance_valid(hero_sprite) and not is_charging_buster:
								hero_sprite.play("idle")
						)
					)
				)
		"pa_hyper_spread":
			if hero_sprite:
				hero_sprite.play("shoot")
			SoundManager.play_explode()
			var hit_any := false
			for e in enemies:
				if e["alive"]:
					var ep := grid_to_world_3d(e["row"], e["col"]) + Vector3(0.0, 1.0, 0.0)
					spawn_impact_sparks(ep, pa_col, 24)
					_damage_enemy(e["index"], pa_dmg, pa_title, pa_tag, true, true, true)
					hit_any = true
			if not hit_any:
				_restore_camera_from_zoom()
		"pa_body_guard":
			Global.heal_hp(Global.max_hp)
			_spawn_heal_vfx(hero_row, hero_col)
			player_hit.emit(0, Global.hp)
			_activate_barrier(5.0)
			SoundManager.play_barrier()
			var hit_any := false
			for e in enemies:
				if e["alive"]:
					var ep := grid_to_world_3d(e["row"], e["col"]) + Vector3(0.0, 1.0, 0.0)
					spawn_impact_sparks(ep, Color(0.35, 1.0, 0.60), 22)
					_damage_enemy(e["index"], pa_dmg, pa_title, pa_tag, true, true, true)
					hit_any = true
			if not hit_any:
				_restore_camera_from_zoom()
		_:
			var hit_any := false
			for e in enemies:
				if e["alive"]:
					_damage_enemy(e["index"], pa_dmg, pa_title, pa_tag, true, true, true)
					hit_any = true
			if not hit_any:
				_restore_camera_from_zoom()
	
	return true

func _execute_latent_warp() -> void:
	var candidate_rows = []
	for r in range(player_max_row + 1): candidate_rows.append(r)
	var candidate_cols = []
	for c in range(lanes): candidate_cols.append(c)
	candidate_rows.shuffle()
	candidate_cols.shuffle()
	var fallback := Vector2i(-1, -1)
	for r in candidate_rows:
		for c in candidate_cols:
			if (r != hero_row or c != hero_col) and is_panel_walkable(r, c):
				var st = str(panel_nodes[r][c].get("state", "normal"))
				if st != "spike":
					_apply_latent_warp_to(r, c)
					return
				elif fallback == Vector2i(-1, -1):
					fallback = Vector2i(r, c)
	if fallback != Vector2i(-1, -1):
		_apply_latent_warp_to(fallback.x, fallback.y)

func _apply_latent_warp_to(r: int, c: int) -> void:
	var old_r := hero_row
	var old_c := hero_col
	if old_r < panel_nodes.size() and old_c < panel_nodes[old_r].size():
		if str(panel_nodes[old_r][old_c].get("state", "normal")) == "cracked":
			set_panel_state(old_r, old_c, "broken")
	hero_row = r
	hero_col = c
	_update_hero_position_immediate()
	if not manual_camera_enabled:
		update_camera_framing()
	_spawn_tile_step_ring(hero_row, hero_col, Color(0.9, 0.4, 1.0))
	spawn_floating_text(hero_sprite.position, "WARP!", Color(0.8, 0.4, 1.0))

func _execute_adversarial_bomb(dmg: int, prompt_name: String = "", prompt_tag: String = "", is_combo: bool = false) -> void:
	if hero_sprite:
		hero_sprite.play("shoot")
	var bomb = MeshInstance3D.new()
	var sph = SphereMesh.new()
	sph.radius = 0.38
	sph.height = 0.76
	bomb.mesh = sph
	var b_mat = StandardMaterial3D.new()
	b_mat.albedo_color = Color(1.0, 0.2, 0.1)
	b_mat.emission_enabled = true
	b_mat.emission = Color(1.0, 0.3, 0.1)
	b_mat.emission_energy_multiplier = 4.0
	bomb.material_override = b_mat
	
	var start_pos = grid_to_world_3d(hero_row, hero_col) + Vector3(0, 0.95, 0)
	bomb.position = start_pos
	vfx_root.add_child(bomb)
	
	var target_r = 4
	var target_c = hero_col
	var target_pos = grid_to_world_3d(target_r, target_c) + Vector3(0, 0.95, 0)
	
	var tw = create_tween()
	tw.tween_property(bomb, "position:x", target_pos.x, 0.40)
	tw.parallel().tween_property(bomb, "position:z", target_pos.z, 0.40)
	tw.parallel().tween_property(bomb, "position:y", target_pos.y + 2.4, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(bomb, "position:y", target_pos.y, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		bomb.queue_free()
		SoundManager.play_explode()
		add_trauma(0.35)
		spawn_impact_sparks(target_pos, Color(1.0, 0.3, 0.1), 26)
		var hit_any = false
		for e in enemies:
			if e["alive"] and abs(e["row"] - target_r) <= 1 and abs(e["col"] - target_c) <= 1:
				_damage_enemy(e["index"], dmg, prompt_name, prompt_tag, is_combo)
				hit_any = true
		if not hit_any:
			if prompt_name != "":
				spawn_prompt_miss_3d(target_pos, prompt_name)
			else:
				spawn_floating_text(target_pos, "MISS", Color(0.70, 0.85, 0.95, 0.9))
			_restore_camera_from_zoom()
	)

func _restore_camera_from_zoom() -> void:
	is_prompt_active = false
	if zoom_offset_pos != Vector3.ZERO or zoom_offset_fov != 0.0:
		var tw = create_tween().set_parallel(true)
		tw.tween_property(self, "zoom_offset_pos", Vector3.ZERO, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "zoom_offset_fov", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _check_prompt_combo(cur_tag: String) -> Dictionary:
	var result = {"mult": 1.0, "heal_bonus": 0, "title": ""}
	if last_chip_tag != "":
		if last_chip_tag == "Boost" and cur_tag == "Strike":
			result["mult"] = 1.5
			result["title"] = "BOOST > STRIKE +50%!"
			combo_triggered.emit("⚡ COMBO: BOOST > STRIKE (+50% DMG!)", Color(1.0, 0.85, 0.2))
			SoundManager.play_advance()
		elif last_chip_tag == "Disrupt" and cur_tag == "Strike":
			result["mult"] = 1.3
			result["title"] = "DISRUPT > STRIKE! STUN"
			combo_triggered.emit("⚡ COMBO: DISRUPT > STRIKE (STUN!)", Color(0.3, 1.2, 0.6))
			_freeze_all_enemies(1.5)
			SoundManager.play_advance()
		elif last_chip_tag == "Guard" and cur_tag == "Patch":
			result["heal_bonus"] = 25
			result["title"] = "GUARD > PATCH +25 HP!"
			combo_triggered.emit("⚡ COMBO: GUARD > PATCH (+25 HP BONUS)", Color(0.2, 0.9, 1.0))
			SoundManager.play_advance()
	last_chip_tag = cur_tag
	return result

func spawn_counter_callout_3d(pos: Vector3) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var lbl = Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 25
	lbl.text = "★ COUNTER! +25% ⚡"
	lbl.font_size = 34
	lbl.outline_size = 9
	lbl.outline_modulate = Color(0.02, 0.03, 0.08, 1.0)
	lbl.modulate = Color(1.0, 0.90, 0.22, 1.0)
	lbl.position = _clamp_label_x(pos, lbl.text.length(), lbl.font_size, 0.005, 1.10)
	pos = lbl.position
	vfx_root.add_child(lbl)
	
	var s_scale = 1.0 / maxf(0.05, Engine.time_scale)
	lbl.scale = Vector3(1.85, 0.30, 1.0)
	var tw = create_tween()
	tw.set_speed_scale(s_scale)
	tw.tween_property(lbl, "scale", Vector3(0.88, 1.24, 1.0), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3.ONE * 1.10, 0.12).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	var tw_move = create_tween().set_parallel(true)
	tw_move.set_speed_scale(s_scale)
	tw_move.tween_property(lbl, "position:y", pos.y + 0.85, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_move.tween_property(lbl, "modulate:a", 0.0, 0.24).set_delay(0.48)
	tw_move.chain().tween_callback(func():
		if is_instance_valid(lbl):
			lbl.queue_free()
	)

func _spawn_sweeping_blade(e_world: Vector3) -> void:
	var arc = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(2.5, 0.45, 0.75)
	arc.mesh = box
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.95, 1.0)
	mat.emission_energy_multiplier = 4.0
	arc.material_override = mat
	arc.position = e_world + Vector3(0.0, 1.05, 0.15)
	arc.rotation_degrees.y = -55.0
	projectiles_root.add_child(arc)
	
	var tw_arc = create_tween().set_parallel(true)
	tw_arc.set_speed_scale(1.0 / maxf(0.05, Engine.time_scale))
	tw_arc.tween_property(arc, "rotation_degrees:y", 55.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_arc.tween_property(arc, "scale", Vector3(1.35, 1.25, 1.25), 0.14)
	tw_arc.chain().tween_callback(func():
		if is_instance_valid(arc):
			arc.queue_free()
	)

func _execute_sword_slash(target_row: int, target_col: int, damage: int, is_prompt: bool = false, prompt_name: String = "", prompt_tag: String = "", is_combo: bool = false) -> void:
	var locked = _get_locked_enemy()
	if not locked.is_empty() and is_instance_valid(hero_sprite):
		var gen = _battle_gen
		is_warp_slashing = true
		if is_instance_valid(hero_prompt_stack):
			hero_prompt_stack.visible = false
		_spawn_tile_step_ring(hero_row, hero_col, Color(0.25, 0.95, 1.0))
		
		var slash_row = int(locked["row"])
		var slash_col = int(locked["col"])
		var e_world = grid_to_world_3d(slash_row, slash_col)
		var warp_pos = e_world + Vector3(0.0, HERO_Y_OFFSET, TILE_SPACING_Z * 0.62)
		
		var tw_dash = create_tween()
		tw_dash.tween_property(hero_sprite, "position", warp_pos, 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_dash.tween_callback(func():
			if gen != _battle_gen or not is_instance_valid(hero_sprite):
				is_warp_slashing = false
				return
			hero_sprite.play("sword")
			SoundManager.play_sword()
			add_trauma(0.38)
			_vibrate(32)
			_spawn_sweeping_blade(e_world)
			
			var hit_any = false
			for e in enemies:
				if e["alive"] and e["col"] == slash_col and (e["row"] == slash_row or e["row"] == slash_row + 1):
					_damage_enemy(e["index"], damage, prompt_name, prompt_tag, is_combo, true)
					hit_any = true
			
			if not hit_any:
				var miss_pos = e_world + Vector3(0.0, 1.30, 0.0)
				if is_prompt and prompt_name != "":
					spawn_prompt_miss_3d(miss_pos, prompt_name)
				else:
					spawn_floating_text(miss_pos, "MISS", Color(0.70, 0.85, 0.95, 0.9))
				if is_prompt:
					_restore_camera_from_zoom()
			
			_battle_timer(0.11, true).timeout.connect(func():
				if gen != _battle_gen or not is_instance_valid(hero_sprite):
					is_warp_slashing = false
					return
				var return_pos = grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, HERO_Y_OFFSET, 0.0)
				var tw_back = create_tween()
				tw_back.set_speed_scale(1.0 / maxf(0.05, Engine.time_scale))
				tw_back.tween_property(hero_sprite, "position", return_pos, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw_back.tween_callback(func():
					if gen != _battle_gen:
						return
					is_warp_slashing = false
					if is_instance_valid(hero_prompt_stack):
						hero_prompt_stack.visible = true
					if is_battle_active and is_instance_valid(hero_sprite) and not is_charging_buster:
						hero_sprite.play("idle")
					if queued_hero_move != Vector2i.ZERO and is_battle_active and not is_paused:
						var next_m = queued_hero_move
						queued_hero_move = queued_hero_move2
						queued_hero_move2 = Vector2i.ZERO
						step_hero(next_m.x, next_m.y)
				)
			)
		)
		return
	
	# Fallback close-range slash when no enemy is lined up in current lane
	SoundManager.play_sword()
	add_trauma(0.35)
	_vibrate(20)
	var target_pos = grid_to_world_3d(clampi(target_row, 0, ROWS - 1), target_col)
	_spawn_sweeping_blade(target_pos)
	
	var hit_any = false
	for e in enemies:
		if e["alive"] and e["col"] == target_col and (e["row"] == target_row or e["row"] == target_row + 1):
			_damage_enemy(e["index"], damage, prompt_name, prompt_tag, is_combo, true)
			hit_any = true
	
	if not hit_any:
		var miss_pos = target_pos + Vector3(0.0, 1.30, 0.0)
		if is_prompt and prompt_name != "":
			spawn_prompt_miss_3d(miss_pos, prompt_name)
		else:
			spawn_floating_text(miss_pos, "MISS", Color(0.70, 0.85, 0.95, 0.9))
		if is_prompt:
			_restore_camera_from_zoom()
	
	_battle_timer(0.16).timeout.connect(func():
		if hero_sprite and is_battle_active and not is_hero_moving and not is_warp_slashing:
			hero_sprite.play("idle")
	)

func _activate_barrier(duration: float) -> void:
	hero_barrier_timer = maxf(hero_barrier_timer, duration)
	hero_shield_active = true
	if hero_sprite:
		hero_sprite.modulate = Color(0.55, 1.45, 2.0)
	if hero_shield_mesh and is_instance_valid(hero_shield_mesh):
		var was_hidden := not hero_shield_mesh.visible
		hero_shield_mesh.visible = true
		hero_shield_mesh.position = hero_sprite.position if hero_sprite else Vector3.ZERO
		if was_hidden:
			hero_shield_mesh.scale = Vector3(0.5, 0.5, 0.5)
			create_tween().tween_property(hero_shield_mesh, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _freeze_all_enemies(duration: float) -> void:
	for e in enemies:
		if e["alive"]:
			e["frozen_timer"] = duration
			if is_instance_valid(e["sprite"]):
				e["sprite"].modulate = Color(0.4, 0.7, 1.8)
			_update_enemy_status_label(e)

# --- PARRY & DEFENSE ---
func _hint_for_owner(owner_idx: int) -> String:
	for e in enemies:
		if int(e.get("index", -2)) == owner_idx:
			return str(e.get("counter_hint", ""))
	return ""

func get_hero_threat_state() -> Dictionary:
	var best_hero: Dictionary = {}
	var best_hero_t: float = 999.0
	var best_any: Dictionary = {}
	var best_any_t: float = 999.0
	for t_val in active_telegraphs.values():
		var t: Dictionary = t_val
		var rem: float = float(t.get("time", 0.0))
		if rem <= 0.0:
			continue
		if int(t.get("row", -1)) == hero_row and int(t.get("col", -1)) == hero_col:
			if rem < best_hero_t:
				best_hero_t = rem
				best_hero = t
		elif rem < best_any_t:
			best_any_t = rem
			best_any = t
	if not best_hero.is_empty():
		return {
			"active": true,
			"on_hero_tile": true,
			"in_parry_window": best_hero_t <= PARRY_WINDOW_SEC,
			"time_left": best_hero_t,
			"max_time": maxf(0.01, float(best_hero.get("max", 1.0))),
			"threat_name": str(best_hero.get("threat_name", "ATTACK")),
			"hint": str(best_hero.get("hint", "")),
			"deals_damage": bool(best_hero.get("deals_damage", true))
		}
	elif not best_any.is_empty():
		return {
			"active": true,
			"on_hero_tile": false,
			"in_parry_window": false,
			"time_left": best_any_t,
			"max_time": maxf(0.01, float(best_any.get("max", 1.0))),
			"threat_name": str(best_any.get("threat_name", "ATTACK")),
			"deals_damage": bool(best_any.get("deals_damage", true))
		}
	return {
		"active": false,
		"on_hero_tile": false,
		"in_parry_window": false,
		"time_left": 0.0,
		"max_time": 1.0,
		"threat_name": "",
		"deals_damage": true
	}

func trigger_guard() -> void:
	if intro_active:
		return
	if is_paused or guard_cooldown_timer > 0.0:
		return
	guard_cooldown_timer = GUARD_COOLDOWN
	hero_shield_active = true
	SoundManager.play_barrier()
	
	var parried_normal = false
	var parried_dash = false
	for k in active_telegraphs.keys():
		var t = active_telegraphs[k]
		if t["row"] == hero_row and t["col"] == hero_col:
			if float(t["time"]) <= PARRY_WINDOW_SEC:
				if t.get("deals_damage", true):
					parried_normal = true
				else:
					parried_dash = true
	
	if parried_normal:
		guard_cooldown_timer = 0.0
		compute_pct = minf(100.0, compute_pct + 25.0)
		battle_parries_landed += 1
		if prompt_lock_timer > 0.0:
			prompt_lock_timer = 0.0
			prompts_locked_changed.emit(0.0)
		add_trauma(0.45)
		_vibrate(55)
		SoundManager.play_parry()
		BattleVoice.play(self, "parry_success")
		_tut_parry_done = true
		parry_success.emit()
		var h_pos = grid_to_world_3d(hero_row, hero_col)
		_spawn_parry_shockwave(h_pos)
		spawn_floating_text(h_pos, "★ PARRY COUNTER! ★", Color(0.3, 1.4, 0.6), true)
		_clear_telegraphs_on_tile(hero_row, hero_col)
	
	if is_instance_valid(hero_parry_cue):
		hero_parry_cue.visible = false
	
	var shield_dur := 0.65 if (parried_dash and not parried_normal) else 0.4
	_activate_barrier(shield_dur)

# --- ENEMIES & AI ---
func _format_enemy_hp_label(e: Dictionary) -> String:
	# Just the health number: easier to read than a thin bar.
	var armor_tag := "\n[ARMOR]" if bool(e.get("armor", false)) else ""
	return "%d%s" % [maxi(0, int(e.get("hp", 0))), armor_tag]

func _set_enemy_cloak_visual(e: Dictionary, cloaked: bool) -> void:
	var spr = e.get("sprite", null)
	if not is_instance_valid(spr):
		return
	if cloaked:
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spr.modulate = Color(0.42, 0.72, 1.35, 0.34)
	else:
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if float(e.get("frozen_timer", 0.0)) <= 0.0 and float(e.get("sleep_timer", 0.0)) <= 0.0 and float(e.get("counter_window", 0.0)) <= 0.0:
			spr.modulate = e.get("base_tint", Color.WHITE)

## Short "how do I beat this one" tip shown under each enemy, so each type reads differently.
func _counter_hint_for(v_data: Dictionary, v_id: String) -> String:
	var tt := str(v_data.get("tele_type", "STRIKE")).to_upper()
	if float(v_data.get("dark_every", 0.0)) > 0.0:
		return "GOES DARK: WAIT, THEN HIT"
	if tt == "SWEEP":
		return "BOSS SWEEP: WATCH THE LANES"
	if bool(v_data.get("ram", false)) or "trojan" in v_id:
		return "DASHES: PARRY IT"
	if tt == "ECHO" or float(v_data.get("echo", 0.0)) > 0.0:
		return "HITS TWICE: PARRY BOTH"
	if float(v_data.get("fade_for", 0.0)) > 0.0:
		return "FADES: HIT WHEN VISIBLE"
	if tt == "LOCK":
		return "LOCKS CHIPS: PARRY THE LOCK"
	if float(v_data.get("greys", 0.0)) > 0.0:
		return "GREYS CHIPS: PARRY THE DRAIN"
	return "STRIKE: SIDESTEP OR PARRY"

func _update_enemy_status_label(e: Dictionary) -> void:
	var lbl = e.get("status_label", null)
	if not is_instance_valid(lbl):
		return
	var parts: Array[String] = []
	var col := Color(0.95, 0.85, 0.45)
	if float(e.get("counter_window", 0.0)) > 0.0:
		parts.append("★ COUNTER!")
		col = Color(1.0, 0.92, 0.25)
	elif float(e.get("frozen_timer", 0.0)) > 0.0:
		parts.append("❄ FROZEN %.1fs" % float(e["frozen_timer"]))
		col = Color(0.45, 0.92, 1.0)
	elif float(e.get("sleep_timer", 0.0)) > 0.0:
		parts.append("💤 SLEEP %.1fs" % float(e["sleep_timer"]))
		col = Color(0.82, 0.72, 1.0)
	elif float(e.get("cloak_timer", 0.0)) > 0.0:
		parts.append("👻 CLOAKED %.1fs" % float(e["cloak_timer"]))
		col = Color(0.55, 0.80, 1.0)
	elif float(e.get("reveal_timer", 0.0)) > 0.0:
		parts.append("☀ REVEALED")
		col = Color(1.0, 0.88, 0.40)
	var wb := str(e.get("weak_badge", ""))
	if wb != "":
		parts.append("[%s]" % wb)
	lbl.text = "\n".join(parts)   # one item per line: narrow labels do not run into the next enemy's
	lbl.visible = not parts.is_empty()
	lbl.modulate = col

# First time each virus shows up this session, show one short how-to tip.
const ENEMY_TIPS: Dictionary = {
	"adware": "ADWARE GREYS OUT YOUR PROMPTS",
	"ransomware": "RANSOMWARE LOCKS PROMPTS",
	"phishing": "PHISHING FADES. HIT IT WHEN VISIBLE",
	"blob": "BLOB: DODGE THE ACID SHOT",
	"spike": "SPIKEBUG DASHES DOWN A LANE",
	"tank": "TANK: HEAVY SHELL, WATCH THE LANE",
	"drone": "DRONE FIRES RAPID PULSES",
	"snoozle": "SNOOZLE: 2X DAMAGE WHILE ASLEEP",
	"backlog": "BACKLOG GROWS OVER TIME. BE FAST",
	"blotch": "BLOTCH GREYS PROMPTS",
	"mothball": "MOTHBALL DROPS SPIKE TRAPS",
	"klaxon": "KLAXON ECHOES: EXPECT A DOUBLE SHOT",
	"nightjar": "NIGHTJAR GOES DARK. USE LANTERN",
	"husk": "HUSK IS ARMORED. USE BREAKER",
}
static var _tips_seen: Dictionary = {}

func _spawn_enemy(idx: int, v_id: String, row: int, col: int) -> void:
	if ENEMY_TIPS.has(v_id) and not _tips_seen.has(v_id) and not _tut_shield:
		_tips_seen[v_id] = true
		battle_tip.emit(str(ENEMY_TIPS[v_id]))
	var v_data = VirusDatabase.get_virus(v_id)
	var art_id = v_data.get("art", v_id)
	var v_frames = BnAtlas.get_virus_frames(art_id)
	var base_tint: Color = v_data.get("tint", Color.WHITE)
	
	var spr = AnimatedSprite3D.new()
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Towering boss proportions in Star Force scale
	spr.pixel_size = 0.028
	spr.sprite_frames = v_frames
	spr.animation = "idle"
	spr.modulate = base_tint
	spr.play("idle")
	
	var pos = grid_to_world_3d(row, col)
	pos.y += 1.35
	spr.position = pos
	entities_root.add_child(spr)
	
	# 3D Floating Cyber Health Bar above enemy
	var hp_bar_root = Node3D.new()
	hp_bar_root.name = "EnemyHealthBar3D"
	hp_bar_root.position = Vector3(0, 1.95, 0)
	
	# Background Plate
	var bg_mesh = MeshInstance3D.new()
	var bg_quad = QuadMesh.new()
	bg_quad.size = Vector2(1.85, 0.22)
	bg_mesh.mesh = bg_quad
	var bg_mat = StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.02, 0.05, 0.12, 0.90)
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.render_priority = 0
	bg_mesh.material_override = bg_mat
	bg_mesh.position = Vector3(0, 0, -0.01)
	hp_bar_root.add_child(bg_mesh)
	
	# Neon Cyber Rim Border
	var border_mesh = MeshInstance3D.new()
	var border_quad = QuadMesh.new()
	border_quad.size = Vector2(1.90, 0.26)
	border_mesh.mesh = border_quad
	var border_mat = StandardMaterial3D.new()
	border_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	border_mat.albedo_color = Color(0.15, 0.40, 0.85, 0.70)
	border_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	border_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	border_mat.render_priority = -1
	border_mesh.material_override = border_mat
	border_mesh.position = Vector3(0, 0, -0.02)
	hp_bar_root.add_child(border_mesh)
	
	# Yellow Damage Catch-Up Ghost Fill
	var ghost_mesh = MeshInstance3D.new()
	var ghost_quad = QuadMesh.new()
	ghost_quad.size = Vector2(1.75, 0.14)
	ghost_mesh.mesh = ghost_quad
	var ghost_mat = StandardMaterial3D.new()
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_mat.albedo_color = Color(1.0, 0.85, 0.25, 0.95)
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ghost_mat.render_priority = 1
	ghost_mesh.material_override = ghost_mat
	ghost_mesh.position = Vector3(0, 0, 0.005)
	hp_bar_root.add_child(ghost_mesh)
	
	# Red / Crimson Active Health Fill
	var fill_mesh = MeshInstance3D.new()
	var fill_quad = QuadMesh.new()
	fill_quad.size = Vector2(1.75, 0.14)
	fill_mesh.mesh = fill_quad
	var fill_mat = StandardMaterial3D.new()
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.albedo_color = Color(1.0, 0.20, 0.32, 1.0)
	fill_mat.emission_enabled = true
	fill_mat.emission = Color(1.0, 0.25, 0.35)
	fill_mat.emission_energy_multiplier = 1.6
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill_mat.render_priority = 2
	fill_mesh.material_override = fill_mat
	fill_mesh.position = Vector3(0, 0, 0.015)
	hp_bar_root.add_child(fill_mesh)
	
	var is_armored := bool(v_data.get("armor", false))
	var max_hp_val := int(v_data.get("hp", 40))
	# Crisp Label3D above bar: "TROJAN  40/40 HP"
	var hp_lbl = Label3D.new()
	hp_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_lbl.text = "%d%s" % [max_hp_val, "\n[ARMOR]" if is_armored else ""]
	hp_lbl.font_size = 44
	hp_lbl.pixel_size = 0.006
	hp_lbl.modulate = Color(1.0, 0.95, 0.80)
	hp_lbl.outline_modulate = Color(0.01, 0.03, 0.08, 1.0)
	hp_lbl.outline_size = 10
	hp_lbl.render_priority = 3
	hp_lbl.no_depth_test = true
	hp_lbl.position = Vector3(0, 0.12, 0.02)
	# The thin bars stay in the data (damage code scales them) but are hidden: the number is the display.
	for bar_part in [bg_mesh, border_mesh, ghost_mesh, fill_mesh]:
		bar_part.visible = false
	hp_bar_root.add_child(hp_lbl)
	
	var status_lbl = Label3D.new()
	status_lbl.name = "EnemyStatusLabel"
	status_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	status_lbl.text = ""
	status_lbl.font_size = 42
	status_lbl.pixel_size = 0.011
	status_lbl.no_depth_test = true
	status_lbl.modulate = Color(0.95, 0.85, 0.45)
	status_lbl.outline_modulate = Color(0.01, 0.03, 0.08, 1.0)
	status_lbl.outline_size = 8
	status_lbl.render_priority = 3
	status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM   # extra lines grow upward, away from the HP number
	status_lbl.position = Vector3(0, 0.30 + float(idx % 2) * 0.34, 0.02)   # stagger so neighbours do not overlap; _layout_enemy_labels() fixes the rest
	hp_bar_root.add_child(status_lbl)
	
	spr.add_child(hp_bar_root)
	
	var dark_every := float(v_data.get("dark_every", 0.0))
	var mark_every := float(v_data.get("mark_every", 0.0))
	var enemy_record = {
		"index": idx,
		"id": v_id,
		"name": v_data.get("name", "Virus"),
		"hp": max_hp_val,
		"max_hp": max_hp_val,
		"dmg": v_data.get("dmg", 10),
		"row": row,
		"col": col,
		"fire_timer": randf_range(1.5, 2.5),
		"fire_interval": v_data.get("fire", 2.6),
		"telegraph_dur": float(v_data.get("tele_sec", v_data.get("telegraph", 1.3))),
		"tele_type": str(v_data.get("tele_type", "STRIKE")),
		"weak": str(v_data.get("weak", "")),
		"resist": str(v_data.get("resist", "")),
		"weak_badge": VirusDatabase.format_weakness_badge(v_id),
		"counter_hint": _counter_hint_for(v_data, v_id),
		"armor": is_armored,
		"boss": bool(v_data.get("boss", false)),
		"ram": bool(v_data.get("ram", false)),
		"echo": float(v_data.get("echo", 0.0)),
		"echo_cancelled": false,
		"dark_every": dark_every,
		"dark_for": float(v_data.get("dark_for", 2.0)),
		"dark_cooldown": dark_every * 0.65,
		"cloak_timer": 0.0,
		"fade_for": float(v_data.get("fade_for", 0.0)),
		"reveal_timer": 0.0,
		"greys": float(v_data.get("greys", 0.0)),
		"mark_every": mark_every,
		"mark_timer": mark_every * 0.7,
		"revive": float(v_data.get("revive", 0.0)),
		"revived_once": false,
		"sleep_every": int(v_data.get("sleep_every", 0)),
		"sleep_for": float(v_data.get("sleep_for", 1.8)),
		"sleep_timer": 0.0,
		"attack_count": 0,
		"base_tint": base_tint,
		"move_timer": randf_range(1.5, 3.0),
		"move_interval": v_data.get("move", 2.0),
		"alive": true,
		"sprite": spr,
		"hp_bar_root": hp_bar_root,
		"hp_fill_mesh": fill_mesh,
		"hp_ghost_mesh": ghost_mesh,
		"hp_label": hp_lbl,
		"status_label": status_lbl,
		"frozen_timer": 0.0,
		"counter_window": 0.0,
		"is_moving": false,
		"is_attacking": false
	}
	BattleTuning.apply_enemy(enemy_record)
	var diff_cfg = current_config.get("difficulty_mult", null)
	if diff_cfg is Dictionary:
		enemy_record["hp"] = maxi(1, int(round(float(enemy_record["hp"]) * float(diff_cfg.get("hp", 1.0)))))
		enemy_record["max_hp"] = enemy_record["hp"]
		enemy_record["dmg"] = maxi(0, int(round(float(enemy_record["dmg"]) * float(diff_cfg.get("dmg", 1.0)))))
		enemy_record["fire_interval"] = float(enemy_record["fire_interval"]) * float(diff_cfg.get("fire", 1.0))
	hp_lbl.text = _format_enemy_hp_label(enemy_record)   # TUNING may have changed the HP
	enemies.append(enemy_record)
	_update_enemy_status_label(enemy_record)

func _tile_mult(kind: String) -> float:
	if hero_row < 0 or hero_row >= panel_nodes.size() or hero_col < 0 or hero_col >= panel_nodes[hero_row].size():
		return 1.0
	match str(panel_nodes[hero_row][hero_col].get("state", "normal")):
		"high":
			return 1.3 if kind == "dealt" else 1.25
		"cover":
			return 0.75 if kind == "dealt" else 0.6
	return 1.0

func _place_high_ground_sandbox() -> void:
	var cells: Array[Vector2i] = []
	for r in range(mini(player_max_row + 1, panel_nodes.size())):
		for c in range(panel_nodes[r].size()):
			if str(panel_nodes[r][c].get("state", "normal")) == "normal":
				cells.append(Vector2i(r, c))
	cells.shuffle()
	for i in mini(3, cells.size()):
		set_panel_state(cells[i].x, cells[i].y, "high" if i < 2 else "cover")

func _place_spike_trap_on_player_grid() -> void:
	var candidates: Array[Vector2i] = []
	for r in range(mini(player_max_row + 1, panel_nodes.size())):
		for c in range(panel_nodes[r].size()):
			if not (r == hero_row and c == hero_col) and str(panel_nodes[r][c].get("state", "normal")) == "normal":
				candidates.append(Vector2i(r, c))
	if candidates.is_empty():
		return
	var pick := candidates[randi() % candidates.size()]
	set_panel_state(pick.x, pick.y, "spike")
	spawn_floating_text(grid_to_world_3d(pick.x, pick.y) + Vector3(0.0, 0.75, 0.0), "SPIKE TRAP!", Color(1.0, 0.35, 0.2))

func _update_enemies_ai(delta: float) -> void:
	for e in enemies:
		if not e["alive"]:
			continue
		
		var base_tint: Color = e.get("base_tint", Color.WHITE)
		
		# Reveal timer countdown (from Lantern or piercing hit)
		if float(e.get("reveal_timer", 0.0)) > 0.0:
			e["reveal_timer"] = maxf(0.0, float(e["reveal_timer"]) - delta)
		
		# Counter-hit windup tracking & visual telegraph
		if float(e.get("counter_window", 0.0)) > 0.0:
			e["counter_window"] = maxf(0.0, float(e["counter_window"]) - delta)
			if is_instance_valid(e["sprite"]) and e["frozen_timer"] <= 0.0:
				if e["counter_window"] > 0.0:
					var flash = sin(Time.get_ticks_msec() * 0.03) * 0.35 + 1.35
					e["sprite"].modulate = Color(flash * 1.15, flash * 0.95, 0.45)
				elif float(e.get("cloak_timer", 0.0)) <= 0.0:
					e["sprite"].modulate = base_tint
		
		# Cloak timer update (Nightjar / Phishing / Blotch)
		if float(e.get("cloak_timer", 0.0)) > 0.0:
			e["cloak_timer"] = maxf(0.0, float(e["cloak_timer"]) - delta)
			if float(e.get("counter_window", 0.0)) <= 0.0:
				_set_enemy_cloak_visual(e, e["cloak_timer"] > 0.0)
		
		# Frozen state
		if e["frozen_timer"] > 0.0:
			e["frozen_timer"] = maxf(0.0, e["frozen_timer"] - delta)
			if e["frozen_timer"] <= 0.0 and is_instance_valid(e["sprite"]):
				e["sprite"].modulate = base_tint
			_update_enemy_status_label(e)
			continue
		
		# Sleep state (Snoozle)
		if float(e.get("sleep_timer", 0.0)) > 0.0:
			e["sleep_timer"] = maxf(0.0, float(e["sleep_timer"]) - delta)
			if is_instance_valid(e["sprite"]):
				if e["sleep_timer"] > 0.0:
					e["sprite"].modulate = Color(0.75, 0.75, 1.15)
				else:
					e["sprite"].modulate = base_tint
			_update_enemy_status_label(e)
			continue
		
		if e.get("is_attacking", false):
			_update_enemy_status_label(e)
			continue
		
		# Nightjar periodic cloaking
		if float(e.get("dark_every", 0.0)) > 0.0 and float(e.get("cloak_timer", 0.0)) <= 0.0 and float(e.get("reveal_timer", 0.0)) <= 0.0:
			e["dark_cooldown"] = float(e.get("dark_cooldown", 0.0)) - delta
			if e["dark_cooldown"] <= 0.0:
				e["dark_cooldown"] = float(e["dark_every"])
				e["cloak_timer"] = float(e.get("dark_for", 2.0))
				_set_enemy_cloak_visual(e, true)
				if is_instance_valid(e["sprite"]):
					spawn_floating_text(e["sprite"].position + Vector3(0.0, 0.4, 0.0), "CLOAKED!", Color(0.55, 0.72, 1.0))
		
		_update_enemy_status_label(e)
		
		# Boss spike-trap placement (Mothball / Undone)
		if float(e.get("mark_every", 0.0)) > 0.0:
			e["mark_timer"] = float(e.get("mark_timer", 0.0)) - delta
			if e["mark_timer"] <= 0.0:
				e["mark_timer"] = float(e["mark_every"])
				_place_spike_trap_on_player_grid()
		
		# Movement AI
		e["move_timer"] -= delta
		if e["move_timer"] <= 0.0 and not e["is_moving"]:
			var mv_scale: float = BattleTuning.get_f("enemy_move_scale")
			e["move_timer"] = randf_range(e["move_interval"] * 0.8 * mv_scale, e["move_interval"] * 1.4 * mv_scale)
			_step_enemy(e)
		
		# Attack AI
		e["fire_timer"] -= delta
		if e["fire_timer"] <= 0.0:
			e["fire_timer"] = float(e["fire_interval"]) * BattleTuning.get_f("enemy_fire_scale")
			_start_enemy_attack(e)

func _step_enemy(e: Dictionary) -> void:
	if not e["alive"] or not is_instance_valid(e["sprite"]):
		return
	var candidate_rows = []
	for r in range(enemy_min_row, rows): candidate_rows.append(r)
	var candidate_cols = []
	for c in range(lanes): candidate_cols.append(c)
	candidate_rows.shuffle()
	candidate_cols.shuffle()
	
	var target_r = e["row"]
	var target_c = e["col"]
	for r in candidate_rows:
		for c in candidate_cols:
			if not is_panel_walkable(r, c):
				continue
			var occupied = false
			for other in enemies:
				if other["alive"] and other["index"] != e["index"] and other["row"] == r and other["col"] == c:
					occupied = true
					break
			if not occupied:
				target_r = r
				target_c = c
				break
		if target_r != e["row"] or target_c != e["col"]:
			break
	
	if target_r == e["row"] and target_c == e["col"]:
		return
	
	var prev_r = int(e["row"])
	var prev_c = int(e["col"])
	e["row"] = target_r
	e["col"] = target_c
	e["is_moving"] = true
	if prev_r < panel_nodes.size() and prev_c < panel_nodes[prev_r].size():
		if str(panel_nodes[prev_r][prev_c].get("state", "normal")) == "cracked":
			set_panel_state(prev_r, prev_c, "broken")
	
	var target_pos = grid_to_world_3d(target_r, target_c)
	target_pos.y += 1.35
	
	var gen = _battle_gen
	var tween = create_tween()
	tween.tween_property(e["sprite"], "position:y", target_pos.y + 0.6, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(e["sprite"], "position:x", target_pos.x, 0.18)
	tween.parallel().tween_property(e["sprite"], "position:z", target_pos.z, 0.18)
	tween.chain().tween_property(e["sprite"], "position:y", target_pos.y, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		e["is_moving"] = false
		if gen != _battle_gen or not e["alive"] or not is_instance_valid(e["sprite"]):
			return
		_spawn_tile_step_ring(target_r, target_c, Color(1.0, 0.25, 0.4))
		if target_r < panel_nodes.size() and target_c < panel_nodes[target_r].size():
			var p_group = panel_nodes[target_r][target_c]["group"]
			if is_instance_valid(p_group):
				var tw_panel = create_tween()
				p_group.scale.y = 1.25
				tw_panel.tween_property(p_group, "scale:y", 1.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if str(panel_nodes[target_r][target_c].get("state", "normal")) == "spike":
				spawn_floating_text(target_pos + Vector3(0.0, 0.5, 0.0), "SPIKE! -15", Color(1.0, 0.35, 0.2), true)
				_damage_enemy(e["index"], 15)
		if e["alive"] and float(e.get("fade_for", 0.0)) > 0.0 and float(e.get("reveal_timer", 0.0)) <= 0.0:
			e["cloak_timer"] = float(e["fade_for"])
			_set_enemy_cloak_visual(e, true)
			_update_enemy_status_label(e)
	)

func _start_enemy_attack(e: Dictionary) -> void:
	e["cloak_timer"] = 0.0
	_set_enemy_cloak_visual(e, false)
	_update_enemy_status_label(e)
	e["attack_count"] = int(e.get("attack_count", 0)) + 1

	var e_id_lower = e["id"].to_lower()
	var tele_type = str(e.get("tele_type", "STRIKE")).to_upper()
	var t_dur = float(e.get("telegraph_dur", 1.3)) * BattleTuning.get_f("telegraph_scale")
	var greys = float(e.get("greys", 0.0))

	if tele_type == "SWEEP":
		_execute_boss_sweep(e)
	elif bool(e.get("ram", false)) or ("trojan" in e_id_lower):
		_execute_trojan_dash(e)
	elif tele_type == "ECHO" or float(e.get("echo", 0.0)) > 0.0:
		var t_col = e["col"]
		var atk_name := "%s ATK" % e["name"].to_upper()
		e["counter_window"] = t_dur
		e["echo_cancelled"] = false
		threat_telegraphed.emit(atk_name, t_dur)
		if is_instance_valid(e["sprite"]):
			e["sprite"].play("attack")
			_battle_timer(0.4).timeout.connect(func():
				if is_instance_valid(e["sprite"]) and e["alive"]:
					e["sprite"].play("idle")
			)
		for r in range(player_max_row + 1):
			_create_telegraph_box(r, t_col, t_dur, e["dmg"], true, e["index"], greys, atk_name)
		_spawn_enemy_attack_vfx(e, [t_col], "ECHO", t_dur)

		var gen = _battle_gen
		var echo_delay = maxf(0.25, float(e.get("echo", 0.8)))
		_battle_timer(echo_delay).timeout.connect(func():
			if gen != _battle_gen or not is_battle_active or not e["alive"] or float(e.get("frozen_timer", 0.0)) > 0.0 or bool(e.get("echo_cancelled", false)):
				return
			var echo_col: int = clampi(hero_col, 0, lanes - 1)
			var echo_dur: float = 0.75
			var echo_name := "%s ECHO" % e["name"].to_upper()
			e["counter_window"] = maxf(float(e.get("counter_window", 0.0)), echo_dur)
			threat_telegraphed.emit(echo_name, echo_dur)
			SoundManager.play_trojan_alarm()   # make the second shot easy to notice
			spawn_floating_text(grid_to_world_3d(hero_row, echo_col) + Vector3(0.0, 2.2, 0.0), "ECHO! AGAIN!", Color(1.0, 0.55, 0.25), true)
			if is_instance_valid(e["sprite"]):
				e["sprite"].play("attack")
				_battle_timer(0.35).timeout.connect(func():
					if is_instance_valid(e["sprite"]) and e["alive"]:
						e["sprite"].play("idle")
				)
			for r in range(player_max_row + 1):
				_create_telegraph_box(r, echo_col, echo_dur, e["dmg"], true, e["index"], greys, echo_name)
			_spawn_enemy_attack_vfx(e, [echo_col], "ECHO", echo_dur)
		)
	else:
		var t_col = e["col"]
		var atk_name := "%s ATK" % e["name"].to_upper()
		e["counter_window"] = t_dur
		threat_telegraphed.emit(atk_name, t_dur)
		
		if is_instance_valid(e["sprite"]):
			e["sprite"].play("attack")
			_battle_timer(0.4).timeout.connect(func():
				if is_instance_valid(e["sprite"]) and e["alive"]:
					e["sprite"].play("idle")
			)
		
		for r in range(player_max_row + 1):
			_create_telegraph_box(r, t_col, t_dur, e["dmg"], true, e["index"], greys, atk_name)
		_spawn_enemy_attack_vfx(e, [t_col], tele_type, t_dur)

	var sleep_every = int(e.get("sleep_every", 0))
	if sleep_every > 0 and (int(e["attack_count"]) % sleep_every == 0):
		e["sleep_timer"] = float(e.get("sleep_for", 1.8))
		if is_instance_valid(e["sprite"]):
			spawn_floating_text(e["sprite"].position + Vector3(0.0, 0.5, 0.0), "Zzz...", Color(0.75, 0.78, 1.0))

func _execute_boss_sweep(e: Dictionary) -> void:
	if not e["alive"] or not is_battle_active:
		return
	var t_dur = float(e.get("telegraph_dur", 1.0)) * BattleTuning.get_f("telegraph_scale")
	var greys = float(e.get("greys", 0.0))
	var sweep_name := "%s SWEEP" % e["name"].to_upper()
	e["counter_window"] = t_dur
	threat_telegraphed.emit(sweep_name, t_dur)
	if is_instance_valid(e["sprite"]):
		e["sprite"].play("attack")
		_battle_timer(0.45).timeout.connect(func():
			if is_instance_valid(e["sprite"]) and e["alive"]:
				e["sprite"].play("idle")
		)
	var c1: int = clampi(hero_col, 0, lanes - 1)
	var c2: int = (c1 + 1) if (c1 + 1 < lanes) else maxi(0, c1 - 1)
	var sweep_cols: Array[int] = [c1]
	if c2 != c1:
		sweep_cols.append(c2)
	for sc in sweep_cols:
		for r in range(player_max_row + 1):
			_create_telegraph_box(r, sc, t_dur, e["dmg"], true, e["index"], greys, sweep_name)
	_spawn_enemy_attack_vfx(e, sweep_cols, "SWEEP", t_dur)

func _spawn_enemy_attack_vfx(e: Dictionary, target_cols: Array, tele_type: String, windup_dur: float) -> void:
	if target_cols.is_empty():
		return
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	
	var gen := _battle_gen
	var origin_r := int(e.get("row", 4))
	var origin_c := int(e.get("col", 1))
	var t_upper := tele_type.to_upper()
	
	var main_col := Color(1.0, 0.22, 0.48)
	var accent_col := Color(1.0, 0.72, 0.35)
	if t_upper == "SWEEP":
		main_col = Color(1.0, 0.24, 0.35)
		accent_col = Color(1.0, 0.80, 0.20)
	elif t_upper == "ECHO":
		main_col = Color(1.0, 0.40, 0.12)
		accent_col = Color(1.0, 0.75, 0.25)
	elif t_upper == "LOCK" or t_upper == "DRAIN":
		main_col = Color(0.80, 0.28, 1.0)
		accent_col = Color(1.0, 0.72, 0.25)
	
	# Windup Charge Orb at enemy position
	var orb := MeshInstance3D.new()
	orb.name = "EnemyChargeOrb_" + t_upper
	var o_sph := SphereMesh.new()
	o_sph.radius = 0.36
	o_sph.height = 0.72
	orb.mesh = o_sph
	var o_mat := StandardMaterial3D.new()
	o_mat.albedo_color = Color(main_col.r, main_col.g, main_col.b, 0.90)
	o_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	o_mat.emission_enabled = true
	o_mat.emission = main_col
	o_mat.emission_energy_multiplier = 3.6
	orb.material_override = o_mat
	orb.position = grid_to_world_3d(origin_r, origin_c) + Vector3(0.0, 1.25, 0.55)
	orb.scale = Vector3(0.15, 0.15, 0.15)
	vfx_root.add_child(orb)
	
	var launch_delay := maxf(0.10, windup_dur - 0.18)
	var orb_tw := create_tween()
	orb_tw.tween_property(orb, "scale", Vector3(1.15, 1.15, 1.15), launch_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	_battle_timer(launch_delay).timeout.connect(func():
		if is_instance_valid(orb):
			orb.queue_free()
		if gen != _battle_gen or not is_battle_active or not e["alive"] or float(e.get("frozen_timer", 0.0)) > 0.0:
			return
		if not is_instance_valid(vfx_root):
			return
		
		var start_z := grid_to_world_3d(origin_r, origin_c).z + 0.50
		var end_z := grid_to_world_3d(0, 0).z + 2.20
		
		var atk_node := Node3D.new()
		atk_node.name = "EnemyAttackVFX_" + t_upper
		
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(main_col.r, main_col.g, main_col.b, 0.94)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = main_col
		mat.emission_energy_multiplier = 4.2
		
		var travel_dur := 0.22
		if t_upper == "SWEEP":
			var x_first := grid_to_world_3d(0, int(target_cols[0])).x
			var x_last := grid_to_world_3d(0, int(target_cols[target_cols.size() - 1])).x
			var center_x := (x_first + x_last) * 0.5
			var sweep_w := float(target_cols.size()) * TILE_SPACING_X * 0.96
			atk_node.position = Vector3(center_x, 0.95, start_z)
			
			var blade := MeshInstance3D.new()
			var b_mesh := BoxMesh.new()
			b_mesh.size = Vector3(sweep_w, 0.65, 1.35)
			blade.mesh = b_mesh
			mat.emission_energy_multiplier = 2.0   # was 4.2: blew the whole lane out to white
			mat.albedo_color.a = 0.72
			blade.material_override = mat
			atk_node.add_child(blade)
			
			var edge := MeshInstance3D.new()
			var e_mesh := BoxMesh.new()
			e_mesh.size = Vector3(sweep_w * 1.02, 0.22, 0.40)
			edge.mesh = e_mesh
			var e_mat := StandardMaterial3D.new()
			e_mat.albedo_color = accent_col
			e_mat.emission_enabled = true
			e_mat.emission = accent_col
			e_mat.emission_energy_multiplier = 3.0
			edge.material_override = e_mat
			edge.position = Vector3(0.0, 0.0, 0.62)
			atk_node.add_child(edge)
			
			vfx_root.add_child(atk_node)
			spawn_floating_text(grid_to_world_3d(origin_r, origin_c) + Vector3(0.0, 3.0, 0.0), "⚡ %s SWEEP!" % str(e.get("name", "BOSS")).to_upper(), Color(1.0, 0.85, 0.25), true)
			SoundManager.play_charged()
			add_trauma(0.10)   # was 0.20: the sweep warning felt too loud (playtest)
			for sc in target_cols:
				for sr in [0, 2]:
					if sr < rows:
						spawn_impact_sparks(grid_to_world_3d(sr, int(sc)) + Vector3(0.0, 0.45, 0.0), accent_col, 8)
			travel_dur = 0.26
		elif t_upper == "ECHO":
			var target_x := grid_to_world_3d(0, int(target_cols[0])).x
			atk_node.position = Vector3(target_x, 1.05, start_z)
			for r_idx in range(2):
				var ring := MeshInstance3D.new()
				var t_mesh := TorusMesh.new()
				t_mesh.inner_radius = 0.45
				t_mesh.outer_radius = 0.68
				ring.mesh = t_mesh
				ring.rotation_degrees.x = 90.0
				ring.position = Vector3(0.0, 0.0, float(r_idx) * 0.55)
				ring.material_override = mat
				atk_node.add_child(ring)
			vfx_root.add_child(atk_node)
			SoundManager.play_shoot()
			travel_dur = 0.22
		elif t_upper == "DRAIN" or t_upper == "LOCK":
			var target_x := grid_to_world_3d(0, int(target_cols[0])).x
			atk_node.position = Vector3(target_x, 1.05, start_z)
			var core := MeshInstance3D.new()
			var c_sph := SphereMesh.new()
			c_sph.radius = 0.46
			c_sph.height = 0.92
			core.mesh = c_sph
			core.material_override = mat
			atk_node.add_child(core)
			
			var halo := MeshInstance3D.new()
			var h_torus := TorusMesh.new()
			h_torus.inner_radius = 0.56
			h_torus.outer_radius = 0.68
			halo.mesh = h_torus
			halo.rotation_degrees = Vector3(55.0, 0.0, 25.0)
			var h_mat := StandardMaterial3D.new()
			h_mat.albedo_color = accent_col
			h_mat.emission_enabled = true
			h_mat.emission = accent_col
			h_mat.emission_energy_multiplier = 4.2
			halo.material_override = h_mat
			atk_node.add_child(halo)
			vfx_root.add_child(atk_node)
			SoundManager.play_shoot()
			travel_dur = 0.22
		else:
			var target_x := grid_to_world_3d(0, int(target_cols[0])).x
			atk_node.position = Vector3(target_x, 1.05, start_z)
			var lance := MeshInstance3D.new()
			var l_box := BoxMesh.new()
			l_box.size = Vector3(0.38, 0.38, 1.75)
			lance.mesh = l_box
			lance.material_override = mat
			atk_node.add_child(lance)
			vfx_root.add_child(atk_node)
			SoundManager.play_shoot()
			travel_dur = 0.20
		
		var tw_atk := create_tween().set_parallel(true)
		tw_atk.tween_property(atk_node, "position:z", end_z, travel_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if t_upper == "ECHO":
			tw_atk.tween_property(atk_node, "scale", Vector3(1.35, 1.35, 1.35), travel_dur)
		elif t_upper == "DRAIN" or t_upper == "LOCK":
			tw_atk.tween_property(atk_node, "rotation_degrees:z", 360.0, travel_dur)
		tw_atk.chain().tween_callback(func():
			if is_instance_valid(atk_node):
				atk_node.queue_free()
		)
	)

## Trojan Dash Attack in Star Force Scale
func _execute_trojan_dash(e: Dictionary) -> void:
	if not e["alive"] or not is_battle_active or e.get("is_attacking", false) or not is_instance_valid(e["sprite"]):
		return
	
	var gen = _battle_gen
	var target_col = hero_col
	e["is_attacking"] = true
	e["is_moving"] = true
	
	if e["col"] != target_col:
		e["col"] = target_col
		var prep_pos = grid_to_world_3d(e["row"], target_col)
		prep_pos.y += 1.35
		if is_instance_valid(e["sprite"]):
			var tw_align = create_tween()
			tw_align.tween_property(e["sprite"], "position:x", prep_pos.x, 0.14)
	
	var telegraph_dur = 1.0
	e["counter_window"] = telegraph_dur
	threat_telegraphed.emit("TROJAN DASH!", telegraph_dur)
	if is_instance_valid(e["sprite"]):
		e["sprite"].play("attack")
	
	for r in range(player_max_row + 1):
		_create_telegraph_box(r, target_col, telegraph_dur, e["dmg"], false, e["index"], 0.0, "TROJAN DASH")
	
	var orig_z = grid_to_world_3d(e["row"], target_col).z
	if is_instance_valid(e["sprite"]):
		var tw_windup = create_tween()
		tw_windup.tween_property(e["sprite"], "position:z", orig_z - 0.45, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	SoundManager.play_charged()
	
	_battle_timer(telegraph_dur).timeout.connect(func():
		if gen != _battle_gen or not e["alive"] or not is_battle_active or not is_instance_valid(e["sprite"]) or float(e.get("frozen_timer", 0.0)) > 0.0 or not e.get("is_attacking", false):
			e["is_attacking"] = false
			e["is_moving"] = false
			return
		
		# Dash forward through player territory past Row 0
		var end_z = grid_to_world_3d(0, target_col).z + 2.0
		SoundManager.play_sword()
		add_trauma(0.35)
		
		for r in range(rows):
			var sp = grid_to_world_3d(r, target_col)
			sp.y += 0.3
			spawn_impact_sparks(sp, Color(1.0, 0.3, 0.2), 8)
		
		var dash_duration = 0.24
		var tw_dash = create_tween()
		tw_dash.tween_property(e["sprite"], "position:z", end_z, dash_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		
		_battle_timer(dash_duration * 0.65).timeout.connect(func():
			if gen != _battle_gen or not e["alive"] or not is_battle_active or not is_instance_valid(e["sprite"]):
				return
			
			if hero_col == target_col:
				if hero_shield_active:
					# PARRY DEFLECT!
					guard_cooldown_timer = 0.0
					compute_pct = minf(100.0, compute_pct + 25.0)
					battle_parries_landed += 1
					if prompt_lock_timer > 0.0:
						prompt_lock_timer = 0.0
						prompts_locked_changed.emit(0.0)
					add_trauma(0.60)
					_vibrate(55)
					SoundManager.play_parry()
					BattleVoice.play(self, "parry_success")
					_tut_parry_done = true
					parry_success.emit()
					var h_pos = grid_to_world_3d(hero_row, hero_col)
					h_pos.y += 0.95
					_spawn_parry_shockwave(h_pos)
					spawn_floating_text(h_pos, "★ PARRY DEFLECT! ★", Color(0.3, 1.4, 0.6), true)
					_clear_telegraphs_on_tile(hero_row, hero_col)
					
					_damage_enemy(e["index"], 35)
					e["frozen_timer"] = 2.0
					if is_instance_valid(e["sprite"]):
						e["sprite"].modulate = Color(0.3, 0.8, 2.0)
				else:
					_damage_hero(e["dmg"])
					add_trauma(0.40)
					var h_pos = grid_to_world_3d(hero_row, hero_col)
					h_pos.y += 0.95
					spawn_impact_sparks(h_pos, Color(1.0, 0.2, 0.3), 20)
			else:
				var h_pos = grid_to_world_3d(hero_row, hero_col)
				h_pos.y += 0.95
				spawn_floating_text(h_pos, "DODGED!", Color(0.3, 0.9, 1.0))
		)
		
		tw_dash.finished.connect(func():
			if gen != _battle_gen or not e["alive"] or not is_battle_active or not is_instance_valid(e["sprite"]):
				e["is_attacking"] = false
				e["is_moving"] = false
				return
			
			var home_pos = grid_to_world_3d(e["row"], e["col"])
			home_pos.y += 1.35
			
			var tw_return = create_tween()
			tw_return.tween_property(e["sprite"], "position:y", home_pos.y + 1.8, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw_return.parallel().tween_property(e["sprite"], "position:x", home_pos.x, 0.34)
			tw_return.parallel().tween_property(e["sprite"], "position:z", home_pos.z, 0.34)
			tw_return.chain().tween_property(e["sprite"], "position:y", home_pos.y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			
			tw_return.finished.connect(func():
				if gen != _battle_gen:
					return
				e["is_attacking"] = false
				e["is_moving"] = false
				if is_instance_valid(e["sprite"]):
					e["sprite"].play("idle")
			)
		)
	)

func _create_telegraph_box(r: int, c: int, duration: float, damage: int, deals_damage: bool = true, owner_idx: int = -1, greys: float = 0.0, threat_name: String = "ATTACK") -> void:
	var k = "%d_%d" % [r, c]
	if active_telegraphs.has(k):
		return
	
	var box_mesh = MeshInstance3D.new()
	var quad = BoxMesh.new()
	quad.size = Vector3(2.32, 0.04, 2.18)
	box_mesh.mesh = quad
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.1, 0.2, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.2, 0.2)
	mat.emission_energy_multiplier = 1.8
	box_mesh.material_override = mat
	
	# Inner target ring marks the sweet-spot timing circle
	var target_ring := MeshInstance3D.new()
	target_ring.name = "ParryTargetRing"
	var tr_mesh := TorusMesh.new()
	tr_mesh.inner_radius = 0.36
	tr_mesh.outer_radius = 0.44
	target_ring.mesh = tr_mesh
	target_ring.position = Vector3(0.0, 0.04, 0.0)
	var tr_mat := StandardMaterial3D.new()
	tr_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tr_mat.albedo_color = Color(0.25, 0.95, 0.45, 0.55)
	tr_mat.emission_enabled = true
	tr_mat.emission = Color(0.25, 1.0, 0.45)
	tr_mat.emission_energy_multiplier = 1.6
	target_ring.material_override = tr_mat
	box_mesh.add_child(target_ring)
	
	# Outer shrinking ring converges into ParryTargetRing as <= 0.45s parry window opens
	var timing_ring := MeshInstance3D.new()
	timing_ring.name = "TimingRing"
	var tm_mesh := TorusMesh.new()
	tm_mesh.inner_radius = 0.88
	tm_mesh.outer_radius = 1.04
	timing_ring.mesh = tm_mesh
	timing_ring.position = Vector3(0.0, 0.07, 0.0)
	timing_ring.scale = Vector3(1.12, 1.0, 1.12)
	var tm_mat := StandardMaterial3D.new()
	tm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm_mat.albedo_color = Color(1.0, 0.35, 0.15, 0.88)
	tm_mat.emission_enabled = true
	tm_mat.emission = Color(1.0, 0.4, 0.15)
	tm_mat.emission_energy_multiplier = 2.4
	timing_ring.material_override = tm_mat
	box_mesh.add_child(timing_ring)
	
	var pos = grid_to_world_3d(r, c)
	pos.y += 0.08
	box_mesh.position = pos
	telegraphs_root.add_child(box_mesh)
	
	active_telegraphs[k] = {
		"row": r,
		"col": c,
		"time": duration,
		"max": duration,
		"damage": damage,
		"deals_damage": deals_damage,
		"owner_idx": owner_idx,
		"greys": greys,
		"threat_name": threat_name,
		# The tip must match the attack that is coming now, not the enemy's general tip.
		"hint": ("SWEEP: STEP TO A SAFE LANE OR PARRY" if threat_name.to_upper().ends_with("SWEEP") else _hint_for_owner(owner_idx)),
		"is_sweep": threat_name.to_upper().ends_with("SWEEP"),   # quieter look, see _update_telegraphs()
		"parry_notified": false,
		"mesh": box_mesh,
		"timing_ring": timing_ring,
		"target_ring": target_ring
	}

func _update_telegraphs(delta: float) -> void:
	var to_remove: Array = []
	var hero_in_parry_now: bool = false
	for k in active_telegraphs.keys():
		var t: Dictionary = active_telegraphs[k]
		t["time"] -= delta
		var max_t: float = maxf(0.01, float(t["max"]))
		var rem_t: float = float(t["time"])
		var is_parry: bool = (rem_t <= PARRY_WINDOW_SEC)
		
		if is_instance_valid(t["mesh"]):
			var pct: float = clampf(1.0 - (rem_t / max_t), 0.0, 1.0)
			var mat := t["mesh"].material_override as StandardMaterial3D
			if mat:
				if is_parry:
					mat.albedo_color = Color(0.18, 1.0, 0.48, 0.88)
					mat.emission = Color(0.25, 1.0, 0.45)
					mat.emission_energy_multiplier = 2.0   # was 4.2: counter window whited out the lane
				else:
					mat.albedo_color = Color(1.0, 0.12 + pct * 0.25, 0.2, 0.45 + pct * 0.35)
					mat.emission = Color(1.0, 0.22 + pct * 0.55, 0.18)
					mat.emission_energy_multiplier = 1.8 + pct * 1.6
		
		var t_ring := t.get("timing_ring", null) as MeshInstance3D
		var tgt_ring := t.get("target_ring", null) as MeshInstance3D
		# Boss sweep covers 2 whole lanes. A full set of glowing rings on every tile was too loud:
		# keep the rings only on the agent's own tile and dim the other tiles.
		if bool(t.get("is_sweep", false)):
			var on_hero: bool = int(t["row"]) == hero_row and int(t["col"]) == hero_col
			if is_instance_valid(t_ring):
				t_ring.visible = on_hero
			if is_instance_valid(tgt_ring):
				tgt_ring.visible = on_hero
			if not on_hero and is_instance_valid(t["mesh"]):
				var smat := t["mesh"].material_override as StandardMaterial3D
				if smat:
					smat.albedo_color.a *= 0.6
					smat.emission_energy_multiplier *= 0.5
		if is_instance_valid(t_ring):
			var tm_mat := t_ring.material_override as StandardMaterial3D
			if is_parry:
				var p_prog: float = clampf(1.0 - (rem_t / PARRY_WINDOW_SEC), 0.0, 1.0)
				var s: float = lerpf(0.48, 0.28, p_prog)
				t_ring.scale = Vector3(s, 1.0, s)
				if tm_mat:
					tm_mat.albedo_color = Color(0.45, 1.0, 0.55, 0.8)
					tm_mat.emission = Color(0.45, 1.0, 0.55)
					tm_mat.emission_energy_multiplier = 2.4
			else:
				var windup_span: float = maxf(0.05, max_t - PARRY_WINDOW_SEC)
				var windup_prog: float = clampf(1.0 - ((rem_t - PARRY_WINDOW_SEC) / windup_span), 0.0, 1.0)
				var s: float = lerpf(1.12, 0.48, windup_prog)
				t_ring.scale = Vector3(s, 1.0, s)
				if tm_mat:
					tm_mat.albedo_color = Color(1.0, lerpf(0.35, 0.85, windup_prog), 0.15, 0.88)
					tm_mat.emission = Color(1.0, lerpf(0.40, 0.92, windup_prog), 0.16)
					tm_mat.emission_energy_multiplier = lerpf(2.4, 3.6, windup_prog)
		if is_instance_valid(tgt_ring):
			var tr_mat := tgt_ring.material_override as StandardMaterial3D
			if tr_mat:
				if is_parry:
					tr_mat.albedo_color = Color(0.45, 1.0, 0.58, 0.95)
					tr_mat.emission = Color(0.4, 1.75, 0.55)
					tr_mat.emission_energy_multiplier = 4.2
				else:
					tr_mat.albedo_color = Color(0.25, 0.95, 0.45, 0.50)
					tr_mat.emission_energy_multiplier = 1.6
		
		if int(t["row"]) == hero_row and int(t["col"]) == hero_col and is_parry and rem_t > 0.0:
			hero_in_parry_now = true
			if not bool(t.get("parry_notified", false)):
				t["parry_notified"] = true
				SoundManager.play_parry_cue()
				parry_window_entered.emit(str(t.get("threat_name", "ATTACK")), rem_t)
		
		if rem_t <= 0.0:
			to_remove.append(k)
			_execute_telegraph_impact(t)
	
	for k in to_remove:
		if active_telegraphs.has(k):
			if is_instance_valid(active_telegraphs[k]["mesh"]):
				active_telegraphs[k]["mesh"].queue_free()
			active_telegraphs.erase(k)
	
	if is_instance_valid(hero_parry_cue):
		var show_cue: bool = hero_in_parry_now and not hero_shield_active and is_instance_valid(hero_sprite)
		hero_parry_cue.visible = show_cue
		if show_cue:
			hero_parry_cue.position = hero_sprite.position + Vector3(0.0, 0.55, 0.0)
			if is_instance_valid(_hero_parry_star):
				_hero_parry_star.rotation.z += delta * 9.0
				var pulse_s: float = 1.0 + sin(Time.get_ticks_msec() * 0.028) * 0.14
				_hero_parry_star.scale = Vector3(pulse_s, pulse_s, 1.0)

func _execute_telegraph_impact(t: Dictionary) -> void:
	if not t.get("deals_damage", true):
		return
	if hero_row == t["row"] and hero_col == t["col"]:
		if not hero_shield_active:
			_damage_hero(t["damage"])
			if float(t.get("greys", 0.0)) > 0.0:
				prompt_lock_timer = maxf(prompt_lock_timer, minf(2.5, float(t["greys"])))
				prompts_locked_changed.emit(prompt_lock_timer)
				var lock_pos = grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.45, 0.0)
				spawn_floating_text(lock_pos, "PROMPTS LOCKED!", Color(1.0, 0.55, 0.25), true)
		else:
			SoundManager.play_barrier()
			var h_pos = grid_to_world_3d(hero_row, hero_col)
			h_pos.y += 0.95
			spawn_floating_text(h_pos, "BLOCKED!", Color(0.2, 0.9, 1.0))
			spawn_impact_sparks(h_pos, Color(0.2, 0.9, 1.0), 12)

func _clear_telegraphs_on_tile(r: int, c: int) -> void:
	var k = "%d_%d" % [r, c]
	if active_telegraphs.has(k):
		if is_instance_valid(active_telegraphs[k]["mesh"]):
			active_telegraphs[k]["mesh"].queue_free()
		active_telegraphs.erase(k)
	if r == hero_row and c == hero_col and is_instance_valid(hero_parry_cue):
		hero_parry_cue.visible = false

func _clear_telegraphs_for_enemy(owner_idx: int) -> void:
	if owner_idx < 0:
		return
	for k in active_telegraphs.keys():
		var t = active_telegraphs[k]
		if t.get("owner_idx", -1) == owner_idx:
			if is_instance_valid(t["mesh"]):
				t["mesh"].queue_free()
			active_telegraphs.erase(k)

func _clear_telegraphs() -> void:
	for k in active_telegraphs.keys():
		if is_instance_valid(active_telegraphs[k]["mesh"]):
			active_telegraphs[k]["mesh"].queue_free()
	active_telegraphs.clear()
	if is_instance_valid(hero_parry_cue):
		hero_parry_cue.visible = false

func _clear_projectiles() -> void:
	for p in active_projectiles:
		if is_instance_valid(p.get("mesh")):
			p["mesh"].queue_free()
	active_projectiles.clear()
	for child in projectiles_root.get_children():
		child.queue_free()

func _clear_enemies() -> void:
	for e in enemies:
		e["alive"] = false
		e["is_attacking"] = false
		e["is_moving"] = false
		if is_instance_valid(e["sprite"]):
			e["sprite"].queue_free()
	enemies.clear()

func _damage_hero(amount_in: int) -> void:
	if not is_battle_active:
		return   # no hits outside a running battle (stops a stale hit from firing EMERGENCY PORT-OUT)
	var amount: int = int(round(float(amount_in) * BattleTuning.get_f("enemy_dmg_scale")))
	amount = int(round(float(amount) * _tile_mult("taken")))   # high ground / cover
	BattleTuning.log_event("HERO HIT", "took %d (base %d)  HP %d" % [amount, amount_in, Global.hp])
	if Global.god_mode:
		spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0, 0.95, 0), "GOD", Color(1.0, 0.9, 0.3), false)
		return
	battle_damage_taken += amount
	Global.take_damage(amount)
	add_trauma(0.4)
	_vibrate(65)
	SoundManager.play_hurt()
	var h_pos = grid_to_world_3d(hero_row, hero_col)
	h_pos.y += 0.95
	spawn_impact_sparks(h_pos, Color(1.0, 0.2, 0.3), 18)
	spawn_floating_text(h_pos, "-%d" % amount, Color(1.0, 0.25, 0.3), true)
	if hero_sprite:
		hero_sprite.play("hurt")
		_battle_timer(0.3).timeout.connect(func():
			if is_battle_active and hero_sprite and not is_hero_moving and not is_warp_slashing:
				hero_sprite.play("idle")
		)
	player_hit.emit(amount, Global.hp)
	if Global.hp <= 0:
		is_battle_active = false
		battle_lost.emit()

func hit_stop(duration: float = 0.08) -> void:
	var scale_f: float = BattleTuning.get_f("hit_stop_scale")
	if scale_f <= 0.0:
		return
	Engine.time_scale = 0.04
	_battle_timer(duration * scale_f, true).timeout.connect(func():
		Engine.time_scale = base_time_scale()
	)

func _trigger_impact_zoom_pause(e: Dictionary, heavy: bool = false) -> void:
	is_prompt_active = false
	is_hit_stop_active = true
	
	# 1. Target vector towards the hit enemy
	var e_world = grid_to_world_3d(e["row"], e["col"])
	var zoom_k: float = BattleTuning.get_f("impact_zoom")
	var target_punch = Vector3(
		(e_world.x - base_cam_pos.x) * 0.60 * zoom_k,
		-0.45 * zoom_k,
		-2.60 * zoom_k
	)
	
	# 2. Cinematic Slow Motion: the order lands, the world drops to 12% speed
	var slow_base: float = BattleTuning.get_f("impact_slow_sec")
	if BattleTuning.get_f("hit_stop_scale") <= 0.0 or slow_base <= 0.0:
		is_hit_stop_active = false
		return
	Engine.time_scale = 0.12
	
	# 3. Smooth Dynamic Zoom-In on the enemy during slow motion
	var tw_zoom = create_tween().set_parallel(true)
	tw_zoom.set_speed_scale(1.0 / Engine.time_scale) # 0.20s in real wall-clock time
	tw_zoom.tween_property(self, "zoom_offset_pos", target_punch, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_zoom.tween_property(self, "zoom_offset_fov", -24.0 * zoom_k, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	add_trauma(0.85 if heavy else 0.55)
	
	# 4. Stay in dramatic slow-motion for real unscaled wall-clock time (longer on big hits)
	var slow_dur = slow_base * (1.4 if heavy else 1.0) * BattleTuning.get_f("hit_stop_scale")
	_battle_timer(slow_dur, true).timeout.connect(func():
		Engine.time_scale = base_time_scale()
		is_hit_stop_active = false
		
		# Smooth recovery swoop back to normal behind Iris
		var tw_recover = create_tween().set_parallel(true)
		tw_recover.tween_property(self, "zoom_offset_pos", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_recover.tween_property(self, "zoom_offset_fov", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)

func spawn_affinity_callout_3d(pos: Vector3, text: String, col: Color) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	var lbl = Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 25
	lbl.text = text
	lbl.font_size = 30
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.02, 0.03, 0.08, 1.0)
	lbl.modulate = col
	lbl.position = pos
	vfx_root.add_child(lbl)

	var s_scale = 1.0 / maxf(0.05, Engine.time_scale)
	lbl.scale = Vector3(1.5, 0.45, 1.0)
	var tw = create_tween()
	tw.set_speed_scale(s_scale)
	tw.tween_property(lbl, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	var tw_move = create_tween().set_parallel(true)
	tw_move.set_speed_scale(s_scale)
	tw_move.tween_property(lbl, "position:y", pos.y + 0.72, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_move.tween_property(lbl, "modulate:a", 0.0, 0.22).set_delay(0.43)
	tw_move.chain().tween_callback(func():
		if is_instance_valid(lbl):
			lbl.queue_free()
	)

func _damage_enemy(idx: int, amount: int, prompt_name: String = "", prompt_tag: String = "", is_combo: bool = false, can_counter: bool = false, is_pa: bool = false) -> void:
	if idx < 0 or idx >= enemies.size():
		return
	var e = enemies[idx]
	if not e["alive"]:
		return
	if _tut_shield and not _tut_parry_done:
		battle_tip.emit("SHIELDED! PARRY ITS ATTACK FIRST")
		SoundManager.play_hit()
		return
	if _tut_shield and _tut_parry_done and int(e.get("hp", 0)) <= 15 and not _cur_hit_charged and prompt_name != "__parry":
		battle_tip.emit("HOLD SHOT TO CHARGE, RELEASE TO FINISH")
		SoundManager.play_hit()
		return
	amount = maxi(1, int(round(float(amount) * BattleTuning.get_f("player_dmg_scale"))))
	amount = int(round(float(amount) * _tile_mult("dealt")))   # high ground / cover
	BattleTuning.log_event("ENEMY HIT", "%s [%d] took %d%s  HP %d/%d" % [str(e["id"]), idx, amount, (" via " + prompt_name) if prompt_name != "" else "", int(e["hp"]), int(e["max_hp"])])
	
	var e_pos = grid_to_world_3d(e["row"], e["col"])
	e_pos.y += 1.35
	var pname_low := prompt_name.to_lower()
	
	# Cloak evasion (pierced by P.A., Disrupt, Lantern, Charged Buster, Sword, or Counter-window)
	if float(e.get("cloak_timer", 0.0)) > 0.0:
		var pierced := is_pa or (prompt_tag.to_lower() == "disrupt") or ("lantern" in pname_low) or can_counter or (float(e.get("counter_window", 0.0)) > 0.0)
		if not pierced:
			spawn_floating_text(e_pos, "CLOAKED!", Color(0.55, 0.72, 1.0))
			return
		e["cloak_timer"] = 0.0
		e["reveal_timer"] = maxf(float(e.get("reveal_timer", 0.0)), 4.0)
		_set_enemy_cloak_visual(e, false)
		_update_enemy_status_label(e)
		spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.35, 0.0), "REVEALED!", Color(1.0, 0.90, 0.35))
	
	var counter_landed = false
	if (can_counter or prompt_name != "" or is_pa) and float(e.get("counter_window", 0.0)) > 0.0:
		counter_landed = true
		e["counter_window"] = 0.0
		e["is_attacking"] = false
		e["echo_cancelled"] = true
		e["frozen_timer"] = maxf(float(e.get("frozen_timer", 0.0)), 1.5)
		_clear_telegraphs_for_enemy(e["index"])
		amount = int(round(float(amount) * 1.5))
		compute_pct = minf(100.0, compute_pct + 25.0)
		battle_counters_landed += 1
		SoundManager.play_parry()
		add_trauma(0.55)
		_vibrate(55)
		spawn_counter_callout_3d(e_pos)
		counter_hit_triggered.emit(e["name"])
		spawn_impact_sparks(e_pos, Color(1.0, 0.90, 0.25), 24)
	
	# Sleep bonus (2x wake-up hit)
	if float(e.get("sleep_timer", 0.0)) > 0.0:
		e["sleep_timer"] = 0.0
		amount *= 2
		spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.42, 0.0), "WAKE 2X!", Color(1.0, 0.75, 0.30))
	
	# Armor reduction / shatter
	if bool(e.get("armor", false)):
		if is_pa or ("breaker" in pname_low) or ("bomb" in pname_low):
			e["armor"] = false
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.48, 0.0), "ARMOR BREAK!", Color(1.0, 0.55, 0.20))
			spawn_impact_sparks(e_pos, Color(1.0, 0.65, 0.25), 22)
		elif not (counter_landed or can_counter or ("sword" in pname_low)):
			amount = maxi(1, int(round(float(amount) * 0.5)))
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.42, 0.0), "ARMOR -50%", Color(0.75, 0.82, 0.92))
	
	# Elemental / Tag Weakness & Resistance
	var is_weak_hit := false
	if prompt_tag != "":
		var weak_tag := str(e.get("weak", "")).to_lower()
		var res_tag := str(e.get("resist", "")).to_lower()
		var cur_tag_l := prompt_tag.to_lower()
		if weak_tag != "" and cur_tag_l == weak_tag:
			amount = int(round(float(amount) * 1.5))
			is_weak_hit = true
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.55, 0.0), "★ WEAK! +50%", Color(1.0, 0.90, 0.22))
			add_trauma(0.35)
		elif res_tag != "" and cur_tag_l == res_tag:
			amount = maxi(1, int(round(float(amount) * 0.6)))
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.50, 0.0), "RESIST", Color(0.65, 0.75, 0.90))
	
	# Breaker cracks panel beneath hit enemy
	if "breaker" in pname_low:
		crack_panel(int(e["row"]), int(e["col"]))
	
	e["hp"] -= amount
	add_trauma(0.2)
	SoundManager.play_hit()
	# Juice: layered thump under every hit, a big one when an order lands.
	if prompt_name != "":
		SoundManager.play_impact_heavy()
	else:
		SoundManager.play_impact_light()
	
	if prompt_name != "":
		prompt_hit_triggered.emit(e["name"], maxi(0, e["hp"]), amount, prompt_name)
		spawn_prompt_hit_3d(e_pos, prompt_name, prompt_tag, amount, is_combo or counter_landed or is_weak_hit or is_pa)
		if not is_hit_stop_active:
			_trigger_impact_zoom_pause(e, is_combo or counter_landed or is_weak_hit or is_pa or (e["hp"] <= 0))
		spawn_impact_sparks(e_pos, Color(1.0, 0.85, 0.2) if (is_combo or counter_landed or is_weak_hit or is_pa or amount >= 40) else Color(0.2, 0.9, 1.0), 28)
	else:
		if (counter_landed or is_pa) and not is_hit_stop_active:
			_trigger_impact_zoom_pause(e, true)
		else:
			hit_stop(0.06)
		spawn_impact_sparks(e_pos, Color(1.0, 0.85, 0.2) if (counter_landed or amount >= 40) else Color(0.2, 0.9, 1.0), 12)
		spawn_floating_text(e_pos, "-%d" % amount, Color(1.0, 0.95, 0.2) if (counter_landed or amount >= 40) else Color(1.0, 1.0, 0.4), counter_landed or amount >= 40)
	
	# Update floating 3D health bar above enemy
	var max_hp = float(maxi(1, e.get("max_hp", 40)))
	var cur_hp = float(maxi(0, e["hp"]))
	var pct = clampf(cur_hp / max_hp, 0.0, 1.0)
	var full_w = 1.75
	
	if is_instance_valid(e.get("hp_fill_mesh", null)):
		var fill = e["hp_fill_mesh"]
		fill.scale.x = pct
		fill.position.x = -(full_w * (1.0 - pct)) / 2.0
	
	if is_instance_valid(e.get("hp_ghost_mesh", null)):
		var ghost = e["hp_ghost_mesh"]
		var tw_ghost = create_tween()
		if Engine.time_scale < 1.0:
			tw_ghost.set_speed_scale(1.0 / Engine.time_scale)
		tw_ghost.tween_interval(0.18)
		tw_ghost.tween_property(ghost, "scale:x", pct, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_ghost.parallel().tween_property(ghost, "position:x", -(full_w * (1.0 - pct)) / 2.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	if is_instance_valid(e.get("hp_label", null)):
		e["hp_label"].text = _format_enemy_hp_label(e)
		e["hp_label"].modulate = Color(1.5, 0.4, 0.4)
		_battle_timer(0.20, true).timeout.connect(func():
			if is_instance_valid(e.get("hp_label", null)):
				e["hp_label"].modulate = Color(1.0, 0.95, 0.80)
		)
	
	if is_instance_valid(e["sprite"]):
		e["sprite"].modulate = Color(2.0, 0.4, 0.4)
		_battle_timer(0.15, true).timeout.connect(func():
			if is_instance_valid(e["sprite"]):
				if float(e.get("frozen_timer", 0.0)) > 0.0:
					e["sprite"].modulate = Color(0.4, 0.7, 1.8)
				else:
					e["sprite"].modulate = e.get("base_tint", Color.WHITE)
		)
	
	enemy_hit.emit(idx, amount, maxi(0, e["hp"]))
	
	if e["hp"] <= 0:
		# Nag revive mechanic (revives once at 50% HP)
		if float(e.get("revive", 0.0)) > 0.0 and not bool(e.get("revived_once", false)):
			e["revived_once"] = true
			e["hp"] = maxi(1, int(round(float(e["max_hp"]) * float(e["revive"]))))
			if is_instance_valid(e.get("hp_fill_mesh", null)):
				var rev_pct := clampf(float(e["hp"]) / float(maxi(1, e["max_hp"])), 0.0, 1.0)
				e["hp_fill_mesh"].scale.x = rev_pct
				e["hp_fill_mesh"].position.x = -(full_w * (1.0 - rev_pct)) / 2.0
			if is_instance_valid(e.get("hp_label", null)):
				e["hp_label"].text = _format_enemy_hp_label(e)
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.50, 0.0), "REVIVE!", Color(1.0, 0.45, 0.75))
			return
		
		e["alive"] = false
		# A dead enemy must not keep attacking: drop its warning tiles (they would still hit the lane) and its windup state.
		e["is_attacking"] = false
		e["counter_window"] = 0.0
		_clear_telegraphs_for_enemy(int(e["index"]))
		SoundManager.play_explode()
		add_trauma(0.40)
		_spawn_death_voxels(e_pos, Color(1.0, 0.35, 0.45))
		enemy_defeated.emit(idx, e["name"])
		if is_instance_valid(e.get("hp_bar_root", null)):
			var tw_hp = create_tween()
			tw_hp.tween_property(e["hp_bar_root"], "scale", Vector3.ZERO, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw_hp.chain().tween_callback(func():
				if is_instance_valid(e.get("hp_bar_root", null)):
					e["hp_bar_root"].queue_free()
			)
		if is_instance_valid(e["sprite"]):
			var tween = create_tween()
			tween.tween_property(e["sprite"], "scale", Vector3.ZERO, 0.18)
			tween.tween_callback(func():
				if is_instance_valid(e["sprite"]):
					e["sprite"].queue_free()
			)
		_check_battle_victory()

func _calculate_buster_rank() -> String:
	var score: int = 8
	if battle_elapsed_time <= 15.0:
		score += 2
	elif battle_elapsed_time <= 30.0:
		score += 1
	elif battle_elapsed_time > 50.0:
		score -= 2
	elif battle_elapsed_time > 35.0:
		score -= 1
	
	if battle_damage_taken == 0:
		score += 2
	elif battle_damage_taken <= 25:
		score += 0
	elif battle_damage_taken <= 60:
		score -= 2
	else:
		score -= 4
	
	score += mini(2, battle_parries_landed)
	score += mini(3, battle_counters_landed * 2)
	
	# No penalty for moving: dodging is the game, so it must never lower the rank.
	
	if score >= 11:
		return "S"
	if score >= 9:
		return "9"
	if score >= 7:
		return "7"
	if score >= 5:
		return "5"
	return "2"

func _check_battle_victory() -> void:
	var all_dead = true
	for e in enemies:
		if e["alive"]:
			all_dead = false
			break
	
	if all_dead:
		is_battle_active = false
		var rank = _calculate_buster_rank()
		var base_tokens := int(current_config.get("tokens", 25))
		var base_exp := int(current_config.get("exp", 50))
		var rank_mult := 1.0
		match rank:
			"S":
				rank_mult = 2.0
			"9":
				rank_mult = 1.5
			"7":
				rank_mult = 1.2
			"5":
				rank_mult = 1.0
			"2":
				rank_mult = 0.8
		var rew_tokens := int(round(float(base_tokens) * rank_mult))
		var rew_exp := int(round(float(base_exp) * rank_mult))
		var rew_chip = current_config.get("reward", "Cannon")
		if rew_tokens > 0:
			Global.award_tokens(rew_tokens, "Tensor Grid Victory (Rank %s)" % rank)
		var lvl_res: Dictionary = Global.add_exp(rew_exp) if rew_exp > 0 else {"leveled_up": false, "new_level": Global.level, "hp_gained": 0}
		if rew_chip != "":
			Global.add_prompt_to_collection(rew_chip, 1)
		
		var is_sandbox := bool(current_config.get("is_sandbox", false))
		if not is_sandbox:
			var area := str(current_config.get("area", "task"))
			if area == "boss":
				area = "core"
			Global.areas[area] = int(Global.areas.get(area, 0)) + 1
		SaveManager.save_game()
		
		SoundManager.play_victory()
		battle_won.emit({
			"tokens": rew_tokens,
			"exp": rew_exp,
			"rank_mult": rank_mult,
			"lvl_res": lvl_res,
			"drop": rew_chip,
			"buster_rank": rank,
			"is_boss": bool(current_config.get("boss", false)),
			"is_tutorial": bool(current_config.get("is_tutorial", false)),
			"is_sandbox": is_sandbox,
			"wave_key": str(current_config.get("wave_key", "")),
			"scrap": str(current_config.get("scrap", "")),
			"next_chapter": int(current_config.get("next_chapter", 0)),
			"name": str(current_config.get("name", "Tensor Sector")),
			"wave": int(current_config.get("wave", 0)),
			"time": battle_elapsed_time,
			"damage": battle_damage_taken,
			"moves": battle_moves_count,
			"parries": battle_parries_landed,
			"counters": battle_counters_landed
		})
