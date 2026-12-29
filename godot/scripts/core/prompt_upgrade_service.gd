extends RefCounted
class_name PromptUpgradeService

## Stateless service owning Prompt blueprint unlocks, virus upgrade materials,
## Mk I–III mechanical grades (lower grades stay selectable!), and the Prompt Recycler.
## State persists inside Global.p2:
##   - "unlocked_prompts": Array[String]
##   - "materials": Dictionary {mat_id: count}
##   - "prompt_grades": Dictionary {prompt_id: max_unlocked_grade (1..3)}
##   - "prompt_selected_grades": Dictionary {prompt_id: active_grade (1..max_grade)}

const MAX_GRADE: int = 3
const RECYCLE_COUNT: int = 5
const RECYCLE_FEE_TK: int = 20
const RESTOCK_MULT_BY_GRADE: Dictionary = {1: 1.0, 2: 1.6, 3: 2.4}
const RECYCLE_POOL: Array[String] = [
	"Sword", "Priority", "Lullaby", "Dawn", "Breaker", "Recall", "Keepsake", "Streak", "Done"
]

const MATERIALS: Dictionary = {
	"data_shard": {"name": "Data Shard", "short": "SHRD", "color": Color(0.35, 0.90, 1.0)},
	"echo_core": {"name": "Echo Core", "short": "ECHO", "color": Color(0.80, 0.45, 1.0)},
	"iron_plate": {"name": "Iron Plate", "short": "IRON", "color": Color(1.0, 0.65, 0.35)},
	"void_prism": {"name": "Void Prism", "short": "PRSM", "color": Color(1.0, 0.35, 0.72)},
	"flux_coil": {"name": "Flux Coil", "short": "FLUX", "color": Color(1.0, 0.86, 0.30)},
}

const MATERIAL_ORDER: Array[String] = [
	"data_shard", "echo_core", "iron_plate", "void_prism", "flux_coil"
]

const GRADE_SPECS: Dictionary = {
	"Cannon": [
		{"compute_cost": 40.0, "dmg": 28, "perk": "Stops on first enemy hit", "pierce": false, "crack_panel": false},
		{"compute_cost": 55.0, "dmg": 34, "perk": "Pierces entire lane", "pierce": true, "crack_panel": false},
		{"compute_cost": 70.0, "dmg": 40, "perk": "Pierces & cracks hit panels", "pierce": true, "crack_panel": true},
	],
	"QuickShot": [
		{"compute_cost": 40.0, "dmg": 30, "shots": 3, "perk": "3 rapid lane shots", "bonus_ult_charge": 0.0},
		{"compute_cost": 50.0, "dmg": 44, "shots": 4, "perk": "4 rapid lane shots", "bonus_ult_charge": 0.0},
		{"compute_cost": 60.0, "dmg": 60, "shots": 5, "perk": "5 shots + 12 Ult Charge", "bonus_ult_charge": 12.0},
	],
	"Tick": [
		{"compute_cost": 40.0, "dmg": 26, "pierce": true, "perk": "Pierces lane", "refund_compute": 0.0, "stun_sec": 0.0},
		{"compute_cost": 50.0, "dmg": 32, "pierce": true, "perk": "Pierces + 12% CMP refund", "refund_compute": 12.0, "stun_sec": 0.0},
		{"compute_cost": 60.0, "dmg": 38, "pierce": true, "perk": "Pierces + 20% CMP + 0.8s stun", "refund_compute": 20.0, "stun_sec": 0.8},
	],
	"Jump": [
		{"compute_cost": 40.0, "dmg": 0, "perk": "Warp to safe tile", "bonus_barrier_sec": 0.0, "bonus_ult_charge": 0.0},
		{"compute_cost": 40.0, "dmg": 0, "perk": "Warp + 1.5s Barrier", "bonus_barrier_sec": 1.5, "bonus_ult_charge": 0.0},
		{"compute_cost": 50.0, "dmg": 0, "perk": "Warp + 2.5s Barrier + 10 Ult", "bonus_barrier_sec": 2.5, "bonus_ult_charge": 10.0},
	],
	"Spread": [
		{"compute_cost": 70.0, "dmg": 20, "perk": "3-lane splash", "apply_primer": "", "bonus_break": 0.0},
		{"compute_cost": 75.0, "dmg": 26, "perk": "Splash applies Disrupt primer", "apply_primer": "Disrupt", "bonus_break": 0.0},
		{"compute_cost": 85.0, "dmg": 32, "perk": "Disrupt primer + 18 Break", "apply_primer": "Disrupt", "bonus_break": 18.0},
	],
	"Sword": [
		{"compute_cost": 70.0, "dmg": 48, "cleave_depth": 1, "perk": "1-tile front slash", "break_armor": false},
		{"compute_cost": 75.0, "dmg": 56, "cleave_depth": 2, "perk": "2-tile deep cleave", "break_armor": false},
		{"compute_cost": 85.0, "dmg": 64, "cleave_depth": 2, "perk": "2-tile cleave + shatters Armor", "break_armor": true},
	],
	"Heal": [
		{"compute_cost": 70.0, "dmg": 35, "perk": "Restores 35 HP", "cleanse_lock": false, "bonus_barrier_sec": 0.0},
		{"compute_cost": 70.0, "dmg": 45, "perk": "+45 HP + cures Prompt Lock", "cleanse_lock": true, "bonus_barrier_sec": 0.0},
		{"compute_cost": 80.0, "dmg": 60, "perk": "+60 HP + cure + 2s Barrier", "cleanse_lock": true, "bonus_barrier_sec": 2.0},
	],
	"Barrier": [
		{"compute_cost": 70.0, "dmg": 0, "shield_sec": 3.5, "perk": "3.5s Energy Barrier", "refund_compute": 0.0, "bonus_ult_charge": 0.0},
		{"compute_cost": 70.0, "dmg": 0, "shield_sec": 5.0, "perk": "5s Barrier + 15% CMP refund", "refund_compute": 15.0, "bonus_ult_charge": 0.0},
		{"compute_cost": 80.0, "dmg": 0, "shield_sec": 6.5, "perk": "6.5s + 20% CMP + 12 Ult", "refund_compute": 20.0, "bonus_ult_charge": 12.0},
	],
	"Snooze": [
		{"compute_cost": 70.0, "dmg": 0, "stun_sec": 2.5, "perk": "Freezes all 2.5s", "bonus_break": 0.0},
		{"compute_cost": 75.0, "dmg": 0, "stun_sec": 3.2, "perk": "Freezes 3.2s + 15 Break", "bonus_break": 15.0},
		{"compute_cost": 80.0, "dmg": 0, "stun_sec": 4.0, "perk": "Freezes 4.0s + 25 Break", "bonus_break": 25.0},
	],
	"Bomb": [
		{"compute_cost": 70.0, "dmg": 28, "perk": "Targets weakest 3×3", "crack_panel": false, "bonus_break": 0.0},
		{"compute_cost": 75.0, "dmg": 36, "perk": "Cracks hit panels", "crack_panel": true, "bonus_break": 0.0},
		{"compute_cost": 85.0, "dmg": 44, "perk": "Cracks panels + 20 Break", "crack_panel": true, "bonus_break": 20.0},
	],
	"Clearout": [
		{"compute_cost": 70.0, "dmg": 18, "perk": "Hits all enemies", "bonus_break": 0.0, "stun_sec": 0.0},
		{"compute_cost": 75.0, "dmg": 24, "perk": "All + 15 Break", "bonus_break": 15.0, "stun_sec": 0.0},
		{"compute_cost": 85.0, "dmg": 30, "perk": "All + 25 Break + 0.8s stun", "bonus_break": 25.0, "stun_sec": 0.8},
	],
	"Priority": [
		{"compute_cost": 70.0, "dmg": 44, "perk": "Hits highest-HP foe", "break_armor": false, "bonus_ult_charge": 0.0},
		{"compute_cost": 75.0, "dmg": 54, "perk": "Shatters Armor", "break_armor": true, "bonus_ult_charge": 0.0},
		{"compute_cost": 85.0, "dmg": 64, "perk": "Shatters Armor + 15 Ult", "break_armor": true, "bonus_ult_charge": 15.0},
	],
	"Recall": [
		{"compute_cost": 70.0, "dmg": 0, "refund_compute": 50.0, "perk": "Replay last + 50% CMP", "bonus_ult_charge": 0.0},
		{"compute_cost": 70.0, "dmg": 0, "refund_compute": 60.0, "perk": "Replay last + 60% CMP", "bonus_ult_charge": 0.0},
		{"compute_cost": 70.0, "dmg": 0, "refund_compute": 70.0, "perk": "Replay + 70% CMP + 10 Ult", "bonus_ult_charge": 10.0},
	],
	"Restore": [
		{"compute_cost": 70.0, "dmg": 30, "perk": "+30 HP, clears hazards & lock", "bonus_barrier_sec": 0.0},
		{"compute_cost": 70.0, "dmg": 42, "perk": "+42 HP clean + 1.5s Barrier", "bonus_barrier_sec": 1.5},
		{"compute_cost": 80.0, "dmg": 55, "perk": "+55 HP clean + 3.0s Barrier", "bonus_barrier_sec": 3.0},
	],
	"Lantern": [
		{"compute_cost": 70.0, "dmg": 22, "reveal_sec": 4.0, "perk": "Hits all + 4s reveal", "bonus_break": 0.0, "break_armor": false},
		{"compute_cost": 75.0, "dmg": 28, "reveal_sec": 5.5, "perk": "5.5s reveal + 15 Break", "bonus_break": 15.0, "break_armor": false},
		{"compute_cost": 85.0, "dmg": 36, "reveal_sec": 7.0, "perk": "7s reveal + shatters Armor", "bonus_break": 20.0, "break_armor": true},
	],
	"Breaker": [
		{"compute_cost": 100.0, "dmg": 65, "pierce": false, "crack_panel": true, "perk": "Heavy hit, cracks panel", "break_armor": false, "bonus_break": 0.0},
		{"compute_cost": 100.0, "dmg": 78, "pierce": false, "crack_panel": true, "perk": "Cracks + shatters Armor + 25 BRK", "break_armor": true, "bonus_break": 25.0},
		{"compute_cost": 100.0, "dmg": 92, "pierce": true, "crack_panel": true, "perk": "Pierces + cracks + Armor Break", "break_armor": true, "bonus_break": 35.0},
	],
	"Lullaby": [
		{"compute_cost": 100.0, "dmg": 0, "stun_sec": 4.0, "perk": "Freezes all 4s", "bonus_break": 0.0, "refund_compute": 0.0},
		{"compute_cost": 100.0, "dmg": 0, "stun_sec": 5.0, "perk": "Freezes 5s + 20 Break", "bonus_break": 20.0, "refund_compute": 0.0},
		{"compute_cost": 100.0, "dmg": 0, "stun_sec": 6.0, "perk": "6s + 35 Break + 20% CMP", "bonus_break": 35.0, "refund_compute": 20.0},
	],
	"Dawn": [
		{"compute_cost": 100.0, "dmg": 60, "perk": "+60 HP & clears all hazards", "bonus_barrier_sec": 0.0, "cleanse_lock": false},
		{"compute_cost": 100.0, "dmg": 75, "perk": "+75 HP + 2.5s Barrier", "bonus_barrier_sec": 2.5, "cleanse_lock": false},
		{"compute_cost": 100.0, "dmg": 95, "perk": "+95 HP + 4s Barrier + cure lock", "bonus_barrier_sec": 4.0, "cleanse_lock": true},
	],
	"Keepsake": [
		{"compute_cost": 100.0, "dmg": 0, "perk": "2× victory Tokens", "refund_compute": 0.0, "bonus_ult_charge": 0.0},
		{"compute_cost": 90.0, "dmg": 0, "perk": "2× Tokens + 25% CMP refund", "refund_compute": 25.0, "bonus_ult_charge": 0.0},
		{"compute_cost": 80.0, "dmg": 0, "perk": "2× Tokens + 40% CMP + 15 Ult", "refund_compute": 40.0, "bonus_ult_charge": 15.0},
	],
	"Streak": [
		{"compute_cost": 100.0, "dmg": 10, "streak_per_hit": 10, "streak_min": 20, "perk": "10× streak dmg (min 20)", "break_armor": false},
		{"compute_cost": 95.0, "dmg": 12, "streak_per_hit": 12, "streak_min": 30, "perk": "12× streak dmg (min 30)", "break_armor": false},
		{"compute_cost": 90.0, "dmg": 15, "streak_per_hit": 15, "streak_min": 45, "perk": "15× streak (min 45) + Armor Break", "break_armor": true},
	],
	"Done": [
		{"compute_cost": 100.0, "dmg": 85, "windup_sec": 0.65, "pierce": true, "crack_panel": false, "perk": "0.65s windup, piercing lane", "break_armor": false},
		{"compute_cost": 100.0, "dmg": 100, "windup_sec": 0.45, "pierce": true, "crack_panel": true, "perk": "0.45s windup + cracks panels", "break_armor": false},
		{"compute_cost": 100.0, "dmg": 120, "windup_sec": 0.30, "pierce": true, "crack_panel": true, "perk": "0.30s + cracks + Armor Break", "break_armor": true},
	],
}

static func _ensure_array(key: String) -> Array:
	if not Global.p2.has(key) or not (Global.p2[key] is Array):
		Global.p2[key] = []
	return Global.p2[key] as Array

static func _ensure_dict(key: String) -> Dictionary:
	if not Global.p2.has(key) or not (Global.p2[key] is Dictionary):
		Global.p2[key] = {}
	return Global.p2[key] as Dictionary

static func grade_roman(grade: int) -> String:
	match clampi(grade, 1, MAX_GRADE):
		2: return "Mk II"
		3: return "Mk III"
		_: return "Mk I"

static func ensure_unlocked_from_inventory() -> void:
	var arr: Array = _ensure_array("unlocked_prompts")
	var changed: bool = false
	for k in InventoryManager.STARTER_COLLECTION.keys():
		var cid: String = PromptData.normalize_name(str(k))
		if not arr.has(cid):
			arr.append(cid)
			changed = true
	for k in Global.collection.keys():
		if int(Global.collection.get(k, 0)) > 0:
			var cid: String = PromptData.normalize_name(str(k))
			if not arr.has(cid):
				arr.append(cid)
				changed = true
	for lo in Global.loadouts:
		if lo is Dictionary and (lo as Dictionary).get("prompts") is Array:
			for p in (lo as Dictionary)["prompts"]:
				var cid: String = PromptData.normalize_name(str(p))
				if not arr.has(cid):
					arr.append(cid)
					changed = true
	if changed:
		Global.p2["unlocked_prompts"] = arr

static func is_unlocked(pid: String) -> bool:
	var canon: String = PromptData.normalize_name(pid)
	var arr: Array = _ensure_array("unlocked_prompts")
	return arr.has(canon) or Global.get_prompt_stock(canon) > 0

static func unlock_prompt(pid: String) -> void:
	var canon: String = PromptData.normalize_name(pid)
	var arr: Array = _ensure_array("unlocked_prompts")
	if not arr.has(canon):
		arr.append(canon)
		Global.p2["unlocked_prompts"] = arr

static func get_unlocked_ids() -> Array[String]:
	ensure_unlocked_from_inventory()
	var arr: Array = _ensure_array("unlocked_prompts")
	var out: Array[String] = []
	for pid in PromptData.ORDER:
		if arr.has(pid):
			out.append(pid)
	return out

static func get_material_name(mat_id: String) -> String:
	var raw: Variant = MATERIALS.get(mat_id, {})
	if raw is Dictionary:
		return str((raw as Dictionary).get("name", mat_id.capitalize()))
	return mat_id.capitalize()

static func get_material_color(mat_id: String) -> Color:
	var raw: Variant = MATERIALS.get(mat_id, {})
	if raw is Dictionary:
		return (raw as Dictionary).get("color", Color.WHITE) as Color
	return Color.WHITE

static func get_material_count(mat_id: String) -> int:
	return int(_ensure_dict("materials").get(mat_id, 0))

static func add_material(mat_id: String, qty: int = 1) -> void:
	if qty <= 0 or not MATERIALS.has(mat_id):
		return
	var mats: Dictionary = _ensure_dict("materials")
	mats[mat_id] = int(mats.get(mat_id, 0)) + qty
	Global.p2["materials"] = mats

static func has_materials(req: Dictionary) -> bool:
	for mat_id in req.keys():
		if get_material_count(str(mat_id)) < int(req[mat_id]):
			return false
	return true

static func spend_materials(req: Dictionary) -> bool:
	if not has_materials(req):
		return false
	var mats: Dictionary = _ensure_dict("materials")
	for mat_id in req.keys():
		var k: String = str(mat_id)
		mats[k] = maxi(0, int(mats.get(k, 0)) - int(req[mat_id]))
	Global.p2["materials"] = mats
	return true

static func get_enemy_material_id(virus_id: String) -> String:
	var vid: String = virus_id.to_lower()
	if vid in ["gatekeeper", "overlord", "nightjar", "mothball", "lacuna", "undone"]:
		return "void_prism"
	if vid == "nag":
		return "flux_coil"
	if vid in ["klaxon", "keylogger", "klaxon_un", "keylogger_un", "phishing", "blotch", "blotch_un"]:
		return "echo_core"
	if vid in ["tank", "husk", "husk_un", "rootkit", "rootkit_un", "ransomware", "backlog", "spike"]:
		return "iron_plate"
	return "data_shard"

static func roll_battle_materials(enemies: Array, is_boss: bool) -> Dictionary:
	var drops: Dictionary = {}
	for e in enemies:
		if not (e is Dictionary):
			continue
		var vid: String = str((e as Dictionary).get("id", ""))
		if vid == "" or vid in ["dummy", "trojan_tut"]:
			continue
		var mid: String = get_enemy_material_id(vid)
		drops[mid] = int(drops.get(mid, 0)) + 1
		if vid.ends_with("_un"):
			drops["void_prism"] = int(drops.get("void_prism", 0)) + 1
	if is_boss:
		drops["void_prism"] = int(drops.get("void_prism", 0)) + 1
		drops["flux_coil"] = int(drops.get("flux_coil", 0)) + 1
	for k in drops.keys():
		add_material(str(k), int(drops[k]))
	if not drops.is_empty():
		SaveManager.save_game()
	return drops

static func get_max_grade(pid: String) -> int:
	var canon: String = PromptData.normalize_name(pid)
	return clampi(int(_ensure_dict("prompt_grades").get(canon, 1)), 1, MAX_GRADE)

static func get_active_grade(pid: String) -> int:
	var canon: String = PromptData.normalize_name(pid)
	var max_g: int = get_max_grade(canon)
	var sel: Dictionary = _ensure_dict("prompt_selected_grades")
	if not sel.has(canon):
		return max_g
	return clampi(int(sel.get(canon, max_g)), 1, max_g)

static func set_active_grade(pid: String, grade: int) -> bool:
	var canon: String = PromptData.normalize_name(pid)
	var max_g: int = get_max_grade(canon)
	if grade < 1 or grade > max_g:
		return false
	var sel: Dictionary = _ensure_dict("prompt_selected_grades")
	sel[canon] = grade
	Global.p2["prompt_selected_grades"] = sel
	SaveManager.save_game()
	return true

static func cycle_active_grade(pid: String) -> int:
	var canon: String = PromptData.normalize_name(pid)
	var max_g: int = get_max_grade(canon)
	var cur: int = get_active_grade(canon)
	var nxt: int = (cur % max_g) + 1
	set_active_grade(canon, nxt)
	return nxt

static func get_restock_price_mult(pid: String, grade: int = -1) -> float:
	var g: int = get_active_grade(pid) if grade < 0 else clampi(grade, 1, MAX_GRADE)
	return float(RESTOCK_MULT_BY_GRADE.get(g, 1.0))

static func get_grade_spec(pid: String, grade: int = -1) -> Dictionary:
	var canon: String = PromptData.normalize_name(pid)
	var g: int = get_active_grade(canon) if grade < 0 else clampi(grade, 1, MAX_GRADE)
	var list_var: Variant = GRADE_SPECS.get(canon, [])
	var base: Dictionary = {}
	if list_var is Array:
		var list_arr: Array = list_var as Array
		if not list_arr.is_empty():
			var idx: int = clampi(g - 1, 0, list_arr.size() - 1)
			base = (list_arr[idx] as Dictionary).duplicate(true)
	base["grade"] = g
	base["grade_label"] = grade_roman(g)
	if not base.has("compute_cost"):
		base["compute_cost"] = 70.0
	return base

static func get_upgrade_recipe(pid: String, next_grade: int) -> Dictionary:
	var canon: String = PromptData.normalize_name(pid)
	var pinfo: Dictionary = PromptData.get_prompt(canon)
	var rarity: String = str(pinfo.get("rarity", "common"))
	var tag: String = str(pinfo.get("tag", "Strike"))
	var base_tk: int = 80
	match rarity:
		"uncommon": base_tk = 120
		"rare": base_tk = 160
		"epic": base_tk = 220
	var primary_mat: String = "data_shard"
	if tag == "Strike":
		primary_mat = "iron_plate"
	elif tag == "Disrupt":
		primary_mat = "echo_core"
	var mats: Dictionary = {}
	if next_grade <= 2:
		mats[primary_mat] = 3
		mats["data_shard"] = int(mats.get("data_shard", 0)) + 2
		return {"tokens": base_tk, "materials": mats}
	mats[primary_mat] = 5
	mats["flux_coil"] = 2
	mats["void_prism"] = 1
	return {"tokens": int(round(float(base_tk) * 1.9)), "materials": mats}

static func can_upgrade(pid: String) -> Dictionary:
	var canon: String = PromptData.normalize_name(pid)
	if not is_unlocked(canon):
		return {"ok": false, "reason": "Locked"}
	var cur_g: int = get_max_grade(canon)
	if cur_g >= MAX_GRADE:
		return {"ok": false, "reason": "MAX"}
	var rec: Dictionary = get_upgrade_recipe(canon, cur_g + 1)
	var tk_need: int = int(rec.get("tokens", 0))
	if Global.tokens < tk_need:
		return {"ok": false, "reason": "Need %d Tk" % tk_need, "recipe": rec}
	var mat_req: Dictionary = rec.get("materials", {}) as Dictionary
	if not has_materials(mat_req):
		return {"ok": false, "reason": "Need mats", "recipe": rec}
	return {"ok": true, "reason": "", "recipe": rec, "next_grade": cur_g + 1}

static func upgrade_prompt(pid: String) -> Dictionary:
	var canon: String = PromptData.normalize_name(pid)
	var chk: Dictionary = can_upgrade(canon)
	if not bool(chk.get("ok", false)):
		return chk
	var rec: Dictionary = chk.get("recipe", {}) as Dictionary
	var tk_need: int = int(rec.get("tokens", 0))
	var mat_req: Dictionary = rec.get("materials", {}) as Dictionary
	if not InventoryManager.spend_tokens(tk_need):
		return {"ok": false, "reason": "Need %d Tk" % tk_need}
	if not spend_materials(mat_req):
		InventoryManager.add_tokens(tk_need, "Upgrade refund")
		return {"ok": false, "reason": "Need mats"}
	var next_g: int = int(chk.get("next_grade", 2))
	var grades: Dictionary = _ensure_dict("prompt_grades")
	grades[canon] = next_g
	Global.p2["prompt_grades"] = grades
	var sel: Dictionary = _ensure_dict("prompt_selected_grades")
	sel[canon] = next_g
	Global.p2["prompt_selected_grades"] = sel
	SaveManager.save_game()
	return {"ok": true, "new_grade": next_g, "grade_label": grade_roman(next_g)}

static func recycle_prompts(selected_ids: Array[String]) -> Dictionary:
	if selected_ids.size() != RECYCLE_COUNT:
		return {"ok": false, "reason": "Select %d Prompts" % RECYCLE_COUNT}
	var needed: Dictionary = {}
	for raw_id in selected_ids:
		var cid: String = PromptData.normalize_name(str(raw_id))
		needed[cid] = int(needed.get(cid, 0)) + 1
	for cid in needed.keys():
		if Global.get_prompt_stock(str(cid)) < int(needed[cid]):
			return {"ok": false, "reason": "Not enough %s" % str(cid)}
	if not InventoryManager.spend_tokens(RECYCLE_FEE_TK):
		return {"ok": false, "reason": "Need %d Tk" % RECYCLE_FEE_TK}
	for cid in needed.keys():
		Global.consume_prompt_from_collection(str(cid), int(needed[cid]))
	var reward_pid: String = RECYCLE_POOL[randi() % RECYCLE_POOL.size()]
	unlock_prompt(reward_pid)
	Global.add_prompt_to_collection(reward_pid, 1)
	add_material("flux_coil", 1)
	SaveManager.save_game()
	return {"ok": true, "reward_prompt": reward_pid, "reward_mat": "flux_coil"}
