# Plan: Chapter 1 ends at LACUNA, and how it connects to the next story (2026-11-19)

Written by Claude for the boss. **Plan only.** No story code was changed for this plan (0.9.7). The boss's rule:
all interaction and story up to LACUNA is **CHAPTER 1**.

## 0. Where we are today (0.9.7)
| Today | Where | Ids in code and save |
|---|---|---|
| Splash and intro, The emergence (13 lines, new canon) | Home | `emergence` |
| Agent creation (setup) | Home | `setup`, save `setup_done` |
| Sandbox tutorial (Trojan, cannot be skipped) | Tensor Grid | tutorial; save `intro_ch1`, story op `intro_done` |
| Chapter 1 "Boot" (Snoozle) | played in the intro since 0.9.4; marked done when the tutorial ends | chapter id 1, fight `c1_f1` |
| Chapter 2 "First Infection" (Backlog, body sector) | arrives on Home/Talk | id 2, `c2_f1`, `c2_f2` |
| Chapter 3 "The Glitch" (boss MOTHBALL) | | id 3, `c3_f1`, `c3_f2` |
| Chapter 4 "Night Shift" (boss NIGHTJAR, opens the Undernet) | | id 4 |
| Chapter 5 "Undernet" (boss **LACUNA**, first face to face) | | id 5, `c5_f2` = LACUNA |
| Chapter 6 "Core" (boss UNDONE, the ending) | | id 6 |
| Split-personality ending | not written (TEAM-RULES canon only) | none |

**Conflict to note:** the brief says "current chapters 1 to 3, the first LACUNA fight". In the code LACUNA's first
fight is chapter 5 fight 2, after NIGHTJAR (chapter 4). So "up to LACUNA" is either (a) old chapters 1 to 5, or
(b) old chapters 1 to 3 plus a NEW short LACUNA fight. This plan recommends (b) (decision 1 below).

## 1. How today's content maps into the new Chapter 1
New **Chapter 1: Torn Save**, in parts (the old chapter ids stay inside the code and the save as part ids):

| Part | Content | Old id |
|---|---|---|
| 1.0 Prologue | Splash, The emergence, Agent creation, Sandbox tutorial | (intro) |
| 1.1 Boot | the Snoozle (played in the intro now; its scenes stay for Replay) | 1 |
| 1.2 First Infection | Backlog, the body sector, "L." signs the scraps | 2 |
| 1.3 The Glitch | memory sector, MOTHBALL; the first boot comes back | 3 |
| 1.4 First contact (NEW) | LACUNA's first visit: a short fight, LACUNA retreats ("You will be put away too") | new fight in id 3, or new id 7 |

What happens to the rest:
- **Old chapter 4 Night Shift** (NIGHTJAR, opens the Undernet) becomes **Chapter 2**, the hook after LACUNA.
- **Old chapter 5 Undernet** becomes **Chapter 3**; its LACUNA fight becomes the **rematch** (lines change from
  "first meeting" to "again"; about 6 lines).
- **Old chapter 6 Core** (UNDONE, LACUNA's list) becomes **Chapter 4**; its ending stays the end of the LACUNA arc,
  not the end of the game (the last line "Story complete" changes to "LACUNA's story is complete").
- **Split-personality ending** (IRIS's model damaged by many personas, hijacked agents, final fight IRIS, a rogue IRIS
  breaks away) becomes **Chapter 5 and later**, written after the boss approves this plan.
- **Undernet** stays a free-play area; it opens at the end of Chapter 2 (as today after old chapter 4).

## 2. The new chapter structure
| Ch | Title | What unlocks it | What it contains | Reward |
|---|---|---|---|---|
| 1 | Torn Save | first open | Prologue (emergence, setup, Sandbox), parts 1.1 to 1.3 (old 1 to 3), part 1.4 LACUNA's first visit | Snooze, Priority, Restore (as today) + a new title "Operator" on the Case file |
| 2 | Night Shift (the hook) | Chapter 1 done, a night's rest, level 5 | Who is L? The 1,412 alarm, the old PET in the drawer, NIGHTJAR; opens the Undernet | Lullaby, Dawn |
| 3 | Undernet | Chapter 2 done, level 6, 25 to-dos | The drawers of abandoned PULSEs; LACUNA rematch; LACUNA retreats to the Deep Core | Breaker, Keepsake |
| 4 | Core | Chapter 3 done, the app opened on 14 days | LACUNA's unfinished list, UNDONE, "Check in on your PULSE. Done." | Streak, Done |
| 5 | Many Voices (planned) | Chapter 4 done | Many new personas wear down IRIS's thinking model; hijacked agents become enemies | TBD |
| 6 | Split (planned) | Chapter 5 done | Final fight against IRIS; the split-personality ending (rogue IRIS becomes random encounters) | TBD |

**Chapter 2 as the hook:** Chapter 1 ends with LACUNA retreating and one line: "Night shift starts. Snoozed 1,412
times." The first scene of Chapter 2 opens on that alarm, so the player wants to know whose alarm it is.

## 3. Save and migration plan (old saves keep their progress)
Rules: the save key `battlenet.save.v3` and the game save stay; only **new optional fields** with defaults; nothing is
ever taken away from a player.
1. Keep `story.done`, `story.won`, `story.seen`, `story.arrived` with the OLD ids (parts). Add the new mapping in
   `bn_story.js` only (a `book` table: chapter number -> list of old ids), so no save changes for the mapping itself.
2. New optional field `story.book_done` (list of NEW chapter numbers finished). Filled on load:
   - New Chapter 1 is done when old 3 is done AND the LACUNA first-contact fight is won.
   - A player who already beat old chapter 5 (LACUNA) gets new Chapter 1 done on load (the first contact is counted
     as seen: they met LACUNA already). Old 4 done = new 2 done; old 5 = new 3; old 6 = new 4.
3. **The 0.9.4 change that marks chapter 1 done when the tutorial ends:** keep marking OLD id 1 (part 1.1) with its
   rewards, exactly as now (QuickShot, Snooze, scrap s01 once). What changes is only the meaning: it is part 1.1, not
   the whole chapter. The new Chapter 1 is marked in `book_done` only after the LACUNA first-contact fight.
   - Players who already have old chapter 1 marked: nothing changes and nothing is taken; they see "Chapter 1, part 2
     of 4" (or later parts) on Home and in the Story list.
   - `intro_ch1` stays as it is (it only guards the part 1.1 marking).
4. The new LACUNA fight needs a new fight id (for example `c3_f3` or chapter id 7). The phone's `STORY_FIGHTS` and
   `STORY_DONE_CHIPS` (PhoneGame.kt) and the golden replay need the new id; old saves simply have it not won.
5. Developer reset clears all of it (it clears the whole game save, as now). Replay setup keeps the story.
6. Unit tests to add then: an old save at each stage (after tutorial, after old 3, after old 5, after old 6) loads to
   the right new chapter; the first-contact fight marks new Chapter 1 once; nothing is lost.

## 4. How the Story log and Home use the chapters
- **Story log (0.9.7):** today it groups scenes by the old chapter titles, with the intro under "Chapter 1: the
  beginning". After this plan it groups by the NEW chapter: Chapter 1 shows Prologue (emergence, setup, Sandbox), then
  parts 1.1 to 1.4; Chapter 2 starts with Night Shift. Seen flags stay in `story.log_seen` (scene ids do not change).
- **Home:** the task strip and "what's next" say "Chapter 1, part 3: The Glitch" instead of "chapter 3"; the Case file
  lists chapters with parts; the Port In count stays as it is. IRIS's summary can add "Chapter 1: 3 of 4 parts".
- **Tensor Grid Story list:** chapters with their parts underneath; Replay per part, as today.

## 5. Decisions for the boss (with Claude's recommendation)
1. **Where LACUNA first appears.** (a) old chapters 1 to 5 are all Chapter 1, or (b) a NEW short LACUNA fight at the
   end of old chapter 3. **Recommend (b):** Chapter 1 stays short (about a week of normal use) and ends on the rival.
2. **Numbering.** Parts inside chapters (1.1, 1.2) with the old ids kept in code, or renumber every id. **Recommend
   parts:** no save migration of ids, no risk to old saves.
3. **LACUNA's first fight: win or retreat?** **Recommend:** LACUNA retreats at half HP (you cannot "kill" it yet), so
   the rematch in Chapter 3 still matters.
4. **The old ending (Core, UNDONE).** Keep it as the end of the LACUNA arc (Chapter 4), and write the split-personality
   ending as Chapters 5 and 6. **Recommend yes.**
5. **Unlock numbers** (level 5, a night's rest, 25 to-dos, 14 days): keep for now, tune after a week of play.
   **Recommend keep.**
6. **New reward for finishing Chapter 1:** a title on the Case file ("Operator") and no new battle prompt.
   **Recommend yes** (no balance change).

## 6. Conflicts noted in code (not changed)
- `bn_story.js` chapters 1 to 6 and their unlock rules, beats keyed by chapter numbers (b01 to b28), scraps by chapter.
- `PhoneGame.kt`: `STORY_FIGHTS`, `STORY_DONE_CHIPS`, `STORY_LAST` (= 6, "ending"), `markCh1` (part 1.1 marking).
- `index.html` (`storyStatus`, `LINES.storyOpen/storyNeed/storyAll`), `battlenet.html` (Story list, "Coming in a later
  update"), `story_log.js` (groups by old chapter titles).
- `bridge.py` on the PC (GAME_SCRAPS, story fights) if the PC bridge is ever used again.
