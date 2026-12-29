extends Node

## Save Manager: loads and persists state using battlenet.save.v3 schema
const SAVE_PATH: String = "user://battlenet_save_v3.json"
const BACKUP_SAVE_PATH: String = "user://battlenet_save_v3.json.bak"
const TMP_SAVE_PATH: String = "user://battlenet_save_v3.json.tmp"

## Set while the game is being reset, so nothing writes the old progress back.
var saves_blocked: bool = false
var _has_loaded: bool = false
var _save_timer: Timer = null
var _save_dirty: bool = false

func _ready() -> void:
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.5
	_save_timer.timeout.connect(_write_save_now)
	add_child(_save_timer)
	load_game()
	_has_loaded = true
	if Global and Global.has_method("ensure_daily_quests"):
		Global.ensure_daily_quests()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		flush_save()

func flush_save() -> void:
	if _save_dirty and not saves_blocked:
		if _save_timer and not _save_timer.is_stopped():
			_save_timer.stop()
		_write_save_now()

## Erase all progress (save file and cached hero art). The AI model files are not touched.
## The caller should close the app afterwards; the next start is a true first boot.
func wipe_progress() -> void:
	saves_blocked = true
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if FileAccess.file_exists(BACKUP_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BACKUP_SAVE_PATH))
	if FileAccess.file_exists(TMP_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_SAVE_PATH))
	var cache_dir := "user://hero_cache"
	if DirAccess.dir_exists_absolute(cache_dir):
		var d := DirAccess.open(cache_dir)
		if d:
			for f in d.get_files():
				DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_dir + "/" + f))
	print("[SaveManager] Progress wiped (reset game).")

func save_game(immediate: bool = false) -> bool:
	if saves_blocked or not _has_loaded:
		return false
	if immediate or _save_timer == null or not is_inside_tree():
		if _save_timer and not _save_timer.is_stopped():
			_save_timer.stop()
		return _write_save_now()
	_save_dirty = true
	_save_timer.start()
	return true

func _write_save_now() -> bool:
	_save_dirty = false
	if saves_blocked or not _has_loaded:
		return false
	if not is_instance_valid(Global) or not is_instance_valid(SoundManager):
		return false
	# Anti-wipe safety guard: never let an uninitialized default state clobber a completed save on disk.
	if not Global.setup_done:
		var existing := _read_save_dict(SAVE_PATH)
		if bool(existing.get("setup_done", false)):
			push_warning("[SaveManager] Blocked overwriting completed save with uninitialized state!")
			return false
		var bak := _read_save_dict(BACKUP_SAVE_PATH)
		if bool(bak.get("setup_done", false)):
			push_warning("[SaveManager] Blocked overwriting backup save with uninitialized state!")
			return false
	var data = {
		"version": 3,
		"hero": Global.persona_name,
		"player_name": Global.player_name,
		"operator_name": Global.operator_name,
		"agent_name": Global.agent_name,
		"setup_done": Global.setup_done,
		"character_id": Global.get_character_id(),
		"intro_answers": Global.intro_answers,
		"tokens": Global.tokens,
		"hp": Global.hp,
		"pet_hp": Global.pet_hp,
		"max_hp": Global.max_hp,
		"exp": Global.exp_points,
		"level": Global.level,
		"buster_power": Global.buster_power,
		"custom_speed": Global.custom_speed,
		"hp_memory_count": Global.hp_memory_count,
		"buster_power_count": Global.buster_power_count,
		"compute_boost_count": Global.compute_boost_count,
		"bonus_buster_power": Global.bonus_buster_power,
		"bonus_compute_boost": Global.bonus_compute_boost,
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
		"prompt_telemetry": Global.prompt_telemetry,
		"enemy_intel": Global.enemy_intel,
		"sync_rate": Global.sync_rate,
		"theme_id": Global.theme_id,
		"calm_bg_enabled": Global.calm_bg_enabled,
		"large_text_enabled": Global.large_text_enabled,
		"encounters_enabled": Global.encounters_enabled,
		"battery_saver": Global.battery_saver,
		"graphics_quality": Global.graphics_quality,
		"bgm_enabled": Global.bgm_enabled,
		"bgm_volume": Global.bgm_volume,
		"sfx_volume": Global.sfx_volume,
		"sfx_enabled": SoundManager.sfx_enabled,
		"chirp_enabled": Global.chirp_enabled,
		"battle_tips_enabled": Global.battle_tips_enabled,
		"battle_helper_enabled": Global.battle_helper_enabled,
		"swap_combat_buttons": Global.swap_combat_buttons,
		"haptics_enabled": Global.haptics_enabled
	}
	var file = FileAccess.open(TMP_SAVE_PATH, FileAccess.WRITE)
	if not file:
		print("[SaveManager] Error opening save file for writing: ", FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	var abs_bak := ProjectSettings.globalize_path(BACKUP_SAVE_PATH)
	var abs_tmp := ProjectSettings.globalize_path(TMP_SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		var prev_dict := _read_save_dict(SAVE_PATH)
		# Only rotate SAVE_PATH into BACKUP_SAVE_PATH if it represents real progress or no backup exists
		if bool(prev_dict.get("setup_done", false)) or not FileAccess.file_exists(BACKUP_SAVE_PATH):
			DirAccess.copy_absolute(abs_save, abs_bak)
	var ren_err := DirAccess.rename_absolute(abs_tmp, abs_save)
	if ren_err != OK:
		DirAccess.copy_absolute(abs_tmp, abs_save)
		DirAccess.remove_absolute(abs_tmp)
	print("[SaveManager] Game state saved successfully.")
	return true

func _read_save_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var content = file.get_as_text()
	file.close()
	var json = JSON.new()
	if json.parse(content) != OK or not (json.data is Dictionary):
		return {}
	return json.data

func load_game() -> bool:
	var data: Dictionary = _read_save_dict(SAVE_PATH)
	var bak_data: Dictionary = _read_save_dict(BACKUP_SAVE_PATH)
	# Auto-recover from backup if primary save is empty OR was clobbered to setup_done=false while backup has real progress
	if data.is_empty() or (not bool(data.get("setup_done", false)) and bool(bak_data.get("setup_done", false))):
		if not bak_data.is_empty():
			print("[SaveManager] Recovering player progress from backup save!")
			data = bak_data
	if data.is_empty():
		Global.normalize_collection()
		print("[SaveManager] No existing save found. Starting fresh profile.")
		return false

	if data.has("tokens"): Global.tokens = int(data["tokens"])
	if data.has("max_hp"): Global.max_hp = maxi(20, int(data["max_hp"]))
	if data.has("hp"): Global.hp = clampi(int(data["hp"]), 1, Global.max_hp)
	if data.has("exp"): Global.exp_points = int(data["exp"])
	if data.has("level"): Global.level = int(data["level"])
	if data.has("buster_power"): Global.buster_power = int(data["buster_power"])
	if data.has("custom_speed"): Global.custom_speed = float(data["custom_speed"])
	Global.custom_speed = minf(Global.custom_speed, maxf(4.0, 6.4 - float(maxi(0, Global.level - 1)) * 0.15))
	if data.has("hp_memory_count"): Global.hp_memory_count = int(data["hp_memory_count"])
	if data.has("buster_power_count"): Global.buster_power_count = int(data["buster_power_count"])
	if data.has("compute_boost_count"): Global.compute_boost_count = int(data["compute_boost_count"])
	if data.has("bonus_buster_power"): Global.bonus_buster_power = int(data["bonus_buster_power"])
	if data.has("bonus_compute_boost"): Global.bonus_compute_boost = int(data["bonus_compute_boost"])
	if data.has("player_name"): Global.player_name = str(data["player_name"])
	if data.has("operator_name"): Global.operator_name = str(data["operator_name"])
	if data.has("agent_name"): Global.agent_name = str(data["agent_name"])
	if data.has("hero"): Global.persona_name = str(data["hero"])
	if data.has("setup_done"): Global.setup_done = bool(data["setup_done"])
	var legacy_look: Dictionary = data["hero_look"] if (data.has("hero_look") and data["hero_look"] is Dictionary) else {}
	if data.has("character_id"):
		Global.set_character_id(str(data["character_id"]))
	else:
		Global.set_character_id(AgentRoster.infer_id_from_legacy_look(legacy_look))
	if data.has("intro_answers") and data["intro_answers"] is Dictionary:
		Global.intro_answers = data["intro_answers"]
	
	if data.has("collection") and data["collection"] is Dictionary:
		Global.collection = data["collection"]
	Global.normalize_collection()
	if data.has("loadouts") and data["loadouts"] is Array and data["loadouts"].size() > 0:
		Global.loadouts = data["loadouts"]
		for li in range(Global.loadouts.size()):
			if Global.loadouts[li] is Dictionary and Global.loadouts[li].get("prompts") is Array:
				var norm_prompts: Array = []
				for pr in Global.loadouts[li]["prompts"]:
					norm_prompts.append(PromptData.normalize_name(str(pr)))
				Global.loadouts[li]["prompts"] = norm_prompts
	if data.has("active_loadout_index"):
		Global.active_loadout_index = clampi(int(data["active_loadout_index"]), 0, maxi(0, Global.loadouts.size() - 1))

	if data.has("folder") and data["folder"] is Array:
		Global.folder = data["folder"]
	if data.has("chip_pack") and data["chip_pack"] is Array:
		Global.chip_pack = data["chip_pack"]
	if data.has("scraps") and data["scraps"] is Array:
		Global.scraps_found = data["scraps"]
	if data.has("areas") and data["areas"] is Dictionary:
		for k in data["areas"]:
			Global.areas[k] = data["areas"][k]
	if data.has("p2") and data["p2"] is Dictionary:
		for k in data["p2"]:
			Global.p2[k] = data["p2"][k]
	PromptUpgradeService.ensure_unlocked_from_inventory()
	if data.has("totals") and data["totals"] is Dictionary:
		for k in data["totals"]:
			Global.totals[k] = data["totals"][k]
	if data.has("todos") and data["todos"] is Array:
		Global.todos = data["todos"]
	if data.has("reminders") and data["reminders"] is Array:
		Global.reminders = data["reminders"]
	if data.has("day_logs") and data["day_logs"] is Array:
		Global.day_logs = data["day_logs"]
	if data.has("notes") and data["notes"] is Array:
		Global.notes = data["notes"]
	if data.has("prompt_telemetry") and data["prompt_telemetry"] is Dictionary:
		Global.prompt_telemetry = data["prompt_telemetry"]
	if data.has("enemy_intel") and data["enemy_intel"] is Dictionary:
		Global.enemy_intel = data["enemy_intel"]

	if data.has("wave_records") and data["wave_records"] is Dictionary:
		Global.wave_records = {}
		for rk in data["wave_records"].keys():
			Global.wave_records[str(rk)] = str(data["wave_records"][rk])
	if data.has("pet_hp"):
		Global.pet_hp = clampi(int(data["pet_hp"]), 0, Global.max_hp)
	else:
		Global.pet_hp = Global.max_hp
	if data.has("sync_rate"):
		Global.sync_rate = float(data["sync_rate"])
	if data.has("theme_id"):
		Global.theme_id = str(data["theme_id"])
	if data.has("calm_bg_enabled"):
		Global.calm_bg_enabled = bool(data["calm_bg_enabled"])
	if data.has("large_text_enabled"):
		Global.large_text_enabled = bool(data["large_text_enabled"])
	if not bool(Global.p2.get("warm_dusk_default_v1", false)):
		Global.p2["warm_dusk_default_v1"] = true
		if Global.theme_id in ["", "neo_pet", "cyan"]:
			Global.theme_id = "warm_dusk"
	if data.has("encounters_enabled"):
		Global.encounters_enabled = bool(data["encounters_enabled"])
	if data.has("battle_tips_enabled"):
		Global.battle_tips_enabled = bool(data["battle_tips_enabled"])
	if data.has("battle_helper_enabled"):
		Global.battle_helper_enabled = bool(data["battle_helper_enabled"])
	if data.has("swap_combat_buttons"):
		Global.swap_combat_buttons = bool(data["swap_combat_buttons"])
	if data.has("haptics_enabled"):
		Global.haptics_enabled = bool(data["haptics_enabled"])
	if data.has("battery_saver"):
		Global.battery_saver = bool(data["battery_saver"])
		OS.low_processor_usage_mode = Global.battery_saver
	if data.has("graphics_quality") and Global.has_method("set_graphics_quality"):
		Global.set_graphics_quality(str(data["graphics_quality"]))
	if data.has("bgm_enabled"):
		Global.bgm_enabled = bool(data["bgm_enabled"])
	if "bgm_enabled" in SoundManager:
		SoundManager.bgm_enabled = Global.bgm_enabled
	if data.has("bgm_volume"):
		Global.bgm_volume = clampf(float(data["bgm_volume"]), 0.0, 1.0)
	if data.has("sfx_volume"):
		Global.sfx_volume = clampf(float(data["sfx_volume"]), 0.0, 1.0)
	if data.has("sfx_enabled"):
		SoundManager.sfx_enabled = bool(data["sfx_enabled"])
	if data.has("chirp_enabled"):
		Global.chirp_enabled = bool(data["chirp_enabled"])

	var bus_idx = AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, 0.0)
	if SoundManager.has_method("apply_audio_settings"):
		SoundManager.apply_audio_settings()

	Global.recalculate_fuel()
	print("[SaveManager] Save loaded: %s Lv.%d, Tokens: %d, SetupDone: %s" % [Global.player_name, Global.level, Global.tokens, str(Global.setup_done)])
	return true
