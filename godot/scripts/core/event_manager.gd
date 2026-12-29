extends Node

## Global EventManager autoload — decoupled signal bus for UI navigation,
## battle lifecycle, progression, bestiary intel, and story events.

# Navigation & Overlays
signal tab_requested(tab_id: int)
signal overlay_requested(overlay_id: StringName, params: Dictionary)
signal overlay_opened(overlay_id: StringName)
signal overlay_closed(overlay_id: StringName)
signal toast_requested(text: String, color: Color)

# Battle Lifecycle
signal battle_requested(config: Dictionary)
signal battle_started(config: Dictionary)
signal battle_finished(victory: bool, rewards: Dictionary)
signal parry_landed(is_perfect: bool, enemy_idx: int)
signal ultimate_impact_requested(agent_id: String, move_name: String, world_pos: Vector3, accent: Color)
signal enemy_intel_event(virus_id: String, event_kind: StringName)

# Story & Progression
signal story_sequence_requested(seq_id: String, lines: Array)
signal story_sequence_completed(seq_id: String)
signal save_requested(immediate: bool)


func request_tab(tab_id: int) -> void:
	tab_requested.emit(tab_id)


func request_overlay(overlay_id: StringName, params: Dictionary = {}) -> void:
	overlay_requested.emit(overlay_id, params)


func request_battle(config: Dictionary) -> void:
	battle_requested.emit(config)


func notify_battle_started(config: Dictionary) -> void:
	battle_started.emit(config)


func notify_battle_finished(victory: bool, rewards: Dictionary) -> void:
	battle_finished.emit(victory, rewards)


func notify_enemy_intel(virus_id: String, event_kind: StringName) -> void:
	enemy_intel_event.emit(virus_id, event_kind)


func request_save(immediate: bool = false) -> void:
	save_requested.emit(immediate)
	SaveManager.save_game(immediate)
