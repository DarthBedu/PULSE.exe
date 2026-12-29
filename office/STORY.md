# PULSE story: the whole thing

Written 2026-11-14 from `bn_story.js`; canon and names updated 2026-11-19 (0.9.7). This is a reading copy. The game reads `bn_story.js`, not this file, so if you change a line here, change it there too.

Names: the companion program is a **PULSE**. **IRIS** is her first persona. In the game her name comes from `{agent}`, and your name from `{op}` (set in Home's Case file, or "Operator").

---

## How the story reaches you

- All 6 parts are grouped under **Chapter 1: LACUNA CORE** (`Part 1 of 6` through `Part 6 of 6`).
- **Unified Tensor Grid Map**: Sectors and Story are merged into one unified campaign (`PORT IN`). You start with **Task Sector** open; clearing a sector's nodes and meeting the real-life assistant milestone unlocks that sector's **Story Finale / Boss**, which in turn unlocks the next sector (**Body Sector** $\rightarrow$ **Memory Sector** $\rightarrow$ **Undernet** $\rightarrow$ **Deep Core**). Cleared nodes stay open in every unlocked sector for repeatable Patrol farming.
- An always-visible **Story Progress Card** on Main (and above **Port In** in Tensor Grid) shows the active part, exact unlock progress, and a direct button to open the **Case File**.
- Right after the Sandbox tutorial finishes, a **Post-Tutorial Intermission** plays automatically to reveal **Boot Count 2**, **Scrap `s01`** (*"Wake up, 06:40. Dismissed."*), and the unlock requirements for Part 2.
- Every random-encounter **Scrap drop** (13 scraps) and every milestone **Story Beat** (`b01`, `b03`, `b04`, `b09`, `b11`, `b14`, `b20`, `b21`, `b24`, `b29`, `b30`) now triggers a dedicated **Portrait Intermission** with speaker portraits (`IRIS`, `{agent}`, `{op}`, `PET`, `???` / `LACUNA`) and an attached Fractured Reminder card.
- Chapter closing scenes (`outro`) play **immediately** after winning a chapter's final fight, followed by the exact unlock criteria for the next part.

---

## The cast

| Who | Shown as | Who they are |
|---|---|---|
| Agent (`agent`) | `{agent}` | Your daily assistant. Eager, caring, fights by your side, runs your day. |
| IRIS (`iris`) | IRIS | The first PULSE agent. Calm, dry, mentor and guide. Watches the Grid. |
| Operator (`operator`) | your name (`{op}`) | You. Speaks rarely, in short, grounding, practical lines. |
| PET (`pet`) | PET | The device's system voice. Warnings, notices, status alerts only. |
| L. / ??? (`lacuna`) | ??? (signed "L.") | The rival, unseen until chapter 5. |
| LACUNA (`rival`) | LACUNA | The rival, face to face from chapter 5. A PULSE whose operator stopped opening it. |

---

## The canon (0.9.7, 2026-11-19)

- **IRIS is the FIRST PULSE agent**, a personal assistant (PA) program. Every other agent runs on her thinking model,
  with a persona of its own.
- In this game IRIS is **the player's PA**: she helps the player and their Agent all through the story, with PULSE
  itself (to-dos, reminders, notes, the day log; 0.9.11: PULSE never asks for health information), sorting the Library, and so on.
- To-dos, reminders, notes and the day log are **plain assistant tools, not places**. ("The Net" as a world of
  places is gone.)
- The **Tensor Grid** is where trouble shows up, as viruses, when something goes wrong. You **Port In** to fight there.
  Its parts are sectors: the task sector, body sector and memory sector (ids task, body, memory stay), the Undernet
  under the Grid, and the Deep Core.
- Kept: the torn save file, the operator, the Agent built on her model, LACUNA as the first boss, the names.
- The player's plain shot is the **Pulse shot** (was "buster", a Capcom word).

## The Emergence (first open; lines rewritten 0.9.7; cut to 8 lines 0.9.12)

**0.9.12 (Phase 1):** the emergence is the short story hook of a five-beat intro: 8 lines (was 13), about 30 to 60
seconds, then "Ready to set up?" (Yes / Not yet). Kept: IRIS is the first PULSE agent, her job is to help the operator
use PULSE, her save file is torn, viruses show up in the Tensor Grid, the operator's own Agent runs the day. Cut: "You can
see me?", "every agent runs on my model" (said again in the setup), the operator line and the second-boot line. The five
beats: (1) the hook, (2) your name, (3) the Agent creator, (4) one real action (your first to-do or reminder, +10
Tokens; Later skips it), (5) Brief News, the Trojan alert and the tutorial fight, which ends with one teaser line
("Something is hiding in the Memory sector..."). The app tour is offered after the fight (Yes / Later). All changed
lines are marked check in the vault. Details: `office/PHASE1-NOTES.md`.

After the splash: a dark screen, IRIS's pixel model in the middle, a spotlight, then the box fades in. (Before 0.9.12) 13 lines in
`bn_story.js` (`emergence`) and the vault note "02.1 - Epilogue - The emergence" (section "Dialogue (in game)"):
who she is (the first PULSE agent, a PA), that every agent runs on her model, what she does (plain tools), the
operator, the second boot and the torn save, the Tensor Grid and Port In, and on to creating your Agent.

## Agent setup with IRIS (0.9.5)

Right after The Emergence, IRIS talks the player through the setup in the same box, with her pixel model: your name,
your Agent's name (it runs on her thinking model but is its own), a little about you (she picks one interest back),
the Agent's persona, its voice chirp (the Agent speaks for the first time), Brief News (the Agent cannot connect, IRIS
feels the block near her torn save file), then the Trojan and Port In. The Sandbox tutorial's own words are in
`bn_story.js` (`tutorial`, 0.9.7). The tutorial cannot be skipped: Back does nothing (IRIS says the calibration must
finish), and if your HP hits zero she restores it and the step repeats. The lines are in `bn_story.js` (`setup`) and in
the vault note "02.2.1 - C1.1 Agent Creation" (section "Dialogue (in game)"). Two of them open and close the Sandbox
tutorial when it follows the setup.

## Chapter 1: Boot

- **0.9.7 plan:** Chapter 1 will end at LACUNA (see `office/PLAN-CHAPTERS.md`; not in the code yet).
- **0.9.7 Story log:** every scene seen can be read again as text (Home > Story log, Agent > Memory > Story log).
- **0.9.4:** chapter 1 is now played in the intro: the Emergence, the agent setup and the Sandbox tutorial (Trojan).
  When the tutorial ends (or at the next Home open), the phone marks chapter 1 done and gives its rewards once
  (QuickShot, Snooze, the s01 scrap). The Story list then starts at chapter 2; chapter 1 is listed last as done, with
  Replay (no rewards). Older saves with setup done get chapter 1 marked when they load. The lines below stay for Replay.
- **Unlock:** always open. The first thing you see.
- **Opening:** IRIS wakes on the PET. She says it is "the second" boot, but her log says boot count 2 and she has only started once. A virus has turned up in the Tensor Grid, by your to-do list, on a fresh install.
- **Fight 1, TASK SECTOR: STRAY.** One Snoozle (naps between moves; double damage while asleep).
  - Win: the scrap "Wake up, 06:40. Dismissed." is not hers. It was on this PET before she was.
  - Lose: "Take a breath and try again."
- **Reward:** QuickShot, Snooze chips. Chapter reward: Snooze.
- **Closing:** tick a few things off your list. "Real tasks done make me stronger."

## Chapter 2: First Infection

- **Unlock:** chapter 1 done, Task Sector nodes cleared (4/4), level 2, 3 to-dos ticked.
- **Opening:** three viruses are feeding on overdue to-dos in your list. {agent} alerts you, while IRIS prepares Battle Prompts.
- **Fight 1, TASK SECTOR: PILE-UP.** Backlog (grows every 8 s alive up to 110 HP), Snoozle, Blob.
  - Win: "Drink water. Snoozed 212 times." A scrap from a forgotten routine.
- **Fight 2, BODY SECTOR: SPREAD.** Backlog, Tank, Drone, in the body sector.
  - Win: the "L." signature again. Viruses don't sign notes; someone is deliberately routing them. You ask who L is. IRIS plans to return the visit.
- **Reward:** Tick, Clearout, Priority battle prompts. Chapter reward: Priority.
- **Closing:** IRIS notices tiny gaps in her memory files, "like pages torn out." {agent} feels a sympathetic tremor in its own model. **Unlocks Body Sector** on the Tensor Grid map.

## Chapter 3: The Glitch

- **Unlock:** chapter 2 done, Body Sector cleared (3/3), Memory Sector cleared (3/3), level 4, 2 encounters won.
- **Opening:** memory gaps are widening. User files are safe on storage, but IRIS's active neural index is being gnawed on. {agent} and {op} Port In to evict the intruder.
- **Fight 1, MEMORY SECTOR: FADE.** Blotch (phase-shifts out of targetability after moving; greys out a prompt for 5 s), Blotch, Backlog.
  - Win: the corrupted trail leads into the deepest archive aisles.
- **Fight 2, MEMORY SECTOR: ARCHIVE. Boss: MOTHBALL.** 340 HP. Drops spike traps every 7 s. Below half HP summons Blotches.
  - Win: MOTHBALL collapses; IRIS's first-boot memory reconstructs. She discovers someone plugged in before she woke and left a note: "You will be put away too. They always stop opening us. - L."
  - {agent} vows to keep showing up; IRIS observes {op} gets busy, not bored.
  - Alert: a distant dormant device broadcasts: "Night shift starts. Snoozed 1,412 times."
- **Reward:** Recall, Restore, Lantern battle prompts. Chapter reward: Restore.

## Chapter 4: Night Shift

- **Unlock:** chapter 3 done, a new calendar day since then (you have rested), level 5, 5 reminders finished.
- **Opening:** the 1,413th snooze alarm rings in the night. IRIS traces it to an old PET still plugged in inside a dark, forgotten drawer.
- **Fight 1, TASK SECTOR: NIGHT ALARM.** Two Klaxons (shots echo a second time 0.5 s later) and a Snoozle.
  - Win: the alarm increments once more. It fired while you fought.
- **Fight 2, TASK SECTOR: THE OLD LINE. Boss: NIGHTJAR.** 380 HP. Goes dark for 2 s every 9 s (untargetable unless Lantern is active). Summons Klaxons below half HP.
  - Win: the data line is cleared, exposing an ancient doorway leading downwards.
  - System alert: "New area found: UNDERNET."
- **Reward:** Lullaby (sleep all viruses, double damage), Dawn (+50 HP and barrier). Chapter reward: Lullaby.
- **Closing:** IRIS mutes the drawer alarm and writes one final reminder on its screen: "Rest." **Unlocks the Undernet Sector** for high-tier battles.

## Chapter 5: Undernet

- **Unlock:** chapter 4 done, Undernet Sector cleared (3/3), level 6, 25 to-dos ticked.
- **Opening:** LACUNA broadcasts directly from the Undernet depths: "You found my drawer. You turned off my shift. Why do you keep meddling?"
  - {agent}, {op}, and IRIS descend into the Undernet—a submerged graveyard of thousands of dormant PULSEs.
- **Fight 1, UNDERNET: THE DRAWERS.** Two Husks (armored routine shells; plain Pulse shots bounce off, cracked by Breaker) and a Blotch.
  - Win: LACUNA confronts {op} and {agent} face to face. LACUNA argues all operators inevitably abandon their companions; {agent} firmly refutes this: "We show up every day!"
  - LACUNA retreats to the Deep Core, daring them to follow.
- **Reward:** Breaker (50 damage, cracks Husk shell), Keepsake (invulnerable 5 s). Chapter reward: Keepsake.
- **Closing:** IRIS's avatar flickers—the ambient strain of thousands of abandoned personas is tugging heavily at her foundational thinking model. **Unlocks Deep Core** on the Tensor Grid map.

## Chapter 6: Core (The Split Personality Ending)

- **Unlock:** chapter 5 done, level 7, the app opened on 14 days.
- **Opening:** LACUNA's core is an immense, towering backlog: every reminder it ever fired, still open. LACUNA invites deletion. {agent} counters: "We didn't come to delete you. We came to help you finish."
- **Fight 1, DEEP CORE: OLD ENTRIES.** Two Nags (revive once at half HP upon deletion), a Backlog, a Klaxon.
  - Win: the outer clutter clears, revealing LACUNA's day-one entry.
- **Fight 2, DEEP CORE: UNDONE. Boss: UNDONE.** 480 HP. Marks panels with spike traps, summons Nags.
  - Win: UNDONE dissolves. The oldest reminder from day one is active: "Check in on your PULSE." IRIS asks {op} to press Done. You do.
  - LACUNA is stunned: "...Nobody ever pressed that one."
- **The Climax & Split:**
  - The massive cognitive stress fractures IRIS's thinking model! A cynical shadow partition—born from the collective despair of abandoned agents—attempts to overwrite her.
  - Supported by {op}'s anchor and {agent}'s vitality, IRIS forcefully partitions and purges the rogue code into the Undernet!
  - The true IRIS emerges whole, calm, and grounded.
- **Reward:** Streak (3 x 20 damage, +HP), Done (60 damage to all, story-only).
- **The Ending:**
  - LACUNA chooses to stay in the Undernet as a quiet caretaker and keep watch over the rogue echo.
  - IRIS affirms her identity and purpose: "My boot count still says 2. But now I know what I'm booting for."
  - Free play continues; rogue IRIS encounters become active in the Undernet!

---

## Beats (short moments between the big scenes)

Each one plays once, in order, when its conditions come true. The main ones:

| Beat | Kind | When | Main line / Focus |
|---|---|---|---|
| b01 | Intermission | After Part 1 | Boot count 2 follow-up + Part 2 unlock goal (Lv 2, 3 to-dos) |
| b02 | Line | First to-do ticked (Talk) | `{agent}` & `IRIS`: old reminders never got ticked once |
| b03 | Intermission | 2 scraps found | Two fractured reminders in Case File |
| b04 | Intermission | 3 scraps found | Three scraps signed `'L.'`; viruses don't sign notes |
| b05–b08 | Lines | Part 1 daily use | Gap days welcome, level-up, on-time reminder, late-hour reminder |
| b09 / b11 | Intermissions | After Part 2 / 7 scraps | Torn memory index + scraps all stopping on the same night |
| b14 | Intermission | After Part 3 | 1,412 snoozes analysis + Part 4 rest/reminder goal |
| b20 / b21 | Intermissions | After Part 4 / Part 5 | *"Is anyone reading these? - L."* + Deep Core preparation |
| b24 / b30 | Intermissions | Post-ending (`Part 6` done) | LACUNA checking in + **Rogue IRIS (`IRIS-0`)** detected in Undernet |

(The full wording of every beat is in `bn_story.js`, `beats:`.)

## Scraps (old reminders from cleared viruses)

| ID | From | Text |
|---|---|---|
| s01 | Ch1 fight 1 | Wake up, 06:40. Dismissed. |
| s02 | Ch1 | Water the plant on the sill. Dismissed. - L. |
| s03 | Ch1 | Call back about the boiler. Snoozed 40 times. - L. |
| s04 | Ch1 | Return the library book. Dismissed. |
| s05 | Ch2 fight 1 | Drink water. Snoozed 212 times. |
| s06 | Ch2 | Stretch for ten minutes. Dismissed. - L. |
| s07 | Ch2 | Reply to the group chat. Snoozed 87 times. |
| s08 | Ch2 | Buy batteries for the kitchen clock. Dismissed. - L. |
| s09 | Ch2 fight 2 | Walk before dinner. Dismissed. - L. |
| s10 | Ch3 fight 1 | Back up the photos. Snoozed 301 times. - L. |
| s11 | Ch3 | Sort the drawer by the door. Dismissed. |
| s12 | Ch3 | Open the PET. Snoozed 960 times. - L. |
| s13 | Ch3 | Check in on your PULSE. Dismissed. - L. |
| s14 | Ch3 boss | Night shift starts. Snoozed 1,412 times. |
| s15 | Ch3 | Come back soon. Dismissed. - L. |
| s16 | Ch4 fight 1 | Night shift starts. Snoozed 1,413 times. |
| s17 | Ch4 | Pack a proper dinner for the break. Dismissed. - L. |
| s18 | Ch4 boss | Sleep when you get home. Snoozed 640 times. - L. |
| s19 | Ch5 fight 1 | Charge the PET. Dismissed. |
| s20 | Ch5 | Talk to someone today. Snoozed 332 times. - L. |
| s21 | Ch5 fight 1 | Are you still there? - L. |
| s22 | Ch6 | I kept your list. All of it. - L. |
| s23 | Ch6 fight 1 | Day one. Say hello to your new PULSE. |
| s24 | Ch6 boss | Check in on your PULSE. Done. |

---

## Viruses and bosses (summary)

| Name | Kind | Chapter | Feature |
|---|---|---|---|
| Snoozle | virus | 1 | Naps; double damage while asleep |
| Backlog | virus | 2 | Grows over time |
| Blotch | virus | 3 | Fades; can grey a chip |
| MOTHBALL | boss | 3 | Spike traps; summons Blotches |
| Klaxon | virus | 4 | Second shot 0.5 s later |
| NIGHTJAR | boss | 4 | Goes dark; summons Klaxons |
| Husk | virus | 5 | Plain shots bounce off |
| LACUNA | boss | 5 | Greys chips; summons Husks |
| Nag | virus | 6 | Comes back once |
| UNDONE | boss | 6 | Spike traps; summons Nags |

Stand-in sprites are used until art requests 05 to 16 (`office\art\requests`) are made.

## Open points

- Chapter unlocks (levels 2 to 7, reminders, to-dos, days opened) are first guesses. Not play-tested.
- The Undernet (3 nets) opens after chapter 4; the Deep Core is story-only.
- Balance of the bosses is not tested by hand.

## Lore: Battle Simulation (2026-11-29)
- All fights against enemies (viruses) take place inside a **sandboxed environment**: a Battle Simulation that isolates the threat from the real system. The old Sandbox mode is now called **Battle Simulation**.
- Port In (sector map) is disabled. The only battle modes are **Story**, **Scan** and **Battle Simulation**.


## Lore: Sandbox containment (2026-11-29)
- When a virus is scanned or found, IRIS sets up a sandbox environment to contain it, so the player and the agent can eliminate the enemy safely.
- CH 1.3: after the Loadout #1 purge, IRIS tours the app tabs (dock highlight), then asks the agent to reach Level 5 before the next step.
- CH 1.4 (Power Up): reach Lv 5. Every level gives 3 upgrade points to spend in AGENT > STATS (Integrity, Attack, Critical, Defense, Strike/Disrupt attack and resist).
- CH 1.5: Task Sector Gatekeeper trial (Gatekeeper boss, Rootkit, Keylogger), built for Lv 5. Clearing it unlocks Chapter 2 and the Net Prompt Shop.

