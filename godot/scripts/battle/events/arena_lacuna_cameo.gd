extends RefCounted
class_name ArenaLacunaCameo

## Post-boss Chapter 2 finale cameo:
## After the Archive Warden clears from the arena, a cloaked silhouette (LACUNA)
## ports directly into IRIS's isolated sandbox environment, says "...", and vanishes.

static func play(arena: Node3D, spawn_pos: Vector3, on_done: Callable) -> void:
	if arena == null or not is_instance_valid(arena):
		if on_done.is_valid():
			on_done.call()
		return

	var root := Node3D.new()
	root.name = "LacunaCameoRoot"
	root.position = spawn_pos
	arena.add_child(root)

	var tw := arena.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(func():
		if not is_instance_valid(arena) or not is_instance_valid(root):
			if on_done.is_valid():
				on_done.call()
			return
		_spawn_glitch_beam(root, arena)
		var sprite := _spawn_cloaked_silhouette(root)
		DialogueManager.play("ch2_6_lacuna_intrusion", func():
			if is_instance_valid(sprite) and is_instance_valid(root):
				var vtw := root.create_tween().set_parallel(true)
				vtw.tween_property(sprite, "scale", Vector3(0.03, 2.2, 0.03), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				vtw.tween_property(sprite, "modulate:a", 0.0, 0.22)
				vtw.chain().tween_callback(func():
					if is_instance_valid(root):
						root.queue_free()
					DialogueManager.play("ch2_6_lacuna_vanished", on_done)
				)
			else:
				if is_instance_valid(root):
					root.queue_free()
				DialogueManager.play("ch2_6_lacuna_vanished", on_done)
		)
	)

static func _spawn_glitch_beam(root: Node3D, arena: Node3D) -> void:
	SoundManager.play_cancel()
	if arena.has_method("add_trauma"):
		arena.add_trauma(0.28)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.45
	cyl.height = 3.6
	cyl.radial_segments = 16
	beam.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.65, 0.15, 0.95, 0.85)
	beam.material_override = mat
	beam.position = Vector3(0.0, 1.8, 0.0)
	root.add_child(beam)

	var btw := beam.create_tween().set_parallel(true)
	btw.tween_property(beam, "scale", Vector3(0.02, 1.0, 0.02), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	btw.tween_property(mat, "albedo_color:a", 0.0, 0.42)
	btw.chain().tween_callback(beam.queue_free)

static func _spawn_cloaked_silhouette(root: Node3D) -> Sprite3D:
	var tex: Texture2D = EnemyManager.get_virus_preview_tex("lacuna")
	if tex == null:
		tex = CharacterManager.get_model_texture("iris")

	var sp := Sprite3D.new()
	sp.texture = tex
	sp.centered = true
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	var h := maxf(1.0, float(tex.get_height())) if tex else 128.0
	sp.pixel_size = 1.45 / h
	sp.position = Vector3(0.0, 0.72, 0.0)
	sp.modulate = Color(0.04, 0.02, 0.08, 0.0)
	root.add_child(sp)

	var aura := OmniLight3D.new()
	aura.light_color = Color(0.65, 0.2, 0.95)
	aura.light_energy = 1.8
	aura.omni_range = 3.5
	aura.position = Vector3(0.0, 0.9, -0.35)
	root.add_child(aura)

	var ftw := sp.create_tween()
	ftw.tween_property(sp, "modulate:a", 0.97, 0.35)
	return sp

static func clear_watcher(arena: Node3D) -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var w := arena.get_node_or_null("LacunaWatcherRoot")
	if w:
		w.queue_free()

static func spawn_watcher(arena: Node3D, watch_pos: Vector3) -> void:
	if arena == null or not is_instance_valid(arena):
		return
	clear_watcher(arena)
	var root := Node3D.new()
	root.name = "LacunaWatcherRoot"
	root.position = watch_pos
	arena.add_child(root)
	var sp := _spawn_cloaked_silhouette(root)
	sp.modulate = Color(0.03, 0.02, 0.07, 0.96)
	var hover := root.create_tween().set_loops()
	hover.tween_property(sp, "position:y", 0.80, 1.2).set_trans(Tween.TRANS_SINE)
	hover.tween_property(sp, "position:y", 0.70, 1.2).set_trans(Tween.TRANS_SINE)

static func play_dmz_intrusion(arena: Node3D, center_pos: Vector3, on_done: Callable) -> void:
	clear_watcher(arena)
	if arena == null or not is_instance_valid(arena):
		if on_done.is_valid():
			on_done.call()
		return
	var root := Node3D.new()
	root.name = "LacunaCameoRoot"
	root.position = center_pos
	arena.add_child(root)

	var tw := arena.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(func():
		if not is_instance_valid(arena) or not is_instance_valid(root):
			if on_done.is_valid():
				on_done.call()
			return
		_spawn_glitch_beam(root, arena)
		var sprite := _spawn_cloaked_silhouette(root)
		DialogueManager.play("ch2_2_dmz_lacuna_intrusion", func():
			if is_instance_valid(sprite) and is_instance_valid(root):
				var vtw := root.create_tween().set_parallel(true)
				vtw.tween_property(sprite, "scale", Vector3(0.03, 2.2, 0.03), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				vtw.tween_property(sprite, "modulate:a", 0.0, 0.22)
				vtw.chain().tween_callback(func():
					if is_instance_valid(root):
						root.queue_free()
					if on_done.is_valid():
						on_done.call()
				)
			else:
				if is_instance_valid(root):
					root.queue_free()
				if on_done.is_valid():
					on_done.call()
		)
	)
