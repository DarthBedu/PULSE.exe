# Master Plan: Chapter 2 — Beyond the Firewall (10 Subchapters)

Written: 2026-12-26.
Status: **Phase 1, Phase 2 (Ch 2.1–2.5), MOD System v1, Noir assets, Persona-style Dialogue Box, Undernet virus variants, P0/P1/P2/Ult passes, and Ch 2.1–2.5 live signposting COMPLETE & VERIFIED.** Remaining open/parked items: Subchapters **2.6–2.10** story draft, Noir's *"The Unmerged Sector"* subquest, MODs v2 (Tradeoff MODs & Mod Shards), and Android APK/OTA release build.

---

## 1. Level Cap & Progression Gates

From `StoryManager.CHAPTER_LEVEL_CAPS` (`godot/scripts/core/story_manager.gd`) & `office/PLAN-GODOT.md` §12:
- **Chapter 1 Cap:** Lv 5
- **Chapter 2 Cap:** Lv 10 *(overflow EXP converts to `+1 Tk` per `10 EXP`)*
- **Firewall Clearance Gates:** Lv 1 (`3 CP`), Lv 2 (`7 CP`)
- **Agent RAM Budget (MODs):** `Max RAM = 48 + (Agent Level × 16) KB` (Lv 5 = `128 KB`, Lv 10 = `208 KB`)

---

## 2. Chapter 2 — 10-Subchapter Breakdown

| Sub | Title | Req / Gate | Zone / Node | Type | Summary & Story Beat |
|---|---|---|---|---|---|
| **2.1** | Net 2.0 Plaza Tour | — | `net_2_0_home` | `net_zone` | Complete IRIS's guided plaza tour. At the end, IRIS tells you to head to the **Quarantine Firewall** and meet **Sentinel**, the NPC managing the Firewall. |
| **2.2** | No Man's Land (DMZ) | — | `quarantine_firewall` → new `net_dmz` | `net_zone` + 3 battles | Meet **Sentinel**: explains Firewall duties and reveals the **Rogue AI** (that brought down the Old Net) has suddenly ramped up attacks. Impossible since the Old Net link is physically severed — someone in the real world must have re-established a bridge with *multiple access points*. Enter **No Man's Land (`net_dmz`)**, connected to the Old Net, where **Guard NPCs** visibly battle viruses on the perimeter. **Clear 3 enemy packs.** During the **3rd battle**, a **robed black silhouette (Lacuna)** watches from outside the arena. On victory, **lock controls** in-arena → silhouette pops into the **center grid** → Agent yells *"Who's there?!"* → Lacuna replies *"..."* → vanishes. Post-battle debrief with Agent (*"Who was that?"* → *"I don't know… better ask IRIS about it."*), then **auto-teleport back to Net 2.0 Home Base** (player keeps control). |
| **2.3** | Report to IRIS & Mod Forge | Equip ≥ 1 MOD + Upgrade ≥ 1 MOD + Claim `Undernet Pass` | `net_2_0_home` | `net_zone` + tutorial | Walk over to **IRIS** → she calls out asking how Quarantine went → **slow fade-to-black → pause → fade back in**. IRIS is rattled/baffled: every battle runs inside her isolated Battle Simulation sandbox, so nothing should be able to port in from outside. Before letting you leave, she directs you to **Hex's Mod Forge** (**highlight tutorial** unlocking MODs & `AGENT > MODS`). Once the player **equips a MOD, upgrades a MOD, and claims the free `Undernet Pass`**, IRIS reveals **Noir** — her trusted male agent scouring the **Undernet** for shady intel and threats — and asks you to check with him about the sandbox intruder. |
| **2.4** | Into the Undernet | `Undernet Pass` (`0 KB`) | `net_2_0_home` portal → new `net_undernet_alley` | `net_zone` | Enter the **Undernet Alley** (a separate Node sharing the Net 2.0 district, styled as a shadowy criminal alley infested with **stronger rebalanced virus variants** — tough without MODs installed). Brief dialogue with **Noir**: he hasn't heard anything about a sandbox breach and calls it a massive threat (could jeopardize thousands of agents mid-battle). Hints this new entity may be behind the rampant Firewall attacks. Asks you to **set up a meetup with IRIS & Sentinel** at his place while he heads to the **Old Net** to retrieve intel. |
| **2.5** | The Meetup | — | `net_undernet_alley` / `net_dmz` / `net_2_0_home` | `net_zone` (dual tasks) | Go to gather **IRIS & Sentinel** for the briefing at Noir's place — both are occupied by the escalating surge. **Sentinel's task:** cleanse **No Man's Land (DMZ)** by hunting **3 viruses**. **IRIS's task (non-combat):** *Evidence & Log Correlation* — visit **2–3 town NPCs** (`Kairo`, `Hex`, `Mika`) who noticed glitches/lag and bring their **physical memory logs** back to IRIS so she can triangulate the real-world access point. |
| **2.6** | Firewall Breach *(proposed)* | Clearance Lv 1 (`3 CP`) | `quarantine_firewall` | `battle` | Follow Noir's trail across the Firewall conduit; clear sentry pack (`klaxon`, `rootkit`, `blotch`). Unseals **Old Net Archive 01**. |
| **2.7** | Archive Lobby *(proposed)* | — | `old_net_archive` (1F) | `net_zone` | Enter Old Net Archive 01, meet **Archivist**, and inspect the **2037 Log Terminal**. Archivist warns the Deep Index (B2) is sealed (Relays A & B offline). |
| **2.8** | B1 Stacks: Relay A *(proposed)* | — | `old_net_archive` (B1) | `net_zone` | Clear B1 stack patrol and restore **Power Relay A**. Recover a partial log showing an external handshake ping. |
| **2.9** | B2 Deep Index: Relay B & Guards *(proposed)* | Clearance Lv 2 (`7 CP`) / Lv 9 | `old_net_archive` (B2) | `net_zone` + `battle` | Restore **Power Relay B** and defeat the automated Deep Index security sweep (`husk`, `keylogger`, `klaxon`). |
| **2.10** | Archive Warden *(proposed)* | Agent Lv 10 (Ch 2 Cap) | `old_net_archive` (B2 Core) | `battle` (Boss) | Defeat **Archive Warden (`nightjar`, `hp_mult: 1.32`, `dmg_mult: 1.15`)**. Recover real-world bridge clue (`s05` + **Lantern** Prompt). Unlocks **Chapter 3**. |

*(Note: Subchapters **2.6–2.10** can be adjusted once **Noir**'s Old Net role is finalized.)*

---

## 3. MOD System v1 *(Implemented & Verified)*

- **Files:** `godot/scripts/core/mod_db.gd`, `godot/scripts/core/mod_service.gd`, `godot/scripts/ui/components/agent_mods_panel.gd`, `godot/scripts/ui/components/net_mod_forge_modal.gd`.
- **Wired into:** `level_manager.gd`, `arena_25d.gd`, `agent_tab.gd`, `net_tab.gd`, `net_interaction_handler.gd`.
- **Rules Locked:**
  - `RAM` in `KB`: `Max RAM = 48 + (Agent Level × 16) KB`.
  - **5 Flexible Combat Slots** (`HP`, `Shield`, `Attack`, `Elements`, `Stats`) + separate **`0 KB` Access Passes** strip.
  - **Anti-abuse:** exact duplicate MOD IDs blocked; 2nd+ MOD in the same category receives **75% effectiveness (`0.75` dim multiplier)**.
  - **Fixed RAM on Upgrade:** upgrading (`Lv 1 → Lv 3`) increases stats with Tokens while keeping `ram_kb` fixed so builds never break.
  - **Hex is 100% MODs:** `mod_forge` opens `NetModForgeModal`; out of stock and `AGENT > MODS` locked before **Subchapter 2.3**.
  - **Starter v1 MODs:** `Vital Patch` (`32 KB`), `Barrier Shell` (`48 KB`), `Pulse Amp` (`48 KB`), `Strike Coil` (`32 KB`), `Disrupt Coil` (`32 KB`), `Crit Tuner` (`32 KB`), `Undernet Pass` (`0 KB`, free claim from Hex after owning ≥ 1 combat MOD).
- **Future Expansions (Deferred):**
  - **Tradeoff MODs** (strong upside + clear downside).
  - **Mod Shards** (dismantle/upgrade material for later chapters).

---

## 4. New Maps & Art Direction

Both new maps must follow `.agents/rules/net-art-rules.md` (Warm Dusk Tokyo palette, `48×48` crisp floor tiles, `filter_nearest`, zero smooth AI gradients, `#1B1E36` outlines, `64×64` right-facing `+X` `ow_chars` sprites):
1. **`net_dmz` — No Man's Land** (`godot/scripts/net/zones/net_dmz.gd`)
   - Connected from `quarantine_firewall` (links toward Old Net).
   - Quarantine rust/slate aesthetic, scorch decals, barricades, perimeter **Guard NPCs** visibly fighting background viruses (sparks + chatter).
   - **3 roaming/encounter virus packs** tracked `0/3 → 3/3` for Subchapter 2.2 (plus repeatable hunt for 2.5 if kept open).
2. **`net_undernet_alley` — Undernet Alley** (`godot/scripts/net/zones/net_undernet_alley.gd`)
   - Separate Node sharing the **Net 2.0** district, reached via portal from `net_2_0_home` (requires `Undernet Pass`).
   - Charcoal undercroft slate & moody warm-amber alley aesthetic — criminal alley where shady info & deals pass through.
   - Infested with **rebalanced harder virus variants** (`hp_mult` / `dmg_mult` tuned so fighting without MODs feels noticeably tough).
   - Hosts **Noir**'s hangout spot.

---

## 5. Cutscene Specs

### A. 2.2 Lacuna Watcher & Center-Grid Intrusion (`arena_lacuna_cameo.gd`)
- During **3rd DMZ battle**: spawn robed black silhouette (**Lacuna**) perched *outside* the 3×6 grid watching the fight.
- On victory: **lock player controls**, remain in the arena, warp silhouette onto the **center grid**.
- Dialogue: Agent yells *"Who's there?!"* → Lacuna responds *"..."* → vanishes with glitch beam.
- Exit battle → post-battle debrief (*"Who was that?"* → *"I don't know… better ask IRIS about it."*) → **teleport back to Net 2.0 Home Base**.

### B. 2.3 IRIS Fade-to-Black Report & Mod Forge Tutorial
- Player retains control in Home Base and walks to **IRIS**.
- IRIS asks how Quarantine went → **slow fade-to-black → pause → fade back in** → IRIS is rattled by the sandbox breach.
- Spotlight/highlight tutorial sends player to **Hex's Mod Forge**.
- Gate progression to **2.4** until player has: **≥ 1 MOD equipped**, **≥ 1 MOD upgraded**, and **`Undernet Pass` claimed**.

---

## 6. Deferred / On-Hold Items

### Subquest (On Hold): Noir's "The Unmerged Sector"
- **Premise:** When Net 2.0 was built and air-gapped from the Old Net, one messy block of legacy routers, forgotten accounts, and black-market data couldn't be formatted into Home Base, so it was walled off beneath Home Base as a separate Node instead of deleted.
- **Objective:** Recover **3 legacy boundary logs** for **Noir** proving the Undernet was never properly air-gapped from the Old Net — explaining why viruses bleed *only* into the Undernet area.

### Character Design (Locked): Noir
- **Name:** Noir | **Gender:** Male | **Role:** Intel NPC (Undernet Alley)
- **Color Scheme:** Noir monochrome (`#1B1E36` PULSE outline, `#141620`, `#262836`, `#383C4F`, `#535970`, `#737A91`, `#A2A9BC`, `#D8DCE6`, `#F2F4F8`).
- **Full Body:** Classic 1950s detective fedora hat, long black trenchcoat (popped collar, dark boots), face covered by a moving digital pixel/glitch censorship mosaic bar.
- **Personality:** Hard-boiled, Trans-Atlantic accent cadence, reliable, and focused.
- **Assets:** `ow_chars/noir.png` (`384×64` 6-frame idle), `ow_chars/noir_walk.png` (`256×64` 4-frame walk), `characters/noir/portrait.png` (`128×128`), `portrait_talk.png` (`128×128`), `portrait_talk_sheet.png` (`512×128` 4-frame animated censorship mosaic).

### UI Upgrade (Implemented): Persona-Style Bottom Dialogue Box
- Redesigned `godot/scripts/story/story_dialogue.gd` + scene into a **bottom-anchored dual-bust dialogue box**:
  - **NPC bust on the left**, **Agent bust on the right**.
  - **Active speaker:** enlarged + full color.
  - **Inactive speaker:** shrunk + dimmed/desaturated.
  - Retain talking, blinking, and expression animations via `CharacterManager` / `CharacterPortrait`.
  - Clean fallback for solo speakers, `???` silhouette, and `PET` system lines.

---

## 7. Implementation Roadmap

- **Phase 1 (Core Framework + Playable 2.1–2.3) — DONE:**
  1. Replaced hardcoded `6` subchapter counts with per-chapter `subs.size()` in `story_manager.gd`, `story_roadmap_view.gd`, `tensor_grid_hub.gd`, and `net_tab.gd`.
  2. Built `net_dmz` zone + registered in `net_zone_registry.gd` + perimeter Guard NPC skirmishes.
  3. Extended `arena_lacuna_cameo.gd` for the 3rd-fight watcher + post-victory center-grid intrusion.
  4. Wired `2.1` → `2.2` debrief → Home Base teleport → `2.3` IRIS fade-to-black + Mod Forge highlight gate.
- **Phase 2 (Undernet + 2.4–2.5 + Signposting) — DONE:**
  1. Finalized **Noir** design, idle/walk sprites, and censorship-mosaic talking bust.
  2. Built `net_undernet_alley` + Undernet virus variants (`hp_mult`/`dmg_mult`) added to Bestiary.
  3. Wired `2.4` Noir briefing, `2.5` dual tasks (Sentinel: 3 DMZ hunts; IRIS: Kairo/Hex/Mika memory logs), Persona-style bottom dialogue box, and live `NetStoryWayfinder` signposting.
- **Phase 3 (Open / Deferred):**
  1. Draft & tune Subchapters **2.6–2.10** *(parked until user finalizes story)*.
  2. Build Noir's *"The Unmerged Sector"* lore subquest *(on hold)*.
  3. Add MOD System v2 expansions (Tradeoff MODs & Mod Shards) *(deferred)*.
  4. Cut updated Android APK / OTA patch (`pulse_tensorgrid.apk` / `pulse_patch.pck`) once ready.
