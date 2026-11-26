extends Node

## Save Manager: loads and persists state using battlenet.save.v3 schema
const SAVE_PATH: String = "user://battlenet_save_v3.json"
const FALLBACK_SAVE_PATH: String = "res://battlenet_save_v3.json"

func _ready() -> void:
	load_game()

## Set while the game is being reset, so nothing writes the old progress back.
var saves_blocked: bool = false

## Erase all progress (save file and cached hero art). The AI model files are not touched.
## The caller should close the app afterwards; the next start is a true first boot.
func wipe_progress() -> void:
	saves_blocked = true
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var cache_dir := "user://hero_cache"
	if DirAccess.dir_exists_absolute(cache_dir):
		var d := DirAccess.open(cache_dir)
		if d:
			for f in d.get_files():
				DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_dir + "/" + f))
	print("[SaveManager] Progress wiped (reset game).")

func save_game() -> bool:
	if saves_blocked:
		return false
	var data = {
		"version": 3,
		"hero": Global.persona_name,
		"player_name": Global.player_name,
		"operator_name": Global.operator_name,
		"agent_name": Global.agent_name,
		"setup_done": Global.setup_done,
		"hero_look": Global.hero_look,
		"intro_answers": Global.intro_answers,
		"tokens": Global.tokens,
		"hp": Global.hp,
		"max_hp": Global.max_hp,
		"exp": Global.exp_points,
		"level": Global.level,
		"buster_power": Global.buster_power,
		"custom_speed": Global.custom_speed,
		"hp_memory_count": Global.hp_memory_count,
		"buster_power_count": Global.buster_power_count,
		"compute_boost_count": Global.compute_boost_count,
		"collection": Global.collection,
		"loadouts": Global.loadouts,
		"active_loadout_index": Global.active_loadout_index,
		"folder": Global.folder,
		"chip_pack": Global.chip_pack,
		"scraps": Global.scraps_found,
		"areas": Global.areas,
		"p2": Global.p2,
		"totals": Global.totals,
		"todos": Global.todos,
		"reminders": Global.reminders,
		"day_logs": Global.day_logs,
		"notes": Global.notes,
		"wave_records": Global.wave_records,
		"sync_rate": Global.sync_rate,
		"theme_id": Global.theme_id,
		"encounters_enabled": Global.encounters_enabled,
		"battery_saver": Global.battery_saver,
		"sfx_volume": Global.sfx_volume,
		"sfx_enabled": SoundManager.sfx_enabled,
		"chirp_enabled": Global.chirp_enabled,
		"battle_tips_enabled": Global.battle_tips_enabled
	}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		file = FileAccess.open(FALLBACK_SAVE_PATH, FileAccess.WRITE)
	if not file:
		print("[SaveManager] Error opening save file for writing: ", FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	print("[SaveManager] Game state saved successfully.")
	return true

func load_game() -> bool:
	var path_to_load = SAVE_PATH
	if not FileAccess.file_exists(SAVE_PATH):
		if FileAccess.file_exists(FALLBACK_SAVE_PATH):
			path_to_load = FALLBACK_SAVE_PATH
		else:
			Global.normalize_collection()
			print("[SaveManager] No existing save found. Starting fresh profile.")
			return false

	var file = FileAccess.open(path_to_load, FileAccess.READ)
	if not file:
		return false

	var content = file.get_as_text()
	file.close()

	var json = JSON.new()
	if json.parse(content) != OK:
		print("[SaveManager] Corrupted save file, parsing error.")
		return false

	var data = json.data
	if not (data is Dictionary):
		return false

	if data.has("tokens"): Global.tokens = int(data["tokens"])
	if data.has("hp"): Global.hp = int(data["hp"])
	if data.has("max_hp"): Global.max_hp = int(data["max_hp"])
	if data.has("exp"): Global.exp_points = int(data["exp"])
	if data.has("level"): Global.level = int(data["level"])
	if data.has("buster_power"): Global.buster_power = int(data["buster_power"])
	if data.has("custom_speed"): Global.custom_speed = float(data["custom_speed"])
	if data.has("hp_memory_count"): Global.hp_memory_count = int(data["hp_memory_count"])
	if data.has("buster_power_count"): Global.buster_power_count = int(data["buster_power_count"])
	if data.has("compute_boost_count"): Global.compute_boost_count = int(data["compute_boost_count"])
	if data.has("player_name"): Global.player_name = str(data["player_name"])
	if data.has("operator_name"): Global.operator_name = str(data["operator_name"])
	if data.has("agent_name"): Global.agent_name = str(data["agent_name"])
	if data.has("hero"): Global.persona_name = str(data["hero"])
	if data.has("setup_done"): Global.setup_done = bool(data["setup_done"])
	if data.has("hero_look") and data["hero_look"] is Dictionary:
		Global.hero_look = data["hero_look"]
	if data.has("intro_answers") and data["intro_answers"] is Dictionary:
		Global.intro_answers = data["intro_answers"]
	
	if data.has("collection") and data["collection"] is Dictionary:
		Global.collection = data["collection"]
	Global.normalize_collection()
	if data.has("loadouts") and data["loadouts"] is Array:
		Global.loadouts = data["loadouts"]
		for li in range(Global.loadouts.size()):
			if Global.loadouts[li] is Dictionary and Global.loadouts[li].get("prompts") is Array:
				var norm_prompts: Array = []
				for pr in Global.loadouts[li]["prompts"]:
					norm_prompts.append(PromptData.normalize_name(str(pr)))
				Global.loadouts[li]["prompts"] = norm_prompts
	if data.has("active_loadout_index"):
		Global.active_loadout_index = int(data["active_loadout_index"])

	if data.has("folder") and data["folder"] is Array:
		Global.folder = data["folder"]
	if data.has("chip_pack") and data["chip_pack"] is Array:
		Global.chip_pack = data["chip_pack"]
	if data.has("scraps") and data["scraps"] is Array:
		Global.scraps_found = data["scraps"]
	if data.has("areas") and data["areas"] is Dictionary:
		Global.areas = data["areas"]
	if data.has("p2") and data["p2"] is Dictionary:
		Global.p2 = data["p2"]
	if data.has("totals") and data["totals"] is Dictionary:
		Global.totals = data["totals"]
	if data.has("todos") and data["todos"] is Array:
		Global.todos = data["todos"]
	if data.has("reminders") and data["reminders"] is Array:
		Global.reminders = data["reminders"]
	if data.has("day_logs") and data["day_logs"] is Array:
		Global.day_logs = data["day_logs"]
	if data.has("notes") and data["notes"] is Array:
		Global.notes = data["notes"]

	if data.has("wave_records") and data["wave_records"] is Dictionary:
		Global.wave_records = {}
		for rk in data["wave_records"].keys():
			Global.wave_records[str(rk)] = str(data["wave_records"][rk])
	if data.has("sync_rate"):
		Global.sync_rate = float(data["sync_rate"])
	if data.has("theme_id"):
		Global.theme_id = str(data["theme_id"])
	if data.has("encounters_enabled"):
		Global.encounters_enabled = bool(data["encounters_enabled"])
	if data.has("battle_tips_enabled"):
		Global.battle_tips_enabled = bool(data["battle_tips_enabled"])
	if data.has("battery_saver"):
		Global.battery_saver = bool(data["battery_saver"])
		OS.low_processor_usage_mode = Global.battery_saver
	if data.has("sfx_volume"):
		Global.sfx_volume = float(data["sfx_volume"])
	if data.has("sfx_enabled"):
		SoundManager.sfx_enabled = bool(data["sfx_enabled"])
	if data.has("chirp_enabled"):
		Global.chirp_enabled = bool(data["chirp_enabled"])

	var bus_idx = AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(Global.sfx_volume) if Global.sfx_volume > 0.0 else -80.0)

	Global.recalculate_fuel()
	print("[SaveManager] Save loaded: %s Lv.%d, Tokens: %d, SetupDone: %s" % [Global.player_name, Global.level, Global.tokens, str(Global.setup_done)])
	return true
