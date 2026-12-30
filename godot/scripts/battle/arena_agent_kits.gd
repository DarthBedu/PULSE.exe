extends RefCounted
class_name ArenaAgentKits

## Playable agent-specific weapon & ultimate kits (Irene, Sera, Rook) extracted from TensorArena25D.

var _arena: Node3D = null

func _init(arena: Node3D = null) -> void:
	_arena = arena

func _fire_irene_quickshot() -> void:
	var gen: int = _arena._battle_gen
	_arena._irene_last_shot_ms = Time.get_ticks_msec()
	var per_shot_dmg: int = maxi(1, int(round(float(4 + _arena._buster_tier()) * 0.45)))
	_arena.buster_cooldown_timer = maxf(_arena.BUSTER_FIRE_COOLDOWN, 0.38)
	if _arena.hero_sprite:
		_arena.hero_sprite.modulate = Color.WHITE
		_arena.hero_sprite.play("shoot")
	for i in range(4):
		var delay := float(i) * 0.065
		var fire_one := func():
			if not is_instance_valid(_arena) or not _arena.is_battle_active or gen != _arena._battle_gen:
				return
			if _arena.hero_sprite:
				_arena.hero_sprite.play("shoot")
			_arena._spawn_muzzle_flash(_arena.hero_row, _arena.hero_col, false)
			_arena.spawn_3d_buster_projectile(_arena.hero_row, _arena.hero_col, per_shot_dmg, false, false, false, "", "", false, 0.0, _arena.CHARGE_GAIN_QUICKSHOT_HIT)
			SoundManager.play_sfx("shoot", randf_range(1.12, 1.26), -1.5)
			_arena._vibrate(8)
		if i == 0:
			fire_one.call()
		else:
			_arena._battle_timer(delay).timeout.connect(fire_one)
	_arena._battle_timer(0.38).timeout.connect(func():
		if is_instance_valid(_arena) and _arena.is_battle_active and gen == _arena._battle_gen and _arena.hero_sprite and not _arena.is_hero_moving and not _arena.is_warp_slashing:
			_arena.hero_sprite.play("idle")
	)

## Irene charged attack: Gunblazed — rapid 8-burst fire with random critical (max 10% chance, 2.25x damage).
func _fire_irene_gunblazed() -> void:
	var gen: int = _arena._battle_gen
	_arena._irene_last_shot_ms = Time.get_ticks_msec()
	_arena._gunblazed_impact_used = false
	var per_shot_dmg: int = maxi(5, 6 + _arena._buster_tier())
	_arena.buster_cooldown_timer = 0.52
	SoundManager.play_ult_irene_cast()
	_arena.add_trauma(0.35)
	_arena._vibrate(36)
	var h_pos: Vector3 = _arena.grid_to_world_3d(_arena.hero_row, _arena.hero_col) + Vector3(0.0, 1.55, 0.0)
	_arena.spawn_affinity_callout_3d(h_pos, "★ GUNBLAZED! ★", Color(1.0, 0.65, 0.2))
	if _arena.hero_sprite:
		_arena.hero_sprite.modulate = Color(1.25, 1.05, 0.75)
		_arena.hero_sprite.play("charge")
	_arena._set_hero_zoom_opacity(0.32)
	if not _arena.manual_camera_enabled:
		var tw_gb: Tween = _arena.create_tween().set_ignore_time_scale(true)
		tw_gb.tween_property(_arena, "zoom_offset_fov", -6.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in range(8):
		var delay := float(i) * 0.055
		var is_finisher: bool = (i == 7)
		var fire_one := func():
			if not is_instance_valid(_arena) or not _arena.is_battle_active or gen != _arena._battle_gen:
				return
			if _arena.hero_sprite:
				_arena.hero_sprite.play("charge")
			_arena._spawn_muzzle_flash(_arena.hero_row, _arena.hero_col, true)
			_arena.spawn_3d_buster_projectile(_arena.hero_row, _arena.hero_col, per_shot_dmg, true, false, false, "Gunblazed", "Disrupt", false, 0.10, 0.0)
			SoundManager.play_ult_irene_shot(is_finisher)
			_arena.add_trauma(0.22 if is_finisher else 0.08)
			_arena._vibrate(24 if is_finisher else 10)
			if is_finisher:
				var locked_e: Dictionary = _arena._get_locked_enemy()
				if not locked_e.is_empty():
					var fin_pos: Vector3 = _arena.grid_to_world_3d(int(locked_e["row"]), int(locked_e["col"])) + Vector3(0.0, 1.25, 0.0)
					ArenaUltVfx.spawn_irene_finisher_burst(_arena, fin_pos)
		if i == 0:
			fire_one.call()
		else:
			_arena._battle_timer(delay).timeout.connect(fire_one)
	_arena._battle_timer(0.55).timeout.connect(func():
		if not is_instance_valid(_arena):
			return
		if _arena.is_battle_active and gen == _arena._battle_gen and _arena.hero_sprite and not _arena.is_hero_moving and not _arena.is_warp_slashing:
			_arena.hero_sprite.modulate = Color(1.0, 1.0, 1.0, _arena.hero_sprite.modulate.a)
			_arena.hero_sprite.play("idle")
		if not _arena._crit_cam_active and not _arena.is_hit_stop_active:
			_arena._set_hero_zoom_opacity(1.0)
			if not _arena.manual_camera_enabled:
				var tw_gb_out: Tween = _arena.create_tween().set_ignore_time_scale(true)
				tw_gb_out.tween_property(_arena, "zoom_offset_fov", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)

## Sera standard attack: Tactical Mark — light sigil bolt that marks the hit enemy (+20% dmg taken for 4s).
func _fire_sera_tactical_mark() -> void:
	var gen: int = _arena._battle_gen
	var dmg: int = 5 + _arena._buster_tier()
	_arena.buster_cooldown_timer = maxf(_arena.BUSTER_FIRE_COOLDOWN, 0.34)
	if _arena.hero_sprite:
		_arena.hero_sprite.modulate = Color.WHITE
		_arena.hero_sprite.play("shoot")
	_arena._spawn_muzzle_flash(_arena.hero_row, _arena.hero_col, false)
	_arena.spawn_3d_buster_projectile(_arena.hero_row, _arena.hero_col, dmg, false, false, false, "", "", false, 0.0, _arena.CHARGE_GAIN_BASIC_HIT)
	SoundManager.play_sfx("shoot", randf_range(1.08, 1.18), -1.0)
	_arena._vibrate(12)
	_arena._battle_timer(0.24).timeout.connect(func():
		if is_instance_valid(_arena) and _arena.is_battle_active and gen == _arena._battle_gen and _arena.hero_sprite and not _arena.is_hero_moving and not _arena.is_warp_slashing:
			_arena.hero_sprite.play("idle")
	)

func _add_chess_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)

func _build_lowpoly_chess_piece(piece_type: String, body_mat: StandardMaterial3D, accent_mat: StandardMaterial3D) -> Node3D:
	var root := Node3D.new()
	var segs: int = 8 if piece_type in ["queen", "rook"] else 6

	var base_m := CylinderMesh.new()
	base_m.top_radius = 0.60
	base_m.bottom_radius = 0.72
	base_m.height = 0.28
	base_m.radial_segments = segs
	_add_chess_part(root, base_m, body_mat, Vector3(0.0, 0.14, 0.0))

	var rim_m := CylinderMesh.new()
	rim_m.top_radius = 0.56
	rim_m.bottom_radius = 0.62
	rim_m.height = 0.09
	rim_m.radial_segments = segs
	_add_chess_part(root, rim_m, accent_mat, Vector3(0.0, 0.30, 0.0))

	match piece_type:
		"king":
			var body_m := CylinderMesh.new()
			body_m.top_radius = 0.30
			body_m.bottom_radius = 0.48
			body_m.height = 1.05
			body_m.radial_segments = 6
			_add_chess_part(root, body_m, body_mat, Vector3(0.0, 0.86, 0.0))

			var crown_m := CylinderMesh.new()
			crown_m.top_radius = 0.46
			crown_m.bottom_radius = 0.28
			crown_m.height = 0.38
			crown_m.radial_segments = 6
			_add_chess_part(root, crown_m, body_mat, Vector3(0.0, 1.56, 0.0))

			var cross_v := BoxMesh.new()
			cross_v.size = Vector3(0.16, 0.52, 0.16)
			_add_chess_part(root, cross_v, accent_mat, Vector3(0.0, 2.00, 0.0))

			var cross_h := BoxMesh.new()
			cross_h.size = Vector3(0.42, 0.14, 0.16)
			_add_chess_part(root, cross_h, accent_mat, Vector3(0.0, 2.05, 0.0))

		"queen":
			var body_m := CylinderMesh.new()
			body_m.top_radius = 0.26
			body_m.bottom_radius = 0.46
			body_m.height = 1.10
			body_m.radial_segments = 8
			_add_chess_part(root, body_m, body_mat, Vector3(0.0, 0.88, 0.0))

			var coronet_m := CylinderMesh.new()
			coronet_m.top_radius = 0.44
			coronet_m.bottom_radius = 0.26
			coronet_m.height = 0.30
			coronet_m.radial_segments = 8
			_add_chess_part(root, coronet_m, body_mat, Vector3(0.0, 1.58, 0.0))

			for ci in range(6):
				var ang := float(ci) * TAU / 6.0
				var sp_m := CylinderMesh.new()
				sp_m.top_radius = 0.02
				sp_m.bottom_radius = 0.09
				sp_m.height = 0.28
				sp_m.radial_segments = 4
				_add_chess_part(root, sp_m, accent_mat, Vector3(cos(ang) * 0.32, 1.84, sin(ang) * 0.32))

			var orb_m := SphereMesh.new()
			orb_m.radius = 0.18
			orb_m.height = 0.36
			orb_m.radial_segments = 6
			orb_m.rings = 4
			_add_chess_part(root, orb_m, accent_mat, Vector3(0.0, 1.90, 0.0))

		"rook":
			var tower_m := CylinderMesh.new()
			tower_m.top_radius = 0.40
			tower_m.bottom_radius = 0.48
			tower_m.height = 1.00
			tower_m.radial_segments = 8
			_add_chess_part(root, tower_m, body_mat, Vector3(0.0, 0.84, 0.0))

			var cap_m := CylinderMesh.new()
			cap_m.top_radius = 0.50
			cap_m.bottom_radius = 0.40
			cap_m.height = 0.24
			cap_m.radial_segments = 8
			_add_chess_part(root, cap_m, accent_mat, Vector3(0.0, 1.46, 0.0))

			for mi in range(4):
				var ang := float(mi) * TAU / 4.0 + PI * 0.25
				var merlon := BoxMesh.new()
				merlon.size = Vector3(0.22, 0.26, 0.22)
				_add_chess_part(root, merlon, body_mat, Vector3(cos(ang) * 0.34, 1.70, sin(ang) * 0.34))

		"bishop":
			var body_m := CylinderMesh.new()
			body_m.top_radius = 0.26
			body_m.bottom_radius = 0.44
			body_m.height = 0.96
			body_m.radial_segments = 6
			_add_chess_part(root, body_m, body_mat, Vector3(0.0, 0.82, 0.0))

			var mitre_m := CylinderMesh.new()
			mitre_m.top_radius = 0.06
			mitre_m.bottom_radius = 0.38
			mitre_m.height = 0.62
			mitre_m.radial_segments = 6
			_add_chess_part(root, mitre_m, body_mat, Vector3(0.0, 1.60, 0.0))

			var sash := BoxMesh.new()
			sash.size = Vector3(0.46, 0.10, 0.12)
			_add_chess_part(root, sash, accent_mat, Vector3(0.0, 1.56, 0.0), Vector3(0.0, 0.0, 35.0))

			var finial := SphereMesh.new()
			finial.radius = 0.13
			finial.height = 0.26
			finial.radial_segments = 6
			finial.rings = 4
			_add_chess_part(root, finial, accent_mat, Vector3(0.0, 1.98, 0.0))

		"knight":
			var chest_m := CylinderMesh.new()
			chest_m.top_radius = 0.34
			chest_m.bottom_radius = 0.46
			chest_m.height = 0.56
			chest_m.radial_segments = 6
			_add_chess_part(root, chest_m, body_mat, Vector3(0.0, 0.62, 0.0))

			var neck := BoxMesh.new()
			neck.size = Vector3(0.40, 0.78, 0.48)
			_add_chess_part(root, neck, body_mat, Vector3(0.0, 1.18, -0.05), Vector3(-16.0, 0.0, 0.0))

			var snout := BoxMesh.new()
			snout.size = Vector3(0.32, 0.34, 0.62)
			_add_chess_part(root, snout, body_mat, Vector3(0.0, 1.46, 0.24), Vector3(24.0, 0.0, 0.0))

			var mane := BoxMesh.new()
			mane.size = Vector3(0.14, 0.66, 0.20)
			_add_chess_part(root, mane, accent_mat, Vector3(0.0, 1.36, -0.26), Vector3(-16.0, 0.0, 0.0))

			for side in [-1.0, 1.0]:
				var ear := CylinderMesh.new()
				ear.top_radius = 0.01
				ear.bottom_radius = 0.08
				ear.height = 0.24
				ear.radial_segments = 4
				_add_chess_part(root, ear, accent_mat, Vector3(side * 0.14, 1.72, -0.04), Vector3(-10.0, 0.0, -side * 12.0))

	return root

func _spawn_sera_chess_drop_3d(target_world_pos: Vector3, on_impact: Callable) -> void:
	var gen: int = _arena._battle_gen
	var pieces: Array[String] = ["king", "queen", "rook", "bishop", "knight"]
	var piece_type: String = pieces[randi() % pieces.size()]

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.96, 0.88, 0.92, 1.0)
	body_mat.emission_enabled = true
	body_mat.emission = Color(0.92, 0.22, 0.40)
	body_mat.emission_energy_multiplier = 0.65
	body_mat.metallic = 0.20
	body_mat.roughness = 0.30
	body_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = Color(1.0, 0.88, 0.28, 1.0)
	accent_mat.emission_enabled = true
	accent_mat.emission = Color(1.0, 0.80, 0.18)
	accent_mat.emission_energy_multiplier = 1.8
	accent_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.28, 0.42, 0.90)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(1.0, 0.32, 0.45)
	ring_mat.emission_energy_multiplier = 2.4
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(1.0, 0.28, 0.45, 0.28)
	beam_mat.emission_enabled = true
	beam_mat.emission = Color(1.0, 0.32, 0.48)
	beam_mat.emission_energy_multiplier = 1.5
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 1.05
	beam_mesh.bottom_radius = 1.05
	beam_mesh.height = 8.5
	beam_mesh.radial_segments = 12
	var beam_node := MeshInstance3D.new()
	beam_node.mesh = beam_mesh
	beam_node.material_override = beam_mat
	beam_node.position = target_world_pos + Vector3(0.0, 4.25, 0.0)
	_arena.entities_root.add_child(beam_node)

	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 1.40
	ring_mesh.bottom_radius = 1.40
	ring_mesh.height = 0.05
	ring_mesh.radial_segments = 16
	var ring_node := MeshInstance3D.new()
	ring_node.mesh = ring_mesh
	ring_node.material_override = ring_mat
	ring_node.position = target_world_pos + Vector3(0.0, 0.04, 0.0)
	ring_node.scale = Vector3(0.45, 1.0, 0.45)
	_arena.entities_root.add_child(ring_node)

	var piece := _build_lowpoly_chess_piece(piece_type, body_mat, accent_mat)
	piece.position = target_world_pos + Vector3(0.0, 6.2, 0.0)
	piece.scale = Vector3(1.5, 1.5, 1.5)
	var start_yaw := randf_range(-0.35, 0.35)
	piece.rotation = Vector3(0.0, start_yaw, 0.0)
	_arena.entities_root.add_child(piece)

	var tw := _arena.create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_parallel(true)
	tw.tween_property(piece, "scale", Vector3(2.15, 2.15, 2.15), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring_node, "scale", Vector3(1.15, 1.0, 1.15), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)

	tw.set_parallel(true)
	tw.tween_property(piece, "position:y", target_world_pos.y + 0.08, 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_property(piece, "rotation:y", start_yaw + 0.65, 0.24)
	tw.set_parallel(false)

	tw.tween_callback(func():
		if gen != _arena._battle_gen:
			return
		_arena.add_trauma(0.60)
		_arena._vibrate(55)
		if on_impact.is_valid():
			on_impact.call()
	)
	tw.set_parallel(true)
	tw.tween_property(beam_mat, "albedo_color:a", 0.0, 0.15)
	tw.tween_property(beam_mat, "emission_energy_multiplier", 0.0, 0.15)
	tw.tween_property(piece, "scale", Vector3(2.55, 1.65, 2.55), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)
	tw.tween_property(piece, "scale", Vector3(2.15, 2.15, 2.15), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.55)

	tw.set_parallel(true)
	tw.tween_property(body_mat, "albedo_color:a", 0.0, 0.32)
	tw.tween_property(accent_mat, "albedo_color:a", 0.0, 0.32)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, 0.32)
	tw.tween_property(body_mat, "emission_energy_multiplier", 0.0, 0.32)
	tw.tween_property(accent_mat, "emission_energy_multiplier", 0.0, 0.32)
	tw.tween_property(piece, "scale", Vector3(1.85, 2.65, 1.85), 0.32)
	tw.tween_property(piece, "position:y", target_world_pos.y + 0.65, 0.32)
	tw.tween_property(ring_node, "scale", Vector3(1.55, 1.0, 1.55), 0.32)
	tw.set_parallel(false)
	tw.tween_callback(func():
		if is_instance_valid(piece):
			piece.queue_free()
		if is_instance_valid(ring_node):
			ring_node.queue_free()
		if is_instance_valid(beam_node):
			beam_node.queue_free()
	)

## Sera charged attack: Checkmate! — strikes ALL living _arena.enemies on the board simultaneously,
## +30% bonus damage to MARKED targets, shatters Armor, and reveals Cloaked foes.
func _fire_sera_checkmate() -> void:
	var gen: int = _arena._battle_gen
	var base_dmg: int = 54 + _arena._buster_tier() * 5
	_arena.buster_cooldown_timer = 0.50
	SoundManager.play_ult_sera_cast()
	ArenaUltVfx.spawn_sera_cast_aura(_arena)
	_arena.add_trauma(0.55)
	_arena._vibrate(50)
	var h_pos: Vector3 = _arena.grid_to_world_3d(_arena.hero_row, _arena.hero_col) + Vector3(0.0, 1.60, 0.0)
	_arena.spawn_affinity_callout_3d(h_pos, "◆ CHECKMATE! ◆", Color(1.0, 0.82, 0.28))
	if _arena.hero_sprite:
		_arena.hero_sprite.modulate = Color(1.3, 0.95, 1.0)
		_arena.hero_sprite.play("charge")
	_arena._set_hero_zoom_opacity(0.32)

	_arena.is_hit_stop_active = true
	Engine.time_scale = 0.28
	if not _arena.manual_camera_enabled:
		var tw_cam := _arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
		tw_cam.tween_property(_arena, "zoom_offset_pos", Vector3(0.0, 1.35, 2.35), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_cam.tween_property(_arena, "zoom_offset_rot", Vector3(-4.0, 0.0, 0.0), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_cam.tween_property(_arena, "zoom_offset_fov", 10.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var now_ms: int = Time.get_ticks_msec()
	var targets: Array = []
	for e in _arena.enemies:
		if e["alive"]:
			targets.append(e)
	var sfx_state: Dictionary = {"slam_played": false}
	for i in range(targets.size()):
		var te: Dictionary = targets[i]
		var hit_one := func():
			if not _arena.is_battle_active or gen != _arena._battle_gen or not te["alive"]:
				return
			var e_pos: Vector3 = _arena.grid_to_world_3d(int(te["row"]), int(te["col"])) + Vector3(0.0, 1.25, 0.0)
			if not bool(sfx_state["slam_played"]):
				sfx_state["slam_played"] = true
				SoundManager.play_ult_sera_slam()
				_arena.add_trauma(0.75)
				if not _arena.manual_camera_enabled:
					var tw_punch: Tween = _arena.create_tween().set_ignore_time_scale(true)
					tw_punch.tween_property(_arena, "zoom_offset_fov", -8.0, 0.07).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
					tw_punch.tween_property(_arena, "zoom_offset_fov", 8.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			ArenaUltVfx.spawn_sera_impact_burst(_arena, te, e_pos)
			# Reveal cloaked & shatter armor
			if float(te.get("cloak_timer", 0.0)) > 0.0:
				te["cloak_timer"] = 0.0
				te["reveal_timer"] = maxf(float(te.get("reveal_timer", 0.0)), 4.0)
				_arena._set_enemy_cloak_visual(te, false)
				_arena._update_enemy_status_label(te)
			if bool(te.get("armor", false)):
				te["armor"] = false
				_arena.spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.48, 0.0), "ARMOR BREAK!", Color(1.0, 0.65, 0.22))
			var is_marked: bool = int(te.get("sera_marked_until", 0)) > now_ms
			var hit_dmg: int = int(round(float(base_dmg) * 1.30)) if is_marked else base_dmg
			if is_marked:
				te["sera_marked_until"] = 0
				_arena._update_enemy_status_label(te)
				_arena.spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.25, 0.0), "◆ CHECKMATE +30%!", Color(1.0, 0.86, 0.22))
			_arena._cur_hit_charged = true
			_arena._damage_enemy(int(te["index"]), hit_dmg, "Checkmate", "Disrupt", true, true)
			_arena._cur_hit_charged = false
		var tile_pos: Vector3 = _arena.grid_to_world_3d(int(te["row"]), int(te["col"]))
		_spawn_sera_chess_drop_3d(tile_pos, hit_one)

	_arena._battle_timer(1.25, true).timeout.connect(func():
		if not is_instance_valid(_arena) or gen != _arena._battle_gen:
			return
		_arena.is_hit_stop_active = false
		Engine.time_scale = _arena.base_time_scale() if _arena.is_battle_active else 1.0
		_arena._set_hero_zoom_opacity(1.0)
		if not _arena.manual_camera_enabled:
			var tw_out := _arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
			tw_out.tween_property(_arena, "zoom_offset_pos", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw_out.tween_property(_arena, "zoom_offset_rot", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw_out.tween_property(_arena, "zoom_offset_fov", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if _arena.is_battle_active and _arena.hero_sprite and not _arena.is_hero_moving and not _arena.is_warp_slashing:
			_arena.hero_sprite.modulate = Color(1.0, 1.0, 1.0, _arena.hero_sprite.modulate.a)
			_arena.hero_sprite.play("idle")
	)

## Sera Passive (Mastermind): Parry boosts Compute Gauge +12%.
func _trigger_sera_parry_mastermind() -> void:
	if not _arena._is_sera():
		return
	_arena.compute_pct = minf(100.0, _arena.compute_pct + 12.0)
	var h_pos: Vector3 = _arena.grid_to_world_3d(_arena.hero_row, _arena.hero_col) + Vector3(0.0, 1.65, 0.0)
	_arena.spawn_affinity_callout_3d(h_pos, "◆ MASTERMIND +12% ⚡", Color(1.0, 0.82, 0.30))
	_arena.passive_triggered.emit("◆ MASTERMIND: PARRY +12% COMPUTE!", Color(1.0, 0.82, 0.30))

## Sera Grid Trait: Perfect Parry paints a Chess Trap tile on the enemy side.
func trigger_sera_chess_trap() -> void:
	if _arena == null or not _arena._is_sera():
		return
	var target_r: int = -1
	var target_c: int = -1
	for e in _arena.enemies:
		if bool(e.get("alive", false)):
			var er: int = int(e.get("row", -1))
			var ec: int = int(e.get("col", -1))
			if er >= 0 and ec >= 0:
				target_r = er
				target_c = ec
				break
	if target_r < 0:
		target_r = int(_arena.enemy_min_row)
		target_c = clampi(int(_arena.hero_col), 0, int(_arena.lanes) - 1)
	_arena.set_panel_state(target_r, target_c, "chess_trap")
	var t_pos: Vector3 = _arena.grid_to_world_3d(target_r, target_c) + Vector3(0.0, 1.25, 0.0)
	_arena.spawn_affinity_callout_3d(t_pos, "◆ CHESS TRAP SET!", Color(1.0, 0.40, 0.58))
	_arena.passive_triggered.emit("◆ CHESS TRAP: PERFECT PARRY ARMED AN ENEMY TILE!", Color(1.0, 0.40, 0.58))

## Rook Grid Trait: Perfect Parry sends a shockwave down the front enemy row & knocks them back.
func trigger_rook_parry_shockwave() -> void:
	if _arena == null or not _arena._is_rook():
		return
	var front_r: int = int(_arena.enemy_min_row)
	var lanes_n: int = int(_arena.lanes)
	var sw_dmg: int = 24 + _arena._buster_tier() * 3
	SoundManager.play_ult_rook_slam()
	_arena.add_trauma(0.40)
	for c in range(lanes_n):
		var wp: Vector3 = _arena.grid_to_world_3d(front_r, c)
		ArenaUltVfx.spawn_shockwave_ring(_arena, Vector3(wp.x, 0.06, wp.z), Color(0.28, 0.95, 0.88), 0.25, 1.65, 0.26, true)
	for e in _arena.enemies:
		if bool(e.get("alive", false)) and int(e.get("row", -1)) == front_r:
			_arena._damage_enemy(int(e["index"]), sw_dmg, "Parry Shockwave", "Guard", false, true)
			if bool(e.get("alive", false)):
				_arena.knockback_enemy(int(e["index"]), 1)
	_arena.passive_triggered.emit("◇ ROOK PARRY SHOCKWAVE! FRONT ROW PUSHED!", Color(0.30, 0.95, 0.88))


# --- ROOK KIT (2026-11-26): predefined male guard agent ---
# Standard: Anchor Shot (one slow heavy shot). Charged: Bulwark Sweep (shield sweep, hits the target
# and the enemy behind it, resets GUARD). Passive: Iron Guard (takes 15% less damage).
const CHARGE_GAIN_ROOK_ANCHOR_HIT: float = 5.4
const ROOK_ANCHOR_DMG_MULT: float = 1.35
const ROOK_ANCHOR_COOLDOWN: float = 0.46
const ROOK_SWEEP_BASE_DMG: int = 74
const ROOK_IRON_GUARD_TAKEN: float = 0.85

func _is_rook() -> bool:
	return Global.get_character_id() == "rook"

## Rook standard attack: Anchor Shot - one slow, heavy shot.
func _fire_rook_anchor_shot() -> void:
	var gen: int = _arena._battle_gen
	var dmg: int = maxi(4, int(round(float(6 + _arena._buster_tier() * 1.5) * ROOK_ANCHOR_DMG_MULT)))
	_arena.buster_cooldown_timer = maxf(_arena.BUSTER_FIRE_COOLDOWN, ROOK_ANCHOR_COOLDOWN)
	if _arena.hero_sprite:
		_arena.hero_sprite.modulate = Color.WHITE
		_arena.hero_sprite.play("shoot")
	_arena._spawn_muzzle_flash(_arena.hero_row, _arena.hero_col, false)
	_arena.spawn_3d_buster_projectile(_arena.hero_row, _arena.hero_col, dmg, false, false, false, "", "", false, 0.0, CHARGE_GAIN_ROOK_ANCHOR_HIT)
	SoundManager.play_sfx("shoot", randf_range(0.78, 0.86), 0.5)
	_arena.add_trauma(0.06)
	_arena._vibrate(14)
	_arena._battle_timer(0.30).timeout.connect(func():
		if is_instance_valid(_arena) and _arena.is_battle_active and gen == _arena._battle_gen and _arena.hero_sprite and not _arena.is_hero_moving and not _arena.is_warp_slashing:
			_arena.hero_sprite.play("idle")
	)

## Rook charged attack: Bulwark Sweep - cinematic Aegis Charge & sweeping 2-tile pierce slam + 1.5s barrier.
func _fire_rook_bulwark_sweep() -> void:
	var gen: int = _arena._battle_gen
	var dmg: int = ROOK_SWEEP_BASE_DMG + _arena._buster_tier() * 6
	_arena.buster_cooldown_timer = 0.56
	_arena.guard_cooldown_timer = 0.0
	SoundManager.play_ult_rook_cast()
	_arena.add_trauma(0.45)
	_arena._vibrate(42, 0.9)
	var h_row: int = int(_arena.hero_row)
	var h_col: int = int(_arena.hero_col)
	var start_world: Vector3 = _arena.grid_to_world_3d(h_row, h_col)
	var h_pos: Vector3 = start_world + Vector3(0.0, 1.55, 0.0)
	_arena.spawn_affinity_callout_3d(h_pos, "◇ BULWARK SWEEP! ◇", Color(0.3, 0.95, 0.88))
	ArenaUltVfx.spawn_shockwave_ring(_arena, Vector3(start_world.x, 0.06, start_world.z), Color(0.28, 0.95, 0.88), 0.35, 2.2, 0.26, true)

	var locked: Dictionary = _arena._get_locked_enemy()
	var slash_row: int = int(locked["row"]) if not locked.is_empty() else int(_arena.enemy_min_row)
	var slash_col: int = int(locked["col"]) if not locked.is_empty() else h_col
	var e_world: Vector3 = _arena.grid_to_world_3d(slash_row, slash_col)
	var pierce_world: Vector3 = _arena.grid_to_world_3d(mini(int(_arena.rows) - 1, slash_row + 1), slash_col)
	var warp_pos: Vector3 = e_world + Vector3(0.0, float(_arena.HERO_Y_OFFSET), float(_arena.TILE_SPACING_Z) * 0.62)

	var hero_spr: AnimatedSprite3D = _arena.hero_sprite as AnimatedSprite3D
	_arena.is_warp_slashing = true
	_arena.is_hit_stop_active = true
	Engine.time_scale = 0.26
	if is_instance_valid(_arena.hero_prompt_stack):
		_arena.hero_prompt_stack.visible = false
	if is_instance_valid(hero_spr):
		hero_spr.modulate = Color(0.75, 1.25, 1.20)
		hero_spr.play("charge")

	if not _arena.manual_camera_enabled:
		var tw_cam: Tween = _arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
		tw_cam.tween_property(_arena, "zoom_offset_pos", Vector3(0.0, 0.45, -1.35), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_cam.tween_property(_arena, "zoom_offset_fov", -10.0, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var ghost_mid: Vector3 = (start_world + Vector3(0.0, float(_arena.HERO_Y_OFFSET), 0.0)).lerp(warp_pos, 0.35)
	var ghost_far: Vector3 = (start_world + Vector3(0.0, float(_arena.HERO_Y_OFFSET), 0.0)).lerp(warp_pos, 0.70)
	ArenaUltVfx.spawn_rook_dash_afterimage(_arena, ghost_mid, Color(0.28, 0.96, 0.90))
	ArenaUltVfx.spawn_rook_dash_afterimage(_arena, ghost_far, Color(0.45, 1.0, 0.95))

	var finish_return := func():
		if gen != _arena._battle_gen:
			return
		var return_pos: Vector3 = _arena.grid_to_world_3d(int(_arena.hero_row), int(_arena.hero_col)) + Vector3(0.0, float(_arena.HERO_Y_OFFSET), 0.0)
		if is_instance_valid(hero_spr):
			var tw_back: Tween = _arena.create_tween().set_ignore_time_scale(true)
			tw_back.tween_property(hero_spr, "position", return_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw_back.tween_callback(func():
				if gen != _arena._battle_gen:
					return
				_arena.is_warp_slashing = false
				_arena.is_hit_stop_active = false
				Engine.time_scale = _arena.base_time_scale() if _arena.is_battle_active else 1.0
				if is_instance_valid(_arena.hero_prompt_stack):
					_arena.hero_prompt_stack.visible = true
				_arena._activate_barrier(1.5)
				ArenaUltVfx.spawn_shockwave_ring(_arena, Vector3(return_pos.x, 0.06, return_pos.z), Color(0.28, 0.95, 1.0), 0.3, 1.9, 0.28, true)
				if _arena.is_battle_active and is_instance_valid(hero_spr) and not _arena.is_charging_buster:
					hero_spr.play("idle")
			)
		else:
			_arena.is_warp_slashing = false
			_arena.is_hit_stop_active = false
			Engine.time_scale = _arena.base_time_scale() if _arena.is_battle_active else 1.0
			_arena._activate_barrier(1.5)
		if not _arena.manual_camera_enabled:
			var tw_out: Tween = _arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
			tw_out.tween_property(_arena, "zoom_offset_pos", Vector3.ZERO, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw_out.tween_property(_arena, "zoom_offset_fov", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if is_instance_valid(hero_spr):
		var tw_dash: Tween = _arena.create_tween().set_ignore_time_scale(true)
		tw_dash.tween_property(hero_spr, "position", warp_pos, 0.09).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_dash.tween_callback(func():
			if gen != _arena._battle_gen:
				_arena.is_warp_slashing = false
				_arena.is_hit_stop_active = false
				return
			if is_instance_valid(hero_spr):
				hero_spr.play("sword")
			SoundManager.play_ult_rook_slam()
			_arena.add_trauma(0.80)
			_arena._vibrate(70, 1.0)
			ArenaUltVfx.spawn_rook_aegis_wave(_arena, e_world, pierce_world)

			var hit_any: bool = false
			for e in _arena.enemies:
				if e["alive"] and int(e["col"]) == slash_col and (int(e["row"]) == slash_row or int(e["row"]) == slash_row + 1):
					ArenaUltVfx.spawn_enemy_slam_recoil(_arena, e, Color(0.35, 1.0, 0.92), false, -0.65)
					var prev_charged: bool = bool(_arena._cur_hit_charged)
					_arena._cur_hit_charged = true
					_arena._damage_enemy(int(e["index"]), dmg, "Bulwark Sweep", "Guard", false, true)
					if bool(e.get("alive", false)):
						_arena.knockback_enemy(int(e["index"]), 1)
					_arena._cur_hit_charged = prev_charged
					hit_any = true
			if not hit_any:
				_arena.spawn_floating_text(e_world + Vector3(0.0, 1.30, 0.0), "MISS", Color(0.70, 0.85, 0.95, 0.9))
			_arena._battle_timer(0.24, true).timeout.connect(finish_return)
		)
	else:
		_arena._activate_barrier(1.5)
		_arena.is_warp_slashing = false
		_arena.is_hit_stop_active = false
		Engine.time_scale = _arena.base_time_scale() if _arena.is_battle_active else 1.0
