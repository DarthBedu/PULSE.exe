extends RefCounted
class_name ArenaBackdropBuilder

## Cyberspace backdrop, skyline, and ultimate overdrive backdrop visual builder extracted from TensorArena25D.

var _arena: Node3D = null

func _init(arena: Node3D = null) -> void:
	_arena = arena

var _backdrop_mat: StandardMaterial3D = null
var _ambient_particles_mat: StandardMaterial3D = null
var _skyline_body_mat: StandardMaterial3D = null
var _skyline_lit_mat: StandardMaterial3D = null
var _ult_sky_wash_mat: StandardMaterial3D = null
var _ult_bg_blend: float = 0.0
var _ult_bg_was_ready: bool = false
var _ult_bg_surge: float = 0.0
var _arena_theme: String = "default"

func set_arena_theme(theme_name: String) -> void:
	_arena_theme = theme_name if theme_name in ["firewall", "archive"] else "default"
	if _arena_theme == "archive":
		set_backdrop_texture(_arena.BG_LACUNA_SINGULARITY)
	elif _arena_theme == "firewall":
		set_backdrop_texture(_arena.BG_DEFAULT)

func _get_theme_base_colors() -> Dictionary:
	match _arena_theme:
		"firewall":
			return {
				"bg": Color(1.18, 0.72, 0.56),
				"env_bg": Color(0.11, 0.04, 0.05, 1.0),
				"amb": Color(0.42, 0.20, 0.16, 1.0),
				"sky_body": Color(0.16, 0.07, 0.06),
				"sky_emit": Color(0.65, 0.24, 0.12),
				"lit": Color(1.0, 0.58, 0.28),
				"part": Color(1.0, 0.56, 0.28, 0.82),
				"part_emit": Color(1.0, 0.45, 0.18),
				"p_light": Color(1.0, 0.62, 0.34, 1.0)
			}
		"archive":
			return {
				"bg": Color(1.04, 0.90, 1.18),
				"env_bg": Color(0.05, 0.03, 0.11, 1.0),
				"amb": Color(0.28, 0.19, 0.46, 1.0),
				"sky_body": Color(0.09, 0.05, 0.18),
				"sky_emit": Color(0.46, 0.20, 0.72),
				"lit": Color(0.76, 0.50, 1.0),
				"part": Color(0.72, 0.46, 1.0, 0.82),
				"part_emit": Color(0.65, 0.32, 0.95),
				"p_light": Color(0.78, 0.52, 1.0, 1.0)
			}
		_:
			return {
				"bg": Color.WHITE,
				"env_bg": Color(0.012, 0.02, 0.045, 1.0),
				"amb": Color(0.12, 0.22, 0.38, 1.0),
				"sky_body": Color(0.03, 0.07, 0.14),
				"sky_emit": Color(0.05, 0.30, 0.45),
				"lit": Color(0.35, 0.9, 1.0),
				"part": Color(0.2, 0.85, 1.0, 0.8),
				"part_emit": Color(0.1, 0.8, 1.0),
				"p_light": Color(0.0, 0.9, 1.0, 1.0)
			}

func reset_ult_backdrop() -> void:
	_ult_bg_blend = 0.0
	_ult_bg_was_ready = false
	_ult_bg_surge = 0.0

func _get_ult_overdrive_colors() -> Dictionary:
	match Global.get_character_id():
		"irene":
			return {"bg": Color(1.45, 0.68, 0.32), "wash": Color(1.0, 0.42, 0.08), "env_bg": Color(0.26, 0.09, 0.02), "sky_body": Color(0.24, 0.08, 0.04), "sky_emit": Color(1.0, 0.48, 0.14), "lit": Color(1.0, 0.78, 0.28), "part": Color(1.0, 0.62, 0.18)}
		"sera":
			return {"bg": Color(1.38, 0.52, 0.96), "wash": Color(0.95, 0.18, 0.62), "env_bg": Color(0.22, 0.04, 0.18), "sky_body": Color(0.18, 0.05, 0.18), "sky_emit": Color(0.95, 0.28, 0.65), "lit": Color(1.0, 0.62, 0.85), "part": Color(1.0, 0.42, 0.78)}
		"rook":
			return {"bg": Color(0.52, 1.42, 1.16), "wash": Color(0.12, 0.92, 0.72), "env_bg": Color(0.02, 0.22, 0.16), "sky_body": Color(0.04, 0.18, 0.16), "sky_emit": Color(0.20, 0.95, 0.78), "lit": Color(0.58, 1.0, 0.88), "part": Color(0.32, 1.0, 0.82)}
		_:
			return {"bg": Color(1.38, 1.15, 0.48), "wash": Color(1.0, 0.78, 0.15), "env_bg": Color(0.20, 0.15, 0.03), "sky_body": Color(0.18, 0.14, 0.04), "sky_emit": Color(1.0, 0.82, 0.20), "lit": Color(1.0, 0.92, 0.45), "part": Color(1.0, 0.85, 0.30)}

func _update_ult_backdrop_visual(delta: float) -> void:
	var ult_ready: bool = _arena.is_battle_active and _arena.get_charge_pct() >= 1.0
	if ult_ready and not _ult_bg_was_ready:
		_ult_bg_surge = 1.0
	_ult_bg_was_ready = ult_ready
	_ult_bg_surge = maxf(0.0, _ult_bg_surge - delta * 2.2)
	_ult_bg_blend = move_toward(_ult_bg_blend, 1.0 if ult_ready else 0.0, (2.8 if ult_ready else 2.2) * delta)
	var base_c := _get_theme_base_colors()
	if _ult_bg_blend <= 0.005 and _ult_bg_surge <= 0.005:
		if _backdrop_mat:
			_backdrop_mat.albedo_color = base_c["bg"]
		if _skyline_body_mat:
			_skyline_body_mat.albedo_color = base_c["sky_body"]
			_skyline_body_mat.emission = base_c["sky_emit"]
			_skyline_body_mat.emission_energy_multiplier = 0.35
		if _skyline_lit_mat:
			_skyline_lit_mat.albedo_color = base_c["lit"]
		if _ambient_particles_mat:
			_ambient_particles_mat.albedo_color = base_c["part"]
			_ambient_particles_mat.emission = base_c["part_emit"]
		if _ult_sky_wash_mat:
			_ult_sky_wash_mat.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
		if _arena.world_env and _arena.world_env.environment:
			_arena.world_env.environment.background_color = base_c["env_bg"]
			_arena.world_env.environment.ambient_light_color = base_c["amb"]
			_arena.world_env.environment.ambient_light_energy = 1.0
			_arena.world_env.environment.glow_intensity = 0.35
		if _arena.player_light:
			_arena.player_light.light_color = base_c["p_light"]
			_arena.player_light.light_energy = 0.4
		return
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.001 * 14.451)
	var cols := _get_ult_overdrive_colors()
	var w := clampf(_ult_bg_blend * (0.85 + pulse * 0.15) + _ult_bg_surge * 0.35, 0.0, 1.25)
	if _backdrop_mat:
		var target_bg: Color = cols["bg"]
		var base_bg: Color = base_c["bg"]
		_backdrop_mat.albedo_color = base_bg.lerp(target_bg, minf(1.0, w))
	if _skyline_body_mat:
		var b_sb: Color = base_c["sky_body"]
		var b_se: Color = base_c["sky_emit"]
		_skyline_body_mat.albedo_color = b_sb.lerp(cols["sky_body"], _ult_bg_blend)
		_skyline_body_mat.emission = b_se.lerp(cols["sky_emit"], _ult_bg_blend)
		_skyline_body_mat.emission_energy_multiplier = lerpf(0.35, 1.15 + pulse * 0.35 + _ult_bg_surge * 0.6, _ult_bg_blend)
	if _skyline_lit_mat:
		var b_lit: Color = base_c["lit"]
		_skyline_lit_mat.albedo_color = b_lit.lerp(cols["lit"], _ult_bg_blend)
	if _ambient_particles_mat:
		var pc: Color = cols["part"]
		var b_p: Color = base_c["part"]
		var b_pe: Color = base_c["part_emit"]
		_ambient_particles_mat.albedo_color = b_p.lerp(Color(pc.r, pc.g, pc.b, 0.95), _ult_bg_blend)
		_ambient_particles_mat.emission = b_pe.lerp(pc, _ult_bg_blend)
	if _ult_sky_wash_mat:
		var wc: Color = cols["wash"]
		var wash_a := clampf(_ult_bg_blend * (0.42 + pulse * 0.18) + _ult_bg_surge * 0.30, 0.0, 0.85)
		_ult_sky_wash_mat.albedo_color = Color(wc.r, wc.g, wc.b, wash_a)
	if _arena.world_env and _arena.world_env.environment:
		var b_ebg: Color = base_c["env_bg"]
		var b_amb: Color = base_c["amb"]
		_arena.world_env.environment.background_color = b_ebg.lerp(cols["env_bg"], _ult_bg_blend)
		_arena.world_env.environment.ambient_light_color = b_amb.lerp(cols["wash"], _ult_bg_blend * 0.65)
		_arena.world_env.environment.ambient_light_energy = lerpf(1.0, 1.65 + pulse * 0.2, _ult_bg_blend)
		_arena.world_env.environment.glow_intensity = lerpf(0.35, 0.85 + pulse * 0.15, _ult_bg_blend)
	if _arena.player_light:
		var b_pl: Color = base_c["p_light"]
		_arena.player_light.light_color = b_pl.lerp(cols["wash"], _ult_bg_blend)
		_arena.player_light.light_energy = lerpf(0.4, 1.85 + pulse * 0.45, _ult_bg_blend)


# --- CYBERSPACE BACKDROP & PARTICLES ---
func _build_cyberspace_backdrop() -> void:
	if not _arena.background_root:
		_arena.background_root = _arena.get_node_or_null("BackgroundRoot")
	if not _arena.background_root:
		return
	
	_arena.backdrop_mesh = _arena.background_root.get_node_or_null("ArenaBackdrop")
	if not _arena.backdrop_mesh:
		_arena.backdrop_mesh = MeshInstance3D.new()
		_arena.backdrop_mesh.name = "ArenaBackdrop"
		var q_mesh = QuadMesh.new()
		q_mesh.size = Vector2(38.0, 24.0)
		_arena.backdrop_mesh.mesh = q_mesh
		
		var b_mat = StandardMaterial3D.new()
		b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b_mat.albedo_texture = _arena.BG_DEFAULT
		_arena.backdrop_mesh.material_override = b_mat
		_backdrop_mat = b_mat
		_arena.background_root.add_child(_arena.backdrop_mesh)
	else:
		var b_mat = _arena.backdrop_mesh.material_override as StandardMaterial3D
		if not b_mat:
			b_mat = StandardMaterial3D.new()
			b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			b_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_arena.backdrop_mesh.material_override = b_mat
		_backdrop_mat = b_mat
		if not b_mat.albedo_texture:
			b_mat.albedo_texture = _arena.BG_DEFAULT
	
	_update_backdrop_transform()
	var wash_node := _arena.background_root.get_node_or_null("UltSkyWash") as MeshInstance3D
	if wash_node == null:
		wash_node = MeshInstance3D.new()
		wash_node.name = "UltSkyWash"
		var wq := QuadMesh.new()
		wq.size = Vector2(58.0, 38.0)
		wash_node.mesh = wq
		wash_node.position = Vector3(0.0, 6.5, -21.5)
		wash_node.rotation = Vector3(deg_to_rad(-6.0), 0.0, 0.0)
		var wmat := StandardMaterial3D.new()
		wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		wmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		wmat.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
		wash_node.material_override = wmat
		_ult_sky_wash_mat = wmat
		_arena.background_root.add_child(wash_node)
	else:
		_ult_sky_wash_mat = wash_node.material_override as StandardMaterial3D
	
	# Ambient Floating Cyberspace Data Particles across wide arena
	for child in _arena.background_root.get_children():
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
	_ambient_particles_mat = p_mat
	particles.position = Vector3(0.0, -0.2, 0.0)
	_arena.background_root.add_child(particles)

	_build_skyline()

func _build_skyline() -> void:
	# Distant data towers along the horizon so the arena does not feel like an empty void.
	if not _arena.background_root:
		return
	var old_sky = _arena.background_root.get_node_or_null("Skyline")
	if old_sky:
		old_sky.queue_free()
	var sky := Node3D.new()
	sky.name = "Skyline"
	var rng := RandomNumberGenerator.new()
	rng.seed = 4177
	var body := StandardMaterial3D.new()
	_skyline_body_mat = body
	body.albedo_color = Color(0.03, 0.07, 0.14)
	body.emission_enabled = true
	body.emission = Color(0.05, 0.30, 0.45)
	body.emission_energy_multiplier = 0.35
	var lit := StandardMaterial3D.new()
	_skyline_lit_mat = lit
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
	_arena.background_root.add_child(sky)

func update_background(wave_idx: int) -> void:
	var target_tex = _arena.BG_DEFAULT
	if wave_idx == 3:
		target_tex = _arena.BG_LACUNA_SINGULARITY
	elif wave_idx >= 4:
		target_tex = _arena.BG_LACUNA_OVERRUN
	set_backdrop_texture(target_tex)

func set_backdrop_texture(tex: Texture2D) -> void:
	if not _arena.backdrop_mesh:
		_arena.backdrop_mesh = _arena.get_node_or_null("BackgroundRoot/ArenaBackdrop")
	if not _arena.backdrop_mesh:
		return
	var mat = _arena.backdrop_mesh.material_override as StandardMaterial3D
	if not mat:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_arena.backdrop_mesh.material_override = mat
	_backdrop_mat = mat
	mat.albedo_texture = tex

## Positions, orients, and scales the backdrop quad behind the deep Star Force arena
func _update_backdrop_transform() -> void:
	if not is_instance_valid(_arena.backdrop_mesh):
		_arena.backdrop_mesh = _arena.get_node_or_null("BackgroundRoot/ArenaBackdrop")
	if not _arena.backdrop_mesh:
		return
	
	_arena.backdrop_mesh.position = Vector3(0.0, 6.5, -22.0)
	_arena.backdrop_mesh.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
	
	var qm = _arena.backdrop_mesh.mesh as QuadMesh
	if not qm:
		qm = QuadMesh.new()
		_arena.backdrop_mesh.mesh = qm
	qm.size = Vector2(56.0, 36.0)

