extends GridEnemyBase
class_name TrojanEnemy

## Trojan.EXE: Disguised virus that shrugs off the first attack, then dashes down the lane
var action_timer: float = 0.0
var action_interval: float = 1.8
var is_disguised: bool = true

const RECT_DRONE: Rect2 = Rect2(0, 224, 94, 52)
const RECT_DRONE_ATK: Rect2 = Rect2(96, 224, 94, 52)

func _ready() -> void:
	enemy_name = "Trojan"
	hp = 50
	max_hp = 50
	reward_tokens = 30
	is_disguised = true

	if sprite:
		sprite.region_rect = RECT_DRONE
		sprite.modulate = Color(0.4, 1.2, 0.8, 0.85) # Disguised hologram glow
	update_hp_display()

func _process(delta: float) -> void:
	if is_stunned:
		return
	if is_disguised:
		# Subtle shimmer
		var sh = sin(Time.get_ticks_msec() * 0.008) * 0.15 + 0.85
		sprite.modulate = Color(0.4 * sh, 1.2 * sh, 0.8 * sh, 0.85)

	action_timer += delta
	if action_timer >= action_interval:
		action_timer = 0.0
		_think()

func _think() -> void:
	var roll = randf()
	if roll < 0.5:
		# Shift lane to align with player
		if arena and arena.player_fighter:
			var target_row = arena.player_fighter.current_row
			jump_to(target_row, current_col)
	else:
		# Lane Dash Attack
		_execute_dash()

func _execute_dash() -> void:
	if sprite:
		sprite.region_rect = RECT_DRONE_ATK

	# Telegraph laser charge
	SoundManager.play_confirm()
	get_tree().create_timer(0.4).timeout.connect(func():
		if is_instance_valid(self) and hp > 0 and arena:
			SoundManager.play_shoot()
			arena.spawn_enemy_projectile(current_row, current_col, 15)

		get_tree().create_timer(0.2).timeout.connect(func():
			if is_instance_valid(self) and sprite:
				sprite.region_rect = RECT_DRONE
		)
	)

func take_damage(amount: int, is_piercing: bool = false) -> void:
	if is_disguised:
		is_disguised = false
		sprite.modulate = Color.WHITE
		SoundManager.play_hit()
		if arena:
			arena.add_trauma(0.3)
		print("[Trojan] Disguise shattered! True virus exposed!")
		return # Disguise absorbs the first hit completely

	super.take_damage(amount, is_piercing)
