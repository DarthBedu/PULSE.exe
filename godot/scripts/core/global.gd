extends Node

signal pet_hp_changed(pet_hp_val: int, pet_max_val: int)

## Global Game & PET State for PULSE
signal stats_changed(hp: int, max_hp: int, tokens: int, exp_pts: int)
signal character_changed(character_id: String)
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
signal graphics_quality_changed(resolved_tier: String)
signal combat_layout_changed(swapped: bool)

enum AppMode { TALK, BATTLE, SHOP, MEMORY }
#manage bottom tab
enum Tab { MAIN = 0, TALK = 1, GRID = 2, NET = 3, AGENT = 4, SETTINGS = 5 }

var current_mode: AppMode = AppMode.TALK
var current_tab: Tab = Tab.MAIN

# Player & Hero Identity
var player_name: String = "Player"
var persona_name: String = "Irene"
var operator_name: String = "Player"
var agent_name: String = "Irene"
var setup_done: bool = false

## Old placeholder names from early builds. A save may still hold them. They are only
## swapped when shown on screen (the save file itself is never changed by this).
const OLD_DEFAULT_NAMES: Array = ["", "Lan", "Mega", "IRIS.EXE"]
const OLD_LOADOUT_NAMES: Dictionary = {"Buster Strike": "Quick Strike"}

## Agent name for the screen: old placeholder names show as the selected character's canon name.
func shown_agent_name() -> String:
	var n: String = agent_name if agent_name != "" else persona_name
	if n in OLD_DEFAULT_NAMES:
		return str(get_character_info().get("name", "Irene"))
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

## Deep Scan intercepts pay EXP for the first SCAN_EXP_PER_DAY wins each day (counted on victory).
const SCAN_EXP_PER_DAY: int = 3
const SCAN_EXP_REWARD: int = 150

func scan_exp_left_today() -> int:
	if str(p2.get("scan_exp_day", "")) != today_key():
		return SCAN_EXP_PER_DAY
	return maxi(0, SCAN_EXP_PER_DAY - int(p2.get("scan_exp_count", 0)))

func note_scan_exp_win() -> void:
	if str(p2.get("scan_exp_day", "")) != today_key():
		p2["scan_exp_day"] = today_key()
		p2["scan_exp_count"] = 0
	p2["scan_exp_count"] = int(p2.get("scan_exp_count", 0)) + 1

func get_gatekeeper_patrol_runs_today() -> int:
	if str(p2.get("gk_patrol_day", "")) != today_key():
		return 0
	return int(p2.get("gk_patrol_runs", 0))

func note_gatekeeper_patrol_win() -> void:
	if str(p2.get("gk_patrol_day", "")) != today_key():
		p2["gk_patrol_day"] = today_key()
		p2["gk_patrol_runs"] = 0
	p2["gk_patrol_runs"] = int(p2.get("gk_patrol_runs", 0)) + 1
	SaveManager.save_game()

func get_gatekeeper_patrol_tier() -> Dictionary:
	var runs := get_gatekeeper_patrol_runs_today()
	if runs < 3:
		return {"tier": "full", "exp_mult": 1.0, "tok_mult": 1.0, "drop": true, "label": "%d/3 FULL" % (3 - runs)}
	if runs < 6:
		return {"tier": "reduced", "exp_mult": 0.25, "tok_mult": 0.50, "drop": false, "label": "%d/3 REDUCED" % (6 - runs)}
	return {"tier": "practice", "exp_mult": 0.0, "tok_mult": 0.0, "drop": false, "label": "PRACTICE (S-RANK)"}

var character_id: String = AgentRoster.DEFAULT_ID

## Slay-the-Spire style prompt pick/cast/win telemetry for balance tuning.
## Schema: { prompt_name: { "casts": int, "wins": int, "losses": int } }
var prompt_telemetry: Dictionary = {}

## Progressive Enemy Library bestiary intel.
## Per virus_id: { "seen": bool, "hit": bool, "damaged_by": bool, "skill_seen": bool, "defeated": bool, "defeats": int }
var enemy_intel: Dictionary = {}

func _normalize_enemy_intel_id(vid: String) -> String:
	return TelemetryIntelService.normalize_enemy_intel_id(vid)

func get_enemy_intel(vid: String) -> Dictionary:
	return TelemetryIntelService.get_enemy_intel(self, vid)

func record_enemy_intel(vid: String, event: String) -> void:
	TelemetryIntelService.record_enemy_intel(self, vid, event)

func record_battle_prompt_telemetry(casts_used, won: bool) -> void:
	TelemetryIntelService.record_battle_prompt_telemetry(self, casts_used, won)

func get_character_id() -> String:
	return AgentRoster.resolve_id(character_id)

func set_character_id(cid: String) -> void:
	var old_name: String = agent_name.strip_edges()
	character_id = AgentRoster.resolve_id(cid)
	var canon_names: Array[String] = ["", "lan", "mega", "iris.exe", "irene", "sera", "rook"]
	if old_name.to_lower() in canon_names:
		var new_canon: String = str(AgentRoster.get_character(character_id).get("name", "Irene"))
		agent_name = new_canon
		persona_name = new_canon
	character_changed.emit(character_id)

func get_ch1_stage() -> String:
	if int(p2.get("story_chapter", 1)) >= 2:
		return "done"
	if p2.has("ch1_stage"):
		var st := str(p2["ch1_stage"])
		# After the loadout purge the story waits for Lv 5, then the Task Sector trial opens.
		if st == "1.3_breach" or st == "1.4_levelup":
			return "1.3_breach" if level >= STORY_GATE_LEVEL else "1.4_levelup"
		return st
	if bool(p2.get("tutorial_reward_paid", false)):
		return "1.2_scan"
	return "1.1_boot"

func set_ch1_stage(stage: String) -> void:
	p2["ch1_stage"] = stage
	SaveManager.save_game()

func is_loadout1_corrupted() -> bool:
	return get_ch1_stage() == "1.3_loadout"

func is_net_shop_online() -> bool:
	return get_ch1_stage() == "done"

func is_stats_tab_unlocked() -> bool:
	if int(p2.get("story_chapter", 1)) >= 2:
		return true
	if get_ch1_stage() in ["done", "1.3_breach"]:
		return true
	if level >= STORY_GATE_LEVEL:
		return true
	return bool(p2.get("stats_tab_unlocked", false))

func is_ch1_4_stats_alloc_required() -> bool:
	return int(p2.get("story_chapter", 1)) == 1 and get_ch1_stage() == "1.3_breach" and not bool(p2.get("ch1_4_cleared", false)) and not bool(p2.get("ch1_4_tile_intro_seen", false)) and get_stat_points_available() > 0

func get_character_info() -> Dictionary:
	return AgentRoster.get_character(get_character_id())

func get_character_portrait() -> Texture2D:
	return AgentRoster.get_portrait(get_character_id())

func get_character_portrait_expr(emotion: String = "neutral", pose: String = "idle", talk_step: int = 0) -> Texture2D:
	return AgentRoster.get_portrait_expression(get_character_id(), emotion, pose, talk_step)

func get_character_model() -> Texture2D:
	return AgentRoster.get_model(get_character_id())

func get_character_battle_frames() -> SpriteFrames:
	return AgentRoster.get_battle_frames(get_character_id())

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
var custom_speed: float = 6.4
var hp_memory_count: int = 0
var buster_power_count: int = 0
var compute_boost_count: int = 0
var bonus_buster_power: int = 0
var bonus_compute_boost: int = 0

func get_total_buster_tier() -> int:
	return buster_power_count + bonus_buster_power

func get_total_compute_mult() -> float:
	var speed_mult := 8.0 / clampf(custom_speed, 4.0, 8.0)
	var boost_mult := 1.0 + 0.15 * float(compute_boost_count + bonus_compute_boost)
	return speed_mult * boost_mult * get_sync_compute_mult()

func get_agent_attack_summary() -> String:
	var tier := get_total_buster_tier()
	match get_character_id():
		"irene":
			var q_shot: int = maxi(1, int(round(float(4 + tier) * 0.45)))
			var g_shot: int = maxi(5, 6 + tier)
			return "4×%d / 8×%d" % [q_shot, g_shot]
		"sera":
			var m_shot: int = 5 + tier
			var c_shot: int = 54 + tier * 5
			return "%d / %d" % [m_shot, c_shot]
		"rook":
			var a_shot: int = maxi(4, int(round(float(6 + tier * 1.5) * 1.35)))
			var b_shot: int = 74 + tier * 6
			return "%d / %d" % [a_shot, b_shot]
		_:
			return "%d / %d" % [4 + tier * 2, 48 + tier * 5]

# Settings & Theme Configuration
var theme_id: String = "warm_dusk"
var calm_bg_enabled: bool = false
signal calm_bg_changed(enabled: bool)
var large_text_enabled: bool = false
signal large_text_changed(enabled: bool)
var encounters_enabled: bool = true
var battery_saver: bool = false
var graphics_quality: String = "auto" # "auto", "low", "medium", "high"
var bgm_enabled: bool = true
var bgm_volume: float = 0.85
var sfx_volume: float = 1.0
var chirp_enabled: bool = true
var battle_tips_enabled: bool = true   # short how-to-counter tips near the agent during battle
var battle_helper_enabled: bool = true # Think-Mode AI term + plain-English helper panel
var swap_combat_buttons: bool = false  # right-handed option: Parry & Shoot on right side
const MAX_COPIES_PER_PROMPT: int = 3
var haptics_enabled: bool = true
var _last_haptic_ms: int = -1000

func set_swap_combat_buttons(val: bool) -> void:
	swap_combat_buttons = val
	combat_layout_changed.emit(val)

func haptic(ms: int, amplitude: float = -1.0) -> void:
	if not haptics_enabled or battery_saver or DisplayServer.get_name() == "headless":
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_haptic_ms < 45:
		return
	_last_haptic_ms = now_ms
	var clamped_ms: int = clampi(ms, 10, 60)
	if amplitude >= 0.0:
		Input.vibrate_handheld(clamped_ms, clampf(amplitude, 0.1, 1.0))
	else:
		Input.vibrate_handheld(clamped_ms)

# App Version & Updater Configuration
const APP_VERSION_CODE: int = 70
const APP_VERSION_NAME: String = "1.69"
const OTA_MANIFEST_FILE_ID: String = "1CLhUx3eWF03H2QPvGkQ7Akw6KoPWNazW"
const OTA_PCK_FILE_ID: String = "1S2gqAlJeMLhDotpRVBSGPztvLRNqc_Mv"
var update_server_url: String = "http://100.93.198.40:8090"

# Fonts (free SIL OFL 1.1 fonts, licence texts in assets/fonts/OFL-*.txt).
# The old Windows fonts (Bahnschrift, Impact, Consolas, Segoe UI Black) may not be shipped in an app,
# so they are no longer used and are left out of the export (export_presets.cfg exclude_filter).
var font_tech: Font = preload("res://assets/fonts/Barlow-Medium.ttf")               # body / UI (was Bahnschrift)
var font_display: Font = preload("res://assets/fonts/Anton-Regular.ttf")            # heavy display (was Impact)
var font_mono: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")          # numbers / tags (was Consolas Bold)

const THEMES: Dictionary = {
	"warm_dusk": {
		"name": "WARM DUSK",
		"desc": "PULSE Signature: Twilight Slate, Lantern Amber & Dusk Teal",
		"primary": Color(0.941, 0.678, 0.302),    # #F0AD4D Warm Lantern Amber
		"accent": Color(0.239, 0.722, 0.690),     # #3DB8B0 Dusk Teal
		"tertiary": Color(0.839, 0.400, 0.490),   # #D6667D Dusty Coral Rose
		"bg": Color(0.118, 0.122, 0.176),         # #1E1F2D Warm Dusk Slate (easy on eyes)
		"surface": Color(0.157, 0.165, 0.231),    # #282A3B Elevated Dusk Stone
		"ink": Color(0.106, 0.118, 0.212),        # #1B1E36 Universal Crisp Ink Outline
		"text": Color(0.929, 0.902, 0.851),       # #EDE6D9 Soft Warm Cream (anti-glare)
		"text_muted": Color(0.710, 0.690, 0.765), # #B5B0C3 Readable Dusk Lavender-Grey
		"corner_radius": 6,
		"border_width": 2
	},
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
		"desc": "Hot Magenta & Retro Cyan",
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
		"name": "REDLINE MECHA",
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
		"name": "REDLINE MECHA (Crimson)",
		"desc": "Emergency Orange & Hazard Yellow",
		"primary": Color(1.0, 0.231, 0.0),
		"accent": Color(0.9, 0.1, 0.2),
		"bg": Color(0.031, 0.027, 0.024),
		"corner_radius": 3,
		"border_width": 2
	},
	"undernet": {
		"name": "SYNTHWAVE (Deep Net)",
		"desc": "Hot Magenta & Retro Cyan",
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
# Starter set gives 10 prompts matching Iris's local-cache gift; battles consume them and loot/shop restock.
var collection: Dictionary = {
	"Cannon": 3,
	"Spread": 2,
	"Sword": 2,
	"Heal": 2,
	"Barrier": 1
}

const MAX_LOADOUT_PROMPTS: int = 10

# 6 Named Custom Loadouts (each holding up to 10 prompt IDs)
var loadouts: Array = [
	{"name": "Standard", "prompts": ["Cannon", "Cannon", "Cannon", "Spread", "Spread", "Sword", "Sword", "Heal", "Heal", "Barrier"]},
	{"name": "Quick Strike", "prompts": ["Cannon", "QuickShot", "Spread", "Sword", "Heal", "Barrier", "Cannon", "QuickShot", "Spread", "Heal"]},
	{"name": "Defense Core", "prompts": ["Barrier", "Heal", "Sword", "Cannon", "Spread", "Barrier", "Heal", "Cannon", "Sword", "QuickShot"]},
	{"name": "Slot 4", "prompts": ["Cannon", "Spread", "Heal", "Barrier", "Sword", "Cannon", "Spread", "Heal", "QuickShot", "Sword"]},
	{"name": "Slot 5", "prompts": ["Cannon", "Cannon", "Spread", "Spread", "Heal", "QuickShot", "Sword", "Barrier", "Cannon", "Heal"]},
	{"name": "Slot 6", "prompts": ["Cannon", "Sword", "Sword", "Barrier", "Heal", "Spread", "QuickShot", "Cannon", "Sword", "Heal"]}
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
	{"id": "t3", "text": "Clear first PULSE app infection", "weight": 2, "done": false, "created_at": 1700000002}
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
var pet_hp: int = 100
const SNACK_TOKEN_COST: int = 15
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
	Engine.max_fps = int(get_graphics_profile().get("max_fps", 0))
	print("[PULSE] Global Core Initialized. Target: ", persona_name, " | GFX: ", get_effective_graphics_tier())

func detect_device_graphics_tier() -> String:
	return TelemetryIntelService.detect_device_graphics_tier()

func get_effective_graphics_tier() -> String:
	if battery_saver:
		return "low"
	if graphics_quality in ["low", "medium", "high"]:
		return graphics_quality
	return TelemetryIntelService.detect_device_graphics_tier()

func get_graphics_profile() -> Dictionary:
	return TelemetryIntelService.get_graphics_profile(get_effective_graphics_tier())

func set_graphics_quality(mode: String) -> void:
	var norm := mode.to_lower()
	if norm not in ["auto", "low", "medium", "high"]:
		norm = "auto"
	graphics_quality = norm
	Engine.max_fps = int(get_graphics_profile().get("max_fps", 0))
	graphics_quality_changed.emit(get_effective_graphics_tier())

# --- NAVIGATION ---
func set_tab(tab: Tab) -> void:
	current_tab = tab
	tab_changed.emit(int(tab))

# --- REWARD & STAT ENGINE ---
func award_tokens(amount: int, reason: String = "") -> void:
	tokens += amount
	stats_changed.emit(hp, max_hp, tokens, exp_points)
	print("[PULSE] Awarded %d tokens (%s). Total: %d" % [amount, reason, tokens])

func add_tokens(amount: int, reason: String = "Adjustment") -> void:
	award_tokens(amount, reason)

func get_required_exp(lvl: int) -> int:
	return int(100.0 * pow(float(lvl), 1.25))

# --- AGENT UPGRADES (AGENT > STATS) ---
# Every level gives STAT_POINTS_PER_LEVEL points to spend. Allocations live in p2["stat_alloc"].
# VIT is baked into max_hp when bought (and removed again on reset); the rest are read in battle.
const STAT_POINTS_PER_LEVEL: int = 3
const STORY_GATE_LEVEL: int = 4
const STAT_RESET_COST: int = 100
const STAT_DEFS: Array[Dictionary] = [
	{"key": "vit", "name": "INTEGRITY", "icon": "⊕", "desc": "+8 Max HP per point", "max": 30},
	{"key": "atk", "name": "ATTACK", "icon": "◆", "desc": "+3% damage per point", "max": 30},
	{"key": "crit", "name": "CRITICAL", "icon": "★", "desc": "+1% chance of x2 hit per point", "max": 25},
	{"key": "def", "name": "DEFENSE", "icon": "◇", "desc": "-2% damage taken per point", "max": 20},
	{"key": "strike_atk", "name": "STRIKE ATTACK", "icon": "▲", "desc": "+5% damage with Strike prompts", "max": 20},
	{"key": "disrupt_atk", "name": "DISRUPT ATTACK", "icon": "⚡", "desc": "+5% damage with Disrupt prompts", "max": 20},
	{"key": "strike_res", "name": "STRIKE RESIST", "icon": "◈", "desc": "-4% damage from Strike enemies", "max": 15},
	{"key": "disrupt_res", "name": "DISRUPT RESIST", "icon": "◇", "desc": "-4% damage from Disrupt enemies", "max": 15},
]
const STAT_HP_PER_POINT: int = 8

func get_stat_alloc() -> Dictionary:
	var a = p2.get("stat_alloc", {})
	return a if a is Dictionary else {}

func get_stat(key: String) -> int:
	return int(get_stat_alloc().get(key, 0))

func get_stat_points_spent() -> int:
	var n := 0
	for v in get_stat_alloc().values():
		n += int(v)
	return n

func get_stat_points_total() -> int:
	return maxi(0, level - 1) * STAT_POINTS_PER_LEVEL

func get_stat_points_available() -> int:
	return maxi(0, get_stat_points_total() - get_stat_points_spent())

func spend_stat_point(key: String) -> bool:
	var def_max := 0
	for d in STAT_DEFS:
		if str(d["key"]) == key:
			def_max = int(d["max"])
	if def_max <= 0 or get_stat_points_available() <= 0 or get_stat(key) >= def_max:
		return false
	var a: Dictionary = get_stat_alloc().duplicate()
	a[key] = int(a.get(key, 0)) + 1
	p2["stat_alloc"] = a
	if key == "vit":
		max_hp += STAT_HP_PER_POINT
		hp = mini(max_hp, hp + STAT_HP_PER_POINT)
		pet_hp = mini(max_hp, pet_hp + STAT_HP_PER_POINT)
		pet_hp_changed.emit(pet_hp, max_hp)
	stats_changed.emit(hp, max_hp, tokens, exp_points)
	SaveManager.save_game()
	return true

func reset_stat_points() -> bool:
	if tokens < STAT_RESET_COST or get_stat_points_spent() == 0:
		return false
	tokens -= STAT_RESET_COST
	max_hp = maxi(20, max_hp - get_stat("vit") * STAT_HP_PER_POINT)
	hp = mini(hp, max_hp)
	pet_hp = mini(pet_hp, max_hp)
	p2["stat_alloc"] = {}
	pet_hp_changed.emit(pet_hp, max_hp)
	stats_changed.emit(hp, max_hp, tokens, exp_points)
	SaveManager.save_game()
	return true

func get_battle_max_hp() -> int:
	return ModService.get_battle_max_hp()

func stat_dmg_mult() -> float:
	if LevelManager != null:
		return float(LevelManager.get_effective_stats("active").get("dmg_mult", 1.0))
	return 1.0 + 0.03 * float(get_stat("atk")) + float(ModService.get_combat_bonuses().get("dmg_mult", 0.0))

func stat_crit_chance() -> float:
	if LevelManager != null:
		return float(LevelManager.get_effective_stats("active").get("crit_chance", 0.0))
	return clampf(0.01 * float(get_stat("crit")) + float(ModService.get_combat_bonuses().get("crit_chance", 0.0)), 0.0, 0.85)

func stat_def_mult() -> float:
	if LevelManager != null:
		return float(LevelManager.get_effective_stats("active").get("def_mult", 1.0))
	return maxf(0.25, 1.0 - 0.02 * float(get_stat("def")) - float(ModService.get_combat_bonuses().get("def", 0.0)))

func stat_elem_atk_mult(tag: String) -> float:
	if LevelManager != null:
		var eff: Dictionary = LevelManager.get_effective_stats("active")
		match tag.to_lower():
			"strike": return float(eff.get("strike_atk_mult", 1.0))
			"disrupt": return float(eff.get("disrupt_atk_mult", 1.0))
		return 1.0
	var mb: Dictionary = ModService.get_combat_bonuses()
	match tag.to_lower():
		"strike": return 1.0 + 0.05 * float(get_stat("strike_atk")) + float(mb.get("strike_atk", 0.0))
		"disrupt": return 1.0 + 0.05 * float(get_stat("disrupt_atk")) + float(mb.get("disrupt_atk", 0.0))
	return 1.0

func stat_elem_res_mult(element: String) -> float:
	if LevelManager != null:
		var eff: Dictionary = LevelManager.get_effective_stats("active")
		match element.to_lower():
			"strike": return float(eff.get("strike_res_mult", 1.0))
			"disrupt": return float(eff.get("disrupt_res_mult", 1.0))
		return 1.0
	var mb: Dictionary = ModService.get_combat_bonuses()
	match element.to_lower():
		"strike": return maxf(0.25, 1.0 - 0.04 * float(get_stat("strike_res")) - float(mb.get("strike_res", 0.0)))
		"disrupt": return maxf(0.25, 1.0 - 0.04 * float(get_stat("disrupt_res")) - float(mb.get("disrupt_res", 0.0)))
	return 1.0

func get_level_cap() -> int:
	if StoryManager and StoryManager.has_method("get_level_cap"):
		return StoryManager.get_level_cap()
	return 5

func add_exp(amount: int) -> Dictionary:
	exp_points += amount
	var leveled_up = false
	var levels_gained = 0
	var hp_gained = 0
	var cap := get_level_cap()
	var overflow_tokens := 0

	while level < cap and exp_points >= get_required_exp(level):
		exp_points -= get_required_exp(level)
		level += 1
		max_hp += 5
		hp = max_hp
		custom_speed = maxf(4.0, custom_speed - 0.15)
		leveled_up = true
		levels_gained += 1
		hp_gained += 5

	if level >= cap and exp_points > 0:
		overflow_tokens = maxi(1, int(exp_points / 10))
		exp_points = 0
		award_tokens(overflow_tokens, "Level Cap Overflow")

	if leveled_up:
		if hp_gained > 0:
			restore_pet_hp(hp_gained)
		level_up.emit(level, {"hp": hp_gained, "levels": levels_gained})
		SoundManager.play_advance()

	stats_changed.emit(hp, max_hp, tokens, exp_points)
	SaveManager.save_game()
	return {"leveled_up": leveled_up, "new_level": level, "hp_gained": hp_gained, "at_cap": level >= cap, "overflow_tokens": overflow_tokens}

func boost_sync(amount: float) -> void:
	sync_rate = clampf(sync_rate + amount, 0.0, 100.0)
	mood_name = "happy" if amount > 0.0 else "neutral"
	pet_sync_changed.emit(sync_rate)
	pet_mood_changed.emit(mood_name)
	recalculate_fuel()
	SaveManager.save_game()

func get_sync_compute_mult() -> float:
	if sync_rate >= 80.0:
		return 1.15
	if sync_rate < 50.0:
		return 0.85
	return 1.0

const PORT_IN_HP_STAKE: int = 20

func get_port_in_stake() -> int:
	return PORT_IN_HP_STAKE

func can_afford_port_in() -> bool:
	return pet_hp >= get_port_in_stake()

func stake_pet_hp_for_port_in() -> int:
	var stake := get_port_in_stake()
	pet_hp = maxi(0, pet_hp - stake)
	pet_hp_changed.emit(pet_hp, max_hp)
	SaveManager.save_game()
	return stake

func return_pet_hp_stake(stake: int, battle_hp_ratio: float) -> int:
	var ret := int(round(float(stake) * clampf(battle_hp_ratio, 0.0, 1.0)))
	if ret > 0:
		pet_hp = mini(max_hp, pet_hp + ret)
	pet_hp_changed.emit(pet_hp, max_hp)
	SaveManager.save_game()
	return ret

func restore_pet_hp(amount: int) -> int:
	var before := pet_hp
	pet_hp = mini(max_hp, pet_hp + maxi(0, amount))
	var healed := pet_hp - before
	if healed > 0:
		pet_hp_changed.emit(pet_hp, max_hp)
		SaveManager.save_game()
	return healed

func unlock_scrap(scrap_id: String) -> void:
	if not scraps_found.has(scrap_id):
		scraps_found.append(scrap_id)
		scrap_unlocked.emit(scrap_id)
		award_tokens(15, "Scrap %s Decoded" % scrap_id)
		SaveManager.save_game()

# --- ASSISTANT & FUEL ENGINE ---
func _consume_daily_reward_slot(kind: String) -> bool:
	return PetOrganizerService.consume_daily_reward_slot(self, kind)

func ensure_daily_quests() -> void:
	PetOrganizerService.ensure_daily_quests(self)

func record_quest_progress(kind: String, amount: int = 1) -> void:
	PetOrganizerService.record_quest_progress(self, kind, amount)

func add_todo(text: String, weight: int = 34) -> void:
	PetOrganizerService.add_todo(self, text, weight)

func toggle_todo(id_or_idx) -> void:
	PetOrganizerService.toggle_todo(self, id_or_idx)

func add_reminder(title: String, due_ts = 0) -> void:
	PetOrganizerService.add_reminder(self, title, due_ts)

func add_day_log(mood_or_summary: String, summary: String = "") -> void:
	PetOrganizerService.add_day_log(self, mood_or_summary, summary)

func add_note(title_or_body: String, body: String = "") -> void:
	PetOrganizerService.add_note(self, title_or_body, body)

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
	PetOrganizerService.recalculate_fuel(self)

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
	var lo := get_active_loadout()
	if is_loadout1_corrupted() and active_loadout_index == 0 and loadouts.size() > 1:
		lo = loadouts[1]
	var raw: Array = lo.get("prompts", ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"])
	var out: Array = []
	var used: Dictionary = {}
	for item in raw:
		if out.size() >= MAX_LOADOUT_PROMPTS:
			break
		var canon := PromptData.normalize_name(str(item))
		var cnt: int = int(used.get(canon, 0))
		if cnt >= MAX_COPIES_PER_PROMPT:
			continue
		out.append(canon)
		used[canon] = cnt + 1
	if out.is_empty():
		out.append("Cannon")
	return out

func get_battle_spawnable_loadout_prompts(enforce_stock: bool = true) -> Array:
	var blueprint: Array = get_active_loadout_prompts()
	if not enforce_stock:
		return blueprint.duplicate()
	var out: Array = []
	var used: Dictionary = {}
	for item in blueprint:
		var canon: String = PromptData.normalize_name(str(item))
		var stock: int = get_prompt_stock(canon)
		var cnt: int = int(used.get(canon, 0))
		if cnt < stock:
			out.append(canon)
			used[canon] = cnt + 1
	return out

func set_active_loadout(index: int) -> void:
	if index >= 0 and index < loadouts.size():
		active_loadout_index = index
		SaveManager.save_game()

func save_loadout(index: int, name: String, prompts: Array) -> void:
	if index >= 0 and index < loadouts.size():
		var norm_prompts: Array = []
		var counts: Dictionary = {}
		for pr in prompts:
			if norm_prompts.size() >= MAX_LOADOUT_PROMPTS:
				break
			var cid: String = PromptData.normalize_name(str(pr))
			var cnt: int = int(counts.get(cid, 0))
			if cnt >= MAX_COPIES_PER_PROMPT:
				continue
			norm_prompts.append(cid)
			counts[cid] = cnt + 1
		loadouts[index] = {"name": name, "prompts": norm_prompts}
		SaveManager.save_game()

func get_prompt_stock(prompt_id: String) -> int:
	var canon := PromptData.normalize_name(prompt_id)
	return int(collection.get(canon, 0))

func normalize_collection() -> void:
	var normalized: Dictionary = {}
	for raw_key in collection.keys():
		var qty := int(collection.get(raw_key, 0))
		if qty <= 0:
			continue
		var canon := PromptData.normalize_name(str(raw_key))
		normalized[canon] = int(normalized.get(canon, 0)) + qty
	collection = normalized
	PromptUpgradeService.ensure_unlocked_from_inventory()

func add_prompt_to_collection(prompt_id: String, count: int = 1) -> void:
	var canon := PromptData.normalize_name(prompt_id)
	PromptUpgradeService.unlock_prompt(canon)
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

func record_wave_rank(wave_idx, new_rank: String) -> void:
	TelemetryIntelService.record_wave_rank(self, wave_idx, new_rank)

# --- THEME & COMBAT STATS ---
func set_theme(new_id: String) -> void:
	if THEMES.has(new_id):
		theme_id = new_id
		theme_changed.emit(theme_id)
		SaveManager.save_game()

func set_calm_bg_enabled(val: bool) -> void:
	calm_bg_enabled = val
	calm_bg_changed.emit(val)
	SaveManager.save_game()

func set_large_text_enabled(val: bool) -> void:
	large_text_enabled = val
	large_text_changed.emit(val)
	SaveManager.save_game()

func get_current_theme() -> Dictionary:
	return THEMES.get(theme_id, THEMES.get("warm_dusk", THEMES["neo_pet"]))

func get_update_server_url() -> String:
	return update_server_url

func get_ota_manifest_url() -> String:
	return "https://drive.usercontent.google.com/download?id=%s&export=download&confirm=t" % OTA_MANIFEST_FILE_ID

func take_damage(amount: int) -> void:
	if god_mode:
		return
	hp = maxi(0, hp - amount)
	stats_changed.emit(hp, max_hp, tokens, exp_points)
	if hp <= 0:
		print("[PULSE] Emergency Jack-Out Triggered!")

func heal_hp(amount: int) -> void:
	hp = mini(get_battle_max_hp(), hp + amount)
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


const SECTOR_S_RANK_BOUNTY_TOKENS: int = 100
const SECTOR_FIRST_CLEAR_BOUNTIES: Dictionary = {
	"0": {"tokens": 120, "max_hp": 10, "buster": 0, "compute": 0, "sync": 15.0, "label": "+120 Tk • +10 Max HP • Net Prompt Shop ONLINE"},
	"2": {"tokens": 180, "max_hp": 15, "buster": 1, "compute": 0, "sync": 10.0, "label": "+180 Tk • +15 Max HP • +2 Pulse DMG"},
	"3": {"tokens": 240, "max_hp": 15, "buster": 0, "compute": 1, "sync": 10.0, "label": "+240 Tk • +15 Max HP • +15% Compute Speed"},
	"4": {"tokens": 300, "max_hp": 20, "buster": 1, "compute": 0, "sync": 10.0, "label": "+300 Tk • +20 Max HP • +2 Pulse DMG"},
	"5": {"tokens": 500, "max_hp": 30, "buster": 1, "compute": 1, "sync": 20.0, "label": "+500 Tk • +30 Max HP • +2 Pulse DMG • Core Master"},
}

func is_sector_first_clear_claimed(wave_key: String) -> bool:
	var d: Dictionary = p2.get("sector_first_clears", {})
	return bool(d.get(wave_key, false))

func claim_sector_first_clear(wave_key: String) -> Dictionary:
	if not SECTOR_FIRST_CLEAR_BOUNTIES.has(wave_key) or is_sector_first_clear_claimed(wave_key):
		return {}
	var b: Dictionary = SECTOR_FIRST_CLEAR_BOUNTIES[wave_key]
	var d: Dictionary = p2.get("sector_first_clears", {}).duplicate()
	d[wave_key] = true
	p2["sector_first_clears"] = d
	var tk := int(b.get("tokens", 0))
	if tk > 0:
		tokens += tk
	var hp_up := int(b.get("max_hp", 0))
	if hp_up > 0:
		max_hp += hp_up
		hp = max_hp
		restore_pet_hp(hp_up)
	var b_up := int(b.get("buster", 0))
	if b_up > 0:
		buster_power += b_up * 2
		bonus_buster_power += b_up
	var c_up := int(b.get("compute", 0))
	if c_up > 0:
		bonus_compute_boost += c_up
	var s_up := float(b.get("sync", 0.0))
	if s_up > 0.0:
		sync_rate = clampf(sync_rate + s_up, 0.0, 100.0)
		pet_sync_changed.emit(sync_rate)
	stats_changed.emit(hp, max_hp, tokens, exp_points)
	SaveManager.save_game()
	return b

func is_sector_s_bounty_claimed(wave_key: String) -> bool:
	var d: Dictionary = p2.get("sector_s_bonuses", {})
	return bool(d.get(wave_key, false))

func claim_sector_s_bounty(wave_key: String) -> int:
	if not SECTOR_FIRST_CLEAR_BOUNTIES.has(wave_key) or is_sector_s_bounty_claimed(wave_key):
		return 0
	var d: Dictionary = p2.get("sector_s_bonuses", {}).duplicate()
	d[wave_key] = true
	p2["sector_s_bonuses"] = d
	tokens += SECTOR_S_RANK_BOUNTY_TOKENS
	stats_changed.emit(hp, max_hp, tokens, exp_points)
	SaveManager.save_game()
	return SECTOR_S_RANK_BOUNTY_TOKENS
