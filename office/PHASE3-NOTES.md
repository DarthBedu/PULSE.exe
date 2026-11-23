# Phase 3 notes

## Step 1: LACUNA's first contact + the book view (0.9.15, 2026-11-20)

Built by IlmuChat. Follows `office\PLAN-CHAPTERS.md` decisions 1 (b), 2, 3, 4 and 6 — haikal had not
answered, so Claude's recommended picks were applied and are marked as picks here. Decision 4 (the old
Core ending stays the end of the LACUNA arc) needs no code yet.

### What changed

1. **Chapter 7 "First contact"** (`bn_story.js`, inserted between old chapters 3 and 4):
   - Unlock: old chapter 3 done + level 4 (level matches old chapter 3's own unlock; a rest gate felt
     wrong for a visit that interrupts you).
   - One fight `c7_f1` "MEMORY SECTOR: THE VISITOR": LACUNA (the coded `lacuna` type, 300 HP first-contact
     strength) + a Blotch, two heal panels.
   - **Retreat at half HP** (decision 3): the fight carries `retreat: true`; `battlenet.html`
     `damageEnemy` pulls LACUNA out of the field at half HP (`retreatFight()` reads the flag through the
     current `storyRun` fight, so no other LACUNA fight retreats), and `updateBoss` returns before the
     enrage when the current fight retreats. The wave still ends normally: the Blotch must also fall.
   - **No new Battle Prompt** (decision 6): `c7_f1` pays the story reward (50 Tokens) with `chip: null`;
     chapter 7's `completeReward` is empty. The chapter's reward is the "Operator" title on the Case file.
   - Scenes: `c7_intro` (LACUNA speaks, not a virus), `c7_before1`, `c7_win1` (the retreat, "Prove me
     wrong", Case file closed), `c7_lose`, `c7_outro` (the title). Speaker `rival` appears in the win
     scene only (LACUNA names itself on defeat — that is the canon moment).
2. **The book view** (`bn_story.js` `book`): display-only mapping of old ids to NEW chapters. Chapter 7
   shows as "Chapter 1: Torn Save, part 4 of 4" (old 1, 2, 3 are parts 1 to 3). `chapterLabel(id)` is the
   one helper (used by the Tensor Grid Story list, the Story log groups and the Case file); unmapped
   chapters keep "Chapter N: Title". Old ids in the save are untouched (decision 2).
3. **`story.book_done`** (new optional save field, `PhoneGame.kt`): filled on load — new Chapter 1 is
   done when old 3 is done AND `c7_f1` is won. The "Operator" title line on the Case file (Main) reads
   it. The golden replay ignores the field (added to `PHONE_ONLY` in `PhoneGameTest`).
4. **Story op** (`PhoneGame.kt`): `c7_f1` in `STORY_FIGHTS` (map now `Pair<Long, String?>`); its gate is
   old chapter 3, not "ch - 1"; `STORY_DONE_CHIPS[7]` is an empty list (a done 7 awards nothing and
   `ending` stays false).
5. **Beat b29** after old chapter 3, before chapter 7 arrives (a scrap event: "Maybe it will come and
   sign them in person").
6. **New condition kind `{ fight: "id" }`** in `BN_STORY.live.cond` (a story fight is won) — used by the
   book's `doneWhen` and free for later chapters.

### Files (md5 first 8, after the last build)

- bn_story.js 289d2aa6, battlenet.html e2b44cec, index.html 0cb6d950, story_log.js 65cc72c5, sw.js (cache pulse-v72)
- PhoneGame.kt caae4bb8, PhoneGameTest.kt ce32e2dd, Phase3Test.kt dc9b3065, build.gradle.kts 05fbaf09
- APK: dist\PULSE-debug.apk md5 7bf491a6, 13,408,877 bytes, 0.9.15-standalone, versionCode 29

### Tests

- 159 unit tests pass (new `Phase3Test`: the gate, no chip, book_done fill rules, done 7 pays nothing,
  old saves keep loading and the first contact still pays 50 Tokens).
- Headless Chrome 360x640 and 412x915: 40 of 40 (`backup-2026-11-20-phase3b\test\p3_checks.py`,
  mock `p3_mock_server.py`, results `p3_results.json`): book labels in the Story list and Story log,
  the fight (intro, LACUNA + Blotch, retreat at half HP, win scene, `won c7_f1` + `done 7` posts), the
  Case file title and book wording, no script errors, fits the width.

### Backups

`backup-2026-11-20-phase3b\` (pre-edit copies; the test folder holds the checks). The untouched
`backup-2026-11-20-phase3a\` from earlier today is just a snapshot, identical to the pre-edit tree.

### Not done yet (the rest of Phase 3, handover section 7)

- Chapters 2 to 6 of the NEW story (fragments, the Memory-sector gap, the partition, the choice, the
  merge) — the book table has only entry 1 so far; `BN_STORY.outline` is empty, so nothing shows as
  "coming soon" yet. Add an outline entry when chapter 2 is written.
- State-triggered micro beats, the callback system with its safety rules, the weekly boss, run
  modifiers + endless mode, the work-pattern preset, integrity tied to notes touched, the "Routine"
  rename, the open PLAN-CHAPTERS decision 6 is done (title, no prompt), the rest were picks.

### To test on the phone (for haikal)

- Play to old chapter 3 done + level 4 (or use Developer): the Story list shows "Chapter 1: Torn Save,
  part 4 of 4: FIRST CONTACT" as available.
- Fight it: LACUNA speaks, fights like a boss, then pulls back at half HP ("pulls back" in the log);
  the Blotch still needs deleting; the win scene names LACUNA; the chapter ends with the Operator title.
- Main > Case file: "You hold the title: OPERATOR." after the fight.
- Story log: parts 1 to 4 grouped under "Chapter 1: Torn Save" (+ the beginning). Old chapters 4 to 6
  keep their own numbers.
