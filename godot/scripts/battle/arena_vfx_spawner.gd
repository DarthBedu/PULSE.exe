extends RefCounted
class_name ArenaVfxSpawner

## 3D combat VFX, enemy HP label layout, and diegetic callouts extracted from TensorArena25D.

var _arena: Node3D = null
var _callout_last_ms: Dictionary = {}
var _callout_slot: int = 0
var _burst_num_slot: int = 0

func _init(arena: Node3D = null) -> void:
	_arena = arena

func should_throttle_callout(key: String, min_gap_ms: int = 380) -> bool:
	var now_ms: int = Time.get_ticks_msec()
	var prev_ms: int = int(_callout_last_ms.get(key, -99999))
	if (now_ms - prev_ms) < min_gap_ms:
		return true
	_callout_last_ms[key] = now_ms
	return false

func next_callout_offset() -> Vector3:
	var x_slots: Array[float] = [-0.38, 0.0, 0.38]
	var y_slots: Array[float] = [0.0, 0.32, 0.64]
	var idx: int = _callout_slot
	_callout_slot = (_callout_slot + 1) % 3
	return Vector3(x_slots[idx], y_slots[idx], 0.0)

func spawn_burst_damage_3d(pos: Vector3, damage: int, color: Color, is_crit: bool = false) -> void:
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
		return
	var slot: int = _burst_num_slot % 4
	_burst_num_slot = (_burst_num_slot + 1) % 4
	var x_arc: Array[float] = [-0.85, 0.85, -0.45, 0.45]
	var y_arc: Array[float] = [0.15, 0.42, 0.68, 0.28]
	var lbl: Label3D = PoolManager.acquire_node(&"floating_label_3d", func():
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 24
		l.outline_modulate = Color(0.02, 0.02, 0.06, 0.98)
		l.outline_size = 7
		return l
	, _arena.vfx_root) as Label3D
	lbl.text = "-%d" % damage
	lbl.font_size = 38 if is_crit else 28
	lbl.no_depth_test = true
	lbl.render_priority = 24
	lbl.modulate = Color(color.r, color.g, color.b, 1.0)
	var base_p: Vector3 = pos + Vector3(x_arc[slot], y_arc[slot], 0.20)
	lbl.position = _clamp_label_x(base_p, lbl.text.length(), lbl.font_size, 0.005, 1.25 if is_crit else 1.0, 0.22)
	var my_gen: int = int(lbl.get_meta("pool_gen", 0)) + 1
	lbl.set_meta("pool_gen", my_gen)
	var s_scale: float = 1.0 / maxf(0.05, Engine.time_scale)
	lbl.scale = Vector3(1.55, 0.45, 1.0)
	var tw: Tween = _arena.create_tween()
	tw.set_speed_scale(s_scale)
	tw.tween_property(lbl, "scale", Vector3.ONE * (1.20 if is_crit else 1.0), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw_pos: Tween = _arena.create_tween().set_parallel(true)
	tw_pos.set_speed_scale(s_scale)
	tw_pos.tween_property(lbl, "position:y", lbl.position.y + 0.72, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_pos.tween_property(lbl, "position:x", lbl.position.x + signf(x_arc[slot]) * 0.20, 0.48)
	var tw_fade: Tween = _arena.create_tween()
	tw_fade.set_speed_scale(s_scale)
	tw_fade.tween_interval(0.30)
	tw_fade.tween_property(lbl, "modulate:a", 0.0, 0.18)
	lbl.set_meta("active_tweens", [tw, tw_pos, tw_fade])
	tw_fade.finished.connect(func():
		if is_instance_valid(lbl) and int(lbl.get_meta("pool_gen", -1)) == my_gen:
			PoolManager.release_node(&"floating_label_3d", lbl, 24)
	)

func _clamp_label_x(pos: Vector3, text_len: int, font_px: int, pixel_size: float = 0.005, max_scale: float = 1.0, drift: float = 0.0) -> Vector3:
	var cam := _arena.get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(pos):
		return pos
	var vw: float = _arena.get_viewport().get_visible_rect().size.x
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

## Enemy HP numbers: far _arena.enemies get a bigger number so they stay readable (near ones stay as they are).
func _scale_enemy_hp_labels() -> void:
	var cam := _arena.get_viewport().get_camera_3d()
	if cam == null:
		return
	var nearest: float = 1000000.0
	for e in _arena.enemies:
		if e.get("alive", false) and is_instance_valid(e.get("hp_bar_root", null)):
			nearest = minf(nearest, cam.global_position.distance_to(e["hp_bar_root"].global_position))
	if nearest > 100000.0:
		return
	var cam_up: Vector3 = cam.global_transform.basis.y
	for e in _arena.enemies:
		if e.get("alive", false) and is_instance_valid(e.get("hp_bar_root", null)):
			var d: float = cam.global_position.distance_to(e["hp_bar_root"].global_position)
			var s: float = clampf(d / maxf(nearest, 0.1), 1.0, 2.2)
			e["hp_bar_root"].scale = Vector3(s, s, s)
			# Minimum size on screen: the number must never be smaller than _arena.ENEMY_HP_MIN_PX tall
			# (the playtest saw tiny "25" labels on small or far _arena.enemies). Only the number grows,
			# not the status text that shares the same root.
			var hp_lbl = e.get("hp_label", null)
			var root_pos: Vector3 = e["hp_bar_root"].global_position
			if is_instance_valid(hp_lbl) and not cam.is_position_behind(root_pos):
				var px_per_unit: float = absf(cam.unproject_position(root_pos + cam_up).y - cam.unproject_position(root_pos).y)
				var root_s: float = maxf(0.01, e["hp_bar_root"].global_transform.basis.get_scale().y)
				var line_px: float = float(hp_lbl.font_size) * hp_lbl.pixel_size * root_s * px_per_unit
				var extra: float = 1.0
				if line_px > 0.5 and line_px < _arena.ENEMY_HP_MIN_PX:
					extra = minf(_arena.ENEMY_HP_MIN_PX / line_px, 3.0)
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

var _last_label_cam_pos: Vector3 = Vector3(99999, 99999, 99999)
var _label_layout_tick: int = 0

## Keep enemy status texts ("★ COUNTER!", "[+STR -DIS]") inside the screen and off each other.
## Screen space: skips work when _arena.camera is stationary between periodic 4-frame refreshes.
func _layout_enemy_labels() -> void:
	var cam := _arena.get_viewport().get_camera_3d()
	if cam == null:
		return
	_label_layout_tick += 1
	if (_label_layout_tick % 4) != 0 and cam.global_position.distance_squared_to(_last_label_cam_pos) < 0.0001:
		return
	_last_label_cam_pos = cam.global_position
	var vw: float = _arena.get_viewport().get_visible_rect().size.x
	var cam_right: Vector3 = cam.global_transform.basis.x
	var cam_up: Vector3 = cam.global_transform.basis.y
	var taken: Array[Rect2] = []
	for e in _arena.enemies:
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
	for e in _arena.enemies:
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
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
		return
	
	var lbl: Label3D = PoolManager.acquire_node(&"floating_label_3d", func():
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.outline_modulate = Color(0, 0, 0, 0.95)
		l.outline_size = 6
		return l
	, _arena.vfx_root) as Label3D
	lbl.text = text
	lbl.font_size = 32 if is_crit else 22
	lbl.modulate = Color(color.r, color.g, color.b, 1.0)
	var is_dmg_pop: bool = text.begins_with("-")
	var flank_x: float = 0.0
	var base_off: Vector3 = Vector3(randf_range(-0.15, 0.15), 0.70, randf_range(-0.10, 0.10))
	if is_dmg_pop:
		var slot: int = _burst_num_slot % 4
		_burst_num_slot = (_burst_num_slot + 1) % 4
		var x_arc: Array[float] = [-0.78, 0.78, -0.48, 0.48]
		var y_arc: Array[float] = [-0.08, 0.12, 0.04, -0.14]
		flank_x = x_arc[slot]
		base_off = Vector3(flank_x, y_arc[slot], 0.18)
	lbl.position = _clamp_label_x(pos + base_off, text.length(), lbl.font_size, 0.005, 1.35 if is_crit else 1.0, 0.25)
	var my_gen: int = int(lbl.get_meta("pool_gen", 0)) + 1
	lbl.set_meta("pool_gen", my_gen)
	
	lbl.scale = Vector3(1.65, 0.35, 1.0)
	var tw = _arena.create_tween()
	tw.tween_property(lbl, "scale", Vector3(0.72, 1.45, 1.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var final_s = Vector3.ONE * (1.35 if is_crit else 1.0)
	tw.tween_property(lbl, "scale", final_s, 0.14).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	var drift_x: float = (signf(flank_x) * 0.22) if is_dmg_pop else randf_range(-0.25, 0.25)
	var lift_y: float = 0.78 if is_dmg_pop else 1.10
	var tw_pos = _arena.create_tween().set_parallel(true)
	tw_pos.tween_property(lbl, "position:y", lbl.position.y + lift_y, 0.64).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_pos.tween_property(lbl, "position:x", lbl.position.x + drift_x, 0.64)
	
	var tw_fade = _arena.create_tween()
	tw_fade.tween_interval(0.44)
	tw_fade.tween_property(lbl, "modulate:a", 0.0, 0.20)
	lbl.set_meta("active_tweens", [tw, tw_pos, tw_fade])
	tw_fade.finished.connect(func():
		if is_instance_valid(lbl) and int(lbl.get_meta("pool_gen", -1)) == my_gen:
			PoolManager.release_node(&"floating_label_3d", lbl, 20)
	)

func _spawn_tile_step_ring(row: int, col: int, color: Color) -> void:
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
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
	
	var pos = _arena.grid_to_world_3d(row, col)
	pos.y = 0.035
	ring.position = pos
	ring.scale = Vector3(0.35, 0.2, 0.35)
	_arena.vfx_root.add_child(ring)
	
	var tw = _arena.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(2.10, 0.2, 2.10), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.finished.connect(func(): ring.queue_free())

func _spawn_muzzle_flash(row: int, col: int, is_charged: bool) -> void:
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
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
	
	var pos = _arena.grid_to_world_3d(row, col)
	pos.y += 0.95
	pos.z -= 0.65
	flash.position = pos
	_arena.vfx_root.add_child(flash)
	
	var tw = _arena.create_tween().set_parallel(true)
	tw.tween_property(flash, "scale", Vector3(1.8, 1.8, 1.8), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.10)
	tw.finished.connect(func(): flash.queue_free())

func _spawn_death_voxels(pos: Vector3, color: Color) -> void:
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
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
	_arena.vfx_root.add_child(parts)
	_arena._battle_timer(0.70).timeout.connect(func(): parts.queue_free())
	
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
	_arena.vfx_root.add_child(ring)
	
	var tw = _arena.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(3.5, 0.2, 3.5), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(r_mat, "albedo_color:a", 0.0, 0.35)
	tw.finished.connect(func(): ring.queue_free())
	
	spawn_floating_text(pos + Vector3(0, 0.5, 0), "DELETED!", Color(1.0, 0.88, 0.2), true)

func _spawn_heal_vfx(row: int, col: int) -> void:
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
		return
	var pos = _arena.grid_to_world_3d(row, col)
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
	_arena.vfx_root.add_child(ring)
	
	var tw = _arena.create_tween().set_parallel(true)
	tw.tween_property(ring, "position:y", pos.y + 1.10, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector3(1.5, 1.0, 1.5), 0.35)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.finished.connect(func(): ring.queue_free())

func spawn_impact_sparks(pos: Vector3, color: Color, count: int = 16) -> void:
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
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
	
	_arena.vfx_root.add_child(parts)
	_arena._battle_timer(0.45).timeout.connect(func():
		if is_instance_valid(parts):
			parts.queue_free()
	)

func _spawn_parry_shockwave(pos: Vector3) -> void:
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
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
	_arena.vfx_root.add_child(ring)
	
	var tw = _arena.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(4.8, 1.0, 4.8), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.finished.connect(func(): ring.queue_free())


func spawn_prompt_callout_3d(prompt_name: String, prompt_tag: String, dmg: int, combo_title: String = "") -> void:
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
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
	lbl.position = _clamp_label_x(_arena.grid_to_world_3d(_arena.hero_row, _arena.hero_col) + Vector3(0.0, 2.95, 0.20), prompt_name.length(), lbl.font_size)
	_arena.vfx_root.add_child(lbl)
	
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
	var tw = _arena.create_tween()
	tw.set_speed_scale(s_scale)
	tw.tween_property(lbl, "scale", Vector3(0.90, 1.22, 1.0), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3.ONE, 0.10).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	var tw_pos = _arena.create_tween()
	tw_pos.set_speed_scale(s_scale)
	tw_pos.tween_property(lbl, "position:y", lbl.position.y + 0.45, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	_arena._battle_timer(0.42, true).timeout.connect(func():
		if not is_instance_valid(lbl):
			return
		var tw_fade = _arena.create_tween().set_parallel(true)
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
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
		return
	
	var p_color: Color = PromptData.TAG_COLORS.get(prompt_tag, Color(0.2, 0.85, 1.0))
	var root = Node3D.new()
	var hdr_len: int = prompt_name.length() + 8   # "⚡ NAME HIT!" / "★ NAME COMBO!"
	root.position = _clamp_label_x(pos + Vector3(randf_range(-0.12, 0.12), 0.85, 0.25), hdr_len, 24, 0.005, 1.15 if is_combo else 1.0)
	_arena.vfx_root.add_child(root)
	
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
	var tw = _arena.create_tween()
	tw.set_speed_scale(s_scale)
	tw.tween_property(root, "scale", Vector3(0.85, 1.25, 1.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", Vector3.ONE * (1.15 if is_combo else 1.0), 0.14).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	var tw_pos = _arena.create_tween()
	tw_pos.set_speed_scale(s_scale)
	tw_pos.tween_property(root, "position:y", root.position.y + 0.95, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	_arena._battle_timer(0.55 + BattleTuning.get_f("impact_slow_sec"), true).timeout.connect(func():
		if not is_instance_valid(root):
			return
		var tw_fade = _arena.create_tween().set_parallel(true)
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
	if not _arena.vfx_root:
		_arena.vfx_root = _arena.get_node_or_null("VfxRoot")
	if not _arena.vfx_root:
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
	_arena.vfx_root.add_child(lbl)
	
	var s_scale = 1.0 / maxf(0.05, Engine.time_scale)
	var tw_shake = _arena.create_tween()
	tw_shake.set_speed_scale(s_scale)
	tw_shake.tween_property(lbl, "position:x", base_pos.x - 0.14, 0.05)
	tw_shake.tween_property(lbl, "position:x", base_pos.x + 0.14, 0.06)
	tw_shake.tween_property(lbl, "position:x", base_pos.x, 0.05)
	
	var tw_move = _arena.create_tween().set_parallel(true)
	tw_move.set_speed_scale(s_scale)
	tw_move.tween_property(lbl, "position:y", base_pos.y + 0.65, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_move.tween_property(lbl, "modulate:a", 0.0, 0.25).set_delay(0.30)
	tw_move.chain().tween_callback(func():
		if is_instance_valid(lbl):
			lbl.queue_free()
	)

