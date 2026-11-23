extends Node2D
class_name GridShockwave

var arena = null
var current_row: int = 1
var current_col: int = 4
var damage: int = 15
var step_interval: float = 0.16
var step_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D

func setup(p_arena, row: int, start_col: int, dmg: int = 15) -> void:
	arena = p_arena
	current_row = row
	current_col = start_col
	damage = dmg
	if arena:
		global_position = arena.grid_to_world(current_row, current_col)

func _process(delta: float) -> void:
	step_timer += delta
	if step_timer >= step_interval:
		step_timer = 0.0
		_advance_step()

func _advance_step() -> void:
	current_col -= 1
	if current_col < 0:
		queue_free()
		return

	if arena:
		var target_pos = arena.grid_to_world(current_row, current_col)
		var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "global_position", target_pos, 0.08)

		# Crack panel along shockwave path
		var panel = arena.get_panel(current_row, current_col)
		if panel:
			panel.crack()
			arena.queue_redraw()

		# Hit player if standing on tile
		if arena.player_fighter and arena.player_fighter.current_row == current_row and arena.player_fighter.current_col == current_col:
			arena.player_fighter.take_damage(damage)
			queue_free()
