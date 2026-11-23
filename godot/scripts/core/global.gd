extends Node

## Global Game & PET State for PULSE
signal stats_changed(hp: int, max_hp: int, tokens: int, exp_pts: int)
signal mode_changed(new_mode: String)
signal tab_changed(new_tab: int)
signal virus_alert(virus_name: String, level: int)
signal level_up(new_level: int, stats_gained: Dictionary)
signal theme_changed(new_theme_id: String)
signal pet_sync_changed(new_sync: float)
signal pet_mood_changed(new_mood: String)
signal scrap_unlocked(scrap_id: String)
signal compute_charge_changed(charges: int)
signal fuel_changed(fuel: float)
signal todo_list_updated
signal setup_completed

enum AppMode { TALK, BATTLE, SHOP, MEMORY }
enum Tab { MAIN = 0, TALK = 1, GRID = 2, SHOP = 3, AGENT = 4 }

var current_mode: AppMode = AppMode.TALK
var current_tab: Tab = Tab.MAIN

# Player & Hero Identity
var player_name: String = "Lan"
var persona_name: String = "IRIS.EXE"
var operator_name: String = "Lan"
var agent_name: String = "IRIS.EXE"
var setup_done: bool = false

var hero_look: Dictionary = {
	"body": "base",
	"outfit": "combat",
	"face": "bright",
	"hair": "spiky",
	"hair_color": "#00E5FF",
	"outfit_color": "#00E5FF",
	"preset": "classic"
}

var intro_answers: Dictionary = {
	"work": "Sprint Blocks (25m)",
	"sleep": "Standard (23:00)",
	"focus": "Code & Ship",
	"protocol": "Vigilant Guardian"
}

# Fighter Core Stats
var hp: int = 100
var max_hp: int = 100
var tokens: int = 250
var exp_points: int = 0
var level: int = 1
var buster_level: int = 1
var charge_level: int = 1
var buster_power: int = 10
var custom_speed: float = 8.0
var hp_memory_count: int = 0
var buster_power_count: int = 0

# Settings & Theme Configuration
var theme_id: String = "cyan"
var encounters_enabled: bool = true
var battery_saver: bool = false
var sfx_volume: float = 1.0
var chirp_enabled: bool = true

const THEMES: Dictionary = {
	"cyan": {
		"name": "Cyan Cyber",
		"primary": Color(0.2, 0.85, 1.0),
		"accent": Color(0.1, 0.5, 0.9),
		"bg": Color(0.04, 0.08, 0.16)
	},
	"crimson": {
		"name": "Crimson Blaze",
		"primary": Color(1.0, 0.28, 0.35),
		"accent": Color(0.9, 0.1, 0.2),
		"bg": Color(0.14, 0.04, 0.06)
	},
	"undernet": {
		"name": "Undernet Void",
		"primary": Color(0.7, 0.35, 1.0),
		"accent": Color(0.45, 0.15, 0.8),
		"bg": Color(0.08, 0.03, 0.12)
	},
	"gold": {
		"name": "Solar Gold",
		"primary": Color(1.0, 0.82, 0.15),
		"accent": Color(0.9, 0.6, 0.1),
		"bg": Color(0.14, 0.11, 0.04)
	}
}

# Prompt Collection (Prompt ID -> quantity owned)
# Starter set gives: Tensor Beam x5, Multi-Head x4, Checkpoint x4
var collection: Dictionary = {
	"Tensor Beam": 5,
	"Multi-Head": 4,
	"Checkpoint": 4,
	"Zero-Shot": 2,
	"Guardrail": 2,
	"Token Stream": 1,
	"Rate Limit": 1,
	# Backward-compat aliases
	"Cannon": 5,
	"Spread": 4,
	"Heal": 4,
	"Sword": 2,
	"Barrier": 2,
	"QuickShot": 1,
	"Snooze": 1
}

# 6 Named Custom Loadouts (each holding 5 prompt IDs)
var loadouts: Array = [
	{"name": "Standard", "prompts": ["Tensor Beam", "Tensor Beam", "Multi-Head", "Zero-Shot", "Checkpoint"]},
	{"name": "Neural Stream", "prompts": ["Tensor Beam", "Token Stream", "Multi-Head", "Zero-Shot", "Guardrail"]},
	{"name": "Safety Core", "prompts": ["Guardrail", "Rate Limit", "Zero-Shot", "Checkpoint", "Tensor Beam"]},
	{"name": "Slot 4", "prompts": ["Tensor Beam", "Multi-Head", "Checkpoint", "Guardrail", "Token Stream"]},
	{"name": "Slot 5", "prompts": ["Tensor Beam", "Tensor Beam", "Multi-Head", "Multi-Head", "Checkpoint"]},
	{"name": "Slot 6", "prompts": ["Tensor Beam", "Zero-Shot", "Zero-Shot", "Guardrail", "Checkpoint"]}
]
var active_loadout_index: int = 0

# Legacy compatibility deck & folder
var default_deck: Array = [
	{"id": "Cannon", "name": "Cannon", "dmg": 40, "type": "buster", "tag": "Strike"},
	{"id": "Cannon", "name": "Cannon", "dmg": 40, "type": "buster", "tag": "Strike"},
	{"id": "Cannon", "name": "Cannon", "dmg": 40, "type": "buster", "tag": "Strike"},
	{"id": "Spread", "name": "Spread Gun", "dmg": 30, "type": "spread", "tag": "Strike"},
	{"id": "Spread", "name": "Spread Gun", "dmg": 30, "type": "spread", "tag": "Strike"},
	{"id": "Sword", "name": "Holo-Blade", "dmg": 80, "type": "sword", "tag": "Strike"},
	{"id": "Sword", "name": "Holo-Blade", "dmg": 80, "type": "sword", "tag": "Strike"},
	{"id": "Sword", "name": "Holo-Blade", "dmg": 80, "type": "sword", "tag": "Strike"},
	{"id": "Heal", "name": "Sys-Heal 50", "dmg": 50, "type": "heal", "tag": "Patch"},
	{"id": "Heal", "name": "Sys-Heal 50", "dmg": 50, "type": "heal", "tag": "Patch"},
	{"id": "Barrier", "name": "Aura Barrier", "dmg": 0, "type": "defense", "tag": "Guard"},
	{"id": "Barrier", "name": "Aura Barrier", "dmg": 0, "type": "defense", "tag": "Guard"}
]
var folder: Array = []
var chip_pack: Array = []
var scraps_found: Array = ["s01"]

# Sector nets cleared counters
var areas: Dictionary = {
	"task": 0,
	"body": 0,
	"memory": 0,
	"core": 0,
	"undernet": 0
}

# Progression & Assistant Phase 2 State
var p2: Dictionary = {
	"charges": 1,             # Compute Charges 0..3
	"bank": 0.0,              # 7-day bank
	"last_bank_day": 0,
	"trickle": 0.0,           # 4h trickle
	"last_trickle_time": 0,
	"day_bar_scan": 100.0,    # Fuel 0..100
	"quarantine": [],
	"story_chapter": 1,
	"story_beat": "b01",
	"story_done": []
}

# Lifetime Totals
var totals: Dictionary = {
	"todo": 0,
	"remind": 0,
	"log": 0,
	"encounter": 0,
	"wave": 0
}

# Assistant Items (Today panel, Reminders, Day Log, Notes)
var todos: Array = [
	{"id": "t1", "text": "Calibrate PET core systems", "weight": 2, "done": true, "created_at": 1700000000},
	{"id": "t2", "text": "Complete guided Tensor Grid tutorial", "weight": 3, "done": false, "created_at": 1700000001},
	{"id": "t3", "text": "Clear first Task Sector infection", "weight": 2, "done": false, "created_at": 1700000002}
]
var reminders: Array = [
	{"id": "r1", "text": "Daily Grid patrol", "time": "12:00", "done": false}
]
var day_logs: Array = [
	{"id": "l1", "text": "PULSE initialized. Core synchronization nominal.", "date": "Day 1"}
]
var notes: Array = [
	{"id": "n1", "text": "PET memory core was previously accessed (Boot count: 2). Trace the anomaly."}
]

# Wave records & PET Life
var wave_records: Dictionary = {}
var sync_rate: float = 98.4
var mood_name: String = "neutral"
var core_temp: float = 36.5
var battery_pct: int = 98

# Grid Configuration (3x6 Battle Network Grid)
const GRID_ROWS: int = 3
const GRID_COLS: int = 6
const PLAYER_MAX_COL: int = 2
const ENEMY_MIN_COL: int = 3

const TILE_WIDTH: int = 76
const TILE_HEIGHT: int = 42

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if folder.is_empty():
		folder = default_deck.duplicate(true)
	recalculate_fuel()
	print("[PULSE] Global Core Initialized. Target: ", persona_name)

# --- NAVIGATION ---
func set_tab(tab: Tab) -> void:
	current_tab = tab
	tab_changed.emit(int(tab))

# --- REWARD & STAT ENGINE ---
func award_tokens(amount: int, reason: String = "") -> void:
	tokens += amount
	stats_changed.emit(hp, max_hp, tokens, exp_points)
	print("[PULSE] Awarded %d tokens (%s). Total: %d" % [amount, reason, tokens])

func get_required_exp(lvl: int) -> int:
	return int(100.0 * pow(float(lvl), 1.25))

func add_exp(amount: int) -> Dictionary:
	exp_points += amount
	var leveled_up = false
	var levels_gained = 0
	var hp_gained = 0

	while exp_points >= get_required_exp(level):
		exp_points -= get_required_exp(level)
		level += 1
		max_hp += 5
		hp = max_hp
		custom_speed = maxf(4.0, custom_speed - 0.15)
		leveled_up = true
		levels_gained += 1
		hp_gained += 5

	if leveled_up:
		level_up.emit(level, {"hp": hp_gained, "levels": levels_gained})
		SoundManager.play_advance()

	stats_changed.emit(hp, max_hp, tokens, exp_points)
	SaveManager.save_game()
	return {"leveled_up": leveled_up, "new_level": level, "hp_gained": hp_gained}

func boost_sync(amount: float) -> void:
	sync_rate = clampf(sync_rate + amount, 0.0, 100.0)
	mood_name = "happy"
	pet_sync_changed.emit(sync_rate)
	pet_mood_changed.emit(mood_name)
	recalculate_fuel()
	SaveManager.save_game()

func unlock_scrap(scrap_id: String) -> void:
	if not scraps_found.has(scrap_id):
		scraps_found.append(scrap_id)
		scrap_unlocked.emit(scrap_id)
		award_tokens(15, "Scrap %s Decoded" % scrap_id)
		SaveManager.save_game()

# --- ASSISTANT & FUEL ENGINE ---
func add_todo(text: String, weight: int = 2) -> void:
	var id_str = "t_" + str(Time.get_unix_time_from_system())
	todos.append({
		"id": id_str,
		"text": text,
		"weight": weight,
		"done": false,
		"created_at": Time.get_unix_time_from_system()
	})
	todo_list_updated.emit()
	recalculate_fuel()
	SaveManager.save_game()

func toggle_todo(index: int) -> bool:
	if index < 0 or index >= todos.size():
		return false
	var item = todos[index]
	item["done"] = not item["done"]
	if item["done"]:
		var w = item.get("weight", 2)
		var token_reward = w * 5
		var exp_reward = w * 15
		totals["todo"] = totals.get("todo", 0) + 1
		award_tokens(token_reward, "To-do completed")
		add_exp(exp_reward)
		add_compute_charge(1)
		boost_sync(2.5)
	recalculate_fuel()
	todo_list_updated.emit()
	SaveManager.save_game()
	return item["done"]

func add_reminder(text: String, time_str: String) -> void:
	var id_str = "r_" + str(Time.get_unix_time_from_system())
	reminders.append({
		"id": id_str,
		"text": text,
		"time": time_str,
		"done": false
	})
	award_tokens(5, "Reminder created")
	SaveManager.save_game()

func add_day_log(text: String) -> void:
	var id_str = "l_" + str(Time.get_unix_time_from_system())
	var date_str = Time.get_date_string_from_system()
	day_logs.append({
		"id": id_str,
		"text": text,
		"date": date_str
	})
	totals["log"] = totals.get("log", 0) + 1
	award_tokens(10, "Day log written")
	add_exp(20)
	boost_sync(5.0)
	SaveManager.save_game()

func add_note(text: String) -> void:
	var id_str = "n_" + str(Time.get_unix_time_from_system())
	notes.append({
		"id": id_str,
		"text": text
	})
	SaveManager.save_game()

func add_compute_charge(amount: int = 1) -> void:
	var cur = p2.get("charges", 1)
	p2["charges"] = mini(3, cur + amount)
	compute_charge_changed.emit(p2["charges"])

func consume_compute_charge() -> bool:
	var cur = p2.get("charges", 1)
	if cur > 0:
		p2["charges"] = cur - 1
		compute_charge_changed.emit(p2["charges"])
		return true
	return false

func get_fuel() -> float:
	return p2.get("day_bar_scan", 100.0)

func recalculate_fuel() -> void:
	var total_weight = 0
	var done_weight = 0
	for t in todos:
		var w = t.get("weight", 2)
		total_weight += w
		if t.get("done", false):
			done_weight += w
	
	var base_fuel = 50.0
	if total_weight > 0:
		base_fuel = 30.0 + (float(done_weight) / float(total_weight)) * 50.0
	
	var sync_bonus = (sync_rate / 100.0) * 20.0
	p2["day_bar_scan"] = clampf(base_fuel + sync_bonus, 10.0, 100.0)
	fuel_changed.emit(p2["day_bar_scan"])

# --- LOADOUTS & PROMPT INVENTORY ---
func get_active_loadout() -> Dictionary:
	if active_loadout_index >= 0 and active_loadout_index < loadouts.size():
		return loadouts[active_loadout_index]
	return loadouts[0]

func get_active_loadout_prompts() -> Array:
	var lo = get_active_loadout()
	return lo.get("prompts", ["Tensor Beam", "Token Stream", "Multi-Head", "Zero-Shot", "Guardrail"])

func set_active_loadout(index: int) -> void:
	if index >= 0 and index < loadouts.size():
		active_loadout_index = index
		SaveManager.save_game()

func save_loadout(index: int, name: String, prompts: Array) -> void:
	if index >= 0 and index < loadouts.size():
		loadouts[index] = {"name": name, "prompts": prompts}
		SaveManager.save_game()

func add_prompt_to_collection(prompt_id: String, count: int = 1) -> void:
	collection[prompt_id] = collection.get(prompt_id, 0) + count
	SaveManager.save_game()

func consume_prompt_from_collection(prompt_id: String, count: int = 1) -> bool:
	var owned = collection.get(prompt_id, 0)
	if owned >= count:
		collection[prompt_id] = owned - count
		SaveManager.save_game()
		return true
	return false

# --- THEME & COMBAT STATS ---
func set_theme(new_id: String) -> void:
	if THEMES.has(new_id):
		theme_id = new_id
		theme_changed.emit(theme_id)
		SaveManager.save_game()

func get_current_theme() -> Dictionary:
	return THEMES.get(theme_id, THEMES["cyan"])

func take_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)
	stats_changed.emit(hp, max_hp, tokens, exp_points)
	if hp <= 0:
		print("[PULSE] Emergency Jack-Out Triggered!")

func heal_hp(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	stats_changed.emit(hp, max_hp, tokens, exp_points)

func switch_mode(mode: AppMode) -> void:
	current_mode = mode
	var mode_str = "TALK"
	match mode:
		AppMode.BATTLE: mode_str = "BATTLE"
		AppMode.SHOP: mode_str = "SHOP"
		AppMode.MEMORY: mode_str = "MEMORY"
	mode_changed.emit(mode_str)
	print("[PULSE] Switched mode to: ", mode_str)
