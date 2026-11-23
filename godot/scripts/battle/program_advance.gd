extends RefCounted
class_name ProgramAdvanceEngine

## Capcom Mega Man Battle Network Program Advance (P.A.) Engine
## Detects secret chip combinations that fuse into devastating legendary attacks.

const ADVANCE_RECIPES: Array = [
	{
		"id": "pa_giga_cannon",
		"name": "Giga Cannon",
		"recipe": ["Cannon", "Cannon", "Cannon"],
		"dmg": 300,
		"type": "pa_giga_cannon",
		"tag": "Strike",
		"title": "GIGA CANNON",
		"color": Color(1.0, 0.85, 0.2), # Radiant Gold
		"description": "3 Cannons fuse into a gold piercing beam obliterating the entire row for 300 DMG and cracking hit panels!"
	},
	{
		"id": "pa_life_sword",
		"name": "Life Sword",
		"recipe": ["Holo-Blade", "Holo-Blade", "Holo-Blade"],
		"dmg": 400,
		"type": "pa_life_sword",
		"tag": "Strike",
		"title": "LIFE SWORD",
		"color": Color(0.2, 0.95, 0.95), # Cyber Cyan
		"description": "3 Holo-Blades merge into a gigantic 2x3 plasma blade cleaving all adjacent enemy tiles for 400 DMG!"
	},
	{
		"id": "pa_hyper_spread",
		"name": "Hyper Spread",
		"recipe": ["Spread Gun", "Spread Gun", "Spread Gun"],
		"dmg": 200,
		"type": "pa_hyper_spread",
		"tag": "Strike",
		"title": "HYPER SPREAD",
		"color": Color(1.0, 0.4, 0.7), # Laser Magenta
		"description": "3 Spread Guns combine into a screen-wide 3x3 shockwave detonating across all enemy panels for 200 DMG!"
	},
	{
		"id": "pa_body_guard",
		"name": "Body Guard",
		"recipe": ["Aura Barrier", "Sys-Heal 50", "Area Grab"],
		"dmg": 240,
		"type": "pa_body_guard",
		"tag": "Guard",
		"title": "BODY GUARD",
		"color": Color(0.4, 1.0, 0.6), # Emerald Defense
		"description": "Barrier + Heal + Grab: Rains 8 homing daggers on all viruses (240 DMG), fully heals HP, and grants 5s invulnerability shield!"
	}
]

static func check_advance(chips: Array) -> Dictionary:
	if chips.size() != 3:
		return {}

	var c1 = chips[0].get("name", "")
	var c2 = chips[1].get("name", "")
	var c3 = chips[2].get("name", "")

	for adv in ADVANCE_RECIPES:
		var rec = adv["recipe"]
		if rec.size() == 3 and c1 == rec[0] and c2 == rec[1] and c3 == rec[2]:
			var result = adv.duplicate(true)
			result["is_pa"] = true
			return result

	return {}

static func get_all_recipes() -> Array:
	return ADVANCE_RECIPES
