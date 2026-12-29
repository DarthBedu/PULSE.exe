extends RefCounted
class_name QuestDialogueDB

## Grounded post-2037 dialogue lines for side quests (offer / progress / turn_in).
## Reward stats, Clearance Points, and UI tips live in "reward_hint" / "system_note" footers,
## never spoken aloud by NPCs.

const LINES: Dictionary = {
	"handler_clearance_exam": {
		"offer": [
			{"who": "HANDLER", "face": "neutral", "text": "If you want to walk past the North Gate, I need to see how you hold a line when the signal gets messy."},
			{"who": "HANDLER", "face": "neutral", "text": "Take three clean sweeps on the Tensor Grid or the daily patrol queue, then drop back by my desk."},
			{"who": "AGENT", "face": "smug", "by_agent": {
				"irene": "Three rounds? Good warm-up.",
				"sera": "A reasonable check. We'll keep it tidy.",
				"rook": "Fair enough. We'll earn the stamp.",
				"default": "We'll handle it."
			}}
		],
		"progress": [
			{"who": "HANDLER", "face": "neutral", "text": "Still short on those three sweeps. No rush — just don't walk up to the Firewall rusty."}
		],
		"turn_in": [
			{"who": "HANDLER", "face": "happy", "text": "Clean logs across all three. You two move like you've been doing this longer than a week. Stamp's approved."}
		]
	},
	"kairo_lost_shipment": {
		"offer": [
			{"who": "KAIRO", "face": "worried", "text": "West lift jumped its brake an hour ago — three sealed crates bounced straight down into the B1 Undercroft."},
			{"who": "KAIRO", "face": "neutral", "text": "Down there the coolant drips right through cardboard. If you pull those crates up dry, I'll shave your tab down for good."}
		],
		"progress": [
			{"who": "KAIRO", "face": "neutral", "text": "All three are somewhere along the B1 sump and spine. Mind the patrol bots while you're hauling."}
		],
		"turn_in": [
			{"who": "KAIRO", "face": "happy", "text": "Dry seals, every single one. Honestly didn't think I'd see this batch again — I owe you a real favor, {OPERATOR}."},
			{"who": "AGENT", "face": "smug", "by_agent": {
				"irene": "Just keep the heavy crates strapped next time.",
				"sera": "Intact stock and a steady discount. Hard to argue with that.",
				"rook": "Happy to help keep Market Street supplied.",
				"default": "Glad they held up."
			}}
		]
	},
	"pixel_ran_away": {
		"offer": [
			{"who": "NORI", "face": "worried", "text": "My little companion program, Pixel, slipped right past my ankles when the west hatch clicked open."},
			{"who": "NORI", "face": "sad", "text": "It hates dark vents. If you're heading down to B1, could you coax it back up to the plaza?"}
		],
		"progress": [
			{"who": "NORI", "face": "worried", "text": "Pixel always hugs cool pipes when it's scared. Probably tucked away in the west sump."}
		],
		"turn_in": [
			{"who": "NORI", "face": "happy", "text": "There you are, you stubborn little beep... Thank you for bringing it home, {AGENT}. East Park feels right again."}
		]
	},
	"byte_big_combo": {
		"offer": [
			{"who": "BYTE", "face": "neutral", "text": "I keep hearing rumors from older Operators about chaining three matched Prompts so tight they fuse mid-turn."},
			{"who": "BYTE", "face": "happy", "text": "Never seen a Program Advance pull off clean outside old clips. Pull one off in a live fight and tell me if the floor really shakes?"}
		],
		"progress": [
			{"who": "BYTE", "face": "neutral", "text": "Still trying to line up a triple-match? Take your time — I'll be listening near the fountain."}
		],
		"turn_in": [
			{"who": "BYTE", "face": "happy", "text": "Wait, you actually pulled one off? No wonder the grid lights flickered up here. Alright, color me convinced."}
		]
	},
	"mika_scoop": {
		"offer": [
			{"who": "MIKA", "face": "neutral", "text": "City desk pinned another glossy 'all relays nominal' flyer over the board this morning. Meanwhile, four plaza conduits have been stuttering since dusk."},
			{"who": "MIKA", "face": "happy", "text": "Scan all four readings for me so I can run something honest on the Newsboard?"}
		],
		"progress": [
			{"who": "MIKA", "face": "neutral", "text": "Four flickering conduits around the main square. Bring me the raw trace and they can't shrug it off."}
		],
		"turn_in": [
			{"who": "MIKA", "face": "happy", "text": "Real timestamps, real voltage drops. Finally something worth pinning beside the tea menu. Thanks, {AGENT}."}
		]
	},
	"tea_for_ren": {
		"offer": [
			{"who": "REN", "face": "neutral", "text": "Been walking this stone since before the lamps warmed up. My legs are fine — just don't feel like climbing the 2F steps right now."},
			{"who": "REN", "face": "happy", "text": "If you're headed past Byte & Brew anyway, could you snag me a cup of Data Tea?"}
		],
		"progress": [
			{"who": "REN", "face": "neutral", "text": "Byte & Brew's right at the top of the east stairs on 2F."}
		],
		"turn_in": [
			{"who": "REN", "face": "happy", "text": "Still steaming too. You've got good timing, {AGENT} — I'll share a proper stash for the walk."}
		]
	},
	"drone_down": {
		"offer": [
			{"who": "SENTINEL", "face": "neutral", "text": "Two patrol units on the east trench stopped answering morning pings. Their lenses are burning amber — Old Net bleed got inside their loop."},
			{"who": "SENTINEL", "face": "neutral", "text": "Clear them out before one wanders onto the main arrival deck."}
		],
		"progress": [
			{"who": "SENTINEL", "face": "neutral", "text": "Hijacked units are still pacing the east trench. Watch the scorched plates."}
		],
		"turn_in": [
			{"who": "SENTINEL", "face": "neutral", "text": "Quiet again along the rail. Good work, {AGENT}. Wish the Guild desk was half as quick as you two."}
		]
	},
	"iris_echo_fragments": {
		"offer": [
			{"who": "IRIS", "face": "think", "text": "When we scanned that pulse from the Quarantine Gate, it cracked into three drifting shards — one settled on 2F, one at the Firewall, and one deep in Archive 01."},
			{"who": "IRIS", "face": "neutral", "text": "If we piece them together, maybe we'll finally see who keeps calling across the wall."}
		],
		"progress": [
			{"who": "IRIS", "face": "neutral", "text": "Still tracing the shards on 2F Terrace, the Firewall, and B1 inside Archive 01."}
		],
		"turn_in": [
			{"who": "IRIS", "face": "surprised", "text": "Wait... it's not a distress call. It's an old unsent reminder signed 'L.' — somebody left a note waiting out there for nine years."},
			{"who": "AGENT", "face": "think", "by_agent": {
				"irene": "Nine years... whoever 'L.' is, they weren't expecting silence back.",
				"sera": "Kept intact long past standard archive decay. Intentional preservation.",
				"rook": "Let's keep digging. Somebody deserves an answer.",
				"default": "We'll figure out what 'L.' meant."
			}}
		]
	},
	"hex_calibration_run": {
		"offer": [
			{"who": "HEX", "face": "neutral", "text": "Tuner's rattling like a loose fan blade. Lost two spare Overclock Coils during last week's sweep — one down in B1, one by the Firewall trench."},
			{"who": "HEX", "face": "neutral", "text": "Grab 'em if you're already wading through the dust. I'll trade you something heavier than store stock."}
		],
		"progress": [
			{"who": "HEX", "face": "neutral", "text": "Check the B1 central spine and the Firewall's east trench. Look for dull copper." }
		],
		"turn_in": [
			{"who": "HEX", "face": "happy", "text": "Hums steady now — not a single wobble. Good eyes down there, kid."}
		]
	},
	"prisma_palette_hunt": {
		"offer": [
			{"who": "PRISMA", "face": "neutral", "text": "Everyone thinks dusk is just one color. It's cedar bounce off the 2F balcony, cold slate from B1 East, and ash-copper out on the Firewall."},
			{"who": "PRISMA", "face": "happy", "text": "Could you pull three light readings from those corners? I want the next street awning line to feel like this town actually breathes."}
		],
		"progress": [
			{"who": "PRISMA", "face": "neutral", "text": "2F Terrace, B1 East Vault, and the Firewall west trench. Take a breath when you catch each one."}
		],
		"turn_in": [
			{"who": "PRISMA", "face": "happy", "text": "Oh — look how warm that amber turns against the slate. That's the real color of Net 2.0, not some sterile white wall. Thank you."}
		]
	},
	"barista_midnight_blend": {
		"offer": [
			{"who": "BARISTA", "face": "neutral", "text": "Trying to steep a cooler evening blend for the late shifts, except my last tin of Mint Spice rolled down toward the B1 cooling sump."},
			{"who": "BARISTA", "face": "happy", "text": "At least it'll stay cold down there. Mind fishing it out on your next run?"}
		],
		"progress": [
			{"who": "BARISTA", "face": "neutral", "text": "B1 West Cooling Sump — near the damp trench."}
		],
		"turn_in": [
			{"who": "BARISTA", "face": "happy", "text": "Still frosted right to the lid. First mug of Midnight Mint is always on the house when you climb up."}
		]
	},
	"pop_arcade_challenge": {
		"offer": [
			{"who": "POP", "face": "happy", "text": "East Square's been dead all afternoon. I corralled a sleepy Snoozle pack next to the arcade stall for an exhibition round."},
			{"who": "POP", "face": "happy", "text": "Give folks a show so they remember this corner's still lit?"}
		],
		"progress": [
			{"who": "POP", "face": "neutral", "text": "Snoozle pack's right beside the arcade awning whenever you're up for a round."}
		],
		"turn_in": [
			{"who": "POP", "face": "happy", "text": "Ha! Half the plaza actually stopped to watch that finish. Square feels alive again — here, take the prize box."}
		]
	},
	"archivist_overdue_bookmarks": {
		"offer": [
			{"who": "ARCHIVIST", "face": "worried", "text": "Forgive an old man's forgetfulness, {AGENT}. While cataloguing the 2037 family ledgers, I slipped three cloth index markers out of place down in B1 and B2."},
			{"who": "ARCHIVIST", "face": "neutral", "text": "Without them, I lose track of which household backups still have intact voices. Would you bring them back gently?"}
		],
		"progress": [
			{"who": "ARCHIVIST", "face": "neutral", "text": "Three markers — tucked between the shelves on B1 and down by B2's lower floor."}
		],
		"turn_in": [
			{"who": "ARCHIVIST", "face": "happy", "text": "All three unfrayed. Little things like these are how people's mornings stay remembered instead of turning to static. Thank you, truly."}
		]
	},
	"handler_wanted_hunt": {
		"offer": [
			{"who": "HANDLER", "face": "neutral", "text": "Noise readings climbed across all three edges overnight — B1, the Firewall, and Archive 01."},
			{
				"who": "HANDLER",
				"face": "neutral",
				"text": "Clear one active pack in each district so I can sign off the perimeter log before sunrise.",
				"system_note": "TIP: Repeatable patrol contracts are listed under QUESTS → BOUNTIES."
			}
		],
		"progress": [
			{"who": "HANDLER", "face": "neutral", "text": "One sweep each in B1, the Firewall, and Archive 01. Report back when the lines look clean."}
		],
		"turn_in": [
			{"who": "HANDLER", "face": "happy", "text": "Three quiet districts on one shift. You two carry half this sector on your shoulders — go grab a cup of tea upstairs."}
		]
	},
	"iris_plaza_hangout": {
		"offer": [
			{
				"who": "IRIS",
				"face": "neutral",
				"text": "Before we step back into the Deep Index, can we take ten quiet minutes? Walk past the fountain, the 2F balcony, and the north overlook with me.",
				"choices": [
					{"label": "Sure. We could use a breather.", "reply": [
						{"who": "IRIS", "face": "happy", "text": "Good. Even {AGENT} shouldn't stare at hazard tiles all week without seeing the dusk lamps."}
					]},
					{"label": "Just a quick lap.", "reply": [
						{"who": "IRIS", "face": "neutral", "text": "A quick lap's plenty. Sometimes remembering what we're keeping calm matters as much as the fight."}
					]}
				]
			}
		],
		"progress": [
			{"who": "IRIS", "face": "neutral", "text": "Just the amphitheater fountain, the 2F terrace rail, and the north overlook whenever you're ready."}
		],
		"turn_in": [
			{"who": "IRIS", "face": "happy", "text": "Thanks for humoring me, {OPERATOR}. Strange how peaceful a walled-off town can feel when the lanterns stay steady. Whenever you're ready, we'll face the Deep Index together."}
		]
	}
}

static func get_lines(qid: String, phase: String) -> Array:
	var q: Dictionary = LINES.get(qid, {})
	var arr = q.get(phase, [])
	return arr.duplicate(true) if arr is Array else []
