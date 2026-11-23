extends GridEnemyBase
class_name LacunaBoss

## Boss LACUNA: Void Singularity Entity from Chapter 1 (First Contact)
signal boss_retreated

var attack_timer: float = 0.0
var attack_interval: float = 3.2
var has_retreated: bool = false
var is_charging_void: bool = false

const RECT_IDLE: Rect2 = Rect2(512, 384, 128, 128)
const RECT_ATK: Rect2 = Rect2(642, 384, 128, 128)

func _ready() -> void:
	enemy_name = "LACUNA"
	hp = 300
	max_hp = 300
	is_boss = true
	reward_tokens = 150
	current_col = 5
	current_row = 1
	if sprite:
		sprite.region_rect = RECT_IDLE
		scale = Vector2(1.2, 1.2)
	update_hp_display()

func _process(delta: float) -> void:
	if is_stunned or not arena or has_retreated or is_charging_void:
		return

	# Idle floating bob
	if sprite:
		sprite.position.y = sin(Time.get_ticks_msec() * 0.004) * 6.0

	attack_timer += delta
	if attack_timer >= attack_interval:
		attack_timer = 0.0
		_choose_boss_action()

func _choose_boss_action() -> void:
	var roll = randf()
	if roll < 0.5:
		_unleash_void_beam()
	else:
		_activate_singularity_pull()

func _unleash_void_beam() -> void:
	is_charging_void = true
	if sprite:
		sprite.region_rect = RECT_ATK
		sprite.modulate = Color(2.0, 0.4, 2.0) # Violet void radiance

	# Target current player row + 1 adjacent row
	var target_row = arena.player_fighter.current_row if arena.player_fighter else 1

	get_tree().create_timer(0.8).timeout.connect(func():
		if is_instance_valid(self) and hp > 0 and arena and not has_retreated:
			# Void strike
			if arena.player_fighter and arena.player_fighter.current_row == target_row:
				arena.player_fighter.take_damage(30)

		# Recover
		get_tree().create_timer(0.4).timeout.connect(func():
			if is_instance_valid(self) and not has_retreated:
				is_charging_void = false
				if sprite:
					sprite.region_rect = RECT_IDLE
					sprite.modulate = Color.WHITE
		)
	)

func _activate_singularity_pull() -> void:
	# Singularity Pull: Pulls player forward 1 column
	if sprite:
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", Color(0.2, 1.5, 2.0), 0.3)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)

	get_tree().create_timer(0.5).timeout.connect(func():
		if arena and arena.player_fighter and not has_retreated:
			var p = arena.player_fighter
			if p.current_col < Global.PLAYER_MAX_COL:
				p.try_move(p.current_row, p.current_col + 1)
	)

func take_damage(amount: int, is_piercing: bool = false) -> void:
	if has_retreated or is_invulnerable:
		return

	hp = maxi(0, hp - amount)
	update_hp_display()
	hp_changed.emit(hp, max_hp)
	flash_hurt()

	# Chapter 1 Story Canon: At 50% HP (<= 150), LACUNA retreats!
	if hp <= 150 and not has_retreated:
		_trigger_story_retreat()

func _trigger_story_retreat() -> void:
	has_retreated = true
	is_invulnerable = true
	print("[Boss] LACUNA Singularity breached! Retreat sequence initiated.")

	# Singularity collapse animation
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2(0.05, 2.5), 0.4)
	tween.tween_property(sprite, "scale", Vector2.ZERO, 0.2)
	tween.finished.connect(func():
		boss_retreated.emit()
		Global.award_tokens(reward_tokens, "Chapter 1 Contact: LACUNA Retreated")
		if arena and arena.active_enemies.has(self):
			arena.active_enemies.erase(self)
		queue_free()
	)
