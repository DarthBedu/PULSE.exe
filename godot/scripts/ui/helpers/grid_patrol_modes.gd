extends RefCounted
class_name GridPatrolModes

## Stateless helper owning Daily Patrol rotation themes, reward-claim checks,
## Gatekeeper/Tutorial/Sector-Scan battle configs, and scan sweep stamina.

const MAX_SCAN_SWEEPS: int = 3
const SCAN_REFRESH_SECONDS: int = 3600

static func daily_rotation_index() -> int:
	var day: String = Global.today_key()
	var h: int = 0
	for i in range(day.length()):
		h += day.unicode_at(i)
	return h % 3

static func get_daily_theme_meta() -> Dictionary:
	match daily_rotation_index():
		0:
			return {"icon": "▲", "short": "MAGMA", "hard_short": "MAGMA CORE"}
		1:
			return {"icon": "⊗", "short": "TOXIC", "hard_short": "TOXIC SWARM"}
		_:
			return {"icon": "◇", "short": "CRYO", "hard_short": "CRYO BREACH"}

static func daily_claimed_today() -> bool:
	return str(Global.p2.get("daily_patrol_day", "")) == Global.today_key()

static func daily_hard_claimed_today() -> bool:
	return str(Global.p2.get("daily_hard_day", "")) == Global.today_key()

static func tutorial_reward_done() -> bool:
	if bool(Global.p2.get("tutorial_reward_paid", false)):
		return true
	for td in Global.todos:
		if td is Dictionary and str((td as Dictionary).get("id", "")) == "t2" and bool((td as Dictionary).get("done", false)):
			return true
	return false

static func format_daily_button_text(is_hard: bool) -> String:
	var meta: Dictionary = get_daily_theme_meta()
	var icon: String = str(meta["icon"])
	if is_hard:
		var hard_short: String = str(meta["hard_short"])
		if daily_hard_claimed_today():
			return "↻ DAILY HARD // %s (+45 Tk)" % hard_short
		return "%s DAILY HARD // %s (+110 Tk)" % [icon, hard_short]
	var short_lbl: String = str(meta["short"])
	if daily_claimed_today():
		return "↻ DAILY PATROL // %s (+30 Tk)" % short_lbl
	return "%s DAILY PATROL // %s (+65 Tk)" % [icon, short_lbl]

static func build_daily_config() -> Dictionary:
	var rot: int = daily_rotation_index()
	var config: Dictionary = {}
	match rot:
		0:
			config = {
				"id": "daily_encounter",
				"area": "task",
				"name": "DAILY PATROL // MAGMA",
				"enemies": [["klaxon", 4, 0], ["husk", 5, 2]],
				"traps": {"1,1": "lava", "0,2": "heal", "2,0": "lava", "4,1": "spike"},
				"reward": "Tensor Beam",
				"tokens": 65,
				"exp": 320
			}
		1:
			config = {
				"id": "daily_encounter",
				"area": "task",
				"name": "DAILY PATROL // TOXIC",
				"enemies": [["blotch", 4, 0], ["adware", 5, 2]],
				"traps": {"1,0": "poison", "1,2": "poison", "0,1": "heal"},
				"reward": "Tensor Beam",
				"tokens": 65,
				"exp": 320
			}
		_:
			config = {
				"id": "daily_encounter",
				"area": "task",
				"name": "DAILY PATROL // CRYO",
				"enemies": [["drone", 4, 0], ["trojan", 5, 2]],
				"traps": {"1,1": "ice", "0,0": "ice", "2,2": "overclock"},
				"reward": "Tensor Beam",
				"tokens": 65,
				"exp": 320
			}
	if daily_claimed_today():
		config["name"] = "DAILY PATROL // FARM"
		config["reward"] = "Cannon"
		config["tokens"] = 30
		config["exp"] = 120
	return config

static func build_daily_hard_config() -> Dictionary:
	var rot: int = daily_rotation_index()
	var config: Dictionary = {}
	match rot:
		0:
			config = {
				"id": "daily_hard_encounter",
				"area": "task",
				"name": "DAILY HARD // MAGMA CORE",
				"enemies": [["tank", 4, 0], ["phishing", 5, 1], ["klaxon", 4, 2]],
				"traps": {"0,1": "lava", "1,0": "lava", "1,2": "lava", "2,1": "overclock"},
				"reward": "Breaker",
				"tokens": 110,
				"exp": 480
			}
		1:
			config = {
				"id": "daily_hard_encounter",
				"area": "task",
				"name": "DAILY HARD // TOXIC SWARM",
				"enemies": [["snoozle", 4, 0], ["ransomware", 5, 1], ["blotch", 4, 2]],
				"traps": {"0,0": "poison", "1,1": "poison", "2,2": "poison", "0,2": "heal"},
				"reward": "Breaker",
				"tokens": 110,
				"exp": 480
			}
		_:
			config = {
				"id": "daily_hard_encounter",
				"area": "task",
				"name": "DAILY HARD // CRYO BREACH",
				"enemies": [["husk", 4, 0], ["drone", 5, 1], ["spike", 4, 2]],
				"traps": {"0,1": "ice", "1,0": "ice", "1,2": "ice", "2,0": "shield_node"},
				"reward": "Breaker",
				"tokens": 110,
				"exp": 480
			}
	if daily_hard_claimed_today():
		config["name"] = "DAILY HARD // FARM"
		config["reward"] = "Spread"
		config["tokens"] = 45
		config["exp"] = 180
	return config

static func build_tutorial_config() -> Dictionary:
	var config: Dictionary = {
		"id": "tutorial_trojan",
		"area": "task",
		"name": "GUIDED CALIBRATION // TROJAN",
		"enemies": [["trojan_tut", 4, 1]],
		"traps": {},
		"reward": "Token Stream",
		"tokens": 20,
		"exp": 110,
		"is_tutorial": true
	}
	if tutorial_reward_done():
		config["reward"] = ""
		config["tokens"] = 0
		config["exp"] = 0
	return config

static func build_gatekeeper_config(is_patrol: bool) -> Dictionary:
	var gk_tok: int = 65
	var gk_exp: int = 240
	var gk_drop: String = "Cannon"
	if is_patrol:
		var tier: Dictionary = Global.get_gatekeeper_patrol_tier()
		gk_tok = int(round(float(gk_tok) * float(tier.get("tok_mult", 1.0))))
		gk_exp = int(round(float(gk_exp) * float(tier.get("exp_mult", 1.0))))
		gk_drop = "Cannon" if bool(tier.get("drop", true)) else ""
	return {
		"id": "gatekeeper_patrol" if is_patrol else "gatekeeper_sub1_6",
		"area": "task",
		"name": "DAILY PATROL // GATEKEEPER" if is_patrol else "CH 1.6 // GATEKEEPER",
		"enemies": [["gatekeeper", 4, 1]],
		"traps": {"1,1": "overclock", "2,0": "spike", "2,2": "spike"},
		"reward": gk_drop,
		"boss": true,
		"tokens": gk_tok,
		"exp": gk_exp
	}

static func get_scan_sweeps_state() -> Dictionary:
	var now: int = int(Time.get_unix_time_from_system())
	var reset_at: int = int(Global.p2.get("scan_reset_unix", 0))
	var used: int = int(Global.p2.get("scan_sweeps_used", 0))
	if reset_at > 0 and now >= reset_at:
		used = 0
		reset_at = 0
		Global.p2["scan_sweeps_used"] = 0
		Global.p2["scan_reset_unix"] = 0
		SaveManager.save_game()
	var left: int = maxi(0, MAX_SCAN_SWEEPS - used)
	var secs_left: int = maxi(0, reset_at - now) if reset_at > 0 else 0
	return {"left": left, "used": used, "secs_left": secs_left}

static func format_scan_button_state() -> Dictionary:
	var st: Dictionary = get_scan_sweeps_state()
	var left: int = int(st["left"])
	if left > 0:
		return {
			"disabled": false,
			"text": "◎ SECTOR SCAN SWEEP (%d/%d • 1h Refresh)" % [left, MAX_SCAN_SWEEPS]
		}
	var mins: int = maxi(1, int(ceil(float(int(st["secs_left"])) / 60.0)))
	return {
		"disabled": true,
		"text": "◎ SECTOR SCAN (0/%d • Refresh in %dm)" % [MAX_SCAN_SWEEPS, mins]
	}

static func consume_scan_sweep_and_build_config() -> Dictionary:
	var st: Dictionary = get_scan_sweeps_state()
	var left: int = int(st["left"])
	if left <= 0:
		return {}
	var used: int = int(st["used"]) + 1
	Global.p2["scan_sweeps_used"] = used
	if int(Global.p2.get("scan_reset_unix", 0)) <= 0:
		Global.p2["scan_reset_unix"] = int(Time.get_unix_time_from_system()) + SCAN_REFRESH_SECONDS
	SaveManager.save_game()

	var scale_lvl: int = LevelManager.get_level() if LevelManager else Global.level
	var pool: Array[String] = ["worm", "blob", "trojan"]
	if scale_lvl >= 3:
		pool.append_array(["blotch", "adware", "snoozle"])
	if scale_lvl >= 5:
		pool.append_array(["klaxon", "drone", "husk"])
	var enemy_count: int = 1 if scale_lvl <= 2 else (2 if scale_lvl <= 4 else 3)
	var slots: Array = [[4, 1], [5, 0], [5, 2]]
	var spawned: Array = []
	for i in range(enemy_count):
		var vid: String = pool[randi() % pool.size()]
		spawned.append([vid, slots[i][0], slots[i][1]])
	return {
		"id": "sector_scan_sweep_%d" % used,
		"area": "task",
		"name": "SECTOR SCAN // LV %d (%d HOSTILES)" % [scale_lvl, enemy_count],
		"enemies": spawned,
		"traps": {} if scale_lvl < 5 else {"1,1": "overclock"},
		"reward": "Cannon",
		"boss": false,
		"enemy_scale_level": scale_lvl,
		"hp_mult": 1.0 + float(maxi(0, scale_lvl - 1)) * 0.15,
		"dmg_mult": 1.0 + float(maxi(0, scale_lvl - 1)) * 0.10,
		"tokens": 25 + maxi(0, scale_lvl - 1) * 8,
		"exp": 85 + maxi(0, scale_lvl - 1) * 25
	}
