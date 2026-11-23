extends CharacterBody2D
class_name GridEnemy

signal defeated(enemy_name: String)

var arena = null
var current_row: int = 1
var current_col: int = 4

var enemy_name: String = "Mettaur"
var hp: int = 60
var max_hp: int = 60

@onready var sprite: Sprite2D = $Sprite2D
@onready var hp_label: Label = $HpLabel

var ai_timer: float = 0.0
var move_interval: float = 1.2

func setup(p_arena, row: int, col: int, p_name: String = "Mettaur", p_hp: int = 60) -> void:
	arena = p_arena
	current_row = row
	current_col = col
	enemy_name = p_name
	hp = p_hp
	max_hp = p_hp
	global_position = arena.grid_to_world(current_row, current_col)
	_update_hp_display()

func _process(delta: float) -> void:
	ai_timer += delta
	if ai_timer >= move_interval:
		ai_timer = 0.0
		_think_step()

func _update_hp_display() -> void:
	if hp_label:
		hp_label.text = str(hp)

func _think_step() -> void:
	var roll = randf()
	if roll < 0.6:
		# Random grid hop on enemy side (cols 3..5)
		var d_row = randi_range(-1, 1)
		var d_col = randi_range(-1, 1)
		var target_row = clampi(current_row + d_row, 0, Global.GRID_ROWS - 1)
		var target_col = clampi(current_col + d_col, Global.ENEMY_MIN_COL, Global.GRID_COLS - 1)

		current_row = target_row
		current_col = target_col
		var target_pos = arena.grid_to_world(current_row, current_col)
		var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "global_position", target_pos, 0.12)
	else:
		# Attack telegraph
		_perform_shockwave()

func _perform_shockwave() -> void:
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.5, 1.5, 0.5), 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	# Check if player is on the same row
	if arena.player_fighter and arena.player_fighter.current_row == current_row:
		arena.player_fighter.take_damage(15)

func take_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)
	_update_hp_display()

	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1, 0.2, 0.2), 0.05)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)

	if hp <= 0:
		_on_defeated()

func _on_defeated() -> void:
	defeated.emit(enemy_name)
	Global.award_tokens(30, "Virus Deleted: " + enemy_name)
	arena.active_enemies.erase(self)
	queue_free()
