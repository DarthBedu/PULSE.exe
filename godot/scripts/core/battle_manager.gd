extends Node

## Global BattleManager autoload — centralizes Tensor Grid encounter requests,
## PET HP Port-In stake checks, and battle lifecycle state.

signal battle_started(config: Dictionary)
signal battle_ended(result: Dictionary)

var in_battle: bool = false
var active_config: Dictionary = {}
var last_result: Dictionary = {}

func get_port_in_stake() -> int:
	return Global.get_port_in_stake()

func can_port_in() -> bool:
	return Global.pet_hp >= get_port_in_stake()

func request_battle(config: Dictionary) -> void:
	active_config = config.duplicate(true)
	EventManager.battle_requested.emit(active_config)

func notify_battle_started(config: Dictionary) -> void:
	in_battle = true
	active_config = config.duplicate(true)
	battle_started.emit(active_config)

func notify_battle_finished(result: Dictionary) -> void:
	in_battle = false
	last_result = result.duplicate(true)
	battle_ended.emit(last_result)

func is_in_battle() -> bool:
	return in_battle
