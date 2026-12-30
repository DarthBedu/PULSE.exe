extends RefCounted
class_name TokenEconomyService

## Centralized service owning all 5 recurring Token Sinks for Option A (Free-Recharging Battle Deck):
##   1. Pre-Battle Overclock Boosters (usable starting in Chapter 1)
##   2. Kairo's Daily Rotating Scrap & Mystery Crate Stand (+ 50 Tk reroll)
##   3. Hex's +8 KB RAM Expansion Chips & 75 Tk MOD Sub-Perk Tuning
##   4. Prisma's Style Boutique: Desk Keepsakes & Buster Shot Trails
##   5. High-Stakes Boss Raid Contracts (60 / 90 Tk entry -> Void Prism + 140-190 Tk)
##
## Persisted inside Global.p2["token_sinks"].

const REROLL_SCRAP_COST: int = 50
const RAM_PER_CHIP_KB: int = 8
const RAM_CHIP_COSTS: Array[int] = [200, 350, 500]
const MOD_TUNE_COST: int = 75

const OVERCLOCK_ORDER: Array[String] = ["instant_boot", "material_magnet", "backup_patch"]
const OVERCLOCK_BOOSTERS: Dictionary = {
	"instant_boot": {
		"id": "instant_boot",
		"name": "Instant Boot",
		"short": "⚡ 100% CMP",
		"cost": 35,
		"desc": "Start your next battle at 100% Compute.",
		"color": Color(0.24, 0.88, 0.96),
	},
	"material_magnet": {
		"id": "material_magnet",
		"name": "Material Magnet",
		"short": "◈ 2× MATS",
		"cost": 40,
		"desc": "Doubles virus upgrade material drops on your next win.",
		"color": Color(0.95, 0.72, 0.28),
	},
	"backup_patch": {
		"id": "backup_patch",
		"name": "Backup Patch",
		"short": "▲ PATCH",
		"cost": 60,
		"desc": "Auto-restores 35% Max HP once if a hit drops you to 0 HP.",
		"color": Color(0.36, 0.94, 0.62),
	},
}

const SCRAP_CRATE_POOL: Array[String] = [
	"Sword", "Priority", "Lantern", "Recall", "Restore", "Barrier", "Clearout"
]

const MOD_SUB_PERKS: Array[Dictionary] = [
	{"id": "cmp_rate", "label": "+4% Compute Rate", "stat": "compute_rate", "val": 0.04},
	{"id": "ult_gain", "label": "+6% Ult Charge", "stat": "ult_charge", "val": 0.06},
	{"id": "bonus_hp", "label": "+15 Max HP", "stat": "max_hp", "val": 15.0},
	{"id": "tok_mult", "label": "+6% Victory Tokens", "stat": "token_mult", "val": 0.06},
	{"id": "brk_bonus", "label": "+15% Break Gain", "stat": "break_mult", "val": 0.15},
]

const DESK_KEEPSAKES: Array[Dictionary] = [
	{
		"id": "pixel_bonsai",
		"icon": "✦",
		"name": "Pixel Bonsai",
		"cost": 150,
		"syn_bonus": 2.0,
		"desc": "Cozy cyber-bonsai on your Desk (+2 Synapse when poking Agent).",
		"line": "That bonsai keeps the Desk calm. Let's stay sharp today!",
	},
	{
		"id": "espresso_mug",
		"icon": "❖",
		"name": "Byte Espresso Mug",
		"cost": 180,
		"syn_bonus": 2.0,
		"desc": "Warm dark-roast mug on your Desk (+2 Synapse when poking Agent).",
		"line": "Warm espresso ready—best fuel before diving into the Grid.",
	},
	{
		"id": "retro_cassette",
		"icon": "♫",
		"name": "Dusk Lo-Fi Deck",
		"cost": 240,
		"syn_bonus": 3.0,
		"desc": "Warm Dusk cassette player on your Desk (+3 Synapse when poking Agent).",
		"line": "Love these lo-fi tracks. Ready for another run whenever you are!",
	},
]

const BUSTER_TRAILS: Array[Dictionary] = [
	{"id": "default", "name": "Agent Signature", "cost": 0, "color": Color(0.25, 0.90, 1.0)},
	{"id": "lantern_gold", "name": "Lantern Amber", "cost": 160, "color": Color(1.0, 0.76, 0.24)},
	{"id": "dusk_teal", "name": "Dusk Teal", "cost": 160, "color": Color(0.24, 0.88, 0.82)},
	{"id": "crimson_pulse", "name": "Crimson Pulse", "cost": 220, "color": Color(1.0, 0.34, 0.48)},
]

const RAID_ORDER: Array[String] = ["raid_gatekeeper_ex", "raid_nightjar_ex"]
const RAID_CONTRACTS: Dictionary = {
	"raid_gatekeeper_ex": {
		"id": "raid_gatekeeper_ex",
		"title": "GATEKEEPER // OVERCLOCK RAID",
		"fee": 60,
		"enemy": "gatekeeper",
		"hp_mult": 1.35,
		"dmg_mult": 1.20,
		"tokens": 140,
		"exp": 320,
		"guaranteed_mats": {"void_prism": 1, "flux_coil": 1},
		"reward": "Breaker",
		"desc": "4×3 Arena · Armored Boss · Pays 140+ Tk & Void Prism!",
	},
	"raid_nightjar_ex": {
		"id": "raid_nightjar_ex",
		"title": "NIGHTJAR // BLACKOUT RAID",
		"fee": 90,
		"enemy": "nightjar",
		"hp_mult": 1.30,
		"dmg_mult": 1.20,
		"tokens": 190,
		"exp": 450,
		"guaranteed_mats": {"void_prism": 1, "echo_core": 2},
		"reward": "Lantern",
		"desc": "4×3 Arena · Cloaking Boss · Pays 190+ Tk & Void Prism!",
	},
}

static func _ensure_store() -> Dictionary:
	if not Global.p2.has("token_sinks") or not (Global.p2["token_sinks"] is Dictionary):
		Global.p2["token_sinks"] = {
			"boosters": {},
			"scrap_day": "",
			"scrap_rerolls": 0,
			"scrap_bought": [],
			"ram_chips": 0,
			"mod_perks": {},
			"keepsakes": [],
			"trails": ["default"],
			"active_trail": "default",
		}
	var st: Dictionary = Global.p2["token_sinks"] as Dictionary
	if not st.has("boosters") or not (st["boosters"] is Dictionary):
		st["boosters"] = {}
	if not st.has("scrap_bought") or not (st["scrap_bought"] is Array):
		st["scrap_bought"] = []
	if not st.has("mod_perks") or not (st["mod_perks"] is Dictionary):
		st["mod_perks"] = {}
	if not st.has("keepsakes") or not (st["keepsakes"] is Array):
		st["keepsakes"] = []
	if not st.has("trails") or not (st["trails"] is Array):
		st["trails"] = ["default"]
	if not (st["trails"] as Array).has("default"):
		(st["trails"] as Array).append("default")
	if str(st.get("active_trail", "")) == "":
		st["active_trail"] = "default"
	return st

static func _sync_scrap_day(st: Dictionary) -> void:
	var today: String = Global.today_key()
	if str(st.get("scrap_day", "")) != today:
		st["scrap_day"] = today
		st["scrap_rerolls"] = 0
		st["scrap_bought"] = []

# --- SINK 1: PRE-BATTLE OVERCLOCK BOOSTERS ---

static func has_booster(booster_id: String) -> bool:
	var st: Dictionary = _ensure_store()
	var boosts: Dictionary = st["boosters"] as Dictionary
	return int(boosts.get(booster_id, 0)) > 0

static func get_active_booster_ids() -> Array[String]:
	var out: Array[String] = []
	for bid in OVERCLOCK_ORDER:
		if has_booster(bid):
			out.append(bid)
	return out

static func buy_booster(booster_id: String) -> Dictionary:
	if not OVERCLOCK_BOOSTERS.has(booster_id):
		return {"ok": false, "msg": "Unknown booster."}
	if has_booster(booster_id):
		return {"ok": false, "msg": "Already armed for next battle!"}
	var bdef: Dictionary = OVERCLOCK_BOOSTERS[booster_id] as Dictionary
	var cost: int = int(bdef.get("cost", 35))
	if not InventoryManager.spend_tokens(cost):
		return {"ok": false, "msg": "Need %d Tokens." % cost}
	var st: Dictionary = _ensure_store()
	var boosts: Dictionary = st["boosters"] as Dictionary
	boosts[booster_id] = 1
	SaveManager.save_game()
	return {"ok": true, "msg": "%s armed!" % str(bdef.get("name", booster_id)), "cost": cost}

static func consume_battle_start_boosters() -> Dictionary:
	var out: Dictionary = {"instant_boot": false}
	var st: Dictionary = _ensure_store()
	var boosts: Dictionary = st["boosters"] as Dictionary
	if int(boosts.get("instant_boot", 0)) > 0:
		boosts.erase("instant_boot")
		out["instant_boot"] = true
		SaveManager.save_game()
	return out

static func consume_victory_boosters() -> Dictionary:
	var out: Dictionary = {"double_mats": false}
	var st: Dictionary = _ensure_store()
	var boosts: Dictionary = st["boosters"] as Dictionary
	if int(boosts.get("material_magnet", 0)) > 0:
		boosts.erase("material_magnet")
		out["double_mats"] = true
		SaveManager.save_game()
	return out

static func try_trigger_backup_patch() -> bool:
	var st: Dictionary = _ensure_store()
	var boosts: Dictionary = st["boosters"] as Dictionary
	if int(boosts.get("backup_patch", 0)) > 0:
		boosts.erase("backup_patch")
		SaveManager.save_game()
		return true
	return false

# --- SINK 2: KAIRO'S DAILY ROTATING SCRAP & CRATE STAND ---

static func get_scrap_offers() -> Array[Dictionary]:
	var st: Dictionary = _ensure_store()
	_sync_scrap_day(st)
	var day_str: String = str(st.get("scrap_day", ""))
	var rerolls: int = int(st.get("scrap_rerolls", 0))
	var bought: Array = st["scrap_bought"] as Array
	var h: int = rerolls * 31
	for i in range(day_str.length()):
		h += day_str.unicode_at(i) * (i + 3)

	var offers: Array[Dictionary] = []
	if (h % 2) == 0:
		offers.append({
			"slot": 0, "type": "mat", "mat_id": "data_shard", "qty": 2,
			"name": "2× Data Shard", "cost": 60, "bought": bought.has(0),
			"desc": "Basic Prompt upgrade material.",
		})
	else:
		offers.append({
			"slot": 0, "type": "mat", "mat_id": "iron_plate", "qty": 2,
			"name": "2× Iron Plate", "cost": 75, "bought": bought.has(0),
			"desc": "Armor & breaker Prompt upgrade material.",
		})

	if ((h / 2) % 2) == 0:
		offers.append({
			"slot": 1, "type": "mat", "mat_id": "echo_core", "qty": 2,
			"name": "2× Echo Core", "cost": 85, "bought": bought.has(1),
			"desc": "Disrupt & stealth Prompt upgrade material.",
		})
	else:
		offers.append({
			"slot": 1, "type": "mat", "mat_id": "flux_coil", "qty": 1,
			"name": "1× Flux Coil", "cost": 110, "bought": bought.has(1),
			"desc": "Rare coil used in Mk III Prompt forging.",
		})

	offers.append({
		"slot": 2, "type": "crate", "mat_id": "flux_coil", "qty": 1,
		"name": "Mystery Supply Crate", "cost": 140, "bought": bought.has(2),
		"desc": "1× Random Rare Prompt + 1× Flux Coil (25% bonus Void Prism!).",
	})
	return offers

static func buy_scrap_offer(slot_idx: int) -> Dictionary:
	var offers: Array[Dictionary] = get_scrap_offers()
	if slot_idx < 0 or slot_idx >= offers.size():
		return {"ok": false, "msg": "Invalid slot."}
	var offer: Dictionary = offers[slot_idx]
	if bool(offer.get("bought", false)):
		return {"ok": false, "msg": "Sold out! Reroll to restock."}
	var cost: int = int(offer.get("cost", 60))
	if not InventoryManager.spend_tokens(cost):
		return {"ok": false, "msg": "Need %d Tokens." % cost}
	var st: Dictionary = _ensure_store()
	var bought: Array = st["scrap_bought"] as Array
	bought.append(slot_idx)
	var summary: String = ""
	if str(offer.get("type", "mat")) == "crate":
		var pid: String = SCRAP_CRATE_POOL[randi() % SCRAP_CRATE_POOL.size()]
		PromptUpgradeService.unlock_prompt(pid)
		InventoryManager.add_prompt(pid, 1)
		PromptUpgradeService.add_material("flux_coil", 1)
		summary = "+1 %s & +1 Flux Coil" % pid
		if randf() < 0.25:
			PromptUpgradeService.add_material("void_prism", 1)
			summary += " +1 Void Prism!"
	else:
		var mid: String = str(offer.get("mat_id", "data_shard"))
		var qty: int = int(offer.get("qty", 1))
		PromptUpgradeService.add_material(mid, qty)
		summary = "+%d %s" % [qty, PromptUpgradeService.get_material_name(mid)]
	SaveManager.save_game()
	return {"ok": true, "msg": summary, "cost": cost}

static func reroll_scrap_offers() -> Dictionary:
	if not InventoryManager.spend_tokens(REROLL_SCRAP_COST):
		return {"ok": false, "msg": "Need %d Tokens to restock." % REROLL_SCRAP_COST}
	var st: Dictionary = _ensure_store()
	_sync_scrap_day(st)
	st["scrap_rerolls"] = int(st.get("scrap_rerolls", 0)) + 1
	st["scrap_bought"] = []
	SaveManager.save_game()
	return {"ok": true, "msg": "Counter restocked!", "cost": REROLL_SCRAP_COST}

# --- SINK 3: HEX'S +8 KB RAM EXPANSIONS & MOD SUB-PERK TUNING ---

static func get_ram_chips_bought() -> int:
	var st: Dictionary = _ensure_store()
	return clampi(int(st.get("ram_chips", 0)), 0, RAM_CHIP_COSTS.size())

static func get_bonus_ram_kb() -> int:
	return get_ram_chips_bought() * RAM_PER_CHIP_KB

static func get_next_ram_chip_cost() -> int:
	var bought: int = get_ram_chips_bought()
	if bought >= RAM_CHIP_COSTS.size():
		return 0
	return RAM_CHIP_COSTS[bought]

static func buy_ram_chip() -> Dictionary:
	var cost: int = get_next_ram_chip_cost()
	if cost <= 0:
		return {"ok": false, "msg": "All RAM Expansion Chips installed!"}
	if not InventoryManager.spend_tokens(cost):
		return {"ok": false, "msg": "Need %d Tokens." % cost}
	var st: Dictionary = _ensure_store()
	st["ram_chips"] = get_ram_chips_bought() + 1
	SaveManager.save_game()
	return {"ok": true, "msg": "+%d KB RAM installed! (%d/%d)" % [RAM_PER_CHIP_KB, get_ram_chips_bought(), RAM_CHIP_COSTS.size()], "cost": cost}

static func get_mod_perk(mod_id: String) -> Dictionary:
	var st: Dictionary = _ensure_store()
	var perks: Dictionary = st["mod_perks"] as Dictionary
	var perk_id: String = str(perks.get(mod_id, ""))
	if perk_id == "":
		return {}
	for pk in MOD_SUB_PERKS:
		if str(pk.get("id", "")) == perk_id:
			return (pk as Dictionary).duplicate(true)
	return {}

static func tune_mod_perk(mod_id: String) -> Dictionary:
	if ModService.get_owned_level(mod_id) <= 0:
		return {"ok": false, "msg": "Own this MOD first to tune it."}
	if not InventoryManager.spend_tokens(MOD_TUNE_COST):
		return {"ok": false, "msg": "Need %d Tokens to tune." % MOD_TUNE_COST}
	var st: Dictionary = _ensure_store()
	var perks: Dictionary = st["mod_perks"] as Dictionary
	var prev_id: String = str(perks.get(mod_id, ""))
	var candidates: Array[Dictionary] = []
	for pk in MOD_SUB_PERKS:
		if str(pk.get("id", "")) != prev_id:
			candidates.append(pk as Dictionary)
	var picked: Dictionary = candidates[randi() % candidates.size()] if not candidates.is_empty() else MOD_SUB_PERKS[0]
	perks[mod_id] = str(picked.get("id", ""))
	SaveManager.save_game()
	return {"ok": true, "perk": picked.duplicate(true), "msg": "Tuned: %s!" % str(picked.get("label", ""))}

static func get_equipped_perk_totals() -> Dictionary:
	var out: Dictionary = {
		"compute_rate": 0.0,
		"ult_charge": 0.0,
		"max_hp": 0.0,
		"token_mult": 0.0,
		"break_mult": 0.0,
	}
	for mid in ModService.get_equipped_ids():
		var pk: Dictionary = get_mod_perk(mid)
		if pk.is_empty():
			continue
		var sk: String = str(pk.get("stat", ""))
		if out.has(sk):
			out[sk] = float(out[sk]) + float(pk.get("val", 0.0))
	return out

# --- SINK 4: PRISMA'S DESK KEEPSAKES & BUSTER SHOT TRAILS ---

static func owns_keepsake(keepsake_id: String) -> bool:
	var st: Dictionary = _ensure_store()
	return (st["keepsakes"] as Array).has(keepsake_id)

static func get_owned_keepsakes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in DESK_KEEPSAKES:
		if owns_keepsake(str(k.get("id", ""))):
			out.append(k as Dictionary)
	return out

static func buy_keepsake(keepsake_id: String) -> Dictionary:
	var found: Dictionary = {}
	for k in DESK_KEEPSAKES:
		if str(k.get("id", "")) == keepsake_id:
			found = k as Dictionary
			break
	if found.is_empty():
		return {"ok": false, "msg": "Unknown keepsake."}
	if owns_keepsake(keepsake_id):
		return {"ok": false, "msg": "Already on your Desk!"}
	var cost: int = int(found.get("cost", 150))
	if not InventoryManager.spend_tokens(cost):
		return {"ok": false, "msg": "Need %d Tokens." % cost}
	var st: Dictionary = _ensure_store()
	(st["keepsakes"] as Array).append(keepsake_id)
	SaveManager.save_game()
	return {"ok": true, "msg": "Placed %s on your Desk!" % str(found.get("name", keepsake_id)), "cost": cost}

static func get_keepsake_poke_synapse_bonus() -> float:
	var bonus: float = 0.0
	for k in get_owned_keepsakes():
		bonus += float(k.get("syn_bonus", 0.0))
	return bonus

static func owns_buster_trail(trail_id: String) -> bool:
	if trail_id == "default":
		return true
	var st: Dictionary = _ensure_store()
	return (st["trails"] as Array).has(trail_id)

static func get_active_buster_trail_id() -> String:
	var st: Dictionary = _ensure_store()
	var tid: String = str(st.get("active_trail", "default"))
	return tid if owns_buster_trail(tid) else "default"

static func get_active_buster_trail_color(fallback: Color) -> Color:
	var tid: String = get_active_buster_trail_id()
	if tid == "default":
		return fallback
	for tr in BUSTER_TRAILS:
		if str(tr.get("id", "")) == tid:
			var c: Variant = tr.get("color", fallback)
			return c as Color if c is Color else fallback
	return fallback

static func buy_or_equip_buster_trail(trail_id: String) -> Dictionary:
	var found: Dictionary = {}
	for tr in BUSTER_TRAILS:
		if str(tr.get("id", "")) == trail_id:
			found = tr as Dictionary
			break
	if found.is_empty():
		return {"ok": false, "msg": "Unknown trail."}
	var st: Dictionary = _ensure_store()
	if not owns_buster_trail(trail_id):
		var cost: int = int(found.get("cost", 160))
		if not InventoryManager.spend_tokens(cost):
			return {"ok": false, "msg": "Need %d Tokens." % cost}
		(st["trails"] as Array).append(trail_id)
	st["active_trail"] = trail_id
	SaveManager.save_game()
	return {"ok": true, "msg": "%s equipped!" % str(found.get("name", trail_id))}

# --- SINK 5: BOSS RAID CONTRACTS ---

static func is_raid_unlocked(raid_id: String) -> bool:
	var gk_done: bool = StoryManager.get_chapter() >= 2 or Global.wave_records.has("0")
	if raid_id == "raid_gatekeeper_ex":
		return gk_done
	if raid_id == "raid_nightjar_ex":
		return StoryManager.get_chapter() >= 2 and gk_done
	return false

static func start_raid_contract(raid_id: String) -> Dictionary:
	if not RAID_CONTRACTS.has(raid_id):
		return {"ok": false, "msg": "Unknown contract."}
	if not is_raid_unlocked(raid_id):
		return {"ok": false, "msg": "Clear Ch 1.6 Gatekeeper first!"}
	var rdef: Dictionary = RAID_CONTRACTS[raid_id] as Dictionary
	var fee: int = int(rdef.get("fee", 60))
	if not InventoryManager.spend_tokens(fee):
		return {"ok": false, "msg": "Contract fee is %d Tokens." % fee}
	SaveManager.save_game()
	var cfg: Dictionary = {
		"id": raid_id,
		"area": "boss",
		"name": str(rdef.get("title", "BOSS RAID")),
		"enemies": [[str(rdef.get("enemy", "gatekeeper")), 4, 1]],
		"traps": {"0,1": "overclock", "1,0": "spike", "1,3": "spike"},
		"lanes": 4,
		"boss": true,
		"is_raid_contract": true,
		"hp_mult": float(rdef.get("hp_mult", 1.35)),
		"dmg_mult": float(rdef.get("dmg_mult", 1.20)),
		"tokens": int(rdef.get("tokens", 140)),
		"exp": int(rdef.get("exp", 320)),
		"reward": str(rdef.get("reward", "Breaker")),
		"guaranteed_mats": (rdef.get("guaranteed_mats", {}) as Dictionary).duplicate(true),
	}
	return {"ok": true, "config": cfg, "fee": fee}

# --- SMART AFFORDABILITY & TOKEN GUIDE ---

static func has_affordable_action() -> bool:
	var tk: int = Global.tokens
	for bid in OVERCLOCK_ORDER:
		if not has_booster(bid) and tk >= int((OVERCLOCK_BOOSTERS[bid] as Dictionary).get("cost", 35)):
			return true
	if tk >= 150 and get_owned_keepsakes().size() < DESK_KEEPSAKES.size():
		return true
	if Global.is_net_shop_online():
		var ram_cost: int = get_next_ram_chip_cost()
		if ram_cost > 0 and tk >= ram_cost and ModService.is_mods_unlocked():
			return true
		for up in InventoryManager.UPGRADE_ITEMS:
			var uid: String = str(up.get("id", ""))
			if InventoryManager.get_upgrade_count(uid) < int(up.get("max_level", 10)) and tk >= InventoryManager.get_upgrade_price(uid):
				return true
	return false

static func get_token_guide_recommendations() -> Array[Dictionary]:
	var net_open: bool = Global.is_net_shop_online()
	var mods_open: bool = ModService.is_mods_unlocked()
	var gk_done: bool = StoryManager.get_chapter() >= 2 or Global.wave_records.has("0")
	var recs: Array[Dictionary] = [
		{
			"id": "shop_upgrades",
			"title": "Kairo's Core Upgrades & Deck Copies",
			"desc": "Buy permanent HP/Shot/Compute boosts, or collect up to 3 copies of a Prompt for Super Combos.",
			"target": "shop_buy",
			"unlocked": net_open,
			"cta": "OPEN SHOP ▸" if net_open else "Unlocks after Ch 1.6 Gatekeeper",
		},
		{
			"id": "scrap_stand",
			"title": "Kairo's Daily Scrap & Mystery Crate",
			"desc": "Buy rotating Mk II/III upgrade materials (60–140 Tk) or reroll stock for 50 Tk.",
			"target": "shop_upgrade",
			"unlocked": net_open,
			"cta": "SCRAP & UPGRADE ▸" if net_open else "Unlocks after Ch 1.6 Gatekeeper",
		},
		{
			"id": "hex_ram",
			"title": "Hex's +8 KB RAM Chips & MOD Tuning",
			"desc": "Install permanent +8 KB RAM slots (200–500 Tk) or tune bonus perks on any MOD (75 Tk).",
			"target": "agent_mods",
			"unlocked": mods_open,
			"cta": "OPEN MODS ▸" if mods_open else "Unlocks in Ch 2.3 (Mod Forge)",
		},
		{
			"id": "raid_contracts",
			"title": "Boss Raid Contracts (60–90 Tk)",
			"desc": "Pay entry fees for 4×3 Boss Raids that guarantee Void Prisms & 140–190+ Tk payouts.",
			"target": "grid_modes",
			"unlocked": gk_done,
			"cta": "OPEN RAIDS ▸" if gk_done else "Unlocks after Ch 1.6 Gatekeeper",
		},
		{
			"id": "cafe_arcade",
			"title": "Byte & Brew Cafe & PixelPop Arcade",
			"desc": "Order 25–35 Tk pre-battle drink buffs or play Capsule Drop (40 Tk) inside Net 2.0.",
			"target": "net_home",
			"unlocked": net_open,
			"cta": "VISIT NET 2.0 ▸" if net_open else "Unlocks after Ch 1.6 Gatekeeper",
		},
	]
	return recs
