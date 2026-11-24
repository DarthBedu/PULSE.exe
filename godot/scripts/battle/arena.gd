extends Node2D
class_name TensorArena

## Legacy 2D / Compatibility Arena Bridge
## Seamlessly forwards to the 2.5D Tensor Grid arena (TensorArena25D).

signal battle_won(rewards: Dictionary)
signal battle_lost
signal player_hit(damage: int, remaining_hp: int)
signal enemy_hit(enemy_idx: int, damage: int, remaining_hp: int)
signal threat_telegraphed(threat_name: String, duration: float)

@export var is_paused: bool = false
var active_enemies: Array = []
var player_fighter: Node2D = null

func _ready() -> void:
	# If launched standalone as current scene in editor (F6), load battle_hud deferred
	if get_tree().current_scene == self:
		call_deferred("_switch_to_hud")

func _switch_to_hud() -> void:
	get_tree().change_scene_to_file("res://scenes/battle/battle_hud.tscn")

func is_tile_walkable(row: int, col: int, _is_player: bool = true) -> bool:
	return row >= 0 and row < 3 and col >= 0 and col < 6

func get_panel(_row: int, _col: int) -> Dictionary:
	return {"state": "normal", "owner": "player"}

func grid_to_world(row: int, col: int) -> Vector2:
	return Vector2(col * 40.0 + 40.0, row * 40.0 + 100.0)

func get_enemy_at(_row: int, _col: int) -> Node2D:
	return null

func spawn_buster_shot(_row: int, _col: int, _dmg: int, _is_charged: bool = false) -> void:
	pass

func add_trauma(_amount: float) -> void:
	pass

func hit_stop(_duration: float) -> void:
	pass

func steal_front_enemy_column() -> void:
	pass
