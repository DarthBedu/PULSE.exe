extends Node

## Global InventoryManager autoload — single authority for prompt stock,
## permanent subroutine upgrades, and Token transactions.

signal inventory_changed()
signal tokens_changed(tokens: int)

const STARTER_COLLECTION: Dictionary = {
	"Cannon": 3,
	"Spread": 2,
	"Sword": 2,
	"Heal": 2,
	"Barrier": 1
}

const UPGRADE_ITEMS: Array[Dictionary] = [
	{"id": "hp_memory", "name": "HP Memory +20", "price": 100, "max_level": 10, "desc": "Permanently increases maximum HP by 20."},
	{"id": "buster_up", "name": "Pulse Shot +2", "price": 120, "max_level": 5, "desc": "Increases Pulse Shot damage by +2."},
	{"id": "charge_up", "name": "Compute Booster", "price": 150, "max_level": 5, "desc": "Fills Compute Dial 15% faster in battle."}
]

func get_stock(prompt_id: String) -> int:
	return Global.get_prompt_stock(prompt_id)

func add_prompt(prompt_id: String, count: int = 1) -> void:
	Global.add_prompt_to_collection(prompt_id, count)
	inventory_changed.emit()

func consume_prompt(prompt_id: String, count: int = 1) -> bool:
	var ok := Global.consume_prompt_from_collection(prompt_id, count)
	if ok:
		inventory_changed.emit()
	return ok

func get_upgrade_def(up_id: String) -> Dictionary:
	for up in UPGRADE_ITEMS:
		if str(up.get("id", "")) == up_id:
			return up
	return {}

func get_upgrade_count(up_id: String) -> int:
	match up_id:
		"hp_memory": return Global.hp_memory_count
		"buster_up": return Global.buster_power_count
		"charge_up": return Global.compute_boost_count
	return 0

func has_kairo_discount() -> bool:
	return bool(Global.p2.get("kairo_discount", false))

func get_prompt_price(prompt_id: String, qty: int = 1) -> int:
	var canon := PromptData.normalize_name(prompt_id)
	var pinfo := PromptData.get_prompt(canon)
	var grade_mult: float = PromptUpgradeService.get_restock_price_mult(canon)
	var base: int = maxi(1, int(round(float(int(pinfo.get("price", 15))) * grade_mult))) * qty
	if has_kairo_discount():
		return maxi(1, int(round(float(base) * 0.90)))
	return base

func get_upgrade_price(up_id: String) -> int:
	var up := get_upgrade_def(up_id)
	if up.is_empty():
		return 0
	var base := int(up["price"]) * (1 + get_upgrade_count(up_id))
	if has_kairo_discount():
		return maxi(1, int(round(float(base) * 0.90)))
	return base

func get_tokens() -> int:
	return Global.tokens

func add_tokens(amount: int, reason: String = "") -> void:
	Global.award_tokens(amount, reason)
	tokens_changed.emit(Global.tokens)

func spend_tokens(amount: int) -> bool:
	if amount < 0 or Global.tokens < amount:
		return false
	Global.tokens -= amount
	Global.stats_changed.emit(Global.hp, Global.max_hp, Global.tokens, Global.exp_points)
	tokens_changed.emit(Global.tokens)
	return true

func buy_prompt(prompt_id: String, qty: int = 1) -> Dictionary:
	var canon := PromptData.normalize_name(prompt_id)
	var pinfo := PromptData.get_prompt(canon)
	var owned := get_stock(canon)
	var max_owned := int(pinfo.get("max_owned", 99))
	var price := get_prompt_price(canon, qty)
	if owned + qty > max_owned:
		return {"ok": false, "reason": "maxed", "price": price}
	if not spend_tokens(price):
		return {"ok": false, "reason": "tokens", "price": price}
	PromptUpgradeService.unlock_prompt(canon)
	add_prompt(canon, qty)
	SaveManager.save_game()
	return {"ok": true, "reason": "ok", "price": price}

func buy_upgrade(up_id: String) -> Dictionary:
	var up := get_upgrade_def(up_id)
	if up.is_empty():
		return {"ok": false, "reason": "unknown", "price": 0}
	var max_lv := int(up.get("max_level", 10))
	if get_upgrade_count(up_id) >= max_lv:
		return {"ok": false, "reason": "maxed", "price": 0}
	var price := get_upgrade_price(up_id)
	if not spend_tokens(price):
		return {"ok": false, "reason": "tokens", "price": price}
	match up_id:
		"hp_memory":
			Global.max_hp += 20
			Global.hp = Global.max_hp
			Global.restore_pet_hp(20)
			Global.hp_memory_count += 1
		"buster_up":
			Global.buster_power += 2
			Global.buster_power_count += 1
		"charge_up":
			Global.compute_boost_count += 1
	Global.stats_changed.emit(Global.hp, Global.max_hp, Global.tokens, Global.exp_points)
	SaveManager.save_game()
	inventory_changed.emit()
	return {"ok": true, "reason": "ok", "price": price}
