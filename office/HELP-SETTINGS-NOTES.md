# IRIS help, Notes vs Memory, colour schemes, Battle Prompts used up (0.9.11, 2026-11-19)

Written by Claude for the boss. Build: web cache pulse-v68, app 0.9.11-standalone, versionCode 25.
Backups of every changed file: `backup-2026-11-19-prompts-help` (tests, results and screenshots in its `test\` folder).

## 1. Battle Prompts are used up
- A prompt is used up **when it is cast** (a tap on it, ACTIVATE or key 1-5/X), never when the fight starts. A fight
  left before a cast costs nothing. The page sends `POST /game {op: 'use', name}` at the cast (PhoneGame.kt `usePrompt`:
  one copy off, never below 0; 0 left = a plain no, nothing saved).
- **Never used up:** the tutorial (its free starter Cannon stays, fight only, never saved), the Sandbox, a story
  **replay** (it pays nothing), and offline play (no save, no rewards). Rule in battlenet.html: `consumeOn(area)`.
- In a fight that uses them up: only the copies you own are dealt (no free Cannon filler any more). If the folder runs
  dry, the other prompts you own fill in. With none left a slot is **EMPTY / 0 left**, the next prompt in the Order is
  used, and a full COMPUTE says **NO BATTLE PROMPT** (no cast); the Pulse shot always works.
- Copies left show live: **xN** on each prompt in the hand, in the Order menu (slot and "Left: N in your bag"), on the
  loadout tiles, Agent > Battle Prompts (a used-up one stays as **x0**, "Used up: buy more in the Shop") and the Shop.
- Shop Buy popup: **Buy 1 / Buy 5 / Buy 10** (each off when you are short of Tokens or would pass 30), with Owned.
  Game op `buy` takes `qty` (1, 5 or 10; default 1).
- Old saves keep their counts. A save that kept prompts as a plain list of names (no counts) gets **3 copies of each**
  once (PhoneGame.kt load; the next save stores counts). No new save field for prompts.
- Recall: casting Recall uses one Recall; the prompt it brings back uses a copy when cast if you still have one, else it is free.

### Numbers (before -> after)
| | Before (0.9.10) | After (0.9.11) |
|---|---|---|
| Common prompt (Cannon, Spread, Heal, Jump, QuickShot, Tick, Streak) | 100 Tokens | **10 Tokens each** |
| Uncommon (Barrier, Bomb, Snooze, Clearout, Recall, Restore, Lullaby, Breaker) | 250 | **25** |
| Rare (Sword, Priority, Lantern, Dawn, Keepsake, Done) | 500 | **50** |
| Most copies of one prompt | 10 | **30** |
| New player's bag | Cannon 4, Spread 3, Heal 3, Jump 2 (12) | **Cannon 5, Spread 4, Heal 4 (13)**; folder unchanged (4/3/3) |
| Net win (first time) | 30 Tokens, 10 EXP | **50**, 10 EXP |
| Net replay win | 5, 2 EXP | **15**, 2 EXP |
| Virus encounter win | 20, 5 EXP | **30**, 5 EXP |
| Strong virus win | 40, 12 EXP | **60**, 12 EXP |
| Story fight (first win) | 30, 10 EXP | **50**, 10 EXP |
| To-do 20, reminder 15, day log 5 | same | same |
| Drops (a prompt after a win: wild 40 %, other viruses and strong ones always; reminders 35 %) | same | same |
| Upgrades (HP 300-1800, Pulse power 400-1500, Compute 600-1200), persona change 1000 | same | same |
- The loop: COMPUTE fills every 4 s, so a fight casts about 3 to 6 prompts (30 to 60 Tokens of commons). A virus win
  pays 30 Tokens plus often a free prompt, one to-do pays 20, so a few fights and a few to-dos buy the next stack.
  13 starting copies last about 3 fights. The Pulse shot is always free.
- The golden replay test still checks the phone against bridge.py with bridge.py's numbers (`PhoneGame(classic = true)`).

## 2. No health numbers (never asked)
- Main: the **+ Health number** quick action is gone (3 actions: + To-do, + Reminder, Log the day; the last one is full width).
  The Today line no longer reads or shows health numbers ("no health numbers yet" is gone) and the next-step strip
  never suggests adding one. Main does not call `/health` any more.
- Talk: the health chat command ("weight 92.5", "health") is gone (such a message is plain chat now, nothing saved);
  "HEALTH NUMBERS" is gone from What can I say?; the reminder example "check my cholesterol" is now "renew the car tax";
  the game note no longer says "a health number". Agent > Persona skills list: no Health numbers skill.
- Words changed (story lines marked check in the vault): emergence line 12 ("to-dos, reminders, notes and the day log"),
  app tour Main (T2) ("to-dos, reminders, the day log and your notes"), the body sector's description ("trouble with daily
  habits and routines", bn_story.js `areas.body` and the Tensor Grid area card), the body-sector virus alert ("poking at
  your daily routine") and its Main line ("turned up in your daily routine"), the Case-file label ("your daily routine").
  The Body sector itself stays (a game place; no line in it asks for health).
- Kept: health readings already saved stay in the phone's storage (table `health`, export file Health.md, the
  `/health` bridge route); nothing shows them or asks for new ones. The Developer reset text still says it clears
  "health numbers" (it does). The PC-only document reader (pulse.html, not in the phone app) still reads a report you
  send; it never asks.

## 3. IRIS help on every page
A small framed button with IRIS's pixel face (a 32 x 32 crop of `iris_px_south.png`, nearest neighbour, gold frame,
"?" badge, label "IRIS help") at the top right: Main (header), Talk (left of the menu button), Agent and Shop (title
row), Tensor Grid menu (top right of the menu), and the fight screen (by Pause, **only while paused**; never in the
tutorial, never with the Order menu open; the fight stays paused). Code: nav.js `PHELP` (button, open, close, state).
The help is like the app tour: IRIS's pixel portrait and the 4-line box, the part she talks about lit (gold frame), the
rest dimmed; the box goes where it never covers the lit part (a tall part is lit where it shows, below the tab bar);
Back / Next / Close (Esc closes). Not part of the story (no story log). The page is put back as it was (More, the
Talk menu, the Agent tab, the Shop tab).

| Page | Steps |
|---|---|
| Main (13) | start; your Agent; task strip; Today; quick actions; Library; Notes vs Memory pointer; More; TODAY / CASE FILE / STORY LOG; PORT IN; Replay app tour; message box; the tabs (long-press Main) |
| Talk (10) | start; name and mood; portrait; chat; shortcuts; Remember = Memory, not a note; Chat / Notes; type and send; the ... menu; Notes and Memory pointer |
| Agent (32) | start; tabs; Operator; personas (1000 Tokens, look free); New persona; Art style; Battle Prompts (x2); level/HP/EXP; Upgrades; Folder presets; Notes vs Memory (17 steps, below); Story log; Colour scheme; Text speed / Music / Sound; Replay app tour and Look |
| Shop (9) | start; Tokens; Buy / Inventory; List / Grid; details and 1/5/10; used up when cast; upgrades; Inventory; folders and Order |
| Tensor Grid menu (10; 9 when no virus waits) | start; level/HP/Tokens; viruses waiting; Port In; opening hand and ORDER; used up; Story (replay uses none); Sandbox; Tutorial; Manage battle prompts |
| Fight, paused (7; 6 in a fight that uses none) | paused / top row; field; arrow pad and ORDER; Pulse shot; COMPUTE; the hand (xN, or "free" in a fight that uses none); NO BATTLE PROMPT |
Each step is 1 to 4 short lines (checked: every step fits the 4-line box at 360 and 412 px).

## Notes and Memory: what the code really does
| | **Notes** (the Library) | **Memory facts** |
|---|---|---|
| Where | Agent > Memory > Notes; Main > Library (5 newest, See all) | Agent > Memory > Memory facts |
| Stored | phone database, table `notes`: title, kind, tags, Markdown text, [[links]] | table `facts`: one short line (max 200 letters), kind, subject, confidence, source |
| Who writes it | **you**: + New note, Edit; Import notes (.md files); the setup makes one **Profile** note (your name and Core lines). The Agent never writes a note by itself | **the Agent learns it in Talk** (simple patterns after each chat: name, work, likes, people, routines, goals, dates); the **Remember** button ("note: ...") in Talk; "Remember this" after a fact-like line; or you type one with Add fact. Passwords, PINs, card, ID, account and phone numbers are never kept |
| Used in chat | when your message has words that match a note, a ~150-letter piece of it goes to the Agent ("From the note ...") | the facts whose words match your message go to the Agent |
| Budget | together: up to **6 items** and 800 letters per message; the Profile note's **Core** lines always go | (same budget) |
| Edit | you edit the page | edit the line; the new words are used. A correction in chat ("no, I work at ...") replaces the old fact |
| Delete | **Move to trash**: kept in Trash (restore there); the Agent stops reading it | Delete here, or "forget ..." in Talk (it asks first): marked forgotten, never used again. Over 200 facts: the oldest weak ones are archived (kept, not used) |
| Virus lock | a locked note shows a lock and does not open until that virus is beaten; never changed or deleted | facts are never locked |
| Export / Import | Export writes every note as .md plus `PULSE-Memory-backup.md`; Import notes (long-press Main) reads .md files: a new title = a new note, the same title = that note is updated; the backup file puts facts back | in the backup file |
- **Confusing or inconsistent things found (not changed unless said):**
  1. Talk's **Remember** button types "note: ..." but saves a **memory fact**, not a Library note (the help says so; tour line T3 now says "remember something about you" instead of "save a note").
  2. The Agent tab called **Memory** holds both Notes and Memory facts.
  3. A note **locked by a virus** cannot be opened by you, but the Agent still reads it in Talk when it matches (retrieval does not check locks).
  4. The facts page says "Facts **she** remembers", and Talk's lines say "her", while the Agent may be any persona.
  5. Talk's **Notes** mode answers from notes only (a search), while plain chat also pulls note pieces in on its own.

## 4. Colour schemes (11) and Agent > Settings
- New tab **Agent > Settings**: Colour scheme (one swatch card per scheme, drawn in its own colours, with its name and
  a tiny preview), Text and sound (Text speed, Music, Sound moved here from Persona; they work as before), Replay app
  tour, and a pointer to the look (Persona > Edit look). Persona keeps Operator, with a link to Settings.
- A tap applies at once on every page (nav.js `PTHEME.set`), saves it on this device (`pulse_palette`), tells the app
  (`PulseBridgeNative.setPalette`: the phone settings `colour_scheme`, the next pages get it as `window.PULSE_PALETTE`
  before the first paint, so no flash) and keeps it in the game save (optional field `palette`, op `ui`; old saves:
  none = the default Amber). The long-press Main settings box still has Colour scheme, now with all 11.
- Contrast (`python tools\check_palettes.py`; WCAG ratio): main text = text, muted, gold, cyan on every background
  (bg, deep, panel, panel2, panel3) and onGold on gold, needs 4.5; accents = line, ok, bad on every background and
  alert, dim, player, enemy, warm on bg, need 3. Game Boy's muted was raised a little (#b2d396 -> #b8d99d) to pass on panel3.

| Scheme | id | text on bg | worst main text | worst accent |
|---|---|---|---|---|
| Amber terminal (default) | amber | 15.82 | 7.20 | 4.02 |
| Game Boy green | gameboy | 11.67 | 4.61 | 3.55 |
| Synth dusk | dusk | 16.81 | 7.20 | 4.10 |
| Ice terminal | ice | 17.23 | 7.42 | 5.03 |
| Rose pixel | rose | 16.48 | 7.99 | 4.49 |
| Mono slate | mono | 17.00 | 7.02 | 4.43 |
| Night sky | night | 17.46 | 7.44 | 4.46 |
| Forest | forest | 16.57 | 6.91 | 4.75 |
| Sunset | sunset | 17.10 | 8.21 | 4.33 |
| Ocean | ocean | 17.53 | 7.02 | 4.55 |
| Violet | violet | 16.80 | 7.73 | 4.21 |
All are dark schemes, so the pixel art, the canvas portraits (IRIS, the Agent), the alert bars and the ui_sprites.png
masks (they take the palette colours) work in each. The app's native copy is `Retro.kt` (checked by RetroChirpTest).

## 0.9.12 Phase 1 changes (2026-11-19)
- Agent > Settings: two new rows, **Reduce motion** (On / Off; default follows the phone's own setting) and **Virus
  alerts** (On / Off), and Text speed has **Instant**. New Agent help step (after Text speed / Music / Sound): "**Reduce
  motion**: no shake, flashes or particles. **Virus alerts** Off: no pop-ups; viruses still wait in the Tensor Grid."
- The Notes vs Memory step about virus locks now says: "A virus never locks your notes or reminders. One you leave for
  **Later** just waits in the Tensor Grid." (The "Virus lock" row in the table above is history: nothing is locked.)
- Fight help (paused), last step: "No prompt left? A full COMPUTE fires a weak **PULSE** (1 damage, nothing used up)."
  NO BATTLE PROMPT is gone everywhere. Shop help: "None left? A full COMPUTE fires a weak **PULSE**."
- Tensor Grid menu help: the waiting list step says clearing pays +10 Tokens; a new step says a virus left for Later
  makes the next fight start with a little less Compute and never touches your notes.
- **First-visit tips** (nav.js PTIP): the first time Main, Talk, Tensor Grid, Shop or Agent is opened, a small IRIS tip
  under the "?" button: "First time on <page>? Tap my face (?) for a quick guide to this page." Once per page (this
  device `pulse_tips_seen` and the game save `tips_seen`); it waits while the intro, a tour, an alert, a scene or the
  tutorial is up. A tap on it (or its x, or the help button) hides it.

## 0.9.13 Phase 2 changes (2026-11-19)
- Agent > Settings: **Rest mode** (one tap; no reason asked). Same switch on Main > More. On: no virus alerts or game nudges, the day bar and Away wait, the bank keeps filling, reminders ring as always.
- IRIS help, new steps: Main (CHG and the daily card; Waiting for you and the day bar; Compute charges; How Tokens are earned; Rest mode), Tensor Grid menu (daily encounter x2; telegraphs in the Sandbox), fight (telegraph x2; the dial; Guard / PERFECT x2; tags and combos; weakness; the unlock-gated steps show only once unlocked), Agent (tags and Combos; Rest mode), Shop (How Tokens are earned; Combos).
- New pages: **How Tokens are earned** (nav.js PFUEL; from Main > More and the Shop) and **Combos** (prompts.js PTAG.openCombos; from the Order menu, Agent > Battle Prompts and the Shop).
- All new effects honour Reduce motion (no slow-down, flicker, blinking lanes, pulsing glow).

## 0.9.14 IRIS help steps (2026-11-20)
- Main: + Reminder times (quick, number with a unit, exact). Talk: "Remind" ways to say a time.
- Tensor Grid menu: READY and loadouts, the Missing popup, ORDER > Combos. New **READY** help button (7 steps: fight, loadout picker, slots, combos, Save, Port In).
- Fight: the combos step says the guide lights the Order's combos.
- Agent > Battle Prompts: Combos guide, Loadouts (edit, save, rename, delete), READY. Shop: Combos guide, Loadouts link.
- IRIS's one-time Combos tip (Order menu, READY, Agent), once per place. Details: `office\LOADOUT-REMINDER-NOTES.md`.
