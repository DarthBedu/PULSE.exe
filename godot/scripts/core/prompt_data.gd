extends RefCounted
class_name PromptData

## Canonical Battle Prompts, Tags, Prices & Combo Rules
## Supports classic Mega Man / Battle Network names as primary, with AI aliases normalized.

const ORDER: Array[String] = [
	"Cannon", "Sword", "Spread", "Heal", "Barrier", "QuickShot", "Bomb", "Jump", "Snooze",
	"Tick", "Clearout", "Priority", "Recall", "Restore", "Lantern",
	"Lullaby", "Dawn", "Breaker", "Keepsake", "Streak", "Done"
]

const PROMPTS: Dictionary = {
	"Cannon": {
		"name": "Cannon", "ai_name": "Tensor Beam", "kind": "Attack", "effect": "28 dmg, lane",
		"helper": "Fast single-target beam down your lane.", "compute_cost": 40,
		"what": "Fires a high-powered energy cannon down your lane. Hits first enemy.",
		"color": Color("#ffb020"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 28, "max_owned": 99
	},
	"Sword": {
		"name": "Sword", "ai_name": "Zero-Shot", "kind": "Attack", "effect": "48 dmg, close",
		"helper": "Strong close slash right in front of you.", "compute_cost": 70,
		"what": "A precision cyber blade strike directly in front of you. Stand close.",
		"color": Color("#ffffff"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 48, "max_owned": 99
	},
	"Spread": {
		"name": "Spread", "ai_name": "Multi-Head", "kind": "Attack", "effect": "20 dmg, 3 lanes",
		"helper": "Hits your target and neighboring lanes.", "compute_cost": 70,
		"what": "Explosive energy burst that hits your lane and adjacent lanes.",
		"color": Color("#ff5fd0"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 20, "max_owned": 99
	},
	"Heal": {
		"name": "Heal", "ai_name": "Checkpoint", "kind": "Heal", "effect": "+35 HP",
		"helper": "Restores your Agent's HP mid-fight.", "compute_cost": 70,
		"what": "Restores model state, recovering 35 HP for your Agent.",
		"color": Color("#4fe08a"), "tag": "Patch", "rarity": "common", "price": 10, "dmg": 35, "max_owned": 99
	},
	"Barrier": {
		"name": "Barrier", "ai_name": "Guardrail", "kind": "Support", "effect": "block 3.5s",
		"helper": "Shields you from incoming hits briefly.", "compute_cost": 70,
		"what": "Deploys an energy barrier that blocks incoming hits for 3.5s.",
		"color": Color("#9fe3ff"), "tag": "Guard", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 99
	},
	"QuickShot": {
		"name": "QuickShot", "ai_name": "Token Stream", "kind": "Attack", "effect": "3×10 dmg, lane",
		"helper": "Cheap 3-shot burst to build combos fast.", "compute_cost": 40,
		"what": "Fires three quick shots down your lane.",
		"color": Color("#ffe066"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 30, "max_owned": 99
	},
	"Bomb": {
		"name": "Bomb", "ai_name": "Adversarial", "kind": "Attack", "effect": "28 dmg, weakest",
		"helper": "Lobs a 3×3 blast onto the lowest-HP foe.", "compute_cost": 70,
		"what": "Lobs an explosive targeting the weakest enemy on the grid.",
		"color": Color("#ff9f40"), "tag": "Strike", "rarity": "uncommon", "price": 25, "dmg": 28, "max_owned": 99
	},
	"Jump": {
		"name": "Jump", "ai_name": "Latent Warp", "kind": "Support", "effect": "warp",
		"helper": "Quick blink to another safe blue tile.", "compute_cost": 40,
		"what": "Warps your Agent to a random free panel on your side of the grid.",
		"color": Color("#5fd0ff"), "tag": "Boost", "rarity": "common", "price": 10, "dmg": 0, "max_owned": 99
	},
	"Snooze": {
		"name": "Snooze", "ai_name": "Rate Limit", "kind": "Support", "effect": "freeze 2.5s",
		"helper": "Stops all enemies so you can punish them.", "compute_cost": 70,
		"what": "Freezes all enemies for 2.5 s.",
		"color": Color("#b8a6ff"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 99
	},
	"Freeze": {
		"name": "Freeze", "ai_name": "Rate Limit", "kind": "Support", "effect": "freeze 2.5s",
		"helper": "Stops all enemies so you can punish them.", "compute_cost": 70,
		"what": "Freezes all enemies for 2.5 s.",
		"color": Color("#b8a6ff"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 99
	},
	# Aliases for AI names
	"Tensor Beam": {
		"name": "Cannon", "kind": "Attack", "effect": "32 dmg, lane",
		"what": "Fires a high-powered energy cannon down your lane. Hits first enemy.",
		"color": Color("#ffb020"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 32, "max_owned": 99
	},
	"Zero-Shot": {
		"name": "Sword", "kind": "Attack", "effect": "52 dmg, close",
		"what": "A precision cyber blade strike directly in front of you. Stand close.",
		"color": Color("#ffffff"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 52, "max_owned": 99
	},
	"Multi-Head": {
		"name": "Spread", "kind": "Attack", "effect": "22 dmg, 3 lanes",
		"what": "Explosive energy burst that hits your lane and adjacent lanes.",
		"color": Color("#ff5fd0"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 22, "max_owned": 99
	},
	"Checkpoint": {
		"name": "Heal", "kind": "Heal", "effect": "+40 HP",
		"what": "Restores model state, recovering 40 HP for your Agent.",
		"color": Color("#4fe08a"), "tag": "Patch", "rarity": "common", "price": 10, "dmg": 40, "max_owned": 99
	},
	"Guardrail": {
		"name": "Barrier", "kind": "Support", "effect": "block 1 hit",
		"what": "Deploys an energy barrier that blocks incoming hits for 3.5s.",
		"color": Color("#9fe3ff"), "tag": "Guard", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 99
	},
	"Token Stream": {
		"name": "QuickShot", "kind": "Attack", "effect": "3 x 12 dmg, lane",
		"what": "Fires three quick shots down your lane.",
		"color": Color("#ffe066"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 36, "max_owned": 99
	},
	"Adversarial": {
		"name": "Bomb", "kind": "Attack", "effect": "28 dmg, weakest",
		"what": "Lobs an explosive targeting the enemy grid.",
		"color": Color("#ff9f40"), "tag": "Strike", "rarity": "uncommon", "price": 25, "dmg": 28, "max_owned": 99
	},
	"Latent Warp": {
		"name": "Jump", "kind": "Support", "effect": "warp",
		"what": "Warps your Agent to a random free panel on your side of the grid.",
		"color": Color("#5fd0ff"), "tag": "Boost", "rarity": "common", "price": 10, "dmg": 0, "max_owned": 99
	},
	"Rate Limit": {
		"name": "Snooze", "kind": "Support", "effect": "freeze 2.5 s",
		"what": "Freezes all enemies for 2.5 s.",
		"color": Color("#b8a6ff"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 99
	},
	"Tick": {
		"name": "Tick", "ai_name": "Piercing Token", "kind": "Attack", "effect": "26 dmg, pierce",
		"helper": "Fast piercing shot that cuts through a full row.", "compute_cost": 40,
		"what": "Hits the first virus in your row and every enemy behind it.",
		"color": Color("#7dffb0"), "tag": "Strike", "rarity": "uncommon", "price": 25, "dmg": 26, "max_owned": 99
	},
	"Clearout": {
		"name": "Clearout", "ai_name": "Batch Purge", "kind": "Attack", "effect": "18 dmg, all",
		"helper": "Chips every enemy on the grid at once.", "compute_cost": 70,
		"what": "Hits every virus on the field.",
		"color": Color("#ffd0a0"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 18, "max_owned": 99
	},
	"Priority": {
		"name": "Priority", "ai_name": "Top-K Target", "kind": "Attack", "effect": "44 dmg, strongest",
		"helper": "Auto-locks the enemy with the most HP.", "compute_cost": 70,
		"what": "Hits the virus with the most HP.",
		"color": Color("#ff7a7a"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 44, "max_owned": 99
	},
	"Recall": {
		"name": "Recall", "ai_name": "Context Echo", "kind": "Support", "effect": "repeat last +50% CMP",
		"helper": "Replays your last Prompt and refills 50% Compute.", "compute_cost": 70,
		"what": "Brings back the last Battle Prompt you used. Compute refills to half.",
		"color": Color("#9fd8ff"), "tag": "Boost", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 99
	},
	"Restore": {
		"name": "Restore", "ai_name": "Hotfix Clean", "kind": "Heal", "effect": "+30 HP, clean",
		"helper": "Heals, clears your hazards, and unlocks Prompts.", "compute_cost": 70,
		"what": "Gives 30 HP, clears spikes on your side and unlocks your Battle Prompts.",
		"color": Color("#6fffd2"), "tag": "Patch", "rarity": "uncommon", "price": 25, "dmg": 30, "max_owned": 99
	},
	"Lantern": {
		"name": "Lantern", "ai_name": "Debug Ping", "kind": "Attack", "effect": "22 dmg, all, reveal",
		"helper": "Hits all and reveals cloaked viruses for 4s.", "compute_cost": 70,
		"what": "Hits every virus, and for 4 s nothing can fade away.",
		"color": Color("#ffdf6d"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 22, "max_owned": 99
	},
	"Lullaby": {
		"name": "Lullaby", "ai_name": "Deep Sleep", "kind": "Support", "effect": "snooze all 4s",
		"helper": "Heavy freeze stopping every enemy for 4s.", "compute_cost": 100,
		"what": "Freezes all viruses for 4 s. Taking damage wakes them up.",
		"color": Color("#c4a8ff"), "tag": "Disrupt", "rarity": "rare", "price": 50, "dmg": 0, "max_owned": 99
	},
	"Dawn": {
		"name": "Dawn", "ai_name": "Full Snapshot", "kind": "Heal", "effect": "+60 HP, clear all",
		"helper": "Big heal that wipes every spike on the field.", "compute_cost": 100,
		"what": "Gives 60 HP and clears every spike on the field.",
		"color": Color("#ffe38f"), "tag": "Patch", "rarity": "rare", "price": 50, "dmg": 60, "max_owned": 99
	},
	"Breaker": {
		"name": "Breaker", "ai_name": "Packet Crack", "kind": "Attack", "effect": "65 dmg, break panel",
		"helper": "Heavy hit that cracks the enemy's tile.", "compute_cost": 100,
		"what": "Cracks the panel under the hit enemy.",
		"color": Color("#ff5252"), "tag": "Strike", "rarity": "epic", "price": 100, "dmg": 65, "max_owned": 99
	},
	"Keepsake": {
		"name": "Keepsake", "ai_name": "Token Cache", "kind": "Support", "effect": "2× victory Tokens",
		"helper": "Doubles all Tokens earned when you win.", "compute_cost": 100,
		"what": "Doubles the tokens you get at the end of this battle.",
		"color": Color("#ffd152"), "tag": "Boost", "rarity": "epic", "price": 100, "dmg": 0, "max_owned": 99
	},
	"Streak": {
		"name": "Streak", "ai_name": "Chain Scaler", "kind": "Attack", "effect": "10× streak dmg",
		"helper": "Hits harder for every combo, parry & counter.", "compute_cost": 100,
		"what": "Hits one virus for 10 times the combo count you have built up.",
		"color": Color("#ff8a3d"), "tag": "Strike", "rarity": "epic", "price": 100, "dmg": 10, "max_owned": 99
	},
	"Done": {
		"name": "Done", "ai_name": "End-Of-Sequence", "kind": "Attack", "effect": "85 dmg, lane, slow",
		"helper": "Short charge windup, then huge piercing beam.", "compute_cost": 100,
		"what": "Heavy finisher down your lane. Takes a moment to charge.",
		"color": Color("#ffffff"), "tag": "Strike", "rarity": "epic", "price": 100, "dmg": 85, "max_owned": 99
	}
}

const TAG_COLORS: Dictionary = {
	"Strike": Color("#ff6b6b"),
	"Patch": Color("#51cf66"),
	"Guard": Color("#339af0"),
	"Boost": Color("#fcc419"),
	"Disrupt": Color("#cc5de8")
}

const TAG_MARK: Dictionary = {
	"Strike": ">",
	"Patch": "+",
	"Guard": "#",
	"Boost": "^",
	"Disrupt": "!"
}

const SHORT_NAMES: Dictionary = {
	"Cannon": "CANNON",
	"Sword": "SWORD",
	"Spread": "SPREAD",
	"Heal": "HEAL",
	"Barrier": "GUARD",
	"QuickShot": "Q-SHOT",
	"Bomb": "BOMB",
	"Jump": "JUMP",
	"Snooze": "SNOOZE",
	"Freeze": "FREEZE",
	"Tick": "TICK",
	"Clearout": "CLEAR",
	"Priority": "PRIOR",
	"Recall": "RECALL",
	"Restore": "RESTORE",
	"Lantern": "LANTERN",
	"Lullaby": "LULLABY",
	"Dawn": "DAWN",
	"Breaker": "BREAKER",
	"Keepsake": "KEEPSK",
	"Streak": "STREAK",
	"Done": "DONE"
}

static func short_name(p_name: String) -> String:
	var norm := normalize_name(p_name)
	if SHORT_NAMES.has(norm):
		return str(SHORT_NAMES[norm])
	return norm.substr(0, mini(3, norm.length())).to_upper()

const COMBO_RULES: Array[Dictionary] = [
	{"lead": "Boost", "follow": "Strike", "mult": 1.35, "heal_bonus": 0, "stun_sec": 0.0, "bonus": "+35% damage", "title": "BOOST > STRIKE +35%!", "toast": "⚡ COMBO: BOOST > STRIKE (+35% DMG!)", "color": Color(1.0, 0.85, 0.2)},
	{"lead": "Disrupt", "follow": "Strike", "mult": 1.25, "heal_bonus": 0, "stun_sec": 1.2, "bonus": "+25% damage & 1.2s stun", "title": "DISRUPT > STRIKE! STUN", "toast": "⚡ COMBO: DISRUPT > STRIKE (+25% & STUN!)", "color": Color(0.3, 1.2, 0.6)},
	{"lead": "Guard", "follow": "Patch", "mult": 1.0, "heal_bonus": 25, "stun_sec": 0.0, "bonus": "+25 HP bonus", "title": "GUARD > PATCH +25 HP!", "toast": "⚡ COMBO: GUARD > PATCH (+25 HP BONUS)", "color": Color(0.2, 0.9, 1.0)}
]

static func normalize_name(legacy_name: String) -> String:
	match legacy_name:
		"Tensor Beam": return "Cannon"
		"Zero-Shot", "Holo-Blade": return "Sword"
		"Multi-Head", "Spread Gun": return "Spread"
		"Checkpoint", "Sys-Heal 50": return "Heal"
		"Guardrail", "Aura Barrier": return "Barrier"
		"Adversarial": return "Bomb"
		"Latent Warp", "Area Grab": return "Jump"
		"Token Stream": return "QuickShot"
		"Rate Limit", "Freeze": return "Snooze"
		_:
			if PROMPTS.has(legacy_name):
				return str(PROMPTS[legacy_name].get("name", legacy_name))
			return "Cannon"

static func get_prompt(p_name: String) -> Dictionary:
	var norm = normalize_name(p_name)
	return PROMPTS.get(norm, PROMPTS["Cannon"])

static func get_compute_cost(p_name: String) -> float:
	var norm: String = normalize_name(p_name)
	var spec: Dictionary = PromptUpgradeService.get_grade_spec(norm)
	if spec.has("compute_cost"):
		return float(spec["compute_cost"])
	var pinfo: Dictionary = get_prompt(norm)
	return float(pinfo.get("compute_cost", 70.0))

static func get_ai_name(p_name: String) -> String:
	var pinfo: Dictionary = get_prompt(p_name)
	return str(pinfo.get("ai_name", pinfo.get("name", p_name)))

static func get_helper_text(p_name: String) -> String:
	var pinfo: Dictionary = get_prompt(p_name)
	return str(pinfo.get("helper", pinfo.get("what", "")))

static func get_effective_prompt(p_name: String) -> Dictionary:
	var norm: String = normalize_name(p_name)
	var base: Dictionary = get_prompt(norm).duplicate(true)
	var spec: Dictionary = PromptUpgradeService.get_grade_spec(norm)
	for k in spec.keys():
		base[k] = spec[k]
	return base

static func tag_of(p_name: String) -> String:
	var norm = normalize_name(p_name)
	if PROMPTS.has(norm):
		return PROMPTS[norm]["tag"]
	return ""

static func badge_text(p_name: String) -> String:
	var t = tag_of(p_name)
	if t == "":
		return ""
	return "%s %s" % [TAG_MARK.get(t, ">"), t.to_upper()]

static func evaluate_combo(tag_a: String, tag_b: String) -> Dictionary:
	if tag_a == "" or tag_b == "":
		return {}
	if tag_a == "Boost" and tag_b == "Strike":
		return COMBO_RULES[0]
	if tag_a == "Disrupt" and tag_b == "Strike":
		return COMBO_RULES[1]
	if tag_a == "Guard" and tag_b == "Patch":
		return COMBO_RULES[2]
	return {}

static func pair_hint(prompt_a: String, prompt_b: String) -> String:
	var a = tag_of(prompt_a)
	var b = tag_of(prompt_b)
	var r = evaluate_combo(a, b)
	if r.is_empty():
		return ""
	return "COMBO: %s > %s (%s)" % [a, b, r["bonus"]]
