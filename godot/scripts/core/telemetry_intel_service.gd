extends RefCounted
class_name TelemetryIntelService

## Enemy bestiary intel, battle prompt telemetry, wave rank records,
## and device graphics tier profiling extracted from Global.

static func normalize_enemy_intel_id(vid: String) -> String:
	var k := vid.to_lower()
	if k == "trojan_tut":
		return "trojan"
	return k

static func get_enemy_intel(g: Node, vid: String) -> Dictionary:
	var k := normalize_enemy_intel_id(vid)
	return g.enemy_intel.get(k, {
		"seen": false, "hit": false, "damaged_by": false, "skill_seen": false, "defeated": false, "defeats": 0
	})

static func record_enemy_intel(g: Node, vid: String, event: String) -> void:
	var k := normalize_enemy_intel_id(vid)
	if k == "":
		return
	var cur: Dictionary = get_enemy_intel(g, k).duplicate()
	var changed: bool = false
	match event:
		"seen", "hit", "damaged_by", "skill_seen":
			if not bool(cur.get(event, false)):
				cur[event] = true
				changed = true
		"defeated":
			if not bool(cur.get("defeated", false)):
				cur["defeated"] = true
				changed = true
			cur["defeats"] = int(cur.get("defeats", 0)) + 1
			changed = true
	if changed:
		g.enemy_intel[k] = cur
		SaveManager.save_game()

static func record_battle_prompt_telemetry(g: Node, casts_used, won: bool) -> void:
	var cast_counts: Dictionary = {}
	if casts_used is Dictionary:
		cast_counts = casts_used
	elif casts_used is Array:
		for raw_name in casts_used:
			var p_name: String = PromptData.normalize_name(str(raw_name))
			cast_counts[p_name] = int(cast_counts.get(p_name, 0)) + 1
	if cast_counts.is_empty():
		return
	var changed: bool = false
	for raw_name in cast_counts.keys():
		var cnt: int = int(cast_counts[raw_name])
		if cnt <= 0:
			continue
		var p_name: String = PromptData.normalize_name(str(raw_name))
		var row: Dictionary = g.prompt_telemetry.get(p_name, {"casts": 0, "wins": 0, "losses": 0}).duplicate()
		row["casts"] = int(row.get("casts", 0)) + cnt
		if won:
			row["wins"] = int(row.get("wins", 0)) + 1
		else:
			row["losses"] = int(row.get("losses", 0)) + 1
		g.prompt_telemetry[p_name] = row
		changed = true
	if changed:
		SaveManager.save_game()

static func record_wave_rank(g: Node, wave_idx, new_rank: String) -> void:
	var key := str(wave_idx)
	var rank_order := {"S": 4, "A": 3, "B": 2, "C": 1, "": 0}
	var old_rank: String = g.wave_records.get(key, "")
	if rank_order.get(new_rank, 0) > rank_order.get(old_rank, 0):
		g.wave_records[key] = new_rank
		SaveManager.save_game()

static func detect_device_graphics_tier() -> String:
	if OS.get_name() not in ["Android", "iOS"]:
		return "high"
	var gpu := (RenderingServer.get_video_adapter_name() + " " + RenderingServer.get_video_adapter_vendor()).to_lower()
	if OS.get_processor_count() <= 4:
		return "low"
	for tok in ["powervr", "rogue", "mali-g5", "mali-g3", "mali-t", "mali-4", "adreno (tm) 5", "adreno 5", "adreno (tm) 61", "adreno 61", "img", "swiftshader", "llvmpipe"]:
		if tok in gpu:
			return "low"
	for tok in ["adreno (tm) 7", "adreno 7", "adreno (tm) 8", "adreno 8", "xclipse", "mali-g71", "mali-g72", "immortalis", "apple"]:
		if tok in gpu:
			return "high"
	return "medium"

static func get_graphics_profile(tier: String) -> Dictionary:
	match tier:
		"low":
			return {"tier": "low", "glow": false, "shadows": false, "impact_shader": false, "menu_fx": false, "render_scale": 0.75, "max_fps": 60}
		"medium":
			return {"tier": "medium", "glow": true, "shadows": false, "impact_shader": true, "menu_fx": true, "render_scale": 0.85, "max_fps": 60}
		_:
			return {"tier": "high", "glow": true, "shadows": true, "impact_shader": true, "menu_fx": true, "render_scale": 1.0, "max_fps": 0}
