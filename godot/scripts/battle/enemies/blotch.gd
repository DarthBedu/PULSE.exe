extends GridEnemyBase
class_name BlotchEnemy

## Blotch: Phantom shadow virus that fades into stealth, ambushes in melee range, and retreats
var ambush_timer: float = 0.0
var ambush_interval: float = 2.8
var is_ambushing: bool = false

const RECT_IDLE: Rect2 = Rect2(600, 284, 96, 96)
const RECT_ATK: Rect2 = Rect2(700, 284, 96, 96)

func _ready() -> void:
	enemy_name = "Blotch"
	hp = 50
	max_hp = 50
	reward_tokens = 35
	if sprite:
		sprite.region_rect = RECT_IDLE
	update_hp_display()

func _process(delta: float) -> void:
	if not arena or is_ambushing:
		return

	ambush_timer += delta
	if ambush_timer >= ambush_interval:
		ambush_timer = 0.0
		_start_ambush()

func _start_ambush() -> void:
	if not arena or not arena.player_fighter:
		return

	is_ambushing = true

	# Fade into stealth
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.15, 0.2)
	tween.finished.connect(func():
		if not is_instance_valid(self) or hp <= 0:
			return

		# Teleport right in front of the player
		var p_row = arena.player_fighter.current_row
		var p_col = arena.player_fighter.current_col
		var ambush_col = mini(Global.GRID_COLS - 1, p_col + 1)

		jump_to(p_row, ambush_col, 0.05)

		# Materialize and strike
		if sprite:
			sprite.region_rect = RECT_ATK
			sprite.modulate = Color(1.8, 0.4, 0.4, 1.0) # Red ambush flash

		get_tree().create_timer(0.4).timeout.connect(func():
			if is_instance_valid(self) and hp > 0 and arena:
				# Strike if player is still right beside
				if arena.player_fighter and arena.player_fighter.current_row == current_row and abs(arena.player_fighter.current_col - current_col) <= 1:
					arena.player_fighter.take_damage(20)

			# Retreat to enemy backline
			get_tree().create_timer(0.2).timeout.connect(func():
				if is_instance_valid(self):
					if sprite:
						sprite.region_rect = RECT_IDLE
						sprite.modulate = Color.WHITE
					jump_to(randi_range(0, Global.GRID_ROWS - 1), randi_range(Global.ENEMY_MIN_COL, Global.GRID_COLS - 1), 0.1)
					is_ambushing = false
			)
		)
	)
