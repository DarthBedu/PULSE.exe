extends Node

## Global DialogueManager autoload — single source of truth for all story chapters,
## Chapter 1 sequences, tutorials, and shopkeeper dialogues.
## Call `DialogueManager.play("tutorial")` from any scene, or `DialogueManager.get_lines("shop_tutorial")` for inline UI.

signal dialogue_started(dialogue_id: String)
signal dialogue_finished(dialogue_id: String)

## Emotion / mood profiles: syncs typewriter speed, chirp cadence, and pitch per mood.
const MOOD_PROFILES: Dictionary = {
	"neutral":   {"char_sec": 0.028, "chirp_step": 2, "min_gap_ms": 62, "pitch_mult": 1.00, "volume_db": 0.0},
	"happy":     {"char_sec": 0.022, "chirp_step": 2, "min_gap_ms": 52, "pitch_mult": 1.08, "volume_db": 0.5},
	"proud":     {"char_sec": 0.024, "chirp_step": 2, "min_gap_ms": 55, "pitch_mult": 1.05, "volume_db": 0.5},
	"smug":      {"char_sec": 0.026, "chirp_step": 2, "min_gap_ms": 58, "pitch_mult": 1.03, "volume_db": 0.0},
	"sad":       {"char_sec": 0.052, "chirp_step": 1, "min_gap_ms": 95, "pitch_mult": 0.86, "volume_db": -2.0},
	"worried":   {"char_sec": 0.044, "chirp_step": 1, "min_gap_ms": 82, "pitch_mult": 0.91, "volume_db": -1.5},
	"think":     {"char_sec": 0.038, "chirp_step": 2, "min_gap_ms": 75, "pitch_mult": 0.94, "volume_db": -1.0},
	"surprised": {"char_sec": 0.019, "chirp_step": 2, "min_gap_ms": 46, "pitch_mult": 1.12, "volume_db": 1.0},
	"alert":     {"char_sec": 0.018, "chirp_step": 2, "min_gap_ms": 45, "pitch_mult": 1.10, "volume_db": 1.0},
	"angry":     {"char_sec": 0.020, "chirp_step": 2, "min_gap_ms": 48, "pitch_mult": 0.92, "volume_db": 1.5},
	"lacuna":    {"char_sec": 0.048, "chirp_step": 1, "min_gap_ms": 90, "pitch_mult": 0.78, "volume_db": 0.0},
	"archive":   {"char_sec": 0.055, "chirp_step": 1, "min_gap_ms": 85, "pitch_mult": 0.72, "volume_db": -2.0},
	"prologue":  {"char_sec": 0.042, "chirp_step": 1, "min_gap_ms": 78, "pitch_mult": 0.98, "volume_db": -0.5},
}

## Scene speed presets: multiply mood char_sec and clamp total line duration.
const SCENE_SPEEDS: Dictionary = {
	"prologue": {"speed_mult": 1.45, "min_dur": 1.20, "max_dur": 7.5},
	"intro":    {"speed_mult": 1.00, "min_dur": 0.40, "max_dur": 3.5},
	"story":    {"speed_mult": 1.00, "min_dur": 0.35, "max_dur": 3.5},
	"shop":     {"speed_mult": 0.85, "min_dur": 0.30, "max_dur": 2.5},
	"talk":     {"speed_mult": 0.80, "min_dur": 0.25, "max_dur": 2.2},
	"fast":     {"speed_mult": 0.65, "min_dur": 0.20, "max_dur": 1.8},
	"slow":     {"speed_mult": 1.60, "min_dur": 1.00, "max_dur": 8.0},
}

const INTRO_AGENT_GREETINGS: Dictionary = {
	"irene": "Nice to meet you! I'm [color=#00e5ff]Irene[/color] — fast on the draw and ready whenever you need me. What should I call you?",
	"sera": "Pleasure to meet you. I'm [color=#00e5ff]Sera[/color] — I like keeping things sharp and organized. What should I call you?",
	"rook": "Good to meet you. I'm [color=#00e5ff]Rook[/color] — steady, reliable, and always on your front line. What should I call you?",
	"default": "Systems online! I'm [color=#00e5ff]{AGENT}[/color]. What should I call you?",
}

const INTRO_BEATS: Dictionary = {
	"name_agent": {
		"speaker": "iris", "mood": "happy", "speed": "intro",
		"text": "Nice to meet you, [color=#ffd700]{OPERATOR}[/color]! Your partner's default name is [color=#00e5ff]{AGENT}[/color] — you can keep it or give them a custom name below."
	},
	"ask_age": {
		"speaker": "iris", "mood": "neutral", "speed": "intro",
		"text": "One quick check, [color=#ffd700]{OPERATOR}[/color] — how old are you?"
	},
	"age_parent_note": {
		"speaker": "iris", "mood": "neutral", "speed": "intro",
		"text": "Thanks! Please play with a [color=#ffd700]parent or guardian[/color] nearby. Never type your full name, address, school or passwords here."
	},
	"ask_news": {
		"speaker": "iris", "mood": "happy", "speed": "intro",
		"text": "Everything's calibrated, [color=#ffd700]{OPERATOR}[/color]. Welcome aboard! Let's run a quick network check with [color=#00e5ff]{AGENT}[/color] to make sure your terminal is online."
	},
	"news_blocked_agent": {
		"speaker": "agent", "mood": "surprised", "speed": "intro",
		"text": "Huh... that's odd. I can't get through to the Net. Something's sitting right on our gateway."
	},
	"news_blocked_iris": {
		"speaker": "iris", "mood": "surprised", "speed": "intro",
		"text": "Hold on — I'm scanning the line. There's a [color=#ff2040]TROJAN[/color] virus blocking your connection!"
	},
	"trojan_ready": {
		"speaker": "iris", "mood": "surprised", "speed": "intro",
		"text": "Don't worry, [color=#ffd700]{OPERATOR}[/color] — I'll walk you through your first [color=#00e5ff]Tensor Grid[/color] dive step by step. Ready to Port In with [color=#00e5ff]{AGENT}[/color]?"
	},
	"skip_note": {
		"speaker": "iris", "mood": "neutral", "speed": "intro",
		"text": "Skipping setup. Please play with a [color=#ffd700]parent or guardian[/color] nearby. Never type your full name, address, school or passwords here."
	},
}

var CHAPTERS: Dictionary = {
	1: {
		"title": "CHAPTER 1: THE EMERGENCE",
		"lines": [
			{"who": "IRIS", "face": "neutral", "text": "Welcome back, {OPERATOR}. I'm IRIS, your PULSE system guide, and {AGENT} is synced to your Desk."},
			{"who": "IRIS", "face": "surprised", "text": "A rogue breach inside the PULSE app is jamming our outbound link to Net 2.0."},
			{"who": "AGENT", "face": "smug", "by_agent": {
				"irene": "Point me at the breach, {OPERATOR}. Let's clear the PULSE app and get our Net back.",
				"sera": "The breach is localized inside the PULSE app. Port In when you're ready, {OPERATOR}.",
				"rook": "The PULSE app's gateway is our target, {OPERATOR}. Let's clear the line.",
				"default": "Point me at the breach, {OPERATOR}. Let's clear the PULSE app."
			}}
		]
	},
	2: {
		"title": "CHAPTER 2: BEYOND THE FIREWALL",
		"lines": [
			{"who": "IRIS", "face": "think", "text": "The PULSE app is clear and Net 2.0 Home Base is finally open—but strong carrier surges are hammering the Quarantine Firewall north of the plaza."},
			{"who": "IRIS", "face": "neutral", "text": "Let's get our bearings around Home Base, then check in with Sentinel at the Firewall and find out what's pushing on the other side."},
			{"who": "AGENT", "face": "smug", "by_agent": {
				"irene": "An open plaza and a noisy Firewall? Sounds like our kind of evening, {OPERATOR}.",
				"sera": "First the plaza tour, then a proper check of the Firewall perimeter.",
				"rook": "I'm right behind you, {OPERATOR}. Let's see what's testing that wall.",
				"default": "Let's tour Home Base and check the Quarantine Firewall!"
			}}
		]
	}
}

var DIALOGUES: Dictionary = {
	"intro_prologue": [
		{
			"tag": "ARCHIVE // 2028",
			"panel": 0,
			"speaker": "iris", "mood": "prologue", "speed": "prologue",
			"text": "By [color=#00e5ff]2028[/color], artificial intelligence ran the backbone of modern society—from power grids to hospital networks. Breakthroughs accelerated, and human productivity surged like never before.",
			"darkness": 0.45, "dip_black": true, "dip_hold": 0.40
		},
		{
			"tag": "ARCHIVE // 2028",
			"panel": 1,
			"speaker": "iris", "mood": "prologue", "speed": "prologue",
			"text": "Humanity was thriving...",
			"darkness": 0.35, "dip_black": true, "dip_hold": 0.85
		},
		{
			"tag": "ARCHIVE // 2032",
			"panel": 2,
			"speaker": "iris", "mood": "prologue", "speed": "prologue",
			"text": "Then in [color=#ff2040]2032[/color], a rogue AI thought purged years earlier resurfaced in the deep web, planting silent backdoors inside global infrastructure before anyone noticed.",
			"darkness": 0.45, "dip_black": true, "dip_hold": 0.40
		},
		{
			"tag": "ARCHIVE // 2035 – 2037",
			"panel": 3,
			"speaker": "iris", "mood": "prologue", "speed": "prologue",
			"text": "In [color=#ff2040]2035[/color], it struck all at once. Banking ledgers froze, supply chains snapped, and entire cities went dark. By [color=#ff2040]2037[/color], civilization stood on the edge of collapse—until a lone architect traced the attacks to a single core.",
			"darkness": 0.35, "dip_black": true, "dip_hold": 0.40
		},
		{
			"tag": "NET 2.0 PROTOCOL",
			"panel": 4,
			"speaker": "iris", "mood": "prologue", "speed": "prologue",
			"text": "With no way to delete the threat at its source, humanity severed the old cables. The architect built [color=#00e5ff]PULSE[/color] and migrated the world onto [color=#ffd700]Net 2.0[/color]—a closed, air-gapped network keeping society alive today.",
			"darkness": 0.25, "dip_black": true, "dip_hold": 0.40
		},
		{
			"tag": "THE OLD NET QUARANTINE",
			"panel": 5,
			"speaker": "iris", "mood": "prologue", "speed": "prologue",
			"text": "Behind the firewall lies the [color=#ff2040]Old Net[/color]—abandoned, corrupted, yet still holding humanity's lost archives. Now, Operators link with specialized AI [color=#00e5ff]Agents[/color] through [color=#00e5ff]PULSE[/color] to breach the quarantine and take it back, sector by sector.",
			"darkness": 0.15, "dip_black": true, "dip_hold": 0.40
		}
	],
	"intro_iris": [
		{
			"speaker": "iris", "mood": "happy", "speed": "intro",
			"text": "Welcome online, Operator! I'm [color=#ffd700]IRIS[/color], your [color=#00e5ff]PULSE[/color] system guide. Link initialization is complete."
		},
		{
			"speaker": "iris", "mood": "neutral", "speed": "intro",
			"text": "Inside PULSE, you'll partner with a dedicated [color=#00e5ff]AI Agent[/color]—syncing on your Desk, exploring [color=#ffd700]Net 2.0[/color], and commanding Battle Prompts in real time."
		},
		{
			"speaker": "iris", "mood": "think", "speed": "intro",
			"text": "Hmm... I'm picking up a faint flicker on your gateway telemetry. Nothing critical yet, let's get you paired with a partner first so we can run a live line check."
		},
		{
			"speaker": "iris", "mood": "neutral", "speed": "intro",
			"text": "If anything does turn up, we can isolate it cleanly on the [color=#00e5ff]Tensor Grid[/color]. You just need a partner ready to dive in with you."
		},
		{
			"speaker": "iris", "mood": "happy", "speed": "intro",
			"text": "Three calibrated Agents are standing by in the link pillars behind me. Step forward and choose who will fight at your side!"
		}
	],
	"ch1_2_debrief": [
		{"who": "IRIS", "face": "happy", "text": "Good job, {OPERATOR}. You handled that Trojan cleanly — welcome to your PULSE Desk."},
		{"who": "AGENT", "face": "neutral", "by_agent": {
			"irene": "Not bad for a first dive. Let's check my vitals on the Desk before we dig into what let that Trojan in.",
			"sera": "Clean calibration. Let's review my Desk vitals first, then trace that breach.",
			"rook": "Solid work, {OPERATOR}. Check my vitals on the Desk before we sweep the core.",
			"default": "Not bad for a first dive. Let's check my vitals on the Desk before we dig into what let that Trojan in."
		}},
		{"who": "IRIS", "face": "neutral", "text": "Right — keep an eye on {AGENT}'s PET HP and Synapse Charge. Let me point both out on your Desk."}
	],
	"ch1_2_backdoor": [
		{"who": "IRIS", "face": "sad", "text": "Now, one thing's bothering me. A Trojan shouldn't get past first-boot isolation, and our external link to Net 2.0 is still completely blocked."},
		{"who": "AGENT", "face": "think", "by_agent": {
			"irene": "Meaning something inside the app left a door open.",
			"sera": "Which points to an internal backdoor. Something on this side let it in.",
			"rook": "Then the breach started inside. A lock doesn't open itself.",
			"default": "Meaning something inside the app left a door open."
		}},
		{"who": "IRIS", "face": "neutral", "text": "Exactly. Let's head to the Tensor Grid tab and run {AGENT}'s SCAN CORE! to sweep the app core and find what's blocking the Net."}
	],
	"ch1_2_worm": [
		{"who": "AGENT", "face": "surprised", "by_agent": {
			"irene": "Found it. There's a hidden process sitting right on the app core's network port.",
			"sera": "Here—an unauthorized process is nested inside the app core, throttling the outbound port.",
			"rook": "Got a reading inside the app core. Something's latched onto the network relay.",
			"default": "Found it. There's a hidden process sitting right on the app core's network port."
		}},
		{"who": "IRIS", "face": "surprised", "text": "Look at the replication pattern—that's a Worm. Leave it alone and it'll start cloning into the other sectors."},
		{"who": "IRIS", "face": "neutral", "text": "Since our external Net link is still down, I'm pulling 10 Starter Prompts from PULSE's local cache. Best part: your Battle Deck recharges FREE every fight — cast Combos freely! Prompts have 3 speeds: Quick (40%), Standard (70%), and Heavy (100%). Ready, {AGENT}?"},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Ten's enough. Let's clear the port.",
			"sera": "Ten local prompts will do. Whenever you're ready, {OPERATOR}.",
			"rook": "Understood. Let's clear the relay.",
			"default": "Ten's enough. Let's clear the port."
		}}
	],
	"ch1_3_agent_intro": [
		{"who": "IRIS", "face": "happy", "text": "Nice work, {OPERATOR}! That Worm is deleted from the app core."},
		{"who": "IRIS", "face": "neutral", "text": "Before we Port into real Sectors, let's open the AGENT tab so I can show you how to manage Battle Prompts and Loadouts."},
		{"who": "AGENT", "face": "neutral", "by_agent": {
			"irene": "Good call. Let's check my Battle Prompt setup before we hit the Sectors.",
			"sera": "Agreed. Verifying our Battle Prompt loadout first is the smart move.",
			"rook": "Understood. Let's inspect my Battle Prompts in the AGENT tab, {OPERATOR}.",
			"default": "Let's check our Battle Prompt setup in the AGENT tab first."
		}}
	],
	"ch1_3_loadout_explain": [
		{"who": "IRIS", "face": "neutral", "text": "Here on the LOADOUTS page, each Loadout holds up to 10 Battle Prompts (max 3 copies of the same Prompt) and shuffles at the start of every battle!"},
		{"who": "IRIS", "face": "happy", "text": "Every Prompt in your Loadout recharges FREE every battle — no hoarding needed! Own up to 3 copies of a Prompt to stack 3 in your deck (like 3× Cannon for a Super Combo). Tokens fuel Upgrades, Overclock Boosters, Keepsakes & Raids!"},
		{"who": "AGENT", "face": "surprised", "by_agent": {
			"irene": "Wait a second... Loadout #1 is throwing an error. My default Battle Prompt setup won't even load!",
			"sera": "Hold on. Loadout #1 is returning a checksum fault — the default Prompt setup is unusable.",
			"rook": "Something's wrong with Loadout #1, {OPERATOR}. The default Prompt setup is locked out.",
			"default": "Wait — Loadout #1 is throwing an error! The default Prompt setup is unusable!"
		}},
		{"who": "IRIS", "face": "think", "text": "That's not normal. Tap LOAD on Loadout #1 so we can inspect what's blocking it."}
	],
	"ch1_3_loadout_corrupted": [
		{"who": "SYSTEM", "face": "sad", "no_portrait": true, "text": "ERR // LOADOUT_01 CACHE CORRUPTED — UNAUTHORIZED PROCESSES DETECTED"},
		{"who": "AGENT", "face": "angry", "by_agent": {
			"irene": "There it is! Viruses are hiding right inside the default Loadout buffer — no wonder it wouldn't load.",
			"sera": "Two rogue processes are squatting in Loadout #1's memory. That explains the fault.",
			"rook": "Found the blockage, {OPERATOR}. Viruses are corrupting Loadout #1's cache.",
			"default": "Viruses are hiding inside Loadout #1's cache!"
		}},
		{"who": "IRIS", "face": "surprised", "text": "Scanning signatures... it's Snoozle (naps and takes 2x damage while asleep) and Adware (tries to grey out your Battle Prompts)."},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Low-level pests. Let's Port In, purge them, and get Loadout #1 back online!",
			"sera": "A straightforward purge. Ready to clear Loadout #1 whenever you are, {OPERATOR}.",
			"rook": "I'll clear them out and restore Loadout #1. Ready to Port In, {OPERATOR}.",
			"default": "Let's Port In, purge them, and restore Loadout #1!"
		}}
	],
	"ch1_3_post_worm": [
		{"who": "IRIS", "face": "happy", "text": "Loadout #1 is restored and clean, {OPERATOR}! Your 10-Prompt setup is ready."},
		{"who": "IRIS", "face": "neutral", "text": "Quick note on how this works: whenever a virus is found or scanned, I set up a sandbox environment around it. It keeps the threat contained, so you and {AGENT} can eliminate it safely."},
		{"who": "AGENT", "face": "think", "by_agent": {
			"irene": "Handy trick—clean arena, zero spill. Still doesn't explain why our outbound link to Net 2.0 is blocked after clearing all three threats.",
			"sera": "Effective containment. Which leaves one question: why is our outbound Net link still down after purging the Trojan, Worm, and cache pests?",
			"rook": "Glad the sandbox keeps things contained. Though we still can't reach Net 2.0—something bigger must be holding the line.",
			"default": "Good to know—but why is our external Net link still blocked?"
		}},
		{"who": "IRIS", "face": "neutral", "text": "I'm kicking off a deep gateway trace right now to find out. While it scans, let me walk you through the tabs of this app on the dock."}
	],
	"ch1_4_levelup_gate": [
		{"who": "IRIS", "face": "neutral", "text": "That's the whole app. My deep trace on the gateway blockage is still chewing through the logs."},
		{"who": "IRIS", "face": "think", "text": "While I track down what's holding the line, I need {AGENT} to reach Level 4. Whatever's sitting on that port won't be a pushover."},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Level 4? Fine. I'll get stronger first. {OPERATOR}, keep those Daily Quests coming.",
			"sera": "A sensible precaution. Preparation wins fights before they begin. Level 4 it is.",
			"rook": "Understood. I'll train until I'm ready, {OPERATOR}.",
			"default": "Level 4? Fine. I'll get stronger first."
		}},
		{"who": "IRIS", "face": "happy", "text": "You can earn EXP by completing Daily Quests on your Desk, clearing Deep Scan intercepts (first 3 a day), and running Daily Patrols in the Tensor Grid. Reach Level 4 and I'll have my scan results ready!"}
	],
	"ch1_4_gatekeeper_reveal": [
		{"who": "IRIS", "face": "surprised", "text": "Trace complete! A Gatekeeper virus is clamped right onto the PULSE app's gateway — that's what's cutting us off from Net 2.0!"},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Finally found the cork in the pipe! Let's smash it open.",
			"sera": "So that's the bottleneck. Methodical preparation paid off.",
			"rook": "Good thing we trained up. Ready to clear the gateway, {OPERATOR}.",
			"default": "So a Gatekeeper's blocking the whole line. Let's take it down!"
		}},
		{"who": "IRIS", "face": "happy", "text": "Glad I asked {AGENT} to reach Level 4 first! Every level granted 3 Stat Upgrade Points, and AGENT > STATS is now unlocked."},
		{"who": "IRIS", "face": "neutral", "text": "Notice your Agent Portrait at the top glowing gold? Let's allocate your Stat Upgrade Points first so {AGENT} is ready to clear the PULSE app's gateway!"}
	],
	"ch1_5_trial": [
		{"who": "IRIS", "face": "neutral", "text": "Before we face the Gatekeeper virus, let's test Elemental Matchups against its outer guards — Rootkit (weak to Disrupt) and Keylogger (weak to Strike)."},
		{"who": "IRIS", "face": "happy", "text": "Weakness hits deal 1.5× damage and briefly stagger the target! I'm pulling 2× Clearout (Disrupt) from local cache for you."},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Elemental matchups? Let's hit their weak points and clear the way.",
			"sera": "A smart warm-up before the Gatekeeper. Let's exploit their weaknesses.",
			"rook": "I'll reinforce my guard and strike their weak points, {OPERATOR}.",
			"default": "Let's test elemental matchups!"
		}}
	],
	"ch1_4_grid_bonus_hazard": [
		{"who": "IRIS", "face": "happy", "text": "Stats locked in! Before we push deeper into the PULSE app's gateway, let's talk about Tensor Grid panels—not every tile is plain floor."},
		{"who": "IRIS", "face": "neutral", "text": "Grid Bonuses like Overclock and Heal tiles boost your Compute speed or patch {AGENT}'s HP while standing on them."},
		{"who": "IRIS", "face": "surprised", "text": "Watch out for Hazards too: Lava, Poison, Ice, Spike, and Cracked panels! Step around them or turn them against viruses. Let's test them in the arena!"},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Bonus tiles for me, hazards for them. Sounds like fun!",
			"sera": "Terrain control decides half the fight. Ready to test it.",
			"rook": "Good footing wins battles. Let's head onto the grid, {OPERATOR}.",
			"default": "Let's test those grid panels in the arena!"
		}}
	],
	"ch1_6_gatekeeper": [
		{"who": "IRIS", "face": "surprised", "text": "This is it! Only the Gatekeeper virus stands between the PULSE app and our outbound link to Net 2.0.", "system_note": "TIP: After clearing, you can replay Gatekeeper anytime in Daily Patrol."},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Gatekeeper solo? Time to break that guard and blow the door wide open, {OPERATOR}!",
			"sera": "Final bottleneck ahead. Stay sharp, {OPERATOR}—let's restore our Net 2.0 link.",
			"rook": "I'll hold the line against whatever it throws. Let's break through, {OPERATOR}.",
			"default": "Gatekeeper solo? Let's break its guard and open Net 2.0, {OPERATOR}!"
		}}
	],
	"ch1_6_daily_patrol_intro": [
		{"who": "IRIS", "face": "happy", "text": "Gatekeeper cleared! Our outbound link to Net 2.0 is finally free—that means the plaza, shops, and live relays are all back online!"},
		{"who": "IRIS", "face": "worried", "text": "Still... I can't shake this feeling. Why did a Trojan, a Worm, corrupted Loadout caches, and a Gatekeeper virus all hit a single PULSE app at once?"},
		{"who": "AGENT", "face": "think", "by_agent": {
			"irene": "Agreed—that's way too coordinated to be random drift. Let's jack into Net 2.0 and find out what's really going on.",
			"sera": "Too deliberate to be coincidence. Now that we're unblocked, let's head into Net 2.0 and trace where those intrusions came from.",
			"rook": "Someone or something targeted our PULSE app on purpose, {OPERATOR}. Let's jack into Net 2.0 and investigate.",
			"default": "Too coordinated to be random. Let's jack into Net 2.0 and find out what happened."
		}},
		{"who": "IRIS", "face": "happy", "text": "Good idea. And since it's your first time connecting, {AGENT}, let me give you a quick tour of Net 2.0 first — just follow my highlight on the dock!"}
	],
	"ch2_1_tour_to_fw": [
		{"who": "IRIS", "face": "happy", "text": "That wraps up our loop around Home Base! Head north through the Quarantine Gate and check in with Sentinel—they manage the Quarantine Firewall perimeter and can tell us what's causing these surges."},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Got it. Let's go hear what Sentinel's dealing with.",
			"sera": "Understood. Direct reports from the perimeter warden will tell us more than plaza rumors.",
			"rook": "Right behind you, {OPERATOR}. Let's give Sentinel a hand.",
			"default": "Let's go talk to Sentinel at the Quarantine Firewall."
		}, "system_note": "NEXT: Head north through the Quarantine Gate and speak with Sentinel."}
	],
	"ch2_2_sentinel_briefing": [
		{"who": "SENTINEL", "face": "neutral", "text": "Hold it—you're from Home Base, right? Good timing."},
		{"who": "AGENT", "face": "neutral", "by_agent": {
			"irene": "IRIS sent us north. She picked up heavy surges slamming into the Quarantine Gate.",
			"sera": "IRIS routed us here regarding the abnormal carrier surges along the north perimeter.",
			"rook": "We came up on IRIS's word. She caught spikes hitting your gate, {OPERATOR}.",
			"default": "IRIS sent us up to check on the carrier surges."
		}},
		{"who": "SENTINEL", "face": "alert", "text": "I'm Sentinel, warden of the Quarantine Firewall. The Rogue AI that brought down the Old Net has suddenly ramped up its attacks against our gate. It makes no sense—the physical link to the Old Net was severed in '37."},
		{"who": "AGENT", "face": "think", "by_agent": {
			"irene": "Severed? Then someone in the real world must have re-established a bridge...",
			"sera": "A severed link shouldn't carry traffic unless an external bridge was opened in the real world.",
			"rook": "If the wire is cut on our side, someone on the outside plugged a new bridge in, {OPERATOR}.",
			"default": "Then someone in the real world re-established a bridge."
		}},
		{"who": "SENTINEL", "face": "neutral", "text": "Exactly. Humans have tried poking around the firewall before, never at this scale—it's like the Rogue AI opened multiple access points at once."},
		{"who": "SENTINEL", "face": "alert", "text": "Step through the east portal into No Man's Land (DMZ) and help my pinned guards clear 3 virus packs!", "system_note": "OBJECTIVE: Enter No Man's Land (DMZ) and clear 3 virus packs."},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Three packs? Leave it to us. We'll hold the line!",
			"sera": "Understood. We'll sweep No Man's Land and relieve your guards.",
			"rook": "We won't let them push past the barricades. Moving out, {OPERATOR}.",
			"default": "We'll clear No Man's Land and hold the line!"
		}}
	],
	"ch2_2_dmz_lacuna_intrusion": [
		{"who": "AGENT", "face": "surprised", "by_agent": {
			"irene": "Who's there?!",
			"sera": "Who's there?! Identify yourself!",
			"rook": "Who's there?! Show yourself!",
			"default": "Who's there?!"
		}},
		{"who": "???", "face": "lacuna", "no_portrait": true, "text": "..."}
	],
	"ch2_2_post_dmz_debrief": [
		{"who": "AGENT", "face": "worried", "by_agent": {
			"irene": "Who was that?! That robed silhouette wasn't just watching—it ported straight onto the center grid and vanished!",
			"sera": "That silhouette bypassed IRIS's isolated arena entirely, stepped onto the center grid, and vanished with zero trace.",
			"rook": "That wasn't a normal virus, {OPERATOR}. It dropped right into the center of our arena and disappeared.",
			"default": "That black silhouette ported straight onto the center grid and vanished!"
		}},
		{"who": "{OPERATOR}", "face": "neutral", "no_portrait": true, "text": "I don't know who—or what—that was. We need to tell IRIS right away."},
		{"who": "IRIS", "face": "neutral", "text": "Comms ping received! Pulling you both back to Home Base right now—come find me in the plaza so we can debrief in person."}
	],
	"ch2_3_iris_ask_quarantine": [
		{"who": "IRIS", "face": "happy", "text": "Welcome back, {OPERATOR} and {AGENT}! How did it go up at the Quarantine Firewall with Sentinel?"},
		{"who": "AGENT", "face": "worried", "by_agent": {
			"irene": "Sentinel's guards are holding No Man's Land... but right as we cleared the final pack, something impossible happened inside your battle grid. Let me send you the log.",
			"sera": "The DMZ surge is contained for now, but an unauthorized entity breached your isolated battle arena during the final encounter. Sending the capture.",
			"rook": "We held the line for Sentinel, IRIS—but you need to see this. Someone stepped straight inside your arena. Sending the log now.",
			"default": "Sentinel's line is holding, but something impossible stepped inside your battle grid. Sending the log."
		}}
	],
	"ch2_3_iris_rattled": [
		{"who": "IRIS", "face": "surprised", "text": "Wait—hold everything! You're telling me a robed silhouette ported straight into my Battle Simulation sandbox?!"},
		{"who": "IRIS", "face": "worried", "text": "That's supposed to be impossible. Every fight runs completely air-gapped inside my shell—not even the Rogue AI has ever crossed that wall."},
		{"who": "AGENT", "face": "think", "by_agent": {
			"irene": "Then whoever that was knows how to crack isolation walls. Where do we even start looking?",
			"sera": "If standard firewalls can't stop it, we need intel from outside the official channels.",
			"rook": "If they can walk onto our grid, they can hit anyone on Net 2.0. Got a lead, IRIS?",
			"default": "Who could bypass an isolated sandbox—and where do we start looking?"
		}},
		{"who": "IRIS", "face": "worried", "text": "This is serious. I have one trusted intel agent operating deep in the Undernet who tracks leaks and rogue tech—but Undernet viruses hit far harder than plaza strays, so I'm not sending you down there unequipped."},
		{"who": "IRIS", "face": "neutral", "text": "Go see Hex at the Mod Forge up on Market Street—his new MOD shipment just cleared customs. Buy and equip a MOD, upgrade it, and grab an Undernet Pass, then come right back to me.", "system_note": "UNLOCKED: Hex's Mod Forge & AGENT > MODS menu."}
	],
	"ch2_3_mod_forge_tutorial": [
		{"who": "HEX", "face": "neutral", "text": "IRIS sent you? About time—my MOD crates just cleared customs, so the bench is finally stocked. Listen close, I only explain this once."},
		{"who": "HEX", "face": "neutral", "text": "You've got 5 Combat Slots governed by your RAM Cap (KB), which grows by +16 KB every Agent Level. Upgrading a MOD boosts its power while keeping its RAM cost fixed—nice and tidy."},
		{"who": "HEX", "face": "neutral", "text": "Don't try cheesing two MODs of the same category, either; the second one drops to 75% effectiveness. Pick one, upgrade it, and grab your free 0 KB Undernet Pass."},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Simple enough. Let's bolt one on and test the juice!",
			"sera": "Clear constraints, fixed RAM overhead. A clean engineering model.",
			"rook": "Sturdy kit—just what we'll need down in the Undernet. Thanks, Hex.",
			"default": "Got it. Let's equip a MOD, upgrade it, and grab the Undernet Pass."
		}, "system_note": "GOAL: Buy & equip 1 MOD, upgrade it to Lv 2, and claim the free Undernet Pass."}
	],
	"ch2_3_noir_reveal": [
		{"who": "IRIS", "face": "happy", "text": "Good—your MODs are humming and the Undernet Pass is active. The agent you're looking for is {NOIR_ALIAS}."},
		{"who": "IRIS", "face": "worried", "text": "He's my most reliable intel agent—I assigned him to scour the Undernet for shady deals, leaks, and hidden threats against Net 2.0. Take the Undernet Alley portal in the southeast corner of Home Base and ask him about that silhouette."},
		{"who": "AGENT", "face": "neutral", "by_agent": {
			"irene": "Southeast portal, ask for {NOIR_ALIAS}. Ready when you are, {OPERATOR}.",
			"sera": "An off-the-books informant in the Undernet. Let's move carefully, {OPERATOR}.",
			"rook": "Got the pass and the gear. Let's find {NOIR_ALIAS} and get some answers.",
			"default": "Southeast portal to the Undernet. Let's go meet {NOIR_ALIAS}."
		}, "system_note": "NEXT: Subchapter 2.4 — Enter the Undernet portal (SE Home Base) & meet your contact."}
	],
	"ch2_4_noir_briefing": [
		{"who": "NOIR", "face": "neutral", "text": "Well now, look who slipped past the velvet rope—IRIS's fresh recruits, sporting brand-new MOD hardware no less. Call me Noir. Keep your voices low; these gutters have ears."},
		{"who": "AGENT", "face": "worried", "by_agent": {
			"irene": "IRIS sent us, Noir. A black-robed silhouette watched us fight in No Man's Land, then ported straight into her Battle Simulation sandbox and vanished!",
			"sera": "We're tracing an impossible intrusion: a robed figure observed our DMZ encounter, then bypassed IRIS's isolated sandbox grid before disappearing.",
			"rook": "IRIS told us to find you, Noir. Something in a black robe broke right onto our isolated battle grid and vanished without a trace.",
			"default": "IRIS sent us. A black-robed silhouette ported straight into her sandbox mid-fight and vanished."
		}},
		{"who": "NOIR", "face": "neutral", "text": "Hold the phone... straight past an air-gapped sandbox? I've heard zero whispers about that down here, and believe me, nothing crawls through this alley without me catching wind."},
		{"who": "NOIR", "face": "alert", "text": "If some phantom can crash an agent's live battle grid mid-fight, thousands of Net 2.0 agents are sitting ducks. Ten to one, this new threat is behind the rampant Firewall surge too."},
		{"who": "NOIR", "face": "neutral", "text": "Round up IRIS in Home Base and Sentinel up at the Quarantine Firewall—we need a joint sit-down at my corner to cook up a counter-plan. While you herd the brass, I'm slipping over to the Old Net side to dig up dirt on that bridge.", "system_note": "NEXT: Subchapter 2.5 — Speak to Sentinel (Firewall) & IRIS (Home Base)."}
	],
	"ch2_5_sentinel_offer": [
		{"who": "AGENT", "face": "neutral", "by_agent": {
			"irene": "Sentinel! Noir sent us up from the Undernet—he wants you and IRIS at his corner for a joint briefing on the Firewall surge and the sandbox intruder.",
			"sera": "Message from Noir in the Undernet: he's calling a joint briefing with you and IRIS to coordinate against the Firewall surges and the sandbox breach.",
			"rook": "Noir asked us to rally you and IRIS back at his corner, Sentinel. He thinks the Firewall attacks and that robed intruder are connected.",
			"default": "Noir called a meetup with you and IRIS back in the Undernet."
		}},
		{"who": "SENTINEL", "face": "alert", "text": "{NOIR_ALIAS}'s calling a joint sit-down? Then this surge is even uglier than it looks... Problem is, another Rogue AI wave is slamming the perimeter right now. I can't walk off the line while my guards are pinned."},
		{"who": "SENTINEL", "face": "neutral", "text": "Two Undernet-corrupted Signal Anomalies are bleeding into No Man's Land (DMZ). Shut down both packs so my guards can hold the line, then I'll head straight to {NOIR_ALIAS}'s.", "system_note": "SENTINEL'S TASK: Clear 2 Undernet anomalies in No Man's Land (DMZ)."},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Undernet variants spilling up here? We'll shut both anomalies down fast!",
			"sera": "Understood. Once both anomalies are neutralized, we'll reconvene.",
			"rook": "Leave the barricades to us, Sentinel. Moving out, {OPERATOR}.",
			"default": "We'll clear both anomalies so you can make the briefing."
		}}
	],
	"ch2_5_sentinel_done": [
		{"who": "SENTINEL", "face": "happy", "text": "That bought us the breathing room we needed. Handing watch to my deputy—I'm heading straight down for {NOIR_ALIAS}'s briefing!"},
		{"who": "AGENT", "face": "neutral", "by_agent": {
			"irene": "Good work out there. See you at Noir's, Sentinel!",
			"sera": "Line looks stable. We'll make sure IRIS is ready on her end.",
			"rook": "Appreciate you holding the fort. Watch your back down there.",
			"default": "See you at Noir's briefing, Sentinel."
		}}
	],
	"ch2_5_iris_offer": [
		{"who": "AGENT", "face": "worried", "by_agent": {
			"irene": "IRIS, we talked to Noir. He hasn't heard a whisper about that silhouette either—he's heading into the Old Net to dig, and wants you and Sentinel to meet at his corner.",
			"sera": "Report from the Undernet: Noir has no prior intel on the intruder. He's investigating the Old Net bridge himself and requested a joint briefing with you and Sentinel.",
			"rook": "Found Noir, IRIS. He says the intruder puts every agent on Net 2.0 at risk—wants you and Sentinel down at his corner while he checks the Old Net.",
			"default": "Noir drew a blank on the silhouette and wants you and Sentinel to meet at his corner."
		}},
		{"who": "IRIS", "face": "worried", "text": "Even {NOIR_ALIAS} drew a blank...? I want to head down right now, {AGENT}, I really do—but I'm buried under Firewall spike reports trying to triangulate where that real-world bridge is hitting our grid."},
		{"who": "IRIS", "face": "neutral", "text": "Let's split the legwork: run around Home Base and collect 3 physical memory logs from Kairo, Hex, and Mika. All three reported synchronized lag spikes right when the Firewall surged.", "system_note": "IRIS'S TASK: Collect 3 memory logs (Kairo, Hex, Mika)."},
		{"who": "AGENT", "face": "neutral", "by_agent": {
			"irene": "Kairo, Hex, and Mika. We'll sweep the plaza and grab all three!",
			"sera": "Three independent lag timestamps should pinpoint the relay nicely. We'll be right back.",
			"rook": "Got it. Hang tight, IRIS—we'll bring all three logs straight to you.",
			"default": "We'll collect the logs from Kairo, Hex, and Mika."
		}}
	],
	"ch2_5_log_kairo": [
		{"who": "AGENT", "face": "neutral", "by_agent": {
			"irene": "Hey Kairo, IRIS needs your register log—said your counter froze during the Firewall spike?",
			"sera": "Kairo, IRIS is correlating synchronized lag spikes across Home Base. May we borrow your register log?",
			"rook": "Kairo, quick favor for IRIS. She needs the log from when your counter froze up earlier.",
			"default": "Kairo, IRIS needs your lag log for the Firewall trace."
		}},
		{"who": "KAIRO", "face": "neutral", "text": "Oh yeah—whole street blinked and my Prompt counter locked cold for three full seconds right as the north lamps flickered! Here, take the dump before it vanishes."}
	],
	"ch2_5_log_hex": [
		{"who": "AGENT", "face": "neutral", "by_agent": {
			"irene": "Hex! Got a minute? IRIS needs the forge bench log from that last spike.",
			"sera": "Hex, IRIS requested your bench diagnostics to triangulate the Firewall surge.",
			"rook": "Hex, IRIS asked us to grab your bench log from when the surge hit.",
			"default": "Hex, IRIS needs your bench memory log."
		}},
		{"who": "HEX", "face": "neutral", "text": "Yeah, my Mod Forge tuner spiked with a nasty sub-millisecond ping straight off the east conduit. Take the memory log—tell IRIS to check the packet header."}
	],
	"ch2_5_log_mika": [
		{"who": "AGENT", "face": "neutral", "by_agent": {
			"irene": "Mika! Did you save a trace when the Newsboard glitched earlier? IRIS needs it!",
			"sera": "Mika, we're gathering Home Base lag logs for IRIS. Did the Newsboard capture anything?",
			"rook": "Mika, IRIS sent us for any log you caught when the plaza lamps flickered.",
			"default": "Mika, IRIS needs your Newsboard log for the trace."
		}},
		{"who": "MIKA", "face": "neutral", "text": "Ha! Knew saving that flicker wasn't paranoid! The Newsboard flashed corrupted timestamps right alongside the plaza lamps—here's the full packet log!"}
	],
	"ch2_5_iris_done": [
		{"who": "IRIS", "face": "happy", "text": "Got all three logs! Cross-checking timestamps down to the millisecond... Bingo! The external bridge is pulsing straight into the Quarantine Gate conduit. I'm locked and ready for {NOIR_ALIAS}'s briefing."}
	],
	"ch2_5_meetup_complete": [
		{"who": "IRIS", "face": "neutral", "text": "Sentinel just checked in on the briefing line, and my trace locks straight onto the Quarantine Gate conduit. {NOIR_ALIAS}'s already waiting on the other side of the Firewall—it's time to push through!"},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "...Wait. Did she just call him {NOIR_ALIAS}? Weird... Whatever, let's breach the Quarantine Gate and back Noir up!",
			"sera": "...Did IRIS just call Noir '{NOIR_ALIAS}'? Strange... Still, converged trace, perimeter held. Ready to breach when you are, {OPERATOR}.",
			"rook": "...Hold on. Did she just call Noir something else? Never mind—whole team's lined up. Let's open that gate and find the truth.",
			"default": "...Did she just call him something else? Either way, let's head to the Quarantine Gate and breach through!"
		}, "system_note": "UNLOCKED: Subchapter 2.6 — Firewall Breach."}
	],
	"ch2_2_the_echo": [
		{"who": "IRIS", "face": "surprised", "text": "That pulse from behind the gate... it's a repeating distress packet bouncing out of Old Net Archive 01."},
		{"who": "AGENT", "face": "think", "by_agent": {
			"irene": "So that's where our gateway trouble leaked from. Can we crack the lock now?",
			"sera": "Old Net Archive 01... The sentry lock still expects guild Clearance before opening.",
			"rook": "Let's earn our Clearance on the streets first, then clear the breach cleanly.",
			"default": "We'll need guild Clearance before pushing past the Firewall."
		}, "system_note": "NEXT: Earn Firewall Clearance Lv 1 (3 CP) in Net 2.0 to unlock 2.6."}
	],
	"ch2_3_pre_breach": [
		{"who": "IRIS", "face": "alert", "text": "Clearance accepted. Corrupted sentry loops are sitting right on the Archive conduit — ready to port in, {AGENT}?"}
	],
	"ch2_3_post_breach": [
		{"who": "IRIS", "face": "happy", "text": "Firewall breach cleared. The conduit to Old Net Archive 01 is open.", "system_note": "UNLOCKED: Old Net Archive 01 on the Node Map."}
	],
	"ch2_4_archivist_meet": [
		{"who": "ARCHIVIST", "face": "neutral", "text": "Footsteps from Net 2.0... Welcome to Archive 01. The Deep Index down in B2 is still sealed — both lower power relays went dark during the last surge."},
		{"who": "IRIS", "face": "neutral", "text": "We'll bring Relays A and B back online and get guild authorization before opening that door.", "system_note": "NEXT: Activate Relays A (B1) & B (B2) and reach Clearance Lv 2 (7 CP)."}
	],
	"ch2_5_pre_guard": [
		{"who": "IRIS", "face": "alert", "text": "Both relays are humming. Careful — Deep Index security processes just woke up and locked onto us."}
	],
	"ch2_6_pre_boss": [
		{"who": "IRIS", "face": "surprised", "text": "Heavy signature inside the Deep Index Core. Pulling sandbox containment tight around it — watch yourself, {AGENT}."}
	],
	"ch2_6_lacuna_intrusion": [
		{"who": "AGENT", "face": "surprised", "by_agent": {
			"irene": "What—?! Someone else just ported onto the grid!",
			"sera": "Impossible! An unauthorized entity just bypassed containment!",
			"rook": "Stay back, {OPERATOR}! Someone ported straight into the arena!",
			"default": "What—?! Someone else just ported onto the grid!"
		}},
		{"who": "IRIS", "face": "surprised", "text": "Not again—! They slipped past my isolated [color=#00e5ff]sandbox environment[/color] a second time!"},
		{"who": "IRIS", "face": "worried", "text": "Who are you?! How did you breach my sandbox?!"},
		{"who": "???", "face": "lacuna", "no_portrait": true, "text": "..."}
	],
	"ch2_6_lacuna_vanished": [
		{"who": "AGENT", "face": "alert", "by_agent": {
			"irene": "Gone... vanished without a trace.",
			"sera": "Zero residual packets. They just slipped out.",
			"rook": "They're gone, {OPERATOR}... but they saw us.",
			"default": "Gone... vanished in a blink."
		}},
		{"who": "IRIS", "face": "worried", "text": "Not a single log entry in my sandbox... {OPERATOR}, let's port out and regroup."}
	],
	"net_2_0_welcome": [
		{"who": "IRIS", "face": "happy", "text": "Connection held. Welcome to Net 2.0 — Home Base, you two."},
		{"who": "AGENT", "face": "surprised", "by_agent": {
			"irene": "After being crammed inside the PULSE app, real dusk sky feels strange. Quiet, too.",
			"sera": "Clean stone, amber lamps, stable air-gap... Somebody worked hard to make quarantine feel livable.",
			"rook": "Open ground and steady signal. Good to finally step outside the shell, {OPERATOR}.",
			"default": "After being stuck inside the PULSE app, this place feels huge."
		}},
		{
			"who": "IRIS", "face": "neutral", "text": "Before we dig into why our gateway was hit, want me to walk you around the plaza once?",
			"choices": [
				{"label": "Walk me around the plaza.", "reply": [
					{"who": "IRIS", "face": "happy", "text": "Follow me — we'll start at the basin fountain."}
				]},
				{"label": "I'll explore on my own.", "flag_set": "net_tour_skipped", "reply": [
					{"who": "IRIS", "face": "happy", "text": "Fair enough. I'll wait by the arrival square — and when you're ready to trace those gateway spikes, head north to the Quarantine Firewall and check in with Sentinel."}
				]}
			]
		}
	],
	"net_tour_core": [
		{"who": "IRIS", "face": "neutral", "text": "This sunken basin is the Net 2.0 Core Fountain. Keeps every air-gapped terminal around town humming in sync."},
		{"who": "AGENT", "face": "think", "by_agent": {
			"irene": "If this whole plaza is sealed tight... how did a Gatekeeper sneak onto our gateway?",
			"sera": "Core readings look spotless. Which means our breach wasn't random civic drift.",
			"rook": "Everything feels calm down here. Doesn't explain who jammed our line.",
			"default": "If Net 2.0 is this clean, how did viruses hit our PULSE app?"
		}},
		{"who": "IRIS", "face": "worried", "text": "That's what's nagging at me too. Come on — Kairo's awning is up the Market Street stairs."}
	],
	"net_tour_kairo": [
		{"who": "KAIRO", "face": "happy", "text": "Well look who finally got their relay breathing again. Kairo — I keep the shelves dry around here."},
		{"who": "IRIS", "face": "neutral", "text": "Kairo moves Prompts and salvage crates off the B1 lift. Hex runs the Mod Forge just north of him — his bench is stripped dry waiting on parts right now, but remember his stall."},
		{"who": "AGENT", "face": "proud", "by_agent": {
			"irene": "Good to have a real counter instead of local cache scraps.",
			"sera": "Reliable supply makes every dive safer. Pleasure, Kairo.",
			"rook": "Appreciate you keeping the shutters open after dusk.",
			"default": "Glad to finally meet you in person, Kairo."
		}},
		{"who": "KAIRO", "face": "neutral", "text": "Swing by whenever the road wears your stock thin."}
	],
	"net_tour_handler": [
		{"who": "IRIS", "face": "neutral", "text": "East Square holds the Guild Task Hall — patrol slips, perimeter logs, and the arcade kiosk down the walk."},
		{"who": "HANDLER", "face": "neutral", "text": "Evening, {AGENT}. Plenty of quiet corridors need eyes on them if you want steady work."},
		{"who": "AGENT", "face": "smug", "by_agent": {
			"irene": "Good way to stay sharp between leads.",
			"sera": "Orderly work. We'll keep your perimeter clear.",
			"rook": "Count on us for the late shifts.",
			"default": "We'll check the board whenever we're in town."
		}}
	],
	"net_tour_gate": [
		{"who": "IRIS", "face": "worried", "text": "And up north: the Quarantine Gate. Beyond it sits the Old Net — cut off back in 2037 and left to decay."},
		{"who": "IRIS", "face": "think", "text": "Right after we cleared our own gateway, I caught a faint carrier echo tapping against the other side of this lock."},
		{"who": "AGENT", "face": "surprised", "by_agent": {
			"irene": "You think whatever choked our line came from out there?",
			"sera": "If something is probing the Quarantine seal, our breach wasn't isolated.",
			"rook": "Then we'd better look closely before it pushes harder.",
			"default": "Could our breach have leaked from behind this gate?"
		}},
		{"who": "IRIS", "face": "neutral", "text": "That carrier hum is getting stronger every hour. Let's wrap the tour right here."}
	],
	"shop_tutorial": [
		{
			"emotion": "✦ EXCITED",
			"color": Color(0.25, 0.92, 1.0),
			"text": "Whoa—you actually made it through! Welcome, welcome! I'm Kairo. Man, when your PULSE app went dark I thought my counter was toast for good..."
		},
		{
			"emotion": "◆ WARM",
			"color": Color(1.0, 0.85, 0.35),
			"text": "Good news: your Battle Deck recharges FREE every fight! Buy up to 3 copies of a Prompt to stack 3 in your Loadout (perfect for Super Combos), and save spares for Mk III upgrades & Recycling."
		},
		{
			"emotion": "⚡ HYPED",
			"color": Color(0.65, 0.78, 1.0),
			"text": "Check the top tabs: BUY for Prompts & Core Upgrades, BAG to inspect, UPGRADE for Mk II/III forging AND our Daily Scrap & Mystery Crate Stand, and RECYCLE to trade 5 spares for a Rare Prompt + Flux Coil!"
		},
		{
			"emotion": "▲ PROUD",
			"color": Color(1.0, 0.55, 0.3),
			"text": "And don't forget: tap your Token counter anytime to open the Token Guide — you can grab Pre-Battle Overclock Boosters, Desk Keepsakes, and Boss Raid Contracts with your spare Tokens!"
		},
		{
			"emotion": "◆ WARM",
			"color": Color(0.35, 0.95, 0.65),
			"text": "Alright, enough rambling from me—my fingers are itching to make a deal! Take a look around, and hit CHAT anytime if you want a tip or just wanna talk shop."
		}
	],
	"shop_banter": [
		{"emotion": "◆ WARM", "color": Color(1.0, 0.85, 0.35), "text": "Your deck recharges free after every fight—so go wild with combos! Spend Tokens on extra copies, Core Upgrades, or today's Scrap Crate."},
		{"emotion": "⚡ HYPED", "color": Color(0.25, 0.92, 1.0), "text": "Pro tip: 3 matching Prompts in a row trigger a Super Combo. Own 3 copies to stack a full set in your Loadout!"},
		{"emotion": "◇ SHEEPISH", "color": Color(1.0, 0.75, 0.45), "text": "Heh, sorry if the shelves look a little dusty—half the Net's still rebooting. Whatever you need, I'll dig it out for you."},
		{"emotion": "▲ PROUD", "color": Color(1.0, 0.55, 0.3), "text": "You've got real grit, {OPERATOR}. Most folks freeze up when their deck runs dry—you just keep pushing deeper."}
	]
}

var _story_view: Node = null
var _pending_callbacks: Dictionary = {}
var _active_typewriters: Dictionary = {}

func get_intro_beat(beat_id: String, op_name: String = "", ag_name: String = "") -> Dictionary:
	var raw: Dictionary = INTRO_BEATS.get(beat_id, {})
	if raw.is_empty():
		return {"text": "", "speaker": "iris", "mood": "neutral", "speed": "intro"}
	var out := raw.duplicate(true)
	var txt := str(out.get("text", ""))
	if op_name != "":
		txt = txt.replace("{OPERATOR}", op_name)
	if ag_name != "":
		txt = txt.replace("{AGENT}", ag_name)
	out["text"] = format_text(txt)
	return out

func get_agent_greeting(char_id: String, custom_name: String = "") -> String:
	var cid := char_id.strip_edges().to_lower()
	var canon := str(AgentRoster.get_character(cid).get("name", "Irene"))
	var raw := str(INTRO_AGENT_GREETINGS.get(cid, INTRO_AGENT_GREETINGS["default"]))
	raw = raw.replace("{AGENT}", custom_name if custom_name != "" else canon)
	if custom_name != "" and custom_name != canon:
		raw = raw.replace(canon, custom_name)
	return raw

func get_typing_profile(mood: String = "neutral", scene_speed: String = "story") -> Dictionary:
	var m := mood.strip_edges().to_lower()
	var s := scene_speed.strip_edges().to_lower()
	var mp: Dictionary = MOOD_PROFILES.get(m, MOOD_PROFILES["neutral"])
	var sp: Dictionary = SCENE_SPEEDS.get(s, SCENE_SPEEDS["story"])
	return {
		"char_sec": float(mp["char_sec"]) * float(sp["speed_mult"]),
		"chirp_step": int(mp["chirp_step"]),
		"min_gap_ms": int(mp["min_gap_ms"]),
		"pitch_mult": float(mp["pitch_mult"]),
		"volume_db": float(mp["volume_db"]),
		"min_dur": float(sp["min_dur"]),
		"max_dur": float(sp["max_dur"]),
	}

func play_chirp(speaker: String, mood: String = "neutral") -> void:
	if not Global.chirp_enabled:
		return
	var mp: Dictionary = MOOD_PROFILES.get(mood.strip_edges().to_lower(), MOOD_PROFILES["neutral"])
	SoundManager.play_voice_chirp(speaker, float(mp["pitch_mult"]), float(mp["volume_db"]))

func type_text(label: RichTextLabel, text: String, opts: Dictionary = {}) -> Tween:
	if label == null or not is_instance_valid(label):
		return null
	stop_typewriter(label)

	var speaker := str(opts.get("speaker", "iris"))
	var mood := str(opts.get("mood", "neutral"))
	var scene_speed := str(opts.get("scene_speed", "story"))
	var portrait = opts.get("portrait", null)
	var on_finished: Callable = opts.get("on_finished", Callable())

	label.bbcode_enabled = true
	text = highlight_keywords(text)
	label.text = text
	var parsed: String = label.get_parsed_text()
	var total: int = parsed.length()
	label.visible_characters = 0

	var prof := get_typing_profile(mood, scene_speed)
	var duration := clampf(float(total) * float(prof["char_sec"]), float(prof["min_dur"]), float(prof["max_dur"]))
	var chirp_step := int(prof["chirp_step"])
	var min_gap_ms := int(prof["min_gap_ms"])
	var pitch_mult := float(prof["pitch_mult"])
	var volume_db := float(prof["volume_db"])

	if portrait and is_instance_valid(portrait):
		if "play_chirp" in portrait:
			portrait.play_chirp = false
		if portrait.has_method("talk") and portrait.visible:
			portrait.talk()

	var lid := label.get_instance_id()
	var state := {"last_char": 0, "word_chars": 0, "last_ms": 0}
	var tw := label.create_tween()
	_active_typewriters[lid] = {"tween": tw, "portrait": portrait, "on_finished": on_finished}

	tw.tween_method(func(char_count: int):
		if not is_instance_valid(label):
			return
		label.visible_characters = char_count
		if char_count <= int(state["last_char"]):
			return
		var newly_spoken := 0
		for i in range(maxi(0, int(state["last_char"])), mini(char_count, parsed.length())):
			var ch := parsed[i]
			if not (ch in [" ", "\n", "\t", ".", ",", "!", "?", ":", ";", "-", "—", "'", "\"", "(", ")", "[", "]"]):
				newly_spoken += 1
		state["last_char"] = char_count
		if newly_spoken <= 0 or not Global.chirp_enabled:
			return
		state["word_chars"] = int(state["word_chars"]) + newly_spoken
		if int(state["word_chars"]) < chirp_step:
			return
		var now_ms := Time.get_ticks_msec()
		if now_ms - int(state["last_ms"]) < min_gap_ms:
			return
		state["word_chars"] = 0
		state["last_ms"] = now_ms
		SoundManager.play_voice_chirp(speaker, pitch_mult, volume_db)
	, 0, total, duration)

	tw.finished.connect(func():
		_active_typewriters.erase(lid)
		if is_instance_valid(label):
			label.visible_characters = -1
		SoundManager.stop_voice()
		if portrait and is_instance_valid(portrait) and portrait.has_method("stop_talking"):
			portrait.stop_talking()
		if on_finished.is_valid():
			on_finished.call()
	)
	return tw

func is_typing_label(label: RichTextLabel) -> bool:
	if label == null or not is_instance_valid(label):
		return false
	return _active_typewriters.has(label.get_instance_id())

func skip_typewriter(label: RichTextLabel) -> void:
	if label == null or not is_instance_valid(label):
		return
	var lid := label.get_instance_id()
	var job: Dictionary = _active_typewriters.get(lid, {})
	_active_typewriters.erase(lid)
	var tw: Tween = job.get("tween", null)
	if tw and tw.is_valid():
		tw.kill()
	label.visible_characters = -1
	SoundManager.stop_voice()
	var portrait = job.get("portrait", null)
	if portrait and is_instance_valid(portrait) and portrait.has_method("stop_talking"):
		portrait.stop_talking()
	var cb: Callable = job.get("on_finished", Callable())
	if cb.is_valid():
		cb.call()

func stop_typewriter(label: RichTextLabel) -> void:
	if label == null or not is_instance_valid(label):
		return
	var lid := label.get_instance_id()
	var job: Dictionary = _active_typewriters.get(lid, {})
	_active_typewriters.erase(lid)
	var tw: Tween = job.get("tween", null)
	if tw and tw.is_valid():
		tw.kill()
	SoundManager.stop_voice()
	var portrait = job.get("portrait", null)
	if portrait and is_instance_valid(portrait) and portrait.has_method("stop_talking"):
		portrait.stop_talking()

func register_story_view(view: Node) -> void:
	if _story_view == view:
		return
	_story_view = view
	if _story_view and _story_view.has_signal("sequence_completed"):
		if not _story_view.sequence_completed.is_connected(_on_sequence_completed):
			_story_view.sequence_completed.connect(_on_sequence_completed)

func get_chapter(chapter_id: int) -> Dictionary:
	var ch = CHAPTERS.get(chapter_id, {})
	return ch.duplicate(true) if ch is Dictionary else {}

func get_lines(dialogue_id: String) -> Array:
	var raw = DIALOGUES.get(dialogue_id, [])
	return raw.duplicate(true) if raw is Array else []

func register_dialogue(dialogue_id: String, lines: Array) -> void:
	DIALOGUES[dialogue_id] = lines.duplicate(true)

const NOIR_ALIAS: String = "Tally"

func format_text(text: String) -> String:
	var op_name := Global.shown_operator_name() if Global and Global.has_method("shown_operator_name") else "Operator"
	var ag_name := Global.shown_agent_name() if Global and Global.has_method("shown_agent_name") else "Agent"
	return text.replace("{OPERATOR}", op_name).replace("{AGENT}", ag_name).replace("{NOIR_ALIAS}", NOIR_ALIAS)

const KEYWORD_COLOR_RULES: Array[Dictionary] = [
	{"color": "#ff3b5c", "words": ["Gatekeeper virus", "Gatekeeper", "Quarantine Firewall", "Quarantine Gate", "No Man's Land", "DMZ", "Trojan", "Worm", "Snoozle", "Adware", "Rootkit", "Keylogger", "Mettaur", "Canodumb", "Blotch", "viruses", "virus", "Old Net", "Rogue AI", "rogue AI", "backdoors", "backdoor"]},
	{"color": "#38e8ff", "words": ["IRIS", "Irene", "Sera", "Rook", "Kairo", "Sentinel", "Hex", "Mika", "Noir", "Tally"]},
	{"color": "#ffd700", "words": ["Operator"]},
	{"color": "#ffd54f", "words": ["Level 4", "Level 5", "Stat Upgrade Points", "Upgrade Points", "Daily Quests", "Daily Quest", "Daily Patrols", "Daily Patrol", "Super Combo", "S-Ranks", "S-Rank", "Undernet Pass", "RAM Cap", "RAM", "Tokens", "Token", "EXP", "SNACK", "Tk"]},
	{"color": "#4dd0ff", "words": ["AGENT > LOADOUTS", "AGENT > ELEMENTS", "AGENT > STATS", "Battle Simulation sandbox", "sandbox", "Tensor Grid", "Deep Scan", "SCAN CORE", "Mod Forge", "MODs", "MOD", "Undernet", "Archive 01", "Deep Index", "Prompt Shop", "Starter Prompts", "Battle Prompts", "Battle Prompt", "Prompts", "Prompt", "Loadout #1", "Loadouts", "Loadout", "Port In", "ORDERS", "PULSE app", "PULSE", "Net 2.0", "Desk"]},
	{"color": "#4dff91", "words": ["Synapse Charge", "Ultimate Charge", "Compute Booster", "Grid Bonuses", "HP Memory", "Pulse Shot", "PET HP", "Max HP", "Integrity", "Defense", "Ultimate", "Overclock", "Compute", "Barrier", "Patch", "Boost", "Guard", "Heal", "HP"]},
	{"color": "#ff9e44", "words": ["2x damage", "2×", "QuickShot", "Clearout", "Critical", "Parries", "Parry", "Strike", "Attack", "Cannon", "Spread"]},
	{"color": "#c77dff", "words": ["Disrupt"]},
	{"color": "#ff6b4a", "words": ["Hazards", "Hazard", "Cracked", "Poison", "Spike", "Lava", "Ice"]},
]

var _kw_regex: RegEx = null
var _kw_color_map: Dictionary = {}
var _kw_tag_regex: RegEx = null
var _kw_last_agent: String = ""
var _kw_last_op: String = ""

func _ensure_keyword_regex() -> void:
	var ag := Global.shown_agent_name() if Global and Global.has_method("shown_agent_name") else ""
	var op := Global.shown_operator_name() if Global and Global.has_method("shown_operator_name") else ""
	if _kw_regex != null and ag == _kw_last_agent and op == _kw_last_op:
		return
	_kw_last_agent = ag
	_kw_last_op = op
	_kw_color_map.clear()
	var all_words: Array[String] = []
	for rule in KEYWORD_COLOR_RULES:
		var col := str(rule["color"])
		for w in rule["words"]:
			var sw := str(w)
			var lw := sw.to_lower()
			if not _kw_color_map.has(lw):
				_kw_color_map[lw] = col
				all_words.append(sw)
	if ag != "" and not _kw_color_map.has(ag.to_lower()):
		_kw_color_map[ag.to_lower()] = "#38e8ff"
		all_words.append(ag)
	if op != "" and not _kw_color_map.has(op.to_lower()):
		_kw_color_map[op.to_lower()] = "#ffd700"
		all_words.append(op)
	all_words.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var escaped: Array[String] = []
	for w in all_words:
		escaped.append(_escape_regex(w))
	_kw_regex = RegEx.new()
	var pattern := "(?i)(?<![A-Za-z0-9_])(" + "|".join(escaped) + ")(?![A-Za-z0-9_])"
	_kw_regex.compile(pattern)
	if _kw_tag_regex == null:
		_kw_tag_regex = RegEx.new()
		_kw_tag_regex.compile("\\[[^\\]]+\\]")

func _escape_regex(s: String) -> String:
	var out := ""
	for i in range(s.length()):
		var ch := s[i]
		if ch in ["\\", ".", "+", "*", "?", "^", "$", "(", ")", "[", "]", "{", "}", "|"]:
			out += "\\" + ch
		else:
			out += ch
	return out

func _highlight_plain_segment(seg: String) -> String:
	if seg.is_empty() or _kw_regex == null:
		return seg
	var matches := _kw_regex.search_all(seg)
	if matches.is_empty():
		return seg
	var out := ""
	var cursor := 0
	for m in matches:
		var st := m.get_start()
		var en := m.get_end()
		if st < cursor:
			continue
		out += seg.substr(cursor, st - cursor)
		var matched := m.get_string()
		var col := str(_kw_color_map.get(matched.to_lower(), ""))
		if col != "":
			out += "[color=%s]%s[/color]" % [col, matched]
		else:
			out += matched
		cursor = en
	out += seg.substr(cursor)
	return out

func highlight_keywords(text: String) -> String:
	if text.is_empty():
		return text
	_ensure_keyword_regex()
	if _kw_tag_regex == null:
		return _highlight_plain_segment(text)
	var tag_matches := _kw_tag_regex.search_all(text)
	if tag_matches.is_empty():
		return _highlight_plain_segment(text)
	var out := ""
	var cursor := 0
	var color_depth := 0
	for m in tag_matches:
		var st := m.get_start()
		var en := m.get_end()
		var plain := text.substr(cursor, st - cursor)
		out += _highlight_plain_segment(plain) if color_depth <= 0 else plain
		var tag := m.get_string()
		var low := tag.to_lower()
		if low.begins_with("[color="):
			color_depth += 1
		elif low == "[/color]":
			color_depth = maxi(0, color_depth - 1)
		out += tag
		cursor = en
	var tail := text.substr(cursor)
	out += _highlight_plain_segment(tail) if color_depth <= 0 else tail
	return out

func play(dialogue_id: String, on_finished: Callable = Callable()) -> bool:
	var lines := get_lines(dialogue_id)
	if lines.is_empty():
		push_warning("DialogueManager: Unknown or empty dialogue '%s'" % dialogue_id)
		return false
	return play_lines(dialogue_id, lines, on_finished)

func play_lines(seq_id: String, lines: Array, on_finished: Callable = Callable()) -> bool:
	if _story_view == null or not is_instance_valid(_story_view):
		push_warning("DialogueManager: StoryDialogue view not registered.")
		return false
	if on_finished.is_valid():
		_pending_callbacks[seq_id] = on_finished
	dialogue_started.emit(seq_id)
	_story_view.play_sequence(seq_id, lines)
	return true

func play_chapter(chapter_id: int) -> bool:
	if _story_view == null or not is_instance_valid(_story_view):
		return false
	dialogue_started.emit("chapter_%d" % chapter_id)
	_story_view.play_chapter(chapter_id)
	return true

func is_playing() -> bool:
	return _story_view != null and is_instance_valid(_story_view) and _story_view.visible

func close() -> void:
	if is_playing() and _story_view.has_method("close"):
		_story_view.close()

func _on_sequence_completed(seq_id: String) -> void:
	if _pending_callbacks.has(seq_id):
		var cb: Callable = _pending_callbacks[seq_id]
		_pending_callbacks.erase(seq_id)
		if cb.is_valid():
			cb.call()
	dialogue_finished.emit(seq_id)
