extends CharacterBody2D
class_name GridEnemyBase

signal defeated(enemy_name: String)
signal hp_changed(current_hp: int, max_hp: int)

@export var enemy_name: String = "Virus"
@export var hp: int = 60
@export var max_hp: int = 60
@export var is_boss: bool = false
@export var reward_tokens: int = 25

var arena = null
var current_row: int = 1
var current_col: int = 4
var is_guarding: bool = false
var is_invulnerable: bool = false
var is_stunned: bool = false

func apply_stun(duration: float) -> void:
	is_stunned = true
	var orig_mod = sprite.modulate if sprite else Color.WHITE
	if sprite:
		sprite.modulate = Color(1.8, 1.8, 0.4) # Electrified yellow stun flash
	get_tree().create_timer(duration).timeout.connect(func():
		is_stunned = false
		if is_instance_valid(self) and sprite:
			sprite.modulate = orig_mod
	)

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var hp_label: Label = get_node_or_null("HpLabel")

func setup(p_arena, row: int, col: int, p_name: String = "", p_hp: int = -1) -> void:
	arena = p_arena
	current_row = row
	current_col = col
	if not p_name.is_empty():
		enemy_name = p_name
	if p_hp > 0:
		hp = p_hp
		max_hp = p_hp

	if arena:
		global_position = arena.grid_to_world(current_row, current_col)
	update_hp_display()

func update_hp_display() -> void:
	if hp_label:
		hp_label.text = str(hp)

func jump_to(target_row: int, target_col: int, duration: float = 0.12) -> void:
	if not arena:
		return
	current_row = clampi(target_row, 0, Global.GRID_ROWS - 1)
	current_col = clampi(target_col, Global.ENEMY_MIN_COL, Global.GRID_COLS - 1)

	var target_pos = arena.grid_to_world(current_row, current_col)
	var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "global_position", target_pos, duration)

func take_damage(amount: int, is_piercing: bool = false) -> void:
	if is_invulnerable:
		return

	if is_guarding and not is_piercing:
		# Guarding clink: blocks normal buster shots
		SoundManager.play_hit()
		_play_guard_effect()
		return

	hp = maxi(0, hp - amount)
	update_hp_display()
	hp_changed.emit(hp, max_hp)
	SoundManager.play_hit()
	if arena:
		arena.add_trauma(0.18)
	flash_hurt()

	if hp <= 0:
		die()

func _play_guard_effect() -> void:
	if sprite:
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", Color(2.0, 2.0, 2.0), 0.05)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)

func flash_hurt() -> void:
	if sprite:
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", Color(1.5, 0.2, 0.2), 0.05)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)

func die() -> void:
	defeated.emit(enemy_name)
	SoundManager.play_explode()
	if arena:
		arena.add_trauma(0.35)
		arena.hit_stop(0.04)
	Global.award_tokens(reward_tokens, "Virus Deleted: " + enemy_name)
	if arena and arena.active_enemies.has(self):
		arena.active_enemies.erase(self)
	queue_free()
