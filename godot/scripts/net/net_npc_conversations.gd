extends RefCounted
class_name NetNpcConversations

## Grounded post-2037 cycling & story-reactive multi-beat conversations for Net overworld NPCs.
## Zero fourth-wall system jargon (no subchapter IDs, levels, CP, or FPS references).
## Mechanical hints/unlocks live strictly in "system_note" / "reward_hint" footers.

static func get_talk_sequence(npc_id: String, ctx: Dictionary) -> Array:
	var net_open: bool = bool(ctx.get("net_open", true))
	var ch2_cleared: int = int(ctx.get("ch2_cleared", 0))
	var active_sub: int = int(ctx.get("active_sub", 0))
	var mods_unlocked: bool = bool(ctx.get("mods_unlocked", false))
	var talk_idx: int = int(ctx.get("talk_idx", 0))
	var flags: Dictionary = ctx.get("flags", {}) as Dictionary

	var pool: Array = []
	match npc_id:
		"kairo":
			pool = _kairo_pool(net_open, bool(flags.get("kairo_discount", false)))
		"hex":
			pool = _hex_pool(net_open, mods_unlocked)
		"prisma":
			pool = _prisma_pool()
		"barista":
			pool = _barista_pool(bool(flags.get("barista_blend_done", false)))
		"pop":
			pool = _pop_pool(net_open)
		"handler":
			pool = _handler_pool(ch2_cleared)
		"sentinel":
			pool = _sentinel_pool(ch2_cleared, active_sub)
		"archivist":
			pool = _archivist_pool(ch2_cleared, bool(flags.get("echo_complete", false)))
		"mika":
			pool = _mika_pool(bool(flags.get("mika_scoop_done", false)))
		"nori":
			pool = _nori_pool(net_open, bool(flags.get("pixel_rescued", false)))
		"byte":
			pool = _byte_pool()
		"ren":
			pool = _ren_pool()
		"noir":
			pool = _noir_pool(ch2_cleared, active_sub)
		"iris":
			pool = _iris_pool(ch2_cleared, active_sub)
		_:
			pool = [[
				{"who": npc_id.to_upper(), "face": "neutral", "text": "Evening, {OPERATOR}. Quiet shift so far."}
			]]

	if pool.is_empty():
		return []
	var picked: Array = pool[talk_idx % pool.size()] as Array
	return picked.duplicate(true)

static func _kairo_pool(net_open: bool, has_discount: bool) -> Array:
	if not net_open:
		return [[
			{"who": "KAIRO", "face": "worried", "text": "Sorry, shutters are down until the gateway is cleared! Don't want to sell anything buggy.", "system_note": "LOCKED — Clear the PULSE gateway breach (1.6) to open Market Street."},
			{"who": "AGENT", "face": "neutral", "by_agent": {
				"irene": "Smart. Last thing we need is a bad chip mid-fight.",
				"sera": "Fair enough. We'll clear the gateway first.",
				"rook": "Understood. Keep the shutters down till we're back.",
				"default": "We'll clear the gateway and swing back."
			}}
		]]
	var pool: Array = []
	if has_discount:
		pool.append([
			{"who": "KAIRO", "face": "happy", "text": "Still grateful you hauled my crates out of B1! Your regulars' discount is always good here."},
			{"who": "AGENT", "face": "smug", "by_agent": {
				"irene": "Good deals and dry chips. Works for me.",
				"sera": "Always a pleasure doing business, Kairo.",
				"rook": "Appreciated. Good supplies keep us standing.",
				"default": "Thanks for the discount, Kairo!"
			}}
		])
	pool.append([
		{
			"who": "KAIRO", "face": "neutral", "text": "Running a shop in Home Base is cozy, even if half my stock arrives by hand-cart from B1.",
			"choices": [
				{"label": "Do you miss the big city?", "reply": [
					{"who": "KAIRO", "face": "think", "text": "Sometimes! Faster deliveries, worse coffee. At least here I know everyone who walks up to my counter."}
				]},
				{"label": "Sounds like steady work.", "reply": [
					{"who": "KAIRO", "face": "happy", "text": "Steady until a stray virus knocks my boxes off the lift! Good seeing you two out here."}
				]}
			]
		}
	])
	pool.append([
		{"who": "KAIRO", "face": "neutral", "text": "If you ever see the streetlamps flickering, pack an extra Barrier. Usually means something's stirring up north."}
	])
	return pool

static func _hex_pool(net_open: bool, mods_unlocked: bool) -> Array:
	if not net_open:
		return [[
			{"who": "HEX", "face": "neutral", "text": "Bench power's cut till your gateway clears. Not soldering live MODs onto a dirty line.", "system_note": "LOCKED — Clear the PULSE gateway breach (1.6) to unlock Hex's Mod Forge."}
		]]
	if not mods_unlocked:
		return [
			[
				{"who": "HEX", "face": "neutral", "text": "Bench is stripped dry right now—my MOD shipment's still hung up at customs. I'm not bolting half-baked salvage onto an Agent."},
				{"who": "AGENT", "face": "neutral", "by_agent": {
					"irene": "Fair enough. We'll swing back when the crates clear.",
					"sera": "Sensible policy. We'll check in once IRIS clears the order.",
					"rook": "Rather wait for sturdy parts anyway. See you then, Hex.",
					"default": "We'll check back once your shipment arrives."
				}}
			],
			[
				{"who": "HEX", "face": "neutral", "text": "Pipes down in B1 were humming louder than usual last night. Probably just old machinery, though."}
			]
		]
	return [
		[
			{
				"who": "HEX", "face": "neutral", "text": "Everyone wants flashy new MODs until a RAM bus overloads mid-fight. Simple, sturdy wiring never lets you down.",
				"choices": [
					{"label": "Keep it simple and sturdy?", "reply": [
						{"who": "HEX", "face": "happy", "text": "You bet. Respect your RAM Cap and upgrade what works—it won't quit on you when things get rough."}
					]},
					{"label": "Just keep {AGENT}'s MODs sharp.", "reply": [
						{"who": "HEX", "face": "neutral", "text": "Always do. Swing by the bench whenever you've got Tokens to tune a slot."},
						{"who": "AGENT", "face": "smug", "by_agent": {
							"irene": "Just keep my trigger crisp and we're golden.",
							"sera": "Clean calibration is all I ask.",
							"rook": "My shield's taken worse. Good having a real mechanic around.",
							"default": "Appreciate it, Hex."
						}}
					]}
				]
			}
		],
		[
			{"who": "HEX", "face": "neutral", "text": "Pipes down in B1 were humming louder than usual last night. Probably just old machinery, though."}
		]
	]

static func _prisma_pool() -> Array:
	return [
		[
			{
				"who": "PRISMA", "face": "neutral", "text": "After the cutoff, the whole town nearly got painted sterile white and slate. People stopped lingering on the street.",
				"choices": [
					{"label": "The dusk tones feel warmer.", "reply": [
						{"who": "PRISMA", "face": "happy", "text": "Right? Amber lanterns, clay brick, cedar rails. If we're living behind a wall, it should still feel like somewhere you want to come home to."}
					]},
					{"label": "Practical beats pretty.", "reply": [
						{"who": "PRISMA", "face": "think", "text": "You sound like Hex. Give it a week walking through gray corridors and even he asks for a warmer bulb."}
					]}
				]
			}
		],
		[
			{"who": "PRISMA", "face": "neutral", "text": "Stop by the rack whenever you're tired of staring at the same shell colors. Small changes keep long shifts from blurring together."}
		]
	]

static func _barista_pool(blend_done: bool) -> Array:
	var pool: Array = []
	if blend_done:
		pool.append([
			{"who": "BARISTA", "face": "happy", "text": "Still pouring the Midnight Mint batch every evening. Even Hex wandered up for a cup yesterday — didn't complain once."}
		])
	pool.append([
		{
			"who": "BARISTA", "face": "neutral", "text": "Most folks treat the 2F balcony like a shortcut past the stairs. I like it best right as the lanterns click on.",
			"choices": [
				{"label": "What's been keeping people up?", "reply": [
					{"who": "BARISTA", "face": "think", "text": "Little things. The north gate humming louder. Old rumors about Archive 01. Nobody wants to say it out loud over tea."}
				]},
				{"label": "Feels like a good place to breathe.", "reply": [
					{"who": "BARISTA", "face": "happy", "text": "That's the whole point of keeping this stall open. Take your time whenever you climb up."}
				]}
			]
		}
	])
	pool.append([
		{"who": "BARISTA", "face": "neutral", "text": "Ren tries to pretend he walks the lower plaza for exercise. Pretty sure he just waits for the evening steam vent to cool down."}
	])
	return pool

static func _pop_pool(net_open: bool) -> Array:
	if not net_open:
		return [[
			{"who": "POP", "face": "neutral", "text": "Dome's unplugged till the street line steadies. Half the prize capsules are still jammed behind the glass anyway.", "system_note": "LOCKED — Restore outbound Net link (1.6) to unlock PixelPop."}
		]]
	return [
		[
			{"who": "POP", "face": "happy", "text": "Salvaged this capsule rig out of a flooded basement rack two winters back. Repainted the awning myself so East Square wouldn't look dead."},
			{"who": "AGENT", "face": "neutral", "by_agent": {
				"irene": "Respect the hustle. At least the gears don't eat my coins.",
				"sera": "An interesting odds engine under that shell. Vintage randomness.",
				"rook": "Keeps folks smiling after patrol shifts. Worth keeping lit.",
				"default": "Gives the square some life."
			}}
		],
		[
			{"who": "POP", "face": "neutral", "text": "Sometimes the top drawer coughs out an old 2036 sticker along with the Prompt. I leave 'em taped inside the counter."}
		]
	]

static func _handler_pool(ch2_cleared: int) -> Array:
	if ch2_cleared >= 6:
		return [
			[
				{"who": "HANDLER", "face": "neutral", "text": "Archive 01's open line is already pulling extra noise across the north bridge. Don't walk in tired.", "system_note": "TIP: Patrol contracts and bounties can be claimed via QUESTS."}
			],
			[
				{"who": "HANDLER", "face": "neutral", "text": "Half my job is keeping stray Old Net debris off civic walkways. The other half is pretending the paperwork isn't growing faster than the viruses."}
			]
		]
	return [
		[
			{"who": "HANDLER", "face": "neutral", "text": "Civic plazas look calm because somebody sweeps the conduit lines before sunrise. If you want field work, the board upstairs is always open.", "system_note": "TIP: Repeatable patrol contracts are listed under QUESTS."}
		],
		[
			{"who": "HANDLER", "face": "think", "text": "Strange week. Usually stray packets wander in one by one — lately they're probing like something's measuring the walls."}
		]
	]

static func _sentinel_pool(ch2_cleared: int, active_sub: int = 0) -> Array:
	var pool: Array = []
	if active_sub in [2, 3, 4, 5] and ch2_cleared < 6:
		pool.append([
			{"who": "SENTINEL", "face": "alert", "text": "Rogue AI packets keep probing No Man's Land every time our sensors cycle. Keep your Prompts stacked and don't linger out past the barricades."}
		])
	pool.append([
		{
			"who": "SENTINEL", "face": "neutral", "text": "Stand near the north rail long enough after dusk and you hear it. Not wind — just carrier static knocking against dead cables.",
			"choices": [
				{"label": "Do you think anything's still out there?", "reply": [
					{"who": "SENTINEL", "face": "think", "text": "I think nobody cuts nine billion connections and keeps every last corner quiet. Watch your footing past this dais." if ch2_cleared >= 6 else "I think the civic board sleeps better telling itself the seal is perfect. I keep my visor on either way."}
				]},
				{"label": "Must be a quiet watch.", "reply": [
					{"who": "SENTINEL", "face": "neutral", "text": "Quiet watches are the ones that make you jump when a relay clicks. Keep moving, Operator."}
				]}
			]
		}
	])
	pool.append([
		{"who": "SENTINEL", "face": "neutral", "text": "East trench scorches are old from the last flare. West trench still smells like ozone whenever the sensors spike."}
	])
	return pool

static func _archivist_pool(ch2_cleared: int, echo_complete: bool) -> Array:
	if echo_complete:
		return [[
			{"who": "ARCHIVIST", "face": "think", "text": "You decoded that reminder signed 'L.'? I used to file millions of small notes like that — grocery lists, birthdays, half-finished apologies. Funny which ones refuse to corrupt."},
			{"who": "AGENT", "face": "neutral", "by_agent": {
				"irene": "...Kind of eerie thinking someone waited this long to send it.",
				"sera": "Selective persistence across nine years of decay. That isn't random.",
				"rook": "Even in the dark, people leave lanterns for each other.",
				"default": "Makes this place feel a lot less empty."
			}}
		]]
	return [
		[
			{
				"who": "ARCHIVIST", "face": "neutral", "text": "People call this a dead vault. I prefer to think of it as an attic nobody finished packing when the lights went out.",
				"choices": [
					{"label": "What's still down in the stacks?", "reply": [
						{"who": "ARCHIVIST", "face": "think", "text": "Personal backups, calendar alarms, faded voicemails from 2036 and '37. Nothing grand — just proof people had ordinary mornings before the cutoff."}
					]},
					{"label": "Isn't it lonely down here?", "reply": [
						{"who": "ARCHIVIST", "face": "happy", "text": "A little, since " + ("the Firewall thinned." if ch2_cleared >= 6 else "the gate sealed.") + " Good to hear footsteps that aren't mine for a change."}
					]}
				]
			}
		],
		[
			{"who": "ARCHIVIST", "face": "neutral", "text": "Mind the damp stone along the lower stairs. Moisture creeps up from the coolant trench whenever the pumps slow down."}
		]
	]

static func _mika_pool(scoop_done: bool) -> Array:
	if scoop_done:
		return [[
			{"who": "MIKA", "face": "happy", "text": "People actually read the Newsboard again after that conduit piece. Even the Guild stopped slapping generic uptime notices over it."}
		]]
	return [
		[
			{
				"who": "MIKA", "face": "neutral", "text": "Half the bulletins pinned out front are copy-pasted city boilerplate. Somebody's got to write down what the street actually feels like.",
				"choices": [
					{"label": "Seen anything unusual lately?", "reply": [
						{"who": "MIKA", "face": "think", "text": "Two plaza lamps flickered in sync right at 02:14 last night. Could be a dying relay — could be Old Net bleed shaking the grid."}
					]},
					{"label": "Keep at it.", "reply": [
						{"who": "MIKA", "face": "happy", "text": "Always. Swing by the Newsboard when you've got a minute."}
					]}
				]
			}
		],
		[
			{"who": "MIKA", "face": "neutral", "text": "If the Guild says uptime is 'nominal' one more time, I'm going to print the B1 leak logs right next to the tea menu."}
		]
	]

static func _nori_pool(net_open: bool, pixel_rescued: bool) -> Array:
	if pixel_rescued:
		return [[
			{"who": "NORI", "face": "happy", "text": "Pixel won't stop circling the park benches since you brought it back. I swear it remembers you more than me now."}
		]]
	if not net_open:
		return [[
			{"who": "NORI", "face": "worried", "text": "Shops stayed shuttered all morning after the gateway dropped. I'm keeping close to the plaza lamps until things settle."}
		]]
	return [
		[
			{"who": "NORI", "face": "neutral", "text": "They say the Quarantine Gate hasn't opened wide since '37. Funny how everyone still walks past it without looking up."}
		],
		[
			{"who": "NORI", "face": "neutral", "text": "Kairo's awning light is the only reason I bother cutting through Market Street after dark."}
		]
	]

static func _byte_pool() -> Array:
	return [
		[
			{"who": "BYTE", "face": "neutral", "text": "Ever listen to the stone right next to the amphitheater crystal? It hums one flat note — keeps the whole plaza from feeling too quiet."}
		],
		[
			{"who": "BYTE", "face": "happy", "text": "Saved half a week's errands to afford one of Hex's custom capacitors. Still waiting to see if my deck runs cooler or just smells like toast."}
		]
	]

static func _ren_pool() -> Array:
	return [
		[
			{"who": "REN", "face": "neutral", "text": "Walked three laps between the south arrival pad and the market stairs already. Good thing the dusk wind stays cool down here."}
		],
		[
			{"who": "REN", "face": "neutral", "text": "That little cedar bridge by the park always creaks right on the middle plank. Feels almost real."}
		]
	]

static func _noir_pool(ch2_cleared: int, active_sub: int = 0) -> Array:
	if active_sub == 5:
		return [
			[
				{"who": "NOIR", "face": "neutral", "text": "Clock's ticking, kid. Round up IRIS in Home Base and Sentinel up at the Firewall—I'm packing my kit for the Old Net side."}
			],
			[
				{"who": "NOIR", "face": "neutral", "text": "Don't let the street talk distract you. Bring the two brass hats together and we'll smoke out who punched a hole in that sandbox."}
			]
		]
	if ch2_cleared >= 5:
		return [
			[
				{"who": "NOIR", "face": "neutral", "text": "Word down these alleys moves faster than a short circuit. Keep your visor clean—that static from the Old Net doesn't knock polite."}
			],
			[
				{"who": "NOIR", "face": "neutral", "text": "Me? I just watch the shadows until something blinks first. Stay sharp, {AGENT}."}
			]
		]
	return [
		[
			{"who": "NOIR", "face": "neutral", "text": "Keep your head down, kid. Folks down here sell rumors like cheap coffee—warm, bitter, and half cut with dust."}
		]
	]

static func _iris_pool(ch2_cleared: int, active_sub: int = 0) -> Array:
	var pool: Array = []
	if active_sub == 2:
		pool.append([
			{"who": "IRIS", "face": "worried", "text": "Those carrier surges aren't letting up. Head north through the Quarantine Gate and check in with Sentinel when you're ready."}
		])
	elif active_sub == 4:
		pool.append([
			{"who": "IRIS", "face": "worried", "text": "{NOIR_ALIAS}'s waiting in the Undernet Alley—take the portal in the southeast corner of Home Base, and watch out for the tougher viruses down there."}
		])
	pool.append([
		{
			"who": "IRIS", "face": "neutral", "text": "Funny, isn't it? Every corner of Net 2.0 was engineered to keep people calm — warm lamps, quiet stone, clean air-gap.",
			"choices": [
				{"label": "Do you think it works?", "reply": [
					{"who": "IRIS", "face": "think", "text": "Mostly. People smile on the stairs and buy tea. Just don't ask me how long a wall holds when something on the other side learns to knock." if ch2_cleared >= 6 else "Mostly. Still, it's nice watching {AGENT} get to walk under an open sky instead of living inside a diagnostic box."}
				]},
				{"label": "Glad we're out here together.", "reply": [
					{"who": "IRIS", "face": "happy", "text": "Me too, {OPERATOR}. Whenever you're ready to push further, I'm right on the line with you."}
				]}
			]
		}
	])
	pool.append([
		{"who": "IRIS", "face": "neutral", "text": "Keep an eye on the corners around Market Street and East Park. Dropped data packets drift in on the evening sync."}
	])
	return pool
