extends Sprite3D
class_name NetPlayerController

signal nearest_interactable_changed(target: NetInteractable)
signal floor_level_changed(floor_label: String)
signal dash_state_changed(ready: bool)
signal scan_state_changed(ready: bool)
signal pulse_scan_triggered(origin: Vector3, radius: float)
signal camera_zoom_changed(new_size: float)

@export var move_speed: float = 4.8
@export var camera_offset: Vector3 = Vector3(12.2474, 10.0, 12.2474)
@export var camera_ortho_size: float = 5.4
@export var camera_follow_speed: float = 7.0
@export var camera_look_ahead_dist: float = 0.55
@export var camera_focus_zoom: float = 0.86

const CAMERA_PERSP_HFOV: float = 22.0
const CAMERA_BACK_DIR: Vector3 = Vector3(0.6123724, 0.5, 0.6123724)
const CAMERA_ORTHO_DIST: float = 24.0

const ZOOM_MIN: float = 3.8
const ZOOM_DEFAULT: float = 5.4
const ZOOM_CLOSE: float = 4.4
const ZOOM_WIDE: float = 6.8
const ZOOM_MAX: float = 8.4
const ZOOM_STEP: float = 0.55

const PLAYER_RADIUS: float = 0.26
const PLAYER_HEIGHT: float = 1.08
const ISO_PITCH_SCALE: float = 1.1547005
const DASH_DURATION: float = 0.22
const DASH_COOLDOWN: float = 0.65
const DASH_SPEED_MULT: float = 2.35
const SCAN_COOLDOWN: float = 4.0
const SCAN_RADIUS: float = 6.6
const MOVE_ACCEL: float = 24.0
const MOVE_DECEL: float = 20.0

var room_bounds: Vector2 = Vector2(5.5, 5.5)
var minimap_rect: Rect2 = Rect2()
var camera_node: Camera3D = null

var _move_input: Vector2 = Vector2.ZERO
var _walk_time: float = 0.0
var _base_y: float = 0.62
var _nearby: Array[NetInteractable] = []
var _nearest: NetInteractable = null
var _sensor: Area3D = null
var _resync_overlaps_ticks: int = 0
var _obstacles: Array[Dictionary] = []
var _rect_obstacles: Array[Rect2] = []
var _height_regions: Array[Dictionary] = []
var _current_floor_label: String = "1F"
var _ground_y: float = 0.0
var _shadow: MeshInstance3D = null
var _foot_ring: MeshInstance3D = null
var _foot_ring_mat: StandardMaterial3D = null
var _player_pip: Label3D = null
var _pip_time: float = 0.0
var _idle_front_tex: Texture2D = null
var _idle_back_tex: Texture2D = null
var _walk_front_tex: Texture2D = null
var _walk_back_tex: Texture2D = null
var _idle_front_frames: int = 1
var _idle_back_frames: int = 1
var _walk_front_frames: int = 1
var _walk_back_frames: int = 1
var _facing_back: bool = false
var _idle_time: float = 0.0
var _idle_fps: float = 5.5
var _walk_fps: float = 8.0
var _guide_target: Node3D = null
var _guide_arrow: MeshInstance3D = null
var _pathfinder: NetPathfinder = null
var _guide_path: Array[Vector2] = []
var _guide_path_timer: float = 0.0
var _guide_last_origin: Vector2 = Vector2.ZERO
var _guide_last_target: Vector2 = Vector2.ZERO
var _cam_focus_active: bool = false
var _cam_focus_pos: Vector3 = Vector3.ZERO
var _cam_locked_basis: Basis = Basis.IDENTITY
var _cam_basis_ready: bool = false
var _cam_look_ahead: Vector3 = Vector3.ZERO
var _cam_current_size: float = 5.4
var _cam_ground_y: float = 0.0
var _char_mat: ShaderMaterial = null
var _floor_shader_mats: Array[ShaderMaterial] = []
var _speed_zones: Array[Dictionary] = []
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _scan_cooldown: float = 0.0
var _walk_target_active: bool = false
var _walk_target_xz: Vector2 = Vector2.ZERO
var _walk_path: Array[Vector2] = []
var _walk_path_idx: int = 0
var _walk_replanned: bool = false
var _walk_stuck_timer: float = 0.0
var _walk_marker: MeshInstance3D = null
var _walk_dots: Array[MeshInstance3D] = []
var _dash_dir: Vector3 = Vector3(1.0, 0.0, 0.0)
var _last_move_dir: Vector3 = Vector3(0.707, 0.0, -0.707)
var _vel_xz: Vector2 = Vector2.ZERO
var _step_fx_accum: float = 0.0
var _ghost_accum: float = 0.0
var _cam_pulse: float = 0.0
var _warping: bool = false
var _resting: bool = false
var _rest_last_ms: int = -30000
var _base_focus_zoom: float = 0.86

func _ready() -> void:
	centered = true
	billboard = BaseMaterial3D.BILLBOARD_DISABLED
	rotation_degrees = Vector3(0.0, 45.0, 0.0)
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = true
	double_sided = true
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	scale = Vector3(1.0, ISO_PITCH_SCALE, 1.0)
	pixel_size = 0.0045
	modulate = Color(1.08, 1.06, 1.02, 1.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	position.y = _base_y
	if not bool(Global.p2.get("net_zoom_v3", false)):
		Global.p2["net_zoom_v3"] = true
		camera_ortho_size = ZOOM_DEFAULT
	elif Global.p2.has("net_camera_zoom"):
		camera_ortho_size = clampf(float(Global.p2["net_camera_zoom"]), ZOOM_MIN, ZOOM_MAX)
	else:
		camera_ortho_size = ZOOM_DEFAULT
	_cam_current_size = camera_ortho_size
	refresh_agent_texture()
	if not Global.character_changed.is_connected(refresh_agent_texture):
		Global.character_changed.connect(refresh_agent_texture)
	_setup_sensor()
	_setup_shadow()
	_setup_player_indicators()
	_setup_guide_arrow()

func _setup_player_indicators() -> void:
	if _foot_ring == null:
		_foot_ring = MeshInstance3D.new()
		_foot_ring.name = "PlayerFootRing"
		var torus := TorusMesh.new()
		torus.inner_radius = 0.34
		torus.outer_radius = 0.42
		torus.rings = 24
		torus.ring_segments = 8
		_foot_ring.mesh = torus
		_foot_ring_mat = StandardMaterial3D.new()
		_foot_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_foot_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_foot_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_foot_ring_mat.albedo_color = Color(NetPalette.PLAYER_RING_GOLD.r, NetPalette.PLAYER_RING_GOLD.g, NetPalette.PLAYER_RING_GOLD.b, 0.84)
		_foot_ring.material_override = _foot_ring_mat
		_foot_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_foot_ring.top_level = true
		add_child(_foot_ring)
	if _player_pip == null:
		_player_pip = Label3D.new()
		_player_pip.name = "PlayerPip"
		_player_pip.text = "▼"
		_player_pip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_player_pip.no_depth_test = true
		_player_pip.render_priority = 8
		_player_pip.font_size = 22
		_player_pip.outline_size = 7
		_player_pip.outline_modulate = NetPalette.OUTLINE
		_player_pip.pixel_size = 0.0046
		_player_pip.modulate = Color(NetPalette.PLAYER_RING_GOLD.r, NetPalette.PLAYER_RING_GOLD.g, NetPalette.PLAYER_RING_GOLD.b, 0.92)
		_player_pip.top_level = true
		add_child(_player_pip)

func _setup_guide_arrow() -> void:
	_guide_arrow = MeshInstance3D.new()
	_guide_arrow.name = "GuideArrow"
	var prism := PrismMesh.new()
	prism.size = Vector3(0.24, 0.28, 0.08)
	_guide_arrow.mesh = prism
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(NetPalette.PLAYER_DASH_TEAL.r, NetPalette.PLAYER_DASH_TEAL.g, NetPalette.PLAYER_DASH_TEAL.b, 0.88)
	_guide_arrow.material_override = mat
	_guide_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guide_arrow.top_level = true
	_guide_arrow.visible = false
	add_child(_guide_arrow)

func _ensure_pathfinder() -> NetPathfinder:
	if _pathfinder == null:
		_pathfinder = NetPathfinder.new()
	return _pathfinder

func _mark_nav_dirty() -> void:
	if _pathfinder != null:
		_pathfinder.mark_dirty()
	_guide_path_timer = 0.0

func find_nav_path(from_xz: Vector2, to_xz: Vector2) -> Array[Vector2]:
	return _ensure_pathfinder().find_path(from_xz, to_xz, room_bounds, _obstacles, _rect_obstacles)

func get_guide_path() -> Array[Vector2]:
	return _guide_path

func set_guide_target(target: Node3D) -> void:
	_guide_target = target
	_guide_path.clear()
	_guide_path_timer = 0.0
	if _guide_arrow and (target == null or not is_instance_valid(target)):
		_guide_arrow.visible = false

func is_warping() -> bool:
	return _warping

func get_guide_target() -> Node3D:
	if _guide_target and is_instance_valid(_guide_target):
		return _guide_target
	return null

func face_toward_world_pos(target_world_pos: Vector3) -> void:
	clear_walk_target()
	_vel_xz = Vector2.ZERO
	_move_input = Vector2.ZERO
	var delta_xz := Vector2(target_world_pos.x - global_position.x, target_world_pos.z - global_position.z)
	if delta_xz.length_squared() < 0.0004:
		return
	var sr := Vector2(0.7071, -0.7071)
	var sf := Vector2(-0.7071, -0.7071)
	if camera_node != null:
		var rx := Vector2(camera_node.global_basis.x.x, camera_node.global_basis.x.z)
		var fx := Vector2(-camera_node.global_basis.z.x, -camera_node.global_basis.z.z)
		if rx.length_squared() > 0.0001:
			sr = rx.normalized()
		if fx.length_squared() > 0.0001:
			sf = fx.normalized()
	var dir := delta_xz.normalized()
	var sx: float = dir.dot(sr)
	var sy: float = dir.dot(sf)
	if absf(sx) > 0.04:
		flip_h = sx < 0.0
	_facing_back = (sy > 0.45)
	var i_tex: Texture2D = _idle_back_tex if (_facing_back and _idle_back_tex != null) else _idle_front_tex
	var i_frames: int = _idle_back_frames if (_facing_back and _idle_back_tex != null) else _idle_front_frames
	if i_tex != null and texture != i_tex:
		texture = i_tex
		hframes = i_frames
		vframes = 1
		frame = 0
		_idle_time = 0.0
		_sync_char_shader_tex()

func get_ground_y() -> float:
	return _ground_y

func set_camera_focus(pos: Vector3, active: bool) -> void:
	_cam_focus_active = active
	_cam_focus_pos = pos

func set_camera_zoom(new_size: float, persist: bool = true) -> float:
	camera_ortho_size = clampf(new_size, ZOOM_MIN, ZOOM_MAX)
	if persist:
		Global.p2["net_camera_zoom"] = snappedf(camera_ortho_size, 0.01)
		SaveManager.save_game()
	camera_zoom_changed.emit(camera_ortho_size)
	return camera_ortho_size

func step_camera_zoom(delta_size: float) -> float:
	return set_camera_zoom(camera_ortho_size + delta_size, true)

func reset_or_toggle_zoom() -> float:
	if absf(camera_ortho_size - ZOOM_DEFAULT) <= 0.18:
		return set_camera_zoom(ZOOM_CLOSE, true)
	if absf(camera_ortho_size - ZOOM_CLOSE) <= 0.18:
		return set_camera_zoom(ZOOM_WIDE, true)
	return set_camera_zoom(ZOOM_DEFAULT, true)

func toggle_camera_zoom() -> float:
	return reset_or_toggle_zoom()

func get_zoom_multiplier() -> float:
	return ZOOM_DEFAULT / maxf(0.1, camera_ortho_size)

func _compute_camera_distance(span_width: float) -> float:
	return span_width / (2.0 * tan(deg_to_rad(CAMERA_PERSP_HFOV * 0.5)))

func _clamp_camera_focus(pt: Vector3, span: float) -> Vector3:
	var rect: Rect2 = minimap_rect if (minimap_rect.size.x > 1.0 and minimap_rect.size.y > 1.0) else Rect2(-room_bounds.x, -room_bounds.y, room_bounds.x * 2.0, room_bounds.y * 2.0)
	var margin := clampf(span * 0.16, 0.7, 1.5)
	if rect.size.x > margin * 2.0 + 1.0:
		pt.x = clampf(pt.x, rect.position.x + margin, rect.end.x - margin)
	else:
		pt.x = rect.get_center().x
	if rect.size.y > margin * 2.0 + 1.0:
		pt.z = clampf(pt.z, rect.position.y + margin, rect.end.y - margin)
	else:
		pt.z = rect.get_center().y
	return pt

func register_floor_shader_material(mat: ShaderMaterial) -> void:
	if mat and not _floor_shader_mats.has(mat):
		_floor_shader_mats.append(mat)

func _lock_camera_basis() -> void:
	if camera_node == null:
		return
	camera_node.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera_node.keep_aspect = Camera3D.KEEP_WIDTH
	camera_node.size = _cam_current_size
	camera_node.near = 0.5
	camera_node.far = 180.0
	_cam_locked_basis = Basis.from_euler(Vector3(deg_to_rad(-30.0), deg_to_rad(45.0), 0.0))
	_cam_basis_ready = true
	camera_node.global_basis = _cam_locked_basis
	_cam_current_size = camera_ortho_size

func _setup_shadow() -> void:
	_shadow = get_node_or_null("GroundShadow") as MeshInstance3D
	if _shadow == null:
		_shadow = MeshInstance3D.new()
		_shadow.name = "GroundShadow"
		var quad := QuadMesh.new()
		quad.size = Vector2(0.84, 0.84)
		_shadow.mesh = quad
		_shadow.rotation_degrees.x = -90.0
		_shadow.material_override = NetZoneBase.get_soft_shadow_material(0.62)
		_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_shadow)
	_shadow.scale = Vector3(1.0, 1.0, 1.0)
	_shadow.position = Vector3(0.0, (-position.y + _ground_y + 0.026) / ISO_PITCH_SCALE, 0.0)

func clear_obstacles() -> void:
	_obstacles.clear()
	_rect_obstacles.clear()
	_height_regions.clear()
	_floor_shader_mats.clear()
	_speed_zones.clear()
	_nearby.clear()
	_nearest = null
	nearest_interactable_changed.emit(null)
	minimap_rect = Rect2()
	_ground_y = 0.0
	_current_floor_label = "1F"
	_guide_path.clear()
	_mark_nav_dirty()

func add_speed_zone(rect: Rect2, boost_mult: float = 1.5) -> void:
	_speed_zones.append({"rect": rect, "mult": boost_mult})

func _get_speed_zone_mult(x: float, z: float) -> float:
	var m := 1.0
	var p := Vector2(x, z)
	for sz in _speed_zones:
		var r: Rect2 = sz["rect"]
		if r.has_point(p):
			m = maxf(m, float(sz["mult"]))
	return m

func pulse_camera(strength: float = 0.35) -> void:
	_cam_pulse = maxf(_cam_pulse, clampf(strength, 0.0, 1.0))

func is_dashing() -> bool:
	return _dash_timer > 0.0

func get_dash_dir() -> Vector3:
	return _dash_dir

func apply_hazard_knockback(dir_xz: Vector2, dist: float = 0.95) -> void:
	if _resting:
		stop_bench_rest()
	var n_dir: Vector2 = dir_xz.normalized() if dir_xz.length_squared() > 0.0001 else Vector2(0.0, 1.0)
	var target_xz: Vector2 = resolve_world_point(Vector2(position.x, position.z) + n_dir * dist, PLAYER_RADIUS)
	position.x = target_xz.x
	position.z = target_xz.y
	var g_k: Dictionary = _sample_ground(position.x, position.z)
	_ground_y = float(g_k["y"])
	position.y = _ground_y + _base_y
	_vel_xz = Vector2.ZERO
	_dash_timer = 0.0
	pulse_camera(0.42)
	SoundManager.play_cancel()

func toggle_bench_rest(bench_pos: Vector3) -> void:
	clear_walk_target()
	if _resting:
		stop_bench_rest()
		return
	_resting = true
	_vel_xz = Vector2.ZERO
	_move_input = Vector2.ZERO
	var push_xz: Vector2 = Vector2(position.x - bench_pos.x, position.z - bench_pos.z)
	if push_xz.length_squared() < 0.01:
		push_xz = Vector2(0.0, 1.0)
	var seat_xz: Vector2 = resolve_world_point(Vector2(bench_pos.x, bench_pos.z) + push_xz.normalized() * 0.52, PLAYER_RADIUS)
	position.x = seat_xz.x
	position.z = seat_xz.y
	_ground_y = float(_sample_ground(position.x, position.z)["y"])
	position.y = _ground_y + _base_y - 0.10
	_base_focus_zoom = camera_focus_zoom
	camera_focus_zoom = 1.12
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _rest_last_ms >= 20000:
		_rest_last_ms = now_ms
		PetManager.restore_hp(10)
		PetManager.add_synapse(4.0)
		SaveManager.save_game()
		SoundManager.play_heal()
		UIManager.show_toast("Took a quiet minute to catch your breath. (+10 HP, +4 Synapse)")
	else:
		SoundManager.play_select()
		UIManager.show_toast("Settled in for a quiet minute.")

func stop_bench_rest() -> void:
	if not _resting:
		return
	_resting = false
	camera_focus_zoom = _base_focus_zoom
	position.y = _ground_y + _base_y

func trigger_dash() -> bool:
	clear_walk_target()
	if _dash_cooldown > 0.0 or _dash_timer > 0.0 or _warping:
		return false
	if _resting:
		stop_bench_rest()
	if _move_input.length_squared() > 0.005:
		_dash_dir = _screen_to_iso_xz(_move_input).normalized()
	else:
		_dash_dir = _last_move_dir.normalized()
	# Face dash direction & switch into walk stride immediately so hero never dashes backward idle
	if camera_node != null:
		var sr_d := Vector2(camera_node.global_basis.x.x, camera_node.global_basis.x.z).normalized()
		var sf_d := Vector2(-camera_node.global_basis.z.x, -camera_node.global_basis.z.z).normalized()
		var d2 := Vector2(_dash_dir.x, _dash_dir.z)
		var sx_d: float = d2.dot(sr_d)
		var sy_d: float = d2.dot(sf_d)
		if absf(sx_d) > 0.08:
			flip_h = sx_d < 0.0
		if sy_d > 0.18:
			_facing_back = true
		elif sy_d < -0.18:
			_facing_back = false
		var w_tex_d: Texture2D = _walk_back_tex if (_facing_back and _walk_back_tex != null) else _walk_front_tex
		var w_fr_d: int = _walk_back_frames if (_facing_back and _walk_back_tex != null) else _walk_front_frames
		if w_tex_d != null and w_fr_d > 1:
			texture = w_tex_d
			hframes = w_fr_d
			vframes = 1
			frame = 1 % w_fr_d
			_sync_char_shader_tex()
	_dash_timer = DASH_DURATION
	_dash_cooldown = DASH_COOLDOWN
	_ghost_accum = 0.0
	_spawn_dash_ghost()
	pulse_camera(0.32)
	SoundManager.play_sfx("charge_shot", randf_range(1.65, 1.85), -6.5, true)
	if Global.has_method("haptic"):
		Global.haptic(12, 0.4)
	dash_state_changed.emit(false)
	return true

func _spawn_dash_ghost() -> void:
	var par := get_parent()
	if par == null or texture == null:
		return
	var ghost := Sprite3D.new()
	ghost.texture = texture
	ghost.hframes = hframes
	ghost.vframes = vframes
	ghost.frame = frame
	ghost.flip_h = flip_h
	ghost.pixel_size = pixel_size
	ghost.scale = scale
	ghost.centered = true
	ghost.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	ghost.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	ghost.shaded = false
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.modulate = Color(NetPalette.PLAYER_DASH_TEAL.r, NetPalette.PLAYER_DASH_TEAL.g, NetPalette.PLAYER_DASH_TEAL.b, 0.68)
	par.add_child(ghost)
	ghost.global_position = global_position
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate", Color(NetPalette.GOLD_LIGHT.r, NetPalette.GOLD_LIGHT.g, NetPalette.GOLD_LIGHT.b, 0.0), 0.26)
	tw.tween_callback(ghost.queue_free)

func trigger_pulse_scan() -> bool:
	if _scan_cooldown > 0.0 or _warping:
		return false
	if _resting:
		stop_bench_rest()
	_scan_cooldown = SCAN_COOLDOWN
	scan_state_changed.emit(false)
	pulse_camera(0.28)
	SoundManager.play_select()
	if Global.has_method("haptic"):
		Global.haptic(18, 0.55)
	var par := get_parent()
	if par:
		var ring := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		ring.mesh = q
		ring.rotation_degrees.x = -90.0
		var rmat := ShaderMaterial.new()
		rmat.shader = NetZoneBase.RING_FX_SHADER
		rmat.set_shader_parameter("accent_color", NetPalette.TEAL_LIGHT)
		rmat.set_shader_parameter("mode", 1)
		rmat.set_shader_parameter("intensity", 0.90)
		rmat.set_shader_parameter("speed", 3.2)
		ring.material_override = rmat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = Vector3(position.x, _ground_y + 0.05, position.z)
		ring.scale = Vector3(0.6, 0.6, 1.0)
		par.add_child(ring)
		var tw := ring.create_tween().set_parallel(true)
		tw.tween_property(ring, "scale", Vector3(SCAN_RADIUS * 2.0, SCAN_RADIUS * 2.0, 1.0), 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(rmat, "shader_parameter/intensity", 0.0, 0.62)
		tw.chain().tween_callback(ring.queue_free)
	pulse_scan_triggered.emit(Vector3(position.x, _ground_y, position.z), SCAN_RADIUS)
	return true

func project_screen_to_ground(cam: Camera3D, vp_pos: Vector2) -> Variant:
	if cam == null:
		return null
	var ro: Vector3 = cam.project_ray_origin(vp_pos)
	var rd: Vector3 = cam.project_ray_normal(vp_pos)
	if absf(rd.y) <= 0.001:
		return null
	var t0: float = (_ground_y - ro.y) / rd.y
	if t0 <= 0.5 or t0 >= 90.0:
		return null
	var hit0: Vector3 = ro + rd * t0
	var gy1: float = sample_ground_y(hit0.x, hit0.z)
	var t1: float = (gy1 - ro.y) / rd.y
	if t1 > 0.5 and t1 < 90.0:
		return ro + rd * t1
	return hit0

func set_walk_target(world_pos: Vector3) -> void:
	if _warping:
		return
	if _resting:
		stop_bench_rest()
	var from_xz := Vector2(position.x, position.z)
	var raw_to := Vector2(world_pos.x, world_pos.z)
	_walk_path = find_nav_path(from_xz, raw_to)
	if _walk_path.size() >= 2:
		_walk_path_idx = 1
		_walk_target_xz = _walk_path[_walk_path.size() - 1]
	else:
		var resolved: Vector2 = resolve_world_point(raw_to, PLAYER_RADIUS)
		_walk_path = [from_xz, resolved]
		_walk_path_idx = 1
		_walk_target_xz = resolved
	_walk_target_active = true
	_walk_replanned = false
	_walk_stuck_timer = 0.0
	if _walk_marker == null:
		_walk_marker = MeshInstance3D.new()
		_walk_marker.name = "TapWalkMarker"
		var q := QuadMesh.new()
		q.size = Vector2(0.55, 0.55)
		_walk_marker.mesh = q
		_walk_marker.rotation_degrees.x = -90.0
		var rmat := ShaderMaterial.new()
		rmat.shader = NetZoneBase.RING_FX_SHADER
		rmat.set_shader_parameter("accent_color", NetPalette.GOLD_LIGHT)
		rmat.set_shader_parameter("mode", 1)
		rmat.set_shader_parameter("intensity", 0.72)
		rmat.set_shader_parameter("speed", 2.4)
		_walk_marker.material_override = rmat
		_walk_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_walk_marker.top_level = true
		add_child(_walk_marker)
	_walk_marker.visible = true
	_walk_marker.global_position = Vector3(_walk_target_xz.x, sample_ground_y(_walk_target_xz.x, _walk_target_xz.y) + 0.035, _walk_target_xz.y)
	_update_walk_breadcrumbs()

func _update_walk_breadcrumbs() -> void:
	var max_dots: int = 8
	if _walk_dots.is_empty():
		var dot_mesh := QuadMesh.new()
		dot_mesh.size = Vector2(0.18, 0.18)
		var dot_mat := StandardMaterial3D.new()
		dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dot_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		dot_mat.albedo_color = Color(NetPalette.GOLD_LIGHT.r, NetPalette.GOLD_LIGHT.g, NetPalette.GOLD_LIGHT.b, 0.52)
		for i in range(max_dots):
			var dm := MeshInstance3D.new()
			dm.name = "WalkDot_%d" % i
			dm.mesh = dot_mesh
			dm.material_override = dot_mat
			dm.rotation_degrees.x = -90.0
			dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dm.top_level = true
			dm.visible = false
			add_child(dm)
			_walk_dots.append(dm)
	var pts: Array[Vector2] = _walk_path
	var total_len: float = 0.0
	for i in range(1, pts.size()):
		total_len += pts[i - 1].distance_to(pts[i])
	if total_len < 1.2 or pts.size() < 2:
		for d in _walk_dots:
			d.visible = false
		return
	var spacing: float = maxf(0.85, total_len / float(max_dots + 1))
	var dist_acc: float = spacing
	var seg_idx: int = 1
	var seg_pos: float = 0.0
	for di in range(max_dots):
		var placed: bool = false
		while seg_idx < pts.size():
			var a: Vector2 = pts[seg_idx - 1]
			var b: Vector2 = pts[seg_idx]
			var seg_len: float = a.distance_to(b)
			if seg_len > 0.001 and seg_pos + seg_len >= dist_acc:
				var t: float = clampf((dist_acc - seg_pos) / seg_len, 0.0, 1.0)
				var dp: Vector2 = a.lerp(b, t)
				_walk_dots[di].global_position = Vector3(dp.x, sample_ground_y(dp.x, dp.y) + 0.04, dp.y)
				_walk_dots[di].visible = true
				placed = true
				dist_acc += spacing
				break
			seg_pos += seg_len
			seg_idx += 1
		if not placed:
			_walk_dots[di].visible = false

func clear_walk_target() -> void:
	_walk_target_active = false
	_walk_path.clear()
	_walk_path_idx = 0
	_walk_replanned = false
	_walk_stuck_timer = 0.0
	if _walk_marker and is_instance_valid(_walk_marker):
		_walk_marker.visible = false
	for d in _walk_dots:
		if is_instance_valid(d):
			d.visible = false

func warp_to_position(target_pos: Vector3) -> void:
	clear_walk_target()
	if _warping:
		return
	_warping = true
	_move_input = Vector2.ZERO
	SoundManager.play_port_in()
	pulse_camera(0.45)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(func():
		reset_position(target_pos)
		_warping = false
	)

func add_rect_obstacle(rect: Rect2) -> void:
	_rect_obstacles.append(rect)
	_mark_nav_dirty()

func remove_rect_obstacle(rect: Rect2) -> void:
	for i in range(_rect_obstacles.size() - 1, -1, -1):
		if _rect_obstacles[i].is_equal_approx(rect):
			_rect_obstacles.remove_at(i)
	_mark_nav_dirty()

func add_height_region(rect: Rect2, y_start: float, y_end: float, axis: String = "flat", floor_label: String = "1F") -> void:
	_height_regions.append({
		"rect": rect,
		"y_start": y_start,
		"y_end": y_end,
		"axis": axis,
		"floor_label": floor_label
	})

func get_height_regions() -> Array[Dictionary]:
	return _height_regions

func get_rect_obstacles() -> Array[Rect2]:
	return _rect_obstacles

func _sample_ground(x: float, z: float) -> Dictionary:
	var best_y := 0.0
	var best_lbl := "1F"
	var p := Vector2(x, z)
	for r in _height_regions:
		var rect: Rect2 = r["rect"]
		if rect.has_point(p):
			var axis := str(r["axis"])
			var ys := float(r["y_start"])
			var ye := float(r["y_end"])
			if axis == "x":
				var t := clampf((x - rect.position.x) / maxf(0.01, rect.size.x), 0.0, 1.0)
				best_y = lerpf(ys, ye, t)
			elif axis == "z":
				var t := clampf((z - rect.position.y) / maxf(0.01, rect.size.y), 0.0, 1.0)
				best_y = lerpf(ys, ye, t)
			else:
				best_y = ys
			var r_lbl: String = str(r["floor_label"])
			if r_lbl != "":
				best_lbl = r_lbl
	return {"y": best_y, "label": best_lbl}

func sample_ground_y(x: float, z: float) -> float:
	return float(_sample_ground(x, z)["y"])

func resolve_world_point(p: Vector2, radius: float = 0.28) -> Vector2:
	var out := p
	for _iter in 2:
		for obs in _obstacles:
			var center: Vector2 = obs["pos"]
			var min_dist: float = radius + float(obs["radius"])
			var delta := out - center
			var dist_sq := delta.length_squared()
			if dist_sq < min_dist * min_dist:
				var dist := sqrt(dist_sq)
				var normal := (delta / dist) if dist > 0.0001 else Vector2(0.0, 1.0)
				out = center + normal * min_dist
		for r in _rect_obstacles:
			var min_x := r.position.x - radius
			var max_x := r.end.x + radius
			var min_z := r.position.y - radius
			var max_z := r.end.y + radius
			if out.x > min_x and out.x < max_x and out.y > min_z and out.y < max_z:
				var dl := out.x - min_x
				var dr := max_x - out.x
				var dt := out.y - min_z
				var db := max_z - out.y
				var m := minf(minf(dl, dr), minf(dt, db))
				if m == dl:
					out.x = min_x
				elif m == dr:
					out.x = max_x
				elif m == dt:
					out.y = min_z
				else:
					out.y = max_z
	return Vector2(clampf(out.x, -room_bounds.x, room_bounds.x), clampf(out.y, -room_bounds.y, room_bounds.y))

func add_obstacle(pos_xz: Vector2, radius: float) -> void:
	if radius > 0.0:
		_obstacles.append({"pos": pos_xz, "radius": radius})
		_mark_nav_dirty()

func _count_strip_frames(tex: Texture2D) -> int:
	if tex == null:
		return 1
	return maxi(1, int(round(float(tex.get_width()) / maxf(1.0, float(tex.get_height())))))

func refresh_agent_texture(_cid: String = "") -> void:
	var cid := CharacterManager.resolve_id("active")
	var idle_front_path := "res://assets/sprites/net/ow_chars/ow_%s_idle_front.png" % cid
	var idle_back_path := "res://assets/sprites/net/ow_chars/ow_%s_idle_back.png" % cid
	var walk_front_path := "res://assets/sprites/net/ow_chars/ow_%s_walk_front.png" % cid
	var walk_back_path := "res://assets/sprites/net/ow_chars/ow_%s_walk_back.png" % cid
	var ow_idle_path := "res://assets/sprites/net/ow_chars/ow_%s.png" % cid
	var ow_walk_path := "res://assets/sprites/net/ow_chars/ow_%s_walk.png" % cid

	_idle_front_tex = (load(idle_front_path) as Texture2D) if ResourceLoader.exists(idle_front_path) else null
	if _idle_front_tex == null and ResourceLoader.exists(ow_idle_path):
		_idle_front_tex = load(ow_idle_path) as Texture2D
	if _idle_front_tex == null:
		_idle_front_tex = CharacterManager.get_model_texture("active")

	_idle_back_tex = (load(idle_back_path) as Texture2D) if ResourceLoader.exists(idle_back_path) else null

	_walk_front_tex = (load(walk_front_path) as Texture2D) if ResourceLoader.exists(walk_front_path) else null
	if _walk_front_tex == null and ResourceLoader.exists(ow_walk_path):
		_walk_front_tex = load(ow_walk_path) as Texture2D
	if _walk_front_tex == null:
		_walk_front_tex = CharacterManager.get_walk_texture("active")

	_walk_back_tex = (load(walk_back_path) as Texture2D) if ResourceLoader.exists(walk_back_path) else null

	_idle_front_frames = _count_strip_frames(_idle_front_tex)
	_idle_back_frames = _count_strip_frames(_idle_back_tex)
	_walk_front_frames = _count_strip_frames(_walk_front_tex)
	_walk_back_frames = _count_strip_frames(_walk_back_tex)
	_walk_fps = 10.0 if _walk_front_frames >= 6 else 8.0
	_idle_time = 0.0

	if _idle_front_tex:
		texture = _idle_front_tex
		hframes = _idle_front_frames
		vframes = 1
		frame = 0
		var h := maxf(1.0, float(_idle_front_tex.get_height()))
		var bot_pad := NetZoneBase.get_texture_bottom_pad(_idle_front_tex)
		pixel_size = PLAYER_HEIGHT / h
		scale = Vector3(1.0, ISO_PITCH_SCALE, 1.0)
		_base_y = (PLAYER_HEIGHT * 0.5 - bot_pad * pixel_size) * ISO_PITCH_SCALE
		position.y = _ground_y + _base_y
		if _shadow:
			_shadow.position.y = (-position.y + _ground_y + 0.026) / ISO_PITCH_SCALE
		_sync_char_shader_tex()

func _sync_char_shader_tex() -> void:
	if texture == null:
		return
	if _char_mat == null:
		_char_mat = NetMeshBuilder.create_char_sprite_material(texture, Color(1.06, 1.05, 1.02, 1.0), 0.44, NetPalette.PLAYER_RING_GOLD, 0.62, 0.0)
		material_override = _char_mat
	else:
		_char_mat.set_shader_parameter("albedo_tex", texture)

func _setup_sensor() -> void:
	_sensor = get_node_or_null("InteractSensor") as Area3D
	if _sensor == null:
		_sensor = Area3D.new()
		_sensor.name = "InteractSensor"
		_sensor.collision_layer = 1
		_sensor.collision_mask = 2
		var cs := CollisionShape3D.new()
		var shp := SphereShape3D.new()
		shp.radius = 0.45
		cs.shape = shp
		_sensor.add_child(cs)
		add_child(_sensor)
	if not _sensor.area_entered.is_connected(_on_area_entered):
		_sensor.area_entered.connect(_on_area_entered)
	if not _sensor.area_exited.is_connected(_on_area_exited):
		_sensor.area_exited.connect(_on_area_exited)

func set_move_input(vec: Vector2) -> void:
	_move_input = vec.limit_length(1.0)
	if _move_input.length_squared() > 0.01:
		clear_walk_target()

func reset_position(pos: Vector3 = Vector3.ZERO, play_beam: bool = false) -> void:
	clear_walk_target()
	var g := _sample_ground(pos.x, pos.z)
	_ground_y = float(g["y"])
	position = Vector3(pos.x, _ground_y + _base_y, pos.z)
	_move_input = Vector2.ZERO
	_vel_xz = Vector2.ZERO
	_facing_back = false
	_idle_time = 0.0
	_nearby.clear()
	_resync_overlaps_ticks = 3
	_update_nearest(true)
	if _shadow:
		_shadow.position.y = (-position.y + _ground_y + 0.026) / ISO_PITCH_SCALE
	_sync_player_indicators(0.0)
	var lbl := str(g["label"])
	if lbl != _current_floor_label:
		_current_floor_label = lbl
		floor_level_changed.emit(_current_floor_label)

	_cam_ground_y = _ground_y
	_cam_look_ahead = Vector3.ZERO
	_cam_current_size = camera_ortho_size
	if camera_node:
		_lock_camera_basis()
		camera_node.size = _cam_current_size
		var fpt := _clamp_camera_focus(Vector3(position.x, _ground_y + 0.35, position.z), _cam_current_size)
		camera_node.position = fpt + CAMERA_BACK_DIR.normalized() * CAMERA_ORTHO_DIST
	if play_beam and is_inside_tree():
		play_jack_in_beam()

func play_jack_in_beam() -> void:
	var beam := MeshInstance3D.new()
	beam.name = "JackInBeam"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.24
	cyl.bottom_radius = 0.24
	cyl.height = 2.6
	cyl.radial_segments = 12
	beam.mesh = cyl
	var mat := ShaderMaterial.new()
	mat.shader = NetZoneBase.HOLO_BEAM_SHADER
	mat.set_shader_parameter("accent_color", NetPalette.TEAL_LIGHT)
	mat.set_shader_parameter("opacity", 0.36)
	mat.set_shader_parameter("scan_speed", 3.6)
	beam.material_override = mat
	beam.position = Vector3(position.x, _ground_y + 1.3, position.z)
	get_parent().add_child(beam)

	modulate.a = 0.35
	var p_tw := create_tween()
	p_tw.tween_property(self, "modulate:a", 1.0, 0.20)

	var b_tw := beam.create_tween().set_parallel(true)
	b_tw.tween_property(beam, "scale", Vector3(0.02, 1.0, 0.02), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	b_tw.tween_property(mat, "shader_parameter/opacity", 0.0, 0.24)
	b_tw.chain().tween_callback(beam.queue_free)

func get_nearest_interactable() -> NetInteractable:
	if _nearest and not is_instance_valid(_nearest):
		_nearest = null
	return _nearest

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _dash_cooldown > 0.0:
		_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
		if _dash_cooldown <= 0.0:
			dash_state_changed.emit(true)
	if _scan_cooldown > 0.0:
		_scan_cooldown = maxf(0.0, _scan_cooldown - delta)
		if _scan_cooldown <= 0.0:
			scan_state_changed.emit(true)
	_cam_pulse = maxf(0.0, _cam_pulse - delta * 2.8)

	var g := _sample_ground(position.x, position.z)
	_ground_y = float(g["y"])
	var g_lbl := str(g["label"])
	if g_lbl != _current_floor_label:
		_current_floor_label = g_lbl
		floor_level_changed.emit(_current_floor_label)

	if _warping:
		pass
	elif _resting:
		if _move_input.length_squared() > 0.05:
			stop_bench_rest()
		else:
			_vel_xz = Vector2.ZERO
			position.y = lerpf(position.y, _ground_y + _base_y - 0.10, clampf(delta * 10.0, 0.0, 1.0))
	elif _dash_timer > 0.0:
		_dash_timer -= delta
		_vel_xz = Vector2(_dash_dir.x, _dash_dir.z) * (move_speed * DASH_SPEED_MULT)
		position.x = clampf(position.x + _vel_xz.x * delta, -room_bounds.x, room_bounds.x)
		position.z = clampf(position.z + _vel_xz.y * delta, -room_bounds.y, room_bounds.y)
		_resolve_obstacles()
		g = _sample_ground(position.x, position.z)
		_ground_y = float(g["y"])
		g_lbl = str(g["label"])
		if g_lbl != _current_floor_label:
			_current_floor_label = g_lbl
			floor_level_changed.emit(_current_floor_label)
		_ghost_accum += delta
		if _ghost_accum >= 0.055:
			_ghost_accum = 0.0
			_spawn_dash_ghost()
	else:
		var target_vel := Vector2.ZERO
		if _move_input.length_squared() > 0.005:
			var world_dir := _screen_to_iso_xz(_move_input)
			if world_dir.length_squared() > 0.001:
				_last_move_dir = world_dir.normalized()
			var spd := move_speed * _get_speed_zone_mult(position.x, position.z)
			target_vel = Vector2(world_dir.x, world_dir.z) * spd
			if absf(_move_input.x) > 0.12:
				flip_h = _move_input.x < 0.0
			if _move_input.y < -0.18:
				_facing_back = true
			elif _move_input.y > 0.18:
				_facing_back = false
		elif _walk_target_active:
			var cur_xz := Vector2(position.x, position.z)
			while _walk_path_idx < _walk_path.size() - 1 and cur_xz.distance_to(_walk_path[_walk_path_idx]) < 0.36:
				_walk_path_idx += 1
			var active_wp: Vector2 = _walk_path[_walk_path_idx] if _walk_path_idx < _walk_path.size() else _walk_target_xz
			var is_final_wp: bool = _walk_path_idx >= _walk_path.size() - 1
			var to_wt: Vector2 = active_wp - cur_xz
			if is_final_wp and to_wt.length() < 0.28:
				clear_walk_target()
			elif to_wt.length() > 0.001:
				var wdir: Vector2 = to_wt.normalized()
				_last_move_dir = Vector3(wdir.x, 0.0, wdir.y)
				var spd_w: float = move_speed * _get_speed_zone_mult(position.x, position.z)
				target_vel = wdir * spd_w
				if camera_node:
					var sr_w := Vector2(camera_node.global_basis.x.x, camera_node.global_basis.x.z).normalized()
					var sf_w := Vector2(-camera_node.global_basis.z.x, -camera_node.global_basis.z.z).normalized()
					var sx_w: float = wdir.dot(sr_w)
					var sy_w: float = wdir.dot(sf_w)
					if absf(sx_w) > 0.12:
						flip_h = sx_w < 0.0
					if sy_w > 0.18:
						_facing_back = true
					elif sy_w < -0.18:
						_facing_back = false
		var rate := MOVE_ACCEL if target_vel.length_squared() > 0.01 else MOVE_DECEL
		_vel_xz = _vel_xz.lerp(target_vel, 1.0 - exp(-rate * delta))
		if _vel_xz.length_squared() > 0.004:
			var prev_pos_w := Vector2(position.x, position.z)
			position.x = clampf(position.x + _vel_xz.x * delta, -room_bounds.x, room_bounds.x)
			position.z = clampf(position.z + _vel_xz.y * delta, -room_bounds.y, room_bounds.y)
			_resolve_obstacles()
			if _walk_target_active:
				if prev_pos_w.distance_to(Vector2(position.x, position.z)) < 0.015:
					_walk_stuck_timer += delta
					if _walk_stuck_timer >= 0.40:
						if not _walk_replanned:
							_walk_replanned = true
							_walk_stuck_timer = 0.0
							var replan: Array[Vector2] = find_nav_path(Vector2(position.x, position.z), _walk_target_xz)
							if replan.size() >= 2:
								_walk_path = replan
								_walk_path_idx = 1
								_update_walk_breadcrumbs()
							else:
								clear_walk_target()
						else:
							clear_walk_target()
				else:
					_walk_stuck_timer = 0.0
			g = _sample_ground(position.x, position.z)
			_ground_y = float(g["y"])
			g_lbl = str(g["label"])
			if g_lbl != _current_floor_label:
				_current_floor_label = g_lbl
				floor_level_changed.emit(_current_floor_label)
			var move_ratio := clampf(_vel_xz.length() / maxf(0.1, move_speed), 0.35, 1.6)
			_idle_time = 0.0
			scale = Vector3(1.0, ISO_PITCH_SCALE, 1.0)
			var w_tex: Texture2D = _walk_back_tex if (_facing_back and _walk_back_tex != null) else _walk_front_tex
			var w_frames: int = _walk_back_frames if (_facing_back and _walk_back_tex != null) else _walk_front_frames
			if w_tex and w_frames > 1:
				if texture != w_tex:
					texture = w_tex
					hframes = w_frames
					vframes = 1
					_sync_char_shader_tex()
				_walk_time += delta * _walk_fps * move_ratio
				frame = int(_walk_time) % w_frames
				position.y = _ground_y + _base_y + absf(sin(_walk_time * PI * 0.5)) * 0.012
			else:
				_walk_time += delta * 12.0 * move_ratio
				position.y = _ground_y + _base_y + absf(sin(_walk_time)) * 0.075
			_step_fx_accum += delta * move_ratio
			if _step_fx_accum >= 0.30:
				_step_fx_accum = 0.0
				_spawn_step_spark()
		else:
			_vel_xz = Vector2.ZERO
			_walk_time = 0.0
			_step_fx_accum = 0.22
			var i_tex: Texture2D = _idle_back_tex if (_facing_back and _idle_back_tex != null) else _idle_front_tex
			var i_frames: int = _idle_back_frames if (_facing_back and _idle_back_tex != null) else _idle_front_frames
			if i_tex and texture != i_tex:
				texture = i_tex
				hframes = i_frames
				vframes = 1
				frame = 0
				_idle_time = 0.0
				_sync_char_shader_tex()
			if i_frames > 1:
				scale = Vector3(1.0, ISO_PITCH_SCALE, 1.0)
				_idle_time += delta * _idle_fps
				frame = int(_idle_time) % i_frames
				position.y = lerpf(position.y, _ground_y + _base_y, clampf(delta * 12.0, 0.0, 1.0))
			else:
				var breathe := 1.0 + sin(_pip_time * 3.0) * 0.018
				scale = Vector3(1.0 - (breathe - 1.0) * 0.45, ISO_PITCH_SCALE * breathe, 1.0)
				position.y = lerpf(position.y, _ground_y + _base_y * breathe, clampf(delta * 12.0, 0.0, 1.0))

	if _shadow:
		_shadow.position.y = (-position.y + _ground_y + 0.026) / ISO_PITCH_SCALE
	_sync_player_indicators(delta)

	if camera_node:
		if not _cam_basis_ready:
			_lock_camera_basis()
		_cam_ground_y = lerpf(_cam_ground_y, _ground_y, 1.0 - exp(-5.5 * delta))
		var eff_ahead := clampf(camera_ortho_size * 0.11, 0.32, 0.85)
		var desired_ahead := (_screen_to_iso_xz(_move_input) * eff_ahead) if (_move_input.length_squared() > 0.005 and not _cam_focus_active) else Vector3.ZERO
		_cam_look_ahead = _cam_look_ahead.lerp(desired_ahead, 1.0 - exp(-3.5 * delta))

		var focus_pt := Vector3(position.x, _cam_ground_y + 0.35, position.z) + _cam_look_ahead
		if _cam_focus_active:
			focus_pt = Vector3(position.x, _cam_ground_y + 0.35, position.z).lerp(Vector3(_cam_focus_pos.x, _cam_focus_pos.y + 0.45, _cam_focus_pos.z), 0.48)
		else:
			focus_pt = _clamp_camera_focus(focus_pt, _cam_current_size)

		var desired_size := camera_ortho_size * (camera_focus_zoom if (_cam_focus_active or _resting) else 1.0) * (1.0 - _cam_pulse * 0.065)
		_cam_current_size = lerpf(_cam_current_size, desired_size, 1.0 - exp(-7.5 * delta))
		var k := 1.0 - exp(-camera_follow_speed * delta)
		camera_node.size = _cam_current_size
		camera_node.position = camera_node.position.lerp(focus_pt + CAMERA_BACK_DIR.normalized() * CAMERA_ORTHO_DIST, k)
		camera_node.global_basis = _cam_locked_basis

	if not _floor_shader_mats.is_empty():
		var p_world := Vector3(position.x, _ground_y, position.z)
		for mat in _floor_shader_mats:
			if is_instance_valid(mat):
				mat.set_shader_parameter("player_world_pos", p_world)

	if _guide_arrow:
		if _guide_target and is_instance_valid(_guide_target):
			var p_xz := Vector2(global_position.x, global_position.z)
			var t_xz := Vector2(_guide_target.global_position.x, _guide_target.global_position.z)
			var to_final := t_xz - p_xz
			if to_final.length() > 1.35:
				_guide_path_timer -= delta
				if _guide_path.is_empty() or _guide_path_timer <= 0.0 or p_xz.distance_to(_guide_last_origin) > 0.65 or t_xz.distance_to(_guide_last_target) > 0.45:
					_guide_last_origin = p_xz
					_guide_last_target = t_xz
					_guide_path_timer = 0.30
					_guide_path = find_nav_path(p_xz, t_xz)
				var steer_pt: Vector2 = t_xz
				if _guide_path.size() >= 2:
					var gp_idx: int = 1
					while gp_idx < _guide_path.size() - 1 and p_xz.distance_to(_guide_path[gp_idx]) < 0.55:
						gp_idx += 1
					steer_pt = _guide_path[gp_idx]
				var to_g: Vector2 = steer_pt - p_xz
				if to_g.length_squared() < 0.01:
					to_g = to_final
				var dir: Vector2 = to_g.normalized()
				var pulse: float = 1.0 + sin(_pip_time * 5.0) * 0.12
				_guide_arrow.visible = true
				_guide_arrow.scale = Vector3(pulse, pulse, pulse)
				_guide_arrow.global_position = Vector3(global_position.x + dir.x * 0.80, _ground_y + 0.09 + sin(_pip_time * 5.0) * 0.025, global_position.z + dir.y * 0.80)
				_guide_arrow.global_rotation = Vector3(PI * 0.5, -atan2(dir.x, dir.y) + PI, 0.0)
			else:
				_guide_path.clear()
				_guide_arrow.visible = false
		else:
			_guide_path.clear()
			_guide_arrow.visible = false

	_update_nearest(false)

func _sync_player_indicators(delta: float) -> void:
	_pip_time += delta
	var show_ind := visible and not _warping and modulate.a > 0.15
	if _char_mat != null:
		_char_mat.set_shader_parameter("alpha_mult", modulate.a)
	if _foot_ring:
		_foot_ring.visible = show_ind
		_foot_ring.global_position = Vector3(global_position.x, _ground_y + 0.036, global_position.z)
		var ring_s := 1.0 + sin(_pip_time * 3.6) * 0.045
		if _dash_timer > 0.0:
			ring_s = 1.24
		var z_ring := clampf(_cam_current_size / 5.0, 0.84, 1.08)
		_foot_ring.scale = Vector3(ring_s * z_ring, 0.45, ring_s * z_ring)
		if _foot_ring_mat:
			var rcol := NetPalette.PLAYER_DASH_TEAL if _dash_timer > 0.0 else NetPalette.PLAYER_RING_GOLD
			_foot_ring_mat.albedo_color = Color(rcol.r, rcol.g, rcol.b, 0.95 if _dash_timer > 0.0 else 0.84)
	if _player_pip:
		_player_pip.visible = show_ind
		var bob := sin(_pip_time * 4.2) * 0.035
		_player_pip.pixel_size = 0.0040 * clampf(_cam_current_size / 5.5, 0.82, 1.15)
		_player_pip.global_position = Vector3(global_position.x, position.y + 0.78 + bob, global_position.z)

func _resolve_obstacles() -> void:
	if _obstacles.is_empty() and _rect_obstacles.is_empty():
		return
	var p := Vector2(position.x, position.z)
	for _iter in 3:
		for obs in _obstacles:
			var center: Vector2 = obs["pos"]
			var min_dist: float = PLAYER_RADIUS + float(obs["radius"])
			var delta := p - center
			var dist_sq := delta.length_squared()
			if dist_sq < min_dist * min_dist:
				var dist := sqrt(dist_sq)
				var normal := (delta / dist) if dist > 0.0001 else Vector2(0.0, 1.0)
				p = center + normal * min_dist
		for r in _rect_obstacles:
			var min_x := r.position.x - PLAYER_RADIUS
			var max_x := r.end.x + PLAYER_RADIUS
			var min_z := r.position.y - PLAYER_RADIUS
			var max_z := r.end.y + PLAYER_RADIUS
			if p.x > min_x and p.x < max_x and p.y > min_z and p.y < max_z:
				var dl := p.x - min_x
				var dr := max_x - p.x
				var dt := p.y - min_z
				var db := max_z - p.y
				var m := minf(minf(dl, dr), minf(dt, db))
				if m == dl:
					p.x = min_x
				elif m == dr:
					p.x = max_x
				elif m == dt:
					p.y = min_z
				else:
					p.y = max_z
	position.x = clampf(p.x, -room_bounds.x, room_bounds.x)
	position.z = clampf(p.y, -room_bounds.y, room_bounds.y)

func _screen_to_iso_xz(drag: Vector2) -> Vector3:
	if camera_node:
		var right := camera_node.global_basis.x
		right.y = 0.0
		right = right.normalized()
		var forward := -camera_node.global_basis.z
		forward.y = 0.0
		forward = forward.normalized()
		# Screen Y is down, so dragging up (negative Y) moves forward (+forward).
		return (right * drag.x + forward * (-drag.y)).normalized() * drag.length()
	# Fallback 45-deg isometric axes
	return Vector3(drag.x - drag.y, 0.0, drag.x + drag.y).normalized() * drag.length()

func _on_area_entered(area: Area3D) -> void:
	if area is NetInteractable and not _nearby.has(area):
		_nearby.append(area)
		_update_nearest(true)

func _on_area_exited(area: Area3D) -> void:
	if area is NetInteractable:
		_nearby.erase(area)
		_update_nearest(true)

func _spawn_step_spark() -> void:
	if SoundManager and SoundManager.sfx_enabled:
		SoundManager.play_step()
	var par := get_parent()
	if par == null:
		return
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	mi.mesh = quad
	mi.rotation_degrees.x = -90.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(NetPalette.GOLD_LIGHT.r, NetPalette.GOLD_LIGHT.g, NetPalette.GOLD_LIGHT.b, 0.42)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(position.x, _ground_y + 0.032, position.z)
	par.add_child(mi)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.9, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
	tw.chain().tween_callback(mi.queue_free)

func _update_nearest(force_emit: bool) -> void:
	if _resync_overlaps_ticks > 0 and _sensor != null:
		_resync_overlaps_ticks -= 1
		for a in _sensor.get_overlapping_areas():
			if a is NetInteractable and a.is_inside_tree() and not _nearby.has(a):
				_nearby.append(a as NetInteractable)
	var best: NetInteractable = null
	var best_d2 := INF
	var i := _nearby.size() - 1
	while i >= 0:
		var item := _nearby[i]
		if not is_instance_valid(item) or not item.is_inside_tree():
			_nearby.remove_at(i)
		else:
			var ipos := item.global_position
			var dy := absf(ipos.y - _ground_y)
			if dy <= 1.25:
				var d2 := Vector2(ipos.x - global_position.x, ipos.z - global_position.z).length_squared() + dy * dy
				var score := d2 - (1.25 if not item.interact_id.begins_with("npc:") else 0.0)
				if score < best_d2:
					best_d2 = score
					best = item
		i -= 1

	if best != _nearest or force_emit:
		if _nearest and is_instance_valid(_nearest):
			_nearest.set_highlighted(false)
		_nearest = best
		if _nearest:
			_nearest.set_highlighted(true)
		nearest_interactable_changed.emit(_nearest)
