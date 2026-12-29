extends Node3D
class_name Intro3DStage

## Unified 3D stage for IntroCutscene:
## - Shared cyber-grid floor, orbiting monolith pillars, and floating 3D data shards
## - Prologue 3D diorama (floating archive screen, 3D camera dolly/tilt, 3D volumetric rain + lightning)
## - 2.5D HD-2D Iris Chamber (counter-rotating 3D holo-pedestal, 8-frame Iris QuadMesh, 3 Agent stasis pillars)

const FLOOR_SHADER: Shader = preload("res://shaders/cyber_grid_floor_3d.gdshader")
const HOLO_SPRITE_SHADER: Shader = preload("res://shaders/holo_sprite_3d.gdshader")

var _camera: Camera3D = null
var _cam_target_pos: Vector3 = Vector3(0.0, 2.05, 4.35)
var _cam_target_look: Vector3 = Vector3(0.0, 1.95, -0.5)
var _cam_orbit_amp: float = 0.0
var _cam_orbit_speed: float = 0.45
var _cam_time: float = 0.0
var _shake_trauma: float = 0.0
var _shake_decay: float = 2.6

var _key_light: OmniLight3D = null
var _bg_light: OmniLight3D = null
var _lightning_light: OmniLight3D = null
var _floor_mat: ShaderMaterial = null

var _data_cubes: Array[Dictionary] = []

# Prologue 3D Diorama
var _prologue_rig: Node3D = null
var _screen_main: MeshInstance3D = null
var _screen_mat: StandardMaterial3D = null
var _screen_prev: MeshInstance3D = null
var _screen_prev_mat: StandardMaterial3D = null
var _last_panel_tex: Texture2D = null
var _rain_back: CPUParticles3D = null
var _rain_front: CPUParticles3D = null
var _sparks_3d: CPUParticles3D = null

# 2.5D Iris Chamber
var _iris_rig: Node3D = null
var _iris_mesh: MeshInstance3D = null
var _iris_mat: ShaderMaterial = null
var _holo_rings: Array[MeshInstance3D] = []
var _ring_mats: Array[StandardMaterial3D] = []
var _iris_beam: MeshInstance3D = null
var _beam_mat: StandardMaterial3D = null
var _agent_pillars: Array[Node3D] = []
var _is_iris_mode: bool = true

# Iris 8-frame living animation
const IRIS_IDLE_SEQ: Array[int] = [0, 1, 2, 1, 0, 4]
var _iris_frames: Array[Texture2D] = []
var _pose_frame: int = -1
var _idle_seq_idx: int = 0
var _idle_anim_timer: float = 0.0
var _blink_timer: float = 2.8
var _blink_hold: float = 0.0
var _iris_base_y: float = 1.12
var _iris_hop_y: float = 0.0
var _hop_tween: Tween = null
var _pose_tween: Tween = null
var _reveal_tween: Tween = null
var _crossfade_tween: Tween = null
var _pillar_tween: Tween = null


func _ready() -> void:
	_build_environment_and_lights()
	_build_shared_chamber()
	_build_prologue_rig()
	_build_iris_rig()
	_iris_rig.visible = false


func _build_environment_and_lights() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.02, 0.04, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.12, 0.22, 0.36, 1.0)
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color(0.012, 0.02, 0.04, 1.0)
	env.fog_density = 0.042
	env.glow_enabled = false

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	_camera = Camera3D.new()
	_camera.fov = 52.0
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.position = _cam_target_pos
	add_child(_camera)

	_key_light = OmniLight3D.new()
	_key_light.shadow_enabled = false
	_key_light.light_color = Color(0.28, 0.88, 1.0, 1.0)
	_key_light.light_energy = 1.8
	_key_light.omni_range = 10.0
	_key_light.position = Vector3(0.0, 2.8, 2.5)
	add_child(_key_light)

	_bg_light = OmniLight3D.new()
	_bg_light.shadow_enabled = false
	_bg_light.light_color = Color(0.10, 0.45, 0.85, 1.0)
	_bg_light.light_energy = 1.4
	_bg_light.omni_range = 14.0
	_bg_light.position = Vector3(0.0, 2.5, -5.5)
	add_child(_bg_light)

	_lightning_light = OmniLight3D.new()
	_lightning_light.shadow_enabled = false
	_lightning_light.light_color = Color(1.0, 0.88, 0.90, 1.0)
	_lightning_light.light_energy = 0.0
	_lightning_light.omni_range = 18.0
	_lightning_light.position = Vector3(0.0, 4.2, 1.0)
	add_child(_lightning_light)


func _build_shared_chamber() -> void:
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(34.0, 34.0)
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = FLOOR_SHADER
	var floor_inst := MeshInstance3D.new()
	floor_inst.mesh = floor_mesh
	floor_inst.material_override = _floor_mat
	add_child(floor_inst)

	# 8 cyber monolith pillars in a semicircle
	var pillar_box := BoxMesh.new()
	pillar_box.size = Vector3(0.55, 6.5, 0.55)
	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.03, 0.055, 0.11, 1.0)
	pillar_mat.roughness = 0.4
	pillar_mat.metallic = 0.3

	var band_box := BoxMesh.new()
	band_box.size = Vector3(0.58, 0.08, 0.58)
	var band_mat := StandardMaterial3D.new()
	band_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	band_mat.albedo_color = Color(0.18, 0.82, 1.0, 0.85)

	for i in 8:
		var t := float(i) / 7.0
		var ang := lerpf(-PI * 0.82, -PI * 0.18, t)
		var rad := 6.8 if i % 2 == 0 else 8.6
		var p_root := Node3D.new()
		p_root.position = Vector3(cos(ang) * rad, 3.25, sin(ang) * rad - 0.8)
		p_root.rotation.y = -ang + PI * 0.5

		var p_mesh := MeshInstance3D.new()
		p_mesh.mesh = pillar_box
		p_mesh.material_override = pillar_mat
		p_root.add_child(p_mesh)

		var b_mesh := MeshInstance3D.new()
		b_mesh.mesh = band_box
		b_mesh.material_override = band_mat
		b_mesh.position.y = -0.8 + float(i % 3) * 0.9
		p_root.add_child(b_mesh)
		add_child(p_root)

	# Floating 3D data cubes
	var is_low := Global.get_effective_graphics_tier() == "low"
	var cube_count := 8 if is_low else 16
	var cube_mesh := BoxMesh.new()
	cube_mesh.size = Vector3(0.11, 0.11, 0.11)
	var cube_mat := StandardMaterial3D.new()
	cube_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cube_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cube_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cube_mat.albedo_color = Color(0.25, 0.88, 1.0, 0.45)

	for i in cube_count:
		var c := MeshInstance3D.new()
		c.mesh = cube_mesh
		c.material_override = cube_mat
		var pos := Vector3(randf_range(-3.6, 3.6), randf_range(0.3, 4.2), randf_range(-5.5, 1.4))
		c.position = pos
		add_child(c)
		_data_cubes.append({
			"node": c,
			"speed": randf_range(0.18, 0.45),
			"rot": Vector3(randf_range(-1.0, 1.0), randf_range(-1.2, 1.2), randf_range(-0.8, 0.8)),
		})


func _build_prologue_rig() -> void:
	_prologue_rig = Node3D.new()
	add_child(_prologue_rig)

	var quad := QuadMesh.new()
	quad.size = Vector2(3.3, 3.71)

	_screen_mat = StandardMaterial3D.new()
	_screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_screen_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_screen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_screen_main = MeshInstance3D.new()
	_screen_main.mesh = quad
	_screen_main.material_override = _screen_mat
	_screen_main.position = Vector3(0.0, 2.05, -0.5)
	_prologue_rig.add_child(_screen_main)

	_screen_prev_mat = StandardMaterial3D.new()
	_screen_prev_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_screen_prev_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_screen_prev_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_screen_prev = MeshInstance3D.new()
	_screen_prev.mesh = quad
	_screen_prev.material_override = _screen_prev_mat
	_screen_prev.position = Vector3(0.0, 2.05, -0.52)
	_screen_prev.visible = false
	_prologue_rig.add_child(_screen_prev)

	# 3D Volumetric Rain (back & front layers)
	var is_low := Global.get_effective_graphics_tier() == "low"
	_rain_back = _make_rain_particles(45 if is_low else 85, Vector3(0.0, 4.4, -1.6), Color(0.85, 0.45, 0.52, 0.35))
	_prologue_rig.add_child(_rain_back)
	_rain_front = _make_rain_particles(25 if is_low else 55, Vector3(0.0, 4.2, 1.65), Color(1.0, 0.72, 0.78, 0.58))
	_prologue_rig.add_child(_rain_front)

	# 3D Electric Sparks (Panel 4)
	_sparks_3d = CPUParticles3D.new()
	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.03, 0.03, 0.03)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_mat.albedo_color = Color(0.45, 0.95, 1.0, 0.9)
	spark_mesh.material = spark_mat
	_sparks_3d.mesh = spark_mesh
	_sparks_3d.position = Vector3(0.0, 1.95, -0.35)
	_sparks_3d.amount = 16 if is_low else 32
	_sparks_3d.lifetime = 0.75
	_sparks_3d.direction = Vector3(0.0, 0.3, 1.0)
	_sparks_3d.spread = 85.0
	_sparks_3d.initial_velocity_min = 2.2
	_sparks_3d.initial_velocity_max = 5.2
	_sparks_3d.gravity = Vector3(0.0, -6.5, 0.0)
	_sparks_3d.emitting = false
	_prologue_rig.add_child(_sparks_3d)


func _make_rain_particles(count: int, pos: Vector3, col: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.014, 0.24, 0.014)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = col
	drop_mesh.material = mat
	p.mesh = drop_mesh
	p.position = pos
	p.amount = count
	p.lifetime = 0.65
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.8, 0.2, 0.7)
	p.direction = Vector3(-0.18, -1.0, 0.0)
	p.spread = 4.0
	p.initial_velocity_min = 8.5
	p.initial_velocity_max = 12.5
	p.gravity = Vector3(-1.4, -5.0, 0.0)
	p.emitting = false
	return p


func _build_iris_rig() -> void:
	_iris_rig = Node3D.new()
	add_child(_iris_rig)

	# 3 counter-rotating 3D TorusMesh holo-pedestal rings
	var ring_specs := [
		{"r": 0.92, "y": 0.06, "a": 0.75},
		{"r": 1.24, "y": 0.11, "a": 0.50},
		{"r": 1.56, "y": 0.04, "a": 0.35},
	]
	for spec in ring_specs:
		var t := TorusMesh.new()
		t.inner_radius = float(spec["r"]) - 0.022
		t.outer_radius = float(spec["r"]) + 0.022
		t.rings = 32
		t.ring_segments = 6
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(0.28, 0.88, 1.0, float(spec["a"]))
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = mat
		mi.position.y = float(spec["y"])
		_iris_rig.add_child(mi)
		_holo_rings.append(mi)
		_ring_mats.append(mat)

	# Translucent additive projection beam
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.72
	cyl.bottom_radius = 0.92
	cyl.height = 5.4
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.radial_segments = 24
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.albedo_color = Color(0.16, 0.72, 1.0, 0.08)
	_iris_beam = MeshInstance3D.new()
	_iris_beam.mesh = cyl
	_iris_beam.material_override = _beam_mat
	_iris_beam.position.y = 2.7
	_iris_rig.add_child(_iris_beam)

	# Contact shadow disc
	var shad_mesh := CylinderMesh.new()
	shad_mesh.top_radius = 0.65
	shad_mesh.bottom_radius = 0.65
	shad_mesh.height = 0.01
	var shad_mat := StandardMaterial3D.new()
	shad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shad_mat.albedo_color = Color(0.0, 0.0, 0.0, 0.55)
	var shad := MeshInstance3D.new()
	shad.mesh = shad_mesh
	shad.material_override = shad_mat
	shad.position.y = 0.02
	_iris_rig.add_child(shad)

	# Iris QuadMesh with color-preserving holo_sprite_3d shader
	_iris_frames = AgentRoster.get_iris_model_frames()
	var iris_quad := QuadMesh.new()
	iris_quad.size = Vector2(2.15, 2.15)
	_iris_mat = ShaderMaterial.new()
	_iris_mat.shader = HOLO_SPRITE_SHADER
	if not _iris_frames.is_empty():
		_apply_tex_to_shader(_iris_mat, _iris_frames[0])
	_iris_mesh = MeshInstance3D.new()
	_iris_mesh.mesh = iris_quad
	_iris_mesh.material_override = _iris_mat
	_iris_mesh.position = Vector3(0.0, _iris_base_y, 0.0)
	_iris_rig.add_child(_iris_mesh)

	# 3 Foreshadowing Agent Stasis Pillars (Irene, Sera, Rook)
	var agent_specs := [
		{"pos": Vector3(-2.0, 0.0, -2.8), "col": Color("#FF9E3D")},
		{"pos": Vector3(0.0, 0.0, -3.5), "col": Color("#E84A5F")},
		{"pos": Vector3(2.0, 0.0, -2.8), "col": Color("#46C8B4")},
	]
	for spec in agent_specs:
		var p_node := Node3D.new()
		p_node.position = spec["pos"]
		p_node.scale = Vector3.ZERO

		var col: Color = spec["col"]
		var p_cyl := CylinderMesh.new()
		p_cyl.top_radius = 0.34
		p_cyl.bottom_radius = 0.42
		p_cyl.height = 3.0
		var p_mat := StandardMaterial3D.new()
		p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		p_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		p_mat.albedo_color = Color(col.r, col.g, col.b, 0.24)
		var p_mi := MeshInstance3D.new()
		p_mi.mesh = p_cyl
		p_mi.material_override = p_mat
		p_mi.position.y = 1.5
		p_node.add_child(p_mi)

		var p_ring := TorusMesh.new()
		p_ring.inner_radius = 0.46
		p_ring.outer_radius = 0.52
		var r_mat := StandardMaterial3D.new()
		r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		r_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		r_mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
		var r_mi := MeshInstance3D.new()
		r_mi.mesh = p_ring
		r_mi.material_override = r_mat
		r_mi.position.y = 0.05
		p_node.add_child(r_mi)

		_iris_rig.add_child(p_node)
		_agent_pillars.append(p_node)


func _process(delta: float) -> void:
	_cam_time += delta
	if _camera:
		var orbit_x := sin(_cam_time * _cam_orbit_speed) * _cam_orbit_amp
		var desired := _cam_target_pos + Vector3(orbit_x, 0.0, 0.0)
		_camera.position = _camera.position.lerp(desired, minf(1.0, delta * 3.8))
		if _shake_trauma > 0.0:
			_shake_trauma = maxf(0.0, _shake_trauma - delta * _shake_decay)
			_camera.position += Vector3(
				randf_range(-0.12, 0.12) * _shake_trauma,
				randf_range(-0.12, 0.12) * _shake_trauma,
				0.0
			)
		_camera.look_at(_cam_target_look, Vector3.UP)

	for c in _data_cubes:
		var node: MeshInstance3D = c["node"]
		node.position.y += float(c["speed"]) * delta
		var r: Vector3 = c["rot"]
		node.rotate_x(r.x * delta)
		node.rotate_y(r.y * delta)
		if node.position.y > 4.6:
			node.position.y = 0.2

	if _iris_rig and _iris_rig.visible:
		for i in _holo_rings.size():
			var dir := 1.0 if i % 2 == 0 else -1.0
			_holo_rings[i].rotate_y(delta * (0.45 + float(i) * 0.25) * dir)

		var breath := sin(_cam_time * 2.2) * 0.025
		_iris_mesh.position.y = _iris_base_y + breath + _iris_hop_y

		if _is_iris_mode and _pose_frame < 0 and _iris_frames.size() >= 5:
			if _blink_hold > 0.0:
				_blink_hold -= delta
				if _blink_hold <= 0.0:
					_apply_tex_to_shader(_iris_mat, _iris_frames[IRIS_IDLE_SEQ[_idle_seq_idx]])
			else:
				_blink_timer -= delta
				if _blink_timer <= 0.0:
					_blink_timer = randf_range(2.6, 4.8)
					_blink_hold = 0.13
					_apply_tex_to_shader(_iris_mat, _iris_frames[3])
				else:
					_idle_anim_timer += delta
					if _idle_anim_timer >= 0.32:
						_idle_anim_timer = 0.0
						_idle_seq_idx = (_idle_seq_idx + 1) % IRIS_IDLE_SEQ.size()
						_apply_tex_to_shader(_iris_mat, _iris_frames[IRIS_IDLE_SEQ[_idle_seq_idx]])


func set_prologue_panel(panel_idx: int, tex: Texture2D, crossfade: bool = false) -> void:
	_prologue_rig.visible = true
	_iris_rig.visible = false
	_rain_back.emitting = (panel_idx == 3)
	_rain_front.emitting = (panel_idx == 3)
	_sparks_3d.emitting = (panel_idx == 4)

	if crossfade and _last_panel_tex != null:
		_apply_tex_to_screen(_screen_prev_mat, _last_panel_tex)
		_screen_prev_mat.albedo_color = Color(1, 1, 1, 1)
		_screen_prev.visible = true
		_apply_tex_to_screen(_screen_mat, tex)
		_screen_mat.albedo_color = Color(1, 1, 1, 0)
		if _crossfade_tween and _crossfade_tween.is_valid():
			_crossfade_tween.kill()
		_crossfade_tween = create_tween().set_parallel(true)
		_crossfade_tween.tween_property(_screen_mat, "albedo_color:a", 1.0, 0.75)
		_crossfade_tween.tween_property(_screen_prev_mat, "albedo_color:a", 0.0, 0.75)
		_crossfade_tween.chain().tween_callback(func(): _screen_prev.visible = false)
	else:
		_screen_prev.visible = false
		_apply_tex_to_screen(_screen_mat, tex)
		_screen_mat.albedo_color = Color.WHITE
	_last_panel_tex = tex

	_cam_orbit_amp = 0.14
	_cam_orbit_speed = 0.42
	_cam_target_look = Vector3(0.0, 1.95, -0.5)
	var alarm := 1.0 if (panel_idx == 2 or panel_idx == 3) else 0.0
	_floor_mat.set_shader_parameter("alarm_mix", alarm)
	_bg_light.light_color = Color(1.0, 0.15, 0.25) if alarm > 0.5 else Color(0.10, 0.45, 0.85)

	match panel_idx:
		0:
			_cam_target_pos = Vector3(0.0, 2.05, 4.35)
		1:
			_cam_target_pos = Vector3(0.25, 2.15, 4.10)
		2:
			_cam_target_pos = Vector3(-0.20, 1.95, 3.85)
		3:
			_cam_target_pos = Vector3(0.0, 1.88, 3.95)
		4:
			_cam_target_pos = Vector3(0.15, 2.02, 4.15)
		_:
			_cam_target_pos = Vector3(-0.15, 2.05, 4.25)


func trigger_lightning_3d(intensity: float = 1.0, color: Color = Color(1.0, 0.88, 0.90)) -> void:
	_lightning_light.light_color = color
	_lightning_light.light_energy = 5.5 * intensity
	shake_camera(intensity * 0.8, 0.20)
	var tw := create_tween()
	tw.tween_property(_lightning_light, "light_energy", 0.0, 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func trigger_arc_flash_3d() -> void:
	trigger_lightning_3d(1.1, Color(0.65, 0.95, 1.0))
	_sparks_3d.restart()


func shake_camera(amount: float, _duration: float = 0.25) -> void:
	_shake_trauma = maxf(_shake_trauma, clampf(amount, 0.0, 1.5))


func begin_iris_stage() -> void:
	_is_iris_mode = true
	_prologue_rig.visible = false
	_rain_back.emitting = false
	_rain_front.emitting = false
	_sparks_3d.emitting = false
	_iris_rig.visible = true

	_floor_mat.set_shader_parameter("grid_color", Color(0.14, 0.78, 1.0, 1.0))
	_floor_mat.set_shader_parameter("alarm_mix", 0.0)
	_bg_light.light_color = Color(0.12, 0.55, 0.95)
	_key_light.light_color = Color(0.28, 0.88, 1.0)
	for rm in _ring_mats:
		rm.albedo_color = Color(0.28, 0.88, 1.0, rm.albedo_color.a)
	if _beam_mat:
		_beam_mat.albedo_color = Color(0.16, 0.72, 1.0, 0.08)
	_iris_mat.set_shader_parameter("jam_amount", 0.0)

	for p in _agent_pillars:
		p.scale = Vector3.ZERO

	_camera.position = Vector3(0.0, 0.85, 5.2)
	_cam_target_pos = Vector3(0.0, 1.55, 4.1)
	_cam_target_look = Vector3(0.0, 1.25, 0.0)
	_cam_orbit_amp = 0.35
	_cam_orbit_speed = 0.35

	_iris_mat.set_shader_parameter("reveal", 0.0)
	_iris_mat.set_shader_parameter("holo_mix", 0.65)
	if _reveal_tween and _reveal_tween.is_valid():
		_reveal_tween.kill()
	_reveal_tween = create_tween().set_parallel(true)
	_reveal_tween.tween_method(func(v: float): _iris_mat.set_shader_parameter("reveal", v), 0.0, 1.0, 0.62).set_delay(0.18).set_trans(Tween.TRANS_SINE)
	_reveal_tween.tween_method(func(v: float): _iris_mat.set_shader_parameter("holo_mix", v), 0.65, 0.0, 0.32).set_delay(0.75)
	_reveal_tween.tween_callback(func(): set_iris_beat(0)).set_delay(0.80)


func set_iris_beat(beat_idx: int) -> void:
	match beat_idx:
		0:
			_set_iris_pose(7, true)
			_hop_iris(0.24)
			_floor_mat.set_shader_parameter("alarm_mix", 0.0)
			_cam_target_pos = Vector3(0.0, 1.55, 4.1)
		1:
			_set_iris_pose(5, true)
			_cam_target_pos = Vector3(0.35, 1.60, 3.95)
		2:
			_set_iris_pose(6, true)
			_floor_mat.set_shader_parameter("alarm_mix", 0.35)
			_bg_light.light_color = Color(0.95, 0.18, 0.30)
			_cam_target_pos = Vector3(-0.25, 1.48, 3.55)
		3:
			_pose_frame = -1
			_floor_mat.set_shader_parameter("alarm_mix", 0.0)
			_bg_light.light_color = Color(0.12, 0.55, 0.95)
			_cam_target_pos = Vector3(0.0, 1.52, 3.75)
		4:
			_set_iris_pose(7, true)
			_hop_iris(0.28)
			_cam_target_pos = Vector3(0.0, 1.72, 4.55)
			for i in _agent_pillars.size():
				var p := _agent_pillars[i]
				var tw := create_tween()
				tw.tween_property(p, "scale", Vector3.ONE, 0.35).set_delay(float(i) * 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_iris_pose(frame_idx: int, pop: bool) -> void:
	if _iris_frames.is_empty():
		return
	_pose_frame = clampi(frame_idx, 0, _iris_frames.size() - 1)
	_apply_tex_to_shader(_iris_mat, _iris_frames[_pose_frame])
	if pop:
		if _pose_tween and _pose_tween.is_valid():
			_pose_tween.kill()
		_iris_mesh.scale = Vector3(1.06, 0.94, 1.0)
		_pose_tween = create_tween()
		_pose_tween.tween_property(_iris_mesh, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _hop_iris(height: float = 0.24) -> void:
	if _hop_tween and _hop_tween.is_valid():
		_hop_tween.kill()
	_iris_hop_y = 0.0
	_hop_tween = create_tween()
	_hop_tween.tween_property(self, "_iris_hop_y", height, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_property(self, "_iris_hop_y", 0.0, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func reset_all() -> void:
	for tw in [_hop_tween, _pose_tween, _reveal_tween, _crossfade_tween, _pillar_tween]:
		if tw and tw.is_valid():
			tw.kill()
	_rain_back.emitting = false
	_rain_front.emitting = false
	_sparks_3d.emitting = false
	_lightning_light.light_energy = 0.0
	_shake_trauma = 0.0
	_pose_frame = -1
	_iris_hop_y = 0.0
	if _iris_mesh:
		_iris_mesh.scale = Vector3.ONE
		_iris_mesh.position.y = _iris_base_y
	if _iris_mat:
		_iris_mat.set_shader_parameter("reveal", 1.0)
		_iris_mat.set_shader_parameter("holo_mix", 0.0)
		_iris_mat.set_shader_parameter("jam_amount", 0.0)
	if _floor_mat:
		_floor_mat.set_shader_parameter("alarm_mix", 0.0)


func show_agent_stage(cid: String, accent: Color, animate_materialize: bool = true, show_pillars: bool = true) -> void:
	_is_iris_mode = false
	_pose_frame = -1
	_prologue_rig.visible = false
	_rain_back.emitting = false
	_rain_front.emitting = false
	_sparks_3d.emitting = false
	_iris_rig.visible = true

	_iris_mesh.scale = Vector3.ONE
	_iris_hop_y = 0.0
	_iris_mesh.position.y = _iris_base_y
	_apply_tex_to_shader(_iris_mat, CharacterManager.get_model_texture(cid))
	_iris_mat.set_shader_parameter("scan_color", accent)
	_iris_mat.set_shader_parameter("jam_amount", 0.0)

	_floor_mat.set_shader_parameter("grid_color", accent)
	_floor_mat.set_shader_parameter("alarm_mix", 0.0)
	_key_light.light_color = accent
	_bg_light.light_color = accent.darkened(0.25)
	for rm in _ring_mats:
		rm.albedo_color = Color(accent.r, accent.g, accent.b, rm.albedo_color.a)
	if _beam_mat:
		_beam_mat.albedo_color = Color(accent.r, accent.g, accent.b, 0.09)

	var sel_idx := 0 if cid == "irene" else (1 if cid == "sera" else 2)
	if _pillar_tween and _pillar_tween.is_valid():
		_pillar_tween.kill()
	_pillar_tween = null
	if show_pillars:
		_pillar_tween = create_tween().set_parallel(true)
	for i in _agent_pillars.size():
		var p := _agent_pillars[i]
		if show_pillars:
			var target_s := Vector3(1.1, 1.15, 1.1) if i == sel_idx else Vector3(0.65, 0.65, 0.65)
			_pillar_tween.tween_property(p, "scale", target_s, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			p.scale = Vector3.ZERO

	_cam_orbit_amp = 0.28
	_cam_orbit_speed = 0.35
	_cam_target_look = Vector3(0.0, 1.18, 0.0)
	match cid:
		"irene":
			_cam_target_pos = Vector3(-0.32, 1.55, 3.95)
		"sera":
			_cam_target_pos = Vector3(0.0, 1.62, 3.90)
		_:
			_cam_target_pos = Vector3(0.32, 1.48, 3.95)

	if _reveal_tween and _reveal_tween.is_valid():
		_reveal_tween.kill()
	if animate_materialize:
		_iris_mat.set_shader_parameter("reveal", 0.0)
		_iris_mat.set_shader_parameter("holo_mix", 0.50)
		_reveal_tween = create_tween().set_parallel(true)
		_reveal_tween.tween_method(func(v: float): _iris_mat.set_shader_parameter("reveal", v), 0.0, 1.0, 0.26).set_trans(Tween.TRANS_SINE)
		_reveal_tween.tween_method(func(v: float): _iris_mat.set_shader_parameter("holo_mix", v), 0.50, 0.0, 0.22).set_delay(0.14)
		_hop_iris(0.18)
	else:
		_iris_mat.set_shader_parameter("reveal", 1.0)
		_iris_mat.set_shader_parameter("holo_mix", 0.0)


func trigger_confirm_pulse() -> void:
	_hop_iris(0.28)
	_cam_target_pos.z -= 0.35
	if _beam_mat:
		var tw := create_tween()
		tw.tween_property(_beam_mat, "albedo_color:a", 0.26, 0.16)
		tw.tween_property(_beam_mat, "albedo_color:a", 0.09, 0.24)


func trigger_trojan_hijack_3d() -> void:
	var crimson := Color(1.0, 0.14, 0.24)
	_floor_mat.set_shader_parameter("alarm_mix", 1.0)
	_key_light.light_color = crimson
	_bg_light.light_color = crimson
	for rm in _ring_mats:
		rm.albedo_color = Color(crimson.r, crimson.g, crimson.b, rm.albedo_color.a)
	if _beam_mat:
		_beam_mat.albedo_color = Color(crimson.r, crimson.g, crimson.b, 0.14)
	shake_camera(1.25, 0.45)
	_cam_target_pos = Vector3(0.0, 1.48, 3.50)
	var jam_tw := create_tween()
	jam_tw.tween_method(func(v: float): _iris_mat.set_shader_parameter("jam_amount", v), 0.85, 0.22, 0.45)


func trigger_port_in_warp_3d() -> void:
	_iris_mat.set_shader_parameter("jam_amount", 0.0)
	trigger_lightning_3d(1.2, Color(0.55, 0.96, 1.0))
	_cam_target_pos.z -= 1.2
	var warp_tw := create_tween().set_parallel(true)
	warp_tw.tween_property(_iris_mesh, "scale", Vector3(0.60, 1.55, 1.0), 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	warp_tw.tween_property(_iris_mesh, "position:y", _iris_base_y + 1.65, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)


func _apply_tex_to_shader(mat: ShaderMaterial, tex: Texture2D) -> void:
	if mat == null or tex == null:
		return
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		if at.atlas:
			var aw := maxf(1.0, float(at.atlas.get_width()))
			var ah := maxf(1.0, float(at.atlas.get_height()))
			mat.set_shader_parameter("albedo_tex", at.atlas)
			mat.set_shader_parameter("uv_region", Vector4(at.region.position.x / aw, at.region.position.y / ah, at.region.size.x / aw, at.region.size.y / ah))
			return
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("uv_region", Vector4(0.0, 0.0, 1.0, 1.0))


func _apply_tex_to_screen(mat: StandardMaterial3D, tex: Texture2D) -> void:
	if mat == null or tex == null:
		return
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		if at.atlas:
			var aw := maxf(1.0, float(at.atlas.get_width()))
			var ah := maxf(1.0, float(at.atlas.get_height()))
			mat.albedo_texture = at.atlas
			mat.uv1_offset = Vector3(at.region.position.x / aw, at.region.position.y / ah, 0.0)
			mat.uv1_scale = Vector3(at.region.size.x / aw, at.region.size.y / ah, 1.0)
			return
	mat.albedo_texture = tex
	mat.uv1_offset = Vector3.ZERO
	mat.uv1_scale = Vector3.ONE
