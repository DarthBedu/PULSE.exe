extends RefCounted
class_name ProgramAdvanceEngine

## Super combo engine (code names still say program advance / pa_)
## Detects secret chip combinations that fuse into devastating legendary attacks.

const ADVANCE_RECIPES: Array = [
	{
		"id": "pa_giga_cannon",
		"name": "Giga Cannon",
		"recipe": ["Cannon", "Cannon", "Cannon"],
		"dmg": 115,
		"type": "pa_giga_cannon",
		"tag": "Strike",
		"title": "GIGA CANNON",
		"color": Color(1.0, 0.85, 0.2), # Radiant Gold
		"description": "3 Cannons fuse into a gold piercing beam down the lane for 115 DMG and crack hit panels!"
	},
	{
		"id": "pa_life_sword",
		"name": "Grand Blade",
		"recipe": ["Sword", "Sword", "Sword"],
		"dmg": 145,
		"type": "pa_life_sword",
		"tag": "Strike",
		"title": "GRAND BLADE",
		"color": Color(0.2, 0.95, 0.95), # Cyber Cyan
		"description": "3 Swords merge into a giant 2x3 plasma blade cleaving frontline enemy tiles for 145 DMG!"
	},
	{
		"id": "pa_hyper_spread",
		"name": "Hyper Spread",
		"recipe": ["Spread", "Spread", "Spread"],
		"dmg": 85,
		"type": "pa_hyper_spread",
		"tag": "Strike",
		"title": "HYPER SPREAD",
		"color": Color(1.0, 0.4, 0.7), # Laser Magenta
		"description": "3 Spreads combine into a wide shockwave hitting all enemy panels for 85 DMG!"
	},
	{
		"id": "pa_body_guard",
		"name": "Full Reboot",
		"recipe": ["Barrier", "Heal", "Jump"],
		"dmg": 75,
		"type": "pa_body_guard",
		"tag": "Guard",
		"title": "FULL REBOOT",
		"color": Color(0.4, 1.0, 0.6), # Emerald Defense
		"description": "Barrier + Heal + Jump: Strikes all viruses for 75 DMG, restores 50% HP, and grants a 3.5s barrier!"
	}
]

static func check_advance(chips: Array) -> Dictionary:
	if chips.size() != 3:
		return {}

	var names: Array[String] = []
	for chip in chips:
		var raw_name := ""
		if chip is Dictionary:
			raw_name = str(chip.get("name", ""))
		else:
			raw_name = str(chip)
		if raw_name == "":
			return {}
		names.append(PromptData.normalize_name(raw_name))

	var c1 := names[0]
	var c2 := names[1]
	var c3 := names[2]

	for adv in ADVANCE_RECIPES:
		var rec = adv["recipe"]
		if rec.size() == 3 and c1 == rec[0] and c2 == rec[1] and c3 == rec[2]:
			var result = adv.duplicate(true)
			result["is_pa"] = true
			return result

	return {}

static func check_head_stack(hand: Array) -> Dictionary:
	if hand.size() < 3:
		return {}
	return check_advance(hand.slice(0, 3))

static func get_all_recipes() -> Array:
	return ADVANCE_RECIPES
