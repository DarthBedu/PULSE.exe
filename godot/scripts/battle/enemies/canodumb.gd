extends GridEnemyBase
class_name CanodumbEnemy

## Canodumb: Fixed turret that tracks player's row and fires high-speed cannon blasts
var attack_cooldown: float = 2.4
var cooldown_timer: float = 1.0
var is_aiming: bool = false

const RECT_IDLE: Rect2 = Rect2(394, 130, 103, 70)
const RECT_FIRE: Rect2 = Rect2(499, 130, 103, 70)

func _ready() -> void:
	enemy_name = "Turret Pod"
	hp = 70
	max_hp = 70
	reward_tokens = 30
	current_col = 5 # Locked to rear column
	if sprite:
		sprite.region_rect = RECT_IDLE
	update_hp_display()

func _process(delta: float) -> void:
	if is_stunned or not arena or is_aiming:
		return

	# Track player's row
	if arena.player_fighter:
		var target_row = arena.player_fighter.current_row
		if target_row != current_row:
			jump_to(target_row, current_col, 0.2)

	cooldown_timer -= delta
	if cooldown_timer <= 0.0:
		cooldown_timer = attack_cooldown
		_fire_cannon()

func _fire_cannon() -> void:
	is_aiming = true
	if sprite:
		sprite.region_rect = RECT_FIRE

	# Flash warning on enemy sprite
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(2.0, 1.5, 0.4), 0.2)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)

	# 0.7s telegraph lock-on
	get_tree().create_timer(0.7).timeout.connect(func():
		if is_instance_valid(self) and hp > 0 and arena:
			# Check if player is still in the same row
			if arena.player_fighter and arena.player_fighter.current_row == current_row:
				arena.player_fighter.take_damage(25)

		# Reset to idle
		get_tree().create_timer(0.3).timeout.connect(func():
			if is_instance_valid(self):
				is_aiming = false
				if sprite:
					sprite.region_rect = RECT_IDLE
		)
	)
