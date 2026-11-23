extends GridEnemyBase
class_name MothballBoss

## Boss MOTHBALL: Chapter 2 Flying Digital Moth Virus
signal boss_defeated

var attack_timer: float = 0.0
var attack_interval: float = 2.4
var is_fluttering: bool = false

const RECT_IDLE: Rect2 = Rect2(0, 384, 168, 128)
const RECT_ATK: Rect2 = Rect2(170, 384, 168, 128)
const RECT_SLEEP: Rect2 = Rect2(340, 384, 168, 128)

func _ready() -> void:
	enemy_name = "MOTHBALL"
	hp = 200
	max_hp = 200
	is_boss = true
	reward_tokens = 120
	current_col = 5
	current_row = 1

	if sprite:
		sprite.region_rect = RECT_IDLE
		scale = Vector2(1.1, 1.1)
	update_hp_display()

func _process(delta: float) -> void:
	if is_stunned or not arena:
		return

	# Wing flutter vertical bob
	if sprite:
		sprite.position.y = sin(Time.get_ticks_msec() * 0.007) * 8.0

	attack_timer += delta
	if attack_timer >= attack_interval:
		attack_timer = 0.0
		_choose_action()

func _choose_action() -> void:
	var roll = randf()
	if roll < 0.4:
		# Flutter shift row
		var next_row = (current_row + (1 if randf() > 0.5 else -1) + Global.GRID_ROWS) % Global.GRID_ROWS
		jump_to(next_row, current_col)
	elif roll < 0.8:
		# Corrosive Spore Blast
		_spore_blast()
	else:
		# Cocoon recovery
		_cocoon_shield()

func _spore_blast() -> void:
	if sprite:
		sprite.region_rect = RECT_ATK
		sprite.modulate = Color(1.4, 1.3, 0.4) # Amber spore glow

	SoundManager.play_confirm()
	get_tree().create_timer(0.5).timeout.connect(func():
		if is_instance_valid(self) and hp > 0 and arena:
			SoundManager.play_charge_shot()
			arena.add_trauma(0.3)

			# Scatter spores across 2 random panels on player's side
			for i in range(2):
				var target_r = randi_range(0, Global.GRID_ROWS - 1)
				var target_c = randi_range(0, Global.PLAYER_MAX_COL)
				var panel = arena.get_panel(target_r, target_c)
				if panel:
					panel.crack()
				if arena.player_fighter and arena.player_fighter.current_row == target_r and arena.player_fighter.current_col == target_c:
					arena.player_fighter.take_damage(20)

		get_tree().create_timer(0.3).timeout.connect(func():
			if is_instance_valid(self) and sprite:
				sprite.region_rect = RECT_IDLE
				sprite.modulate = Color.WHITE
		)
	)

func _cocoon_shield() -> void:
	is_guarding = true
	if sprite:
		sprite.region_rect = RECT_SLEEP
		sprite.modulate = Color(0.8, 1.4, 0.9)

	hp = mini(max_hp, hp + 25)
	update_hp_display()
	SoundManager.play_confirm()

	get_tree().create_timer(2.0).timeout.connect(func():
		if is_instance_valid(self):
			is_guarding = false
			if sprite:
				sprite.region_rect = RECT_IDLE
				sprite.modulate = Color.WHITE
	)
