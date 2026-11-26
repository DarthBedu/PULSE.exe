extends CharacterBody2D
class_name GridFighter

signal action_performed(action_name: String)
signal charge_level_changed(percent: float)
signal chip_used(chip_name: String)
signal combo_triggered(combo_title: String, combo_color: Color)
signal fighter_moved
signal fighter_damaged(amount: int)

var arena = null
var current_row: int = 1
var current_col: int = 1

var is_moving: bool = false
var is_acting: bool = false

# Buster & Charge Shot System
var is_charging: bool = false
var charge_time: float = 0.0
const FULL_CHARGE_DURATION: float = 1.3
var shoot_cooldown: float = 0.0

# Performance Tracking for Buster Rank
var moves_count: int = 0
var damage_taken_in_wave: int = 0
var is_invulnerable: bool = false

# Tactical Combo Engine (Phase 2 PTAG)
var last_chip_tag: String = ""
var last_chip_time: float = 0.0

func reset_wave_stats() -> void:
	moves_count = 0
	damage_taken_in_wave = 0
	last_chip_tag = ""
	last_chip_time = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim_player: AnimationPlayer = $AnimationPlayer

const MOVE_DURATION: float = 0.07

func setup(p_arena, row: int, col: int) -> void:
	arena = p_arena
	current_row = row
	current_col = col
	global_position = arena.grid_to_world(current_row, current_col)

func play_materialize_effect() -> void:
	visible = true
	if sprite:
		sprite.scale = Vector2(0.05, 1.8)
		sprite.modulate = Color(2.5, 3.0, 3.5, 1.0)
		var tween = create_tween().set_parallel(true)
		tween.tween_property(sprite, "scale", Vector2(0.65, 0.65), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.28)
	SoundManager.play_confirm()

func play_dematerialize_effect(on_done: Callable = Callable()) -> void:
	if sprite:
		var tween = create_tween().set_parallel(true)
		tween.tween_property(sprite, "scale", Vector2(0.05, 2.2), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(sprite, "modulate", Color(2.0, 2.5, 3.0, 0.0), 0.2)
		await tween.finished
		visible = false
	if on_done.is_valid():
		on_done.call()

func _process(delta: float) -> void:
	if shoot_cooldown > 0:
		shoot_cooldown -= delta

	# Process Charge Shot build-up
	if is_charging:
		charge_time += delta
		var pct = clampf(charge_time / FULL_CHARGE_DURATION, 0.0, 1.0)
		charge_level_changed.emit(pct)

		if pct >= 1.0:
			# Fully charged: high-frequency cyber cyan & purple flash
			var flash = sin(Time.get_ticks_msec() * 0.02) * 0.5 + 0.5
			sprite.modulate = Color(1.2, 0.4 + flash * 0.6, 1.4)
		elif pct >= 0.5:
			# Half charge: amber glow
			sprite.modulate = Color(1.3, 1.1, 0.4)
		else:
			sprite.modulate = Color.WHITE

	# Input handling
	_handle_input()

func _handle_input() -> void:
	# Shoot / Charge Shot button press & release
	if Input.is_action_just_pressed("battle_shoot") and not is_acting:
		is_charging = true
		charge_time = 0.0

	if Input.is_action_just_released("battle_shoot") and is_charging:
		_release_shot()

	if is_moving or is_acting:
		return

	# Grid Navigation
	if Input.is_action_just_pressed("ui_up"):
		try_move(current_row - 1, current_col)
	elif Input.is_action_just_pressed("ui_down"):
		try_move(current_row + 1, current_col)
	elif Input.is_action_just_pressed("ui_left"):
		try_move(current_row, current_col - 1)
	elif Input.is_action_just_pressed("ui_right"):
		try_move(current_row, current_col + 1)
	elif Input.is_action_just_pressed("battle_chip"):
		use_active_chip()

func step_towards(target_row: int, target_col: int) -> void:
	if is_moving or is_acting:
		return
	if target_col > current_col:
		try_move(current_row, current_col + 1)
	elif target_col < current_col:
		try_move(current_row, current_col - 1)
	elif target_row > current_row:
		try_move(current_row + 1, current_col)
	elif target_row < current_row:
		try_move(current_row - 1, current_col)

func try_move(target_row: int, target_col: int) -> void:
	if not arena.is_tile_walkable(target_row, target_col, true):
		return

	var old_panel = arena.get_panel(current_row, current_col)
	current_row = target_row
	current_col = target_col
	var new_panel = arena.get_panel(current_row, current_col)

	is_moving = true
	if old_panel:
		old_panel.step_off()
	if new_panel:
		new_panel.step_on()

	var target_pos = arena.grid_to_world(current_row, current_col)
	moves_count += 1
	fighter_moved.emit()
	var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "global_position", target_pos, MOVE_DURATION)
	tween.finished.connect(func(): is_moving = false)

func _release_shot() -> void:
	is_charging = false
	sprite.modulate = Color.WHITE
	charge_level_changed.emit(0.0)

	if shoot_cooldown > 0:
		return

	if charge_time >= FULL_CHARGE_DURATION:
		# Unleash high-power Charge Shot
		_fire_charge_shot()
	else:
		# Rapid standard Pulse Shot
		_fire_pulse_shot()

func _fire_pulse_shot() -> void:
	shoot_cooldown = 0.16
	is_acting = true

	if anim_player.has_animation("shoot"):
		anim_player.play("shoot")

	SoundManager.play_shoot()
	var pulse_dmg = Global.buster_power
	arena.spawn_buster_shot(current_row, current_col, pulse_dmg, false)
	action_performed.emit("buster")

	get_tree().create_timer(0.14).timeout.connect(func():
		is_acting = false
		if anim_player.has_animation("idle"):
			anim_player.play("idle")
	)

func _fire_charge_shot() -> void:
	shoot_cooldown = 0.35
	is_acting = true

	if anim_player.has_animation("shoot"):
		anim_player.play("shoot")

	SoundManager.play_charge_shot()
	if arena:
		arena.add_trauma(0.25)

	# 5x damage piercing blast
	var charged_dmg = Global.buster_power * 5
	arena.spawn_buster_shot(current_row, current_col, charged_dmg, true)
	action_performed.emit("charge_shot")

	get_tree().create_timer(0.25).timeout.connect(func():
		is_acting = false
		if anim_player.has_animation("idle"):
			anim_player.play("idle")
	)

func use_active_chip() -> void:
	if Global.active_loadout.is_empty():
		return

	var chip = Global.active_loadout.pop_front()
	is_acting = true
	var chip_tag = chip.get("tag", Global.get_chip_tag(chip.name))
	var effective_dmg = int(chip.get("dmg", 0))

	# Tactical Combo Detection
	var now = Time.get_ticks_msec() / 1000.0
	if now - last_chip_time <= 6.0 and not last_chip_tag.is_empty():
		if last_chip_tag == "Boost":
			effective_dmg = int(effective_dmg * 1.5)
			combo_triggered.emit("⚡ COMBO: BOOST (+50% POWER!)", Color(1.0, 0.85, 0.2))
			SoundManager.play_confirm()
		elif last_chip_tag == "Disrupt" and chip_tag == "Strike":
			effective_dmg = int(effective_dmg * 1.3)
			combo_triggered.emit("⚡ COMBO: DISRUPT > STRIKE (+30% DMG & STUN!)", Color(0.2, 0.9, 1.0))
			SoundManager.play_confirm()
			if arena:
				for e in arena.active_enemies:
					if is_instance_valid(e) and e.has_method("apply_stun"):
						e.apply_stun(1.5)
		elif last_chip_tag == "Guard" and chip_tag == "Patch":
			effective_dmg = int(effective_dmg * 1.25)
			combo_triggered.emit("⚡ COMBO: GUARD > PATCH (+25% HEAL!)", Color(0.3, 1.0, 0.5))
			SoundManager.play_confirm()
		elif last_chip_tag != chip_tag:
			combo_triggered.emit("⚡ COMBO: TAG MIX (+COMPUTE BOOST!)", Color(1.0, 0.6, 0.9))
			SoundManager.play_confirm()
			var main = get_tree().root.find_child("Main", true, false)
			if main and "compute_progress" in main:
				main.compute_progress = minf(1.0, main.compute_progress + 0.25)

	last_chip_tag = chip_tag
	last_chip_time = now

	print("[Fighter] Using Battle Chip: %s [%s] (Effective: %d)" % [chip.name, chip_tag, effective_dmg])

	match chip.type:
		"pa_giga_cannon":
			_execute_pa_giga_cannon(chip, effective_dmg)
		"pa_life_sword":
			_execute_pa_life_sword(chip, effective_dmg)
		"pa_hyper_spread":
			_execute_pa_hyper_spread(chip, effective_dmg)
		"pa_body_guard":
			_execute_pa_body_guard(chip, effective_dmg)
		"sword":
			SoundManager.play_sword()
			if arena:
				arena.add_trauma(0.35)
				arena.hit_stop(0.05)
			if anim_player.has_animation("sword"):
				anim_player.play("sword")
			var target_enemy = arena.get_enemy_at(current_row, current_col + 1)
			if target_enemy:
				target_enemy.take_damage(effective_dmg)
		"heal":
			SoundManager.play_confirm()
			Global.heal_hp(effective_dmg)
		"grab":
			SoundManager.play_confirm()
			arena.steal_front_enemy_column()
		_:
			SoundManager.play_shoot()
			arena.spawn_buster_shot(current_row, current_col, effective_dmg, false)

	chip_used.emit(chip.name)
	action_performed.emit("chip_" + chip.name)

	get_tree().create_timer(0.3).timeout.connect(func():
		is_acting = false
		if anim_player.has_animation("idle"):
			anim_player.play("idle")
	)

func _execute_pa_giga_cannon(chip: Dictionary, dmg: int) -> void:
	SoundManager.play_advance()
	combo_triggered.emit("⚡ SUPER COMBO: GIGA CANNON (%d DMG)!" % dmg, Color(1.0, 0.85, 0.2))
	if arena:
		arena.add_trauma(0.75)
		arena.hit_stop(0.12)
		for c in range(Global.GRID_COLS):
			var p = arena.get_panel(current_row, c)
			if p:
				p.crack()
			var enemy = arena.get_enemy_at(current_row, c)
			if enemy:
				enemy.take_damage(dmg, true)
		arena.spawn_buster_shot(current_row, current_col, dmg, true)

func _execute_pa_life_sword(chip: Dictionary, dmg: int) -> void:
	SoundManager.play_advance()
	SoundManager.play_sword()
	combo_triggered.emit("⚡ SUPER COMBO: GRAND BLADE (%d DMG)!" % dmg, Color(0.2, 0.95, 0.95))
	if arena:
		arena.add_trauma(0.65)
		arena.hit_stop(0.1)
		for r in range(Global.GRID_ROWS):
			for dc in [1, 2]:
				var target_col = current_col + dc
				if target_col < Global.GRID_COLS:
					var p = arena.get_panel(r, target_col)
					if p:
						p.crack()
					var enemy = arena.get_enemy_at(r, target_col)
					if enemy:
						enemy.take_damage(dmg, true)

func _execute_pa_hyper_spread(chip: Dictionary, dmg: int) -> void:
	SoundManager.play_advance()
	SoundManager.play_shoot()
	combo_triggered.emit("⚡ SUPER COMBO: HYPER SPREAD (%d DMG)!" % dmg, Color(1.0, 0.4, 0.7))
	if arena:
		arena.add_trauma(0.6)
		arena.hit_stop(0.08)
		for e in arena.active_enemies:
			if is_instance_valid(e) and e.hp > 0:
				e.take_damage(dmg, true)
		for r in range(Global.GRID_ROWS):
			for c in range(Global.ENEMY_MIN_COL, Global.GRID_COLS):
				var p = arena.get_panel(r, c)
				if p and randf() < 0.5:
					p.crack()

func _execute_pa_body_guard(chip: Dictionary, dmg: int) -> void:
	SoundManager.play_advance()
	combo_triggered.emit("⚡ SUPER COMBO: FULL REBOOT (FULL HEAL + SHIELD + 8 STRIKES)!", Color(0.4, 1.0, 0.6))
	Global.heal_hp(Global.max_hp)
	is_invulnerable = true
	sprite.modulate = Color(1.5, 1.5, 0.6)
	get_tree().create_timer(5.0).timeout.connect(func():
		is_invulnerable = false
		if is_instance_valid(self):
			sprite.modulate = Color.WHITE
	)
	if arena:
		arena.add_trauma(0.5)
		var strike_dmg = int(dmg / 8)
		for i in range(8):
			get_tree().create_timer(0.08 * i).timeout.connect(func():
				if not is_instance_valid(self) or not arena:
					return
				SoundManager.play_hit()
				for e in arena.active_enemies:
					if is_instance_valid(e) and e.hp > 0:
						e.take_damage(strike_dmg)
						break
			)

func take_damage(amount: int) -> void:
	if is_invulnerable:
		SoundManager.play_confirm()
		print("[Fighter] Attack absorbed by Full Reboot shield!")
		return

	var dbg = get_tree().root.find_child("DebugOverlay", true, false)
	if dbg and dbg.is_godmode:
		return

	damage_taken_in_wave += amount
	fighter_damaged.emit(amount)
	Global.take_damage(amount)
	SoundManager.play_hit()
	if arena:
		arena.add_trauma(0.4)
		arena.hit_stop(0.05)
	is_charging = false
	sprite.modulate = Color.WHITE
	charge_level_changed.emit(0.0)

	if anim_player.has_animation("hurt"):
		anim_player.play("hurt")
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1, 0.2, 0.2), 0.05)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)
