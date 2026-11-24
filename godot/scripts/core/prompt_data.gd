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
		"name": "Cannon", "kind": "Attack", "effect": "40 dmg, lane",
		"what": "Fires a high-powered energy cannon down your lane. Hits first enemy.",
		"color": Color("#ffb020"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 40, "max_owned": 30
	},
	"Sword": {
		"name": "Sword", "kind": "Attack", "effect": "60 dmg, close",
		"what": "A precision cyber blade strike directly in front of you. Stand close.",
		"color": Color("#ffffff"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 60, "max_owned": 30
	},
	"Spread": {
		"name": "Spread", "kind": "Attack", "effect": "25 dmg, 3 lanes",
		"what": "Explosive energy burst that hits your lane and adjacent lanes.",
		"color": Color("#ff5fd0"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 25, "max_owned": 30
	},
	"Heal": {
		"name": "Heal", "kind": "Heal", "effect": "+40 HP",
		"what": "Restores model state, recovering 40 HP for your Agent.",
		"color": Color("#4fe08a"), "tag": "Patch", "rarity": "common", "price": 10, "dmg": 40, "max_owned": 30
	},
	"Barrier": {
		"name": "Barrier", "kind": "Support", "effect": "block 1 hit",
		"what": "Deploys an energy barrier that blocks incoming hits for 3.5s.",
		"color": Color("#9fe3ff"), "tag": "Guard", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 30
	},
	"QuickShot": {
		"name": "QuickShot", "kind": "Attack", "effect": "3 x 15 dmg, lane",
		"what": "Fires three rapid buster bursts down your lane.",
		"color": Color("#ffe066"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 45, "max_owned": 30
	},
	"Bomb": {
		"name": "Bomb", "kind": "Attack", "effect": "30 dmg, weakest",
		"what": "Lobs an explosive targeting the enemy grid.",
		"color": Color("#ff9f40"), "tag": "Strike", "rarity": "uncommon", "price": 25, "dmg": 30, "max_owned": 30
	},
	"Jump": {
		"name": "Jump", "kind": "Support", "effect": "warp",
		"what": "Warps your Agent to a random free panel on your side of the grid.",
		"color": Color("#5fd0ff"), "tag": "Boost", "rarity": "common", "price": 10, "dmg": 0, "max_owned": 30
	},
	"Snooze": {
		"name": "Snooze", "kind": "Support", "effect": "freeze 2.5 s",
		"what": "Freezes all enemies for 2.5 s.",
		"color": Color("#b8a6ff"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 30
	},
	"Freeze": {
		"name": "Freeze", "kind": "Support", "effect": "freeze 2.5 s",
		"what": "Freezes all enemies for 2.5 s.",
		"color": Color("#b8a6ff"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 30
	},
	# Aliases for AI names
	"Tensor Beam": {
		"name": "Cannon", "kind": "Attack", "effect": "40 dmg, lane",
		"what": "Fires a high-powered energy cannon down your lane. Hits first enemy.",
		"color": Color("#ffb020"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 40, "max_owned": 30
	},
	"Zero-Shot": {
		"name": "Sword", "kind": "Attack", "effect": "60 dmg, close",
		"what": "A precision cyber blade strike directly in front of you. Stand close.",
		"color": Color("#ffffff"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 60, "max_owned": 30
	},
	"Multi-Head": {
		"name": "Spread", "kind": "Attack", "effect": "25 dmg, 3 lanes",
		"what": "Explosive energy burst that hits your lane and adjacent lanes.",
		"color": Color("#ff5fd0"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 25, "max_owned": 30
	},
	"Checkpoint": {
		"name": "Heal", "kind": "Heal", "effect": "+40 HP",
		"what": "Restores model state, recovering 40 HP for your Agent.",
		"color": Color("#4fe08a"), "tag": "Patch", "rarity": "common", "price": 10, "dmg": 40, "max_owned": 30
	},
	"Guardrail": {
		"name": "Barrier", "kind": "Support", "effect": "block 1 hit",
		"what": "Deploys an energy barrier that blocks incoming hits for 3.5s.",
		"color": Color("#9fe3ff"), "tag": "Guard", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 30
	},
	"Token Stream": {
		"name": "QuickShot", "kind": "Attack", "effect": "3 x 15 dmg, lane",
		"what": "Fires three rapid buster bursts down your lane.",
		"color": Color("#ffe066"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 45, "max_owned": 30
	},
	"Adversarial": {
		"name": "Bomb", "kind": "Attack", "effect": "30 dmg, weakest",
		"what": "Lobs an explosive targeting the enemy grid.",
		"color": Color("#ff9f40"), "tag": "Strike", "rarity": "uncommon", "price": 25, "dmg": 30, "max_owned": 30
	},
	"Latent Warp": {
		"name": "Jump", "kind": "Support", "effect": "warp",
		"what": "Warps your Agent to a random free panel on your side of the grid.",
		"color": Color("#5fd0ff"), "tag": "Boost", "rarity": "common", "price": 10, "dmg": 0, "max_owned": 30
	},
	"Rate Limit": {
		"name": "Snooze", "kind": "Support", "effect": "freeze 2.5 s",
		"what": "Freezes all enemies for 2.5 s.",
		"color": Color("#b8a6ff"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 30
	},
	"Tick": {
		"name": "Tick", "kind": "Attack", "effect": "35 dmg, pierce",
		"what": "Hits the first virus in your row and the one behind it.",
		"color": Color("#7dffb0"), "tag": "Strike", "rarity": "uncommon", "price": 25, "dmg": 35, "max_owned": 30
	},
	"Clearout": {
		"name": "Clearout", "kind": "Attack", "effect": "20 dmg, all",
		"what": "Hits every virus on the field.",
		"color": Color("#ffd0a0"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 20, "max_owned": 30
	},
	"Priority": {
		"name": "Priority", "kind": "Attack", "effect": "50 dmg, strongest",
		"what": "Hits the virus with the most HP.",
		"color": Color("#ff7a7a"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 50, "max_owned": 30
	},
	"Recall": {
		"name": "Recall", "kind": "Support", "effect": "repeat last battle prompt",
		"what": "Brings back the last Battle Prompt you used. Compute refills to half.",
		"color": Color("#9fd8ff"), "tag": "Boost", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 30
	},
	"Restore": {
		"name": "Restore", "kind": "Heal", "effect": "+30 HP, clean",
		"what": "Gives 30 HP, clears spikes on your side and unlocks your Battle Prompts.",
		"color": Color("#6fffd2"), "tag": "Patch", "rarity": "uncommon", "price": 25, "dmg": 30, "max_owned": 30
	},
	"Lantern": {
		"name": "Lantern", "kind": "Attack", "effect": "25 dmg, all, reveal",
		"what": "Hits every virus, and for 4 s nothing can fade away.",
		"color": Color("#ffdf6d"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 25, "max_owned": 30
	},
	"Lullaby": {
		"name": "Lullaby", "kind": "Support", "effect": "snooze all 4 s",
		"what": "Freezes all viruses for 4 s. Taking damage wakes them up.",
		"color": Color("#c4a8ff"), "tag": "Disrupt", "rarity": "rare", "price": 50, "dmg": 0, "max_owned": 30
	},
	"Dawn": {
		"name": "Dawn", "kind": "Heal", "effect": "+60 HP, clear all spikes",
		"what": "Gives 60 HP and clears every spike on the field.",
		"color": Color("#ffe38f"), "tag": "Patch", "rarity": "rare", "price": 50, "dmg": 60, "max_owned": 30
	},
	"Breaker": {
		"name": "Breaker", "kind": "Attack", "effect": "80 dmg, break panel",
		"what": "Cracks the panel under the hit enemy.",
		"color": Color("#ff5252"), "tag": "Strike", "rarity": "epic", "price": 100, "dmg": 80, "max_owned": 30
	},
	"Keepsake": {
		"name": "Keepsake", "kind": "Support", "effect": "double drop tokens",
		"what": "Doubles the tokens you get at the end of this battle.",
		"color": Color("#ffd152"), "tag": "Boost", "rarity": "epic", "price": 100, "dmg": 0, "max_owned": 30
	},
	"Streak": {
		"name": "Streak", "kind": "Attack", "effect": "10 x combos dmg",
		"what": "Hits one virus for 10 times the combo count you have built up.",
		"color": Color("#ff8a3d"), "tag": "Strike", "rarity": "epic", "price": 100, "dmg": 10, "max_owned": 30
	},
	"Done": {
		"name": "Done", "kind": "Attack", "effect": "99 dmg, lane, slow",
		"what": "Heavy finisher down your lane. Takes a second to fire.",
		"color": Color("#ffffff"), "tag": "Strike", "rarity": "epic", "price": 100, "dmg": 99, "max_owned": 30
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

const COMBO_RULES: Array[Dictionary] = [
	{ "lead": "Boost", "follow": "any", "bonus": "+50% damage next prompt" },
	{ "lead": "Disrupt", "follow": "Strike", "bonus": "enemy takes extra damage" },
	{ "lead": "Guard", "follow": "Patch", "bonus": "+50% healing bonus" },
	{ "lead": "diff", "follow": "diff", "bonus": "+10 bonus damage" }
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
	if tag_a == "Disrupt" and tag_b == "Strike":
		return COMBO_RULES[1]
	if tag_a == "Guard" and tag_b == "Patch":
		return COMBO_RULES[2]
	if tag_a == "Boost":
		return COMBO_RULES[0]
	if tag_a != tag_b:
		return COMBO_RULES[3]
	return {}

static func pair_hint(prompt_a: String, prompt_b: String) -> String:
	var a = tag_of(prompt_a)
	var b = tag_of(prompt_b)
	var r = evaluate_combo(a, b)
	if r.is_empty():
		return ""
	return "COMBO: %s > %s (%s)" % [a, b, r["bonus"]]
