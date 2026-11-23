extends GridEnemyBase
class_name UndoneBoss

## Final Boss UNDONE: Physical Manifestation of the Unfinished Backlog
var attack_timer: float = 0.0
var attack_interval: float = 2.6
var is_channeling: bool = false

const RECT_IDLE: Rect2 = Rect2(0, 0, 169, 128)
const RECT_ATK: Rect2 = Rect2(171, 0, 169, 128)

func _ready() -> void:
	enemy_name = "UNDONE"
	hp = 400
	max_hp = 400
	is_boss = true
	reward_tokens = 300
	current_col = 4
	current_row = 1

	if sprite:
		sprite.region_rect = RECT_IDLE
		scale = Vector2(1.3, 1.3)
	update_hp_display()

func _process(delta: float) -> void:
	if is_stunned or not arena or is_channeling:
		return

	# Menacing slow pulse
	if sprite:
		var p = sin(Time.get_ticks_msec() * 0.003) * 0.08 + 1.0
		sprite.scale = Vector2(1.3 * p, 1.3 * p)

	attack_timer += delta
	if attack_timer >= attack_interval:
		attack_timer = 0.0
		_choose_boss_attack()

func _choose_boss_attack() -> void:
	var roll = randf()
	if roll < 0.4:
		_unleash_earthquake()
	elif roll < 0.7:
		_spawn_spike_traps()
	else:
		_fire_core_beam()

func _unleash_earthquake() -> void:
	if sprite:
		sprite.region_rect = RECT_ATK
		sprite.modulate = Color(1.8, 0.6, 0.4)

	SoundManager.play_confirm()
	get_tree().create_timer(0.6).timeout.connect(func():
		if is_instance_valid(self) and hp > 0 and arena:
			SoundManager.play_explode()
			arena.add_trauma(0.6) # Maximum screen shake!
			if arena.player_fighter:
				arena.player_fighter.take_damage(20)

		get_tree().create_timer(0.4).timeout.connect(func():
			if is_instance_valid(self) and sprite:
				sprite.region_rect = RECT_IDLE
				sprite.modulate = Color.WHITE
		)
	)

func _spawn_spike_traps() -> void:
	if sprite:
		sprite.modulate = Color(0.5, 1.5, 0.8)

	SoundManager.play_sword()
	# Crack 2 panels under player
	for i in range(2):
		var r = randi_range(0, Global.GRID_ROWS - 1)
		var c = randi_range(0, Global.PLAYER_MAX_COL)
		var p = arena.get_panel(r, c)
		if p:
			p.crack()

	get_tree().create_timer(0.3).timeout.connect(func():
		if is_instance_valid(self) and sprite:
			sprite.modulate = Color.WHITE
	)

func _fire_core_beam() -> void:
	is_channeling = true
	if sprite:
		sprite.region_rect = RECT_ATK
		sprite.modulate = Color(2.0, 0.4, 0.4)

	SoundManager.play_charge_shot()
	get_tree().create_timer(0.8).timeout.connect(func():
		if is_instance_valid(self) and hp > 0 and arena:
			SoundManager.play_explode()
			arena.add_trauma(0.4)
			# Hits entire row 1
			if arena.player_fighter and arena.player_fighter.current_row == 1:
				arena.player_fighter.take_damage(35)

		is_channeling = false
		if is_instance_valid(self) and sprite:
			sprite.region_rect = RECT_IDLE
			sprite.modulate = Color.WHITE
	)
