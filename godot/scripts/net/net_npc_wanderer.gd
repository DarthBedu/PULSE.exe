extends Node3D
class_name NetNpcWanderer

## Lightweight overworld NPC / hover-drone controller for Net 2.0 plazas.
## Supports station-keeper idle, waypoint patrol, hover-drone flight,
## and proximity / ambient floating chatter bubbles.

var _sprite: Sprite3D = null
var _shadow: MeshInstance3D = null
var _emote_root: Node3D = null
var _emote_lbl: Label3D = null

var _waypoints: Array[Vector3] = []
var _wp_idx: int = 0
var _chatter_lines: Array[String] = []
var _chatter_idx: int = 0
var _move_speed: float = 1.35
var _is_hover_drone: bool = false
var _player_node: Node3D = null
var _base_y: float = 0.52
var _half_height: float = 0.52
var _idle_tex: Texture2D = null
var _idle_hframes: int = 1
var _idle_t: float = 0.0
var _idle_fps: float = 4.5
var _walk_tex: Texture2D = null
var _walk_hframes: int = 1
var _walk_vframes: int = 1
var _walk_row_offset: int = 0
var _walk_fps: float = 7.5
var _faces_left: bool = false

var _time: float = 0.0
var _walk_t: float = 0.0
var _pause_timer: float = 0.0
var _bubble_timer: float = 0.0
var _bubble_cooldown: float = 0.0
var _ambient_timer: float = 6.0
var _idle_style: String = "stand"
var _vignette_timer: float = 4.0
var _accent_color: Color = Color.CYAN
var _active_chatter: String = ""
var _hop_offset: float = 0.0
var _stuck_timer: float = 0.0
var _look_timer: float = 3.8
var _greet_cooldown: float = 0.0
var _dust_accum: float = 0.0

func setup(
	npc_name: String,
	tex: Texture2D,
	target_height: float,
	waypoints: Array[Vector3],
	chatter_lines: Array[String],
	accent_color: Color,
	move_speed: float = 1.35,
	is_hover_drone: bool = false,
	player_node: Node3D = null,
	walk_tex: Texture2D = null,
	tint: Color = Color.WHITE,
	idle_style: String = "stand"
) -> void:
	name = npc_name
	_waypoints = waypoints
	_chatter_lines = chatter_lines
	_move_speed = move_speed
	_is_hover_drone = is_hover_drone
	_player_node = player_node
	_idle_tex = tex
	_walk_tex = walk_tex
	_idle_style = idle_style
	_accent_color = accent_color
	_idle_hframes = 1
	if _idle_tex and float(_idle_tex.get_width()) > float(_idle_tex.get_height()) * 1.4:
		_idle_hframes = maxi(1, int(round(float(_idle_tex.get_width()) / maxf(1.0, float(_idle_tex.get_height())))))
	if _walk_tex and _idle_tex:
		var cell_h := maxf(1.0, float(_idle_tex.get_height()))
		_walk_hframes = maxi(1, int(round(float(_walk_tex.get_width()) / cell_h)))
		_walk_vframes = maxi(1, int(round(float(_walk_tex.get_height()) / cell_h)))
		_walk_row_offset = _walk_hframes if _walk_vframes > 1 else 0
		# Citizen multi-row walk sheets (npc_citizen_a/b_walk.png) are drawn facing LEFT
		_faces_left = _walk_vframes > 1
	_half_height = target_height * 0.5
	var deck_y := 0.0
	var hover_h := 0.0
	if not _waypoints.is_empty():
		var wp0 := _waypoints[0]
		if is_hover_drone:
			if wp0.y < 0.1 or wp0.y > 1.4:
				deck_y = wp0.y - 0.9
				hover_h = 0.9
			else:
				deck_y = 0.0
				hover_h = wp0.y
		else:
			deck_y = wp0.y
	var h := maxf(1.0, float(tex.get_height())) if tex else 64.0
	var bot_pad := NetZoneBase.get_texture_bottom_pad(tex)
	var px := target_height / h
	_base_y = hover_h + (_half_height - bot_pad * px) * NetZoneBase.ISO_PITCH_SCALE + (-0.12 if (_idle_style == "sit" and not is_hover_drone) else 0.0)

	_sprite = Sprite3D.new()
	_sprite.name = "Sprite3D"
	_sprite.texture = tex
	_sprite.hframes = _idle_hframes
	_sprite.vframes = 1
	_sprite.frame = 0
	_sprite.modulate = tint * Color(0.86, 0.84, 0.89, 1.0)
	_sprite.centered = true
	_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_sprite.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.shaded = true
	_sprite.double_sided = true
	_sprite.pixel_size = px
	_sprite.scale = Vector3(1.0, NetZoneBase.ISO_PITCH_SCALE, 1.0)
	_sprite.position = Vector3(0.0, _base_y, 0.0)
	add_child(_sprite)

	_shadow = MeshInstance3D.new()
	_shadow.name = "GroundShadow"
	var quad := QuadMesh.new()
	var sh_d := 0.62 if is_hover_drone else 0.78
	quad.size = Vector2(sh_d, sh_d)
	_shadow.mesh = quad
	_shadow.rotation_degrees.x = -90.0
	_shadow.material_override = NetZoneBase.get_soft_shadow_material(0.46)
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.position = Vector3(0.0, 0.026, 0.0)
	add_child(_shadow)

	_emote_root = Node3D.new()
	_emote_root.name = "EmoteRoot"
	_emote_root.position = Vector3(0.0, _base_y + _half_height + 0.45, 0.0)
	_emote_root.visible = false
	add_child(_emote_root)

	var emote_plate := NetChatterBus.create_framed_plate(_emote_root, accent_color, 9, 10)
	var eb_mi := emote_plate.get_node_or_null("Border") as MeshInstance3D
	var ef_mi := emote_plate.get_node_or_null("Fill") as MeshInstance3D
	if eb_mi and eb_mi.mesh is QuadMesh:
		(eb_mi.mesh as QuadMesh).size = Vector2(0.34, 0.34)
	if ef_mi and ef_mi.mesh is QuadMesh:
		(ef_mi.mesh as QuadMesh).size = Vector2(0.28, 0.28)

	_emote_lbl = Label3D.new()
	_emote_lbl.name = "EmoteLabel"
	_emote_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_emote_lbl.no_depth_test = true
	_emote_lbl.render_priority = 12
	_emote_lbl.font_size = 28
	_emote_lbl.outline_size = 5
	_emote_lbl.outline_modulate = NetPalette.OUTLINE
	_emote_lbl.modulate = Color(1.0, 0.9, 0.35)
	_emote_root.add_child(_emote_lbl)

	if is_hover_drone:
		var cone := MeshInstance3D.new()
		cone.name = "ScanCone"
		var cmesh := CylinderMesh.new()
		cmesh.top_radius = 0.07
		cmesh.bottom_radius = 0.56
		cmesh.height = 0.88
		cmesh.radial_segments = 14
		cmesh.cap_top = false
		cmesh.cap_bottom = false
		cone.mesh = cmesh
		var cmat := ShaderMaterial.new()
		cmat.shader = NetZoneBase.HOLO_BEAM_SHADER
		cmat.set_shader_parameter("accent_color", accent_color)
		cmat.set_shader_parameter("opacity", 0.22)
		cmat.set_shader_parameter("scan_speed", 1.8)
		cone.material_override = cmat
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.position = Vector3(0.0, _base_y - 0.52, 0.0)
		add_child(cone)

		var sring := MeshInstance3D.new()
		sring.name = "ScanRing"
		var squad := QuadMesh.new()
		squad.size = Vector2(1.25, 1.25)
		sring.mesh = squad
		sring.rotation_degrees.x = -90.0
		var smat2 := ShaderMaterial.new()
		smat2.shader = NetZoneBase.RING_FX_SHADER
		smat2.set_shader_parameter("accent_color", accent_color)
		smat2.set_shader_parameter("mode", 1)
		smat2.set_shader_parameter("intensity", 0.45)
		smat2.set_shader_parameter("speed", 1.6)
		sring.material_override = smat2
		sring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sring.position = Vector3(0.0, 0.02, 0.0)
		add_child(sring)

	if not _waypoints.is_empty():
		position = Vector3(_waypoints[0].x, deck_y, _waypoints[0].z)
		if _waypoints.size() > 1:
			_wp_idx = 1

	_time = randf_range(0.0, 6.28)
	_pause_timer = randf_range(0.5, 2.5)
	_ambient_timer = randf_range(16.0, 24.0)

func _play_friendly_hop(_emote_symbol: String = "✦") -> void:
	# Keep subtle alive hop animation without cluttering the world with floating 3D emote boxes
	var htw := create_tween()
	htw.tween_property(self, "_hop_offset", 0.13, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	htw.tween_property(self, "_hop_offset", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _get_screen_right_xz() -> Vector2:
	var cam := get_viewport().get_camera_3d()
	if cam:
		var r := Vector2(cam.global_basis.x.x, cam.global_basis.x.z)
		if r.length_squared() > 0.0001:
			return r.normalized()
	return Vector2(0.7071, -0.7071)

func face_toward_world_pos(target_world_pos: Vector3) -> void:
	var sr := _get_screen_right_xz()
	var psx: float = Vector2(target_world_pos.x - global_position.x, target_world_pos.z - global_position.z).dot(sr)
	if _sprite:
		_sprite.rotation_degrees.z = 0.0
		if _idle_tex and _sprite.texture != _idle_tex:
			_sprite.texture = _idle_tex
			_sprite.hframes = _idle_hframes
			_sprite.vframes = 1
			_sprite.frame = 0
		if absf(psx) > 0.04:
			_sprite.flip_h = (psx > 0.0) if _faces_left else (psx < 0.0)
	_look_timer = 5.0
	_pause_timer = maxf(_pause_timer, 1.5)

func play_talk_react() -> void:
	_play_friendly_hop()
	if _player_node and is_instance_valid(_player_node):
		face_toward_world_pos(_player_node.global_position)

func _spawn_walk_dust() -> void:
	var par := get_parent()
	if par == null:
		return
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	mi.mesh = quad
	mi.rotation_degrees.x = -90.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(0.88, 0.82, 0.72, 0.34)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(position.x, position.y + 0.03, position.z)
	par.add_child(mi)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.7, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
	tw.chain().tween_callback(mi.queue_free)

func _process(delta: float) -> void:
	_time += delta
	var sr := _get_screen_right_xz()
	if _greet_cooldown > 0.0:
		_greet_cooldown = maxf(0.0, _greet_cooldown - delta)

	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0:
			hide_chatter()
	if _bubble_cooldown > 0.0:
		_bubble_cooldown -= delta

	var is_moving := false
	var dialogue_freeze: bool = (not _is_hover_drone) and DialogueManager.is_playing()
	if _is_hover_drone:
		if _waypoints.size() > 1:
			var target := _waypoints[_wp_idx]
			var to_t := Vector2(target.x - position.x, target.z - position.z)
			var dist := to_t.length()
			if dist < 0.15:
				_wp_idx = (_wp_idx + 1) % _waypoints.size()
			else:
				var step := (to_t / dist) * _move_speed * delta
				position.x += step.x
				position.z += step.y
				if _sprite:
					var sx := Vector2(step.x, step.y).dot(sr)
					if absf(sx) > 0.0005:
						_sprite.flip_h = (sx > 0.0) if _faces_left else (sx < 0.0)
		if _sprite:
			_sprite.position.y = _base_y + sin(_time * 3.2) * 0.14
	elif dialogue_freeze:
		if _sprite:
			_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))
			if _idle_tex and _sprite.texture != _idle_tex:
				_sprite.texture = _idle_tex
				_sprite.hframes = _idle_hframes
				_sprite.vframes = 1
				_sprite.frame = 0
			if _idle_hframes > 1:
				_idle_t += delta * _idle_fps
				_sprite.frame = int(_idle_t) % _idle_hframes
			var breathe_d := 1.0 + sin(_time * 2.6) * 0.018
			_sprite.scale = Vector3(1.0 - (breathe_d - 1.0) * 0.4, NetZoneBase.ISO_PITCH_SCALE * breathe_d, 1.0)
			_sprite.position.y = _base_y * breathe_d + _hop_offset
	elif _waypoints.size() > 1:
		if _pause_timer > 0.0:
			_pause_timer -= delta
			if _sprite:
				_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))
				if _idle_tex and _sprite.texture != _idle_tex:
					_sprite.texture = _idle_tex
					_sprite.hframes = _idle_hframes
					_sprite.vframes = 1
					_sprite.frame = 0
				if _idle_hframes > 1:
					_idle_t += delta * _idle_fps
					_sprite.frame = int(_idle_t) % _idle_hframes
				var breathe_p := 1.0 + sin(_time * 2.6) * 0.018
				_sprite.scale = Vector3(1.0 - (breathe_p - 1.0) * 0.4, NetZoneBase.ISO_PITCH_SCALE * breathe_p, 1.0)
				_sprite.position.y = lerpf(_sprite.position.y, _base_y * breathe_p, clampf(delta * 10.0, 0.0, 1.0))
		else:
			var target := _waypoints[_wp_idx]
			var to_t := Vector2(target.x - position.x, target.z - position.z)
			var dist := to_t.length()
			if dist < 0.15:
				_wp_idx = (_wp_idx + 1) % _waypoints.size()
				_pause_timer = randf_range(2.8, 5.5)
			else:
				is_moving = true
				var prev_xz := Vector2(position.x, position.z)
				var step := (to_t / dist) * _move_speed * delta
				var next_xz := Vector2(position.x + step.x, position.z + step.y)
				if _player_node and is_instance_valid(_player_node) and _player_node.has_method("resolve_world_point"):
					next_xz = _player_node.resolve_world_point(next_xz, 0.28)
					if prev_xz.distance_to(next_xz) < (_move_speed * delta) * 0.30:
						var side_step := Vector2(-to_t.y, to_t.x).normalized() * _move_speed * delta
						var side_xz: Vector2 = _player_node.resolve_world_point(prev_xz + side_step, 0.28)
						if prev_xz.distance_to(side_xz) > prev_xz.distance_to(next_xz):
							next_xz = side_xz
				var moved := prev_xz.distance_to(next_xz)
				position.x = next_xz.x
				position.z = next_xz.y
				if _player_node and is_instance_valid(_player_node) and _player_node.has_method("sample_ground_y"):
					position.y = float(_player_node.call("sample_ground_y", position.x, position.z))
				if moved < (_move_speed * delta) * 0.28:
					_stuck_timer += delta
					if _stuck_timer >= 0.40:
						_stuck_timer = 0.0
						_wp_idx = (_wp_idx + 1) % _waypoints.size()
						_pause_timer = 1.4
						is_moving = false
						if _sprite and _idle_tex:
							_sprite.texture = _idle_tex
							_sprite.hframes = _idle_hframes
							_sprite.vframes = 1
							_sprite.frame = 0
				else:
					_stuck_timer = 0.0
				if is_moving and _sprite:
					_sprite.scale = Vector3(1.0, NetZoneBase.ISO_PITCH_SCALE, 1.0)
					_sprite.rotation_degrees.z = sin(_walk_t * PI) * 2.2
					_dust_accum += delta
					if _dust_accum >= 0.42:
						_dust_accum = 0.0
						_spawn_walk_dust()
					if _walk_tex and _walk_hframes > 1:
						if _sprite.texture != _walk_tex:
							_sprite.texture = _walk_tex
							_sprite.hframes = _walk_hframes
							_sprite.vframes = _walk_vframes
						_walk_t += delta * _walk_fps
						_sprite.frame = _walk_row_offset + (int(_walk_t) % _walk_hframes)
						_sprite.position.y = _base_y + absf(sin(_walk_t * PI * 0.5)) * 0.015
					else:
						_walk_t += delta
						_sprite.position.y = _base_y + absf(sin(_walk_t * 10.0)) * 0.06
					var sx := Vector2(step.x, step.y).dot(sr)
					if absf(sx) > 0.0005:
						_sprite.flip_h = (sx > 0.0) if _faces_left else (sx < 0.0)
	else:
		if _sprite:
			_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))
			if _idle_hframes > 1 and _sprite.texture == _idle_tex:
				_idle_t += delta * _idle_fps
				_sprite.frame = int(_idle_t) % _idle_hframes
			var breathe := 1.0 + sin(_time * 2.6) * 0.018
			_sprite.scale = Vector3(1.0 - (breathe - 1.0) * 0.4, NetZoneBase.ISO_PITCH_SCALE * breathe, 1.0)
			_sprite.position.y = _base_y * breathe + _hop_offset
		_look_timer -= delta
		if _look_timer <= 0.0:
			_look_timer = randf_range(3.5, 6.5)
			if _sprite and (_player_node == null or not is_instance_valid(_player_node) or _player_node.position.distance_to(position) > 2.6):
				_sprite.flip_h = not _sprite.flip_h
		if _idle_style == "sit" or _idle_style == "chat":
			_vignette_timer -= delta
			if _vignette_timer <= 0.0:
				_vignette_timer = randf_range(7.0, 12.0)
				if _idle_style == "chat":
					_play_friendly_hop()

	# Proximity chatter, auto-dismiss, & facing (no unsolicited across-the-map spam!)
	if _player_node and is_instance_valid(_player_node):
		var dx := _player_node.position.x - position.x
		var dz := _player_node.position.z - position.z
		var dist_sq := dx * dx + dz * dz
		if _bubble_timer > 0.0 and dist_sq > 4.8 * 4.8:
			hide_chatter()
		if dist_sq < 2.1 * 2.1:
			if not is_moving and _sprite:
				var psx := Vector2(dx, dz).dot(sr)
				if absf(psx) > 0.12:
					_sprite.flip_h = (psx > 0.0) if _faces_left else (psx < 0.0)
			if _greet_cooldown <= 0.0:
				_greet_cooldown = 10.0
				_play_friendly_hop()
			if _bubble_cooldown <= 0.0 and not _chatter_lines.is_empty():
				if _show_next_chatter(2.8, true):
					_play_friendly_hop()
					_bubble_cooldown = 14.0
					_ambient_timer = randf_range(16.0, 24.0)

		# Ambient chatter strictly when player is nearby (< 4.4 units)
		if _bubble_timer <= 0.0:
			_ambient_timer -= delta
			if _ambient_timer <= 0.0:
				_ambient_timer = randf_range(16.0, 24.0)
				if dist_sq < 4.4 * 4.4 and not is_moving and not _chatter_lines.is_empty():
					_show_next_chatter(2.8, false)

func get_active_chatter() -> String:
	return _active_chatter

func get_accent_color() -> Color:
	return _accent_color

func get_bubble_anchor_y() -> float:
	if _sprite:
		return _sprite.position.y + _half_height + 0.34
	return _half_height * 2.0 + 0.30

func hide_chatter() -> void:
	_bubble_timer = 0.0
	_active_chatter = ""
	NetZoneBase.release_chatter_slot(self)

func _exit_tree() -> void:
	NetZoneBase.release_chatter_slot(self)

func _show_next_chatter(duration: float, is_proximity: bool = false) -> bool:
	if _chatter_lines.is_empty():
		return false
	if not NetZoneBase.request_chatter_slot(self, is_proximity):
		return false
	var line := _chatter_lines[_chatter_idx % _chatter_lines.size()]
	_active_chatter = line
	_chatter_idx += 1
	_bubble_timer = duration
	return true
