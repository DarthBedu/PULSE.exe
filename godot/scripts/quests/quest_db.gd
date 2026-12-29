extends RefCounted
class_name QuestDB

## Pure static side-quest definitions. No state or logic lives here.
## Chapter 2 features 15 lighthearted, overworld-focused NPC quests so players
## explore every district naturally on their way to Agent Level 10.

const QUESTS: Dictionary = {
	"handler_clearance_exam": {
		"id": "handler_clearance_exam",
		"title": "Handler's Clearance Exam",
		"giver": "handler",
		"chapter": 2,
		"requires": {"ch1_done": true},
		"objectives": [
			{"type": "battle", "target": "any", "count": 3, "zone": "", "text": "Win 3 Tensor Grid or Patrol battles"}
		],
		"rewards": {"tokens": 90, "exp": 280, "prompts": {}, "cp": 2, "flags": []},
		"log": "Passed Handler's warm-up exam with 3 clean battle wins and earned your first Firewall Clearance stamp."
	},
	"kairo_lost_shipment": {
		"id": "kairo_lost_shipment",
		"title": "Kairo's Lost Shipment",
		"giver": "kairo",
		"chapter": 2,
		"requires": {"ch1_done": true},
		"objectives": [
			{"type": "collect", "target": "kairo_crate", "count": 3, "zone": "net_b1_undercroft", "text": "Recover 3 crates in B1 Undercroft"},
			{"type": "deliver", "target": "kairo", "count": 1, "zone": "net_2_0_home", "text": "Return the crates to Kairo (1F)"}
		],
		"rewards": {"tokens": 130, "exp": 340, "prompts": {"Breaker": 1}, "cp": 2, "flags": ["kairo_discount"]},
		"log": "Fished all three of Kairo's runaway Prompt crates out of B1 Undercroft and unlocked a 10% Prompt Mart discount."
	},
	"pixel_ran_away": {
		"id": "pixel_ran_away",
		"title": "Pixel Ran Away",
		"giver": "nori",
		"chapter": 2,
		"requires": {"ch1_done": true},
		"objectives": [
			{"type": "collect", "target": "pixel_pet", "count": 1, "zone": "net_b1_undercroft", "text": "Find Pixel in B1 Undercroft"},
			{"type": "deliver", "target": "nori", "count": 1, "zone": "net_2_0_home", "text": "Report back to Nori (1F)"}
		],
		"rewards": {"tokens": 95, "exp": 260, "prompts": {}, "cp": 1, "flags": ["pixel_rescued"]},
		"log": "Tracked down Nori's mischievous pet program Pixel in B1 Cooling Sump. Pixel now hops happily around East Park!"
	},
	"byte_big_combo": {
		"id": "byte_big_combo",
		"title": "Byte's Big Combo",
		"giver": "byte",
		"chapter": 2,
		"requires": {"ch1_done": true},
		"objectives": [
			{"type": "pa", "target": "any", "count": 1, "zone": "", "text": "Trigger any Program Advance in battle"}
		],
		"rewards": {"tokens": 100, "exp": 260, "prompts": {"Cannon": 2}, "cp": 1, "flags": []},
		"log": "Pulled off a flashy Program Advance combo to impress Byte on the central plaza."
	},
	"mika_scoop": {
		"id": "mika_scoop",
		"title": "Mika's Scoop",
		"giver": "mika",
		"chapter": 2,
		"requires": {"ch1_done": true},
		"objectives": [
			{"type": "scan", "target": "glitch_node", "count": 4, "zone": "net_2_0_home", "text": "Scan 4 glitching lamps/conduits"}
		],
		"rewards": {"tokens": 115, "exp": 300, "prompts": {}, "cp": 2, "flags": ["mika_scoop_done"]},
		"log": "Helped Mika scan 4 flickering plaza conduits for the top story on the Town Newsboard."
	},
	"tea_for_ren": {
		"id": "tea_for_ren",
		"title": "Tea for Ren",
		"giver": "ren",
		"chapter": 2,
		"requires": {"ch1_done": true},
		"objectives": [
			{"type": "collect", "target": "data_tea", "count": 1, "zone": "net_2_0_home", "text": "Pick up Data Tea at 2F Cafe"},
			{"type": "deliver", "target": "ren", "count": 1, "zone": "net_2_0_home", "text": "Deliver Data Tea to Ren (1F)"}
		],
		"rewards": {"tokens": 80, "exp": 240, "prompts": {"Heal": 1}, "cp": 1, "flags": []},
		"log": "Delivered a fresh cup of Byte & Brew Data Tea down to Ren after his long plaza walk."
	},
	"drone_down": {
		"id": "drone_down",
		"title": "Drone Down",
		"giver": "sentinel",
		"chapter": 2,
		"requires": {"subchapter": [2, 2]},
		"objectives": [
			{"type": "battle", "target": "q_drone_down_battle", "count": 1, "zone": "quarantine_firewall", "text": "Purge corrupted drones at Quarantine Firewall"}
		],
		"rewards": {"tokens": 135, "exp": 340, "prompts": {"Barrier": 1}, "cp": 2, "flags": []},
		"log": "Cleared the hijacked drone squad in Quarantine Firewall's east trench for Sentinel."
	},
	"iris_echo_fragments": {
		"id": "iris_echo_fragments",
		"title": "IRIS's Echo Fragments",
		"giver": "iris",
		"chapter": 2,
		"requires": {"subchapter": [2, 2]},
		"objectives": [
			{"type": "collect", "target": "echo_frag_home", "count": 1, "zone": "net_2_0_home", "text": "Collect Echo Fragment on 2F Uplink Terrace"},
			{"type": "collect", "target": "echo_frag_gate", "count": 1, "zone": "quarantine_firewall", "text": "Collect Echo Fragment at Quarantine Firewall"},
			{"type": "collect", "target": "echo_frag_archive", "count": 1, "zone": "old_net_archive", "text": "Collect Echo Fragment in Archive 01 (B1)"}
		],
		"rewards": {"tokens": 155, "exp": 360, "prompts": {"Recall": 1}, "cp": 1, "scrap": "s03", "flags": ["echo_fragments_complete"]},
		"log": "Gathered all three stray Echo Fragments across Net 2.0, the Firewall, and Archive 01 for IRIS."
	},
	"hex_calibration_run": {
		"id": "hex_calibration_run",
		"title": "Hex's Overclock Coils",
		"giver": "hex",
		"chapter": 2,
		"requires": {"subchapter": [2, 2]},
		"objectives": [
			{"type": "collect", "target": "hex_coil", "count": 2, "zone": "", "text": "Recover 2 Overclock Coils (B1 & Firewall)"},
			{"type": "deliver", "target": "hex", "count": 1, "zone": "net_2_0_home", "text": "Bring the coils back to Hex (1F Mod Forge)"}
		],
		"rewards": {"tokens": 110, "exp": 320, "prompts": {"Breaker": 1}, "cp": 1, "flags": []},
		"log": "Brought Hex two spare Overclock Coils from B1 and Quarantine so his Mod Forge tuner stopped buzzing."
	},
	"prisma_palette_hunt": {
		"id": "prisma_palette_hunt",
		"title": "Prisma's Dusk Palette",
		"giver": "prisma",
		"chapter": 2,
		"requires": {"subchapter": [2, 2]},
		"objectives": [
			{"type": "scan", "target": "prisma_swatch", "count": 3, "zone": "", "text": "Scan 3 color swatches (2F, B1 East, Firewall)"},
			{"type": "deliver", "target": "prisma", "count": 1, "zone": "net_2_0_home", "text": "Show the swatches to Prisma (1F Boutique)"}
		],
		"rewards": {"tokens": 120, "exp": 340, "prompts": {}, "cp": 1, "flags": []},
		"log": "Captured 3 glowing dusk color swatches from across town for Prisma's next Boutique collection."
	},
	"barista_midnight_blend": {
		"id": "barista_midnight_blend",
		"title": "Barista's Chilled Blend",
		"giver": "barista",
		"chapter": 2,
		"requires": {"subchapter": [2, 2]},
		"objectives": [
			{"type": "collect", "target": "mint_spice", "count": 1, "zone": "net_b1_undercroft", "text": "Find Chilled Mint Spice in B1 West Sump"},
			{"type": "deliver", "target": "barista", "count": 1, "zone": "net_2_0_home", "text": "Deliver Mint Spice to Barista (2F Cafe)"}
		],
		"rewards": {"tokens": 100, "exp": 300, "prompts": {"Heal": 2}, "cp": 1, "flags": []},
		"log": "Picked up a chilled tin of Mint Spice from B1's cooling bay—Barista brewed a fresh test batch on the house!"
	},
	"pop_arcade_challenge": {
		"id": "pop_arcade_challenge",
		"title": "Pop's Arcade Exhibition",
		"giver": "pop",
		"chapter": 2,
		"requires": {"subchapter": [2, 2]},
		"objectives": [
			{"type": "battle", "target": "q_pop_arcade_battle", "count": 1, "zone": "net_2_0_home", "text": "Win Pop's Snoozle Exhibition beside the Arcade"},
			{"type": "deliver", "target": "pop", "count": 1, "zone": "net_2_0_home", "text": "High-five Pop (1F PixelPop Arcade)"}
		],
		"rewards": {"tokens": 130, "exp": 380, "prompts": {"Spread": 1}, "cp": 1, "flags": []},
		"log": "Beat Pop's goofy Snoozle exhibition pack in front of PixelPop Arcade and earned bragging rights."
	},
	"archivist_overdue_bookmarks": {
		"id": "archivist_overdue_bookmarks",
		"title": "Overdue Bookmarks",
		"giver": "archivist",
		"chapter": 2,
		"requires": {"subchapter": [2, 4]},
		"objectives": [
			{"type": "collect", "target": "archivist_bookmark", "count": 3, "zone": "old_net_archive", "text": "Find 3 misplaced novelty bookmarks in Archive B1/B2"},
			{"type": "deliver", "target": "archivist", "count": 1, "zone": "old_net_archive", "text": "Return bookmarks to Archivist (1F Lobby)"}
		],
		"rewards": {"tokens": 140, "exp": 420, "prompts": {"Lantern": 1}, "cp": 1, "flags": []},
		"log": "Collected Archivist's missing cat-shaped, star-shaped, and neon-tassel novelty bookmarks from the lower stacks."
	},
	"handler_wanted_hunt": {
		"id": "handler_wanted_hunt",
		"title": "Field Patrol Tour",
		"giver": "handler",
		"chapter": 2,
		"requires": {"clearance": 1},
		"objectives": [
			{"type": "zone_battle", "target": "net_b1_undercroft", "count": 1, "zone": "net_b1_undercroft", "text": "Defeat 1 virus pack in B1 Undercroft"},
			{"type": "zone_battle", "target": "quarantine_firewall", "count": 1, "zone": "quarantine_firewall", "text": "Defeat 1 virus pack in Quarantine Firewall"},
			{"type": "zone_battle", "target": "old_net_archive", "count": 1, "zone": "old_net_archive", "text": "Defeat 1 virus pack in Old Net Archive"}
		],
		"rewards": {"tokens": 180, "exp": 520, "prompts": {"Barrier": 2}, "cp": 2, "flags": []},
		"log": "Completed Handler's cross-district patrol sweep across B1 Undercroft, Quarantine Firewall, and Old Net Archive."
	},
	"iris_plaza_hangout": {
		"id": "iris_plaza_hangout",
		"title": "Break Time With IRIS",
		"giver": "iris",
		"chapter": 2,
		"requires": {"level": 8},
		"objectives": [
			{"type": "scan", "target": "iris_hangout", "count": 3, "zone": "net_2_0_home", "text": "Check 3 scenic hangout spots in Net 2.0"},
			{"type": "deliver", "target": "iris", "count": 1, "zone": "net_2_0_home", "text": "Chat with IRIS (1F Plaza)"}
		],
		"rewards": {"tokens": 150, "exp": 400, "prompts": {"Heal": 1, "Recall": 1}, "cp": 0, "flags": []},
		"log": "Took a quiet breather visiting the Crystal Fountain, 2F Cafe balcony, and North Gate overlook with IRIS before the Warden fight."
	}
}

static func get_quest(qid: String) -> Dictionary:
	return (QUESTS.get(qid, {}) as Dictionary).duplicate(true)

static func get_all_ids() -> Array[String]:
	var out: Array[String] = []
	for k in QUESTS.keys():
		out.append(str(k))
	return out
