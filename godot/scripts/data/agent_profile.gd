class_name AgentProfile
extends Resource

## Inspector-editable playable agent definition (`res://data/agents/*.tres`).

@export var id: String = "irene"
@export var display_name: String = "Irene"
@export var role: String = "Striker"
@export var accent_color: Color = Color(0.2, 0.9, 1.0)

@export_group("Sprites")
@export_file("*.png") var portrait_path: String = "res://assets/sprites/characters/irene/portrait.png"
@export_file("*.png") var model_path: String = "res://assets/sprites/characters/irene/model.png"
@export_file("*.png") var battle_path: String = "res://assets/sprites/characters/irene/battle.png"

@export_group("Combat & Audio")
@export var ultimate_name: String = "Gunblazed"
@export_multiline var ultimate_desc: String = "Unleashes a rapid high-impact barrage across the enemy row."
@export var voice_pitch: float = 1.0

@export_group("Base Attributes")
@export var base_hp: int = 100
@export var base_atk: int = 10
@export_range(0.0, 1.0, 0.01) var base_crit: float = 0.05
@export_range(0.0, 0.75, 0.01) var base_def: float = 0.0
@export_range(0.0, 2.0, 0.01) var base_strike_atk: float = 0.0
@export_range(0.0, 2.0, 0.01) var base_disrupt_atk: float = 0.0
@export_range(0.0, 0.75, 0.01) var base_strike_res: float = 0.0
@export_range(0.0, 0.75, 0.01) var base_disrupt_res: float = 0.0
