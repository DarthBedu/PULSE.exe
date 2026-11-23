extends GridEnemyBase
class_name NightjarBoss

## Boss NIGHTJAR: Chapter 4 Cloaked Darknet Raptor
var attack_timer: float = 0.0
var attack_interval: float = 2.8
var is_cloaked: bool = false
var cloak_timer: float = 0.0

const RECT_IDLE: Rect2 = Rect2(196, 130, 97, 79)
const RECT_ATK: Rect2 = Rect2(295, 130, 97, 79)

func _ready() -> void:
	enemy_name = "NIGHTJAR"
	hp = 250
	max_hp = 250
	is_boss = true
	reward_tokens = 150
	current_col = 5
	current_row = 1

	if sprite:
		sprite.region_rect = RECT_IDLE
		sprite.modulate = Color(0.4, 0.3, 0.8) # Dark violet shadow
		scale = Vector2(1.15, 1.15)
	update_hp_display()

func _process(delta: float) -> void:
	if is_stunned or not arena:
		return

	cloak_timer += delta
	if cloak_timer >= 4.0:
		cloak_timer = 0.0
		_toggle_cloak()

	attack_timer += delta
	if attack_timer >= attack_interval:
		attack_timer = 0.0
		_dive_attack()

func _toggle_cloak() -> void:
	is_cloaked = !is_cloaked
	if sprite:
		var target_alpha = 0.15 if is_cloaked else 1.0
		var tween = create_tween()
		tween.tween_property(sprite, "modulate:a", target_alpha, 0.3)
	if is_cloaked:
		print("[Nightjar] Cloaked in darknet frequency!")

func _dive_attack() -> void:
	if is_cloaked:
		_toggle_cloak() # Drop cloak to strike

	if sprite:
		sprite.region_rect = RECT_ATK
		sprite.modulate = Color(1.2, 0.4, 1.4)

	# Shift to player's row
	if arena.player_fighter:
		jump_to(arena.player_fighter.current_row, current_col)

	SoundManager.play_confirm()
	get_tree().create_timer(0.4).timeout.connect(func():
		if is_instance_valid(self) and hp > 0 and arena:
			SoundManager.play_charge_shot()
			arena.add_trauma(0.3)
			arena.spawn_enemy_projectile(current_row, current_col, 25)

		get_tree().create_timer(0.3).timeout.connect(func():
			if is_instance_valid(self) and sprite:
				sprite.region_rect = RECT_IDLE
				sprite.modulate = Color(0.4, 0.3, 0.8)
		)
	)

func take_damage(amount: int, is_piercing: bool = false) -> void:
	if is_cloaked and not is_piercing:
		SoundManager.play_hit()
		print("[Nightjar] Attack missed! Cloaked in shadow!")
		return
	if is_cloaked and is_piercing:
		is_cloaked = false
		if sprite:
			sprite.modulate.a = 1.0
		print("[Nightjar] Cloak broken by piercing shot!")

	super.take_damage(amount, is_piercing)
