# Battle Net story: notes for the owner and the coder

> Update 2026-11-20 (Intermissions & Chapter 1 Book Grouping): All 6 parts stay grouped under **Chapter 1: LACUNA CORE** (`Part 1 of 6`–`Part 6 of 6`). Added `introIntermission` (plays post-tutorial for Boot Count 2 + `s01`), dedicated `scrapIntermissions` for all 13 random-drop scraps, promoted milestone `beats` (`b01`–`b30`) to `show: "scene"` Portrait Intermissions, immediate chapter outros, always-visible Story Progress Card on Main/Tensor Grid, and true speaker portraits (`IRISPX`, `ALOOK`, `PET`, `LACUNA`, `Operator`) across all three pages.

> Update 2026-11-14 (chapters 4 to 6): the story is now complete in `bn_story.js`; `outline` is empty. Not play-tested for balance.
> - **4 Night Shift**: opens when chapter 3 is done, a new day has begun since (rest first: `{ restAfter: 3 }`), level 5 and
>   5 reminders finished with Done. There is no shift roster, so these are stand-ins: change them in `unlock.all`.
>   The unknown alarm is an old PET in a drawer; its visit was {agent}'s "boot one". New virus Klaxon (shots ring twice),
>   boss NIGHTJAR (380 HP, goes dark every 9 s). Chips Lullaby, Dawn. Opens the UNDERNET as a free-play area (3 hard nets).
> - **5 Undernet**: chapter 4, level 6, 25 to-dos ticked. LACUNA appears ("???" until it says its name, then `rival`).
>   New virus Husk (plain shots bounce off), boss LACUNA (420 HP, its hits grey a chip). Chips Breaker, Keepsake.
> - **6 Core**: chapter 5, level 7, app opened on 14 days. New virus Nag (comes back once), boss UNDONE (480 HP, marks
>   panels like MOTHBALL). Chips Streak, Done (story only). {op} closes LACUNA's oldest reminder, "Check in on your PULSE".
>   Its closing scene is the ending (plays once); then free play, and beats b24 to b28 where LACUNA looks in now and then.
> - New beats b17 to b28, scraps s16 to s24. Art requests 10 to 16. Your name in the story ({op}) can be set on Home, Case file.

> Update 2026-11-14: the story no longer starts from the Story screen. Chapters arrive by themselves on Home or Talk,
> with beats, scraps and reactions in `bn_story.js` (`beats`, `scraps`, `reactions`, `live`). The integration notes below
> describe the first version; `PULSE-STATUS.md` has the current behaviour. "agent" is now "PULSE" and the persona name is `{agent}`.


Written 2026-11-13. Story text lives in `bn_story.js` (chapters 1 to 3 in full, 4 to 6 as an outline).
Nothing is wired into the game yet. This note says what the story is and exactly how to plug it in.

## The arc in a few lines
- **Hook:** IRIS boots for the first time, and her own log says it is her second boot.
- **Mystery:** every virus carries a scrap of an old, dismissed reminder that is not yours, and is signed "L."
  Meanwhile pages are going missing from IRIS's memory files.
- **Chapter 3 ends:** the boss that was eating her memory is deleted, she reads her real first boot, and finds a
  note L left on the PET before she woke: "They always stop opening us." Then an unknown device sends a
  reminder: "Night shift starts. Snoozed 1,412 times." That is the door to chapter 4.
- **The rival (chapters 5 and 6):** LACUNA, an assistant agent whose operator stopped opening it years ago. It
  kept firing reminders into a drawer and decided every operator drops their routines and their agent. It grows
  abandoned tasks into viruses and aims them at people still trying, to prove they will quit too. The ending
  does not delete it: IRIS closes its oldest reminder and marks it done.

## Cast
| id | Shown as | Notes |
|---|---|---|
| `agent` | `{agent}` | Your daily assistant. Eager, caring, fights by your side, runs your day. |
| `iris` | IRIS | The first PULSE agent. Calm, dry, mentor and guide. Watches the Grid. |
| `operator` | your name (`{op}`) | You. Speaks rarely and only in short, general lines. |
| `pet` | PET | The device's system voice: warnings, notices, status alerts only. |
| `lacuna` | ??? | The rival. Only a signed note until chapter 5. |
| `rival` | LACUNA | The rival face to face. Tired, not cruel. Caretaker of the Undernet. |

## What each chapter needs built
| Ch. | Unlock | Fights (area) | New virus | Boss | New chips |
|---|---|---|---|---|---|
| 1 Boot | always | 1 (Task) | Snoozle | - | QuickShot, Snooze |
| 2 First Infection | ch. 1 done, level 2, 3 to-dos ticked | 2 (Task, Body) | Backlog | - | Tick, Clearout, Priority |
| 3 The Glitch | ch. 2 done, level 4, 2 encounters cleared | 2 (Memory, Memory boss) | Blotch | MOTHBALL | Recall, Restore, Lantern |

Numbers (existing for comparison: BlobVirus 40 HP / 20 dmg, DroneVirus 30 / 12, TankVirus 90 / 30, OVERLORD 320 / 15):
- **Snoozle** 30 HP, 10 dmg, fire 2.6 s, move 1.6 s. Sleeps 1.5 s after every 3rd move, takes double damage asleep.
- **Backlog** 70 HP, 15 dmg, fire 3.0 s, move 2.6 s, telegraph 0.6 s. +10 HP and max HP every 8 s, up to 110.
- **Blotch** 45 HP, 12 dmg, fire 2.2 s, move 1.4 s. Untargetable 0.8 s after each move; a hit greys one chip for 5 s.
- **MOTHBALL** 340 HP, 15 dmg per shot, fire 2.6 s (1.8 s below half), OVERLORD layout and safe row. Every 7 s marks
  a panel for 1.0 s then drops a spike trap there (max 2). Below half: summons a Blotch every 12 s.
- Chips (rarity: common like Cannon/Heal, uncommon like Spread/Bomb, rare like Sword):
  QuickShot 3 x 15 row (common), Snooze freeze 2.5 s (uncommon), Tick 35 pierce 2 (common),
  Clearout 20 to all (uncommon), Priority 50 to strongest (rare), Recall repeat last chip + gauge 50 (uncommon),
  Restore +30 HP, clears own-side traps and greyed chips (uncommon), Lantern 25 to all + no fading 4 s (rare).
- Art requests: `office\art\requests\05` to `09` (three viruses, the boss, eight chip cards).
- Until a virus is coded, each has a `standIn` (an existing type) so the fights can be played with today's art.

## Integration contract for `bn_story.js`
**Loading.** Add `<script src="bn_story.js"></script>` before the main script in `battlenet.html` (and add it
to `sw.js`'s cache list). It defines one global, `BN_STORY`, and touches nothing else. If it is missing, the
game must work as today: `if (window.BN_STORY === undefined)` means no Story button.

**Fields the page reads**, in this order:
1. `BN_STORY.chapters` (array, in play order). For each chapter: `id`, `title`, `teaser`, `unlock`, `intro`,
   `fights`, `outro`, `completeReward`, `scenes`.
2. `unlock.all`: every item must be true. Two kinds:
   - `{ chapter: N }` = chapter N is in `game.story.done`.
   - `{ stat: "name", min: X }` = the stat's value is at least X. Where each stat comes from is in `BN_STORY.stats`.
3. The first chapter that is unlocked and not done is the current one. Menu shows "STORY: <title>" and the teaser.
   A locked next chapter can show its title and a hint built from its conditions.
4. Play order: scene `intro` (only the first time; remember it in `game.story.seen`), then each fight in
   `fights` not yet in `game.story.won`: scene `before` -> battle -> scene `win` or scene `lose`.
   On a loss: play `lose`, then back to the menu, nothing taken away. On a win: record it, give `reward`.
5. When every fight is won: scene `outro` if it is not null, give `completeReward` chips, add the chapter id to
   `game.story.done`.
6. A fight is played like a WAVES entry: `enemies` (`[type, col, row]`), `traps`, `boss`, `name`. Use the
   fight's own data, not `WAVES`. One fight per battle, like an encounter. If `TYPES[type]` does not exist yet,
   use that virus's `standIn` (from the chapter's `newVirus` or `boss`) and the new virus's name.
7. Scenes: `scenes[id]` is an array of `{who, face, text}` shown one at a time in a dialogue box (tap for next).
   Name shown = `BN_STORY.cast[who].name`. Replace `{op}` in `name` and `text` with the operator's name from
   the PULSE settings, or "Operator". Lines are at most 110 characters.
8. Faces: map `face` to the HUD portrait boxes. happy -> `happy0`, sad -> `sad0`, angry -> `angry0`,
   surprised -> `surprised`, smug -> `smirk`, neutral -> `neutral0`, shy -> add a `shy` box to `FACE_BOX`
   (position `[0.7551, 0.75299]` as in `pulse.html`). The face shows even when `who` is not IRIS.
9. Area names for the banner come from `BN_STORY.areas[area].name`.

**What the game needs that does not exist yet (bridge `/game`):**
- `game.story = { done: [chapter ids], won: [fight ids], seen: [scene ids] }`, kept in Game.json, with a new
  op such as `{op: "story", won: "c2_f1"}`, `{op: "story", done: 2}`, `{op: "story", seen: "c1_intro"}`.
  Story fight rewards go through the bridge like a net win (one payment per fight, the first time only).
- `game.totals = { todo, remind, log, health, encounter }`: lifetime counters, +1 in `game_pay` for each kind.
  Needed for `todosTicked`, `encountersCleared`, `logsWritten`. (`days` keeps only 14 days, `encounters` 60.)
- The new chips must be added to `GAME_CHIPS` in `bridge.py` and to `CHIPS`, `CHIP_INFO`, `CHIP_COLORS` in
  the page, or the folder will drop them. Effects and colours are in each chapter's `newChips`.
- Engine additions for the new viruses: sleep state, growth over time, fade (untargetable), greyed chips,
  boss panel-marking. Each is small and described in plain terms in `newVirus` / `boss`.
- A dialogue box on the battle screen and a Story button on the menu.
- Areas: today there is one campaign (NET 1 to 4). Story fights carry their own `area`; no area map is needed
  for chapters 1 to 3. Chapter 4 needs the shift roster (Work Net); that does not exist yet.

## Editing the text
Open `bn_story.js` in any text editor and change only the words after `text:`. Then run
`node --check bn_story.js` (prints nothing if fine).
