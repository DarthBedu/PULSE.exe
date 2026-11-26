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
enum Tab { MAIN = 0, TALK = 1, GRID = 2, SHOP = 3, AGENT = 4, SETTINGS = 5 }

var current_mode: AppMode = AppMode.TALK
var current_tab: Tab = Tab.MAIN

# Player & Hero Identity
var player_name: String = "Player"
var persona_name: String = "Nova"
var operator_name: String = "Player"
var agent_name: String = "Nova"
var setup_done: bool = false

## Old placeholder names from early builds. A save may still hold them. They are only
## swapped when shown on screen (the save file itself is never changed by this).
const OLD_DEFAULT_NAMES: Array = ["", "Lan", "Mega", "IRIS.EXE"]
const OLD_LOADOUT_NAMES: Dictionary = {"Buster Strike": "Quick Strike"}

## Agent name for the screen: old placeholder names show as "Nova".
func shown_agent_name() -> String:
	var n: String = agent_name if agent_name != "" else persona_name
	if n in OLD_DEFAULT_NAMES:
		return "Nova"
	return n

## Operator (player) name for the screen: old placeholder names show as "Player".
func shown_operator_name() -> String:
	if operator_name in OLD_DEFAULT_NAMES:
		return "Player"
	return operator_name

## Loadout name for the screen (old saves may still hold an old default name).
func shown_loadout_name(n: String) -> String:
	return str(OLD_LOADOUT_NAMES.get(n, n))

## Today's local calendar date, e.g. "2026-11-26". Used for once-a-day rewards.
func today_key() -> String:
	return Time.get_date_string_from_system()

var hero_look: Dictionary = {
	"body": "base",
	"outfit": "f_combat",
	"face": "bright",
	"hair": "spiky",
	"skin": "light",
	"hairColor": "midnight",
	"eyes": "blue",
	"outfitColor": "navy",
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
## Debug only: when true the hero takes no damage. Set by both debug panels. Never saved.
var god_mode: bool = false
var tokens: int = 250
var exp_points: int = 0
var level: int = 1
var buster_level: int = 1
var charge_level: int = 1
var buster_power: int = 10
var custom_speed: float = 8.0
var hp_memory_count: int = 0
var buster_power_count: int = 0
var compute_boost_count: int = 0

# Settings & Theme Configuration
var theme_id: String = "neo_pet"
var encounters_enabled: bool = true
var battery_saver: bool = false
var sfx_volume: float = 1.0
var chirp_enabled: bool = true
var battle_tips_enabled: bool = true   # short how-to-counter tips near the agent during battle

# App Version & Updater Configuration
const APP_VERSION_CODE: int = 12
const APP_VERSION_NAME: String = "1.11"
var update_server_url: String = "http://100.93.198.40:8090"

# Fonts
var font_tech: Font = preload("res://assets/fonts/bahnschrift.ttf")
var font_display: Font = preload("res://assets/fonts/impact.ttf")
var font_mono: Font = preload("res://assets/fonts/consolab.ttf")

const THEMES: Dictionary = {
	"hyper_pop": {
		"name": "HYPER-POP",
		"desc": "Electric Yellow & Toxic Pink",
		"primary": Color(1.0, 0.90, 0.0),       # #FFE600
		"accent": Color(1.0, 0.0, 0.33),        # #FF0055
		"tertiary": Color(0.0, 0.96, 1.0),      # #00F5FF
		"bg": Color(0.047, 0.051, 0.078),       # #0C0D14
		"corner_radius": 4,
		"border_width": 2
	},
	"acid_rave": {
		"name": "ACID RAVE",
		"desc": "Toxic Green & Ultraviolet",
		"primary": Color(0.0, 1.0, 0.4),        # #00FF66
		"accent": Color(0.83, 0.0, 1.0),        # #D400FF
		"tertiary": Color(0.0, 0.94, 1.0),      # #00F0FF
		"bg": Color(0.024, 0.031, 0.055),       # #06080E
		"corner_radius": 14,
		"border_width": 2
	},
	"synthwave": {
		"name": "SYNTHWAVE",
		"desc": "Hot Magenta & Outrun Cyan",
		"primary": Color(1.0, 0.0, 0.5),        # #FF007F
		"accent": Color(0.0, 0.94, 1.0),        # #00F0FF
		"tertiary": Color(1.0, 0.9, 0.0),       # #FFE600
		"bg": Color(0.039, 0.024, 0.071),       # #0A0612
		"corner_radius": 8,
		"border_width": 2
	},
	"neo_pet": {
		"name": "NEO-PET",
		"desc": "Cyber Cyan & Electric Indigo",
		"primary": Color(0.0, 0.9, 1.0),        # #00E5FF
		"accent": Color(0.486, 0.302, 1.0),     # #7C4DFF
		"tertiary": Color(0.463, 1.0, 0.012),   # #76FF03
		"bg": Color(0.024, 0.043, 0.078),       # #060B14
		"corner_radius": 10,
		"border_width": 2
	},
	"tactical_rig": {
		"name": "TACTICAL RIG",
		"desc": "Amber Warning HUD & Radar Green",
		"primary": Color(1.0, 0.624, 0.039),    # #FF9F0A
		"accent": Color(0.188, 0.82, 0.345),    # #30D158
		"tertiary": Color(0.0, 0.9, 1.0),       # #00E5FF
		"bg": Color(0.035, 0.043, 0.055),       # #090B0E
		"corner_radius": 0,
		"border_width": 2
	},
	"eva_mecha": {
		"name": "EVA MECHA",
		"desc": "Emergency Orange & Hazard Yellow",
		"primary": Color(1.0, 0.231, 0.0),      # #FF3B00
		"accent": Color(1.0, 0.839, 0.0),       # #FFD600
		"tertiary": Color(0.0, 0.9, 1.0),       # #00E5FF
		"bg": Color(0.031, 0.027, 0.024),       # #080706
		"corner_radius": 3,
		"border_width": 2
	},
	"one_bit": {
		"name": "1-BIT PUNK",
		"desc": "Phosphor Bone & Matrix Olive",
		"primary": Color(0.878, 0.922, 0.835),  # #E0EBD5
		"accent": Color(0.58, 0.659, 0.525),    # #94A886
		"tertiary": Color(0.36, 0.43, 0.32),    # #5C6E52
		"bg": Color(0.047, 0.063, 0.043),       # #0C100B
		"corner_radius": 0,
		"border_width": 2
	},
	"void_archive": {
		"name": "VOID ARCHIVE",
		"desc": "Amber Monolith & Crimson Relic",
		"primary": Color(1.0, 0.702, 0.0),      # #FFB300
		"accent": Color(0.647, 0.114, 0.278),   # #A51D47
		"tertiary": Color(0.302, 0.816, 0.882), # #4DD0E1
		"bg": Color(0.02, 0.027, 0.067),        # #050711
		"corner_radius": 2,
		"border_width": 2
	},
	# Aliases for backwards compatibility with legacy saves
	"cyan": {
		"name": "NEO-PET (Cyan)",
		"desc": "Cyber Cyan & Electric Indigo",
		"primary": Color(0.0, 0.9, 1.0),
		"accent": Color(0.1, 0.5, 0.9),
		"bg": Color(0.024, 0.043, 0.078),
		"corner_radius": 10,
		"border_width": 2
	},
	"crimson": {
		"name": "EVA MECHA (Crimson)",
		"desc": "Emergency Orange & Hazard Yellow",
		"primary": Color(1.0, 0.231, 0.0),
		"accent": Color(0.9, 0.1, 0.2),
		"bg": Color(0.031, 0.027, 0.024),
		"corner_radius": 3,
		"border_width": 2
	},
	"undernet": {
		"name": "SYNTHWAVE (Deep Net)",
		"desc": "Hot Magenta & Outrun Cyan",
		"primary": Color(1.0, 0.0, 0.5),
		"accent": Color(0.45, 0.15, 0.8),
		"bg": Color(0.039, 0.024, 0.071),
		"corner_radius": 8,
		"border_width": 2
	},
	"gold": {
		"name": "HYPER-POP (Gold)",
		"desc": "Electric Yellow & Toxic Pink",
		"primary": Color(1.0, 0.90, 0.0),
		"accent": Color(0.9, 0.6, 0.1),
		"bg": Color(0.047, 0.051, 0.078),
		"corner_radius": 4,
		"border_width": 2
	}
}

# Prompt Collection (Prompt ID -> quantity owned)
# Starter set gives: Cannon x5, Spread x4, Heal x4
var collection: Dictionary = {
	"Cannon": 5,
	"Spread": 4,
	"Heal": 4,
	"Sword": 2,
	"Barrier": 2,
	"QuickShot": 1,
	"Snooze": 1,
	"Bomb": 1,
	"Jump": 1
}

# 6 Named Custom Loadouts (each holding 5 prompt IDs)
var loadouts: Array = [
	{"name": "Standard", "prompts": ["Cannon", "Cannon", "Spread", "Sword", "Heal"]},
	{"name": "Quick Strike", "prompts": ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"]},
	{"name": "Defense Core", "prompts": ["Barrier", "Snooze", "Sword", "Heal", "Cannon"]},
	{"name": "Slot 4", "prompts": ["Cannon", "Spread", "Heal", "Barrier", "QuickShot"]},
	{"name": "Slot 5", "prompts": ["Cannon", "Cannon", "Spread", "Spread", "Heal"]},
	{"name": "Slot 6", "prompts": ["Cannon", "Sword", "Sword", "Barrier", "Heal"]}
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
	if item["done"] and not bool(item.get("rewarded", false)):
		var w = item.get("weight", 2)
		var token_reward = w * 5
		var exp_reward = w * 15
		totals["todo"] = totals.get("todo", 0) + 1
		award_tokens(token_reward, "To-do completed")
		add_exp(exp_reward)
		add_compute_charge(1)
		boost_sync(2.5)
		item["rewarded"] = true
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

# Tag (Strike/Boost/Patch/Guard/Disrupt) of a prompt by name. Legacy names are normalized by PromptData.
func get_chip_tag(chip_name: String) -> String:
	var t: String = PromptData.tag_of(chip_name)
	return t if t != "" else "Strike"

const RANK_ORDER: Dictionary = {"2": 1, "5": 2, "7": 3, "9": 4, "S": 5}

# --- LOADOUTS & PROMPT INVENTORY ---
func get_active_loadout() -> Dictionary:
	if active_loadout_index >= 0 and active_loadout_index < loadouts.size():
		return loadouts[active_loadout_index]
	return loadouts[0]

func get_active_loadout_prompts() -> Array:
	var lo = get_active_loadout()
	return lo.get("prompts", ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"])

func set_active_loadout(index: int) -> void:
	if index >= 0 and index < loadouts.size():
		active_loadout_index = index
		SaveManager.save_game()

func save_loadout(index: int, name: String, prompts: Array) -> void:
	if index >= 0 and index < loadouts.size():
		var norm_prompts: Array = []
		for pr in prompts:
			norm_prompts.append(PromptData.normalize_name(str(pr)))
		loadouts[index] = {"name": name, "prompts": norm_prompts}
		SaveManager.save_game()

func normalize_collection() -> void:
	var normalized: Dictionary = {}
	for raw_key in collection.keys():
		var qty := int(collection.get(raw_key, 0))
		if qty <= 0:
			continue
		var canon := PromptData.normalize_name(str(raw_key))
		normalized[canon] = int(normalized.get(canon, 0)) + qty
	collection = normalized

func add_prompt_to_collection(prompt_id: String, count: int = 1) -> void:
	var canon := PromptData.normalize_name(prompt_id)
	collection[canon] = int(collection.get(canon, 0)) + count
	SaveManager.save_game()

func consume_prompt_from_collection(prompt_id: String, count: int = 1) -> bool:
	var canon := PromptData.normalize_name(prompt_id)
	var owned := int(collection.get(canon, 0))
	if owned >= count:
		collection[canon] = owned - count
		SaveManager.save_game()
		return true
	return false

func record_wave_rank(wave_key: String, rank: String) -> void:
	if wave_key == "":
		return
	var existing := str(wave_records.get(wave_key, ""))
	if existing == "" and wave_key.is_valid_int():
		var ik := int(wave_key)
		if wave_records.has(ik):
			existing = str(wave_records[ik])
			wave_records.erase(ik)
	if int(RANK_ORDER.get(rank, 0)) > int(RANK_ORDER.get(existing, 0)):
		wave_records[wave_key] = rank
		SaveManager.save_game()
	elif existing != "" and not wave_records.has(wave_key):
		wave_records[wave_key] = existing

# --- THEME & COMBAT STATS ---
func set_theme(new_id: String) -> void:
	if THEMES.has(new_id):
		theme_id = new_id
		theme_changed.emit(theme_id)
		SaveManager.save_game()

func get_current_theme() -> Dictionary:
	return THEMES.get(theme_id, THEMES.get("neo_pet", THEMES["cyan"]))

func get_update_server_url() -> String:
	return update_server_url

func take_damage(amount: int) -> void:
	if god_mode:
		return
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
