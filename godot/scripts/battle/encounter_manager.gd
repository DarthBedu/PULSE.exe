extends Node
class_name EncounterManager

## Manages battle formations, enemy waves, and victory fanfare
signal wave_started(wave_index: int)
signal wave_completed(wave_index: int, tokens_earned: int, chip_drop: String, buster_rank: String, stats: Dictionary)
signal all_waves_cleared

var arena = null
var current_wave_index: int = 0
var is_wave_active: bool = false
var wave_start_time: float = 0.0

const ENEMY_SCENES = {
	"mettaur": "res://scenes/battle/enemies/mettaur.tscn",
	"canodumb": "res://scenes/battle/enemies/canodumb.tscn",
	"blotch": "res://scenes/battle/enemies/blotch.tscn",
	"trojan": "res://scenes/battle/enemies/trojan.tscn",
	"mothball": "res://scenes/battle/enemies/mothball.tscn",
	"nightjar": "res://scenes/battle/enemies/nightjar.tscn",
	"lacuna": "res://scenes/battle/enemies/lacuna.tscn",
	"undone": "res://scenes/battle/enemies/undone.tscn"
}

# Battle Waves
const WAVES = [
	# Wave 0: Guided Calibration (Trojan Virus)
	[
		{"type": "trojan", "row": 1, "col": 4}
	],
	# Wave 1: Mettaur & Canodumb Crossfire
	[
		{"type": "mettaur", "row": 0, "col": 4},
		{"type": "canodumb", "row": 2, "col": 5}
	],
	# Wave 2: Chapter 2 Boss MOTHBALL
	[
		{"type": "mothball", "row": 1, "col": 5}
	],
	# Wave 3: Chapter 3 Void Singularity: Boss LACUNA
	[
		{"type": "lacuna", "row": 1, "col": 5}
	],
	# Wave 4: Chapter 4 Night Shift: Boss NIGHTJAR
	[
		{"type": "nightjar", "row": 1, "col": 5},
		{"type": "trojan", "row": 0, "col": 4}
	],
	# Wave 5: Chapter 6 Deep Core: Final Boss UNDONE
	[
		{"type": "undone", "row": 1, "col": 4}
	]
]

func setup(p_arena) -> void:
	arena = p_arena

func get_total_waves() -> int:
	return WAVES.size()

func start_wave(wave_idx: int) -> void:
	current_wave_index = clampi(wave_idx, 0, WAVES.size() - 1)
	_clear_existing_enemies()

	var formation = WAVES[current_wave_index]
	print("[Encounter] Spawning Wave %d (%d viruses)" % [current_wave_index + 1, formation.size()])

	for spawn_data in formation:
		var scene_path = ENEMY_SCENES.get(spawn_data.type, "")
		if not scene_path.is_empty():
			var scene = load(scene_path)
			if scene:
				var enemy = scene.instantiate()
				arena.add_child(enemy)
				enemy.setup(arena, spawn_data.row, spawn_data.col)
				arena.active_enemies.append(enemy)

	is_wave_active = true
	wave_start_time = Time.get_ticks_msec() / 1000.0
	if arena and arena.player_fighter and arena.player_fighter.has_method("reset_wave_stats"):
		arena.player_fighter.reset_wave_stats()
	wave_started.emit(current_wave_index)

func check_wave_status() -> void:
	if not arena or not is_wave_active:
		return

	# Filter out invalid or deleted enemies
	arena.active_enemies = arena.active_enemies.filter(func(e): return is_instance_valid(e) and e.hp > 0)

	if arena.active_enemies.is_empty():
		is_wave_active = false
		_on_wave_cleared()

func _on_wave_cleared() -> void:
	var elapsed_time = (Time.get_ticks_msec() / 1000.0) - wave_start_time
	var damage_taken = arena.player_fighter.damage_taken_in_wave if (arena and arena.player_fighter) else 0
	var moves = arena.player_fighter.moves_count if (arena and arena.player_fighter) else 0

	# Calculate Buster Rank
	var time_pts = 4 if elapsed_time < 12.0 else (3 if elapsed_time < 20.0 else (2 if elapsed_time < 35.0 else 1))
	var dmg_pts = 4 if damage_taken == 0 else (2 if damage_taken <= 25 else (1 if damage_taken <= 60 else 0))
	var move_pts = 2 if moves <= 8 else (1 if moves <= 15 else 0)
	var total_pts = time_pts + dmg_pts + move_pts

	var buster_rank = "2"
	var mult = 0.8
	if total_pts >= 9:
		buster_rank = "S"
		mult = 2.0
	elif total_pts >= 7:
		buster_rank = "9"
		mult = 1.5
	elif total_pts >= 5:
		buster_rank = "7"
		mult = 1.2
	elif total_pts >= 3:
		buster_rank = "5"
		mult = 1.0

	var base_tokens = 50 + current_wave_index * 30
	var tokens_won = int(base_tokens * mult)

	# Record best rank
	var prev_best = Global.wave_records.get(current_wave_index, "")
	if prev_best != "S":
		Global.wave_records[current_wave_index] = buster_rank

	var drop = "Cannon"
	match current_wave_index:
		0:
			drop = "Spread Gun"
			Global.unlock_scrap("s01")
		1:
			drop = "Holo-Blade"
			Global.unlock_scrap("s03")
		2:
			drop = "Area Grab"
			Global.unlock_scrap("s05")
		3:
			drop = "Aura Barrier"
			Global.unlock_scrap("s10")
		4:
			drop = "Sys-Heal 50"
			Global.unlock_scrap("s16")
		5:
			drop = "Done" if buster_rank == "S" else "Streak"
			Global.unlock_scrap("s24")

	# Add won chip to player collection
	var drop_dict = {"id": drop, "name": drop, "dmg": 40, "type": "buster", "tag": Global.get_chip_tag(drop)}
	Global.chip_pack.append(drop_dict)
	Global.award_tokens(tokens_won, "Wave %d Rank %s" % [current_wave_index + 1, buster_rank])
	SaveManager.save_game()

	var stats = {
		"time": elapsed_time,
		"damage": damage_taken,
		"moves": moves,
		"rank": buster_rank,
		"is_flawless": (damage_taken == 0)
	}

	wave_completed.emit(current_wave_index, tokens_won, drop, buster_rank, stats)

	if current_wave_index >= WAVES.size() - 1:
		all_waves_cleared.emit()
		print("[Encounter] All Tensor Grid sectors secured!")

func advance_to_next_wave() -> void:
	if current_wave_index < WAVES.size() - 1:
		current_wave_index += 1
		start_wave(current_wave_index)
	else:
		# Loop back to wave 0 for replay
		restart_encounters()

func restart_encounters() -> void:
	current_wave_index = 0
	start_wave(0)

func _clear_existing_enemies() -> void:
	if not arena:
		return
	for e in arena.active_enemies:
		if is_instance_valid(e):
			e.queue_free()
	arena.active_enemies.clear()
