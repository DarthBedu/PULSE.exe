extends Area2D
class_name GridProjectile

var arena = null
var current_row: int = 1
var current_col: int = 1
var damage: int = 10
var speed: float = 520.0
var is_charged: bool = false
var is_enemy: bool = false
var enemies_hit: Array = []

@onready var sprite: Sprite2D = $Sprite2D

func setup(p_arena, row: int, col: int, dmg: int, p_charged: bool = false, p_enemy: bool = false) -> void:
	arena = p_arena
	current_row = row
	current_col = col
	damage = dmg
	is_charged = p_charged
	is_enemy = p_enemy

	if is_enemy:
		speed = -460.0
		scale = Vector2(1.2, 1.2)
		modulate = Color(1.5, 0.3, 0.4) # Aggressive crimson laser
	elif is_charged:
		speed = 680.0
		scale = Vector2(2.0, 2.0)
		modulate = Color(1.3, 0.6, 1.5) # Glowing hot plasma
	else:
		speed = 520.0
		scale = Vector2(1.0, 1.0)
		modulate = Color(1.2, 1.2, 0.4)

	global_position = arena.grid_to_world(row, col)

func _process(delta: float) -> void:
	global_position.x += speed * delta

	if is_enemy:
		if arena and arena.player_fighter:
			var player = arena.player_fighter
			if player.current_row == current_row:
				var player_pos = arena.grid_to_world(player.current_row, player.current_col)
				if abs(global_position.x - player_pos.x) < 26.0:
					player.take_damage(damage)
					queue_free()
					return
		var left_boundary = arena.grid_to_world(current_row, 0).x - 48.0
		if global_position.x < left_boundary:
			queue_free()
	else:
		# Check tile intersection on enemy side
		for col in range(Global.ENEMY_MIN_COL, Global.GRID_COLS):
			var target_pos = arena.grid_to_world(current_row, col)
			if abs(global_position.x - target_pos.x) < 26.0:
				var enemy = arena.get_enemy_at(current_row, col)
				if enemy and not enemies_hit.has(enemy):
					enemies_hit.append(enemy)
					enemy.take_damage(damage)

					# Non-charged shot dissipates on first hit; charged shot pierces
					if not is_charged:
						queue_free()
						return

		# Despawn when flying past the right edge
		var right_boundary = arena.grid_to_world(current_row, Global.GRID_COLS - 1).x + 48.0
		if global_position.x > right_boundary:
			queue_free()
