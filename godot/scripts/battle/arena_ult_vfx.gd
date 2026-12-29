extends RefCounted
class_name ArenaUltVfx

## Signature cinematic VFX helpers for Irene, Sera, and Rook Ultimates (Pattern A static builder).

static func _get_vfx_root(arena: Node3D) -> Node3D:
	if arena == null or not is_instance_valid(arena):
		return null
	var root: Node3D = arena.get("vfx_root") as Node3D
	if not is_instance_valid(root):
		root = arena.get_node_or_null("VfxRoot") as Node3D
	return root

static func spawn_shockwave_ring(arena: Node3D, world_pos: Vector3, color: Color, start_s: float, end_s: float, dur: float, flat_on_floor: bool = true) -> void:
	var root: Node3D = _get_vfx_root(arena)
	if root == null:
		return
	var ring := MeshInstance3D.new()
	var t_mesh := TorusMesh.new()
	t_mesh.inner_radius = 0.36
	t_mesh.outer_radius = 0.50
	ring.mesh = t_mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.94)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 4.2
	ring.material_override = mat
	ring.position = world_pos
	if not flat_on_floor:
		ring.rotation_degrees.x = 90.0
	ring.scale = Vector3(start_s, 1.0 if flat_on_floor else start_s, start_s)
	root.add_child(ring)

	var tw: Tween = arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
	var end_vec := Vector3(end_s, 1.0 if flat_on_floor else end_s, end_s)
	tw.tween_property(ring, "scale", end_vec, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		if is_instance_valid(ring):
			ring.queue_free()
	)

static func spawn_enemy_slam_recoil(arena: Node3D, e: Dictionary, flash_col: Color, squash: bool = false, knockback_z: float = -0.55) -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var spr: Node3D = e.get("sprite") as Node3D
	if not is_instance_valid(spr):
		return
	var base_pos: Vector3 = spr.position
	var base_scale: Vector3 = spr.scale
	var base_tint: Color = e.get("base_tint", Color.WHITE)
	spr.set("modulate", Color(flash_col.r * 2.4, flash_col.g * 2.4, flash_col.b * 2.4, 1.0))

	if squash:
		var tw_sq: Tween = arena.create_tween().set_ignore_time_scale(true)
		tw_sq.tween_property(spr, "scale", Vector3(base_scale.x * 1.42, base_scale.y * 0.52, base_scale.z), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_sq.parallel().tween_property(spr, "position:x", base_pos.x + 0.14, 0.05)
		tw_sq.tween_property(spr, "position:x", base_pos.x - 0.12, 0.05)
		tw_sq.tween_property(spr, "position:x", base_pos.x, 0.06)
		tw_sq.parallel().tween_property(spr, "scale", base_scale, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw_sq.parallel().tween_property(spr, "modulate", base_tint, 0.26)
	else:
		var tw_kb: Tween = arena.create_tween().set_ignore_time_scale(true)
		tw_kb.tween_property(spr, "position", base_pos + Vector3(0.0, 0.16, knockback_z), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_kb.tween_property(spr, "position", base_pos + Vector3(0.14, 0.04, knockback_z * 0.5), 0.05)
		tw_kb.tween_property(spr, "position", base_pos + Vector3(-0.10, 0.0, knockback_z * 0.2), 0.05)
		tw_kb.tween_property(spr, "position", base_pos, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_kb.parallel().tween_property(spr, "modulate", base_tint, 0.24)

static func spawn_sera_cast_aura(arena: Node3D) -> void:
	var root: Node3D = _get_vfx_root(arena)
	if root == null:
		return
	var h_row: int = int(arena.get("hero_row"))
	var h_col: int = int(arena.get("hero_col"))
	var floor_pos: Vector3 = arena.call("grid_to_world_3d", h_row, h_col)
	floor_pos.y = 0.06

	var ring := MeshInstance3D.new()
	var t_mesh := TorusMesh.new()
	t_mesh.inner_radius = 0.85
	t_mesh.outer_radius = 1.05
	ring.mesh = t_mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.30, 0.48, 0.90)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.78, 0.25)
	mat.emission_energy_multiplier = 3.8
	ring.material_override = mat
	ring.position = floor_pos
	ring.scale = Vector3(0.45, 1.0, 0.45)
	root.add_child(ring)

	var inner := MeshInstance3D.new()
	var i_box := BoxMesh.new()
	i_box.size = Vector3(1.55, 0.03, 1.55)
	inner.mesh = i_box
	var imat := StandardMaterial3D.new()
	imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	imat.albedo_color = Color(1.0, 0.82, 0.28, 0.40)
	inner.material_override = imat
	inner.position = floor_pos + Vector3(0.0, 0.02, 0.0)
	inner.rotation_degrees.y = 45.0
	root.add_child(inner)

	arena.call("spawn_impact_sparks", floor_pos + Vector3(0.0, 0.55, 0.0), Color(1.0, 0.84, 0.28), 18)
	var tw: Tween = arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
	tw.tween_property(ring, "scale", Vector3(2.15, 1.0, 2.15), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "rotation_degrees:y", 180.0, 0.48)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.48)
	tw.tween_property(inner, "rotation_degrees:y", 225.0, 0.48)
	tw.tween_property(inner, "scale", Vector3(1.75, 1.0, 1.75), 0.48)
	tw.tween_property(imat, "albedo_color:a", 0.0, 0.48)
	tw.chain().tween_callback(func():
		if is_instance_valid(ring):
			ring.queue_free()
		if is_instance_valid(inner):
			inner.queue_free()
	)

static func spawn_sera_impact_burst(arena: Node3D, e: Dictionary, e_pos: Vector3) -> void:
	var root: Node3D = _get_vfx_root(arena)
	if root == null:
		return
	var floor_pos := Vector3(e_pos.x, 0.06, e_pos.z)
	spawn_shockwave_ring(arena, floor_pos, Color(0.95, 0.22, 0.44), 0.5, 4.2, 0.34, true)
	spawn_shockwave_ring(arena, floor_pos + Vector3(0.0, 0.03, 0.0), Color(1.0, 0.84, 0.24), 0.7, 5.4, 0.46, true)

	# Vertical gold-crimson crown pillar flash
	var pillar := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.75
	pm.bottom_radius = 1.25
	pm.height = 8.0
	pm.radial_segments = 10
	pillar.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pmat.albedo_color = Color(1.0, 0.78, 0.32, 0.62)
	pillar.material_override = pmat
	pillar.position = floor_pos + Vector3(0.0, 4.0, 0.0)
	root.add_child(pillar)
	var tw: Tween = arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
	tw.tween_property(pillar, "scale", Vector3(1.65, 1.0, 1.65), 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(pmat, "albedo_color:a", 0.0, 0.26)
	tw.chain().tween_callback(func():
		if is_instance_valid(pillar):
			pillar.queue_free()
	)

	arena.call("spawn_impact_sparks", e_pos, Color(1.0, 0.82, 0.25), 32)
	arena.call("spawn_impact_sparks", e_pos, Color(0.95, 0.24, 0.42), 22)
	spawn_enemy_slam_recoil(arena, e, Color(1.0, 0.45, 0.62), true, 0.0)

static func spawn_rook_dash_afterimage(arena: Node3D, world_pos: Vector3, tint: Color) -> void:
	var root: Node3D = _get_vfx_root(arena)
	if root == null:
		return
	var hero_spr: AnimatedSprite3D = arena.get("hero_sprite") as AnimatedSprite3D
	if not is_instance_valid(hero_spr) or hero_spr.sprite_frames == null:
		return
	var tex: Texture2D = hero_spr.sprite_frames.get_frame_texture(hero_spr.animation, hero_spr.frame)
	if tex == null:
		return
	var ghost := Sprite3D.new()
	ghost.texture = tex
	ghost.pixel_size = hero_spr.pixel_size
	ghost.centered = hero_spr.centered
	ghost.offset = hero_spr.offset
	ghost.billboard = hero_spr.billboard
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.shaded = false
	ghost.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	ghost.modulate = Color(tint.r, tint.g, tint.b, 0.68)
	ghost.position = world_pos
	ghost.scale = hero_spr.scale
	root.add_child(ghost)

	var tw: Tween = arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
	tw.tween_property(ghost, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ghost, "scale", hero_spr.scale * 1.12, 0.24)
	tw.chain().tween_callback(func():
		if is_instance_valid(ghost):
			ghost.queue_free()
	)

static func spawn_rook_aegis_wave(arena: Node3D, target_world: Vector3, pierce_world: Vector3) -> void:
	var root: Node3D = _get_vfx_root(arena)
	if root == null:
		return
	var mid_pos: Vector3 = (target_world + pierce_world) * 0.5
	var lane_len: float = maxf(2.6, absf(target_world.z - pierce_world.z) + 2.4)

	# Glowing outer cyan Aegis wall
	var wall := MeshInstance3D.new()
	var wbox := BoxMesh.new()
	wbox.size = Vector3(2.9, 2.35, 0.55)
	wall.mesh = wbox
	var wmat := StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.albedo_color = Color(0.18, 0.92, 1.0, 0.82)
	wall.material_override = wmat
	wall.position = target_world + Vector3(0.0, 1.20, 0.30)
	root.add_child(wall)

	# Bright emerald-white inner pierce beam spanning target + tile behind
	var core := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(1.85, 0.95, lane_len)
	core.mesh = cbox
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.albedo_color = Color(0.72, 1.0, 0.94, 0.88)
	core.material_override = cmat
	core.position = mid_pos + Vector3(0.0, 1.05, 0.0)
	root.add_child(core)

	# Floor shockwaves on both target and pierced tile + tilted impact rings
	spawn_shockwave_ring(arena, Vector3(target_world.x, 0.06, target_world.z), Color(0.25, 0.98, 0.88), 0.5, 4.4, 0.34, true)
	spawn_shockwave_ring(arena, Vector3(pierce_world.x, 0.06, pierce_world.z), Color(0.20, 0.86, 1.0), 0.4, 3.8, 0.38, true)
	spawn_shockwave_ring(arena, target_world + Vector3(0.0, 1.15, 0.15), Color(0.65, 1.0, 0.95), 0.6, 3.4, 0.28, false)

	var tw: Tween = arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
	tw.tween_property(wall, "position:z", pierce_world.z - 0.65, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(wall, "scale", Vector3(1.25, 1.15, 1.4), 0.24)
	tw.tween_property(wmat, "albedo_color:a", 0.0, 0.28).set_delay(0.06)
	tw.tween_property(core, "scale", Vector3(1.35, 1.35, 1.15), 0.24)
	tw.tween_property(cmat, "albedo_color:a", 0.0, 0.26).set_delay(0.04)
	tw.chain().tween_callback(func():
		if is_instance_valid(wall):
			wall.queue_free()
		if is_instance_valid(core):
			core.queue_free()
	)

	arena.call("spawn_impact_sparks", target_world + Vector3(0.0, 1.15, 0.0), Color(0.28, 0.98, 0.92), 36)
	arena.call("spawn_impact_sparks", pierce_world + Vector3(0.0, 1.15, 0.0), Color(0.75, 1.0, 1.0), 22)

static func spawn_irene_finisher_burst(arena: Node3D, e_pos: Vector3) -> void:
	spawn_shockwave_ring(arena, Vector3(e_pos.x, 0.07, e_pos.z), Color(1.0, 0.72, 0.18), 0.4, 4.0, 0.32, true)
	spawn_shockwave_ring(arena, e_pos, Color(1.0, 0.92, 0.35), 0.5, 3.2, 0.26, false)
	arena.call("spawn_impact_sparks", e_pos, Color(1.0, 0.78, 0.22), 28)
