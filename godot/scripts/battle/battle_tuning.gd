extends RefCounted
class_name BattleTuning

## Live tuning values for Tensor Grid. Everything the designer may want to change while playtesting lives here.
## The debug TUNING panel edits these. Values are saved to user://battle_tuning.json and can be copied as text.
## Defaults: parry window 0.60 s and warnings x1.25 (longer, easier to read). Everything else equals the old game.

const SAVE_PATH: String = "user://battle_tuning.json"
const MAX_EVENTS: int = 600

## key: [default, min, max, step, label, group]
const DEFS: Dictionary = {
	"game_speed": [1.0, 0.25, 1.5, 0.05, "Game speed (whole battle)", "PACE"],
	"compute_rate": [0.18, 0.04, 0.60, 0.01, "Compute fill / sec (1.0 = full bar)", "PACE"],
	"parry_window": [0.60, 0.15, 1.20, 0.05, "Parry window (sec)", "PACE"],
	"hit_stop_scale": [1.0, 0.0, 2.0, 0.1, "Hit-stop / slow-mo length x", "PACE"],
	"think_slow": [0.2, 0.05, 1.0, 0.05, "Think mode speed while choosing orders (1 = no slow)", "PACE"],
	"think_seconds": [12.0, 1.0, 30.0, 0.5, "Think mode time budget (real sec)", "PACE"],
	"voice_volume": [1.0, 0.0, 1.0, 0.05, "Announcer voice volume (0 = off)", "PACE"],
	"sfx_volume": [0.9, 0.0, 1.0, 0.05, "Sound effects volume (0 = off)", "PACE"],
	"duck_db": [-8.0, -40.0, 0.0, 1.0, "Sound effects drop while announcer talks (dB)", "PACE"],
	"impact_slow_sec": [0.60, 0.0, 1.5, 0.05, "Order hit slow-mo time (real seconds, 0 = off)", "PACE"],
	"impact_zoom": [1.0, 0.0, 2.0, 0.1, "Order hit camera zoom amount (0 = none)", "PACE"],
	"impact_frame_dur": [0.09, 0.0, 0.30, 0.01, "Agent Ultimate impact frame (sec, 0 = off)", "PACE"],
	"intro_on": [1.0, 0.0, 1.0, 1.0, "Battle intro camera fly-over (1 = on, 0 = off)", "PACE"],
	"hero_move_time": [0.10, 0.04, 0.40, 0.01, "Hero step time (sec)", "PLAYER"],
	"buster_cooldown": [0.18, 0.05, 0.60, 0.01, "Shot cooldown (sec)", "PLAYER"],
	"buster_charge_max": [0.85, 0.30, 2.00, 0.05, "Full charge time (sec)", "PLAYER"],
	"projectile_speed_scale": [1.0, 0.3, 2.0, 0.05, "Player shot speed x", "PLAYER"],
	"player_dmg_scale": [1.0, 0.1, 5.0, 0.1, "Player damage x", "PLAYER"],
	"enemy_hp_scale": [1.0, 0.2, 5.0, 0.1, "Enemy HP x (next spawn)", "ENEMY"],
	"enemy_dmg_scale": [1.0, 0.0, 4.0, 0.1, "Enemy damage x", "ENEMY"],
	"enemy_fire_scale": [1.0, 0.3, 3.0, 0.05, "Enemy attack interval x (higher = slower)", "ENEMY"],
	"enemy_move_scale": [1.0, 0.3, 3.0, 0.05, "Enemy move interval x (higher = slower)", "ENEMY"],
	"telegraph_scale": [1.25, 0.4, 3.0, 0.05, "Warning time x (higher = more time)", "ENEMY"],
	"enemy_cap": [0, 0, 8, 1, "Max enemies per fight (0 = level default)", "ENEMY"],
}

## Per enemy type: fields that can be overridden. key: [min, max, step, label]
const ENEMY_FIELDS: Dictionary = {
	"hp": [5, 3000, 5, "HP"],
	"dmg": [0, 80, 1, "Damage"],
	"fire_interval": [0.5, 8.0, 0.1, "Attack every (sec)"],
	"move_interval": [0.4, 8.0, 0.1, "Move every (sec)"],
	"telegraph_dur": [0.4, 3.0, 0.05, "Warning time (sec)"],
	"greys": [0.0, 6.0, 0.5, "Prompt lock (sec)"],
	"echo": [0.0, 2.0, 0.05, "Echo repeat delay (sec, 0 = none)"],
	"dark_every": [0.0, 12.0, 0.5, "Cloak every (sec, 0 = never)"],
	"mark_every": [0.0, 12.0, 0.5, "Spike trap every (sec, 0 = never)"],
	"sleep_every": [0, 8, 1, "Sleep after N attacks (0 = never)"],
	"revive": [0.0, 1.0, 0.05, "Revive at HP fraction (0 = none)"],
}

static var values: Dictionary = {}
static var enemy_overrides: Dictionary = {}   # enemy id -> { field: value }
static var events: Array = []                  # { "t": msec, "kind": String, "text": String }
static var _inited: bool = false

static func _ensure() -> void:
	if _inited:
		return
	_inited = true
	reset_values()
	_load_file()

static func reset_values() -> void:
	values = {}
	for k in DEFS.keys():
		values[k] = DEFS[k][0]
	values["charged_pierce"] = true
	enemy_overrides = {}

static func get_f(key: String) -> float:
	_ensure()
	return float(values.get(key, DEFS[key][0] if DEFS.has(key) else 1.0))

static func get_b(key: String) -> bool:
	_ensure()
	return bool(values.get(key, true))

static func set_value(key: String, v) -> void:
	_ensure()
	values[key] = v
	save()

static func time_scale() -> float:
	return clampf(get_f("game_speed"), 0.1, 3.0)

static func set_enemy_field(enemy_id: String, field: String, v) -> void:
	_ensure()
	if not enemy_overrides.has(enemy_id):
		enemy_overrides[enemy_id] = {}
	enemy_overrides[enemy_id][field] = v
	save()

static func clear_enemy_field(enemy_id: String, field: String) -> void:
	_ensure()
	if enemy_overrides.has(enemy_id):
		enemy_overrides[enemy_id].erase(field)
		if enemy_overrides[enemy_id].is_empty():
			enemy_overrides.erase(enemy_id)
	save()

## Called when an enemy record is built. Applies the global scales and the per-type overrides.
static func apply_enemy(rec: Dictionary) -> void:
	_ensure()
	var hp_scale := get_f("enemy_hp_scale")
	var o: Dictionary = enemy_overrides.get(str(rec.get("id", "")), {})
	for field in o.keys():
		var v = o[field]
		match str(field):
			"hp":
				rec["hp"] = int(v)
				rec["max_hp"] = int(v)
			"dmg":
				rec["dmg"] = int(v)
			"dark_every":
				rec["dark_every"] = float(v)
				rec["dark_cooldown"] = float(v) * 0.65
			"mark_every":
				rec["mark_every"] = float(v)
				rec["mark_timer"] = float(v) * 0.7
			"sleep_every":
				rec["sleep_every"] = int(v)
			_:
				rec[str(field)] = float(v)
	if hp_scale != 1.0:
		rec["max_hp"] = maxi(1, int(round(float(rec["max_hp"]) * hp_scale)))
		rec["hp"] = rec["max_hp"]

# --- text copy / paste ---------------------------------------------------------------------------

## A plain-text JSON block the designer can copy, keep, and paste back later. `extra` adds camera / level info.
static func to_text(extra: Dictionary = {}) -> String:
	_ensure()
	var data := {"values": values.duplicate(true), "enemy_overrides": enemy_overrides.duplicate(true)}
	for k in extra.keys():
		data[k] = extra[k]
	return JSON.stringify(data, "  ")

## Applies a pasted block. Returns "" when fine, or an error text. Camera info (if present) is returned in out_extra.
static func from_text(text: String, out_extra: Dictionary) -> String:
	_ensure()
	var parsed = JSON.parse_string(text.strip_edges())
	if typeof(parsed) != TYPE_DICTIONARY:
		return "Not a valid settings block."
	var vals = parsed.get("values", {})
	if typeof(vals) == TYPE_DICTIONARY:
		for k in vals.keys():
			if DEFS.has(k) or k == "charged_pierce":
				values[k] = vals[k]
	var eo = parsed.get("enemy_overrides", {})
	if typeof(eo) == TYPE_DICTIONARY:
		enemy_overrides = eo.duplicate(true)
	for k in parsed.keys():
		if k != "values" and k != "enemy_overrides":
			out_extra[k] = parsed[k]
	save()
	return ""

static func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"values": values, "enemy_overrides": enemy_overrides}))

static func _load_file() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var vals = parsed.get("values", {})
	if typeof(vals) == TYPE_DICTIONARY:
		for k in vals.keys():
			if DEFS.has(k) or k == "charged_pierce":
				values[k] = vals[k]
	var eo = parsed.get("enemy_overrides", {})
	if typeof(eo) == TYPE_DICTIONARY:
		enemy_overrides = eo

# --- hit / event log -----------------------------------------------------------------------------

static func log_event(kind: String, text: String) -> void:
	events.append({"t": Time.get_ticks_msec(), "kind": kind, "text": text})
	if events.size() > MAX_EVENTS:
		events.remove_at(0)

static func clear_events() -> void:
	events.clear()

## Log as plain text: time since the first event in the log, then kind and details.
static func events_to_text() -> String:
	if events.is_empty():
		return "(no events yet)"
	var t0: int = int(events[0]["t"])
	var lines: PackedStringArray = []
	for ev in events:
		lines.append("%6.2fs  %-8s %s" % [float(int(ev["t"]) - t0) / 1000.0, str(ev["kind"]), str(ev["text"])])
	return "\n".join(lines)
