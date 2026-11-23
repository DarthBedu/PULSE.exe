extends GridEnemyBase
class_name MettaurEnemy

## Mettaur: Classic hard-hat virus with guard state and ground shockwaves
var action_timer: float = 0.0
var action_interval: float = 1.6

const RECT_GUARD: Rect2 = Rect2(196, 130, 97, 79)
const RECT_ATTACK: Rect2 = Rect2(295, 130, 97, 79)

func _ready() -> void:
	enemy_name = "Mettaur"
	hp = 60
	max_hp = 60
	reward_tokens = 25
	is_guarding = true
	if sprite:
		sprite.region_rect = RECT_GUARD
	update_hp_display()

func _process(delta: float) -> void:
	if is_stunned:
		return
	action_timer += delta
	if action_timer >= action_interval:
		action_timer = 0.0
		_think()

func _think() -> void:
	var roll = randf()
	if roll < 0.6:
		# Grid Hop
		var d_row = randi_range(-1, 1)
		var d_col = randi_range(-1, 1)
		jump_to(current_row + d_row, current_col + d_col)
	else:
		# Pickaxe Shockwave Attack
		_execute_attack()

func _execute_attack() -> void:
	is_guarding = false
	if sprite:
		sprite.region_rect = RECT_ATTACK

	# 0.35s wind-up telegraph
	get_tree().create_timer(0.35).timeout.connect(func():
		if is_instance_valid(self) and hp > 0 and arena:
			# Spawn shockwave traveling toward player
			var shock_scene = preload("res://scenes/battle/shockwave.tscn")
			var shock = shock_scene.instantiate()
			arena.add_child(shock)
			shock.setup(arena, current_row, current_col, 15)

		# Recover guard pose
		get_tree().create_timer(0.2).timeout.connect(func():
			if is_instance_valid(self):
				is_guarding = true
				if sprite:
					sprite.region_rect = RECT_GUARD
		)
	)
