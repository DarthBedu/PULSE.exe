extends RefCounted
class_name PromptData

## Canonical 21 Battle Prompts, Tags, Prices & Combo Rules (Ported from prompts.js & PhoneGame.kt)

const ORDER: Array[String] = [
	"Tensor Beam", "Multi-Head", "Checkpoint", "Latent Warp", "Guardrail", "Adversarial", "Zero-Shot",
	"Token Stream", "Rate Limit", "Tick", "Clearout", "Priority", "Recall", "Restore", "Lantern",
	"Lullaby", "Dawn", "Breaker", "Keepsake", "Streak", "Done"
]

const PROMPTS: Dictionary = {
	"Tensor Beam": {
		"name": "Tensor Beam", "kind": "Attack", "effect": "40 dmg, lane",
		"what": "Fires a concentrated tensor beam down your lane. Hits first enemy.",
		"color": Color("#ffb020"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 40, "max_owned": 30
	},
	"Multi-Head": {
		"name": "Multi-Head", "kind": "Attack", "effect": "25 dmg, 3 lanes",
		"what": "Multi-Head attention burst that hits your lane and adjacent lanes.",
		"color": Color("#ff5fd0"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 25, "max_owned": 30
	},
	"Checkpoint": {
		"name": "Checkpoint", "kind": "Heal", "effect": "+40 HP",
		"what": "Restores model state, recovering 40 HP for your Agent.",
		"color": Color("#4fe08a"), "tag": "Patch", "rarity": "common", "price": 10, "dmg": 40, "max_owned": 30
	},
	"Latent Warp": {
		"name": "Latent Warp", "kind": "Support", "effect": "warp",
		"what": "Warps your Agent across latent space to a random free blue panel.",
		"color": Color("#5fd0ff"), "tag": "Boost", "rarity": "common", "price": 10, "dmg": 0, "max_owned": 30
	},
	"Guardrail": {
		"name": "Guardrail", "kind": "Support", "effect": "block 1 hit",
		"what": "Deploys an AI safety guardrail that blocks the next incoming hit.",
		"color": Color("#9fe3ff"), "tag": "Guard", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 30
	},
	"Adversarial": {
		"name": "Adversarial", "kind": "Attack", "effect": "30 dmg, weakest",
		"what": "Adversarial perturbation targeting the enemy with the least HP.",
		"color": Color("#ff9f40"), "tag": "Strike", "rarity": "uncommon", "price": 25, "dmg": 30, "max_owned": 30
	},
	"Zero-Shot": {
		"name": "Zero-Shot", "kind": "Attack", "effect": "60 dmg, close",
		"what": "A precision zero-shot strike directly in front of you. Stand close.",
		"color": Color("#ffffff"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 60, "max_owned": 30
	},
	"Token Stream": {
		"name": "Token Stream", "kind": "Attack", "effect": "3 x 15 dmg, lane",
		"what": "Streams three rapid token blasts down your lane.",
		"color": Color("#ffe066"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 45, "max_owned": 30
	},
	"Rate Limit": {
		"name": "Rate Limit", "kind": "Support", "effect": "freeze 2.5 s",
		"what": "Enforces a strict rate limit, freezing all enemies for 2.5 s.",
		"color": Color("#b8a6ff"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 30
	},
	"Cannon": {
		"name": "Tensor Beam", "kind": "Attack", "effect": "40 dmg, lane",
		"what": "Fires a concentrated tensor beam down your lane. Hits first enemy.",
		"color": Color("#ffb020"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 40, "max_owned": 30
	},
	"Spread": {
		"name": "Multi-Head", "kind": "Attack", "effect": "25 dmg, 3 lanes",
		"what": "Multi-Head attention burst that hits your lane and adjacent lanes.",
		"color": Color("#ff5fd0"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 25, "max_owned": 30
	},
	"Heal": {
		"name": "Checkpoint", "kind": "Heal", "effect": "+40 HP",
		"what": "Restores model state, recovering 40 HP for your Agent.",
		"color": Color("#4fe08a"), "tag": "Patch", "rarity": "common", "price": 10, "dmg": 40, "max_owned": 30
	},
	"Jump": {
		"name": "Latent Warp", "kind": "Support", "effect": "warp",
		"what": "Warps your Agent across latent space to a random free blue panel.",
		"color": Color("#5fd0ff"), "tag": "Boost", "rarity": "common", "price": 10, "dmg": 0, "max_owned": 30
	},
	"Barrier": {
		"name": "Guardrail", "kind": "Support", "effect": "block 1 hit",
		"what": "Deploys an AI safety guardrail that blocks the next incoming hit.",
		"color": Color("#9fe3ff"), "tag": "Guard", "rarity": "uncommon", "price": 25, "dmg": 0, "max_owned": 30
	},
	"Bomb": {
		"name": "Adversarial", "kind": "Attack", "effect": "30 dmg, weakest",
		"what": "Adversarial perturbation targeting the enemy with the least HP.",
		"color": Color("#ff9f40"), "tag": "Strike", "rarity": "uncommon", "price": 25, "dmg": 30, "max_owned": 30
	},
	"Sword": {
		"name": "Zero-Shot", "kind": "Attack", "effect": "60 dmg, close",
		"what": "A precision zero-shot strike directly in front of you. Stand close.",
		"color": Color("#ffffff"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 60, "max_owned": 30
	},
	"QuickShot": {
		"name": "Token Stream", "kind": "Attack", "effect": "3 x 15 dmg, lane",
		"what": "Streams three rapid token blasts down your lane.",
		"color": Color("#ffe066"), "tag": "Strike", "rarity": "common", "price": 10, "dmg": 45, "max_owned": 30
	},
	"Snooze": {
		"name": "Rate Limit", "kind": "Support", "effect": "freeze 2.5 s",
		"what": "Enforces a strict rate limit, freezing all enemies for 2.5 s.",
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
		"color": Color("#ffeaa0"), "tag": "Disrupt", "rarity": "uncommon", "price": 25, "dmg": 25, "max_owned": 30
	},
	"Lullaby": {
		"name": "Lullaby", "kind": "Support", "effect": "sleep 2 s, x2 dmg",
		"what": "Puts the viruses to sleep. Sleeping viruses take double damage.",
		"color": Color("#c9b8ff"), "tag": "Disrupt", "rarity": "rare", "price": 50, "dmg": 0, "max_owned": 30
	},
	"Dawn": {
		"name": "Dawn", "kind": "Heal", "effect": "+50 HP, barrier",
		"what": "Gives 50 HP and a Barrier.",
		"color": Color("#ffb37a"), "tag": "Guard", "rarity": "rare", "price": 50, "dmg": 50, "max_owned": 30
	},
	"Breaker": {
		"name": "Breaker", "kind": "Attack", "effect": "50 dmg, row, crack",
		"what": "A big shot down your row. Cracks a hard shell so Pulse shots hurt it.",
		"color": Color("#c0c8d8"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 50, "max_owned": 30
	},
	"Keepsake": {
		"name": "Keepsake", "kind": "Support", "effect": "safe 5 s",
		"what": "For 5 s no shot can hit your Agent.",
		"color": Color("#ff9fd0"), "tag": "Guard", "rarity": "rare", "price": 50, "dmg": 0, "max_owned": 30
	},
	"Streak": {
		"name": "Streak", "kind": "Attack", "effect": "3 x 20 dmg, +HP",
		"what": "Three shots down your row. +5 HP for each one that hits.",
		"color": Color("#8affc1"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 60, "max_owned": 30
	},
	"Done": {
		"name": "Done", "kind": "Attack", "effect": "60 dmg, all",
		"what": "Hits every virus on the field.",
		"color": Color("#f6ff8a"), "tag": "Strike", "rarity": "rare", "price": 50, "dmg": 60, "max_owned": 30
	}
}

const TAG_LIST: Array[String] = ["Strike", "Guard", "Patch", "Disrupt", "Boost"]

const TAG_ABOUT: Dictionary = {
	"Strike": "hits viruses",
	"Guard": "blocks attacks",
	"Patch": "heals and cleans",
	"Disrupt": "slows or spreads out",
	"Boost": "helps the next one"
}

const TAG_MARK: Dictionary = {
	"Strike": ">",
	"Guard": "#",
	"Patch": "+",
	"Disrupt": "~",
	"Boost": "^"
}

const TAG_COLOR: Dictionary = {
	"Strike": Color("#ff9f40"),
	"Guard": Color("#5fd0ff"),
	"Patch": Color("#4fe08a"),
	"Disrupt": Color("#33d6ff"),
	"Boost": Color("#ffd23f")
}
const TAG_COLORS: Dictionary = TAG_COLOR

const COMBO_RULES: Array[Dictionary] = [
	{
		"id": "boost", "a": "Boost", "b": "*",
		"short": "Boost > any",
		"bonus": "+50%",
		"text": "Boost makes the NEXT prompt you cast +50% stronger.",
		"example": "Jump -> Cannon"
	},
	{
		"id": "ds", "a": "Disrupt", "b": "Strike",
		"short": "Disrupt > Strike",
		"bonus": "+30% & Stop Attack",
		"text": "A Strike right after a Disrupt hits +30% harder and stops the shown attack of a normal virus.",
		"example": "Snooze -> Cannon"
	},
	{
		"id": "gp", "a": "Guard", "b": "Patch",
		"short": "Guard > Patch",
		"bonus": "+25% Heal",
		"text": "A Patch right after a Guard heals +25% more.",
		"example": "Barrier -> Heal"
	},
	{
		"id": "mix", "a": "*", "b": "*",
		"short": "Two different tags",
		"bonus": "+1 Compute step",
		"text": "Two different tags in a row: +1 Compute step.",
		"example": "Cannon -> Heal"
	}
]

const UPGRADES: Array[Dictionary] = [
	{
		"id": "hp", "name": "HP Memory",
		"what": "Permanently increases your Agent's Max HP by +25.",
		"prices": [40, 80, 140, 220, 320], "max": 5
	},
	{
		"id": "buster", "name": "Pulse Power",
		"what": "Increases plain Pulse Shot damage by +5 and Charge Shot damage by +10.",
		"prices": [50, 100, 180, 280, 400], "max": 5
	},
	{
		"id": "custom", "name": "Compute Speed",
		"what": "Speeds up your Compute Bar fill time by -0.5 seconds per level.",
		"prices": [80, 180, 320], "max": 3
	}
]

static func normalize_name(legacy_name: String) -> String:
	match legacy_name:
		"Cannon", "Spread Gun": return "Tensor Beam"
		"Sword", "Holo-Blade": return "Zero-Shot"
		"Spread": return "Multi-Head"
		"Heal", "Sys-Heal 50": return "Checkpoint"
		"Barrier", "Aura Barrier": return "Guardrail"
		"Bomb": return "Adversarial"
		"Jump", "Area Grab": return "Latent Warp"
		"QuickShot": return "Token Stream"
		"Snooze": return "Rate Limit"
		_:
			if PROMPTS.has(legacy_name):
				return legacy_name
			return "Tensor Beam"

static func get_prompt(p_name: String) -> Dictionary:
	var norm = normalize_name(p_name)
	return PROMPTS.get(norm, PROMPTS["Tensor Beam"])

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
