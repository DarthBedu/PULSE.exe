extends Node

## Global PetManager autoload — centralizes Cyber-PET HP, Desk snacks,
## and Synapse Charge bonuses.

signal pet_hp_changed(hp: int, max_hp: int)
signal synapse_changed(charge: float)

const SNACK_COST_TOKENS: int = 15
const SNACK_HEAL_AMOUNT: int = 30
const SYNAPSE_BONUS_THRESHOLD: float = 80.0

func get_pet_hp() -> int:
	return Global.pet_hp

func get_max_hp() -> int:
	return Global.max_hp

func restore_hp(amount: int) -> void:
	Global.restore_pet_hp(amount)
	pet_hp_changed.emit(Global.pet_hp, Global.max_hp)

func feed_snack(cost: int = SNACK_COST_TOKENS, heal: int = SNACK_HEAL_AMOUNT) -> Dictionary:
	if Global.pet_hp >= Global.max_hp:
		return {"ok": false, "reason": "full"}
	if not InventoryManager.spend_tokens(cost):
		return {"ok": false, "reason": "tokens"}
	restore_hp(heal)
	SaveManager.save_game()
	return {"ok": true, "reason": "ok"}

func get_synapse() -> float:
	return Global.sync_rate

func add_synapse(amount: float) -> void:
	Global.sync_rate = clampf(Global.sync_rate + amount, 0.0, 100.0)
	synapse_changed.emit(Global.sync_rate)

func has_synapse_bonus() -> bool:
	return get_synapse() >= SYNAPSE_BONUS_THRESHOLD
