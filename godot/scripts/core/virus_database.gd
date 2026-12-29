extends RefCounted
class_name VirusDatabase

## Canonical Virus & Boss Roster, Telegraphs, Weaknesses & Sector Nets (from tensorgrid.html & bn_story.js)

const TYPES: Dictionary = {
	"worm": {
		"id": "worm", "name": "Worm", "tag": "copies itself",
		"hp": 35, "fire": 1.8, "dmg": 12, "move": 1.0,
		"art": "drone", "tint": Color("#3fbf5f"), "boss": false,
		"tele_type": "STRIKE", "tele_sec": 1.5,
		"weak": "", "resist": "",
		"spread_every": 8, "spread_max": 2
	},
	"adware": {
		"element": "Disrupt", "id": "adware", "name": "Adware", "tag": "grey battle prompts",
		"hp": 40, "fire": 2.4, "dmg": 20, "move": 2.0,
		"art": "blob", "tint": Color("#e0b020"), "boss": false,
		"tele_type": "DRAIN", "tele_sec": 1.6,
		"weak": "", "resist": "",
		"greys": 2.0
	},
	"trojan": {
		"id": "trojan", "name": "Trojan", "tag": "disguised",
		"hp": 55, "fire": 2.6, "dmg": 16, "move": 1.1,
		"art": "trojan", "tint": Color.WHITE, "boss": false,
		"tele_type": "DASH", "tele_sec": 1.3,
		"weak": "", "resist": "",
		"disguise": true, "ram": true
	},
	"trojan_tut": {
		"id": "trojan_tut", "name": "Trojan", "tag": "tutorial",
		"hp": 95, "fire": 2.8, "dmg": 10, "move": 1.2,
		"art": "trojan", "tint": Color.WHITE, "boss": false,
		"tele_type": "DASH", "tele_sec": 1.2,
		"weak": "", "resist": "",
		"tutorial": true, "ram": true
	},
	"ransomware": {
		"element": "Strike", "id": "ransomware", "name": "Ransomware", "tag": "locks battle prompts",
		"hp": 95, "fire": 3.2, "dmg": 28, "move": 2.8,
		"art": "tank", "tint": Color("#e8803a"), "boss": false,
		"tele_type": "LOCK", "tele_sec": 1.5,
		"weak": "Strike", "resist": "",
		"greys": 4.0, "encrypt": true
	},
	"phishing": {
		"element": "Disrupt", "id": "phishing", "name": "Phishing", "tag": "fades",
		"hp": 45, "fire": 2.2, "dmg": 14, "move": 1.4,
		"art": "blob", "tint": Color("#ff9a3c"), "boss": false,
		"tele_type": "AMBUSH", "tele_sec": 1.2,
		"weak": "Disrupt", "resist": "",
		"fade_for": 0.9
	},
	"blob": {
		"id": "blob", "name": "BlobVirus", "tag": "acid shot",
		"hp": 40, "fire": 2.4, "dmg": 20, "move": 2.0,
		"art": "blob", "tint": Color.WHITE, "boss": false,
		"tele_type": "DRAIN", "tele_sec": 1.6,
		"weak": "", "resist": ""
	},
	"spike": {
		"id": "spike", "name": "SpikeBug", "tag": "lane dash",
		"hp": 50, "fire": 2.5, "dmg": 15, "move": 1.1,
		"art": "spike", "tint": Color.WHITE, "boss": false,
		"tele_type": "RAM", "tele_sec": 1.4,
		"weak": "", "resist": "", "ram": true
	},
	"tank": {
		"element": "Strike", "id": "tank", "name": "TankVirus", "tag": "heavy shell",
		"hp": 90, "fire": 3.4, "dmg": 30, "move": 3.0,
		"art": "tank", "tint": Color.WHITE, "boss": false,
		"tele_type": "DRAIN", "tele_sec": 1.4,
		"weak": "Strike", "resist": ""
	},
	"drone": {
		"id": "drone", "name": "DroneVirus", "tag": "rapid pulse",
		"hp": 30, "fire": 1.8, "dmg": 12, "move": 1.0,
		"art": "drone", "tint": Color.WHITE, "boss": false,
		"tele_type": "STRIKE", "tele_sec": 1.5,
		"weak": "", "resist": ""
	},
	"overlord": {
		"id": "overlord", "name": "OVERLORD", "tag": "core guardian",
		"hp": 1500, "fire": 2.4, "dmg": 15, "move": 3.2,
		"art": "overlord", "tint": Color.WHITE, "boss": true,
		"tele_type": "SWEEP", "tele_sec": 1.1,
		"weak": "Disrupt", "resist": "",
		"summon": "blob", "summon_every": 10.0
	},
	"snoozle": {
		"id": "snoozle", "name": "Snoozle", "tag": "naps (2x dmg asleep)",
		"hp": 30, "fire": 2.6, "dmg": 10, "move": 1.6,
		"art": "snoozle", "tint": Color.WHITE, "boss": false,
		"tele_type": "STRIKE", "tele_sec": 1.5,
		"weak": "Strike", "resist": "Disrupt",
		"sleep_every": 3, "sleep_for": 1.8
	},
	"backlog": {
		"element": "Strike", "id": "backlog", "name": "Backlog", "tag": "grows over time",
		"hp": 70, "fire": 3.0, "dmg": 15, "move": 2.6,
		"art": "backlog", "tint": Color.WHITE, "boss": false,
		"tele_type": "STRIKE", "tele_sec": 1.3,
		"weak": "Disrupt", "resist": "Strike",
		"grow_every": 8.0, "grow_by": 10, "grow_max": 110
	},
	"blotch": {
		"element": "Disrupt", "id": "blotch", "name": "Blotch", "tag": "fades & greys prompts",
		"hp": 45, "fire": 2.2, "dmg": 12, "move": 1.4,
		"art": "blotch", "tint": Color.WHITE, "boss": false,
		"tele_type": "DRAIN", "tele_sec": 1.2,
		"weak": "Disrupt", "resist": "",
		"fade_for": 0.9, "greys": 5.0
	},
	"mothball": {
		"id": "mothball", "name": "MOTHBALL", "tag": "spike traps & summons",
		"hp": 1600, "fire": 2.6, "dmg": 15, "move": 3.0,
		"art": "mothball", "tint": Color.WHITE, "boss": true,
		"tele_type": "SWEEP", "tele_sec": 1.0,
		"weak": "Disrupt", "resist": "Strike",
		"summon": "blotch", "summon_every": 12.0, "mark_every": 7.0
	},
	"klaxon": {
		"element": "Disrupt", "id": "klaxon", "name": "Klaxon", "tag": "echo double shot",
		"hp": 55, "fire": 2.8, "dmg": 12, "move": 1.8,
		"art": "spike", "tint": Color("#ff5a5a"), "boss": false,
		"tele_type": "ECHO", "tele_sec": 1.1,
		"weak": "Disrupt", "resist": "Strike",
		"echo": 0.8
	},
	"nightjar": {
		"id": "nightjar", "name": "NIGHTJAR", "tag": "goes dark (use Lantern)",
		"hp": 1850, "fire": 2.6, "dmg": 16, "move": 2.8,
		"art": "nightjar", "tint": Color.WHITE, "boss": true,
		"tele_type": "SWEEP", "tele_sec": 0.95,
		"weak": "Disrupt", "resist": "",
		"summon": "klaxon", "summon_every": 12.0, "dark_every": 9.0, "dark_for": 2.2
	},
	"husk": {
		"element": "Strike", "id": "husk", "name": "Husk", "tag": "armored (use Breaker)",
		"hp": 60, "fire": 3.2, "dmg": 18, "move": 2.4,
		"art": "blob", "tint": Color("#9ca4b4"), "boss": false,
		"tele_type": "STRIKE", "tele_sec": 1.1,
		"weak": "Strike", "resist": "Disrupt",
		"armor": true
	},
	"lacuna": {
		"id": "lacuna", "name": "LACUNA", "tag": "archive drawers & void",
		"hp": 2150, "fire": 2.4, "dmg": 16, "move": 2.8,
		"art": "lacuna", "tint": Color.WHITE, "boss": true,
		"tele_type": "SWEEP", "tele_sec": 0.9,
		"weak": "Strike", "resist": "Disrupt",
		"summon": "husk", "summon_every": 12.0, "greys": 4.0, "drawer_every": 15.0
	},
	"nag": {
		"id": "nag", "name": "Nag", "tag": "revives once at 50% HP",
		"hp": 50, "fire": 2.4, "dmg": 14, "move": 1.5,
		"art": "drone", "tint": Color("#ff6fae"), "boss": false,
		"tele_type": "STRIKE", "tele_sec": 1.2,
		"weak": "Strike", "resist": "Disrupt",
		"revive": 0.5
	},
	"undone": {
		"id": "undone", "name": "UNDONE", "tag": "deep core titan",
		"hp": 2600, "fire": 2.4, "dmg": 16, "move": 2.8,
		"art": "undone", "tint": Color.WHITE, "boss": true,
		"tele_type": "SWEEP", "tele_sec": 0.9,
		"weak": "Strike", "resist": "Disrupt",
		"summon": "nag", "summon_every": 11.0, "mark_every": 8.0
	},
	"rootkit": {
		"id": "rootkit", "name": "Rootkit", "tag": "armored, hits hard (Lv 5)", "element": "Strike",
		"hp": 130, "fire": 2.6, "dmg": 20, "move": 2.2,
		"art": "tank", "tint": Color("#8a5cff"), "boss": false,
		"tele_type": "STRIKE", "tele_sec": 1.1,
		"weak": "Disrupt", "resist": "Strike",
		"armor": true
	},
	"keylogger": {
		"id": "keylogger", "name": "Keylogger", "tag": "echo shots, greys prompts (Lv 5)", "element": "Disrupt",
		"hp": 85, "fire": 2.2, "dmg": 16, "move": 1.6,
		"art": "spike", "tint": Color("#2fd6c8"), "boss": false,
		"tele_type": "ECHO", "tele_sec": 1.0,
		"weak": "Strike", "resist": "Disrupt",
		"echo": 0.8, "greys": 4.0
	},
	"gatekeeper": {
		"id": "gatekeeper", "name": "GATEKEEPER", "tag": "Task Sector guardian (Lv 5)", "element": "Strike",
		"hp": 1350, "fire": 2.4, "dmg": 18, "move": 3.0,
		"art": "gatekeeper", "tint": Color.WHITE, "boss": true,
		"tele_type": "SWEEP", "tele_sec": 1.0,
		"weak": "Disrupt", "resist": "",
		"summon": "keylogger", "summon_every": 14.0, "mark_every": 8.0
	},
	"blotch_un": {
		"id": "blotch_un", "name": "Shade Blotch", "variant_of": "blotch",
		"tag": "Undernet variant · fast fade & grey", "element": "Disrupt",
		"hp": 75, "fire": 2.0, "dmg": 18, "move": 1.2,
		"art": "blotch", "tint": Color("#b84dff"), "boss": false,
		"tele_type": "DRAIN", "tele_sec": 1.05,
		"weak": "Disrupt", "resist": "Strike",
		"fade_for": 1.0, "greys": 5.5
	},
	"klaxon_un": {
		"id": "klaxon_un", "name": "Siren Klaxon", "variant_of": "klaxon",
		"tag": "Undernet variant · heavy echo", "element": "Disrupt",
		"hp": 90, "fire": 2.4, "dmg": 18, "move": 1.5,
		"art": "spike", "tint": Color("#d62b6e"), "boss": false,
		"tele_type": "ECHO", "tele_sec": 0.95,
		"weak": "Disrupt", "resist": "Strike",
		"echo": 0.65
	},
	"husk_un": {
		"id": "husk_un", "name": "Iron Husk", "variant_of": "husk",
		"tag": "Undernet variant · heavy armor", "element": "Strike",
		"hp": 105, "fire": 2.8, "dmg": 25, "move": 2.1,
		"art": "blob", "tint": Color("#6b7396"), "boss": false,
		"tele_type": "STRIKE", "tele_sec": 1.0,
		"weak": "Strike", "resist": "Disrupt",
		"armor": true
	},
	"rootkit_un": {
		"id": "rootkit_un", "name": "Deep Rootkit", "variant_of": "rootkit",
		"tag": "Undernet variant · armored bruiser", "element": "Strike",
		"hp": 180, "fire": 2.3, "dmg": 26, "move": 2.0,
		"art": "tank", "tint": Color("#5e36c9"), "boss": false,
		"tele_type": "STRIKE", "tele_sec": 1.0,
		"weak": "Disrupt", "resist": "Strike",
		"armor": true
	},
	"keylogger_un": {
		"id": "keylogger_un", "name": "Cipher Keylogger", "variant_of": "keylogger",
		"tag": "Undernet variant · echo & prompt grey", "element": "Disrupt",
		"hp": 125, "fire": 2.0, "dmg": 22, "move": 1.4,
		"art": "spike", "tint": Color("#1ba3b8"), "boss": false,
		"tele_type": "ECHO", "tele_sec": 0.9,
		"weak": "Strike", "resist": "Disrupt",
		"echo": 0.65, "greys": 4.5
	},
	"dummy": {
		"id": "dummy", "name": "Training Dummy", "tag": "does not fight back",
		"hp": 300, "fire": 9999.0, "dmg": 0, "move": 9999.0,
		"art": "blob", "tint": Color("#8a8f9c"), "boss": false,
		"tele_type": "STRIKE", "tele_sec": 1.5,
		"weak": "", "resist": ""
	}
}

const SECTORS: Array[Dictionary] = [
	{
		"id": "task", "name": "TASK SECTOR", "color": Color("#19c3b1"),
		"desc": "Daily task & reminder nodes.",
		"nets": [
			{
				"name": "TASK SECTOR 1",
				"enemies": [["adware", 3, 0], ["trojan", 5, 2]],
				"traps": {"4,1": "spike", "1,2": "spike"},
				"reward": "Barrier"
			},
			{
				"name": "TASK SECTOR 2",
				"enemies": [["adware", 3, 1], ["trojan", 4, 0], ["ransomware", 5, 2]],
				"traps": {"0,0": "heal", "5,0": "spike"},
				"reward": "Bomb"
			},
			{
				"name": "TASK SECTOR 3",
				"enemies": [["ransomware", 3, 0], ["adware", 4, 1], ["worm", 5, 1], ["trojan", 3, 2]],
				"traps": {"1,1": "spike", "4,2": "spike"},
				"reward": "Sword"
			},
			{
				"name": "TASK SECTOR 4",
				"enemies": [["adware", 3, 0], ["adware", 3, 2], ["worm", 4, 1], ["ransomware", 5, 1]],
				"traps": {"2,0": "spike", "0,2": "heal"},
				"reward": "Spread"
			}
		]
	},
	{
		"id": "body", "name": "BODY SECTOR", "color": Color("#ff7a59"),
		"desc": "Habit & routine pathways. Tougher viruses.",
		"nets": [
			{
				"name": "BODY SECTOR 1",
				"enemies": [["ransomware", 4, 1], ["trojan", 3, 0], ["trojan", 3, 2]],
				"traps": {"0,1": "heal"},
				"reward": "Heal"
			},
			{
				"name": "BODY SECTOR 2",
				"enemies": [["ransomware", 3, 0], ["ransomware", 5, 2], ["adware", 4, 1]],
				"traps": {"1,0": "spike", "1,2": "spike", "0,1": "heal"},
				"reward": "Jump"
			},
			{
				"name": "BODY SECTOR 3",
				"enemies": [["ransomware", 3, 1], ["trojan", 4, 0], ["ransomware", 5, 2], ["adware", 4, 2]],
				"traps": {"2,1": "spike", "0,0": "heal"},
				"reward": "Barrier"
			}
		]
	},
	{
		"id": "memory", "name": "MEMORY SECTOR", "color": Color("#b48cff"),
		"desc": "Archives & memory paths. Fast worms.",
		"nets": [
			{
				"name": "MEMORY SECTOR 1",
				"enemies": [["worm", 4, 0], ["worm", 4, 2], ["adware", 5, 1]],
				"traps": {"1,0": "spike", "1,2": "spike", "4,1": "spike"},
				"reward": "Jump"
			},
			{
				"name": "MEMORY SECTOR 2",
				"enemies": [["worm", 3, 1], ["trojan", 4, 0], ["trojan", 4, 2], ["phishing", 5, 1]],
				"traps": {"0,1": "spike", "2,0": "spike", "1,2": "heal"},
				"reward": "Bomb"
			},
			{
				"name": "MEMORY SECTOR 3",
				"enemies": [["worm", 3, 0], ["worm", 3, 2], ["adware", 4, 1], ["ransomware", 5, 1], ["worm", 5, 0]],
				"traps": {"0,1": "spike", "4,2": "spike", "0,2": "heal"},
				"reward": "Sword"
			}
		]
	},
	{
		"id": "boss", "name": "THE CORE", "color": Color("#ff4d6d"),
		"desc": "Central processing nexus. Clear Task, Body & Memory sectors to unlock.",
		"nets": [
			{
				"name": "CORE: OVERLORD",
				"enemies": [["overlord", 4, 1], ["drone", 5, 0]],
				"traps": {"0,2": "heal", "3,0": "spike"},
				"reward": "Priority", "boss": true
			}
		]
	},
	{
		"id": "undernet", "name": "DEEP NET", "color": Color("#7f6bff"),
		"desc": "Unregistered deep sector of dormant PULSEs. Opens after Night Shift.",
		"opens_chapter": 4,
		"nets": [
			{
				"name": "DEEP NET 1",
				"enemies": [["klaxon", 4, 0], ["klaxon", 4, 2], ["tank", 5, 1]],
				"traps": {"1,1": "spike", "0,0": "heal"},
				"reward": "Lullaby"
			},
			{
				"name": "DEEP NET 2",
				"enemies": [["klaxon", 3, 1], ["tank", 4, 0], ["tank", 5, 2], ["blotch", 5, 0]],
				"traps": {"2,0": "spike", "2,2": "spike", "0,1": "heal"},
				"reward": "Sword"
			},
			{
				"name": "DEEP NET 3",
				"enemies": [["klaxon", 3, 0], ["backlog", 4, 1], ["blotch", 5, 2], ["snoozle", 5, 0], ["klaxon", 3, 2]],
				"traps": {"1,0": "spike", "1,2": "spike", "0,1": "heal"},
				"reward": "Dawn"
			}
		]
	}
]

const STORY_FIGHTS: Dictionary = {
	"tut": {
		"id": "tut", "chapter": 0, "name": "SANDBOX: GUIDED CALIBRATION",
		"sector_color": Color("#19c3b1"), "tutorial": true,
		"enemies": [["trojan_tut", 4, 1]], "traps": {},
		"reward_tokens": 20, "reward_chip": "Token Stream", "scrap": "s01"
	},
	"c1_f1": {
		"id": "c1_f1", "chapter": 1, "name": "TASK SECTOR: STRAY",
		"sector_color": Color("#19c3b1"),
		"enemies": [["snoozle", 4, 1]], "traps": {},
		"reward_tokens": 50, "reward_chip": "Token Stream", "scrap": "s01"
	},
	"c2_f1": {
		"id": "c2_f1", "chapter": 2, "name": "TASK SECTOR: PILE-UP",
		"sector_color": Color("#19c3b1"),
		"enemies": [["backlog", 4, 1], ["snoozle", 3, 0], ["blob", 5, 2]], "traps": {"1,2": "spike"},
		"reward_tokens": 50, "reward_chip": "Tick", "scrap": "s05"
	},
	"c2_f2": {
		"id": "c2_f2", "chapter": 2, "name": "BODY SECTOR: SPREAD",
		"sector_color": Color("#ff7a59"),
		"enemies": [["backlog", 4, 1], ["tank", 5, 0], ["drone", 3, 2]], "traps": {"0,1": "heal"},
		"reward_tokens": 50, "reward_chip": "Clearout", "scrap": "s09"
	},
	"c3_f1": {
		"id": "c3_f1", "chapter": 3, "name": "MEMORY SECTOR: FADE",
		"sector_color": Color("#b48cff"),
		"enemies": [["blotch", 3, 0], ["blotch", 4, 2], ["backlog", 5, 1]], "traps": {"1,0": "spike"},
		"reward_tokens": 50, "reward_chip": "Recall", "scrap": "s10"
	},
	"c3_f2": {
		"id": "c3_f2", "chapter": 3, "name": "MEMORY SECTOR: ARCHIVE (BOSS)",
		"sector_color": Color("#b48cff"), "boss": true,
		"enemies": [["mothball", 4, 1]], "traps": {"0,0": "heal"},
		"reward_tokens": 80, "reward_chip": "Lantern", "scrap": "s14"
	},
	"c7_f1": {
		"id": "c7_f1", "chapter": 7, "name": "MEMORY SECTOR: THE VISITOR (FIRST CONTACT)",
		"sector_color": Color("#b48cff"), "boss": true, "retreat_at_half": true,
		"enemies": [["lacuna", 4, 1], ["blotch", 3, 0]], "traps": {"0,0": "heal", "0,2": "heal"},
		"reward_tokens": 50, "reward_chip": "", "scrap": "s15"
	},
	"c4_f1": {
		"id": "c4_f1", "chapter": 4, "name": "TASK SECTOR: NIGHT ALARM",
		"sector_color": Color("#19c3b1"),
		"enemies": [["klaxon", 4, 0], ["klaxon", 4, 2], ["snoozle", 3, 1]], "traps": {"1,1": "spike"},
		"reward_tokens": 50, "reward_chip": "Lullaby", "scrap": "s16"
	},
	"c4_f2": {
		"id": "c4_f2", "chapter": 4, "name": "TASK SECTOR: THE OLD LINE (BOSS)",
		"sector_color": Color("#19c3b1"), "boss": true,
		"enemies": [["nightjar", 4, 1]], "traps": {"0,1": "heal"},
		"reward_tokens": 90, "reward_chip": "Dawn", "scrap": "s18"
	},
	"c5_f1": {
		"id": "c5_f1", "chapter": 5, "name": "DEEP NET: THE DRAWERS",
		"sector_color": Color("#7f6bff"),
		"enemies": [["husk", 3, 0], ["husk", 3, 2], ["blotch", 5, 1]], "traps": {"1,0": "spike", "1,2": "spike"},
		"reward_tokens": 60, "reward_chip": "Breaker", "scrap": "s19"
	},
	"c5_f2": {
		"id": "c5_f2", "chapter": 5, "name": "DEEP NET: LACUNA REMATCH (BOSS)",
		"sector_color": Color("#7f6bff"), "boss": true,
		"enemies": [["lacuna", 4, 1], ["husk", 3, 2]], "traps": {"0,1": "heal"},
		"reward_tokens": 120, "reward_chip": "Keepsake", "scrap": "s21"
	},
	"c6_f1": {
		"id": "c6_f1", "chapter": 6, "name": "DEEP CORE: OLD ENTRIES",
		"sector_color": Color("#e8e8f0"),
		"enemies": [["nag", 3, 0], ["nag", 3, 2], ["backlog", 4, 1], ["klaxon", 5, 1]], "traps": {"1,1": "spike"},
		"reward_tokens": 80, "reward_chip": "Streak", "scrap": "s23"
	},
	"c6_f2": {
		"id": "c6_f2", "chapter": 6, "name": "DEEP CORE: UNDONE (FINAL BOSS)",
		"sector_color": Color("#e8e8f0"), "boss": true,
		"enemies": [["undone", 4, 1]], "traps": {"0,0": "heal", "0,2": "heal"},
		"reward_tokens": 200, "reward_chip": "Done", "scrap": "s24"
	}
}

static func get_virus(type_id: String) -> Dictionary:
	return TYPES.get(type_id, TYPES["blob"]).duplicate(true)

static func get_sector(sector_id: String) -> Dictionary:
	for s in SECTORS:
		if s["id"] == sector_id:
			return s
	return SECTORS[0]

static func format_weakness_badge(type_id: String) -> String:
	var v = TYPES.get(type_id, {})
	var w = str(v.get("weak", ""))
	var r = str(v.get("resist", ""))
	var parts: Array[String] = []
	if w != "":
		parts.append("+%s" % w.substr(0, 3).to_upper())
	if r != "":
		parts.append("-%s" % r.substr(0, 3).to_upper())
	return " ".join(parts)

static func calc_damage_multiplier(type_id: String, prompt_tag: String) -> float:
	if prompt_tag == "":
		return 1.0
	var v = TYPES.get(type_id, {})
	if str(v.get("weak", "")) == prompt_tag:
		return 1.5
	if str(v.get("resist", "")) == prompt_tag:
		return 0.75
	return 1.0
