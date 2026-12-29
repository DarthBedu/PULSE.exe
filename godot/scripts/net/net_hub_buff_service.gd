extends RefCounted
class_name NetHubBuffService

## Stateless service managing Net 2.0 Crystal Fountain daily Sync Shrine blessings
## and 2F Byte & Brew Cafe pre-battle drink buffs persisted in Global.p2.

const CRYSTAL_ORDER: Array[String] = ["overclock_sync", "aegis_sync", "fortune_sync"]

const CRYSTAL_BLESSINGS: Dictionary = {
	"overclock_sync": {
		"title": "OVERCLOCK SYNC",
		"short": "OVERCLOCK",
		"desc": "+25% Start Compute & +15% Compute Rate (3 wins)",
		"color": NetPalette.TEAL_LIGHT,
		"charges": 3,
		"start_compute_pct": 25.0,
		"compute_rate_mult": 1.15,
	},
	"aegis_sync": {
		"title": "AEGIS SYNC",
		"short": "AEGIS",
		"desc": "6s Start Barrier & +20% Ult Charge Gain (3 wins)",
		"color": NetPalette.GOLD_LIGHT,
		"charges": 3,
		"start_barrier_sec": 6.0,
		"ult_charge_mult": 1.20,
	},
	"fortune_sync": {
		"title": "DATA HARVEST",
		"short": "HARVEST",
		"desc": "+25% Tokens & +20% EXP on Victory (3 wins)",
		"color": NetPalette.GREEN_LIGHT,
		"charges": 3,
		"token_mult": 1.25,
		"exp_mult": 1.20,
	},
}

const CAFE_ORDER: Array[String] = ["espresso_shot", "matcha_shield", "midnight_mint"]

const CAFE_DRINKS: Dictionary = {
	"house_tea": {
		"title": "HOUSE DATA TEA",
		"short": "DATA TEA",
		"desc": "+10% Compute Rate (2 wins)",
		"cost": 0,
		"hp": 15,
		"syn": 10.0,
		"charges": 2,
		"color": NetPalette.CORAL_LIGHT,
		"compute_rate_mult": 1.10,
	},
	"espresso_shot": {
		"title": "OVERCLOCK ESPRESSO",
		"short": "ESPRESSO",
		"desc": "+1 Buster Tier & +15% Start Compute (2 wins)",
		"cost": 25,
		"hp": 10,
		"syn": 5.0,
		"charges": 2,
		"color": NetPalette.GOLD_MID,
		"buster_tier_bonus": 1,
		"start_compute_pct": 15.0,
	},
	"matcha_shield": {
		"title": "MATCHA GUARD LATTE",
		"short": "MATCHA",
		"desc": "5s Start Barrier & +15% Compute Rate (2 wins)",
		"cost": 25,
		"hp": 15,
		"syn": 5.0,
		"charges": 2,
		"color": NetPalette.GREEN_LIGHT,
		"start_barrier_sec": 5.0,
		"compute_rate_mult": 1.15,
	},
	"midnight_mint": {
		"title": "MIDNIGHT MINT BREW",
		"short": "MINT BREW",
		"desc": "+20% Start Compute, +20% Ult Charge & +20% Tk (2 wins)",
		"cost": 35,
		"hp": 20,
		"syn": 10.0,
		"charges": 2,
		"color": NetPalette.TEAL_LIGHT,
		"start_compute_pct": 20.0,
		"ult_charge_mult": 1.20,
		"token_mult": 1.20,
	},
}

static func _get_crystal_store() -> Dictionary:
	var raw: Variant = Global.p2.get("hub_crystal_blessing", {})
	return raw as Dictionary if raw is Dictionary else {}

static func _get_cafe_store() -> Dictionary:
	var raw: Variant = Global.p2.get("hub_cafe_buff", {})
	return raw as Dictionary if raw is Dictionary else {}

static func is_crystal_claimed_today() -> bool:
	var st: Dictionary = _get_crystal_store()
	return str(st.get("date", "")) == Global.today_key()

static func get_crystal_streak() -> int:
	var st: Dictionary = _get_crystal_store()
	return int(st.get("streak", 0))

static func get_next_streak_bonus_tokens() -> int:
	var next_streak: int = get_crystal_streak() + 1 if not is_crystal_claimed_today() else get_crystal_streak()
	return 10 + mini(maxi(1, next_streak), 7) * 5

static func claim_crystal_blessing(blessing_id: String) -> Dictionary:
	if not CRYSTAL_BLESSINGS.has(blessing_id):
		return {"ok": false, "reason": "invalid"}
	if is_crystal_claimed_today():
		return {"ok": false, "reason": "claimed"}
	var prev: Dictionary = _get_crystal_store()
	var last_date: String = str(prev.get("last_date", ""))
	var prev_streak: int = int(prev.get("streak", 0))
	var today: String = Global.today_key()
	var streak: int = 1
	if last_date != "":
		var t_prev: int = int(Time.get_unix_time_from_datetime_string(last_date + "T00:00:00"))
		var t_today: int = int(Time.get_unix_time_from_datetime_string(today + "T00:00:00"))
		var diff: int = t_today - t_prev
		if diff >= 43200 and diff <= 172800:
			streak = prev_streak + 1
	var bdef: Dictionary = CRYSTAL_BLESSINGS[blessing_id] as Dictionary
	var charges: int = int(bdef.get("charges", 3))
	Global.p2["hub_crystal_blessing"] = {
		"date": today,
		"last_date": today,
		"id": blessing_id,
		"charges": charges,
		"streak": streak,
	}
	PetManager.restore_hp(25)
	PetManager.add_synapse(15.0)
	var bonus_tk: int = 10 + mini(streak, 7) * 5
	InventoryManager.add_tokens(bonus_tk, "crystal_shrine")
	SaveManager.save_game()
	return {"ok": true, "streak": streak, "bonus_tk": bonus_tk, "blessing": bdef}

static func get_active_crystal_blessing() -> Dictionary:
	var st: Dictionary = _get_crystal_store()
	var bid: String = str(st.get("id", ""))
	var charges: int = int(st.get("charges", 0))
	if charges > 0 and CRYSTAL_BLESSINGS.has(bid):
		return {"id": bid, "def": CRYSTAL_BLESSINGS[bid] as Dictionary, "charges": charges}
	return {}

static func is_daily_tea_claimed() -> bool:
	return str(Global.p2.get("net_data_tea_date", "")) == Global.today_key()

static func has_cafe_discount() -> bool:
	return QuestManager.get_state("barista_midnight_blend") == "completed"

static func get_drink_cost(drink_id: String) -> int:
	if not CAFE_DRINKS.has(drink_id):
		return 0
	var ddef: Dictionary = CAFE_DRINKS[drink_id] as Dictionary
	var cost: int = int(ddef.get("cost", 0))
	if cost > 0 and has_cafe_discount():
		return int(round(float(cost) * 0.8))
	return cost

static func claim_daily_tea() -> Dictionary:
	if is_daily_tea_claimed():
		return {"ok": false, "reason": "claimed"}
	Global.p2["net_data_tea_date"] = Global.today_key()
	var has_blend: bool = has_cafe_discount()
	var hp_gain: int = 25 if has_blend else 15
	var syn_gain: float = 20.0 if has_blend else 10.0
	PetManager.restore_hp(hp_gain)
	PetManager.add_synapse(syn_gain)
	var cur: Dictionary = get_active_cafe_buff()
	if cur.is_empty() or str(cur.get("id", "")) == "house_tea":
		Global.p2["hub_cafe_buff"] = {"id": "house_tea", "charges": 2}
	SaveManager.save_game()
	return {"ok": true, "hp": hp_gain, "syn": syn_gain, "has_blend": has_blend}

static func buy_cafe_drink(drink_id: String) -> Dictionary:
	if not CAFE_DRINKS.has(drink_id):
		return {"ok": false, "reason": "invalid"}
	var ddef: Dictionary = CAFE_DRINKS[drink_id] as Dictionary
	var cost: int = get_drink_cost(drink_id)
	if cost <= 0:
		return {"ok": false, "reason": "invalid"}
	if not InventoryManager.spend_tokens(cost):
		return {"ok": false, "reason": "tokens", "cost": cost}
	Global.p2["hub_cafe_buff"] = {"id": drink_id, "charges": int(ddef.get("charges", 2))}
	PetManager.restore_hp(int(ddef.get("hp", 10)))
	PetManager.add_synapse(float(ddef.get("syn", 5.0)))
	SaveManager.save_game()
	return {"ok": true, "cost": cost, "drink": ddef}

static func get_active_cafe_buff() -> Dictionary:
	var st: Dictionary = _get_cafe_store()
	var did: String = str(st.get("id", ""))
	var charges: int = int(st.get("charges", 0))
	if charges > 0 and CAFE_DRINKS.has(did):
		return {"id": did, "def": CAFE_DRINKS[did] as Dictionary, "charges": charges}
	return {}

static func get_active_buff_pills() -> Array[Dictionary]:
	var pills: Array[Dictionary] = []
	var cry: Dictionary = get_active_crystal_blessing()
	if not cry.is_empty():
		var cdef: Dictionary = cry["def"] as Dictionary
		var c_ch: int = int(cry["charges"])
		pills.append({
			"label": "✦ %s ×%d" % [str(cdef.get("short", "SYNC")), c_ch],
			"color": cdef.get("color", NetPalette.TEAL_LIGHT) as Color,
			"full": "✦ %s (%d wins): %s" % [str(cdef.get("title", "SYNC")), c_ch, str(cdef.get("desc", ""))],
		})
	var cafe: Dictionary = get_active_cafe_buff()
	if not cafe.is_empty():
		var ddef: Dictionary = cafe["def"] as Dictionary
		var d_ch: int = int(cafe["charges"])
		pills.append({
			"label": "⊕ %s ×%d" % [str(ddef.get("short", "CAFE")), d_ch],
			"color": ddef.get("color", NetPalette.CORAL_LIGHT) as Color,
			"full": "⊕ %s (%d wins): %s" % [str(ddef.get("title", "CAFE")), d_ch, str(ddef.get("desc", ""))],
		})
	return pills

static func _sum_stat(key: String) -> float:
	var total: float = 0.0
	var cry: Dictionary = get_active_crystal_blessing()
	if not cry.is_empty():
		total += float((cry["def"] as Dictionary).get(key, 0.0))
	var cafe: Dictionary = get_active_cafe_buff()
	if not cafe.is_empty():
		total += float((cafe["def"] as Dictionary).get(key, 0.0))
	return total

static func _mult_stat(key: String) -> float:
	var mult: float = 1.0
	var cry: Dictionary = get_active_crystal_blessing()
	if not cry.is_empty():
		mult *= float((cry["def"] as Dictionary).get(key, 1.0))
	var cafe: Dictionary = get_active_cafe_buff()
	if not cafe.is_empty():
		mult *= float((cafe["def"] as Dictionary).get(key, 1.0))
	return mult

static func get_battle_start_compute_bonus() -> float:
	return _sum_stat("start_compute_pct")

static func get_battle_compute_rate_mult() -> float:
	return _mult_stat("compute_rate_mult")

static func get_battle_ult_charge_mult() -> float:
	return _mult_stat("ult_charge_mult")

static func get_battle_buster_tier_bonus() -> int:
	return int(round(_sum_stat("buster_tier_bonus")))

static func get_battle_start_barrier_sec() -> float:
	return minf(8.0, _sum_stat("start_barrier_sec"))

static func get_battle_token_mult() -> float:
	return _mult_stat("token_mult")

static func get_battle_exp_mult() -> float:
	return _mult_stat("exp_mult")

static func consume_battle_buff_charges() -> Array[String]:
	var expired: Array[String] = []
	var changed: bool = false
	var cry_st: Dictionary = _get_crystal_store()
	var cry_id: String = str(cry_st.get("id", ""))
	var cry_ch: int = int(cry_st.get("charges", 0))
	if cry_ch > 0 and CRYSTAL_BLESSINGS.has(cry_id):
		var next_ch: int = maxi(0, cry_ch - 1)
		cry_st["charges"] = next_ch
		Global.p2["hub_crystal_blessing"] = cry_st
		changed = true
		if next_ch == 0:
			expired.append(str((CRYSTAL_BLESSINGS[cry_id] as Dictionary).get("title", cry_id)))
	var cafe_st: Dictionary = _get_cafe_store()
	var cafe_id: String = str(cafe_st.get("id", ""))
	var cafe_ch: int = int(cafe_st.get("charges", 0))
	if cafe_ch > 0 and CAFE_DRINKS.has(cafe_id):
		var next_cch: int = maxi(0, cafe_ch - 1)
		cafe_st["charges"] = next_cch
		Global.p2["hub_cafe_buff"] = cafe_st
		changed = true
		if next_cch == 0:
			expired.append(str((CAFE_DRINKS[cafe_id] as Dictionary).get("title", cafe_id)))
	if changed:
		SaveManager.save_game()
	return expired
