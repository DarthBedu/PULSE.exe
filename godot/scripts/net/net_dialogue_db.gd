extends RefCounted
class_name NetDialogueDB

## Single source of truth for Net 2.0 / Old Net NPC ambient chatter
## and landmark interaction dialogues. Story cutscenes live in DialogueManager.
## Multi-beat cycling town conversations live in NetNpcConversations.

const NPC_CONV_SCRIPT: Script = preload("res://scripts/net/net_npc_conversations.gd")

static func get_npc_talk_sequence(npc_id: String, ctx: Dictionary) -> Array:
	return NPC_CONV_SCRIPT.call("get_talk_sequence", npc_id, ctx) as Array

static func get_npc_chatter(npc_key: String, net_open: bool = true, extra: Dictionary = {}) -> Array[String]:
	var lines: Array[String] = []
	var ch2_active_sub: int = int(extra.get("ch2_active_sub", 0))
	var mods_unlocked: bool = bool(extra.get("mods_unlocked", true))
	match npc_key:
		"iris_idle":
			if ch2_active_sub in [3, 4, 5]:
				lines.assign([
					"Still tracing those Firewall spikes...",
					"How did someone slip past my sandbox?",
					"Stay sharp out there."
				])
			else:
				lines.assign([
					"Lanterns just came on!",
					"Check the side alleys for hidden caches.",
					"Quiet evening in Home Base."
				])
		"kairo":
			if net_open:
				lines.assign([
					"Fresh stock just arrived!",
					"Grab an extra Barrier before heading out.",
					"Shop's open late tonight."
				])
			else:
				lines.assign([
					"Shutters are down until the gate clears.",
					"Still waiting on the all-clear."
				])
		"handler":
			lines.assign([
				"New jobs are pinned on the Quest Board.",
				"Check the board if you want extra Tokens.",
				"Keep your gear ready!"
			])
		"byte":
			lines.assign([
				"The fountain crystal sounds so peaceful.",
				"Saving up for a new part from Hex.",
				"Nice evening for a walk."
			])
		"nori":
			if net_open:
				lines.assign([
					"Market Street looks so cozy tonight.",
					"Hardly anyone goes near the North Gate.",
					"Glad Kairo's shop is back open!"
				])
			else:
				lines.assign([
					"Heard another gate alarm this morning.",
					"Staying near the plaza lights for now.",
					"Hope the shops reopen soon."
				])
		"ren":
			lines.assign([
				"Third lap around the plaza today!",
				"Nice breeze near the fountain steps.",
				"That wooden bridge always creaks."
			])
		"mika":
			lines.assign([
				"Two streetlamps blinked at the same time.",
				"Checking the Newsboard before dinner.",
				"Same boring city flyers again..."
			])
		"drone_perimeter":
			lines.assign(["ALL CLEAR", "PATROL STEADY"])
		"drone_firewall":
			lines.assign(["WATCHING GATE", "STAY ALERT"])
		"barista":
			lines.assign([
				"Kettle's hot if you climb up to 2F!",
				"Nothing beats warm tea after a fight.",
				"Love the view from this balcony."
			])
		"terrace_a":
			lines.assign([
				"So quiet up here in the evening.",
				"Don't forget to check the Quest Board!",
				"Heard B1 Undercroft has hidden loot."
			])
		"maint_bot":
			lines.assign([
				"West sump switch controls the north laser.",
				"Watch out for patrolling viruses in the east vault.",
				"The east hatch is jammed from this side."
			])
		"sentinel":
			lines.assign([
				"North wall's rattling again.",
				"Always noisy up by the Firewall."
			])
		"archivist":
			lines.assign([
				"Watch your step on the B1 stairs.",
				"Both power switches down below are still off."
			])
		"hex":
			if not net_open:
				lines.assign([
					"No power to my tools yet.",
					"Waiting for the gate to clear."
				])
			elif not mods_unlocked:
				lines.assign([
					"MOD shipment's still stuck in customs.",
					"Bench is dry until IRIS clears our order.",
					"Heard weird humming from B1 last night."
				])
			else:
				lines.assign([
					"Good wiring beats fancy menus.",
					"Bench is hot if you need a MOD.",
					"Heard weird humming from B1 last night."
				])
		"noir":
			lines.assign([
				"Keep your head down, kid.",
				"Word travels fast in these gutters—most of it rotten.",
				"Eyes open. Walls have ears down here."
			])
		"prisma":
			lines.assign([
				"Warm lights make the whole street feel alive.",
				"Drying new paint swatches out back.",
				"Gray walls are so boring, right?"
			])
		"pop":
			if net_open:
				lines.assign([
					"Capsule machine is finally working!",
					"Found a retro sticker in the prize tray.",
					"Come try your luck!"
				])
			else:
				lines.assign([
					"Arcade's unplugged until the power steadies."
				])
	return lines

static func get_landmark_dialogue(landmark_id: String, net_open: bool = true, chapter: int = 1) -> Array:
	match landmark_id:
		"kairo_offline":
			return [
				{
					"who": "KAIRO",
					"face": "worried",
					"text": "Shutters are staying down until your outbound relay clears up. I'm not putting half-corrupted stock on my counter.",
					"system_note": "LOCKED — Clear the PULSE gateway breach (1.6) to open the Prompt Mart."
				}
			]
		"mod_forge_offline":
			return [
				{
					"who": "HEX",
					"face": "neutral",
					"text": "Soldering iron's cold until we get a clean uplink. Come back when the gateway stops sparking.",
					"system_note": "LOCKED — Clear the PULSE gateway breach (1.6) to unlock Hex's Mod Forge."
				}
			]
		"chip_arcade_offline":
			return [
				{
					"who": "POP",
					"face": "neutral",
					"text": "Capsule dome's dark till the street line stops fluttering. Half the levers won't even click.",
					"system_note": "LOCKED — Clear the PULSE gateway breach (1.6) to unlock PixelPop Arcade."
				}
			]
		"task_handler":
			return [
				{
					"who": "HANDLER",
					"face": "neutral",
					"text": "Active breaches and patrol slips are posted upstairs. Ready to pull your file and route you out?",
					"system_note": "Opens the Tensor Grid Hub."
				}
			]
		"newsboard":
			if chapter <= 1 and not net_open:
				return [
					{"who": "NEWSBOARD", "face": "neutral", "no_portrait": true, "text": "[NET BULLETIN] Outbound relays remain quarantined pending gateway clearance."}
				]
			return [
				{"who": "NEWSBOARD", "face": "neutral", "no_portrait": true, "text": "[NET 2.0 BULLETIN] Local relays synced after dusk. Reminder: report flickering lamps along Market Street to the Guild Desk."},
				{"who": "AGENT", "face": "think", "by_agent": {
					"irene": "Odd wording. They're trying hard not to say 'Old Net' in print.",
					"sera": "Notice how every maintenance flyer avoids naming the North Gate.",
					"rook": "Folks prefer steady routines over staring across the wall.",
					"default": "They're keeping things quiet on the surface."
				}}
			]
		"core_fountain":
			var sync_status := "AIR-GAPPED // STEADY" if net_open else "LOCKDOWN ACTIVE"
			return [
				{
					"who": "IRIS",
					"face": "neutral",
					"text": "The basin runs cool even when the upper relays strain. Listen closely — it's one steady hum holding the whole plaza together.",
					"system_note": "NET 2.0 CORE: %s • Chapter %d" % [sync_status, chapter]
				}
			]
		"quarantine_gate":
			if not net_open:
				return [
					{
						"who": "IRIS",
						"face": "worried",
						"text": "The north lock won't budge while the outbound gateway is choked with static.",
						"system_note": "LOCKED — Clear the PULSE gateway breach (1.6) first."
					}
				]
			return [
				{"who": "IRIS", "face": "neutral", "text": "You can feel the faint carrier hum right through the stone. Whatever sits past the Firewall has been awake a long time."},
				{"who": "AGENT", "face": "think", "by_agent": {
					"irene": "Quiet on our side, loud on theirs. Doesn't sit right with me.",
					"sera": "Old shielding, steady resonance. Worth examining up close.",
					"rook": "If something pushes on this gate, we want to see it first.",
					"default": "We can head up to the Firewall whenever we're ready."
				}}
			]
		"firewall_gate":
			return [
				{"who": "IRIS", "face": "worried", "text": "Beyond this wall is the Old Net — abandoned since 2037, still full of half-erased human archives."},
				{"who": "AGENT", "face": "neutral", "by_agent": {
					"irene": "Nine years left in the dark, and the static still carries voices.",
					"sera": "Interference spikes sharply past this threshold. We'll need Clearance before crossing.",
					"rook": "Solid lock. Whoever sealed this didn't plan on opening it again.",
					"default": "Heavy interference on the other side."
				}}
			]
		"data_cafe":
			return [
				{"who": "BARISTA", "face": "happy", "text": "Evening, you two. Pull up a stool — fresh pot's steeped, and there's no rush off the terrace."}
			]
		"home_2f_terminal":
			return [
				{"who": "IRIS", "face": "neutral", "text": "Just municipal logs — lighting schedules, steam vent checks, café Wi-Fi uptime. Someone scribbled 'still hearing the north hum at 02:14' in the margin."}
			]
		"archive_terminal":
			return [
				{"who": "IRIS", "face": "think", "text": "'2037-11-04 // Archive 01 public queue: 4,182,900 unsent reminders, family photo backups, voice notes. Air-gap order issued mid-transfer.'"},
				{"who": "AGENT", "face": "neutral", "by_agent": {
					"irene": "...Four million little errands just frozen mid-sentence.",
					"sera": "Nobody even got time to finish the cutoff cleanly.",
					"rook": "And the Archivist kept the lights on down here anyway.",
					"default": "Everything stopped in the middle of an ordinary day."
				}}
			]
	return []
