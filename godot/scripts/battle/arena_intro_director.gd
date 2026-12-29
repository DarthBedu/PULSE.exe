extends RefCounted
class_name ArenaIntroDirector

## Battle intro fly-over camera, enemy intro cards, and skip logic extracted from TensorArena25D.

var _arena: Node3D = null

func _init(arena: Node3D = null) -> void:
	_arena = arena

func _cam_look_rot(from: Vector3, target: Vector3) -> Vector3:
	var d: Vector3 = target - from
	var pitch: float = rad_to_deg(atan2(d.y, sqrt(d.x * d.x + d.z * d.z)))
	var yaw: float = rad_to_deg(atan2(-d.x, -d.z))
	return Vector3(pitch, yaw, 0.0)

func _apply_intro_camera() -> void:
	if not is_instance_valid(_arena.camera):
		return
	_arena.camera.position = _arena._intro_pos
	_arena.camera.rotation_degrees = _arena._intro_rot
	_arena.camera.fov = _arena._intro_fov

func _kill_intro_tween() -> void:
	if _arena._intro_tween and _arena._intro_tween.is_valid():
		_arena._intro_tween.kill()
	_arena._intro_tween = null

func _intro_fly(to_pos: Vector3, look_at_pt: Vector3, fov_to: float, dur: float) -> void:
	_kill_intro_tween()
	_arena._intro_tween = _arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
	_arena._intro_tween.tween_property(_arena, "_intro_pos", to_pos, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_arena._intro_tween.tween_property(_arena, "_intro_rot", _cam_look_rot(to_pos, look_at_pt), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_arena._intro_tween.tween_property(_arena, "_intro_fov", fov_to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _is_alive(expected_gen: int = -1) -> bool:
	if _arena == null or not is_instance_valid(_arena) or not _arena.is_inside_tree():
		return false
	if expected_gen >= 0 and int(_arena._battle_gen) != expected_gen:
		return false
	return true

func _intro_wait(sec: float, expected_gen: int = -1) -> void:
	var t: float = 0.0
	while t < sec and _is_alive(expected_gen) and _arena.intro_active and not _arena._intro_skip_requested:
		var tree := _arena.get_tree()
		if tree == null:
			return
		await tree.process_frame
		if not _is_alive(expected_gen):
			return
		t += _arena.get_process_delta_time() / maxf(Engine.time_scale, 0.05)

func _intro_label(txt: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", maxi(2, size / 6))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _intro_show_card(title: String, accent: Color, rows_arr: Array) -> void:
	_intro_hide_card()
	var card := PanelContainer.new()
	card.set_meta("tk_skip", true)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.10, 0.88)
	sb.border_color = accent
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.anchor_left = 0.05
	card.anchor_right = 0.95
	card.anchor_top = 0.50
	card.anchor_bottom = 0.50
	card.grow_vertical = Control.GROW_DIRECTION_END
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)
	vb.add_child(_intro_label(title, 38, accent))
	for r in rows_arr:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var k := _intro_label(str(r[0]), 22, Color(0.62, 0.72, 0.85))
		k.custom_minimum_size = Vector2(130, 0)
		var v := _intro_label(str(r[1]), 24, Color(1, 1, 1))
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(k)
		row.add_child(v)
		vb.add_child(row)
	_arena._intro_layer.add_child(card)
	_arena._intro_card = card
	card.modulate.a = 0.0
	card.scale = Vector2.ONE
	var tw := _arena.create_tween().set_ignore_time_scale(true)
	tw.tween_property(card, "modulate:a", 1.0, 0.25)

func _intro_hide_card() -> void:
	if is_instance_valid(_arena._intro_card):
		_arena._intro_card.queue_free()
	_arena._intro_card = null

func _enemy_ability_lines(e: Dictionary) -> String:
	return EnemyManager.get_ability_lines(e)

func skip_intro() -> void:
	if _arena.intro_active:
		_arena._intro_skip_requested = true

func play_intro() -> void:
	var gen: int = _arena._battle_gen
	_arena._intro_skip_requested = false
	Engine.time_scale = 1.0
	if not is_instance_valid(_arena._intro_layer):
		_arena._intro_layer = CanvasLayer.new()
		_arena._intro_layer.layer = 5
		_arena.add_child(_arena._intro_layer)
		var catcher := Control.new()
		catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
		catcher.mouse_filter = Control.MOUSE_FILTER_STOP
		catcher.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed):
				skip_intro())
		_arena._intro_layer.add_child(catcher)
		catcher.set_meta("intro_catcher", true)
	_arena._intro_layer.visible = true
	var hint := _intro_label("TAP TO SKIP", 22, Color(1, 1, 1, 0.9))
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint.offset_top = 14.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arena._intro_layer.add_child(hint)
	# 1) elevated overview of the whole battlefield (framed cleanly with upright hero billboards)
	_arena._intro_pos = Vector3(0.0, 11.5, 11.2)
	_arena._intro_rot = _cam_look_rot(_arena._intro_pos, Vector3(0.0, 0.2, -0.8))
	_arena._intro_fov = 64.0
	_apply_intro_camera()
	var intro_banner := _intro_label("BATTLEFIELD", 44, Color(0.3, 0.9, 1.0))
	intro_banner.autowrap_mode = TextServer.AUTOWRAP_OFF
	intro_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	intro_banner.offset_top = 70.0
	intro_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arena._intro_layer.add_child(intro_banner)
	await _intro_wait(1.0, gen)
	if not _is_alive(gen): return
	intro_banner.queue_free()
	# 2) pan down to the hero — show front side so the player sees the agent's face clearly
	if not _arena._intro_skip_requested:
		_arena._show_intro_front_agent(true)
		var hero_w: Vector3 = _arena.grid_to_world_3d(_arena.hero_row, _arena.hero_col)
		var hero_cam: Vector3 = hero_w + Vector3(0.0, 1.65, 5.4)
		_intro_fly(hero_cam, hero_w + Vector3(0.0, 0.85, 0.0), 62.0, 1.5)
		await _intro_wait(1.4, gen)
		if not _is_alive(gen): return
		var atk_line: String = ("Quickshot 4-burst | Gunblazed 8-burst" if _arena._is_irene() else ("Tactical Mark (+20%) | Checkmate! (All-Board)" if _arena._is_sera() else (Global.get_agent_attack_summary() if Global.has_method("get_agent_attack_summary") else ("%d / %d" % [4 + _arena._buster_tier() * 2, 48 + _arena._buster_tier() * 5]))))
		if _arena._is_rook():
			atk_line = "Anchor Shot | Bulwark Sweep"
		_intro_show_card(Global.shown_agent_name(), Color(0.3, 0.9, 1.0), [
			["HEALTH", "%d / %d" % [Global.hp, ModService.get_battle_max_hp()]],
			["ATTACK", atk_line],
			["ARMOR", "0  (use GUARD to block)"],
		])
		await _intro_wait(2.6, gen)
		if not _is_alive(gen): return
		_intro_hide_card()
		_arena._show_intro_front_agent(false)
	# 3) pan to each enemy (centered + pulled back so portrait viewports never clip)
	var seen: Dictionary = {}
	var shown: int = 0
	for e in _arena.enemies:
		if not _is_alive(gen) or not _arena.intro_active or _arena._intro_skip_requested: break
		if shown >= 3: break
		var eid: String = str(e.get("id", ""))
		if seen.has(eid): continue
		seen[eid] = true
		shown += 1
		var spr: Node3D = e.get("sprite", null) as Node3D
		var ep: Vector3 = spr.position if is_instance_valid(spr) else _arena.grid_to_world_3d(int(e["row"]), int(e["col"]))
		var ecam: Vector3 = ep + Vector3(clampf(-ep.x * 0.15, -0.4, 0.4), 1.85, 5.6)
		_intro_fly(ecam, ep + Vector3(0.0, 0.85, 0.0), 62.0, 1.3)
		await _intro_wait(1.1, gen)
		if not _is_alive(gen): return
		var armor_txt: String = "ARMORED (takes half damage until broken)" if bool(e.get("armor", false)) else "0"
		var weak_txt: String = str(e.get("weak_badge", ""))
		if weak_txt.strip_edges() == "":
			weak_txt = "none"
		_intro_show_card(str(e.get("name", "Virus")).to_upper(), Color(1.0, 0.35, 0.45), [
			["HEALTH", "%d" % int(e["max_hp"])],
			["ARMOR", armor_txt],
			["ATTACK", "%d" % int(e.get("dmg", 10))],
			["ABILITIES", _enemy_ability_lines(e)],
			["WEAKNESS", weak_txt],
		])
		await _intro_wait(3.2, gen)
		if not _is_alive(gen): return
		_intro_hide_card()
	# 4) move behind the hero, normal gameplay view
	_arena._show_intro_front_agent(false)
	_intro_hide_card()
	hint.queue_free()
	var end_target: Vector3 = _arena._get_hero_camera_target()
	var end_rot: Vector3 = _arena.initial_cam_rot
	_kill_intro_tween()
	_arena._intro_tween = _arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
	var fly_t: float = 0.5 if _arena._intro_skip_requested else 1.4
	_arena._intro_tween.tween_property(_arena, "_intro_pos", end_target, fly_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_arena._intro_tween.tween_property(_arena, "_intro_rot", end_rot, fly_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_arena._intro_tween.tween_property(_arena, "_intro_fov", _arena._eff_camera_fov, fly_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var tree_fly := _arena.get_tree()
	if tree_fly == null: return
	await tree_fly.create_timer(fly_t + 0.05, true, false, true).timeout
	if not _is_alive(gen): return
	# 5) READY! START!
	await _intro_callout("READY!", Color(1.0, 0.85, 0.2), 0.9, gen)
	if not _is_alive(gen): return
	await _intro_callout("START!", Color(0.3, 1.0, 0.5), 0.6, gen)
	if not _is_alive(gen): return
	_end_intro()

func _intro_callout(txt: String, col: Color, hold: float, expected_gen: int = -1) -> void:
	if not _is_alive(expected_gen) or not is_instance_valid(_arena._intro_layer):
		return
	var l := _intro_label(txt, 110, col)
	l.add_theme_font_override("font", Global.font_display)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.pivot_offset = _arena.get_viewport().get_visible_rect().size * 0.5
	l.scale = Vector2(2.2, 2.2)
	l.modulate.a = 0.0
	_arena._intro_layer.add_child(l)
	SoundManager.play_confirm()
	var tw := _arena.create_tween().set_parallel(true).set_ignore_time_scale(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	var tree_c := _arena.get_tree()
	if tree_c == null:
		if is_instance_valid(l):
			l.queue_free()
		return
	await tree_c.create_timer(hold, true, false, true).timeout
	if is_instance_valid(l):
		l.queue_free()

func _end_intro() -> void:
	if not _is_alive() or not _arena.intro_active:
		return
	_kill_intro_tween()
	_arena.intro_active = false
	_arena._show_intro_front_agent(false)
	_intro_hide_card()
	if is_instance_valid(_arena._intro_layer):
		for ch in _arena._intro_layer.get_children():
			if not ch.has_meta("intro_catcher"):
				ch.queue_free()
		_arena._intro_layer.visible = false
	_arena.base_cam_pos = _arena._get_hero_camera_target()
	_arena.base_cam_rot = _arena.initial_cam_rot
	if is_instance_valid(_arena.camera):
		_arena.camera.fov = _arena._eff_camera_fov
	_arena.update_camera_framing()
	Engine.time_scale = _arena.base_time_scale()
	_arena.intro_finished.emit()

