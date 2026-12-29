extends RefCounted
class_name ModDB

## Static registry of Agent MODs, RAM budget rules, and category diminishing returns.

const MAX_COMBAT_SLOTS: int = 5
const MAX_MOD_LEVEL: int = 3
const BASE_RAM_KB: int = 48
const RAM_PER_LEVEL_KB: int = 16
const SAME_CATEGORY_DIM_MULT: float = 0.75

const CATEGORIES: Dictionary = {
	"hp": {"label": "HP", "color": Color(0.35, 0.92, 0.58)},
	"shield": {"label": "SHIELD", "color": Color(0.35, 0.85, 1.0)},
	"attack": {"label": "ATTACK", "color": Color(1.0, 0.48, 0.42)},
	"elements": {"label": "ELEMENTS", "color": Color(1.0, 0.78, 0.32)},
	"stats": {"label": "STATS", "color": Color(0.78, 0.56, 1.0)},
	"pass": {"label": "PASS", "color": Color(0.95, 0.84, 0.42)},
}

const MODS: Dictionary = {
	"vital_patch": {
		"id": "vital_patch",
		"name": "Vital Patch",
		"category": "hp",
		"ram_kb": 32,
		"price": 120,
		"upgrade_costs": [140, 220],
		"desc": "Expands Cyber-PET core integrity.",
		"levels": [
			{"max_hp": 30},
			{"max_hp": 50},
			{"max_hp": 75},
		],
	},
	"barrier_shell": {
		"id": "barrier_shell",
		"name": "Barrier Shell",
		"category": "shield",
		"ram_kb": 48,
		"price": 160,
		"upgrade_costs": [180, 280],
		"desc": "Deploys an energy barrier at battle start.",
		"levels": [
			{"barrier_sec": 4.0},
			{"barrier_sec": 6.0},
			{"barrier_sec": 8.0},
		],
	},
	"pulse_amp": {
		"id": "pulse_amp",
		"name": "Pulse Amp",
		"category": "attack",
		"ram_kb": 48,
		"price": 160,
		"upgrade_costs": [180, 280],
		"desc": "Boosts all Agent attack damage.",
		"levels": [
			{"dmg_mult": 0.12},
			{"dmg_mult": 0.20},
			{"dmg_mult": 0.30},
		],
	},
	"strike_coil": {
		"id": "strike_coil",
		"name": "Strike Coil",
		"category": "elements",
		"ram_kb": 32,
		"price": 140,
		"upgrade_costs": [160, 240],
		"desc": "Amplifies Strike output and Strike resistance.",
		"levels": [
			{"strike_atk": 0.15, "strike_res": 0.10},
			{"strike_atk": 0.25, "strike_res": 0.16},
			{"strike_atk": 0.35, "strike_res": 0.22},
		],
	},
	"disrupt_coil": {
		"id": "disrupt_coil",
		"name": "Disrupt Coil",
		"category": "elements",
		"ram_kb": 32,
		"price": 140,
		"upgrade_costs": [160, 240],
		"desc": "Amplifies Disrupt output and Disrupt resistance.",
		"levels": [
			{"disrupt_atk": 0.15, "disrupt_res": 0.10},
			{"disrupt_atk": 0.25, "disrupt_res": 0.16},
			{"disrupt_atk": 0.35, "disrupt_res": 0.22},
		],
	},
	"crit_tuner": {
		"id": "crit_tuner",
		"name": "Crit Tuner",
		"category": "stats",
		"ram_kb": 32,
		"price": 140,
		"upgrade_costs": [160, 240],
		"desc": "Sharpens critical rate and hull defense.",
		"levels": [
			{"crit_chance": 0.08, "def": 0.05},
			{"crit_chance": 0.14, "def": 0.08},
			{"crit_chance": 0.20, "def": 0.12},
		],
	},
	"undernet_pass": {
		"id": "undernet_pass",
		"name": "Undernet Pass",
		"category": "pass",
		"ram_kb": 0,
		"price": 0,
		"grant_only": true,
		"desc": "Encrypted alley key granting entry to the Undernet to meet Noir.",
		"levels": [{}],
	},
}

static func get_max_ram_kb(lvl: int) -> int:
	return BASE_RAM_KB + maxi(1, lvl) * RAM_PER_LEVEL_KB

static func get_mod(id: String) -> Dictionary:
	var raw: Variant = MODS.get(id, {})
	return (raw as Dictionary).duplicate(true) if raw is Dictionary else {}

static func get_combat_mod_ids() -> Array[String]:
	var out: Array[String] = []
	for k in MODS.keys():
		var m: Dictionary = MODS[k]
		if str(m.get("category", "")) != "pass":
			out.append(str(k))
	return out

static func get_pass_mod_ids() -> Array[String]:
	var out: Array[String] = []
	for k in MODS.keys():
		var m: Dictionary = MODS[k]
		if str(m.get("category", "")) == "pass":
			out.append(str(k))
	return out

static func get_level_stats(id: String, lvl: int) -> Dictionary:
	var m: Dictionary = get_mod(id)
	var levels: Array = m.get("levels", [])
	if levels.is_empty():
		return {}
	var idx: int = clampi(lvl - 1, 0, levels.size() - 1)
	var s: Variant = levels[idx]
	return (s as Dictionary).duplicate(true) if s is Dictionary else {}

static func get_upgrade_cost(id: String, cur_lvl: int) -> int:
	var m: Dictionary = get_mod(id)
	var costs: Array = m.get("upgrade_costs", [])
	var idx: int = cur_lvl - 1
	if idx >= 0 and idx < costs.size():
		return int(costs[idx])
	return 0

static func format_effects(id: String, lvl: int, dim_mult: float = 1.0) -> String:
	var stats: Dictionary = get_level_stats(id, lvl)
	if stats.is_empty():
		return str(get_mod(id).get("desc", ""))
	var parts: Array[String] = []
	if stats.has("max_hp"):
		parts.append("+%d Max HP" % int(round(float(stats["max_hp"]) * dim_mult)))
	if stats.has("barrier_sec"):
		parts.append("%.1fs Start Barrier" % (float(stats["barrier_sec"]) * dim_mult))
	if stats.has("dmg_mult"):
		parts.append("+%d%% Attack DMG" % int(round(float(stats["dmg_mult"]) * dim_mult * 100.0)))
	if stats.has("strike_atk"):
		parts.append("+%d%% Strike ATK" % int(round(float(stats["strike_atk"]) * dim_mult * 100.0)))
	if stats.has("strike_res"):
		parts.append("+%d%% Strike RES" % int(round(float(stats["strike_res"]) * dim_mult * 100.0)))
	if stats.has("disrupt_atk"):
		parts.append("+%d%% Disrupt ATK" % int(round(float(stats["disrupt_atk"]) * dim_mult * 100.0)))
	if stats.has("disrupt_res"):
		parts.append("+%d%% Disrupt RES" % int(round(float(stats["disrupt_res"]) * dim_mult * 100.0)))
	if stats.has("crit_chance"):
		parts.append("+%d%% Crit" % int(round(float(stats["crit_chance"]) * dim_mult * 100.0)))
	if stats.has("def"):
		parts.append("+%d%% DEF" % int(round(float(stats["def"]) * dim_mult * 100.0)))
	return ", ".join(parts)
