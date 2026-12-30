extends Node3D
class_name TensorArena25D

signal player_hit(damage: int, remaining_hp: int)
signal enemy_hit(enemy_idx: int, damage: int, remaining_hp: int)
signal enemy_defeated(enemy_idx: int, enemy_name: String)
signal battle_won(rewards: Dictionary)
signal battle_lost
signal combo_triggered(title: String, color: Color)
signal passive_triggered(text: String, color: Color)
signal parry_success
signal battle_tip(text: String)   # short how-to tip, shown near the agent by the HUD
signal parry_window_entered(threat_name: String, time_left: float)
signal threat_telegraphed(threat_name: String, duration: float)
signal prompt_hit_triggered(enemy_name: String, enemy_hp: int, damage: int, chip_name: String)
signal counter_hit_triggered(enemy_name: String)
signal prompts_locked_changed(lock_time: float)
signal program_advance_triggered(pa_title: String)
signal tutorial_step_changed(step: int, title: String, instruction: String)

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

# Dynamic Topology Configuration (Default Wide 4x6, Standard 3x6, Deep 4x8, Overdrive 5x8)
var lanes: int = 4
var rows: int = 6
var player_max_row: int = 2 # Rows 0..player_max_row are Player territory
var enemy_min_row: int = 3  # Rows enemy_min_row..rows-1 are Enemy territory

# Spacious Tactical Grid Scale: generous breathing room for multi-enemy fights, marks, and projectiles
const TILE_SPACING_X: float = 2.85
const TILE_SPACING_Z: float = 2.75
const HERO_Y_OFFSET: float = 1.15

@export_group("Camera Tuning")
## Tactical elevated 3rd-person pitch (separates front/back rows cleanly and eliminates empty top sky)
@export_range(5.0, 60.0, 0.5) var camera_pitch: float = 24.5:
	set(val):
		camera_pitch = val
		_apply_camera_config()

## Distance from camera to battle center (framed for spacious 4x6 arena)
@export_range(4.0, 18.0, 0.1) var camera_distance: float = 11.4:
	set(val):
		camera_distance = val
		_apply_camera_config()

## Vertical target elevation
@export_range(-2.0, 4.0, 0.05) var camera_target_y: float = 1.15:
	set(val):
		camera_target_y = val
		_apply_camera_config()

## Target Z offset
@export_range(-2.0, 4.0, 0.05) var camera_target_z: float = 0.25:
	set(val):
		camera_target_z = val
		_apply_camera_config()

## Camera Field of View (wide tactical FOV so all 4 lanes stay inside portrait viewports)
@export_range(30.0, 85.0, 0.5) var camera_fov: float = 64.0:
	set(val):
		camera_fov = val
		_eff_camera_fov = val
		if is_instance_valid(camera):
			camera.fov = val

var _eff_camera_fov: float = 64.0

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
@onready var world_env: WorldEnvironment = get_node_or_null("WorldEnvironment")
@onready var player_light: OmniLight3D = get_node_or_null("PlayerSideLight")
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
const HERO_TARGET_HEIGHT: float = 1.90
const HERO_FEET_LIFT: float = 0.08        # keep the feet cleanly above the tile surface (no floor clipping)
## Smallest height (screen units, 480-wide view) of an enemy HP number. Far or small enemies get a bigger number.
const ENEMY_HP_MIN_PX: float = 22.0
var hero_shield_mesh: MeshInstance3D = null
var hero_parry_cue: Node3D = null
var _hero_parry_star: Node3D = null
var hero_charge_aura: Node3D = null
var hero_prompt_stack: Node3D = null
var _impact_frame: ImpactFrame = null
var _gunblazed_impact_used: bool = false
var hero_prompt_slots: Array = []
var hero_prompt_queue: Array = []
var hero_pa_label: Label3D = null
var active_program_advance: Dictionary = {}
var prompt_lock_timer: float = 0.0
var hero_row: int = 1 # Start on mid row of player side
var hero_col: int = 1 # Start on center lane
var _last_step_dir: Vector2i = Vector2i.ZERO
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
var charge_gauge: float = 0.0
const CHARGE_GAUGE_MAX: float = 100.0
const CHARGE_GAIN_BASIC_HIT: float = 4.2
const CHARGE_GAIN_QUICKSHOT_HIT: float = 1.05
const CHARGE_GAIN_ENEMY_HIT: float = 4.0
const CHARGE_GAIN_PARRY: float = 22.0
var _charge_ready_notified: bool = false
var _cur_hit_crit_chance: float = 0.0
var _cur_hit_charge_gain: float = 0.0
var _in_reaction_splash: bool = false
var _tactical_tile_timer: float = 2.5
const TACTICAL_TILE_INTERVAL: float = 8.5
const SYSTEM_BREAK_DURATION: float = 3.5
const SYSTEM_BREAK_DMG_MULT: float = 1.35
var hero_shield_active: bool = false
var hero_barrier_timer: float = 0.0
var hero_iframe_timer: float = 0.0
const HERO_IFRAME_SEC: float = 0.55
var hero_grace_block_timer: float = 0.0
const GRACE_BLOCK_WINDOW_SEC: float = 0.95
var _buster_held: bool = false
var _ult_ready_on_press: bool = false
const BUSTER_AUTOFIRE_INTERVAL: float = 0.22
var _battle_style_events: int = 0
var guard_cooldown_timer: float = 0.0
const GUARD_COOLDOWN: float = 1.0
var PARRY_WINDOW_SEC: float = 0.60   # set from BattleTuning (debug TUNING panel)
const PERFECT_PARRY_CORE_SEC: float = 0.18   # tighter 180ms Perfect Parry core inside 0.60s window
const HAPTIC_MIN_GAP_MS: int = 50            # Android guideline: >= 50ms between haptic pulses
var _last_vibrate_ms: int = 0
var _guard_spam_count: int = 0
var _guard_last_miss_ms: int = 0
var _battle_prompts_cast: Array[String] = []
var _last_cast_prompt_id: String = ""
var _keepsake_active: bool = false
var _battle_combo_streak: int = 0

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
const COMPUTE_FILL_RATE: float = 0.18 # ~5.5 seconds to 100%

# Current battle configuration
var current_config: Dictionary = {}
enum TutStep { NONE = 0, MOVE = 1, PARRY = 2, CHARGE_FINISH = 3, DONE = 4 }
var _tut_shield: bool = false        # tutorial: enemy is shielded until the player parries once
var _tut_parry_done: bool = false
var _tut_hint_cd: float = 0.0
var tut_step: int = TutStep.NONE
var _tut_move_target: Vector2i = Vector2i(-1, -1)
var _tut_parry_slowmo_active: bool = false
var _tut_keep_alive: bool = false
var _last_dash_parry_perfect: bool = false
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
var zoom_offset_rot: Vector3 = Vector3.ZERO
var zoom_offset_fov: float = 0.0
var is_hit_stop_active: bool = false
var _crit_cam_active: bool = false
var _intro_front_sprite: Sprite3D = null
var _victory_celeb_sprite: AnimatedSprite3D = null

var _intro_dir: ArenaIntroDirector = null
var _backdrop_bdr: ArenaBackdropBuilder = null
var _vfx_spawner: ArenaVfxSpawner = null
var _agent_kits: ArenaAgentKits = null
var _enemy_specials: ArenaEnemySpecials = null
var dismissed_debuff_active: bool = false
var _irene_last_shot_ms: int = 0

func _ensure_intro_dir() -> ArenaIntroDirector:
	if _intro_dir == null:
		_intro_dir = ArenaIntroDirector.new(self)
	return _intro_dir

func _ensure_backdrop_bdr() -> ArenaBackdropBuilder:
	if _backdrop_bdr == null:
		_backdrop_bdr = ArenaBackdropBuilder.new(self)
	return _backdrop_bdr

func _ensure_vfx() -> ArenaVfxSpawner:
	if _vfx_spawner == null:
		_vfx_spawner = ArenaVfxSpawner.new(self)
	return _vfx_spawner

func _ensure_kits() -> ArenaAgentKits:
	if _agent_kits == null:
		_agent_kits = ArenaAgentKits.new(self)
	return _agent_kits

func _ensure_enemy_specials() -> ArenaEnemySpecials:
	if _enemy_specials == null:
		_enemy_specials = ArenaEnemySpecials.new(self)
	return _enemy_specials

func set_dismissed_debuff(active: bool) -> void:
	dismissed_debuff_active = active
	if active:
		var h_pos: Vector3 = grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.55, 0.0)
		spawn_floating_text(h_pos, "◌ DISMISSED!\nPARRY TO CLEAR", Color(0.84, 0.56, 1.0), true)

func spawn_dynamic_enemy(v_id: String, row: int, col: int, is_clone: bool = false) -> Dictionary:
	var new_idx: int = enemies.size()
	_spawn_enemy(new_idx, v_id, row, col, is_clone)
	if enemies.size() <= new_idx:
		return {}
	var spawned: Dictionary = enemies[new_idx]
	var spr: AnimatedSprite3D = spawned.get("sprite", null) as AnimatedSprite3D
	if is_instance_valid(spr):
		spr.scale = Vector3(0.05, 0.05, 0.05)
		var tw: Tween = create_tween()
		tw.tween_property(spr, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_spawn_tile_step_ring(row, col, Color(0.82, 0.52, 1.0))
	SoundManager.play_tile_spawn()
	return spawned

const ROOK_IRON_GUARD_TAKEN: float = 0.85

func _clear_victory_celebration() -> void:
	if is_instance_valid(_victory_celeb_sprite):
		_victory_celeb_sprite.queue_free()
		_victory_celeb_sprite = null
	if is_instance_valid(hero_sprite):
		hero_sprite.visible = true

## Measures the actual visible pixel bounds of a texture and computes exact pixel_size, feet-on-tile offset, and head height
## so every character (regardless of whether their figure is 74px or 121px inside the frame) stands cleanly on the tile at HERO_TARGET_HEIGHT.
func _fit_sprite_metrics(tex: Texture2D, target_h: float = HERO_TARGET_HEIGHT) -> Dictionary:
	var fallback := {"px": 0.021, "offset_y": 0.0, "stack_y": 1.65}
	if tex == null:
		return fallback
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return fallback
	var tex_h: float = float(img.get_height())
	var rect: Rect2i = img.get_used_rect()
	if rect.size.y <= 4:
		return fallback
	var fig_h: float = float(rect.size.y)
	var top_y: float = float(rect.position.y)
	var bottom_y: float = float(rect.position.y + rect.size.y)
	var px: float = clampf(target_h / fig_h, 0.012, 0.035)
	var feet_px: float = bottom_y - tex_h * 0.5
	var head_px: float = tex_h * 0.5 - top_y
	var offset_y: float = feet_px - (HERO_Y_OFFSET - HERO_FEET_LIFT) / px
	var stack_y: float = (head_px + offset_y) * px + 0.32
	return {"px": px, "offset_y": offset_y, "stack_y": stack_y}

func _play_hero_victory_celebration() -> void:
	_clear_victory_celebration()
	var cid := Global.get_character_id()
	var sf: SpriteFrames = AgentRoster.get_celebrate_frames(cid)
	if sf == null or not is_instance_valid(hero_sprite):
		return
	var first_tex: Texture2D = sf.get_frame_texture("celebrate", 0)
	var m := _fit_sprite_metrics(first_tex, HERO_TARGET_HEIGHT)
	_victory_celeb_sprite = AnimatedSprite3D.new()
	_victory_celeb_sprite.name = "VictoryCelebHero"
	_victory_celeb_sprite.sprite_frames = sf
	_victory_celeb_sprite.pixel_size = float(m["px"])
	_victory_celeb_sprite.offset = Vector2(0.0, float(m["offset_y"]))
	_victory_celeb_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_victory_celeb_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_victory_celeb_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_victory_celeb_sprite.shaded = false
	_victory_celeb_sprite.position = hero_sprite.position
	entities_root.add_child(_victory_celeb_sprite)
	_victory_celeb_sprite.play("celebrate")
	hero_sprite.visible = false

func _show_intro_front_agent(show: bool) -> void:
	if is_instance_valid(_intro_front_sprite):
		_intro_front_sprite.queue_free()
		_intro_front_sprite = null
	if show and is_instance_valid(hero_sprite):
		var front_tex: Texture2D = Global.get_character_model()
		if front_tex != null:
			var m := _fit_sprite_metrics(front_tex, HERO_TARGET_HEIGHT)
			_intro_front_sprite = Sprite3D.new()
			_intro_front_sprite.name = "IntroFrontHero"
			_intro_front_sprite.texture = front_tex
			_intro_front_sprite.pixel_size = float(m["px"])
			_intro_front_sprite.offset = Vector2(0.0, float(m["offset_y"]))
			_intro_front_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			_intro_front_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			_intro_front_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			_intro_front_sprite.shaded = false
			_intro_front_sprite.position = hero_sprite.position
			entities_root.add_child(_intro_front_sprite)
			hero_sprite.visible = false
			return
	if is_instance_valid(hero_sprite):
		hero_sprite.visible = true

func _buster_tier() -> int:
	var base: int = Global.get_total_buster_tier() if Global.has_method("get_total_buster_tier") else Global.buster_power_count
	if not bool(current_config.get("is_tutorial", false)):
		base += NetHubBuffService.get_battle_buster_tier_bonus()
	return base

func _is_irene() -> bool:
	return Global.get_character_id() == "irene"

func _is_sera() -> bool:
	return Global.get_character_id() == "sera"

func add_charge(amount: float) -> void:
	if amount <= 0.0 or not is_battle_active:
		return
	var hub_ult_mult: float = 1.0 if bool(current_config.get("is_tutorial", false)) else NetHubBuffService.get_battle_ult_charge_mult()
	var perk_ult_mult: float = 1.0 + float(TokenEconomyService.get_equipped_perk_totals().get("ult_charge", 0.0))
	charge_gauge = clampf(charge_gauge + amount * Global.get_sync_compute_mult() * hub_ult_mult * perk_ult_mult, 0.0, CHARGE_GAUGE_MAX)
	auto_charge_timer = (charge_gauge / CHARGE_GAUGE_MAX) * AUTO_CHARGE_DURATION

func get_charge_pct() -> float:
	return clampf(charge_gauge / CHARGE_GAUGE_MAX, 0.0, 1.0)

func _tut_finisher_name() -> String:
	match Global.get_character_id():
		"irene": return "GUNBLAZED"
		"sera": return "CHECKMATE!"
		"rook": return "BULWARK SWEEP"
		_: return "CHARGED SHOT"

func _clear_tut_slowmo() -> void:
	if _tut_parry_slowmo_active:
		_tut_parry_slowmo_active = false
		if not is_hit_stop_active:
			Engine.time_scale = BattleTuning.time_scale() if is_battle_active else 1.0

func _clear_tut_move_highlight() -> void:
	if _tut_move_target.x >= 0 and _tut_move_target.y >= 0:
		set_panel_state(_tut_move_target.x, _tut_move_target.y, "normal")
		_tut_move_target = Vector2i(-1, -1)

func _emit_tut_charge_step() -> void:
	var fin := _tut_finisher_name()
	if charge_gauge >= CHARGE_GAUGE_MAX:
		tutorial_step_changed.emit(TutStep.CHARGE_FINISH, "STEP 3/3 · FINISH", "CHARGE 100%! Tap %s now to finish the Trojan!" % fin)
	else:
		tutorial_step_changed.emit(TutStep.CHARGE_FINISH, "STEP 3/3 · FINISH", "Shield broken! Tap ATTACK to fill 100% Charge, then fire %s!" % fin)

func get_tutorial_state() -> Dictionary:
	var enemy_low := false
	for e in enemies:
		if e.get("alive", false) and int(e.get("hp", 99)) <= 15:
			enemy_low = true
			break
	return {
		"active": _tut_shield and tut_step != TutStep.NONE and tut_step != TutStep.DONE,
		"step": tut_step,
		"move_target": _tut_move_target,
		"charge_ready": charge_gauge >= CHARGE_GAUGE_MAX,
		"parry_done": _tut_parry_done,
		"enemy_low": enemy_low,
	}

func _apply_graphics_profile(_tier: String = "") -> void:
	if not Global.has_method("get_graphics_profile"):
		return
	var prof: Dictionary = Global.get_graphics_profile()
	if is_instance_valid(world_env) and world_env.environment:
		world_env.environment.glow_enabled = bool(prof.get("glow", false))
		world_env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR if str(prof.get("tier", "low")) == "low" else Environment.TONE_MAPPER_FILMIC
	var dir_light := get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if is_instance_valid(dir_light):
		dir_light.shadow_enabled = bool(prof.get("shadows", false))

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
	_setup_impact_frame()
	apply_tuning()
	_apply_graphics_profile()
	if Global.has_signal("graphics_quality_changed") and not Global.graphics_quality_changed.is_connected(_apply_graphics_profile):
		Global.graphics_quality_changed.connect(_apply_graphics_profile)
	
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

func _vibrate(ms: int, amplitude: float = -1.0) -> void:
	if Global.has_method("haptic"):
		Global.haptic(ms, amplitude)
		return
	if Global.battery_saver:
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_vibrate_ms < HAPTIC_MIN_GAP_MS:
		return
	_last_vibrate_ms = now_ms
	if DisplayServer.get_name() != "headless":
		var clamped_ms: int = clampi(ms, 10, 60)
		if amplitude >= 0.0:
			Input.vibrate_handheld(clamped_ms, clampf(amplitude, 0.1, 1.0))
		else:
			Input.vibrate_handheld(clamped_ms)

## Charge-ready Android haptic pattern: two crisp 15ms pulses at 0.7 separated by 65ms.
func _vibrate_charge_ready() -> void:
	if Global.battery_saver:
		return
	_vibrate(15, 0.7)
	_battle_timer(0.065, true).timeout.connect(func():
		_vibrate(15, 0.7)
	)

func set_paused(val: bool) -> void:
	is_paused = val
	SoundManager.set_bgm_state(0.0, false, val)

func abort_battle() -> void:
	SoundManager.stop_battle_bgm(0.35)
	_battle_gen += 1
	is_battle_active = false
	_clear_tut_slowmo()
	_clear_tut_move_highlight()
	_tut_keep_alive = false
	_gunblazed_impact_used = false
	_last_dash_parry_perfect = false
	_ensure_backdrop_bdr().reset_ult_backdrop()
	is_hit_stop_active = false
	zoom_offset_pos = Vector3.ZERO
	zoom_offset_rot = Vector3.ZERO
	zoom_offset_fov = 0.0
	Engine.time_scale = 1.0
	tut_step = TutStep.NONE
	tutorial_step_changed.emit(TutStep.NONE, "", "")
	intro_active = false
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	_intro_tween = null
	_show_intro_front_agent(false)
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
	dismissed_debuff_active = false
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
	_tut_shield = false
	_tut_parry_done = false
	_tut_hint_cd = 0.0
	_tut_keep_alive = false
	_gunblazed_impact_used = false
	_last_dash_parry_perfect = false
	_clear_tut_slowmo()
	_tut_move_target = Vector2i(-1, -1)
	think_mode = false
	intro_active = BattleTuning.get_f("intro_on") >= 0.5 and not bool(config.get("skip_intro", false)) and DisplayServer.get_name() != "headless"
	apply_tuning()
	BattleTuning.log_event("START", "battle '%s'  speed x%.2f" % [str(config.get("name", "?")), BattleTuning.time_scale()])
	if bool(config.get("no_chips", false)):
		compute_pct = 0.0
	elif bool(config.get("is_chip_tutorial", false)):
		compute_pct = 100.0
	else:
		var hub_compute: float = 0.0 if bool(config.get("is_tutorial", false)) else NetHubBuffService.get_battle_start_compute_bonus()
		var boot_res: Dictionary = TokenEconomyService.consume_battle_start_boosters() if (not bool(config.get("is_tutorial", false)) and not bool(config.get("is_sandbox", false))) else {}
		var boot_pct: float = 100.0 if bool(boot_res.get("instant_boot", false)) else 0.0
		compute_pct = clampf(maxf(float(config.get("start_compute_pct", 0.0)) + hub_compute, boot_pct), 0.0, 100.0)
	if is_instance_valid(hero_prompt_stack):
		hero_prompt_stack.visible = not bool(config.get("no_chips", false))
	last_chip_tag = ""
	_last_cast_prompt_id = ""
	_keepsake_active = false
	_battle_combo_streak = 0
	_battle_style_events = 0
	dismissed_debuff_active = false
	_irene_last_shot_ms = 0
	queued_hero_move = Vector2i.ZERO
	queued_hero_move2 = Vector2i.ZERO
	guard_cooldown_timer = 0.0
	hero_iframe_timer = 0.0
	hero_grace_block_timer = 0.0
	_buster_held = false
	_ult_ready_on_press = false
	hero_barrier_timer = 0.0
	hero_shield_active = false
	if is_instance_valid(hero_shield_mesh):
		hero_shield_mesh.visible = false
	if is_instance_valid(hero_parry_cue):
		hero_parry_cue.visible = false
	if not bool(config.get("is_tutorial", false)):
		var hub_barrier: float = NetHubBuffService.get_battle_start_barrier_sec()
		var mod_barrier: float = float(ModService.get_combat_bonuses().get("barrier_sec", 0.0))
		var start_barrier: float = hub_barrier + mod_barrier
		if start_barrier > 0.0:
			hero_barrier_timer = start_barrier
			hero_shield_active = true
			if is_instance_valid(hero_shield_mesh):
				hero_shield_mesh.visible = true
	ArenaLacunaCameo.clear_watcher(self)
	if str(config.get("arena_watcher", "")) == "lacuna_silhouette":
		ArenaLacunaCameo.spawn_watcher(self, grid_to_world_3d(5, 0) + Vector3(0.8, 0.35, -1.65))
	is_warp_slashing = false
	buster_cooldown_timer = 0.0
	auto_charge_timer = 0.0
	charge_gauge = 0.0
	_charge_ready_notified = false
	zoom_offset_pos = Vector3.ZERO
	zoom_offset_rot = Vector3.ZERO
	zoom_offset_fov = 0.0
	_crit_cam_active = false
	_clear_victory_celebration()
	prompt_lock_timer = 0.0
	active_program_advance = {}
	is_prompt_active = false
	active_prompt_name = ""
	prompts_locked_changed.emit(0.0)
	battle_elapsed_time = 0.0
	battle_damage_taken = 0
	battle_moves_count = 0
	battle_parries_landed = 0
	battle_counters_landed = 0
	if is_instance_valid(hero_prompt_stack):
		hero_prompt_stack.visible = not bool(config.get("no_chips", false))
	
	# Extract dynamic grid topology: 3x3 for standard 1-3 virus skirmishes; 4x3 for Bosses/Raids/4+ swarms
	var prev_lanes = lanes
	var prev_rows = rows
	lanes = int(config["lanes"]) if config.has("lanes") else _resolve_auto_lanes(config)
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
	_ensure_grid_tiles().place_battle_terrain(config)
	_tactical_tile_timer = 2.5
	_in_reaction_splash = false
	_guard_spam_count = 0
	_guard_last_miss_ms = 0
	_battle_prompts_cast.clear()
	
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
	_ensure_backdrop_bdr().set_arena_theme(str(config.get("arena_theme", "default")))
	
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
	if _tut_shield:
		tut_step = TutStep.MOVE
		_tut_move_target = Vector2i(hero_row, 0 if hero_col > 0 else 1)
		tutorial_step_changed.emit(TutStep.MOVE, "STEP 1/3 · MOVE", "SWIPE or TAP the glowing gold tile to reposition!")
	else:
		tut_step = TutStep.NONE
		tutorial_step_changed.emit(TutStep.NONE, "", "")
	_update_hero_position_immediate()
	if not manual_camera_enabled:
		update_camera_framing()
	if hero_sprite:
		hero_sprite.play("idle")
	SoundManager.start_battle_bgm()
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

func _intro_hide_card() -> void:
	_ensure_intro_dir()._intro_hide_card()

func _apply_intro_camera() -> void:
	_ensure_intro_dir()._apply_intro_camera()

func skip_intro() -> void:
	_ensure_intro_dir().skip_intro()

func play_intro() -> void:
	_ensure_intro_dir().play_intro()

func _update_ult_backdrop_visual(delta: float) -> void:
	_ensure_backdrop_bdr()._update_ult_backdrop_visual(delta)

func _process(delta: float) -> void:
	_update_ult_backdrop_visual(delta)
	if intro_active:
		_apply_intro_camera()
		return
	if not is_battle_active and not is_hit_stop_active and not is_equal_approx(Engine.time_scale, 1.0):
		Engine.time_scale = 1.0   # leave the battle speed setting behind when the fight is over
	if think_mode and is_battle_active and not is_paused:
		think_left -= delta / maxf(Engine.time_scale, 0.05)   # real seconds, not slowed game seconds
		if think_left <= 0.0:
			think_left = 0.0
			think_mode = false
			think_time_over.emit()
	if not is_battle_active or is_paused:
		_clear_tut_slowmo()
		return
	
	# Performance & cooldown timers
	battle_elapsed_time += delta
	if not bool(current_config.get("no_chips", false)):
		var compute_mult := Global.get_total_compute_mult() if Global.has_method("get_total_compute_mult") else ((1.0 + 0.15 * float(Global.compute_boost_count)) * Global.get_sync_compute_mult())
		if not bool(current_config.get("is_tutorial", false)):
			compute_mult *= NetHubBuffService.get_battle_compute_rate_mult()
			compute_mult *= (1.0 + float(TokenEconomyService.get_equipped_perk_totals().get("compute_rate", 0.0)))
		compute_pct = minf(100.0, compute_pct + delta * BattleTuning.get_f("compute_rate") * compute_mult * 100.0)
	guard_cooldown_timer = maxf(0.0, guard_cooldown_timer - delta)
	hero_grace_block_timer = maxf(0.0, hero_grace_block_timer - delta)
	if hero_iframe_timer > 0.0:
		hero_iframe_timer = maxf(0.0, hero_iframe_timer - delta)
		if is_instance_valid(hero_sprite):
			var blink_on: bool = (int(hero_iframe_timer * 18.0) % 2) == 0
			hero_sprite.modulate.a = 0.48 if (hero_iframe_timer > 0.0 and blink_on) else 1.0
	elif is_instance_valid(hero_sprite) and hero_sprite.modulate.a < 0.99:
		hero_sprite.modulate.a = 1.0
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
	
	# Hit-based Charge Gauge visuals (fills from basic attack hits, enemy hits, and parries — not passive waiting)
	var is_fully_charged: bool = (charge_gauge >= CHARGE_GAUGE_MAX)
	if is_charging_buster:
		if is_fully_charged:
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
				if is_fully_charged:
					var p = sin(Time.get_ticks_msec() * 0.025) * 0.25 + 1.25
					r_mat.emission = Color(1.3 * p, 1.1 * p, 0.25)
					r_mat.emission_energy_multiplier = 4.2
					ring.scale = Vector3.ONE * (1.1 + sin(Time.get_ticks_msec() * 0.03) * 0.15)
				else:
					var pct = get_charge_pct()
					r_mat.emission = Color(0.2 + pct * 0.8, 0.85 + pct * 0.2, 1.0)
					r_mat.emission_energy_multiplier = 1.6 + pct * 1.8
					ring.scale = Vector3.ONE * (0.8 + pct * 0.3)
	else:
		if is_instance_valid(hero_sprite) and not hero_shield_active:
			if is_fully_charged:
				var gp = sin(Time.get_ticks_msec() * 0.015) * 0.14 + 1.16
				hero_sprite.modulate = Color(gp * 1.08, gp * 1.02, 0.86)
			elif hero_sprite.modulate != Color.WHITE:
				hero_sprite.modulate = Color.WHITE
	
	if is_fully_charged and not _charge_ready_notified:
		_charge_ready_notified = true
		_vibrate_charge_ready()
		if _tut_shield and tut_step == TutStep.CHARGE_FINISH:
			_emit_tut_charge_step()
		SoundManager.play_ult_ready()
	
	# Hold-to-Auto-Fire: continuously fire basic shots while Shoot is held (pauses cleanly when Ultimate hits 100%!)
	if _buster_held and not think_mode and not _ult_ready_on_press:
		if charge_gauge < CHARGE_GAUGE_MAX and buster_cooldown_timer <= 0.0:
			_fire_active_buster(false)
			buster_cooldown_timer = BUSTER_AUTOFIRE_INTERVAL

	# Update active projectiles
	_update_projectiles(delta)

	# Calm Think Mode freezes enemy attacks, timers, and telegraphs completely while reading cards
	if not think_mode:
		_update_telegraphs(delta)
		_update_enemies_ai(delta)
	
	# Update 3D lock-on reticle & dynamic panel glows
	_update_lock_on_reticle(delta)
	_update_panel_visuals(delta)
	_update_tactical_tiles(delta)
	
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
			camera.rotation_degrees = base_cam_rot + zoom_offset_rot + shake_rot
			camera.fov = clampf(_eff_camera_fov + zoom_offset_fov, 25.0, 88.0)

func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)

# --- CYBERSPACE BACKDROP & PARTICLES ---
func _build_cyberspace_backdrop() -> void:
	_ensure_backdrop_bdr()._build_cyberspace_backdrop()

func update_background(wave_idx: int) -> void:
	_ensure_backdrop_bdr().update_background(wave_idx)

func set_backdrop_texture(tex: Texture2D) -> void:
	_ensure_backdrop_bdr().set_backdrop_texture(tex)

func _update_backdrop_transform() -> void:
	_ensure_backdrop_bdr()._update_backdrop_transform()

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

var _grid_tiles: ArenaGridTiles = null

func _ensure_grid_tiles() -> ArenaGridTiles:
	if _grid_tiles == null:
		_grid_tiles = ArenaGridTiles.new(self)
	return _grid_tiles

# --- 3D MEGA MAN STAR FORCE GRID PANEL GENERATION ---
func _build_3d_grid_panels() -> void:
	_ensure_grid_tiles().build_3d_grid_panels()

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
	_ensure_grid_tiles().set_panel_state(r, c, state)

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
	_ensure_grid_tiles().update_panel_visuals(delta)

func _update_tactical_tiles(delta: float) -> void:
	_ensure_grid_tiles().update_tactical_tiles(delta)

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

func get_tile_viewport_rect(r: int, c: int) -> Rect2:
	if camera == null:
		return Rect2()
	var center: Vector3 = grid_to_world_3d(r, c)
	var hx: float = TILE_SPACING_X * 0.46
	var hz: float = TILE_SPACING_Z * 0.46
	var corners := [
		camera.unproject_position(center + Vector3(-hx, 0.0, -hz)),
		camera.unproject_position(center + Vector3(hx, 0.0, -hz)),
		camera.unproject_position(center + Vector3(-hx, 0.0, hz)),
		camera.unproject_position(center + Vector3(hx, 0.0, hz)),
	]
	var min_pt := Vector2(corners[0].x, corners[0].y)
	var max_pt := min_pt
	for pt in corners:
		min_pt.x = minf(min_pt.x, pt.x)
		min_pt.y = minf(min_pt.y, pt.y)
		max_pt.x = maxf(max_pt.x, pt.x)
		max_pt.y = maxf(max_pt.y, pt.y)
	var rect := Rect2(min_pt, max_pt - min_pt)
	if rect.size.x < 72.0 or rect.size.y < 56.0:
		var c_pt := rect.get_center()
		var sz := Vector2(maxf(rect.size.x, 72.0), maxf(rect.size.y, 56.0))
		rect = Rect2(c_pt - sz * 0.5, sz)
	return rect

func highlight_tutorial_tile(r: int, c: int) -> void:
	_clear_tut_move_highlight()
	_tut_move_target = Vector2i(r, c)

func clear_tutorial_tile() -> void:
	_clear_tut_move_highlight()

func set_tutorial_keep_alive(val: bool) -> void:
	_tut_keep_alive = val

func get_first_alive_enemy_col() -> int:
	for e in enemies:
		if bool(e.get("alive", false)):
			return int(e.get("col", -1))
	return -1

func nudge_tutorial_enemy_attack(delay_sec: float = 0.25) -> void:
	for e in enemies:
		if bool(e.get("alive", false)):
			e["fire_timer"] = minf(float(e.get("fire_timer", 1.0)), delay_sec)
			break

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
	
	if lanes > 4:
		eff_fov = camera_fov + (lanes - 4) * 3.5
		eff_dist = camera_distance + (lanes - 4) * 0.85
	elif lanes < 4:
		eff_dist = maxf(8.6, camera_distance - (4 - lanes) * 1.1)
	if rows > 6:
		eff_dist = eff_dist + (rows - 6) * 0.85
		eff_tz = camera_target_z + (rows - 6) * 0.20
		eff_ty = camera_target_y + (rows - 6) * 0.12
	
	_eff_camera_fov = eff_fov
	camera.fov = _eff_camera_fov
	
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
	var hero_tracking_x: float = col_delta * TILE_SPACING_X * 0.26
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
		camera.fov = _eff_camera_fov
	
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
	camera_pitch = 24.5
	camera_distance = 11.4
	camera_target_y = 1.15
	camera_target_z = 0.25
	camera_fov = 64.0
	_apply_camera_config()
	manual_cam_pos = initial_cam_pos
	manual_cam_rot = initial_cam_rot
	manual_cam_fov = camera_fov

# --- JUICY 3D COMBAT VISUALS ---
## Keep a world-space label inside the screen sides (so "QUICKSHOT" is not cut to "JICKSHOT").
func _clamp_label_x(pos: Vector3, text_len: int, font_px: int, pixel_size: float = 0.005, max_scale: float = 1.0, drift: float = 0.0) -> Vector3:
	return _ensure_vfx()._clamp_label_x(pos, text_len, font_px, pixel_size, max_scale, drift)

func _scale_enemy_hp_labels() -> void:
	_ensure_vfx()._scale_enemy_hp_labels()

func _layout_enemy_labels() -> void:
	_ensure_vfx()._layout_enemy_labels()

func spawn_floating_text(pos: Vector3, text: String, color: Color, is_crit: bool = false) -> void:
	_ensure_vfx().spawn_floating_text(pos, text, color, is_crit)

func _spawn_tile_step_ring(row: int, col: int, color: Color) -> void:
	_ensure_vfx()._spawn_tile_step_ring(row, col, color)

func _spawn_muzzle_flash(row: int, col: int, is_charged: bool) -> void:
	_ensure_vfx()._spawn_muzzle_flash(row, col, is_charged)

func _spawn_death_voxels(pos: Vector3, color: Color) -> void:
	_ensure_vfx()._spawn_death_voxels(pos, color)

func _spawn_heal_vfx(row: int, col: int) -> void:
	_ensure_vfx()._spawn_heal_vfx(row, col)

func spawn_impact_sparks(pos: Vector3, color: Color = Color(1.0, 0.85, 0.35), count: int = 16) -> void:
	_ensure_vfx().spawn_impact_sparks(pos, color, count)

func _spawn_parry_shockwave(pos: Vector3) -> void:
	_ensure_vfx()._spawn_parry_shockwave(pos)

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
		frames = Global.get_character_battle_frames()
		print("[Arena] predefined hero frames loaded: %s" % Global.get_character_id())
	if frames != null and frames.has_animation("idle"):
		var f0: Texture2D = frames.get_frame_texture("idle", 0) if frames.get_frame_count("idle") > 0 else null
		var m := _fit_sprite_metrics(f0, HERO_TARGET_HEIGHT)
		spr.pixel_size = float(m["px"])
		spr.offset = Vector2(0.0, float(m["offset_y"]))
		spr.sprite_frames = frames
		hero_stack_y = float(m["stack_y"])
	else:
		if hero_model_mode == "custom":
			push_warning("Custom hero frames failed, using IRIS model")
		spr.pixel_size = 0.032
		spr.offset = Vector2.ZERO
		spr.sprite_frames = _get_iris_sprite_frames()
		hero_stack_y = 1.58
	_hero_look_key = hero_model_mode + "|" + Global.get_character_id()

## Rebuilds the hero only when the selected character or model mode changed (cheap check). Use force to rebuild anyway.
func refresh_hero_model(force: bool = false) -> void:
	var key := hero_model_mode + "|" + Global.get_character_id()
	if not force and key == _hero_look_key and is_instance_valid(hero_sprite):
		return
	_spawn_hero_billboard()

## Debug switch: "custom" (selected predefined agent) or "iris" (fixed IRIS model).
## Debug: cycle to a random predefined character and return a one-line report.
func debug_random_look() -> String:
	var ids := AgentRoster.get_ids()
	if not ids.is_empty():
		Global.set_character_id(ids.pick_random())
	hero_model_mode = "custom"
	refresh_hero_model(true)
	return "AGENT %s  mem %.0f MB" % [Global.get_character_id(), OS.get_static_memory_usage() / 1048576.0]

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
	hero_prompt_stack.position = Vector3(-0.10, hero_stack_y + 0.14, 0.08)
	hero_prompt_stack.scale = Vector3(0.78, 0.78, 0.78)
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
	
	var is_ready = (compute_pct >= 100.0) and (prompt_lock_timer <= 0.0)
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
	var dr: int = target_r - hero_row
	var dc: int = target_c - hero_col
	if dr == 0 and dc == 0:
		return
	# Consistent 1-tile orthogonal movement: never teleport diagonally or skip hazards
	if absi(dc) >= absi(dr) and dc != 0:
		step_hero(0, 1 if dc > 0 else -1)
	elif dr != 0:
		step_hero(1 if dr > 0 else -1, 0)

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
	# Irene Grid Trait: dodging out of an active <=0.45s telegraph fires a free Snap-Shot.
	var old_tkey: String = "%d_%d" % [old_row, old_col]
	if _is_irene() and active_telegraphs.has(old_tkey) and float(active_telegraphs[old_tkey].get("time", 9.0)) <= 0.45:
		var snap_dmg: int = 12 + _buster_tier() * 2
		spawn_3d_buster_projectile(nr, nc, snap_dmg, false, false, false, "Snap-Shot", "Disrupt", false, 0.0, 4.0)
		SoundManager.play_sfx("shoot", 1.32, -1.0)
		spawn_floating_text(grid_to_world_3d(nr, nc) + Vector3(0.0, 1.50, 0.0), "★ SNAP-SHOT!", Color(1.0, 0.72, 0.25), true)
	_last_step_dir = Vector2i(clampi(d_row, -1, 1), clampi(d_col, -1, 1))
	hero_row = nr
	hero_col = nc
	battle_moves_count += 1
	if _tut_shield and tut_step == TutStep.MOVE:
		_clear_tut_move_highlight()
		tut_step = TutStep.PARRY
		spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.05, 0.0), "✓ MOVE CLEAR!", Color(1.0, 0.90, 0.30), true)
		tutorial_step_changed.emit(TutStep.PARRY, "STEP 2/3 · PARRY", "Wait for the GREEN flash, then tap PARRY to break the shield!")
	is_hero_moving = true
	SoundManager.play_select()
	_vibrate(10, 0.4)
	if old_row < panel_nodes.size() and old_col < panel_nodes[old_row].size():
		if str(panel_nodes[old_row][old_col].get("state", "normal")) == "cracked":
			set_panel_state(old_row, old_col, "broken")
			spawn_impact_sparks(grid_to_world_3d(old_row, old_col) + Vector3(0.0, 0.2, 0.0), Color(1.0, 0.72, 0.2), 10)
	
	# Irene Grid Trait: Run-and-Gun (25% faster step within 0.9s of firing).
	var irene_fast: bool = _is_irene() and _irene_last_shot_ms > 0 and (Time.get_ticks_msec() - _irene_last_shot_ms) <= 900
	# Tactile Panel bounce ripple + Cyber step ring
	_spawn_tile_step_ring(hero_row, hero_col, Color(1.0, 0.72, 0.25) if irene_fast else Color(0.25, 0.9, 1.0))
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
	var step_time: float = BattleTuning.get_f("hero_move_time") * (0.75 if irene_fast else 1.0)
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
			elif land_st == "lava":
				var h_pos = grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 0.95, 0.0)
				if hero_shield_active:
					SoundManager.play_barrier()
					spawn_floating_text(h_pos, "BLOCKED!", Color(0.2, 0.9, 1.0))
				else:
					_damage_hero(18)
					spawn_impact_sparks(h_pos, Color(1.0, 0.45, 0.1), 18)
					spawn_floating_text(h_pos, "▲ LAVA! -18", Color(1.0, 0.45, 0.12), true)
				set_panel_state(landed_row, landed_col, "normal")
			elif land_st == "poison":
				spawn_floating_text(grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 0.95, 0.0), "⊗ TOXIC TILE!", Color(0.45, 1.0, 0.35))
			elif land_st == "ice":
				if _is_rook() and (hero_shield_active or hero_barrier_timer > 0.0 or guard_cooldown_timer > 0.0):
					spawn_floating_text(grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 0.95, 0.0), "◇ ANCHORED!", Color(0.35, 0.95, 0.88))
				else:
					var slide_r: int = int(landed_row) + _last_step_dir.x
					var slide_c: int = int(landed_col) + _last_step_dir.y
					if _last_step_dir != Vector2i.ZERO and slide_r >= 0 and slide_r <= player_max_row and slide_c >= 0 and slide_c < lanes and is_panel_walkable(slide_r, slide_c):
						spawn_floating_text(grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 0.95, 0.0), "◇ SLIP!", Color(0.6, 0.95, 1.0))
						step_hero(_last_step_dir.x, _last_step_dir.y)
						return
			elif land_st == "high":
				spawn_floating_text(grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 1.0, 0.0), "HIGH GROUND: +30% DMG, +25% TAKEN", Color(0.8, 0.65, 1.0), true)
			elif land_st == "cover":
				spawn_floating_text(grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 1.0, 0.0), "COVER: -40% TAKEN, -25% DMG", Color(0.55, 0.9, 1.0), true)
			elif land_st == "heal":
				Global.heal_hp(10)
				_spawn_heal_vfx(landed_row, landed_col)
				player_hit.emit(0, Global.hp)
			elif land_st == "overclock":
				SoundManager.play_tile_pickup()
				spawn_floating_text(grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 1.0, 0.0), "⚡ OVERCLOCK: +30% DMG!", Color(1.0, 0.88, 0.22), true)
			elif land_st == "shield_node":
				SoundManager.play_tile_pickup()
				spawn_floating_text(grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 1.0, 0.0), "◇ SHIELD READY!", Color(0.32, 0.95, 1.0), true)
			elif land_st == "data_drop":
				set_panel_state(landed_row, landed_col, "normal")
				add_charge(25.0)
				compute_pct = minf(100.0, compute_pct + 20.0)
				SoundManager.play_tile_pickup()
				_spawn_tile_step_ring(landed_row, landed_col, Color(0.35, 1.0, 0.72))
				spawn_floating_text(grid_to_world_3d(landed_row, landed_col) + Vector3(0.0, 1.05, 0.0), "◈ +25% CHG  +20% CMP!", Color(0.40, 1.0, 0.75), true)
				passive_triggered.emit("◈ DATA DROP: +25% CHARGE & +20% COMPUTE!", Color(0.40, 1.0, 0.75))
		if queued_hero_move != Vector2i.ZERO and is_battle_active and not is_paused:
			var next_m = queued_hero_move
			queued_hero_move = queued_hero_move2
			queued_hero_move2 = Vector2i.ZERO
			step_hero(next_m.x, next_m.y)
	)

# --- BUSTER ATTACKS ---
func start_charging_buster() -> void:
	if intro_active or not is_battle_active or is_paused:
		return
	# Intentional 1-tap Ultimate when Charge hits 100%
	if charge_gauge >= CHARGE_GAUGE_MAX:
		_buster_held = false
		_ult_ready_on_press = true
		is_charging_buster = false
		if is_instance_valid(hero_charge_aura):
			hero_charge_aura.queue_free()
			hero_charge_aura = null
		_fire_active_buster(true)
		return
	# Hold-to-Auto-Fire: shoot immediately on press and repeat while held
	_ult_ready_on_press = false
	_buster_held = true
	is_charging_buster = false
	if is_instance_valid(hero_charge_aura):
		hero_charge_aura.queue_free()
		hero_charge_aura = null
	if buster_cooldown_timer <= 0.0:
		_fire_active_buster(false)
		buster_cooldown_timer = BUSTER_FIRE_COOLDOWN

func release_buster() -> void:
	_buster_held = false
	_ult_ready_on_press = false
	is_charging_buster = false
	buster_charge_timer = 0.0
	if is_instance_valid(hero_charge_aura):
		hero_charge_aura.queue_free()
		hero_charge_aura = null

func _fire_active_buster(is_charged: bool) -> void:
	if not is_battle_active or intro_active:
		return
	buster_cooldown_timer = BUSTER_FIRE_COOLDOWN
	if is_charged:
		charge_gauge = 0.0
		auto_charge_timer = 0.0
		_charge_ready_notified = false
	
	if _is_irene():
		if is_charged:
			_fire_irene_gunblazed()
		else:
			_fire_irene_quickshot()
		return
	if _is_rook():
		if is_charged:
			_fire_rook_bulwark_sweep()
		else:
			_fire_rook_anchor_shot()
		return
	if _is_sera():
		if is_charged:
			_fire_sera_checkmate()
		else:
			_fire_sera_tactical_mark()
		return
	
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
	
	var tier: int = _buster_tier()
	var dmg = (48 + tier * 5) if is_charged else (4 + tier * 2)
	var c_gain: float = 0.0 if is_charged else CHARGE_GAIN_BASIC_HIT
	spawn_3d_buster_projectile(hero_row, hero_col, dmg, is_charged, false, false, "Charged Buster" if is_charged else "", "", false, 0.0, c_gain)
	if is_charged:
		add_trauma(0.25)
		_vibrate(32)
		SoundManager.play_charged()
	else:
		_vibrate(12)
		SoundManager.play_shoot()

## Irene standard attack: Quickshot — 4-burst fire with minimal chip damage (builds Charge fast).
func _fire_irene_quickshot() -> void:
	_ensure_kits()._fire_irene_quickshot()

func _fire_irene_gunblazed() -> void:
	_ensure_kits()._fire_irene_gunblazed()

func _fire_sera_tactical_mark() -> void:
	_ensure_kits()._fire_sera_tactical_mark()

func _fire_sera_checkmate() -> void:
	_ensure_kits()._fire_sera_checkmate()

func _trigger_sera_parry_mastermind() -> void:
	_ensure_kits()._trigger_sera_parry_mastermind()

func spawn_3d_buster_projectile(row: int, col: int, damage: int, is_charged: bool, is_prompt: bool = false, is_spread: bool = false, prompt_name: String = "", prompt_tag: String = "", is_combo: bool = false, crit_chance: float = 0.0, charge_gain: float = 0.0, pierce_override: int = -1, extra: Dictionary = {}) -> void:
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
		core_mesh.mesh = PoolManager.get_shared_mesh(&"proj_charge_sph", func():
			var sph := SphereMesh.new()
			sph.radius = 0.55
			sph.height = 1.10
			return sph
		)
		mat.emission = Color(1.0, 0.85, 0.15)
		mat.emission_energy_multiplier = 4.5
		
		var ring = MeshInstance3D.new()
		ring.mesh = PoolManager.get_shared_mesh(&"proj_charge_ring", func():
			var t_mesh := TorusMesh.new()
			t_mesh.inner_radius = 0.65
			t_mesh.outer_radius = 0.80
			return t_mesh
		)
		var r_mat = StandardMaterial3D.new()
		r_mat.emission_enabled = true
		r_mat.emission = Color(1.0, 0.9, 0.3)
		r_mat.emission_energy_multiplier = 3.5
		ring.material_override = r_mat
		ring.rotation_degrees.x = 90
		proj_node.add_child(ring)
	elif is_spread:
		core_mesh.mesh = PoolManager.get_shared_mesh(&"proj_spread_sph", func():
			var sph := SphereMesh.new()
			sph.radius = 0.42
			sph.height = 0.84
			return sph
		)
		mat.emission = Color(1.0, 0.35, 0.85)
		mat.emission_energy_multiplier = 4.0
	else:
		core_mesh.mesh = PoolManager.get_shared_mesh(&"proj_bolt_box", func():
			var box := BoxMesh.new()
			box.size = Vector3(0.35, 0.35, 1.10)
			return box
		)
		mat.emission = TokenEconomyService.get_active_buster_trail_color(Color(0.1, 0.95, 1.0))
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
		"crit_chance": minf(0.05, crit_chance),
		"charge_gain": charge_gain,
		"pierce_override": pierce_override,
		"crack_panel": bool(extra.get("crack_panel", false)),
		"break_armor": bool(extra.get("break_armor", false)),
		"bonus_break": float(extra.get("bonus_break", 0.0)),
		"apply_primer": str(extra.get("apply_primer", "")),
		"stun_sec": float(extra.get("stun_sec", 0.0)),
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
			if is_instance_valid(e.get("sprite", null)):
				e_world_z = maxf(e_world_z, e["sprite"].position.z)
			if p["mesh"].position.z <= (e_world_z + 0.65):
				p["hit_indices"].append(e["index"])
				var pname = str(p.get("prompt_name", ""))
				var ptag = str(p.get("prompt_tag", ""))
				var pcombo = bool(p.get("is_combo", false))
				var can_ctr = bool(p.get("is_charged", false) or p.get("is_prompt", false))
				_cur_hit_charged = bool(p.get("is_charged", false))
				_cur_hit_crit_chance = float(p.get("crit_chance", 0.0))
				_cur_hit_charge_gain = float(p.get("charge_gain", 0.0))
				_damage_enemy(e["index"], p["damage"], pname, ptag, pcombo, can_ctr)
				if bool(p.get("crack_panel", false)):
					crack_panel(int(e["row"]), int(e["col"]))
				if bool(p.get("break_armor", false)) and bool(e.get("armor", false)):
					e["armor"] = false
					_update_enemy_status_label(e)
				var b_brk: float = float(p.get("bonus_break", 0.0))
				if b_brk > 0.0 and e["alive"]:
					_add_enemy_break(e, b_brk, grid_to_world_3d(int(e["row"]), int(e["col"])) + Vector3(0.0, 1.35, 0.0))
				var p_stun: float = float(p.get("stun_sec", 0.0))
				if p_stun > 0.0 and e["alive"]:
					e["frozen_timer"] = maxf(float(e.get("frozen_timer", 0.0)), p_stun)
				_cur_hit_charged = false
				_cur_hit_crit_chance = 0.0
				_cur_hit_charge_gain = 0.0
				
				# Spread splash damage
				if p.get("is_spread", false):
					var spl_primer: String = str(p.get("apply_primer", ""))
					for other_e in enemies:
						if other_e["alive"] and other_e["index"] != e["index"]:
							if abs(other_e["col"] - p["col"]) == 1 or abs(other_e["row"] - e["row"]) == 1:
								_damage_enemy(other_e["index"], p["damage"], pname, spl_primer if spl_primer != "" else ptag, pcombo, can_ctr)
								if b_brk > 0.0 and other_e["alive"]:
									_add_enemy_break(other_e, b_brk, grid_to_world_3d(int(other_e["row"]), int(other_e["col"])) + Vector3(0.0, 1.35, 0.0))
					var splash_pos = grid_to_world_3d(e["row"], e["col"])
					splash_pos.y += 1.10
					spawn_impact_sparks(splash_pos, Color(1.0, 0.4, 0.85), 22)
				
				var po: int = int(p.get("pierce_override", -1))
				var should_pierce: bool = (po == 1) or (po == -1 and p["is_charged"] and BattleTuning.get_b("charged_pierce"))
				if not should_pierce:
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
	_ensure_vfx().spawn_prompt_callout_3d(prompt_name, prompt_tag, dmg, combo_title)

func spawn_prompt_hit_3d(pos: Vector3, prompt_name: String, prompt_tag: String, damage: int, is_combo: bool = false) -> void:
	_ensure_vfx().spawn_prompt_hit_3d(pos, prompt_name, prompt_tag, damage, is_combo)

func spawn_prompt_miss_3d(pos: Vector3, prompt_name: String) -> void:
	_ensure_vfx().spawn_prompt_miss_3d(pos, prompt_name)

# --- PROMPT CHIP CASTING ---
func cast_prompt(prompt_id: String) -> bool:
	if intro_active:
		return false
	if not is_battle_active or is_paused:
		return false
	var req_cost: float = PromptData.get_compute_cost(prompt_id)
	if compute_pct < req_cost:
		return false
	var p_lower = prompt_id.to_lower()
	if prompt_lock_timer > 0.0 and not ("restore" in p_lower):
		spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.35, 0.0), "LOCKED!", Color(1.0, 0.55, 0.25))
		return false
	if dismissed_debuff_active:
		dismissed_debuff_active = false
		if not ("restore" in p_lower):
			compute_pct = maxf(0.0, compute_pct - req_cost * 0.5)
			SoundManager.play_armor_clang()
			spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.45, 0.0), "◌ DISMISSED! PROMPT FIZZLED!", Color(0.82, 0.58, 1.0), true)
			return true
	
	compute_pct = maxf(0.0, compute_pct - req_cost)
	_dispatch_prompt_effect(prompt_id, false)
	return true

func trigger_pulse_overdrive() -> bool:
	if intro_active or not is_battle_active or is_paused or bool(current_config.get("no_chips", false)):
		return false
	if not Global.consume_compute_charge():
		return false
	compute_pct = 100.0
	prompt_lock_timer = 0.0
	dismissed_debuff_active = false
	prompts_locked_changed.emit(0.0)
	SoundManager.play_advance()
	add_trauma(0.32)
	_vibrate(35, 1.0)
	var h_pos: Vector3 = grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.25, 0.0)
	spawn_impact_sparks(h_pos, Color(0.30, 0.95, 1.0), 22)
	spawn_floating_text(h_pos + Vector3(0.0, 0.35, 0.0), "⚡ PULSE OVERDRIVE! 100% CMP!", Color(1.0, 0.92, 0.25), true)
	passive_triggered.emit("⚡ PULSE OVERDRIVE: 100% COMPUTE & LOCKS CLEARED!", Color(0.30, 0.95, 1.0))
	return true

func has_invaded_turf_in_lane(col: int) -> bool:
	if enemy_min_row < 0 or enemy_min_row >= panel_nodes.size():
		return false
	if col < 0 or col >= panel_nodes[enemy_min_row].size():
		return false
	return str(panel_nodes[enemy_min_row][col].get("state", "normal")) == "invaded"

func knockback_enemy(enemy_idx: int, push_rows: int = 1) -> void:
	if enemy_idx < 0 or enemy_idx >= enemies.size():
		return
	var e: Dictionary = enemies[enemy_idx]
	if not bool(e.get("alive", false)):
		return
	var old_r: int = int(e.get("row", enemy_min_row))
	var old_c: int = int(e.get("col", 0))
	var target_r: int = mini(rows - 1, old_r + push_rows)
	var blocked: bool = (target_r == old_r) or (not is_panel_walkable(target_r, old_c))
	if not blocked:
		for other in enemies:
			if bool(other.get("alive", false)) and int(other.get("index", -1)) != enemy_idx and int(other.get("row", -1)) == target_r and int(other.get("col", -1)) == old_c:
				blocked = true
				break
	if blocked:
		var w_pos: Vector3 = grid_to_world_3d(old_r, old_c) + Vector3(0.0, 1.35, 0.0)
		spawn_impact_sparks(w_pos, Color(1.0, 0.72, 0.25), 14)
		spawn_affinity_callout_3d(w_pos + Vector3(0.0, 0.45, 0.0), "▲ WALL SLAM! +12", Color(1.0, 0.72, 0.25))
		add_trauma(0.25)
		_damage_enemy(enemy_idx, 12, "Wall Slam", "", false, false)
		return
	e["row"] = target_r
	var dst_pos: Vector3 = grid_to_world_3d(target_r, old_c) + Vector3(0.0, 1.35, 0.0)
	var spr: AnimatedSprite3D = e.get("sprite", null) as AnimatedSprite3D
	if is_instance_valid(spr):
		var tw: Tween = create_tween()
		tw.tween_property(spr, "position", dst_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	spawn_floating_text(dst_pos + Vector3(0.0, 0.55, 0.0), "PUSHED!", Color(0.35, 0.95, 1.0))
	if old_r == enemy_min_row and old_r < panel_nodes.size() and old_c < panel_nodes[old_r].size() and str(panel_nodes[old_r][old_c].get("state", "normal")) == "normal":
		set_panel_state(old_r, old_c, "invaded")
		spawn_affinity_callout_3d(grid_to_world_3d(old_r, old_c) + Vector3(0.0, 1.0, 0.0), "⚡ TURF CLAIMED! +20% LANE DMG", Color(0.25, 0.95, 1.0))

func _dispatch_prompt_effect(prompt_id: String, is_recall_echo: bool = false) -> void:
	var p_lower = prompt_id.to_lower()
	var pinfo = PromptData.get_prompt(prompt_id)
	var p_type = pinfo.get("type", "")
	var p_tag = pinfo.get("tag", "Strike")
	var p_name = str(pinfo.get("name", prompt_id))
	var spec: Dictionary = PromptUpgradeService.get_grade_spec(p_name)
	var dmg: int = int(spec.get("dmg", pinfo.get("dmg", pinfo.get("damage", 40))))
	var bonus_ult: float = float(spec.get("bonus_ult_charge", 0.0))
	var bonus_cmp: float = float(spec.get("refund_compute", 0.0))
	var bonus_brk: float = float(spec.get("bonus_break", 0.0))
	var bonus_bar: float = float(spec.get("bonus_barrier_sec", 0.0))
	var do_cleanse: bool = bool(spec.get("cleanse_lock", false))
	var do_armor_brk: bool = bool(spec.get("break_armor", false))
	if not is_recall_echo:
		_battle_prompts_cast.append(str(p_name))
	SoundManager.play_prompt_cast(p_tag, p_type)
	
	if p_type == "":
		if "cannon" in p_lower or "tensor beam" in p_lower: p_type = "cannon"
		elif "done" in p_lower: p_type = "done"
		elif "tick" in p_lower: p_type = "tick"
		elif "breaker" in p_lower: p_type = "breaker"
		elif "recall" in p_lower: p_type = "recall"
		elif "keepsake" in p_lower: p_type = "keepsake"
		elif "streak" in p_lower: p_type = "streak"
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
	
	if not is_recall_echo and p_type != "recall":
		_last_cast_prompt_id = str(p_name)
	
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
		"cannon", "breaker":
			if hero_sprite:
				hero_sprite.play("shoot")
			var po_cb: int = 1 if bool(spec.get("pierce", false)) else 0
			spawn_3d_buster_projectile(hero_row, hero_col, dmg, true, true, false, p_name, p_tag, is_combo, 0.0, 0.0, po_cb, spec)
			SoundManager.play_charged()
		"buster", "tick":
			if hero_sprite:
				hero_sprite.play("shoot")
			spawn_3d_buster_projectile(hero_row, hero_col, dmg, true, true, false, p_name, p_tag, is_combo, 0.0, 0.0, 1, spec)
			if bonus_cmp > 0.0:
				compute_pct = minf(100.0, compute_pct + bonus_cmp)
			SoundManager.play_charged()
		"done":
			var gen: int = _battle_gen
			var windup: float = float(spec.get("windup_sec", 0.65))
			if hero_sprite:
				hero_sprite.play("charge")
			spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.45, 0.0), "CHARGING DONE...", Color(1.0, 0.92, 0.45))
			_battle_timer(windup).timeout.connect(func():
				if gen != _battle_gen or not is_battle_active:
					return
				if hero_sprite:
					hero_sprite.play("shoot")
				spawn_3d_buster_projectile(hero_row, hero_col, dmg, true, true, false, p_name, p_tag, is_combo, 0.0, 0.0, 1, spec)
				SoundManager.play_charged()
				add_trauma(0.32)
			)
		"recall":
			var recall_cmp: float = float(spec.get("refund_compute", 50.0))
			compute_pct = minf(100.0, compute_pct + recall_cmp)
			if bonus_ult > 0.0:
				add_charge(bonus_ult)
			SoundManager.play_advance()
			if not is_recall_echo and _last_cast_prompt_id != "" and _last_cast_prompt_id.to_lower() != "recall":
				var echo_id: String = _last_cast_prompt_id
				spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.55, 0.0), "RECALL -> %s!" % echo_id.to_upper(), Color(0.62, 0.88, 1.0))
				_dispatch_prompt_effect(echo_id, true)
			else:
				spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.55, 0.0), "RECALL: +%d%% CMP!" % int(recall_cmp), Color(0.62, 0.88, 1.0))
				_restore_camera_from_zoom()
		"keepsake":
			_keepsake_active = true
			if bonus_cmp > 0.0:
				compute_pct = minf(100.0, compute_pct + bonus_cmp)
			if bonus_ult > 0.0:
				add_charge(bonus_ult)
			SoundManager.play_advance()
			spawn_impact_sparks(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.85, 0.25), 18)
			spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.55, 0.0), "★ 2× TOKENS ACTIVE!", Color(1.0, 0.85, 0.25))
			_restore_camera_from_zoom()
		"streak":
			var per_hit: int = int(spec.get("streak_per_hit", 10))
			var min_dmg: int = int(spec.get("streak_min", 20))
			var streak_dmg: int = int(round(float(maxi(min_dmg, _battle_combo_streak * per_hit)) * combo_res["mult"]))
			var target_e: Dictionary = {}
			for e in enemies:
				if e["alive"] and int(e["col"]) == hero_col:
					target_e = e
					break
			if target_e.is_empty():
				for e in enemies:
					if e["alive"]:
						target_e = e
						break
			if not target_e.is_empty():
				if hero_sprite:
					hero_sprite.play("shoot")
				SoundManager.play_charged()
				if do_armor_brk and bool(target_e.get("armor", false)):
					target_e["armor"] = false
					_update_enemy_status_label(target_e)
				spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.55, 0.0), "STREAK ×%d!" % maxi(1, _battle_combo_streak), Color(1.0, 0.55, 0.24))
				_damage_enemy(int(target_e["index"]), streak_dmg, p_name, p_tag, is_combo, true)
			else:
				_restore_camera_from_zoom()
		"quickshot":
			if hero_sprite:
				hero_sprite.play("shoot")
			var n_shots: int = int(spec.get("shots", 3))
			var shot_dmg: int = int(round((float(dmg) / float(maxi(1, n_shots))) * combo_res["mult"]))
			if bonus_ult > 0.0:
				add_charge(bonus_ult)
			for shot_i in range(n_shots):
				_battle_timer(shot_i * 0.085).timeout.connect(func():
					if is_battle_active:
						spawn_3d_buster_projectile(hero_row, hero_col, shot_dmg, false, true, false, p_name, p_tag, is_combo and shot_i == 0)
						SoundManager.play_shoot()
				)
		"spread":
			if hero_sprite:
				hero_sprite.play("shoot")
			spawn_3d_buster_projectile(hero_row, hero_col, dmg, false, true, true, p_name, p_tag, is_combo, 0.0, 0.0, -1, spec)
			SoundManager.play_charged()
		"sword":
			if hero_sprite:
				hero_sprite.play("sword")
			_execute_sword_slash(hero_row + 1, hero_col, dmg, true, p_name, p_tag, is_combo, false, int(spec.get("cleave_depth", 1)), do_armor_brk)
		"lantern":
			if hero_sprite:
				hero_sprite.play("shoot")
			SoundManager.play_charged()
			var rev_sec: float = float(spec.get("reveal_sec", 4.0))
			var hit_l := false
			for e in enemies:
				if e["alive"]:
					e["reveal_timer"] = rev_sec
					e["cloak_timer"] = 0.0
					if do_armor_brk and bool(e.get("armor", false)):
						e["armor"] = false
					_set_enemy_cloak_visual(e, false)
					_update_enemy_status_label(e)
					_damage_enemy(e["index"], dmg, p_name, p_tag, is_combo, true)
					if bonus_brk > 0.0 and e["alive"]:
						_add_enemy_break(e, bonus_brk, grid_to_world_3d(int(e["row"]), int(e["col"])) + Vector3(0.0, 1.35, 0.0))
					hit_l = true
			if not hit_l:
				_restore_camera_from_zoom()
		"clearout":
			if hero_sprite:
				hero_sprite.play("shoot")
			SoundManager.play_charged()
			var co_stun: float = float(spec.get("stun_sec", 0.0))
			var hit_c := false
			for e in enemies:
				if e["alive"]:
					_damage_enemy(e["index"], dmg, p_name, p_tag, is_combo, true)
					if bonus_brk > 0.0 and e["alive"]:
						_add_enemy_break(e, bonus_brk, grid_to_world_3d(int(e["row"]), int(e["col"])) + Vector3(0.0, 1.35, 0.0))
					if co_stun > 0.0 and e["alive"]:
						e["frozen_timer"] = maxf(float(e.get("frozen_timer", 0.0)), co_stun)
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
				if do_armor_brk and bool(best_e.get("armor", false)):
					best_e["armor"] = false
					_update_enemy_status_label(best_e)
				if bonus_ult > 0.0:
					add_charge(bonus_ult)
				_damage_enemy(best_e["index"], dmg, p_name, p_tag, is_combo, true)
			else:
				_restore_camera_from_zoom()
		"heal":
			Global.heal_hp(dmg)
			if do_cleanse and prompt_lock_timer > 0.0:
				prompt_lock_timer = 0.0
				prompts_locked_changed.emit(0.0)
			if bonus_bar > 0.0:
				_activate_barrier(bonus_bar)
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
			if bonus_bar > 0.0:
				_activate_barrier(bonus_bar)
			_spawn_heal_vfx(hero_row, hero_col)
			player_hit.emit(0, Global.hp)
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"dawn":
			Global.heal_hp(dmg)
			clear_traps(false)
			if do_cleanse and prompt_lock_timer > 0.0:
				prompt_lock_timer = 0.0
				prompts_locked_changed.emit(0.0)
			if bonus_bar > 0.0:
				_activate_barrier(bonus_bar)
			_spawn_heal_vfx(hero_row, hero_col)
			player_hit.emit(0, Global.hp)
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"defense":
			_activate_barrier(float(spec.get("shield_sec", 3.5)))
			if bonus_cmp > 0.0:
				compute_pct = minf(100.0, compute_pct + bonus_cmp)
			if bonus_ult > 0.0:
				add_charge(bonus_ult)
			SoundManager.play_barrier()
			_restore_camera_from_zoom()
		"freeze":
			var freeze_dur: float = float(spec.get("stun_sec", 4.0 if ("lullaby" in p_lower) else 2.5))
			_freeze_all_enemies(freeze_dur)
			if bonus_brk > 0.0:
				for e in enemies:
					if e["alive"]:
						_add_enemy_break(e, bonus_brk, grid_to_world_3d(int(e["row"]), int(e["col"])) + Vector3(0.0, 1.35, 0.0))
			if bonus_cmp > 0.0:
				compute_pct = minf(100.0, compute_pct + bonus_cmp)
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"jump":
			_execute_latent_warp()
			if bonus_bar > 0.0:
				_activate_barrier(bonus_bar)
			if bonus_ult > 0.0:
				add_charge(bonus_ult)
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"bomb":
			_execute_adversarial_bomb(dmg, p_name, p_tag, is_combo, bool(spec.get("crack_panel", false)), bonus_brk)
		_:
			spawn_3d_buster_projectile(hero_row, hero_col, dmg, false, true, false, p_name, p_tag, is_combo)

func cast_program_advance(pa_data: Dictionary) -> bool:
	if intro_active:
		return false
	if not is_battle_active or is_paused or compute_pct < 100.0 or pa_data.is_empty():
		return false
	if prompt_lock_timer > 0.0:
		spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.35, 0.0), "LOCKED!", Color(1.0, 0.55, 0.25))
		return false
	
	compute_pct = maxf(0.0, compute_pct - 100.0)
	var pa_id := str(pa_data.get("id", ""))
	var pa_title := str(pa_data.get("title", "ADVANCE"))
	var pa_tag := str(pa_data.get("tag", "Strike"))
	var pa_dmg := int(pa_data.get("dmg", 200))
	var pa_col: Color = pa_data.get("color", Color(1.0, 0.85, 0.2))
	
	is_prompt_active = true
	active_prompt_name = pa_title
	_battle_style_events += 1
	program_advance_triggered.emit(pa_title)
	SoundManager.play_pa_cast()
	add_trauma(0.65)
	_vibrate(28, 0.9)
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
			Global.heal_hp(int(round(float(ModService.get_battle_max_hp()) * 0.50)))
			_spawn_heal_vfx(hero_row, hero_col)
			player_hit.emit(0, Global.hp)
			_activate_barrier(3.5)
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

func _execute_adversarial_bomb(dmg: int, prompt_name: String = "", prompt_tag: String = "", is_combo: bool = false, do_crack: bool = false, bonus_break: float = 0.0) -> void:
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
	
	var target_r: int = 4
	var target_c: int = hero_col
	var weakest_hp: int = 999999999
	for e in enemies:
		if e["alive"] and int(e["hp"]) < weakest_hp:
			weakest_hp = int(e["hp"])
			target_r = int(e["row"])
			target_c = int(e["col"])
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
				if do_crack:
					crack_panel(int(e["row"]), int(e["col"]))
				_damage_enemy(e["index"], dmg, prompt_name, prompt_tag, is_combo)
				if bonus_break > 0.0 and e["alive"]:
					_add_enemy_break(e, bonus_break, grid_to_world_3d(int(e["row"]), int(e["col"])) + Vector3(0.0, 1.35, 0.0))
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
		var rule: Dictionary = PromptData.evaluate_combo(last_chip_tag, cur_tag)
		if not rule.is_empty():
			result["mult"] = float(rule.get("mult", 1.0))
			result["heal_bonus"] = int(rule.get("heal_bonus", 0))
			result["title"] = str(rule.get("title", ""))
			combo_triggered.emit(str(rule.get("toast", "")), rule.get("color", Color.WHITE) as Color)
			var stun_sec: float = float(rule.get("stun_sec", 0.0))
			if stun_sec > 0.0:
				_freeze_all_enemies(stun_sec)
			_battle_combo_streak += 1
			_battle_style_events += 1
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

func _execute_sword_slash(target_row: int, target_col: int, damage: int, is_prompt: bool = false, prompt_name: String = "", prompt_tag: String = "", is_combo: bool = false, is_charged: bool = false, cleave_depth: int = 1, break_armor: bool = false) -> void:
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
				if e["alive"] and e["col"] == slash_col and int(e["row"]) >= slash_row and int(e["row"]) <= slash_row + maxi(1, cleave_depth):
					var prev_charged := _cur_hit_charged
					if break_armor and bool(e.get("armor", false)):
						e["armor"] = false
						_update_enemy_status_label(e)
					if is_charged:
						_cur_hit_charged = true
						trigger_ultimate_impact_frame(e_world + Vector3(0.0, 1.25, 0.0), Color(0.25, 0.95, 0.85), "BULWARK SWEEP")
					_damage_enemy(e["index"], damage, prompt_name, prompt_tag, is_combo, true)
					_cur_hit_charged = prev_charged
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
			var prev_charged := _cur_hit_charged
			if is_charged:
				_cur_hit_charged = true
			_damage_enemy(e["index"], damage, prompt_name, prompt_tag, is_combo, true)
			_cur_hit_charged = prev_charged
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
	var min_parry_time: float = 999.0
	var parried_owner_idx: int = -1
	for k in active_telegraphs.keys():
		var t = active_telegraphs[k]
		if t["row"] == hero_row and t["col"] == hero_col:
			var t_rem: float = float(t["time"])
			if t_rem <= PARRY_WINDOW_SEC:
				if t_rem < min_parry_time:
					min_parry_time = t_rem
					parried_owner_idx = int(t.get("owner_idx", -1))
				if t.get("deals_damage", true):
					parried_normal = true
				else:
					parried_dash = true
	
	if parried_dash and not parried_normal:
		_last_dash_parry_perfect = (min_parry_time <= PERFECT_PARRY_CORE_SEC)

	if parried_normal:
		var is_perfect_parry: bool = (min_parry_time <= PERFECT_PARRY_CORE_SEC)
		_guard_spam_count = 0
		guard_cooldown_timer = 0.0
		compute_pct = minf(100.0, compute_pct + (40.0 if is_perfect_parry else 25.0))
		battle_parries_landed += 1
		dismissed_debuff_active = false
		if prompt_lock_timer > 0.0:
			prompt_lock_timer = 0.0
			prompts_locked_changed.emit(0.0)
		add_trauma(0.45 if is_perfect_parry else 0.30)
		_vibrate(25, 1.0)
		SoundManager.play_parry()
		BattleVoice.play(self, "parry_success")
		add_charge(CHARGE_GAIN_PARRY + (15.0 if is_perfect_parry else 0.0))
		_trigger_sera_parry_mastermind()
		_tut_parry_done = true
		if _tut_shield and tut_step in [TutStep.MOVE, TutStep.PARRY]:
			_clear_tut_move_highlight()
			_clear_tut_slowmo()
			tut_step = TutStep.CHARGE_FINISH
			_emit_tut_charge_step()
		_battle_combo_streak += 1
		parry_success.emit()
		var h_pos = grid_to_world_3d(hero_row, hero_col)
		_spawn_parry_shockwave(h_pos)
		if is_perfect_parry:
			spawn_floating_text(h_pos, "★ PERFECT PARRY! +40% CMP ★", Color(1.0, 0.92, 0.25), true)
			passive_triggered.emit("★ PERFECT PARRY (<=180ms)! +40% COMPUTE & +43% CHARGE!", Color(1.0, 0.92, 0.25))
			if parried_owner_idx >= 0 and parried_owner_idx < enemies.size() and enemies[parried_owner_idx].get("alive", false):
				var oe_pos := grid_to_world_3d(int(enemies[parried_owner_idx]["row"]), int(enemies[parried_owner_idx]["col"])) + Vector3(0.0, 1.35, 0.0)
				_add_enemy_break(enemies[parried_owner_idx], 60.0, oe_pos)
			_ensure_kits().trigger_sera_chess_trap()
			_ensure_kits().trigger_rook_parry_shockwave()
		else:
			spawn_floating_text(h_pos, "★ PARRY COUNTER! ★", Color(0.3, 1.4, 0.6), true)
		_clear_telegraphs_on_tile(hero_row, hero_col)
	elif not parried_dash:
		# Grace Block (-50% DMG) when player taps slightly early (0.60s..0.95s) on an incoming threat
		var in_grace: bool = false
		for k in active_telegraphs.keys():
			var tg: Dictionary = active_telegraphs[k]
			if int(tg.get("row", -1)) == hero_row and int(tg.get("col", -1)) == hero_col and bool(tg.get("deals_damage", true)):
				var t_rem_g: float = float(tg.get("time", 0.0))
				if t_rem_g > PARRY_WINDOW_SEC and t_rem_g <= GRACE_BLOCK_WINDOW_SEC:
					in_grace = true
					break
		if in_grace:
			_guard_spam_count = 0
			hero_grace_block_timer = 0.65
			hero_shield_active = false
			guard_cooldown_timer = 0.55
			var g_pos := grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.15, 0.0)
			spawn_impact_sparks(g_pos, Color(0.42, 0.88, 1.0), 10)
			spawn_floating_text(g_pos, "◇ BRACE -50%!", Color(0.55, 0.92, 1.0), false)
			if is_instance_valid(hero_parry_cue):
				hero_parry_cue.visible = false
			return
		# Gentle anti-spam recovery (capped at 0.75s instead of punishing 2.0s lockouts)
		var now_g: int = Time.get_ticks_msec()
		if now_g - _guard_last_miss_ms <= 1600:
			_guard_spam_count = mini(3, _guard_spam_count + 1)
		else:
			_guard_spam_count = 1
		_guard_last_miss_ms = now_g
		guard_cooldown_timer = minf(0.75, 0.50 + 0.12 * float(_guard_spam_count - 1))
		if _guard_spam_count >= 2:
			battle_tip.emit("TIME PARRY WITH THE GREEN FLASH (EARLY = -50% BRACE)")
	
	if is_instance_valid(hero_parry_cue):
		hero_parry_cue.visible = false
	
	var shield_dur := 0.75 if (parried_dash and not parried_normal) else 0.4
	_activate_barrier(shield_dur)

# --- ENEMIES & AI ---
func _format_enemy_hp_label(e: Dictionary) -> String:
	# Just the health number + compact Armor / Break gauge readout.
	var armor_tag := "\n[ARMOR]" if bool(e.get("armor", false)) else ""
	var brk_tag := ""
	if float(e.get("break_timer", 0.0)) > 0.0:
		brk_tag = "\n[⚡ BREAK!]"
	else:
		var b_max: float = maxf(1.0, float(e.get("break_max", 100.0)))
		var b_val: float = float(e.get("break_val", 0.0))
		if b_val > 0.0:
			brk_tag = "\nBRK %d%%" % int(round(clampf(b_val / b_max, 0.0, 1.0) * 100.0))
	return "%d%s%s" % [maxi(0, int(e.get("hp", 0))), armor_tag, brk_tag]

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
	return EnemyManager.get_counter_hint(v_data, v_id)

func _update_enemy_status_label(e: Dictionary) -> void:
	var lbl = e.get("status_label", null)
	if not is_instance_valid(lbl):
		return
	var parts: Array[String] = []
	var col := Color(0.95, 0.85, 0.45)
	if float(e.get("break_timer", 0.0)) > 0.0:
		parts.append("⚡ SYSTEM BREAK %.1fs" % float(e["break_timer"]))
		col = Color(1.0, 0.42, 0.92)
	elif float(e.get("counter_window", 0.0)) > 0.0:
		parts.append("★ COUNTER!")
		col = Color(1.0, 0.92, 0.25)
	elif float(e.get("frozen_timer", 0.0)) > 0.0:
		parts.append("◇ FROZEN %.1fs" % float(e["frozen_timer"]))
		col = Color(0.45, 0.92, 1.0)
	elif float(e.get("sleep_timer", 0.0)) > 0.0:
		parts.append("◇ SLEEP %.1fs" % float(e["sleep_timer"]))
		col = Color(0.82, 0.72, 1.0)
	elif float(e.get("cloak_timer", 0.0)) > 0.0:
		parts.append("◇ CLOAKED %.1fs" % float(e["cloak_timer"]))
		col = Color(0.55, 0.80, 1.0)
	if int(e.get("sera_marked_until", 0)) > Time.get_ticks_msec():
		parts.append("◆ MARKED +25%")
		col = Color(1.0, 0.86, 0.25)
	elif float(e.get("reveal_timer", 0.0)) > 0.0:
		parts.append("◎ REVEALED")
		col = Color(1.0, 0.88, 0.40)
	if bool(e.get("disguise", false)):
		parts.append("◇ DISGUISE")
		col = Color(1.0, 0.88, 0.35)
	if int(e.get("grow_stacks", 0)) > 0:
		parts.append("▲ GROWN ×%d" % int(e.get("grow_stacks", 0)))
	if float(e.get("primer_timer", 0.0)) > 0.0:
		var pt_s := str(e.get("primer_tag", "")).to_lower()
		if pt_s == "disrupt":
			parts.append("⚡ PRIMED: STRIKE→OVERLOAD")
		elif pt_s == "strike":
			parts.append("▲ PRIMED: DISRUPT→SHORT")
	var wb := str(e.get("weak_badge", ""))
	if wb != "":
		parts.append("[%s]" % wb)
	lbl.text = "\n".join(parts)   # one item per line: narrow labels do not run into the next enemy's
	lbl.visible = not parts.is_empty()
	lbl.modulate = col

func _spawn_enemy(idx: int, v_id: String, row: int, col: int, is_clone: bool = false) -> void:
	if not bool(current_config.get("is_sandbox", false)):
		EventManager.notify_enemy_intel(v_id, &"seen")
	if not _tut_shield:
		var tip := EnemyManager.get_spawn_tip(v_id)
		if tip != "":
			battle_tip.emit(tip)
	var v_data = EnemyManager.get_enemy_def(v_id)
	var v_frames = EnemyManager.get_virus_frames(v_id)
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
	
	# 3D Floating Cyber Health & Status anchor above enemy (unused bar quads removed for mobile perf)
	var hp_bar_root = Node3D.new()
	hp_bar_root.name = "EnemyHealthBar3D"
	hp_bar_root.position = Vector3(0, 1.95, 0)
	
	var is_armored := bool(v_data.get("armor", false))
	var cfg_hp_mult := float(current_config.get("hp_mult", 1.0))
	var cfg_dmg_mult := float(current_config.get("dmg_mult", 1.0))
	var max_hp_val := maxi(1, int(round(float(v_data.get("hp", 40)) * cfg_hp_mult)))
	var scaled_dmg_val := maxi(1, int(round(float(v_data.get("dmg", 10)) * cfg_dmg_mult)))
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
		"dmg": scaled_dmg_val,
		"row": row,
		"col": col,
		"fire_timer": randf_range(1.5, 2.5),
		"fire_interval": v_data.get("fire", 2.6),
		"telegraph_dur": float(v_data.get("tele_sec", v_data.get("telegraph", 1.3))),
		"tele_type": str(v_data.get("tele_type", "STRIKE")),
		"weak": str(v_data.get("weak", "")),
		"resist": str(v_data.get("resist", "")),
		"element": str(v_data.get("element", "")),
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
		"hp_fill_mesh": null,
		"hp_ghost_mesh": null,
		"hp_label": hp_lbl,
		"status_label": status_lbl,
		"frozen_timer": 0.0,
		"counter_window": 0.0,
		"break_val": 0.0,
		"break_max": 220.0 if bool(v_data.get("boss", false)) else (115.0 if is_armored else 85.0),
		"break_timer": 0.0,
		"phase2_triggered": false,
		"primer_tag": "",
		"primer_timer": 0.0,
		"is_moving": false,
		"is_attacking": false
	}
	_ensure_enemy_specials().init_enemy_special_fields(enemy_record, v_data, is_clone)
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
		"overclock":
			return 1.3 if kind == "dealt" else 1.0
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
	if _tut_shield or bool(current_config.get("is_tutorial", false)) or bool(current_config.get("is_chip_tutorial", false)) or bool(current_config.get("no_tactical_tiles", false)):
		return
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
		
		# Reaction primer countdown
		if float(e.get("primer_timer", 0.0)) > 0.0:
			e["primer_timer"] = maxf(0.0, float(e["primer_timer"]) - delta)
			if e["primer_timer"] <= 0.0:
				e["primer_tag"] = ""

		# System Break stunned state (1.35x damage taken, AI paused)
		if float(e.get("break_timer", 0.0)) > 0.0:
			e["break_timer"] = maxf(0.0, float(e["break_timer"]) - delta)
			if is_instance_valid(e["sprite"]):
				if e["break_timer"] > 0.0:
					var bp: float = 1.15 + sin(Time.get_ticks_msec() * 0.022) * 0.25
					e["sprite"].modulate = Color(bp * 1.2, 0.55, bp * 1.1)
				else:
					e["sprite"].modulate = base_tint
					if is_instance_valid(e.get("hp_label", null)):
						e["hp_label"].text = _format_enemy_hp_label(e)
			_update_enemy_status_label(e)
			continue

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
		
		# Phase 3 specials: boss summons, worm cloning, backlog growth, Lacuna memory voids
		_ensure_enemy_specials().tick_enemy_specials(e, delta)
		
		# Movement AI: hold position while winding up an attack so lanes stay readable & counterable
		if not _tut_keep_alive and float(e.get("counter_window", 0.0)) <= 0.0:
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
	var is_teleporter: bool = (float(e.get("fade_for", 0.0)) > 0.0) or (str(e.get("id", "")) == "lacuna")
	if not is_teleporter:
		var adj: Array[Vector2i] = []
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var ar: int = int(e["row"]) + dir.x
			var ac: int = int(e["col"]) + dir.y
			if ar >= enemy_min_row and ar < rows and ac >= 0 and ac < lanes and is_panel_walkable(ar, ac):
				var occ_adj: bool = false
				for other in enemies:
					if other["alive"] and other["index"] != e["index"] and other["row"] == ar and other["col"] == ac:
						occ_adj = true
						break
				if not occ_adj:
					adj.append(Vector2i(ar, ac))
		if not adj.is_empty():
			var pick_adj: Vector2i = adj[randi() % adj.size()]
			target_r = pick_adj.x
			target_c = pick_adj.y
	if target_r == e["row"] and target_c == e["col"]:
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
			_create_telegraph_box(r, t_col, t_dur, e["dmg"], true, e["index"], greys, atk_name, bool(e.get("encrypt", false)))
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
				_create_telegraph_box(r, echo_col, echo_dur, e["dmg"], true, e["index"], greys, echo_name, bool(e.get("encrypt", false)))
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
			_create_telegraph_box(r, t_col, t_dur, e["dmg"], true, e["index"], greys, atk_name, bool(e.get("encrypt", false)))
		_spawn_enemy_attack_vfx(e, [t_col], tele_type, t_dur)

	var sleep_every = int(e.get("sleep_every", 0))
	if sleep_every > 0 and (int(e["attack_count"]) % sleep_every == 0):
		e["sleep_timer"] = float(e.get("sleep_for", 1.8))
		if is_instance_valid(e["sprite"]):
			spawn_floating_text(e["sprite"].position + Vector3(0.0, 0.5, 0.0), "Zzz...", Color(0.75, 0.78, 1.0))

func _execute_boss_sweep(e: Dictionary) -> void:
	_ensure_enemy_specials().execute_boss_attack(e)

func _spawn_enemy_attack_vfx(e: Dictionary, target_cols: Array, tele_type: String, windup_dur: float) -> void:
	if not bool(current_config.get("is_sandbox", false)):
		Global.record_enemy_intel(str(e.get("id", "")), "skill_seen")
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
					var dash_perfect: bool = _last_dash_parry_perfect
					_last_dash_parry_perfect = false
					guard_cooldown_timer = 0.0
					compute_pct = minf(100.0, compute_pct + (40.0 if dash_perfect else 25.0))
					battle_parries_landed += 1
					dismissed_debuff_active = false
					if prompt_lock_timer > 0.0:
						prompt_lock_timer = 0.0
						prompts_locked_changed.emit(0.0)
					add_trauma(0.60)
					_vibrate(55, 1.0)
					SoundManager.play_parry()
					BattleVoice.play(self, "parry_success")
					add_charge(CHARGE_GAIN_PARRY + (15.0 if dash_perfect else 0.0))
					if dash_perfect:
						var h_pos_d := grid_to_world_3d(hero_row, hero_col)
						spawn_floating_text(h_pos_d, "★ PERFECT PARRY! +40% CMP ★", Color(1.0, 0.92, 0.25), true)
						passive_triggered.emit("★ PERFECT PARRY (<=180ms)! +40% COMPUTE & +43% CHARGE!", Color(1.0, 0.92, 0.25))
						var oe_pos_d := grid_to_world_3d(int(e["row"]), int(e["col"])) + Vector3(0.0, 1.35, 0.0)
						_add_enemy_break(e, 60.0, oe_pos_d)
						_ensure_kits().trigger_sera_chess_trap()
						_ensure_kits().trigger_rook_parry_shockwave()
					_trigger_sera_parry_mastermind()
					_tut_parry_done = true
					if _tut_shield and tut_step in [TutStep.MOVE, TutStep.PARRY]:
						_clear_tut_move_highlight()
						_clear_tut_slowmo()
						tut_step = TutStep.CHARGE_FINISH
						_emit_tut_charge_step()
						add_trauma(0.40)
						_vibrate(35, 1.0)
						var e_tut_pos = grid_to_world_3d(e["row"], e["col"]) + Vector3(0.0, 1.35, 0.0)
						spawn_affinity_callout_3d(e_tut_pos + Vector3(0.0, 0.45, 0.0), "⚡ TROJAN SHIELD BROKEN!", Color(1.0, 0.85, 0.2))
					_battle_combo_streak += 1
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
					_damage_hero(e["dmg"], str(e.get("element", "")))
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

func _create_telegraph_box(r: int, c: int, duration: float, damage: int, deals_damage: bool = true, owner_idx: int = -1, greys: float = 0.0, threat_name: String = "ATTACK", encrypt: bool = false, dismiss_on_hit: bool = false) -> void:
	var k = "%d_%d" % [r, c]
	if active_telegraphs.has(k):
		return
	# Prevent two different viruses from frame-trapping the hero on the exact same beat
	if deals_damage and r <= player_max_row:
		for existing in active_telegraphs.values():
			if bool(existing.get("deals_damage", true)) and int(existing.get("owner_idx", -2)) != owner_idx and int(existing.get("row", 99)) <= player_max_row:
				if absf(float(existing.get("time", 99.0)) - duration) < 0.22:
					duration += 0.25
					break
	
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
		"encrypt": encrypt,
		"dismiss_on_hit": dismiss_on_hit,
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
		
		var t_mesh_node: MeshInstance3D = t.get("mesh", null) as MeshInstance3D
		if is_instance_valid(t_mesh_node):
			var pct: float = clampf(1.0 - (rem_t / max_t), 0.0, 1.0)
			var mat := t_mesh_node.material_override as StandardMaterial3D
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
			if not on_hero and is_instance_valid(t_mesh_node):
				var smat := t_mesh_node.material_override as StandardMaterial3D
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
			var rm_mesh: Node = active_telegraphs[k].get("mesh", null) as Node
			if is_instance_valid(rm_mesh):
				rm_mesh.queue_free()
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
	if _tut_shield and tut_step == TutStep.PARRY and not _tut_parry_done and hero_in_parry_now and not hero_shield_active and not is_hit_stop_active and not think_mode:
		if not _tut_parry_slowmo_active:
			_tut_parry_slowmo_active = true
			Engine.time_scale = minf(BattleTuning.time_scale(), 0.42)
	elif _tut_parry_slowmo_active:
		_clear_tut_slowmo()

func _execute_telegraph_impact(t: Dictionary) -> void:
	if not t.get("deals_damage", true):
		return
	if hero_row == t["row"] and hero_col == t["col"]:
		if not hero_shield_active:
			_damage_hero(t["damage"])
			if bool(t.get("encrypt", false)):
				prompt_lock_timer = maxf(prompt_lock_timer, 3.0)
				prompts_locked_changed.emit(prompt_lock_timer)
				compute_pct = maxf(0.0, compute_pct - 15.0)
				var enc_pos: Vector3 = grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.45, 0.0)
				spawn_floating_text(enc_pos, "ENCRYPTED! -15% CMP", Color(1.0, 0.42, 0.25), true)
			elif float(t.get("greys", 0.0)) > 0.0:
				prompt_lock_timer = maxf(prompt_lock_timer, minf(2.5, float(t["greys"])))
				prompts_locked_changed.emit(prompt_lock_timer)
				var lock_pos = grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.45, 0.0)
				spawn_floating_text(lock_pos, "PROMPTS LOCKED!", Color(1.0, 0.55, 0.25), true)
			if bool(t.get("dismiss_on_hit", false)):
				set_dismissed_debuff(true)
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

func _damage_hero(amount_in: int, element: String = "") -> void:
	if not is_battle_active or hero_iframe_timer > 0.0:
		return   # no hits outside a running battle or during 0.55s post-hit safety blink
	# Shield Node tactical tile: auto-blocks 1 incoming hit and consumes the tile!
	if hero_row >= 0 and hero_row < panel_nodes.size() and hero_col >= 0 and hero_col < panel_nodes[hero_row].size():
		if str(panel_nodes[hero_row][hero_col].get("state", "normal")) == "shield_node":
			set_panel_state(hero_row, hero_col, "normal")
			add_charge(15.0)
			SoundManager.play_barrier()
			var sh_pos := grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.0, 0.0)
			_spawn_parry_shockwave(sh_pos)
			spawn_floating_text(sh_pos, "◇ SHIELD BLOCKED! +15% CHG", Color(0.32, 0.95, 1.0), true)
			passive_triggered.emit("◇ SHIELD NODE BLOCKED HIT (+15% CHARGE)!", Color(0.32, 0.95, 1.0))
			return
	var amount: int = int(round(float(amount_in) * BattleTuning.get_f("enemy_dmg_scale")))
	amount = int(round(float(amount) * _tile_mult("taken")))   # high ground / cover
	# Agent upgrades (AGENT > STATS): Defense and Element Resist cut damage taken.
	amount = maxi(1, int(round(float(amount) * Global.stat_def_mult() * Global.stat_elem_res_mult(element))))
	if _is_rook():
		amount = maxi(1, int(round(float(amount) * ROOK_IRON_GUARD_TAKEN)))   # Rook passive: Iron Guard
	if hero_grace_block_timer > 0.0:
		hero_grace_block_timer = 0.0
		amount = maxi(1, int(round(float(amount) * 0.5)))
		spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.35, 0.0), "GUARDED -50%", Color(0.55, 0.92, 1.0), false)
	BattleTuning.log_event("HERO HIT", "took %d (base %d)  HP %d" % [amount, amount_in, Global.hp])
	if Global.god_mode:
		spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0, 0.95, 0), "GOD", Color(1.0, 0.9, 0.3), false)
		return
	battle_damage_taken += amount
	if not bool(current_config.get("is_sandbox", false)):
		for _en_hit in enemies:
			if _en_hit.get("alive", false):
				Global.record_enemy_intel(str(_en_hit.get("id", "")), "damaged_by")
	add_charge(CHARGE_GAIN_ENEMY_HIT)
	Global.take_damage(amount)
	hero_iframe_timer = HERO_IFRAME_SEC
	if Global.hp <= 0 and TokenEconomyService.try_trigger_backup_patch():
		var patch_hp: int = maxi(1, int(round(float(ModService.get_battle_max_hp()) * 0.35)))
		Global.heal_hp(patch_hp)
		_activate_barrier(1.5)
		SoundManager.play_heal()
		spawn_impact_sparks(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.0, 0.0), Color(0.36, 0.96, 0.62), 20)
		spawn_floating_text(grid_to_world_3d(hero_row, hero_col) + Vector3(0.0, 1.45, 0.0), "▲ BACKUP PATCH! +%d HP" % patch_hp, Color(0.36, 0.96, 0.62), true)
		passive_triggered.emit("▲ BACKUP PATCH TRIGGERED (+%d HP)!" % patch_hp, Color(0.36, 0.96, 0.62))
		player_hit.emit(0, Global.hp)
		return
	add_trauma(0.32)
	_vibrate(50, 0.9)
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
		SoundManager.stop_battle_bgm(0.8)
		Global.record_battle_prompt_telemetry(_battle_prompts_cast, false)
		battle_lost.emit()

const IMPACT_FRAME_SCENE: PackedScene = preload("res://scenes/battle/impact_frame.tscn")

func _setup_impact_frame() -> void:
	if not is_instance_valid(_impact_frame):
		_impact_frame = IMPACT_FRAME_SCENE.instantiate() as ImpactFrame
		_impact_frame.set_arena(self)
		add_child(_impact_frame)

## Triggers the ultimate impact frame at the 3D world position of the kinetic strike.
func trigger_ultimate_impact_frame(world_pos: Vector3, accent_color: Color = Color(1.0, 0.72, 0.22), move_name: String = "") -> void:
	_setup_impact_frame()
	var uv := Vector2(0.5, 0.5)
	var cam: Camera3D = get_node_or_null("Camera3D")
	if is_instance_valid(cam):
		var vp_rect := get_viewport().get_visible_rect()
		var s_pos := cam.unproject_position(world_pos)
		uv = Vector2(
			clampf(s_pos.x / maxf(1.0, vp_rect.size.x), 0.05, 0.95),
			clampf(s_pos.y / maxf(1.0, vp_rect.size.y), 0.05, 0.95)
		)
	var dur: float = BattleTuning.get_f("impact_frame_dur")
	if dur > 0.0:
		_impact_frame.trigger(uv, accent_color, dur, move_name)

func hit_stop(duration: float = 0.08) -> void:
	var scale_f: float = BattleTuning.get_f("hit_stop_scale")
	if scale_f <= 0.0:
		return
	Engine.time_scale = 0.04
	_battle_timer(duration * scale_f, true).timeout.connect(func():
		Engine.time_scale = base_time_scale()
	)

func _set_hero_zoom_opacity(target_alpha: float) -> void:
	if not is_instance_valid(hero_sprite):
		return
	var tw := create_tween().set_ignore_time_scale(true)
	if target_alpha < 0.99:
		hero_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		tw.tween_property(hero_sprite, "modulate:a", target_alpha, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(hero_sprite, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.finished.connect(func():
			if is_instance_valid(hero_sprite):
				hero_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		)

func _trigger_impact_zoom_pause(e: Dictionary, heavy: bool = false) -> void:
	is_prompt_active = false
	is_hit_stop_active = true
	
	# 1. Target vector towards the hit enemy
	var e_world = grid_to_world_3d(e["row"], e["col"])
	var zoom_k: float = BattleTuning.get_f("impact_zoom")
	var target_punch = Vector3(
		clampf((e_world.x - base_cam_pos.x) * 0.35 * zoom_k, -0.85, 0.85),
		-0.25 * zoom_k,
		-1.55 * zoom_k
	)
	
	# 2. Cinematic Slow Motion: the order lands, the world drops to 12% speed
	var slow_base: float = BattleTuning.get_f("impact_slow_sec")
	if BattleTuning.get_f("hit_stop_scale") <= 0.0 or slow_base <= 0.0:
		is_hit_stop_active = false
		return
	Engine.time_scale = 0.12
	
	# 3. Smooth Dynamic Zoom-In on the enemy during slow motion
	_set_hero_zoom_opacity(0.32)
	var tw_zoom = create_tween().set_parallel(true)
	tw_zoom.set_speed_scale(1.0 / Engine.time_scale) # 0.20s in real wall-clock time
	tw_zoom.tween_property(self, "zoom_offset_pos", target_punch, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_zoom.tween_property(self, "zoom_offset_fov", -12.0 * zoom_k, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	add_trauma(0.85 if heavy else 0.55)
	
	# 4. Stay in dramatic slow-motion for real unscaled wall-clock time (longer on big hits)
	var slow_dur = slow_base * (1.4 if heavy else 1.0) * BattleTuning.get_f("hit_stop_scale")
	_battle_timer(slow_dur, true).timeout.connect(func():
		Engine.time_scale = base_time_scale()
		is_hit_stop_active = false
		
		# Smooth recovery swoop back to normal behind Iris
		_set_hero_zoom_opacity(1.0)
		var tw_recover = create_tween().set_parallel(true)
		tw_recover.tween_property(self, "zoom_offset_pos", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_recover.tween_property(self, "zoom_offset_fov", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)

## Big 3D floating "CRITICAL HIT!" callout above the hit enemy.
func spawn_critical_callout_3d(pos: Vector3, dmg_amount: int) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 30
	lbl.text = "★ CRITICAL HIT! ★\n-%d" % dmg_amount
	lbl.font_size = 44
	lbl.outline_size = 11
	lbl.outline_modulate = Color(0.18, 0.02, 0.04, 1.0)
	lbl.modulate = Color(1.0, 0.88, 0.18, 1.0)
	lbl.position = pos + Vector3(0.0, 0.55, 0.0)
	vfx_root.add_child(lbl)

	var s_scale: float = 1.0 / maxf(0.05, Engine.time_scale)
	lbl.scale = Vector3(2.2, 0.4, 1.0)
	var tw := create_tween()
	tw.set_speed_scale(s_scale)
	tw.tween_property(lbl, "scale", Vector3(1.15, 1.15, 1.0), 0.14).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3.ONE, 0.10)

	var tw_move := create_tween().set_parallel(true)
	tw_move.set_speed_scale(s_scale)
	tw_move.tween_property(lbl, "position:y", pos.y + 1.45, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_move.tween_property(lbl, "modulate:a", 0.0, 0.25).set_delay(0.60)
	tw_move.chain().tween_callback(func():
		if is_instance_valid(lbl):
			lbl.queue_free()
	)

## Heavy enemy-attacked reaction when a CRITICAL HIT lands (flash, recoil knockback, shockwave + sparks).
func _play_enemy_critical_attacked_fx(e: Dictionary, e_pos: Vector3) -> void:
	spawn_impact_sparks(e_pos, Color(1.0, 0.85, 0.18), 34)
	spawn_impact_sparks(e_pos, Color(1.0, 0.22, 0.28), 22)
	# Expanding 3D crimson/gold shockwave ring on the enemy
	if vfx_root:
		var ring := MeshInstance3D.new()
		var t_mesh := TorusMesh.new()
		t_mesh.inner_radius = 0.25
		t_mesh.outer_radius = 0.42
		ring.mesh = t_mesh
		var r_mat := StandardMaterial3D.new()
		r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		r_mat.albedo_color = Color(1.0, 0.78, 0.22, 0.95)
		r_mat.emission_enabled = true
		r_mat.emission = Color(1.0, 0.35, 0.18)
		r_mat.emission_energy_multiplier = 5.0
		ring.material_override = r_mat
		ring.position = e_pos
		ring.rotation_degrees.x = 90.0
		vfx_root.add_child(ring)
		var tw_r := create_tween().set_parallel(true).set_ignore_time_scale(true)
		tw_r.tween_property(ring, "scale", Vector3(4.2, 4.2, 4.2), 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_r.tween_property(r_mat, "albedo_color:a", 0.0, 0.34)
		tw_r.chain().tween_callback(func():
			if is_instance_valid(ring):
				ring.queue_free()
		)
	# Enemy sprite flash + violent recoil knockback
	var spr = e.get("sprite")
	if is_instance_valid(spr):
		var base_pos: Vector3 = spr.position
		spr.modulate = Color(3.8, 1.1, 0.85)
		var tw_e := create_tween().set_ignore_time_scale(true)
		tw_e.tween_property(spr, "position", base_pos + Vector3(0.0, 0.16, -0.45), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_e.tween_property(spr, "position", base_pos + Vector3(0.14, 0.0, -0.22), 0.05)
		tw_e.tween_property(spr, "position", base_pos + Vector3(-0.12, 0.0, -0.10), 0.05)
		tw_e.tween_property(spr, "position", base_pos, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_e.parallel().tween_property(spr, "modulate", Color.WHITE, 0.22)

## Over-the-shoulder cinematic camera pan onto Irene/hero firing her gun when a CRITICAL HIT lands.
func _trigger_critical_shoulder_cam(e: Dictionary) -> void:
	if _crit_cam_active or manual_camera_enabled:
		return
	_crit_cam_active = true
	is_hit_stop_active = true
	var gen := _battle_gen

	# Hero firing pose + bright muzzle flash right on her shoulder shot (lower opacity so she doesn't block the enemy)
	if is_instance_valid(hero_sprite):
		hero_sprite.play("charge")
	_set_hero_zoom_opacity(0.32)
	_spawn_muzzle_flash(hero_row, hero_col, true)

	# Compute portrait-safe over-the-right-shoulder offset relative to base_cam_pos
	var h_world: Vector3 = grid_to_world_3d(hero_row, hero_col)
	var e_world: Vector3 = grid_to_world_3d(e["row"], e["col"])
	var shoulder_world: Vector3 = h_world + Vector3(0.45, 1.55, 2.85)
	var pos_delta: Vector3 = shoulder_world - base_cam_pos
	# Subtle yaw toward the hit enemy across her shoulder without clipping edges
	var dx: float = e_world.x - shoulder_world.x
	var dz: float = maxf(1.0, shoulder_world.z - e_world.z)
	var target_yaw: float = clampf(rad_to_deg(atan2(-dx, dz)), -14.0, 14.0)
	var rot_delta: Vector3 = Vector3(3.5, target_yaw - base_cam_rot.y, -1.5)

	Engine.time_scale = 0.14
	var tw_in := create_tween().set_parallel(true).set_ignore_time_scale(true)
	tw_in.tween_property(self, "zoom_offset_pos", pos_delta, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(self, "zoom_offset_rot", rot_delta, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(self, "zoom_offset_fov", -10.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_battle_timer(0.58, true).timeout.connect(func():
		if gen != _battle_gen:
			return
		Engine.time_scale = base_time_scale()
		is_hit_stop_active = false
		_crit_cam_active = false
		_set_hero_zoom_opacity(1.0)
		var tw_out := create_tween().set_parallel(true).set_ignore_time_scale(true)
		tw_out.tween_property(self, "zoom_offset_pos", Vector3.ZERO, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_out.tween_property(self, "zoom_offset_rot", Vector3.ZERO, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_out.tween_property(self, "zoom_offset_fov", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if is_battle_active and is_instance_valid(hero_sprite) and not is_hero_moving and not is_warp_slashing:
			hero_sprite.play("idle")
	)

func spawn_affinity_callout_3d(pos: Vector3, text: String, col: Color) -> void:
	if not vfx_root:
		vfx_root = get_node_or_null("VfxRoot")
	if not vfx_root:
		return
	var vfx_helper: ArenaVfxSpawner = _ensure_vfx()
	if vfx_helper.should_throttle_callout(text, 360):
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
	lbl.position = pos + vfx_helper.next_callout_offset()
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

func _add_enemy_break(e: Dictionary, brk_amount: float, e_pos: Vector3) -> void:
	if not e.get("alive", false) or brk_amount <= 0.0:
		return
	if float(e.get("break_timer", 0.0)) > 0.0:
		return
	var b_max: float = maxf(1.0, float(e.get("break_max", 100.0)))
	var brk_mult: float = 1.0 + float(TokenEconomyService.get_equipped_perk_totals().get("break_mult", 0.0))
	e["break_val"] = float(e.get("break_val", 0.0)) + brk_amount * brk_mult
	if e["break_val"] >= b_max:
		e["break_val"] = 0.0
		e["break_timer"] = SYSTEM_BREAK_DURATION
		e["is_attacking"] = false
		e["counter_window"] = 0.0
		e["echo_cancelled"] = true
		_battle_style_events += 1
		compute_pct = minf(100.0, compute_pct + 20.0)
		if bool(e.get("armor", false)):
			e["armor"] = false
		_clear_telegraphs_for_enemy(int(e["index"]))
		SoundManager.play_system_break()
		add_trauma(0.55)
		_vibrate(60)
		spawn_impact_sparks(e_pos, Color(1.0, 0.45, 0.92), 28)
		spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.68, 0.0), "⚡ SYSTEM BREAK! +20% CMP!", Color(1.0, 0.45, 0.92))
		passive_triggered.emit("⚡ SYSTEM BREAK ON %s! (3.5s STUN + 1.35X + 20%% CMP)" % str(e.get("name", "VIRUS")).to_upper(), Color(1.0, 0.45, 0.92))
		_update_enemy_status_label(e)

func _damage_enemy(idx: int, amount: int, prompt_name: String = "", prompt_tag: String = "", is_combo: bool = false, can_counter: bool = false, is_pa: bool = false) -> void:
	if idx < 0 or idx >= enemies.size():
		return
	var e = enemies[idx]
	if not e["alive"]:
		return
	if not bool(current_config.get("is_sandbox", false)):
		Global.record_enemy_intel(str(e.get("id", "")), "hit")
	if _tut_shield and not _tut_parry_done:
		battle_tip.emit("SHIELDED! PARRY ITS ATTACK FIRST")
		SoundManager.play_hit()
		return
	if _tut_shield and _tut_parry_done and int(e.get("hp", 0)) <= 15 and not _cur_hit_charged and prompt_name != "__parry":
		add_charge(CHARGE_GAIN_BASIC_HIT)
		battle_tip.emit("CHARGE FULL! TAP SHOT TO FINISH" if charge_gauge >= CHARGE_GAUGE_MAX else "KEEP HITTING TO FILL CHARGE!")
		SoundManager.play_hit()
		return
	if _tut_shield and _tut_parry_done and _cur_hit_charged:
		add_trauma(0.50)
		_vibrate(45, 1.0)
		hit_stop(0.20)
	amount = maxi(1, int(round(float(amount) * BattleTuning.get_f("player_dmg_scale"))))
	amount = int(round(float(amount) * _tile_mult("dealt")))   # high ground / cover
	if has_invaded_turf_in_lane(int(e["col"])) and prompt_name != "Wall Slam":
		amount = int(round(float(amount) * 1.20))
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
	
	# Trojan disguise shield (absorbs 1st normal hit; broken with 50% dmg by Charged/PA/Counter)
	var dis_res: Dictionary = _ensure_enemy_specials().try_absorb_disguise(e, e_pos, prompt_name, can_counter, is_pa, _cur_hit_charged)
	if bool(dis_res.get("absorbed", false)):
		return
	amount = maxi(1, int(round(float(amount) * float(dis_res.get("mult", 1.0)))))
	
	var counter_landed = false
	if (can_counter or prompt_name != "" or is_pa) and float(e.get("counter_window", 0.0)) > 0.0:
		counter_landed = true
		e["counter_window"] = 0.0
		e["is_attacking"] = false
		e["echo_cancelled"] = true
		e["frozen_timer"] = maxf(float(e.get("frozen_timer", 0.0)), 1.5)
		_clear_telegraphs_for_enemy(e["index"])
		amount = int(round(float(amount) * 1.35))
		compute_pct = minf(100.0, compute_pct + 20.0)
		battle_counters_landed += 1
		_battle_style_events += 1
		compute_pct = minf(100.0, compute_pct + 20.0)
		SoundManager.play_parry()
		add_trauma(0.55)
		_vibrate(55)
		spawn_counter_callout_3d(e_pos)
		_battle_combo_streak += 1
		counter_hit_triggered.emit(e["name"])
		spawn_impact_sparks(e_pos, Color(1.0, 0.90, 0.25), 24)
	
	# Sleep bonus (2x wake-up hit)
	var was_frozen_or_asleep: bool = float(e.get("frozen_timer", 0.0)) > 0.0 or float(e.get("sleep_timer", 0.0)) > 0.0
	if float(e.get("sleep_timer", 0.0)) > 0.0:
		e["sleep_timer"] = 0.0
		amount *= 2
		spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.42, 0.0), "WAKE 2X!", Color(1.0, 0.75, 0.30))

	# System Break vulnerability (+35% damage while enemy is in SYSTEM BREAK!)
	if float(e.get("break_timer", 0.0)) > 0.0:
		amount = int(round(float(amount) * SYSTEM_BREAK_DMG_MULT))
		spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.62, 0.0), "⚡ BREAK 1.35X!", Color(1.0, 0.45, 0.92))

	# Elemental / Tag Reactions (2-step Prompt Synergies)
	var reaction_break_bonus: float = 0.0
	var overload_splash_dmg: int = 0
	var cur_ptag_low: String = prompt_tag.to_lower()
	if not _in_reaction_splash and prompt_name != "__parry":
		var existing_primer: String = str(e.get("primer_tag", "")).to_lower() if float(e.get("primer_timer", 0.0)) > 0.0 else ""
		var is_marked_now: bool = int(e.get("sera_marked_until", 0)) > Time.get_ticks_msec()
		if was_frozen_or_asleep and (cur_ptag_low == "strike" or _cur_hit_charged or is_pa):
			# SHATTER: Frozen/Sleep + Strike/Charged -> instant Armor Break + +30% DMG + heavy Break
			_battle_style_events += 1
			amount = int(round(float(amount) * 1.30))
			if bool(e.get("armor", false)):
				e["armor"] = false
				SoundManager.play_armor_break()
			SoundManager.play_reaction_burst()
			e["frozen_timer"] = 0.0
			e["primer_tag"] = ""
			e["primer_timer"] = 0.0
			reaction_break_bonus = 35.0
			spawn_impact_sparks(e_pos, Color(0.55, 0.95, 1.0), 26)
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.60, 0.0), "▲ SHATTER! +30%", Color(0.55, 0.95, 1.0))
			passive_triggered.emit("▲ REACTION: SHATTER! (+30% DMG & ARMOR BREAK)", Color(0.55, 0.95, 1.0))
		elif existing_primer == "disrupt" and cur_ptag_low == "strike":
			# OVERLOAD: Disrupt primer + Strike -> +25% DMG + chain 40% splash to all other enemies!
			_battle_style_events += 1
			amount = int(round(float(amount) * 1.25))
			overload_splash_dmg = maxi(8, int(round(float(amount) * 0.40)))
			SoundManager.play_reaction_burst()
			e["primer_tag"] = ""
			e["primer_timer"] = 0.0
			reaction_break_bonus = 28.0
			spawn_impact_sparks(e_pos, Color(1.0, 0.90, 0.25), 26)
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.60, 0.0), "⚡ OVERLOAD! +CHAIN", Color(1.0, 0.90, 0.25))
			passive_triggered.emit("⚡ REACTION: OVERLOAD! (+25% DMG & CHAIN SPLASH)", Color(1.0, 0.90, 0.25))
		elif existing_primer == "strike" and cur_ptag_low == "disrupt":
			# SHORT-CIRCUIT: Strike primer + Disrupt -> +20% DMG + 1.2s stun + heavy Break!
			_battle_style_events += 1
			amount = int(round(float(amount) * 1.20))
			SoundManager.play_reaction_burst()
			e["frozen_timer"] = maxf(float(e.get("frozen_timer", 0.0)), 1.2)
			e["primer_tag"] = ""
			e["primer_timer"] = 0.0
			reaction_break_bonus = 30.0
			spawn_impact_sparks(e_pos, Color(0.80, 0.45, 1.0), 24)
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.60, 0.0), "⚡ SHORT-CIRCUIT! STUN", Color(0.80, 0.45, 1.0))
			passive_triggered.emit("⚡ REACTION: SHORT-CIRCUIT! (+20% DMG & STUN)", Color(0.80, 0.45, 1.0))
		elif is_marked_now and (cur_ptag_low == "strike" or cur_ptag_low == "disrupt") and prompt_name != "" and prompt_name != "Checkmate":
			# DETONATE: Marked + Prompt -> +25% burst + +12% Charge!
			amount = int(round(float(amount) * 1.25))
			SoundManager.play_reaction_burst()
			add_charge(12.0)
			reaction_break_bonus = 24.0
			spawn_impact_sparks(e_pos, Color(1.0, 0.55, 0.25), 24)
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.60, 0.0), "▲ DETONATE! +25%", Color(1.0, 0.60, 0.22))
			passive_triggered.emit("▲ REACTION: DETONATE! (+25% DMG & +12% CHARGE)", Color(1.0, 0.60, 0.22))
		elif cur_ptag_low in ["disrupt", "strike"]:
			# Apply primer for next 6 seconds so player can follow up with a different tag!
			e["primer_tag"] = cur_ptag_low
			e["primer_timer"] = 6.0
			_update_enemy_status_label(e)
	
	# Armor reduction / shatter: basic shots bounce off for 1 dmg, forcing Prompts or Charged attacks!
	if bool(e.get("armor", false)):
		if is_pa or _cur_hit_charged or ("breaker" in pname_low) or ("bomb" in pname_low) or ("sword" in pname_low):
			e["armor"] = false
			SoundManager.play_armor_break()
			_update_enemy_status_label(e)
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.48, 0.0), "▲ ARMOR BREAK!", Color(1.0, 0.55, 0.20))
			spawn_impact_sparks(e_pos, Color(1.0, 0.65, 0.25), 22)
		elif prompt_name == "" and not counter_landed:
			amount = 1
			SoundManager.play_armor_clang()
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.42, 0.0), "◇ ARMORED! USE PROMPT", Color(0.78, 0.86, 0.96))
			battle_tip.emit("ARMORED! USE A PROMPT OR CHARGED ATTACK TO BREAK IT")
		elif not counter_landed:
			amount = maxi(1, int(round(float(amount) * 0.5)))
			SoundManager.play_armor_clang()
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.42, 0.0), "ARMOR -50%", Color(0.75, 0.82, 0.92))
	
	# Elemental / Tag Weakness & Resistance (2x damage + brief stagger on Weakness!)
	var is_weak_hit := false
	if prompt_tag != "":
		var weak_tag := str(e.get("weak", "")).to_lower()
		var res_tag := str(e.get("resist", "")).to_lower()
		var cur_tag_l := prompt_tag.to_lower()
		if weak_tag != "" and cur_tag_l == weak_tag:
			amount = int(round(float(amount) * 1.5))
			is_weak_hit = true
			SoundManager.play_weak_hit()
			e["frozen_timer"] = maxf(float(e.get("frozen_timer", 0.0)), 0.7)
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.55, 0.0), "★ WEAK! 1.5X DMG!", Color(1.0, 0.90, 0.22))
			add_trauma(0.42)
		elif res_tag != "" and cur_tag_l == res_tag:
			amount = maxi(1, int(round(float(amount) * 0.6)))
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.50, 0.0), "RESIST", Color(0.65, 0.75, 0.90))
	
	# Agent upgrades (AGENT > STATS): Attack and Element Attack raise damage dealt.
	amount = maxi(1, int(round(float(amount) * Global.stat_dmg_mult() * Global.stat_elem_atk_mult(prompt_tag))))

	# Hit-based charge gain from landing basic attacks
	if _cur_hit_charge_gain > 0.0:
		add_charge(_cur_hit_charge_gain)

	# Sera Tactical Mark (+20% dmg on marked enemy) & Mastermind (+12% Compute on Prompt, +10 Charge on marked Prompt hit)
	var now_ms_mark: int = Time.get_ticks_msec()
	var was_sera_marked: bool = int(e.get("sera_marked_until", 0)) > now_ms_mark
	if was_sera_marked and prompt_name != "Checkmate":
		amount = int(round(float(amount) * 1.20))
		spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.34, 0.0), "◆ MARKED +20%", Color(1.0, 0.80, 0.25))
	if _is_sera():
		if _cur_hit_charge_gain > 0.0 and prompt_name == "":
			e["sera_marked_until"] = now_ms_mark + 4000
			_update_enemy_status_label(e)
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.28, 0.0), "◆ MARKED!", Color(0.95, 0.35, 0.48))
			passive_triggered.emit("◆ TARGET MARKED (+20% DMG) — CAST PROMPT!", Color(1.0, 0.82, 0.28))
			var gen_m := _battle_gen
			var e_ref: Dictionary = e
			_battle_timer(4.05).timeout.connect(func():
				if gen_m == _battle_gen and e_ref.get("alive", false):
					_update_enemy_status_label(e_ref)
			)
		elif prompt_name != "" and prompt_name != "__parry" and prompt_name != "Checkmate":
			compute_pct = minf(100.0, compute_pct + 12.0)
			if was_sera_marked:
				add_charge(6.0)
				passive_triggered.emit("◆ MASTERMIND: +12% COMPUTE & +6 CHARGE!", Color(1.0, 0.82, 0.28))
			else:
				passive_triggered.emit("◆ MASTERMIND: PROMPT +12% COMPUTE!", Color(1.0, 0.82, 0.28))

	# Critical Hit roll:
	# 1) Irene passive: 12% chance on any Prompt (Order) hit for 2.25x damage
	# 2) Charged burst crit (e.g. Irene Gunblazed): max 10% chance for 2.25x damage
	var is_critical: bool = false
	var crit_roll_chance: float = 0.0
	if _is_irene() and prompt_name != "" and prompt_name != "__parry":
		crit_roll_chance = 0.12
	elif _cur_hit_crit_chance > 0.0:
		crit_roll_chance = minf(0.10, _cur_hit_crit_chance)
	if crit_roll_chance > 0.0 and randf() < crit_roll_chance:
		is_critical = true
		amount = maxi(int(round(float(amount) * 2.25)), amount + 1)
		passive_triggered.emit("★ IRENE PASSIVE: 2.25X CRITICAL HIT! ★", Color(1.0, 0.85, 0.20))
	# Agent upgrade CRIT: an extra chance for a 1.75x critical on any hit.
	if not is_critical and Global.stat_crit_chance() > 0.0 and randf() < Global.stat_crit_chance():
		is_critical = true
		amount = maxi(int(round(float(amount) * 1.75)), amount + 1)

	# Breaker cracks panel beneath hit enemy
	if "breaker" in pname_low:
		crack_panel(int(e["row"]), int(e["col"]))
	if ("breaker" in pname_low or pname_low == "sword") and bool(e.get("alive", false)) and int(e["hp"]) - amount > 0:
		knockback_enemy(int(e["index"]), 1)

	# Build Enemy System Break Gauge (Weaknesses, Parries, Reactions, and Charged hits fill it fast!)
	var brk_gain: float = 0.0
	if prompt_name == "__parry" or counter_landed:
		brk_gain += 45.0
	elif pname_low == "gunblazed":
		brk_gain += 8.0
	elif _cur_hit_charged or is_pa:
		brk_gain += 38.0
	elif prompt_name != "":
		brk_gain += 22.0
	else:
		brk_gain += 4.0 if _is_irene() else 8.0
	if is_weak_hit:
		brk_gain += 5.0 if pname_low == "gunblazed" else 22.0
	brk_gain += reaction_break_bonus
	if not _in_reaction_splash:
		_add_enemy_break(e, brk_gain, e_pos)

	# OVERLOAD chain splash damage to all other living enemies
	if overload_splash_dmg > 0 and not _in_reaction_splash:
		_in_reaction_splash = true
		for oi in range(enemies.size()):
			if oi != idx and enemies[oi].get("alive", false):
				var oe_pos := grid_to_world_3d(int(enemies[oi]["row"]), int(enemies[oi]["col"])) + Vector3(0.0, 1.35, 0.0)
				spawn_affinity_callout_3d(oe_pos + Vector3(0.0, 0.45, 0.0), "⚡ CHAIN -%d" % overload_splash_dmg, Color(1.0, 0.90, 0.25))
				_damage_enemy(oi, overload_splash_dmg, "Overload", "", false, false, false)
		_in_reaction_splash = false

	# Boss single-hit anti-one-shot cap (regular viruses remain uncapped)
	if bool(e.get("boss", false)):
		var boss_cap_ratio: float = 0.016 if pname_low == "gunblazed" else (0.18 if is_pa else 0.14)
		var boss_cap_floor: int = 16 if pname_low == "gunblazed" else 28
		var boss_hit_cap: int = maxi(boss_cap_floor, int(round(float(e["max_hp"]) * boss_cap_ratio)))
		amount = mini(amount, boss_hit_cap)

	e["hp"] -= amount
	if int(e["hp"]) > 0 and bool(e.get("boss", false)) and not bool(e.get("phase2_triggered", false)) and float(e["hp"]) <= float(e["max_hp"]) * 0.50:
		if bool(current_config.get("retreat_at_half", false)):
			e["phase2_triggered"] = true
			_clear_telegraphs()
			spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.72, 0.0), "◌ LACUNA SLIPPED INTO THE VOID...", Color(0.85, 0.65, 1.0))
			for _re in enemies:
				_re["alive"] = false
				_re["is_attacking"] = false
				_re["counter_window"] = 0.0
				var _rs: AnimatedSprite3D = _re.get("sprite", null) as AnimatedSprite3D
				if is_instance_valid(_rs):
					var _rtw: Tween = create_tween()
					_rtw.tween_property(_rs, "modulate:a", 0.0, 0.45)
					_rtw.tween_callback(_rs.queue_free)
			_check_battle_victory()
			return
		e["phase2_triggered"] = true
		e["fire_interval"] = maxf(1.35, float(e["fire_interval"]) * 0.84)
		e["move_interval"] = maxf(1.4, float(e["move_interval"]) * 0.86)
		e["break_timer"] = 0.0
		add_trauma(0.45)
		SoundManager.play_advance()
		spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.72, 0.0), "▲ OVERDRIVE PHASE! ▲", Color(1.0, 0.35, 0.25))
		passive_triggered.emit("▲ %s ENTERED OVERDRIVE! ATTACKS FASTER!" % str(e.get("name", "BOSS")).to_upper(), Color(1.0, 0.38, 0.28))
		_ensure_enemy_specials().on_boss_phase2_entered(e)
	if _tut_keep_alive and int(e["hp"]) < 18:
		e["hp"] = 18
	# Portrait-phone-tuned trauma: subtle for routine burst projectiles, punchy for heavy/crit hits.
	if is_critical:
		add_trauma(0.75)
	elif prompt_name != "" or _cur_hit_charged or counter_landed or is_pa:
		add_trauma(0.22)
	else:
		add_trauma(0.025 if _is_irene() else 0.06)
		_vibrate(15, 0.5)
	SoundManager.play_hit()
	# Juice: layered thump under every hit, a big one when an order or critical lands.
	if is_critical:
		SoundManager.play_critical_hit()
		SoundManager.play_impact_heavy()
		SoundManager.react_bgm_cue(-6.5, 0.25, 4.0, 3.5, 20000.0, 0.0)
		_vibrate(30, 1.0)
		spawn_critical_callout_3d(e_pos, amount)
		_play_enemy_critical_attacked_fx(e, e_pos)
		_trigger_critical_shoulder_cam(e)
	elif prompt_name != "":
		SoundManager.play_impact_heavy()
		_vibrate(18, 0.6)
	else:
		SoundManager.play_impact_light()

	# Impact Frame Trigger for Agent Ultimates & Super Combos:
	var is_agent_ultimate: bool = (prompt_name in ["Gunblazed", "Checkmate", "Bulwark Sweep", "Charged Buster"]) or (_cur_hit_charged and prompt_name == "")
	var allow_impact: bool = true
	if prompt_name == "Gunblazed":
		if _gunblazed_impact_used:
			allow_impact = false
		else:
			_gunblazed_impact_used = true
	var impact_triggered: bool = false
	if allow_impact and (is_agent_ultimate or is_critical or is_pa):
		impact_triggered = true
		var ult_accent: Color = Color(1.0, 0.72, 0.22)
		if prompt_name == "Gunblazed" or _is_irene():
			ult_accent = Color(1.0, 0.65, 0.18) if not is_critical else Color(1.0, 0.90, 0.25)
		elif prompt_name == "Checkmate" or _is_sera():
			ult_accent = Color(0.95, 0.25, 0.45)
		elif prompt_name == "Bulwark Sweep" or _is_rook():
			ult_accent = Color(0.25, 0.95, 0.85)
		elif is_pa:
			ult_accent = PromptData.TAG_COLORS.get(prompt_tag, Color(1.0, 0.85, 0.25))
		trigger_ultimate_impact_frame(e_pos, ult_accent, prompt_name)
	
	if is_prompt_active and not is_agent_ultimate and prompt_name != "" and prompt_name != "__parry":
		is_prompt_active = false
	if is_critical:
		if prompt_name != "":
			prompt_hit_triggered.emit(e["name"], maxi(0, e["hp"]), amount, prompt_name)
	elif prompt_name != "":
		prompt_hit_triggered.emit(e["name"], maxi(0, e["hp"]), amount, prompt_name)
		if pname_low == "gunblazed":
			var vfx_gb: ArenaVfxSpawner = _ensure_vfx()
			if not vfx_gb.should_throttle_callout("__gunblazed_hdr", 650):
				spawn_prompt_hit_3d(e_pos, prompt_name, prompt_tag, amount, is_combo or counter_landed or is_weak_hit or is_pa)
			else:
				vfx_gb.spawn_burst_damage_3d(e_pos, amount, Color(1.0, 0.82, 0.25), false)
		else:
			spawn_prompt_hit_3d(e_pos, prompt_name, prompt_tag, amount, is_combo or counter_landed or is_weak_hit or is_pa)
		if not impact_triggered and not is_hit_stop_active and prompt_name != "Checkmate" and prompt_name != "Gunblazed":
			_trigger_impact_zoom_pause(e, is_combo or counter_landed or is_weak_hit or is_pa or (e["hp"] <= 0))
		spawn_impact_sparks(e_pos, Color(1.0, 0.85, 0.2) if (is_combo or counter_landed or is_weak_hit or is_pa or amount >= 40) else Color(0.2, 0.9, 1.0), 28)
	else:
		# SFV projectile rule: routine basic shots give ZERO hit-stop so rapid gunfire stays silky-smooth!
		if not impact_triggered and (counter_landed or is_pa) and not is_hit_stop_active:
			_trigger_impact_zoom_pause(e, true)
		elif not impact_triggered and _cur_hit_charged and not is_hit_stop_active:
			hit_stop(0.05)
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
		var tw_ghost = create_tween().set_ignore_time_scale(true)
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
		if not bool(current_config.get("is_sandbox", false)):
			Global.record_enemy_intel(str(e.get("id", "")), "defeated")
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

func _resolve_auto_lanes(config: Dictionary) -> int:
	if bool(config.get("boss", false)):
		return 4
	var e_defs: Variant = config.get("enemies", [])
	if e_defs is Array:
		var arr: Array = e_defs as Array
		if arr.size() >= 4:
			return 4
		for item in arr:
			if item is Array and not (item as Array).is_empty():
				var vid: String = str((item as Array)[0])
				if bool(VirusDatabase.get_virus(vid).get("boss", false)):
					return 4
				if (item as Array).size() >= 3 and int((item as Array)[2]) >= 3:
					return 4
	var traps_v: Variant = config.get("traps", {})
	if traps_v is Dictionary:
		for tk in (traps_v as Dictionary).keys():
			var parts: PackedStringArray = str(tk).replace("_", ",").split(",")
			if parts.size() >= 2 and int(parts[1]) >= 3:
				return 4
	return 3

func _calculate_buster_rank() -> String:
	var score: int = 8
	var is_boss_fight: bool = bool(current_config.get("boss", false))
	if not is_boss_fight:
		for _e in enemies:
			if bool(_e.get("boss", false)):
				is_boss_fight = true
				break
	var t_gold: float = 60.0 if is_boss_fight else 25.0
	var t_silver: float = 90.0 if is_boss_fight else 42.0
	var t_slow: float = 115.0 if is_boss_fight else 58.0
	var t_very_slow: float = 140.0 if is_boss_fight else 75.0
	if battle_elapsed_time <= t_gold:
		score += 2
	elif battle_elapsed_time <= t_silver:
		score += 1
	elif battle_elapsed_time > t_very_slow:
		score -= 2
	elif battle_elapsed_time > t_slow:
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
	score += mini(3, _battle_style_events)
	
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
		SoundManager.stop_battle_bgm(0.9)
		var is_sandbox := bool(current_config.get("is_sandbox", false))
		var is_tut := bool(current_config.get("is_tutorial", false))
		if not is_sandbox and not is_tut:
			Global.record_battle_prompt_telemetry(_battle_prompts_cast, true)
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
		var rew_tokens := 0 if is_sandbox else int(round(float(base_tokens) * rank_mult))
		var rew_exp := 0 if is_sandbox else int(round(float(base_exp) * rank_mult))
		if not is_sandbox and not bool(current_config.get("is_tutorial", false)):
			var perk_tok_mult: float = 1.0 + float(TokenEconomyService.get_equipped_perk_totals().get("token_mult", 0.0))
			rew_tokens = int(round(float(rew_tokens) * NetHubBuffService.get_battle_token_mult() * perk_tok_mult))
			rew_exp = int(round(float(rew_exp) * NetHubBuffService.get_battle_exp_mult()))
		if _keepsake_active and not is_sandbox and rew_tokens > 0:
			rew_tokens *= 2
		var rew_chip = "" if is_sandbox else current_config.get("reward", "Cannon")
		var mat_drops: Dictionary = {}
		var bonus_loot_label: String = ""
		if rew_tokens > 0:
			Global.award_tokens(rew_tokens, "Tensor Grid Victory (Rank %s)" % rank)
		var lvl_res: Dictionary = Global.add_exp(rew_exp) if rew_exp > 0 else {"leveled_up": false, "new_level": Global.level, "hp_gained": 0}
		if rew_chip != "":
			Global.add_prompt_to_collection(rew_chip, 1)
		if not is_sandbox and not is_tut:
			var boost_v: Dictionary = TokenEconomyService.consume_victory_boosters()
			mat_drops = PromptUpgradeService.roll_battle_materials(enemies, bool(current_config.get("boss", false)))
			if bool(boost_v.get("double_mats", false)):
				for mk in mat_drops.keys():
					var extra_q: int = int(mat_drops[mk])
					PromptUpgradeService.add_material(str(mk), extra_q)
					mat_drops[mk] = extra_q * 2
				bonus_loot_label = "◈ 2× MAGNET"
			var g_mats_var: Variant = current_config.get("guaranteed_mats", {})
			if g_mats_var is Dictionary:
				for gmk in (g_mats_var as Dictionary).keys():
					var gqty: int = int(g_mats_var[gmk])
					if gqty > 0:
						PromptUpgradeService.add_material(str(gmk), gqty)
						mat_drops[gmk] = int(mat_drops.get(gmk, 0)) + gqty
			if rank in ["S", "9"]:
				var bonus_mid: String = "flux_coil" if bool(current_config.get("boss", false)) else "data_shard"
				PromptUpgradeService.add_material(bonus_mid, 1)
				mat_drops[bonus_mid] = int(mat_drops.get(bonus_mid, 0)) + 1
				var b_txt: String = "+1 %s (Rank %s)" % [PromptUpgradeService.get_material_name(bonus_mid), rank]
				bonus_loot_label = (bonus_loot_label + " · " + b_txt) if bonus_loot_label != "" else b_txt
			NetHubBuffService.consume_battle_buff_charges()
		
		if not is_sandbox:
			var area := str(current_config.get("area", "task"))
			if area == "boss":
				area = "core"
			Global.areas[area] = int(Global.areas.get(area, 0)) + 1
		SaveManager.save_game()
		
		var rewards_dict := {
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
			"counters": battle_counters_landed,
			"style_events": _battle_style_events,
			"bonus_loot_label": bonus_loot_label,
			"keepsake_active": _keepsake_active,
			"materials": mat_drops
		}
		var cameo_id := str(current_config.get("post_victory_cameo", ""))
		if cameo_id == "cloaked_lacuna":
			ArenaLacunaCameo.play(self, grid_to_world_3d(4, 1), func(): _finish_victory_sequence(rewards_dict))
		elif cameo_id == "dmz_lacuna_intrusion":
			var center_pos := (grid_to_world_3d(2, 1) + grid_to_world_3d(3, 1)) * 0.5
			ArenaLacunaCameo.play_dmz_intrusion(self, center_pos, func(): _finish_victory_sequence(rewards_dict))
		else:
			_finish_victory_sequence(rewards_dict)

func _finish_victory_sequence(rewards_dict: Dictionary) -> void:
	SoundManager.play_victory()
	_play_hero_victory_celebration()
	if _tut_shield:
		_clear_tut_move_highlight()
		_clear_tut_slowmo()
		tut_step = TutStep.DONE
		tutorial_step_changed.emit(TutStep.DONE, "", "")
	battle_won.emit(rewards_dict)

# --- ROOK KIT ---
func _is_rook() -> bool:
	return Global.get_character_id() == "rook"

func _fire_rook_anchor_shot() -> void:
	_ensure_kits()._fire_rook_anchor_shot()

func _fire_rook_bulwark_sweep() -> void:
	_ensure_kits()._fire_rook_bulwark_sweep()
