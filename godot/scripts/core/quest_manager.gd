extends Node

## Global QuestManager autoload — manages side-quest state, progress,
## Firewall Clearance Points (CP), and tracked quest objectives.

signal quest_changed(quest_id: String)
signal quest_completed(quest_id: String)
signal clearance_changed(level: int)
signal tracked_quest_changed(quest_id: String)

const CLEARANCE_THRESHOLDS: Array[int] = [0, 3, 7, 12]

const POSTER_LOCATIONS: Dictionary = {
	"kairo": "West Market Street (1F)",
	"hex": "West Market Street (1F)",
	"prisma": "West Market Street (1F)",
	"handler": "Guild Task Hall (1F)",
	"pop": "PixelPop Arcade (1F)",
	"barista": "Byte & Brew Cafe (2F)",
	"iris": "Central Plaza (1F)",
	"byte": "Central Plaza (1F)",
	"nori": "East Square (1F)",
	"ren": "South Plaza (1F)",
	"mika": "North Plaza (1F)",
	"sentinel": "Quarantine Firewall",
	"archivist": "Old Net Archive (1F)",
	"noir": "Undernet Alley",
}

func get_poster_location(npc_id: String) -> String:
	return str(POSTER_LOCATIONS.get(npc_id, "Home Base"))

func _get_board_pins() -> Array:
	var raw: Variant = Global.p2.get("board_posted_quests", [])
	return (raw as Array).duplicate() if raw is Array else []

func is_board_pinned(qid: String) -> bool:
	return _get_board_pins().has(qid)

func pin_from_board(qid: String) -> bool:
	var st := get_state(qid)
	if st != "posted" and st != "available":
		return false
	var pins: Array = _get_board_pins()
	if not pins.has(qid):
		pins.append(qid)
		Global.p2["board_posted_quests"] = pins
	accept(qid)
	Global.p2["tracked_quest"] = qid
	Global.p2["net_track_mode"] = "side"
	SaveManager.save_game()
	quest_changed.emit(qid)
	tracked_quest_changed.emit(qid)
	return true

func get_posted_count() -> int:
	var cnt: int = 0
	for qid in QuestDB.get_all_ids():
		if get_state(qid) == "posted":
			cnt += 1
	return cnt

func _get_store() -> Dictionary:
	if not Global.p2.has("side_quests") or not (Global.p2["side_quests"] is Dictionary):
		Global.p2["side_quests"] = {}
	return Global.p2["side_quests"] as Dictionary

func _meets_requires(req: Dictionary) -> bool:
	if req.is_empty():
		return true
	if bool(req.get("ch1_done", false)) and not StoryManager.is_ch1_complete():
		return false
	if bool(req.get("net_tour_done", false)) and not StoryManager.is_net_tour_done():
		return false
	if req.has("subchapter"):
		var pair: Array = req["subchapter"]
		if pair.size() >= 2:
			var prog := StoryManager.get_subchapter_progress(int(pair[0]))
			if int(prog.get("cleared", 0)) < int(pair[1]):
				return false
	if req.has("quest_done"):
		if get_state(str(req["quest_done"])) != "completed":
			return false
	if req.has("level"):
		if Global.level < int(req["level"]):
			return false
	if req.has("clearance"):
		if get_clearance_level() < int(req["clearance"]):
			return false
	return true

func get_state(qid: String) -> String:
	var qdef := QuestDB.get_quest(qid)
	if qdef.is_empty():
		return "locked"
	var store := _get_store()
	if store.has(qid) and store[qid] is Dictionary:
		return str((store[qid] as Dictionary).get("state", "available"))
	if not _meets_requires(qdef.get("requires", {})):
		return "locked"
	return "available" if is_board_pinned(qid) else "posted"

func get_progress(qid: String) -> Array:
	var qdef := QuestDB.get_quest(qid)
	var objs: Array = qdef.get("objectives", [])
	var store := _get_store()
	var saved: Array = []
	if store.has(qid) and store[qid] is Dictionary:
		var p = (store[qid] as Dictionary).get("progress", [])
		if p is Array:
			saved = p.duplicate()
	while saved.size() < objs.size():
		saved.append(0)
	return saved

func accept(qid: String) -> bool:
	var st := get_state(qid)
	if st != "available" and st != "posted":
		return false
	var qdef := QuestDB.get_quest(qid)
	var objs: Array = qdef.get("objectives", [])
	var prog: Array = []
	for _i in range(objs.size()):
		prog.append(0)
	var store := _get_store()
	store[qid] = {"state": "active", "progress": prog}
	if get_tracked_quest_id() == "":
		Global.p2["tracked_quest"] = qid
		tracked_quest_changed.emit(qid)
	SaveManager.save_game()
	quest_changed.emit(qid)
	return true

func notify(kind: String, target: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	var store := _get_store()
	var dirty := false
	for qid in QuestDB.get_all_ids():
		if get_state(qid) != "active":
			continue
		var qdef := QuestDB.get_quest(qid)
		var objs: Array = qdef.get("objectives", [])
		var prog := get_progress(qid)
		var q_updated := false
		for i in range(objs.size()):
			var obj: Dictionary = objs[i]
			if str(obj.get("type", "")) != kind:
				continue
			var o_tgt := str(obj.get("target", ""))
			if o_tgt != target and o_tgt != "any":
				continue
			var cap := maxi(1, int(obj.get("count", 1)))
			var cur := int(prog[i])
			if cur < cap:
				prog[i] = mini(cap, cur + amount)
				q_updated = true
		if q_updated:
			dirty = true
			var all_done := true
			for i in range(objs.size()):
				if int(prog[i]) < maxi(1, int((objs[i] as Dictionary).get("count", 1))):
					all_done = false
					break
			var next_state := "ready" if all_done else "active"
			store[qid] = {"state": next_state, "progress": prog}
			quest_changed.emit(qid)
	if dirty:
		SaveManager.save_game()

func turn_in(qid: String) -> bool:
	if get_state(qid) != "ready":
		return false
	var qdef := QuestDB.get_quest(qid)
	var store := _get_store()
	store[qid] = {"state": "completed", "progress": get_progress(qid)}

	var rew: Dictionary = qdef.get("rewards", {})
	var tok := int(rew.get("tokens", 0))
	if tok > 0:
		InventoryManager.add_tokens(tok, "Quest: " + str(qdef.get("title", qid)))
	var xp := int(rew.get("exp", 0))
	if xp > 0:
		Global.add_exp(xp)
	var prompts = rew.get("prompts", {})
	if prompts is Dictionary:
		for pid in prompts.keys():
			InventoryManager.add_prompt(str(pid), int(prompts[pid]))
	for flag in rew.get("flags", []):
		Global.p2[str(flag)] = true
	var scrap_id := str(rew.get("scrap", ""))
	if scrap_id != "" and not Global.scraps_found.has(scrap_id):
		Global.unlock_scrap(scrap_id)
	var cp := int(rew.get("cp", 0))
	if cp > 0:
		add_clearance_cp(cp)

	if get_tracked_quest_id() == qid:
		var next_track := ""
		for cand in QuestDB.get_all_ids():
			var st := get_state(cand)
			if st == "active" or st == "ready":
				next_track = cand
				break
		Global.p2["tracked_quest"] = next_track
		tracked_quest_changed.emit(next_track)

	SaveManager.save_game()
	quest_changed.emit(qid)
	quest_completed.emit(qid)
	return true

func get_clearance_cp() -> int:
	return int(Global.p2.get("net_clearance_cp", 0))

func get_clearance_level() -> int:
	var cp := get_clearance_cp()
	var lvl := 0
	for i in range(CLEARANCE_THRESHOLDS.size()):
		if cp >= CLEARANCE_THRESHOLDS[i]:
			lvl = i
	return lvl

func get_next_clearance_cp() -> int:
	var lvl := get_clearance_level()
	if lvl + 1 < CLEARANCE_THRESHOLDS.size():
		return CLEARANCE_THRESHOLDS[lvl + 1]
	return CLEARANCE_THRESHOLDS[CLEARANCE_THRESHOLDS.size() - 1]

func add_clearance_cp(amount: int) -> void:
	if amount <= 0:
		return
	var old_lvl := get_clearance_level()
	Global.p2["net_clearance_cp"] = get_clearance_cp() + amount
	SaveManager.save_game()
	var new_lvl := get_clearance_level()
	clearance_changed.emit(new_lvl)
	if new_lvl > old_lvl:
		UIManager.show_toast("◈ Firewall Clearance Level %d Unlocked!" % new_lvl)

func get_tracked_quest_id() -> String:
	return str(Global.p2.get("tracked_quest", ""))

func set_tracked_quest(qid: String) -> void:
	Global.p2["tracked_quest"] = qid
	Global.p2["net_track_mode"] = "side" if qid != "" else "main"
	SaveManager.save_game()
	tracked_quest_changed.emit(qid)

func get_tracked_objective_text() -> String:
	var qid := get_tracked_quest_id()
	if qid == "":
		return ""
	var st := get_state(qid)
	if st != "active" and st != "ready" and st != "available":
		return ""
	var qdef := QuestDB.get_quest(qid)
	if st == "available":
		var giver: String = str(qdef.get("giver", "NPC"))
		return "★ Meet %s (%s) — %s" % [giver.capitalize(), get_poster_location(giver), str(qdef.get("title", qid))]
	if st == "ready":
		return "★ %s — Return to %s!" % [str(qdef.get("title", qid)), str(qdef.get("giver", "NPC")).capitalize()]
	var objs: Array = qdef.get("objectives", [])
	var prog := get_progress(qid)
	for i in range(objs.size()):
		var o: Dictionary = objs[i]
		var cap := maxi(1, int(o.get("count", 1)))
		if int(prog[i]) < cap:
			return "★ %s (%d/%d)" % [str(o.get("text", qdef.get("title", qid))), int(prog[i]), cap]
	return ""

func get_npc_quest_status(npc_id: String) -> Dictionary:
	var best_ready := ""
	var best_avail := ""
	var best_active := ""
	for qid in QuestDB.get_all_ids():
		var qdef := QuestDB.get_quest(qid)
		if str(qdef.get("giver", "")) != npc_id:
			continue
		var st := get_state(qid)
		if st == "ready" and best_ready == "":
			best_ready = qid
		elif (st == "available" or st == "posted") and best_avail == "":
			best_avail = qid
		elif st == "active" and best_active == "":
			best_active = qid
	if best_ready != "":
		return {"marker": "?", "quest_id": best_ready, "state": "ready"}
	if best_avail != "":
		return {"marker": "!", "quest_id": best_avail, "state": "available"}
	if best_active != "":
		return {"marker": "…", "quest_id": best_active, "state": "active"}
	return {"marker": "", "quest_id": "", "state": ""}

func get_active_collectibles(zone_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for qid in QuestDB.get_all_ids():
		if get_state(qid) != "active":
			continue
		var qdef := QuestDB.get_quest(qid)
		var objs: Array = qdef.get("objectives", [])
		var prog := get_progress(qid)
		for i in range(objs.size()):
			var o: Dictionary = objs[i]
			var o_zone: String = str(o.get("zone", ""))
			if (o_zone == zone_id or o_zone == "") and int(prog[i]) < maxi(1, int(o.get("count", 1))):
				out.append({
					"quest_id": qid,
					"obj_type": str(o.get("type", "collect")),
					"obj_target": str(o.get("target", "")),
					"remaining": maxi(1, int(o.get("count", 1))) - int(prog[i])
				})
	return out
