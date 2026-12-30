extends RefCounted
class_name ModService

## Stateless service managing owned/equipped Agent MODs, RAM budget, passes, and combat bonuses.
## State persists inside Global.p2["mods"].

static func _ensure_store() -> Dictionary:
	if not Global.p2.has("mods") or not (Global.p2["mods"] is Dictionary):
		Global.p2["mods"] = {"unlocked": false, "owned": {}, "equipped": [], "passes": []}
	var store: Dictionary = Global.p2["mods"] as Dictionary
	if not store.has("owned") or not (store["owned"] is Dictionary):
		store["owned"] = {}
	if not store.has("equipped") or not (store["equipped"] is Array):
		store["equipped"] = []
	if not store.has("passes") or not (store["passes"] is Array):
		store["passes"] = []
	return store

static func is_mods_unlocked() -> bool:
	var store: Dictionary = _ensure_store()
	if bool(store.get("unlocked", false)):
		return true
	if StoryManager.get_chapter() >= 3:
		return true
	if StoryManager.get_chapter() == 2 and int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 3:
		return true
	return false

static func unlock_mods() -> void:
	var store: Dictionary = _ensure_store()
	if not bool(store.get("unlocked", false)):
		store["unlocked"] = true
		SaveManager.save_game()

static func get_max_ram_kb() -> int:
	return ModDB.get_max_ram_kb(Global.level) + TokenEconomyService.get_bonus_ram_kb()

static func get_used_ram_kb() -> int:
	var used: int = 0
	for mid in get_equipped_ids():
		var m: Dictionary = ModDB.get_mod(mid)
		used += int(m.get("ram_kb", 0))
	return used

static func get_free_ram_kb() -> int:
	return maxi(0, get_max_ram_kb() - get_used_ram_kb())

static func get_owned_level(mod_id: String) -> int:
	var store: Dictionary = _ensure_store()
	var owned: Dictionary = store["owned"] as Dictionary
	return int(owned.get(mod_id, 0))

static func get_owned_combat_ids() -> Array[String]:
	var store: Dictionary = _ensure_store()
	var owned: Dictionary = store["owned"] as Dictionary
	var out: Array[String] = []
	for mid in ModDB.get_combat_mod_ids():
		if int(owned.get(mid, 0)) > 0:
			out.append(mid)
	return out

static func get_equipped_ids() -> Array[String]:
	var store: Dictionary = _ensure_store()
	var eq: Array = store["equipped"] as Array
	var out: Array[String] = []
	for item in eq:
		var mid: String = str(item)
		if not out.has(mid) and get_owned_level(mid) > 0:
			out.append(mid)
	return out

static func is_equipped(mod_id: String) -> bool:
	return get_equipped_ids().has(mod_id)

static func has_pass(pass_id: String) -> bool:
	var store: Dictionary = _ensure_store()
	var passes: Array = store["passes"] as Array
	return passes.has(pass_id)

static func get_owned_passes() -> Array[String]:
	var store: Dictionary = _ensure_store()
	var passes: Array = store["passes"] as Array
	var out: Array[String] = []
	for p in passes:
		out.append(str(p))
	return out

static func grant_pass(pass_id: String) -> bool:
	var m: Dictionary = ModDB.get_mod(pass_id)
	if m.is_empty() or str(m.get("category", "")) != "pass":
		return false
	var store: Dictionary = _ensure_store()
	var passes: Array = store["passes"] as Array
	if passes.has(pass_id):
		return false
	passes.append(pass_id)
	SaveManager.save_game()
	return true

static func buy_mod(mod_id: String) -> Dictionary:
	var m: Dictionary = ModDB.get_mod(mod_id)
	if m.is_empty():
		return {"ok": false, "msg": "Unknown MOD."}
	if bool(m.get("grant_only", false)):
		return {"ok": false, "msg": "This pass is granted by Hex."}
	if get_owned_level(mod_id) > 0:
		return {"ok": false, "msg": "Already owned."}
	var price: int = int(m.get("price", 0))
	if not InventoryManager.spend_tokens(price):
		return {"ok": false, "msg": "Need %d Tokens." % price}
	var store: Dictionary = _ensure_store()
	var owned: Dictionary = store["owned"] as Dictionary
	owned[mod_id] = 1
	SaveManager.save_game()
	return {"ok": true, "msg": "Purchased %s!" % str(m.get("name", mod_id))}

static func upgrade_mod(mod_id: String) -> Dictionary:
	var cur_lvl: int = get_owned_level(mod_id)
	if cur_lvl <= 0:
		return {"ok": false, "msg": "MOD not owned."}
	if cur_lvl >= ModDB.MAX_MOD_LEVEL:
		return {"ok": false, "msg": "Already at Max Level."}
	var cost: int = ModDB.get_upgrade_cost(mod_id, cur_lvl)
	if cost <= 0:
		return {"ok": false, "msg": "Cannot upgrade further."}
	if not InventoryManager.spend_tokens(cost):
		return {"ok": false, "msg": "Need %d Tokens." % cost}
	var store: Dictionary = _ensure_store()
	var owned: Dictionary = store["owned"] as Dictionary
	owned[mod_id] = cur_lvl + 1
	SaveManager.save_game()
	var m: Dictionary = ModDB.get_mod(mod_id)
	return {"ok": true, "msg": "Upgraded %s to Lv %d!" % [str(m.get("name", mod_id)), cur_lvl + 1]}

static func equip_mod(mod_id: String) -> Dictionary:
	var m: Dictionary = ModDB.get_mod(mod_id)
	if m.is_empty() or str(m.get("category", "")) == "pass":
		return {"ok": false, "msg": "Cannot equip in combat slots."}
	if get_owned_level(mod_id) <= 0:
		return {"ok": false, "msg": "MOD not owned."}
	var eq: Array[String] = get_equipped_ids()
	if eq.has(mod_id):
		return {"ok": false, "msg": "Already equipped."}
	if eq.size() >= ModDB.MAX_COMBAT_SLOTS:
		return {"ok": false, "msg": "All %d combat slots are full." % ModDB.MAX_COMBAT_SLOTS}
	var ram_cost: int = int(m.get("ram_kb", 0))
	if get_used_ram_kb() + ram_cost > get_max_ram_kb():
		return {"ok": false, "msg": "Not enough RAM (%d KB free, needs %d KB)." % [get_free_ram_kb(), ram_cost]}
	var store: Dictionary = _ensure_store()
	var eq_arr: Array = store["equipped"] as Array
	eq_arr.append(mod_id)
	SaveManager.save_game()
	return {"ok": true, "msg": "Equipped %s." % str(m.get("name", mod_id))}

static func unequip_mod(mod_id: String) -> bool:
	var store: Dictionary = _ensure_store()
	var eq_arr: Array = store["equipped"] as Array
	var idx: int = eq_arr.find(mod_id)
	if idx < 0:
		return false
	eq_arr.remove_at(idx)
	SaveManager.save_game()
	return true

static func get_equipped_dim_map() -> Dictionary:
	var seen_cats: Dictionary = {}
	var out: Dictionary = {}
	for mid in get_equipped_ids():
		var m: Dictionary = ModDB.get_mod(mid)
		var cat: String = str(m.get("category", ""))
		if seen_cats.has(cat):
			out[mid] = ModDB.SAME_CATEGORY_DIM_MULT
		else:
			seen_cats[cat] = true
			out[mid] = 1.0
	return out

static func get_combat_bonuses() -> Dictionary:
	var totals: Dictionary = {
		"max_hp": 0,
		"barrier_sec": 0.0,
		"dmg_mult": 0.0,
		"crit_chance": 0.0,
		"def": 0.0,
		"strike_atk": 0.0,
		"disrupt_atk": 0.0,
		"strike_res": 0.0,
		"disrupt_res": 0.0,
	}
	var dim_map: Dictionary = get_equipped_dim_map()
	for mid in get_equipped_ids():
		var lvl: int = get_owned_level(mid)
		if lvl <= 0:
			continue
		var dim: float = float(dim_map.get(mid, 1.0))
		var stats: Dictionary = ModDB.get_level_stats(mid, lvl)
		if stats.has("max_hp"):
			totals["max_hp"] = int(totals["max_hp"]) + int(round(float(stats["max_hp"]) * dim))
		if stats.has("barrier_sec"):
			totals["barrier_sec"] = float(totals["barrier_sec"]) + float(stats["barrier_sec"]) * dim
		if stats.has("dmg_mult"):
			totals["dmg_mult"] = float(totals["dmg_mult"]) + float(stats["dmg_mult"]) * dim
		if stats.has("crit_chance"):
			totals["crit_chance"] = float(totals["crit_chance"]) + float(stats["crit_chance"]) * dim
		if stats.has("def"):
			totals["def"] = float(totals["def"]) + float(stats["def"]) * dim
		if stats.has("strike_atk"):
			totals["strike_atk"] = float(totals["strike_atk"]) + float(stats["strike_atk"]) * dim
		if stats.has("disrupt_atk"):
			totals["disrupt_atk"] = float(totals["disrupt_atk"]) + float(stats["disrupt_atk"]) * dim
		if stats.has("strike_res"):
			totals["strike_res"] = float(totals["strike_res"]) + float(stats["strike_res"]) * dim
		if stats.has("disrupt_res"):
			totals["disrupt_res"] = float(totals["disrupt_res"]) + float(stats["disrupt_res"]) * dim
	var perk_hp: int = int(round(float(TokenEconomyService.get_equipped_perk_totals().get("max_hp", 0.0))))
	if perk_hp > 0:
		totals["max_hp"] = int(totals["max_hp"]) + perk_hp
	return totals

static func get_battle_max_hp() -> int:
	if LevelManager != null:
		return int(LevelManager.get_effective_stats("active").get("max_hp", Global.max_hp + int(get_combat_bonuses().get("max_hp", 0))))
	return Global.max_hp + int(get_combat_bonuses().get("max_hp", 0))
