extends Node3D
class_name NetRoamingVirus

## Reactive patrolling overworld rogue virus for Net dungeons.
## Automatically renders the exact BnAtlas battle sprite & tint of the lead enemy.
## 4-state FSM: PATROL -> ALERT ("!") -> CHASE ("!!") -> RECOVER ("...").
## Dashing into a virus or engaging from behind grants a First Strike (+30% Compute).

signal engaged(virus_id: String, battle_config: Dictionary)

enum State { PATROL, ALERT, CHASE, RECOVER }

const ROGUE_VIRUS_TEX: Texture2D = preload("res://assets/sprites/net/rogue_virus.png")
const PROX_DETECT_DIST: float = 1.95
const CONE_DETECT_DIST: float = 2.85
const CONE_HALF_ANGLE_DEG: float = 42.0
const CONTACT_DIST: float = 0.88
const CHASE_MAX_DIST: float = 6.2
const CHASE_DURATION: float = 4.0
const CHASE_SPEED_MULT: float = 1.55
const FLYING_VIRUS_ARTS: Array[String] = ["drone", "blotch", "mothball", "nightjar"]

var _virus_id: String = ""
var _battle_config: Dictionary = {}
var _waypoints: Array[Vector3] = []
var _wp_idx: int = 0
var _move_speed: float = 1.6
var _t: float = 0.0
var _base_y: float = 0.58
var _is_flying: bool = false
var _idle_tex: Texture2D = null
var _atk_tex: Texture2D = null
var _char_mat: ShaderMaterial = null
var _cone_rebuild_timer: float = 0.0
var _sprite: Sprite3D = null
var _ring: MeshInstance3D = null
var _ring_mat: ShaderMaterial = null
var _vision_cone: MeshInstance3D = null
var _vision_mat: StandardMaterial3D = null
var _alert_lbl: Label3D = null
var _accent_color: Color = Color("#C9324E")

var _state: int = State.PATROL
var _state_timer: float = 0.0
var _grace_timer: float = 1.6
var _scan_highlight_timer: float = 0.0
var _facing_xz: Vector2 = Vector2(1.0, 0.0)
var _engaged: bool = false
var _engaged_watchdog: float = 0.0
var _chase_path: Array[Vector2] = []
var _chase_path_timer: float = 0.0
var _player: Node3D = null

func _resolve_lead_enemy_visual() -> Dictionary:
	var enemies = _battle_config.get("enemies", [])
	if enemies is Array and not (enemies as Array).is_empty():
		var first = (enemies as Array)[0]
		if first is Array and not (first as Array).is_empty():
			var lead_id: String = str((first as Array)[0])
			var vdef: Dictionary = VirusDatabase.TYPES.get(lead_id, {})
			if not vdef.is_empty():
				var art: String = str(vdef.get("art", "blob"))
				var atex: Texture2D = BnAtlas.get_virus_texture(art)
				if atex != null:
					var atk_tex: Texture2D = BnAtlas.get_texture("v_" + art + "_atk")
					if atk_tex == null and BnAtlas.STANDALONE_VIRUS_ART.has(art):
						var atk_p: String = str((BnAtlas.STANDALONE_VIRUS_ART[art] as Dictionary).get("atk", ""))
						if atk_p != "" and ResourceLoader.exists(atk_p):
							atk_tex = load(atk_p) as Texture2D
					var tint: Color = vdef.get("tint", Color.WHITE)
					return {"tex": atex, "atk_tex": atk_tex, "tint": tint, "flying": FLYING_VIRUS_ARTS.has(art)}
	return {"tex": ROGUE_VIRUS_TEX, "atk_tex": null, "tint": Color.WHITE, "flying": true}

func setup(
	virus_id: String,
	display_title: String,
	waypoints: Array,
	battle_config: Dictionary,
	accent_color: Color = Color("#C9324E"),
	move_speed: float = 1.55,
	target_height: float = 0.96
) -> void:
	name = "Virus_" + virus_id
	_virus_id = virus_id
	_accent_color = accent_color
	_waypoints.clear()
	for wp in waypoints:
		if wp is Vector3:
			_waypoints.append(wp as Vector3)
	_battle_config = battle_config
	_move_speed = move_speed
	if not _waypoints.is_empty():
		position = _waypoints[0]
		if _waypoints.size() > 1:
			_wp_idx = 1
			var d0: Vector2 = Vector2(_waypoints[1].x - _waypoints[0].x, _waypoints[1].z - _waypoints[0].z)
			if d0.length_squared() > 0.001:
				_facing_xz = d0.normalized()

	var vis: Dictionary = _resolve_lead_enemy_visual()
	var tex: Texture2D = vis["tex"] as Texture2D
	var tint: Color = vis["tint"] as Color
	_idle_tex = tex
	_atk_tex = vis.get("atk_tex", null) as Texture2D
	_is_flying = bool(vis.get("flying", false))

	_sprite = Sprite3D.new()
	_sprite.name = "Sprite3D"
	_sprite.texture = tex
	_sprite.modulate = Color.WHITE
	_sprite.centered = true
	_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_sprite.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.shaded = true
	_sprite.double_sided = true
	var is_tinted: bool = absf(tint.r - 1.0) > 0.04 or absf(tint.g - 1.0) > 0.04 or absf(tint.b - 1.0) > 0.04
	var rim_col: Color = accent_color.lerp(Color(1.0, 0.36, 0.46), 0.38)
	_char_mat = NetMeshBuilder.create_char_sprite_material(tex, tint, 0.48, rim_col, 0.92, 1.0 if is_tinted else 0.0)
	_sprite.material_override = _char_mat
	var h: float = maxf(1.0, float(tex.get_height()))
	var bot_pad: float = NetZoneBase.get_texture_bottom_pad(tex)
	var px: float = target_height / h
	_sprite.pixel_size = px
	_sprite.scale = Vector3(1.0, NetZoneBase.ISO_PITCH_SCALE, 1.0)
	var hover_lift: float = 0.14 if _is_flying else 0.02
	_base_y = hover_lift + (target_height * 0.5 - bot_pad * px) * NetZoneBase.ISO_PITCH_SCALE
	_sprite.position = Vector3(0.0, _base_y, 0.0)
	add_child(_sprite)

	var shadow := MeshInstance3D.new()
	shadow.name = "GroundShadow"
	var squad := QuadMesh.new()
	squad.size = Vector2(0.88, 0.88)
	shadow.mesh = squad
	shadow.rotation_degrees.x = -90.0
	shadow.material_override = NetZoneBase.get_soft_shadow_material(0.54)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position = Vector3(0.0, 0.024, 0.0)
	add_child(shadow)

	_ring = MeshInstance3D.new()
	_ring.name = "DangerRing"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.42, 1.42)
	_ring.mesh = quad
	_ring.rotation_degrees.x = -90.0
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = NetZoneBase.RING_FX_SHADER
	_ring_mat.set_shader_parameter("accent_color", accent_color)
	_ring_mat.set_shader_parameter("mode", 1)
	_ring_mat.set_shader_parameter("intensity", 0.58)
	_ring_mat.set_shader_parameter("speed", 2.2)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position = Vector3(0.0, 0.025, 0.0)
	add_child(_ring)

	_setup_vision_cone()

	_alert_lbl = Label3D.new()
	_alert_lbl.name = "AlertLabel"
	_alert_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_lbl.no_depth_test = true
	_alert_lbl.render_priority = 12
	_alert_lbl.font_size = 34
	_alert_lbl.outline_size = 8
	_alert_lbl.outline_modulate = NetPalette.OUTLINE
	_alert_lbl.position = Vector3(0.0, _base_y + target_height * 0.58 + 0.25, 0.0)
	_alert_lbl.visible = false
	add_child(_alert_lbl)

	var glow := OmniLight3D.new()
	glow.light_color = accent_color
	glow.light_energy = 0.42
	glow.omni_range = 1.9
	glow.omni_attenuation = 2.1
	glow.position = Vector3(0.0, _base_y, 0.0)
	add_child(glow)

	var trigger := NetZoneBase.INTERACTABLE_SCENE.instantiate() as NetInteractable
	trigger.name = "Trigger_" + virus_id
	add_child(trigger)
	trigger.setup("roam_virus:" + virus_id, display_title, "ENGAGE VIRUS", accent_color, null, target_height, false, 1.35)
	var ped := trigger.get_node_or_null("Pedestal") as MeshInstance3D
	if ped:
		ped.visible = false
	trigger.interacted.connect(_on_interacted)

func get_ai_state() -> int:
	return _state

func _setup_vision_cone() -> void:
	_vision_cone = MeshInstance3D.new()
	_vision_cone.name = "VisionCone"
	_vision_mat = StandardMaterial3D.new()
	_vision_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_vision_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_vision_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_vision_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_vision_mat.albedo_color = Color(0.88, 0.28, 0.40, 0.16)
	_vision_cone.material_override = _vision_mat
	_vision_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vision_cone.position = Vector3(0.0, 0.028, 0.0)
	add_child(_vision_cone)
	_rebuild_vision_cone_mesh()

func _ray_rect_hit_t(ro: Vector2, rd: Vector2, r: Rect2) -> float:
	var tmin: float = 0.0
	var tmax: float = 1.0
	if absf(rd.x) < 0.00001:
		if ro.x < r.position.x or ro.x > r.end.x:
			return 2.0
	else:
		var tx1: float = (r.position.x - ro.x) / rd.x
		var tx2: float = (r.end.x - ro.x) / rd.x
		tmin = maxf(tmin, minf(tx1, tx2))
		tmax = minf(tmax, maxf(tx1, tx2))
	if absf(rd.y) < 0.00001:
		if ro.y < r.position.y or ro.y > r.end.y:
			return 2.0
	else:
		var ty1: float = (r.position.y - ro.y) / rd.y
		var ty2: float = (r.end.y - ro.y) / rd.y
		tmin = maxf(tmin, minf(ty1, ty2))
		tmax = minf(tmax, maxf(ty1, ty2))
	if tmax >= tmin and tmin >= 0.0 and tmin <= 1.0:
		return tmin
	return 2.0

func _clip_ray_dist(origin_xz: Vector2, dir_xz: Vector2, max_dist: float) -> float:
	var p: Node3D = _get_player()
	if p == null or not p.has_method("get_rect_obstacles"):
		return max_dist
	var rects_var: Variant = p.call("get_rect_obstacles")
	if not (rects_var is Array):
		return max_dist
	var best_t: float = 1.0
	var seg: Vector2 = dir_xz * max_dist
	for r_var in (rects_var as Array):
		if r_var is Rect2:
			var ht: float = _ray_rect_hit_t(origin_xz, seg, r_var as Rect2)
			if ht < best_t:
				best_t = ht
	return max_dist * best_t

func _has_line_of_sight(target_xz: Vector2) -> bool:
	var origin_xz := Vector2(position.x, position.z)
	var delta := target_xz - origin_xz
	var dist := delta.length()
	if dist < 0.05:
		return true
	return _clip_ray_dist(origin_xz, delta / dist, dist) >= dist - 0.08

func _rebuild_vision_cone_mesh() -> void:
	if _vision_cone == null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var origin_xz := Vector2(position.x, position.z)
	var base_ang: float = atan2(_facing_xz.y, _facing_xz.x)
	var half_ang: float = deg_to_rad(CONE_HALF_ANGLE_DEG)
	var segs: int = 8
	var pts: Array[Vector3] = []
	for i in range(segs + 1):
		var ang: float = base_ang - half_ang + (2.0 * half_ang) * (float(i) / float(segs))
		var dir_xz := Vector2(cos(ang), sin(ang))
		var d: float = _clip_ray_dist(origin_xz, dir_xz, CONE_DETECT_DIST)
		pts.append(Vector3(dir_xz.x * d, 0.0, dir_xz.y * d))
	for i in range(segs):
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(pts[i])
		st.add_vertex(pts[i + 1])
	_vision_cone.mesh = st.commit()
	_vision_cone.rotation.y = 0.0

func apply_scan_highlight(duration: float = 4.0) -> void:
	_scan_highlight_timer = maxf(_scan_highlight_timer, duration)
	if _vision_mat and _state == State.PATROL:
		_vision_mat.albedo_color = Color(0.28, 0.95, 0.98, 0.34)

func _get_player() -> Node3D:
	if _player != null and is_instance_valid(_player):
		return _player
	var par := get_parent()
	if par != null and par.has_method("get_player_node"):
		var pv = par.call("get_player_node")
		if pv is Node3D:
			_player = pv as Node3D
	return _player

func _set_state(next_state: int) -> void:
	_state = next_state
	if _alert_lbl == null:
		return
	match next_state:
		State.PATROL:
			_alert_lbl.visible = false
			if _ring_mat:
				_ring_mat.set_shader_parameter("intensity", 0.58)
			if _vision_cone:
				_vision_cone.visible = true
			if _vision_mat:
				_vision_mat.albedo_color = Color(0.28, 0.95, 0.98, 0.30) if _scan_highlight_timer > 0.0 else Color(0.88, 0.28, 0.40, 0.16)
		State.ALERT:
			_state_timer = 0.42
			_alert_lbl.visible = true
			_alert_lbl.text = "!"
			_alert_lbl.modulate = NetPalette.GOLD_LIGHT
			if _ring_mat:
				_ring_mat.set_shader_parameter("intensity", 0.80)
			if _vision_cone:
				_vision_cone.visible = true
			if _vision_mat:
				_vision_mat.albedo_color = Color(1.0, 0.82, 0.32, 0.30)
			SoundManager.play_select()
			if Global.has_method("haptic"):
				Global.haptic(24, 0.78)
			var tw := create_tween()
			tw.tween_property(self, "_base_y", _base_y + 0.14, 0.09)
			tw.tween_property(self, "_base_y", _base_y, 0.11)
		State.CHASE:
			_state_timer = CHASE_DURATION
			_chase_path.clear()
			_chase_path_timer = 0.0
			_alert_lbl.visible = true
			_alert_lbl.text = "!!"
			_alert_lbl.modulate = NetPalette.CRIMSON
			if Global.has_method("haptic"):
				Global.haptic(34, 0.95)
			if _ring_mat:
				_ring_mat.set_shader_parameter("intensity", 0.95)
			if _vision_cone:
				_vision_cone.visible = true
			if _vision_mat:
				_vision_mat.albedo_color = Color(0.95, 0.24, 0.36, 0.34)
		State.RECOVER:
			_state_timer = 1.4
			_alert_lbl.visible = true
			_alert_lbl.text = "..."
			_alert_lbl.modulate = Color(0.80, 0.82, 0.90)
			if _ring_mat:
				_ring_mat.set_shader_parameter("intensity", 0.48)
			if _vision_cone:
				_vision_cone.visible = false

func reset_after_cancel_or_defeat() -> void:
	_engaged = false
	_engaged_watchdog = 0.0
	_chase_path.clear()
	_chase_path_timer = 0.0
	_grace_timer = 2.6
	_set_state(State.RECOVER)

func _trigger_engage(from_contact: bool) -> void:
	if _engaged:
		return
	_engaged = true
	_engaged_watchdog = 0.0
	var p: Node3D = _get_player()
	var is_forced: bool = from_contact or (_state == State.CHASE)
	var is_first_strike: bool = false
	if p != null:
		if p.has_method("clear_walk_target"):
			p.call("clear_walk_target")
		var dashing: bool = p.has_method("is_dashing") and bool(p.call("is_dashing"))
		var to_p: Vector2 = Vector2(p.position.x - position.x, p.position.z - position.z)
		var behind: bool = (to_p.length_squared() > 0.001) and (to_p.normalized().dot(_facing_xz) < -0.25)
		is_first_strike = dashing or behind
	var cfg: Dictionary = _battle_config.duplicate(true)
	cfg["forced_encounter"] = is_forced
	var par := get_parent()
	var ntab: Variant = par.get("_net_tab") if par != null else null
	if is_first_strike:
		var streak: int = int(ntab.call("increment_first_strike_streak")) if (ntab != null and ntab.has_method("increment_first_strike_streak")) else 1
		var start_pct: float = minf(50.0, 30.0 + float(maxi(0, streak - 1)) * 10.0)
		cfg["start_compute_pct"] = start_pct
		cfg["first_strike"] = true
		SoundManager.play_prompt_ready()
		if streak >= 2:
			var bonus_tk: int = (streak - 1) * 10
			cfg["tokens"] = int(cfg.get("tokens", 40)) + bonus_tk
			UIManager.show_toast("⚡ FIRST STRIKE ×%d! +%d%% Compute & +%d Bonus Tk!" % [streak, int(start_pct), bonus_tk])
		else:
			UIManager.show_toast("⚡ FIRST STRIKE! +30% Starting Compute!")
	elif is_forced:
		if p != null and p.has_method("pulse_camera"):
			p.call("pulse_camera", 0.45)
		if ntab != null and ntab.has_method("reset_first_strike_streak"):
			ntab.call("reset_first_strike_streak")
		SoundManager.play_cancel()
		UIManager.show_toast("▲ VIRUS AMBUSH! FORCED BATTLE!")
	engaged.emit(_virus_id, cfg)

func _on_interacted(_id: String) -> void:
	_trigger_engage(false)

func _update_facing_sprite(step_xz: Vector2) -> void:
	if step_xz.length_squared() > 0.0001:
		_facing_xz = step_xz.normalized()
	if _sprite == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var sr := Vector2(cam.global_basis.x.x, cam.global_basis.x.z)
		if sr.length_squared() > 0.0001:
			var sx: float = step_xz.dot(sr.normalized())
			if absf(sx) > 0.0005:
				_sprite.flip_h = sx < 0.0

func _process(delta: float) -> void:
	_t += delta
	if _sprite:
		var bob_amp: float = 0.065 if _is_flying else 0.018
		var bob_spd: float = 6.2 if _state == State.CHASE else 4.0
		_sprite.position.y = _base_y + (sin(_t * bob_spd) if _is_flying else absf(sin(_t * bob_spd))) * bob_amp
		if _atk_tex != null and _idle_tex != null:
			var want_atk: bool = (_state == State.CHASE and int(_t * 4.5) % 2 == 1) or (_state == State.ALERT)
			var target_tex: Texture2D = _atk_tex if want_atk else _idle_tex
			if _sprite.texture != target_tex:
				_sprite.texture = target_tex
				if _char_mat != null:
					_char_mat.set_shader_parameter("albedo_tex", target_tex)
	if _engaged:
		if not BattleManager.is_in_battle() and not DialogueManager.is_playing():
			_engaged_watchdog += delta
			if _engaged_watchdog >= 2.2:
				reset_after_cancel_or_defeat()
		else:
			_engaged_watchdog = 0.0
		return
	var ui_ov_open: bool = UIManager != null and UIManager.has_method("has_open_overlay") and bool(UIManager.call("has_open_overlay"))
	if DialogueManager.is_playing() or BattleManager.is_in_battle() or ui_ov_open:
		return
	var par_node := get_parent()
	if par_node != null:
		var ntab_chk: Variant = par_node.get("_net_tab")
		if ntab_chk != null and ntab_chk.has_method("has_open_modal") and bool(ntab_chk.call("has_open_modal")):
			return
	var p_chk: Node3D = _get_player()
	if p_chk != null and is_instance_valid(p_chk) and p_chk.has_method("is_warping") and bool(p_chk.call("is_warping")):
		return
	if _grace_timer > 0.0:
		_grace_timer = maxf(0.0, _grace_timer - delta)
	if _scan_highlight_timer > 0.0:
		_scan_highlight_timer = maxf(0.0, _scan_highlight_timer - delta)
		if _scan_highlight_timer <= 0.0 and _vision_mat and _state == State.PATROL:
			_vision_mat.albedo_color = Color(0.88, 0.28, 0.40, 0.16)
	_cone_rebuild_timer -= delta
	if _vision_cone and _vision_cone.visible and _cone_rebuild_timer <= 0.0:
		_cone_rebuild_timer = 0.12
		_rebuild_vision_cone_mesh()

	var p: Node3D = _get_player()
	var has_p: bool = (p != null and is_instance_valid(p))
	var p_ground_y: float = float(p.call("get_ground_y")) if (has_p and p.has_method("get_ground_y")) else (p.position.y if has_p else 0.0)
	var same_deck: bool = has_p and absf(p_ground_y - position.y) < 0.95
	var to_p: Vector2 = Vector2(p.position.x - position.x, p.position.z - position.z) if has_p else Vector2.ZERO
	var p_dist: float = to_p.length() if has_p else 999.0

	# Contact encounter (forced ambush battle)
	if same_deck and _grace_timer <= 0.0 and p_dist < CONTACT_DIST:
		_trigger_engage(true)
		return

	match _state:
		State.PATROL:
			if same_deck and _grace_timer <= 0.0:
				var cos_limit: float = cos(deg_to_rad(CONE_HALF_ANGLE_DEG))
				var in_prox: bool = p_dist < PROX_DETECT_DIST
				var in_cone: bool = (p_dist < CONE_DETECT_DIST) and (p_dist > 0.01) and (to_p.normalized().dot(_facing_xz) > cos_limit)
				if (in_prox or in_cone) and _has_line_of_sight(Vector2(p.position.x, p.position.z)):
					_set_state(State.ALERT)
					_update_facing_sprite(to_p)
					return
			if _waypoints.size() > 1:
				var target: Vector3 = _waypoints[_wp_idx]
				var to_t := Vector2(target.x - position.x, target.z - position.z)
				var dist: float = to_t.length()
				if dist < 0.14:
					_wp_idx = (_wp_idx + 1) % _waypoints.size()
				else:
					var step: Vector2 = (to_t / dist) * _move_speed * delta
					position.x += step.x
					position.z += step.y
					position.y = lerpf(position.y, target.y, clampf(delta * 8.0, 0.0, 1.0))
					_update_facing_sprite(step)
		State.ALERT:
			_state_timer -= delta * (0.65 if _scan_highlight_timer > 0.0 else 1.0)
			if same_deck:
				_update_facing_sprite(to_p)
			if _state_timer <= 0.0:
				_set_state(State.CHASE)
		State.CHASE:
			_state_timer -= delta
			if not same_deck or p_dist > CHASE_MAX_DIST or _state_timer <= 0.0:
				_set_state(State.RECOVER)
				return
			if p_dist > 0.05:
				var cur_xz := Vector2(position.x, position.z)
				var target_xz := Vector2(p.position.x, p.position.z)
				_chase_path_timer -= delta
				if p.has_method("find_nav_path") and (_chase_path.is_empty() or _chase_path_timer <= 0.0):
					_chase_path_timer = 0.22
					var nav_var: Variant = p.call("find_nav_path", cur_xz, target_xz)
					if nav_var is Array:
						_chase_path.clear()
						for np in (nav_var as Array):
							_chase_path.append(np as Vector2)
				var steer_pt: Vector2 = target_xz
				if _chase_path.size() >= 2:
					var cp_idx: int = 1
					while cp_idx < _chase_path.size() - 1 and cur_xz.distance_to(_chase_path[cp_idx]) < 0.35:
						cp_idx += 1
					steer_pt = _chase_path[cp_idx]
				var to_steer: Vector2 = steer_pt - cur_xz
				var s_dist: float = to_steer.length()
				if s_dist < 0.01:
					to_steer = to_p
					s_dist = p_dist
				var step_c: Vector2 = (to_steer / s_dist) * (_move_speed * CHASE_SPEED_MULT) * delta
				var next_xz: Vector2 = cur_xz + step_c
				if p.has_method("resolve_world_point"):
					next_xz = p.call("resolve_world_point", next_xz, 0.34) as Vector2
				position.x = next_xz.x
				position.z = next_xz.y
				if p.has_method("sample_ground_y"):
					position.y = lerpf(position.y, float(p.call("sample_ground_y", position.x, position.z)), clampf(delta * 10.0, 0.0, 1.0))
				_update_facing_sprite(step_c)
		State.RECOVER:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_set_state(State.PATROL)
