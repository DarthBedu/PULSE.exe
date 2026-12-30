extends RefCounted
class_name HudTutorialDirector

## In-battle guided basic/chip/tile/elemental tutorial director extracted from BattleHUD.

var _hud: Control = null

func _init(hud: Control = null) -> void:
	_hud = hud

func _set_tut_paused(paused: bool) -> void:
	if paused:
		_hud.clear_active_touches()
	if _hud.arena_3d:
		_hud.arena_3d.set_paused(paused)
	_hud.get_tree().paused = paused

func _cancel_guided_tutorial(unpause_tree: bool = true) -> void:
	var was_active: bool = (_hud._tut_mode != "" or (_hud._tut_overlay != null and _hud._tut_overlay.visible))
	_hud._tut_run_gen += 1
	_hud._tut_mode = ""
	_hud._tut_waiting_order_drawer = false
	_hud._tut_wait_phase = ""
	if _hud._tut_overlay:
		_hud._tut_overlay.cancel()
	if unpause_tree and was_active:
		_hud.get_tree().paused = false
	if _hud.arena_3d:
		if unpause_tree and was_active:
			_hud.arena_3d.set_paused(false)
		if _hud.arena_3d.has_method("clear_tutorial_tile"):
			_hud.arena_3d.clear_tutorial_tile()
		if _hud.arena_3d.has_method("set_tutorial_keep_alive"):
			_hud.arena_3d.set_tutorial_keep_alive(false)

func is_chip_tutorial_waiting_drawer() -> bool:
	return _hud._tut_waiting_order_drawer

func notify_order_drawer_closed() -> void:
	if not _hud._tut_waiting_order_drawer:
		return
	_hud._tut_waiting_order_drawer = false
	if _hud._tut_mode == "chip":
		_show_chip_tut_step_2(_hud._tut_run_gen)

func _on_arena_intro_finished() -> void:
	if _hud._tut_mode != "":
		_begin_guided_tutorial(_hud._tut_run_gen)

func _begin_guided_tutorial(gen: int) -> void:
	if gen != _hud._tut_run_gen or not _hud.visible or not _hud.arena_3d or not _hud.arena_3d.is_battle_active:
		return
	if _hud._tut_mode == "basic":
		_show_basic_tut_step_1(gen)
	elif _hud._tut_mode == "chip":
		_show_chip_tut_step_1(gen)
	elif _hud._tut_mode == "tile":
		_show_tile_tut_step_1(gen)
	elif _hud._tut_mode == "element":
		_show_element_tut_step_1(gen)

func _ctrl_local_rect(c: Control) -> Rect2:
	if c == null or not is_instance_valid(c):
		return Rect2()
	return Rect2(c.global_position - _hud.global_position, c.size)

func _show_tile_tut_step_1(gen: int) -> void:
	if _hud._tut_overlay == null:
		return
	if _hud.arena_3d:
		_hud.arena_3d.set_paused(true)
	var r := _tile_local_rect(1, 1)
	if r.size.x < 10.0:
		r = Rect2(Vector2(180, 320), Vector2(110, 80))
	_hud._tut_overlay.show_step({
		"id": "tile_tut_bonus",
		"step_index": 1,
		"step_total": 2,
		"title": "BONUS TILES",
		"lines": [
			{"speaker": "iris", "text": "Look at the glowing gold OVERCLOCK tile! Bonus tiles (like Heal, Overclock, High Ground, and Cover) buff your damage, defense, or restore HP while standing on them."}
		],
		"target_rect": r,
		"pointer_label": "BONUS TILE",
		"accent": Color(1.0, 0.85, 0.22)
	})
	var tapped_id: String = await _hud._tut_overlay.step_target_tapped
	if gen != _hud._tut_run_gen or tapped_id != "tile_tut_bonus":
		return
	_hud._tut_overlay.hide_overlay()
	_show_tile_tut_step_2(gen)

func _show_tile_tut_step_2(gen: int) -> void:
	if _hud._tut_overlay == null:
		return
	var r := _tile_local_rect(2, 0)
	if r.size.x < 10.0:
		r = Rect2(Vector2(80, 340), Vector2(110, 80))
	_hud._tut_overlay.show_step({
		"id": "tile_tut_hazard",
		"step_index": 2,
		"step_total": 2,
		"title": "HAZARD TILES",
		"lines": [
			{"speaker": "iris", "text": "Watch out for red SPIKE and LAVA panels! Hazard tiles damage you or crack beneath your feet. Tap to open the swipeable Tile Guide for all 9 tiles!"}
		],
		"target_rect": r,
		"pointer_label": "OPEN TILE GUIDE",
		"accent": Color(1.0, 0.35, 0.35)
	})
	var tapped_id: String = await _hud._tut_overlay.step_target_tapped
	if gen != _hud._tut_run_gen or tapped_id != "tile_tut_hazard":
		return
	_hud._tut_overlay.hide_overlay()
	if _hud._tile_guide == null or not is_instance_valid(_hud._tile_guide):
		_hud._tile_guide = _hud.TILE_GUIDE_OVERLAY_SCENE.instantiate()
		_hud.add_child(_hud._tile_guide)
	_hud._tile_guide.open(0)
	await _hud._tile_guide.closed
	if gen != _hud._tut_run_gen:
		return
	_hud._tut_mode = ""
	if _hud.arena_3d:
		_hud.arena_3d.set_paused(false)

func _show_element_tut_step_1(gen: int) -> void:
	if _hud._tut_overlay == null:
		return
	if _hud.arena_3d:
		_hud.arena_3d.set_paused(true)
	var r := _tile_local_rect(4, 0)
	if r.size.x < 10.0:
		r = Rect2(Vector2(60, 220), Vector2(120, 96))
	_hud._tut_overlay.show_step({
		"id": "elem_tut_enemy",
		"step_index": 1,
		"step_total": 2,
		"title": "ELEMENTAL MATCHUPS",
		"lines": [
			{"speaker": "iris", "text": "Rootkit is STRIKE-aligned and weak to DISRUPT (1.5× DMG)! Keylogger is DISRUPT-aligned and weak to STRIKE (1.5× DMG). Matching elements cut through armor fast."}
		],
		"target_rect": r,
		"pointer_label": "WEAKNESS 2×",
		"accent": Color(0.80, 0.36, 1.0)
	})
	var tapped_id: String = await _hud._tut_overlay.step_target_tapped
	if gen != _hud._tut_run_gen or tapped_id != "elem_tut_enemy":
		return
	_hud._tut_overlay.hide_overlay()
	_show_element_tut_step_2(gen)

func _show_element_tut_step_2(gen: int) -> void:
	if _hud._tut_overlay == null:
		return
	var target_ctrl: Control = _hud.btn_cast_prompt if (_hud.btn_cast_prompt and _hud.btn_cast_prompt.visible) else _hud.btn_order
	var r := _ctrl_local_rect(target_ctrl)
	if r.size.x < 10.0:
		r = Rect2(Vector2(280, 680), Vector2(150, 90))
	_hud._tut_overlay.show_step({
		"id": "elem_tut_prompt",
		"step_index": 2,
		"step_total": 2,
		"title": "PROMPT ELEMENTS",
		"lines": [
			{"speaker": "iris", "text": "Check each Prompt's element tag! Hitting an enemy's resistance deals only 60% DMG, while hitting its weakness deals 1.5× DMG. Full chart is in AGENT > ELEMENTS."}
		],
		"target_rect": r,
		"pointer_label": "START BATTLE",
		"accent": Color(1.0, 0.85, 0.22)
	})
	var tapped_id: String = await _hud._tut_overlay.step_target_tapped
	if gen != _hud._tut_run_gen or tapped_id != "elem_tut_prompt":
		return
	_hud._tut_overlay.hide_overlay()
	_hud._tut_mode = ""
	if _hud.arena_3d:
		_hud.arena_3d.set_paused(false)

func _tile_local_rect(r: int, c: int) -> Rect2:
	if _hud.arena_3d == null or _hud.vp_cont == null or _hud.subviewport == null:
		return Rect2()
	var vp_r: Rect2 = _hud.arena_3d.get_tile_viewport_rect(r, c)
	if vp_r.size.x <= 0.0:
		return Rect2()
	var ratio := Vector2(_hud.vp_cont.size.x / maxf(1.0, float(_hud.subviewport.size.x)), _hud.vp_cont.size.y / maxf(1.0, float(_hud.subviewport.size.y)))
	var origin: Vector2 = (_hud.vp_cont.global_position - _hud.global_position) + vp_r.position * ratio
	return Rect2(origin, vp_r.size * ratio)

func _tut_agent_line(irene_txt: String, sera_txt: String, rook_txt: String) -> String:
	match Global.get_character_id():
		"sera": return sera_txt
		"rook": return rook_txt
		_: return irene_txt

func _show_basic_tut_step_1(gen: int) -> void:
	if gen != _hud._tut_run_gen or _hud._tut_overlay == null or _hud.arena_3d == null:
		return
	_hud.arena_3d.set_tutorial_keep_alive(true)
	_set_tut_paused(true)
	var e_col: int = _hud.arena_3d.get_first_alive_enemy_col()
	if e_col >= 0 and e_col != _hud.arena_3d.hero_col:
		_hud._tut_move_rc = Vector2i(_hud.arena_3d.hero_row, e_col)
	else:
		_hud._tut_move_rc = Vector2i(_hud.arena_3d.hero_row, 0 if _hud.arena_3d.hero_col > 0 else 1)
	_hud.arena_3d.highlight_tutorial_tile(_hud._tut_move_rc.x, _hud._tut_move_rc.y)
	_hud._tut_overlay.show_step({
		"id": "basic_move",
		"step_index": 1,
		"step_total": 5,
		"title": "MOVEMENT",
		"lines": [
			{"speaker": "agent", "text": _tut_agent_line("Trojan's sitting one lane over. I don't have a clean shot from here.", "Target is off-axis by one lane. Repositioning first.", "Trojan's in the next lane. Need to line up.")},
			{"speaker": "iris", "text": "Your buster fires straight down your lane. Tap a tile to step 1 square at a time — or swipe anywhere on the grid for an instant dodge!"}
		],
		"target_rect": _tile_local_rect(_hud._tut_move_rc.x, _hud._tut_move_rc.y),
		"pointer_label": "TAP TILE",
		"accent": Color(1.0, 0.85, 0.25)
	})

func _show_basic_tut_step_2(gen: int) -> void:
	if gen != _hud._tut_run_gen or _hud._tut_overlay == null or _hud.arena_3d == null:
		return
	_set_tut_paused(true)
	_hud._tut_overlay.show_step({
		"id": "basic_shoot",
		"step_index": 2,
		"step_total": 5,
		"title": "BUSTER",
		"lines": [
			{"speaker": "agent", "text": _tut_agent_line("Lined up clean. Taking the shot.", "Direct line of sight. Testing basic fire.", "Target's right ahead. Opening fire.")},
			{"speaker": "iris", "text": "Now that you're in its lane, HOLD or tap SHOOT for smooth Auto-Fire — no thumb-mashing needed! Every hit damages the virus and fills your Charge gauge."}
		],
		"target_rect": _ctrl_local_rect(_hud.btn_shoot),
		"pointer_label": "TAP SHOOT",
		"accent": Color(0.25, 0.90, 1.0)
	})

func _show_basic_tut_step_3(gen: int) -> void:
	if gen != _hud._tut_run_gen or _hud._tut_overlay == null or _hud.arena_3d == null:
		return
	_set_tut_paused(true)
	_hud._tut_overlay.show_step({
		"id": "basic_guard",
		"step_index": 3,
		"step_total": 5,
		"title": "PERFECT PARRY",
		"lines": [
			{"speaker": "agent", "text": _tut_agent_line("Incoming! It's locked onto my tile!", "Attack telegraph just hit the Perfect Parry core.", "Here it comes — right on my position.")},
			{"speaker": "iris", "text": "That's the Perfect Parry moment! Time is frozen — tap PARRY on GREEN for 0 damage and a counterattack (tapping slightly early still triggers a -50% Grace Block!)."}
		],
		"target_rect": _ctrl_local_rect(_hud.btn_guard),
		"pointer_label": "TAP PARRY",
		"accent": Color(0.28, 1.0, 0.55)
	})

func _sync_shoot_ultimate_visual() -> void:
	var cid: String = Global.get_character_id()
	if _hud._shoot_charge_bar:
		_hud._shoot_charge_bar.visible = true
		_hud._shoot_charge_bar.value = 100.0
		if _hud._shoot_charge_fill:
			_hud._shoot_charge_fill.bg_color = Color(1.0, 0.68, 0.18, 1.0) if cid == "irene" else (Color(0.95, 0.30, 0.42, 1.0) if cid == "sera" else Color(1.0, 0.88, 0.25, 1.0))
	if _hud.btn_shoot:
		_hud.btn_shoot.modulate = Color(1.6, 0.72, 0.86) if cid == "sera" else Color(1.6, 1.35, 0.42)
		if cid == "irene":
			_hud.btn_shoot.text = "★ GUNBLAZED!\nTAP ULTIMATE"
		elif cid == "sera":
			_hud.btn_shoot.text = "★ CHECKMATE!\nTAP ULTIMATE"
		elif cid == "rook":
			_hud.btn_shoot.text = "★ BULWARK!\nTAP ULTIMATE"
		else:
			_hud.btn_shoot.text = "★ FULL SHOT!\nTAP ULTIMATE"

func _show_basic_tut_step_4(gen: int) -> void:
	if gen != _hud._tut_run_gen or _hud._tut_overlay == null or _hud.arena_3d == null or not _hud.arena_3d.is_battle_active:
		return
	_sync_shoot_ultimate_visual()
	_set_tut_paused(true)
	var cid: String = Global.get_character_id()
	var body_txt := "Every hit and parry fills Charge to 100%, unlocking my Ultimate attack. Tap the glowing button to unleash it!"
	var acc := Color(1.0, 0.85, 0.25)
	if cid == "irene":
		body_txt = "That's my cue! Every hit and parry fills Charge to 100%, unlocking GUNBLAZED — an 8-round rapid burst with a 10% chance for 2.25x critical damage. Tap the glowing button and let me light it up!"
		acc = Color(1.0, 0.68, 0.22)
	elif cid == "sera":
		body_txt = "Checkmate time. Hits and parries build Charge to 100%, unlocking CHECKMATE — I drop giant chess pieces onto every virus on the grid at once, dealing +30% to marked targets. Tap the glowing button to execute."
		acc = Color(1.0, 0.35, 0.48)
	elif cid == "rook":
		body_txt = "Full charge. Hits and parries fill Charge to 100% for BULWARK SWEEP — a heavy shield cleave that smashes my target and pierces the tile behind it. Tap the glowing button and I'll swing."
		acc = Color(0.30, 0.92, 0.82)
	_hud._tut_overlay.show_step({
		"id": "basic_ultimate",
		"step_index": 4,
		"step_total": 5,
		"title": "AGENT ULTIMATE",
		"lines": [
			{"speaker": "iris", "text": "Charge just hit 100% — your Ultimate is ready! Go ahead and show them how it works."},
			{"speaker": "agent", "text": body_txt}
		],
		"target_rect": _ctrl_local_rect(_hud.btn_shoot),
		"pointer_label": "TAP ULTIMATE",
		"accent": acc
	})

func _show_basic_tut_step_5(gen: int) -> void:
	if gen != _hud._tut_run_gen or _hud._tut_overlay == null or _hud.arena_3d == null or not _hud.arena_3d.is_battle_active:
		return
	_set_tut_paused(true)
	_hud._tut_overlay.show_step({
		"id": "basic_done",
		"step_index": 5,
		"step_total": 5,
		"title": "READY",
		"lines": [
			{"speaker": "agent", "text": _tut_agent_line("Alright, that's everything. Let's clean this up.", "All systems verified. Finishing the sweep.", "I've got it from here.")},
			{"speaker": "iris", "text": "Controls online. Dodge attacks, parry on green, build Charge for your Ultimate, and finish off that Trojan."}
		],
		"target_rect": Rect2(),
		"confirm_text": "ENGAGE",
		"accent": Color(0.28, 1.0, 0.55)
	})

func _show_chip_tut_step_1(gen: int) -> void:
	if gen != _hud._tut_run_gen or _hud._tut_overlay == null or _hud.arena_3d == null:
		return
	_set_tut_paused(true)
	_hud.arena_3d.compute_pct = maxf(_hud.arena_3d.compute_pct, 100.0)
	_hud._refresh_hand_ui()
	_hud._tut_overlay.show_step({
		"id": "chip_order",
		"step_index": 1,
		"step_total": 3,
		"title": "BATTLE PROMPTS",
		"lines": [
			{"speaker": "agent", "text": _tut_agent_line("This Worm's shell is thicker than the Trojan. Local cache online?", "Standard shots will take too long. Routing Battle Prompts.", "Heavy shell. Time to bring out the cached prompts.")},
			{"speaker": "iris", "text": "Compute fills during combat. Your 10-card Battle Deck recharges FREE every fight — never hoard your Prompts! Tap MY PROMPTS to freeze enemy attacks and pick your next 3."}
		],
		"target_rect": _ctrl_local_rect(_hud.btn_order),
		"pointer_label": "TAP MY PROMPTS",
		"accent": Color(0.25, 0.90, 1.0)
	})

func _show_chip_tut_step_2(gen: int) -> void:
	if gen != _hud._tut_run_gen or _hud._tut_overlay == null or _hud.arena_3d == null:
		return
	_set_tut_paused(true)
	_hud.arena_3d.compute_pct = maxf(_hud.arena_3d.compute_pct, 100.0)
	_hud._refresh_hand_ui()
	_hud._tut_overlay.show_step({
		"id": "chip_cast",
		"step_index": 2,
		"step_total": 3,
		"title": "DEPLOY PROMPT",
		"lines": [
			{"speaker": "agent", "text": _tut_agent_line("Queue locked. First prompt's loaded.", "Sequence set. Ready to execute.", "Prompts slotted. Standing by to fire.")},
			{"speaker": "iris", "text": "Tap here to fire your top queued prompt! When the next card completes a Tag Combo, this button glows gold with ⚡ COMBO! Check your helper inside MY PROMPTS anytime."}
		],
		"target_rect": _ctrl_local_rect(_hud.btn_cast_prompt),
		"pointer_label": "TAP TO CAST",
		"accent": Color(1.0, 0.85, 0.25)
	})

func _show_chip_tut_step_3(gen: int) -> void:
	if gen != _hud._tut_run_gen or _hud._tut_overlay == null or _hud.arena_3d == null:
		return
	_set_tut_paused(true)
	_hud._tut_overlay.show_step({
		"id": "chip_done",
		"step_index": 3,
		"step_total": 3,
		"title": "READY",
		"lines": [
			{"speaker": "agent", "text": _tut_agent_line("Clean hit. I'll clear the rest of it.", "That broke its rhythm. Closing out the core.", "Solid impact. Clearing the sector now.")},
			{"speaker": "iris", "text": "That's the full kit. Mix instant swipes, parries, Battle Prompts, and 100% Ultimates — and remember, every win refunds 100% of your PET HP stake!"}
		],
		"target_rect": Rect2(),
		"confirm_text": "ENGAGE",
		"accent": Color(0.28, 1.0, 0.55)
	})

func _on_guided_tut_tapped(step_id: String) -> void:
	var gen: int = _hud._tut_run_gen
	if _hud._tut_overlay:
		_hud._tut_overlay.hide_overlay()
	if not _hud.arena_3d:
		return
	match step_id:
		"basic_move":
			_hud.arena_3d.clear_tutorial_tile()
			_set_tut_paused(false)
			_hud.arena_3d.move_hero_to(_hud._tut_move_rc.x, _hud._tut_move_rc.y)
			await _hud.get_tree().create_timer(0.38).timeout
			_show_basic_tut_step_2(gen)
		"basic_shoot":
			_set_tut_paused(false)
			_hud._punch_btn(_hud.btn_shoot)
			_hud.arena_3d.start_charging_buster()
			await _hud.get_tree().create_timer(0.06).timeout
			if gen == _hud._tut_run_gen and _hud.arena_3d:
				_hud.arena_3d.release_buster()
			await _hud.get_tree().create_timer(0.45).timeout
			if gen == _hud._tut_run_gen and _hud.arena_3d and _hud.arena_3d.is_battle_active:
				_hud._tut_wait_phase = "wait_parry"
				_on_tutorial_step_changed(2, "INCOMING ATTACK", "Watch the Trojan — wait for the GREEN flash to Parry!")
				_hud.arena_3d.nudge_tutorial_enemy_attack(0.30)
		"basic_guard":
			_set_tut_paused(false)
			_hud._punch_btn(_hud.btn_guard)
			_hud.arena_3d.trigger_guard()
			await _hud.get_tree().create_timer(0.65).timeout
			if gen == _hud._tut_run_gen and _hud.arena_3d and _hud.arena_3d.is_battle_active:
				if _hud.arena_3d.get_charge_pct() >= 1.0:
					_show_basic_tut_step_4(gen)
				else:
					_hud._tut_wait_phase = "wait_ult"
					_on_tutorial_step_changed(3, "BUILD CHARGE", "Perfect Parry! Keep firing at the Trojan until Charge hits 100%!")
		"basic_ultimate":
			_set_tut_paused(false)
			var tut_e_col: int = _hud.arena_3d.get_first_alive_enemy_col()
			if tut_e_col >= 0 and _hud.arena_3d.hero_col != tut_e_col:
				_hud.arena_3d.hero_col = tut_e_col
				_hud.arena_3d._update_hero_position_immediate()
			_hud._punch_btn(_hud.btn_shoot)
			_hud.arena_3d.start_charging_buster()
			await _hud.get_tree().create_timer(0.06).timeout
			if gen == _hud._tut_run_gen and _hud.arena_3d:
				_hud.arena_3d.release_buster()
			var ult_wait := 1.45 if Global.get_character_id() == "sera" else 0.95
			await _hud.get_tree().create_timer(ult_wait).timeout
			_show_basic_tut_step_5(gen)
		"basic_done":
			_hud._tut_mode = ""
			_hud._tut_wait_phase = ""
			_hud.arena_3d.set_tutorial_keep_alive(false)
			_set_tut_paused(false)
		"chip_order":
			_hud._tut_waiting_order_drawer = true
			_hud._punch_btn(_hud.btn_order)
			_hud.clear_active_touches()
			_hud.open_order_drawer_requested.emit()
		"chip_cast":
			_set_tut_paused(false)
			_hud._punch_btn(_hud.btn_cast_prompt)
			_hud._on_slot_cast(0)
			await _hud.get_tree().create_timer(0.65).timeout
			_show_chip_tut_step_3(gen)
		"chip_done":
			_hud._tut_mode = ""
			_set_tut_paused(false)

func _on_tutorial_step_changed(step: int, title: String, instruction: String) -> void:
	if _hud._tut_banner == null:
		return
	if step == 0 or step == 4 or title == "":
		_hud._tut_banner.visible = false
		return
	_hud._tut_banner.visible = true
	_hud._tut_step_lbl.text = title
	_hud._tut_desc_lbl.text = instruction
	var col := Color(1.0, 0.85, 0.25)
	if step == 2:
		col = Color(0.28, 1.0, 0.55)
	elif step == 3:
		col = AgentRoster.get_character(Global.get_character_id()).get("accent", Color(1.0, 0.72, 0.22))
	if _hud._tut_banner_sb:
		_hud._tut_banner_sb.border_color = col
	_hud._tut_step_lbl.add_theme_color_override("font_color", col)
	_hud._tut_banner.pivot_offset = _hud._tut_banner.size * 0.5
	_hud._tut_banner.scale = Vector2(0.94, 0.94)
	var tw := _hud.create_tween()
	tw.tween_property(_hud._tut_banner, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

