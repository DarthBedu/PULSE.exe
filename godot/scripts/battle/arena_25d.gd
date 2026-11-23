extends Node3D
class_name TensorArena25D

signal player_hit(damage: int, remaining_hp: int)
signal enemy_hit(enemy_idx: int, damage: int, remaining_hp: int)
signal enemy_defeated(enemy_idx: int, enemy_name: String)
signal battle_won(rewards: Dictionary)
signal battle_lost
signal combo_triggered(title: String, color: Color)
signal parry_success
signal threat_telegraphed(threat_name: String, duration: float)
signal prompt_hit_triggered(enemy_name: String, enemy_hp: int, damage: int, chip_name: String)

# Grid setup (Mega Man Star Force 3rd-Person Perspective: 3 Wide Lanes x 6 Deep Rows)
const LANES: int = 3
const COLS: int = 3
const ROWS: int = 6
const PLAYER_MAX_ROW: int = 2 # Rows 0, 1, 2 are Player territory (closer to camera)
const ENEMY_MIN_ROW: int = 3  # Rows 3, 4, 5 are Enemy territory (further away)
const PLAYER_MAX_COL: int = 2 # Left=0, Center=1, Right=2
const ENEMY_MIN_COL: int = 0

# Mega Man Star Force Scale: Big, chunky, expansive combat panels
const TILE_SPACING_X: float = 2.05
const TILE_SPACING_Z: float = 1.70

@export_group("Camera Tuning")
## Tilt angle in degrees (authentic Mega Man Star Force behind-the-back 3rd person perspective)
@export_range(15.0, 40.0, 0.5) var camera_pitch: float = 27.0:
	set(val):
		camera_pitch = val
		_apply_camera_config()

## Distance from camera to battle center
@export_range(4.0, 14.0, 0.1) var camera_distance: float = 8.8:
	set(val):
		camera_distance = val
		_apply_camera_config()

## Vertical target elevation (hero waist height)
@export_range(-1.0, 3.0, 0.1) var camera_target_y: float = 0.50:
	set(val):
		camera_target_y = val
		_apply_camera_config()

## Target Z offset (shifts camera look point forward)
@export_range(-2.0, 2.0, 0.05) var camera_target_z: float = 0.50:
	set(val):
		camera_target_z = val
		_apply_camera_config()

## Camera Field of View (immersive wide Star Force FOV)
@export_range(30.0, 85.0, 0.5) var camera_fov: float = 58.0:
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
var hero_shield_mesh: MeshInstance3D = null
var hero_charge_aura: Node3D = null
var hero_row: int = 1 # Start on mid row of player side
var hero_col: int = 1 # Start on center lane
var is_hero_moving: bool = false
var is_charging_buster: bool = false
var buster_charge_timer: float = 0.0
const BUSTER_CHARGE_MAX: float = 0.85
var hero_shield_active: bool = false

# Enemies: list of enemy dicts
var enemies: Array = []

# Projectiles: list of { "mesh": Node3D, "col": int, "damage": int, "speed": float, "is_charged": bool, "hit_indices": Array }
var active_projectiles: Array = []

# Trauma Camera Shake
var trauma: float = 0.0
var initial_cam_pos: Vector3
var initial_cam_rot: Vector3
var base_cam_pos: Vector3
var base_cam_rot: Vector3

# Panel Mesh storage [row][col]
var panel_nodes: Array = []
# Telegraph timers: { "key": { "row": r, "col": c, "time": t, "max": m, "damage": d, "mesh": node } }
var active_telegraphs: Dictionary = {}

# Compute dial in combat
var compute_pct: float = 0.0
const COMPUTE_FILL_RATE: float = 0.22 # ~4.5 seconds to 100%

# Current battle configuration
var current_config: Dictionary = {}
var is_battle_active: bool = true
var is_paused: bool = false

# Combo tracking
var last_chip_tag: String = ""

# Cinematic Attack Zoom & Split-Screen tracking
var is_prompt_active: bool = false
var active_prompt_name: String = ""
var is_cinematic_zoom_active: bool = false

func _ready() -> void:
	_apply_camera_config()
	get_viewport().size_changed.connect(update_camera_framing)
	_build_cyberspace_backdrop()
	_build_3d_grid_panels()
	_setup_hero_shield_mesh()
	_spawn_hero_billboard()
	
	if current_config.is_empty():
		setup_battle({
			"name": "Trojan Simulation",
			"enemies": [["trojan_tut", 4, 1]],
			"tokens": 25,
			"exp": 50,
			"reward": "Cannon"
		})

func set_paused(val: bool) -> void:
	is_paused = val

func setup_battle(config: Dictionary) -> void:
	current_config = config
	is_battle_active = true
	is_paused = false
	compute_pct = 50.0 # start at 50% ready
	last_chip_tag = ""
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
	for i in range(enemy_defs.size()):
		var def = enemy_defs[i]
		var v_id = def[0]
		var r = 4
		var c = 1
		if def.size() >= 3:
			if def[1] >= 3: # Legacy format [id, col_3to5, row_0to2]
				r = def[1]
				c = clampi(def[2], 0, LANES - 1)
			else:
				r = clampi(def[1], ENEMY_MIN_ROW, ROWS - 1)
				c = clampi(def[2], 0, LANES - 1)
		_spawn_enemy(i, v_id, r, c)
	
	# Reset hero pos
	hero_row = 1 # Mid player row
	hero_col = 1 # Center lane
	_update_hero_position_immediate()
	if hero_sprite:
		hero_sprite.play("idle")

func _process(delta: float) -> void:
	if not is_battle_active or is_paused:
		return
	
	# Compute dial progression
	compute_pct = minf(100.0, compute_pct + delta * COMPUTE_FILL_RATE * 100.0)
	
	# Buster charge update
	if is_charging_buster:
		buster_charge_timer = minf(BUSTER_CHARGE_MAX, buster_charge_timer + delta)
		var is_max = (buster_charge_timer >= BUSTER_CHARGE_MAX)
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
	
	# Update active projectiles
	_update_projectiles(delta)
	
	# Update telegraphs
	_update_telegraphs(delta)
	
	# Update active enemies AI
	_update_enemies_ai(delta)
	
	# Update dynamic panel glows
	_update_panel_visuals(delta)
	
	# Camera trauma decay
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - delta * 2.8)
		var shake = trauma * trauma
		camera.position = base_cam_pos + Vector3(
			randf_range(-0.18, 0.18) * shake,
			randf_range(-0.12, 0.12) * shake,
			randf_range(-0.18, 0.18) * shake
		)
		camera.rotation_degrees = base_cam_rot + Vector3(
			randf_range(-1.4, 1.4) * shake,
			randf_range(-1.8, 1.8) * shake,
			randf_range(-1.0, 1.0) * shake
		)
	else:
		camera.position = base_cam_pos
		camera.rotation_degrees = base_cam_rot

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
	
	backdrop_mesh.position = Vector3(0.0, 4.2, -15.5)
	backdrop_mesh.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
	
	var qm = backdrop_mesh.mesh as QuadMesh
	if not qm:
		qm = QuadMesh.new()
		backdrop_mesh.mesh = qm
	qm.size = Vector2(38.0, 24.0)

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

# --- 3D MEGA MAN STAR FORCE GRID PANEL GENERATION ---
func _build_3d_grid_panels() -> void:
	for child in panels_root.get_children():
		child.queue_free()
	panel_nodes.clear()
	
	# Solid Under-Platform Backing Plate
	var backing = MeshInstance3D.new()
	backing.name = "GridBackingPlate"
	var b_box = BoxMesh.new()
	b_box.size = Vector3(float(LANES) * TILE_SPACING_X + 0.40, 0.10, float(ROWS) * TILE_SPACING_Z + 0.40)
	backing.mesh = b_box
	var back_mat = StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.012, 0.022, 0.048, 1.0)
	back_mat.metallic = 0.0
	back_mat.roughness = 1.0
	backing.material_override = back_mat
	backing.position = Vector3(0.0, -0.22, 0.0)
	panels_root.add_child(backing)
	
	for r in range(ROWS):
		var row_arr = []
		for c in range(LANES):
			var is_player = (r <= PLAYER_MAX_ROW)
			var tile_group = Node3D.new()
			tile_group.position = grid_to_world_3d(r, c)
			
			# 1. Solid 3D Base Slab (Star Force heavy combat platform)
			var slab = MeshInstance3D.new()
			var s_box = BoxMesh.new()
			s_box.size = Vector3(1.95, 0.22, 1.62)
			slab.mesh = s_box
			var slab_mat = StandardMaterial3D.new()
			slab_mat.metallic = 0.0
			slab_mat.roughness = 0.88
			slab_mat.albedo_color = Color(0.04, 0.16, 0.38, 1.0) if is_player else Color(0.38, 0.05, 0.09, 1.0)
			slab.material_override = slab_mat
			slab.position = Vector3(0.0, -0.11, 0.0)
			tile_group.add_child(slab)
			
			# 2. Solid Top Face Plate (100% opaque Battle Network / Star Force tile surface)
			var plate = MeshInstance3D.new()
			var box = BoxMesh.new()
			box.size = Vector3(1.88, 0.02, 1.56)
			plate.mesh = box
			var mat = StandardMaterial3D.new()
			mat.metallic = 0.0
			mat.roughness = 0.82
			if is_player:
				mat.albedo_color = Color(0.12, 0.48, 0.88, 1.0) # Solid cyan-blue
			else:
				mat.albedo_color = Color(0.85, 0.16, 0.26, 1.0) # Solid ruby-red
			plate.material_override = mat
			plate.position = Vector3(0.0, 0.005, 0.0)
			tile_group.add_child(plate)
			
			# 3. High-Tech Inset Neon Bevel Rim Border
			var rim = MeshInstance3D.new()
			var rim_box = BoxMesh.new()
			rim_box.size = Vector3(1.90, 0.015, 1.58)
			rim.mesh = rim_box
			var rim_mat = StandardMaterial3D.new()
			rim_mat.albedo_color = Color(0.3, 0.95, 1.0) if is_player else Color(1.0, 0.35, 0.45)
			rim_mat.emission_enabled = true
			rim_mat.emission = Color(0.2, 0.95, 1.0) if is_player else Color(1.0, 0.25, 0.38)
			rim_mat.emission_energy_multiplier = 0.35
			rim.material_override = rim_mat
			rim.position = Vector3(0.0, 0.015, 0.0)
			tile_group.add_child(rim)
			
			# 4. Center Glowing Circuit Core
			var core = MeshInstance3D.new()
			var core_box = BoxMesh.new()
			core_box.size = Vector3(1.36, 0.01, 1.08)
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
				"col": c
			})
		panel_nodes.append(row_arr)

func _update_panel_visuals(_delta: float) -> void:
	var t = Time.get_ticks_msec() * 0.006
	for r in range(ROWS):
		for c in range(LANES):
			if r >= panel_nodes.size() or c >= panel_nodes[r].size():
				continue
			var p = panel_nodes[r][c]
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
				p["rim_mat"].emission_energy_multiplier = 0.50
			else:
				p["core_mat"].emission_energy_multiplier = 0.10
				p["rim_mat"].emission_energy_multiplier = 0.20

## Mega Man Star Force Coordinates:
## c = 0 (Left), 1 (Center), 2 (Right) mapped across X
## r = 0..2 (Player Territory, closest to camera, +Z)
## r = 3..5 (Enemy Territory, further away into distance, -Z)
func grid_to_world_3d(r: int, c: int) -> Vector3:
	var x = (float(c) - 1.0) * TILE_SPACING_X
	var z = -(float(r) - 2.5) * TILE_SPACING_Z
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
	var c: int = roundi(hit_world.x / TILE_SPACING_X + 1.0)
	var r: int = roundi(2.5 - hit_world.z / TILE_SPACING_Z)
	
	if r >= 0 and r < ROWS and c >= 0 and c < LANES:
		return Vector2i(r, c)
	return Vector2i(-1, -1)

func _apply_camera_config() -> void:
	if not is_instance_valid(camera):
		camera = get_node_or_null("Camera3D")
	if not camera:
		return
	
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = camera_fov
	
	var pitch_rad = deg_to_rad(camera_pitch)
	var offset_y = camera_distance * sin(pitch_rad)
	var offset_z = camera_distance * cos(pitch_rad)
	
	initial_cam_pos = Vector3(0.0, camera_target_y + offset_y, camera_target_z + offset_z)
	initial_cam_rot = Vector3(-camera_pitch, 0.0, 0.0)
	base_cam_pos = initial_cam_pos
	base_cam_rot = initial_cam_rot
	
	update_camera_framing()

## Dynamically adapts the Star Force perspective framing to mobile screens
func update_camera_framing() -> void:
	if not is_instance_valid(camera):
		return
	
	base_cam_pos = initial_cam_pos
	base_cam_rot = initial_cam_rot
	
	if trauma <= 0.0:
		camera.position = base_cam_pos
		camera.rotation_degrees = base_cam_rot
	
	_update_backdrop_transform()

# --- JUICY 3D COMBAT VISUALS ---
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
	lbl.position = pos + Vector3(randf_range(-0.15, 0.15), 0.70, randf_range(-0.10, 0.10))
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
	get_tree().create_timer(0.70).timeout.connect(func(): parts.queue_free())
	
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
	get_tree().create_timer(0.45).timeout.connect(func(): parts.queue_free())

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
	
	hero_sprite = AnimatedSprite3D.new()
	hero_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	hero_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	hero_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	hero_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Large, prominent hero scale for 3rd-person Star Force view
	hero_sprite.pixel_size = 0.024
	hero_sprite.sprite_frames = _get_iris_sprite_frames()
	hero_sprite.animation = "idle"
	hero_sprite.play("idle")
	
	entities_root.add_child(hero_sprite)
	_update_hero_position_immediate()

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
		pos.y += 0.95
		hero_sprite.position = pos
		if hero_shield_mesh and is_instance_valid(hero_shield_mesh):
			hero_shield_mesh.position = pos

func move_hero_to(target_r: int, target_c: int) -> void:
	target_r = clampi(target_r, 0, PLAYER_MAX_ROW)
	target_c = clampi(target_c, 0, LANES - 1)
	step_hero(target_r - hero_row, target_c - hero_col)

## Step Hero in 3rd person:
## d_row = +1: move forward towards enemy (from row 0 to 1, or 1 to 2)
## d_row = -1: move backward towards camera (from row 2 to 1, or 1 to 0)
## d_col = -1: move left lane
## d_col = +1: move right lane
func step_hero(d_row: int, d_col: int) -> void:
	if is_hero_moving or is_paused:
		return
	var nr = clampi(hero_row + d_row, 0, PLAYER_MAX_ROW)
	var nc = clampi(hero_col + d_col, 0, LANES - 1)
	if nr == hero_row and nc == hero_col:
		return
	
	hero_row = nr
	hero_col = nc
	is_hero_moving = true
	SoundManager.play_select()
	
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
	target_pos.y += 0.95
	
	var tween = create_tween()
	tween.tween_property(hero_sprite, "position", target_pos, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if hero_shield_mesh and is_instance_valid(hero_shield_mesh):
		create_tween().tween_property(hero_shield_mesh, "position", target_pos, 0.10)
	
	tween.tween_callback(func():
		is_hero_moving = false
		if is_battle_active and hero_sprite and not is_charging_buster:
			hero_sprite.play("idle")
	)

# --- BUSTER ATTACKS ---
func start_charging_buster() -> void:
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
	if not is_battle_active or not is_charging_buster:
		return
	is_charging_buster = false
	var is_charged = (buster_charge_timer >= BUSTER_CHARGE_MAX)
	buster_charge_timer = 0.0
	
	if is_instance_valid(hero_charge_aura):
		hero_charge_aura.queue_free()
		hero_charge_aura = null
	
	if hero_sprite:
		hero_sprite.modulate = Color.WHITE
		hero_sprite.play("shoot")
		
		var orig_pos = hero_sprite.position
		var tw_recoil = create_tween()
		tw_recoil.tween_property(hero_sprite, "position:z", orig_pos.z + (0.12 if is_charged else 0.06), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_recoil.tween_property(hero_sprite, "position:z", orig_pos.z, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
		get_tree().create_timer(0.25).timeout.connect(func():
			if is_battle_active and hero_sprite and not is_hero_moving:
				hero_sprite.play("idle")
		)
	
	_spawn_muzzle_flash(hero_row, hero_col, is_charged)
	
	var dmg = 45 if is_charged else (10 + Global.buster_power_count * 2)
	spawn_3d_buster_projectile(hero_row, hero_col, dmg, is_charged)
	if is_charged:
		add_trauma(0.25)
		SoundManager.play_charged()
	else:
		SoundManager.play_shoot()

func spawn_3d_buster_projectile(row: int, col: int, damage: int, is_charged: bool, is_prompt: bool = false, is_spread: bool = false) -> void:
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
	
	var proj_speed = 24.0 if is_charged else 20.0
	active_projectiles.append({
		"mesh": proj_node,
		"col": col,
		"damage": damage,
		"speed": proj_speed,
		"is_charged": is_charged,
		"is_prompt": is_prompt,
		"is_spread": is_spread,
		"hit_indices": []
	})

func _update_projectiles(delta: float) -> void:
	var to_remove = []
	var min_z = grid_to_world_3d(ROWS - 1, 0).z - 2.5 # Past enemy back row
	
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
				_damage_enemy(e["index"], p["damage"])
				
				# Spread splash damage
				if p.get("is_spread", false):
					for other_e in enemies:
						if other_e["alive"] and other_e["index"] != e["index"]:
							if abs(other_e["col"] - p["col"]) == 1 or abs(other_e["row"] - e["row"]) == 1:
								_damage_enemy(other_e["index"], p["damage"])
					var splash_pos = grid_to_world_3d(e["row"], e["col"])
					splash_pos.y += 1.10
					spawn_impact_sparks(splash_pos, Color(1.0, 0.4, 0.85), 22)
				
				if not p["is_charged"]:
					p["mesh"].queue_free()
					to_remove.append(i)
					break
		
		# Out of bounds check -> Miss!
		if p["mesh"].position.z < min_z:
			if p["hit_indices"].is_empty():
				var miss_pos = Vector3(grid_to_world_3d(0, p["col"]).x, 0.85, min_z + 0.8)
				spawn_floating_text(miss_pos, "MISS", Color(0.70, 0.85, 0.95, 0.9))
				if p.get("is_prompt", false):
					_restore_camera_from_zoom()
			p["mesh"].queue_free()
			to_remove.append(i)
	
	to_remove.sort()
	to_remove.reverse()
	for idx in to_remove:
		if idx >= 0 and idx < active_projectiles.size():
			active_projectiles.remove_at(idx)

# --- PROMPT CHIP CASTING ---
func cast_prompt(prompt_id: String) -> bool:
	if not is_battle_active or compute_pct < 50.0:
		return false
	
	compute_pct = maxf(0.0, compute_pct - 50.0)
	var pinfo = PromptData.get_prompt(prompt_id)
	var p_type = pinfo.get("type", "")
	var p_tag = pinfo.get("tag", "Strike")
	var dmg = pinfo.get("dmg", pinfo.get("damage", 40))
	var p_name = pinfo.get("name", prompt_id)
	
	var p_lower = prompt_id.to_lower()
	if p_type == "":
		if "cannon" in p_lower or "tensor beam" in p_lower: p_type = "buster"
		elif "quickshot" in p_lower or "token stream" in p_lower: p_type = "quickshot"
		elif "spread" in p_lower or "multi-head" in p_lower: p_type = "spread"
		elif "sword" in p_lower or "zero-shot" in p_lower: p_type = "sword"
		elif "heal" in p_lower or "checkpoint" in p_lower or "restore" in p_lower: p_type = "heal"
		elif "barrier" in p_lower or "guardrail" in p_lower or "guard" in p_lower: p_type = "defense"
		elif "freeze" in p_lower or "snooze" in p_lower or "rate limit" in p_lower: p_type = "freeze"
		elif "jump" in p_lower or "latent warp" in p_lower: p_type = "jump"
		elif "bomb" in p_lower or "adversarial" in p_lower: p_type = "bomb"
		else: p_type = "buster"
	
	# Activate cinematic attack zoom
	is_prompt_active = true
	active_prompt_name = p_name
	_zoom_camera_to_player()
	
	# Combo evaluation
	_check_prompt_combo(p_tag)
	
	match p_type:
		"buster":
			if hero_sprite:
				hero_sprite.play("shoot")
			spawn_3d_buster_projectile(hero_row, hero_col, dmg, true, true, false)
			SoundManager.play_charged()
		"quickshot":
			if hero_sprite:
				hero_sprite.play("shoot")
			for shot_i in range(3):
				get_tree().create_timer(shot_i * 0.09).timeout.connect(func():
					if is_battle_active:
						spawn_3d_buster_projectile(hero_row, hero_col, 16, false, true, false)
						SoundManager.play_shoot()
				)
		"spread":
			if hero_sprite:
				hero_sprite.play("shoot")
			spawn_3d_buster_projectile(hero_row, hero_col, dmg, false, true, true)
			SoundManager.play_charged()
		"sword":
			if hero_sprite:
				hero_sprite.play("sword")
			_execute_sword_slash(hero_row + 1, hero_col, dmg, true)
		"heal":
			Global.heal_hp(dmg)
			_spawn_heal_vfx(hero_row, hero_col)
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"defense":
			_activate_barrier(3.5)
			SoundManager.play_barrier()
			_restore_camera_from_zoom()
		"freeze":
			_freeze_all_enemies(2.5)
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"jump":
			_execute_latent_warp()
			SoundManager.play_advance()
			_restore_camera_from_zoom()
		"bomb":
			_execute_adversarial_bomb(dmg)
		_:
			spawn_3d_buster_projectile(hero_row, hero_col, dmg, false, true, false)
	
	return true

func _execute_latent_warp() -> void:
	var candidate_rows = [0, 1, 2]
	var candidate_cols = [0, 1, 2]
	candidate_rows.shuffle()
	candidate_cols.shuffle()
	for r in candidate_rows:
		for c in candidate_cols:
			if r != hero_row or c != hero_col:
				hero_row = r
				hero_col = c
				_update_hero_position_immediate()
				_spawn_tile_step_ring(hero_row, hero_col, Color(0.9, 0.4, 1.0))
				spawn_floating_text(hero_sprite.position, "WARP!", Color(0.8, 0.4, 1.0))
				return

func _execute_adversarial_bomb(dmg: int) -> void:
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
				_damage_enemy(e["index"], dmg)
				hit_any = true
		if not hit_any:
			spawn_floating_text(target_pos, "MISS", Color(0.70, 0.85, 0.95, 0.9))
			_restore_camera_from_zoom()
	)

func _zoom_camera_to_player() -> void:
	if not is_instance_valid(camera):
		return
	is_cinematic_zoom_active = true
	var p_pos = grid_to_world_3d(hero_row, hero_col)
	var zoom_target = Vector3(
		p_pos.x * 0.40,
		base_cam_pos.y * 0.75,
		p_pos.z + 3.2 # Close over-the-shoulder view in Star Force scale
	)
	var tw = create_tween()
	tw.tween_property(camera, "position", zoom_target, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _restore_camera_from_zoom() -> void:
	if not is_cinematic_zoom_active or not is_instance_valid(camera):
		is_prompt_active = false
		return
	var tw = create_tween()
	tw.tween_property(camera, "position", base_cam_pos, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		is_cinematic_zoom_active = false
		is_prompt_active = false
	)

func _check_prompt_combo(cur_tag: String) -> void:
	if last_chip_tag != "":
		if last_chip_tag == "Boost" and cur_tag == "Strike":
			combo_triggered.emit("⚡ COMBO: BOOST > STRIKE (+50% DMG!)", Color(1.0, 0.85, 0.2))
			SoundManager.play_advance()
		elif last_chip_tag == "Disrupt" and cur_tag == "Strike":
			combo_triggered.emit("⚡ COMBO: DISRUPT > STRIKE (STUN!)", Color(0.3, 1.2, 0.6))
			_freeze_all_enemies(1.5)
			SoundManager.play_advance()
		elif last_chip_tag == "Guard" and cur_tag == "Patch":
			combo_triggered.emit("⚡ COMBO: GUARD > PATCH (+25 HP BONUS)", Color(0.2, 0.9, 1.0))
			Global.heal_hp(25)
			SoundManager.play_advance()
	last_chip_tag = cur_tag

func _execute_sword_slash(target_row: int, target_col: int, damage: int, is_prompt: bool = false) -> void:
	SoundManager.play_sword()
	add_trauma(0.35)
	
	var arc = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(2.1, 0.5, 0.8) # Wide Star Force hard-light blade
	arc.mesh = box
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.9, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.9, 1.0)
	mat.emission_energy_multiplier = 3.5
	arc.material_override = mat
	var target_pos = grid_to_world_3d(clampi(target_row, 0, ROWS - 1), target_col)
	target_pos.y += 0.95
	arc.position = target_pos
	projectiles_root.add_child(arc)
	
	var hit_any = false
	for e in enemies:
		if e["alive"] and e["col"] == target_col and (e["row"] == target_row or e["row"] == target_row + 1):
			_damage_enemy(e["index"], damage)
			hit_any = true
	
	if not hit_any:
		var miss_pos = target_pos
		miss_pos.y += 0.35
		spawn_floating_text(miss_pos, "MISS", Color(0.70, 0.85, 0.95, 0.9))
		if is_prompt:
			_restore_camera_from_zoom()
	
	var tween = create_tween()
	tween.tween_property(arc, "scale", Vector3(1.5, 1.5, 1.5), 0.15)
	tween.tween_callback(func():
		arc.queue_free()
		if hero_sprite and is_battle_active and not is_hero_moving:
			hero_sprite.play("idle")
	)

func _activate_barrier(duration: float) -> void:
	hero_shield_active = true
	if hero_sprite:
		hero_sprite.modulate = Color(0.5, 1.5, 2.0)
	get_tree().create_timer(duration).timeout.connect(func():
		hero_shield_active = false
		if is_instance_valid(hero_sprite):
			hero_sprite.modulate = Color.WHITE
	)

func _freeze_all_enemies(duration: float) -> void:
	for e in enemies:
		if e["alive"]:
			e["frozen_timer"] = duration
			if is_instance_valid(e["sprite"]):
				e["sprite"].modulate = Color(0.4, 0.7, 1.8)

# --- PARRY & DEFENSE ---
func trigger_guard() -> void:
	if is_paused:
		return
	hero_shield_active = true
	SoundManager.play_barrier()
	
	if hero_shield_mesh and is_instance_valid(hero_shield_mesh):
		hero_shield_mesh.visible = true
		hero_shield_mesh.position = hero_sprite.position if hero_sprite else Vector3.ZERO
		hero_shield_mesh.scale = Vector3(0.5, 0.5, 0.5)
		create_tween().tween_property(hero_shield_mesh, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	if hero_sprite:
		hero_sprite.modulate = Color(0.8, 1.4, 2.0)
	
	var parried = false
	for k in active_telegraphs.keys():
		var t = active_telegraphs[k]
		if t["row"] == hero_row and t["col"] == hero_col:
			if t["time"] <= 0.45:
				parried = true
				break
	
	if parried:
		add_trauma(0.45)
		SoundManager.play_parry()
		parry_success.emit()
		var h_pos = grid_to_world_3d(hero_row, hero_col)
		_spawn_parry_shockwave(h_pos)
		spawn_floating_text(h_pos, "★ PARRY COUNTER! ★", Color(0.3, 1.4, 0.6), true)
		_clear_telegraphs_on_tile(hero_row, hero_col)
	
	get_tree().create_timer(0.4).timeout.connect(func():
		hero_shield_active = false
		if is_instance_valid(hero_shield_mesh):
			hero_shield_mesh.visible = false
		if is_instance_valid(hero_sprite):
			hero_sprite.modulate = Color.WHITE
	)

# --- ENEMIES & AI ---
func _spawn_enemy(idx: int, v_id: String, row: int, col: int) -> void:
	var v_data = VirusDatabase.get_virus(v_id)
	var art_id = v_data.get("art", v_id)
	var v_frames = BnAtlas.get_virus_frames(art_id)
	
	var spr = AnimatedSprite3D.new()
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Towering boss proportions in Star Force scale
	spr.pixel_size = 0.022
	spr.sprite_frames = v_frames
	spr.animation = "idle"
	spr.play("idle")
	
	var pos = grid_to_world_3d(row, col)
	pos.y += 1.35
	spr.position = pos
	entities_root.add_child(spr)
	
	# Floating 3D HP Label above enemy
	var hp_lbl = Label3D.new()
	hp_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_lbl.text = "%d HP" % v_data.get("hp", 40)
	hp_lbl.font_size = 22
	hp_lbl.modulate = Color(1.0, 0.4, 0.45)
	hp_lbl.outline_modulate = Color.BLACK
	hp_lbl.outline_size = 4
	hp_lbl.position = Vector3(0, 1.45, 0)
	spr.add_child(hp_lbl)
	
	var enemy_record = {
		"index": idx,
		"id": v_id,
		"name": v_data.get("name", "Virus"),
		"hp": v_data.get("hp", 40),
		"max_hp": v_data.get("hp", 40),
		"dmg": v_data.get("dmg", 10),
		"row": row,
		"col": col,
		"fire_timer": randf_range(1.5, 2.5),
		"fire_interval": v_data.get("fire", 2.6),
		"telegraph_dur": v_data.get("telegraph", 1.3),
		"move_timer": randf_range(1.5, 3.0),
		"move_interval": v_data.get("move", 2.0),
		"alive": true,
		"sprite": spr,
		"hp_label": hp_lbl,
		"frozen_timer": 0.0,
		"is_moving": false,
		"is_attacking": false
	}
	enemies.append(enemy_record)

func _update_enemies_ai(delta: float) -> void:
	for e in enemies:
		if not e["alive"]:
			continue
		
		# Frozen state
		if e["frozen_timer"] > 0.0:
			e["frozen_timer"] -= delta
			if e["frozen_timer"] <= 0.0 and is_instance_valid(e["sprite"]):
				e["sprite"].modulate = Color.WHITE
			continue
		
		if e.get("is_attacking", false):
			continue
		
		# Movement AI
		e["move_timer"] -= delta
		if e["move_timer"] <= 0.0 and not e["is_moving"]:
			e["move_timer"] = randf_range(e["move_interval"] * 0.8, e["move_interval"] * 1.4)
			_step_enemy(e)
		
		# Attack AI
		e["fire_timer"] -= delta
		if e["fire_timer"] <= 0.0:
			e["fire_timer"] = e["fire_interval"]
			_start_enemy_attack(e)

func _step_enemy(e: Dictionary) -> void:
	var candidate_rows = [ENEMY_MIN_ROW, ENEMY_MIN_ROW + 1, ROWS - 1] # Rows 3, 4, 5
	var candidate_cols = [0, 1, 2] # Lanes Left, Center, Right
	candidate_rows.shuffle()
	candidate_cols.shuffle()
	
	var target_r = e["row"]
	var target_c = e["col"]
	for r in candidate_rows:
		for c in candidate_cols:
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
	
	e["row"] = target_r
	e["col"] = target_c
	e["is_moving"] = true
	
	var target_pos = grid_to_world_3d(target_r, target_c)
	target_pos.y += 1.35
	
	var tween = create_tween()
	tween.tween_property(e["sprite"], "position:y", target_pos.y + 0.6, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(e["sprite"], "position:x", target_pos.x, 0.18)
	tween.parallel().tween_property(e["sprite"], "position:z", target_pos.z, 0.18)
	tween.chain().tween_property(e["sprite"], "position:y", target_pos.y, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		e["is_moving"] = false
		_spawn_tile_step_ring(target_r, target_c, Color(1.0, 0.25, 0.4))
		if target_r < panel_nodes.size() and target_c < panel_nodes[target_r].size():
			var p_group = panel_nodes[target_r][target_c]["group"]
			var tw_panel = create_tween()
			p_group.scale.y = 1.25
			tw_panel.tween_property(p_group, "scale:y", 1.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)

func _start_enemy_attack(e: Dictionary) -> void:
	var e_id_lower = e["id"].to_lower()
	var is_trojan = ("trojan" in e_id_lower or "overlord" in e_id_lower)
	
	if is_trojan:
		_execute_trojan_dash(e)
	else:
		var t_col = e["col"]
		var t_dur = e["telegraph_dur"]
		threat_telegraphed.emit("%s ATK" % e["name"].to_upper(), t_dur)
		
		if is_instance_valid(e["sprite"]):
			e["sprite"].play("attack")
			get_tree().create_timer(0.4).timeout.connect(func():
				if is_instance_valid(e["sprite"]) and e["alive"]:
					e["sprite"].play("idle")
			)
		
		for r in range(PLAYER_MAX_ROW + 1):
			_create_telegraph_box(r, t_col, t_dur, e["dmg"])

## Trojan Dash Attack in Star Force Scale
func _execute_trojan_dash(e: Dictionary) -> void:
	if not e["alive"] or not is_battle_active or e.get("is_attacking", false):
		return
	
	var target_col = hero_col
	e["is_attacking"] = true
	e["is_moving"] = true
	
	if e["col"] != target_col:
		e["col"] = target_col
		var prep_pos = grid_to_world_3d(e["row"], target_col)
		prep_pos.y += 1.35
		var tw_align = create_tween()
		tw_align.tween_property(e["sprite"], "position:x", prep_pos.x, 0.14)
	
	var telegraph_dur = 1.0
	threat_telegraphed.emit("TROJAN DASH!", telegraph_dur)
	if is_instance_valid(e["sprite"]):
		e["sprite"].play("attack")
	
	for r in range(PLAYER_MAX_ROW + 1):
		_create_telegraph_box(r, target_col, telegraph_dur, e["dmg"])
	
	var orig_z = grid_to_world_3d(e["row"], target_col).z
	var tw_windup = create_tween()
	tw_windup.tween_property(e["sprite"], "position:z", orig_z - 0.45, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	SoundManager.play_charged()
	
	get_tree().create_timer(telegraph_dur).timeout.connect(func():
		if not e["alive"] or not is_battle_active:
			e["is_attacking"] = false
			e["is_moving"] = false
			return
		
		# Dash forward through player territory past Row 0
		var end_z = grid_to_world_3d(0, target_col).z + 2.0
		SoundManager.play_sword()
		add_trauma(0.35)
		
		for r in range(ROWS):
			var sp = grid_to_world_3d(r, target_col)
			sp.y += 0.3
			spawn_impact_sparks(sp, Color(1.0, 0.3, 0.2), 8)
		
		var dash_duration = 0.24
		var tw_dash = create_tween()
		tw_dash.tween_property(e["sprite"], "position:z", end_z, dash_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		
		get_tree().create_timer(dash_duration * 0.65).timeout.connect(func():
			if not e["alive"] or not is_battle_active:
				return
			
			if hero_col == target_col:
				if hero_shield_active:
					# PARRY DEFLECT!
					add_trauma(0.60)
					SoundManager.play_parry()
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
			if not e["alive"] or not is_battle_active:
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
				e["is_attacking"] = false
				e["is_moving"] = false
				if is_instance_valid(e["sprite"]):
					e["sprite"].play("idle")
			)
		)
	)

func _create_telegraph_box(r: int, c: int, duration: float, damage: int) -> void:
	var k = "%d_%d" % [r, c]
	if active_telegraphs.has(k):
		return
	
	var box_mesh = MeshInstance3D.new()
	var quad = BoxMesh.new()
	quad.size = Vector3(1.88, 0.04, 1.56)
	box_mesh.mesh = quad
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.1, 0.2, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.2, 0.2)
	mat.emission_energy_multiplier = 1.8
	box_mesh.material_override = mat
	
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
		"mesh": box_mesh
	}

func _update_telegraphs(delta: float) -> void:
	var to_remove = []
	for k in active_telegraphs.keys():
		var t = active_telegraphs[k]
		t["time"] -= delta
		
		if is_instance_valid(t["mesh"]):
			var pct = 1.0 - (t["time"] / t["max"])
			var mat = t["mesh"].material_override as StandardMaterial3D
			if mat:
				if t["time"] <= 0.45:
					mat.albedo_color = Color(0.2, 1.4, 0.5, 0.85)
					mat.emission = Color(0.2, 1.6, 0.6)
					mat.emission_energy_multiplier = 3.6
				else:
					mat.albedo_color = Color(1.0, 0.1, 0.2, 0.45 + pct * 0.35)
					mat.emission = Color(1.0, 0.2 + pct * 0.4, 0.2)
					mat.emission_energy_multiplier = 1.8 + pct * 1.5
		
		if t["time"] <= 0.0:
			to_remove.append(k)
			_execute_telegraph_impact(t)
	
	for k in to_remove:
		if active_telegraphs.has(k):
			if is_instance_valid(active_telegraphs[k]["mesh"]):
				active_telegraphs[k]["mesh"].queue_free()
			active_telegraphs.erase(k)

func _execute_telegraph_impact(t: Dictionary) -> void:
	if hero_row == t["row"] and hero_col == t["col"]:
		if not hero_shield_active:
			_damage_hero(t["damage"])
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

func _clear_telegraphs() -> void:
	for k in active_telegraphs.keys():
		if is_instance_valid(active_telegraphs[k]["mesh"]):
			active_telegraphs[k]["mesh"].queue_free()
	active_telegraphs.clear()

func _clear_projectiles() -> void:
	for p in active_projectiles:
		if is_instance_valid(p.get("mesh")):
			p["mesh"].queue_free()
	active_projectiles.clear()
	for child in projectiles_root.get_children():
		child.queue_free()

func _clear_enemies() -> void:
	for e in enemies:
		if is_instance_valid(e["sprite"]):
			e["sprite"].queue_free()
	enemies.clear()

func _damage_hero(amount: int) -> void:
	Global.take_damage(amount)
	add_trauma(0.4)
	SoundManager.play_hurt()
	var h_pos = grid_to_world_3d(hero_row, hero_col)
	h_pos.y += 0.95
	spawn_impact_sparks(h_pos, Color(1.0, 0.2, 0.3), 18)
	spawn_floating_text(h_pos, "-%d" % amount, Color(1.0, 0.25, 0.3), true)
	if hero_sprite:
		hero_sprite.play("hurt")
		get_tree().create_timer(0.3).timeout.connect(func():
			if is_battle_active and hero_sprite and not is_hero_moving:
				hero_sprite.play("idle")
		)
	player_hit.emit(amount, Global.hp)
	if Global.hp <= 0:
		is_battle_active = false
		battle_lost.emit()

func hit_stop(duration: float = 0.05) -> void:
	set_process(false)
	get_tree().create_timer(duration).timeout.connect(func():
		set_process(true)
	)

func _damage_enemy(idx: int, amount: int) -> void:
	if idx < 0 or idx >= enemies.size():
		return
	var e = enemies[idx]
	if not e["alive"]:
		return
	
	e["hp"] -= amount
	add_trauma(0.2)
	SoundManager.play_hit()
	
	if is_prompt_active:
		prompt_hit_triggered.emit(e["name"], maxi(0, e["hp"]), amount, active_prompt_name)
		hit_stop(0.42)
		add_trauma(0.55)
		get_tree().create_timer(0.42).timeout.connect(func():
			_restore_camera_from_zoom()
		)
	
	var e_pos = grid_to_world_3d(e["row"], e["col"])
	e_pos.y += 1.35
	spawn_impact_sparks(e_pos, Color(1.0, 0.85, 0.2) if amount >= 40 else Color(0.2, 0.9, 1.0))
	spawn_floating_text(e_pos, "-%d" % amount, Color(1.0, 0.85, 0.2) if amount >= 40 else Color(1.0, 1.0, 0.4), amount >= 40)
	
	if is_instance_valid(e["hp_label"]):
		e["hp_label"].text = "%d HP" % maxi(0, e["hp"])
	
	if is_instance_valid(e["sprite"]):
		e["sprite"].modulate = Color(2.0, 0.4, 0.4)
		get_tree().create_timer(0.12).timeout.connect(func():
			if is_instance_valid(e["sprite"]):
				e["sprite"].modulate = Color.WHITE
		)
	
	enemy_hit.emit(idx, amount, maxi(0, e["hp"]))
	
	if e["hp"] <= 0:
		e["alive"] = false
		SoundManager.play_explode()
		add_trauma(0.40)
		_spawn_death_voxels(e_pos, Color(1.0, 0.35, 0.45))
		enemy_defeated.emit(idx, e["name"])
		if is_instance_valid(e["sprite"]):
			var tween = create_tween()
			tween.tween_property(e["sprite"], "scale", Vector3.ZERO, 0.18)
			tween.tween_callback(func(): e["sprite"].queue_free())
		_check_battle_victory()

func _check_battle_victory() -> void:
	var all_dead = true
	for e in enemies:
		if e["alive"]:
			all_dead = false
			break
	
	if all_dead:
		is_battle_active = false
		var rew_tokens = current_config.get("tokens", 25)
		var rew_exp = current_config.get("exp", 50)
		var rew_chip = current_config.get("reward", "Cannon")
		Global.award_tokens(rew_tokens, "Tensor Grid Victory")
		Global.add_exp(rew_exp)
		if rew_chip != "":
			Global.add_prompt_to_collection(rew_chip, 1)
		
		var area = current_config.get("area", "task")
		Global.areas[area] = Global.areas.get(area, 0) + 1
		SaveManager.save_game()
		
		SoundManager.play_victory()
		battle_won.emit({
			"tokens": rew_tokens,
			"exp": rew_exp,
			"drop": rew_chip
		})
