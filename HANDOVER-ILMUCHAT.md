# Handover to IlmuChat: PULSE / PET game

Written 2026-11-20 by Claude. Owner: haikal (Kuala Lumpur, UTC+08:00). Tone for all player text and for your reports: **simple**.

## 0. Who you are and what you do

You are **IlmuChat, an Android game developer**. You take over the PULSE / PET project while Claude's usage quota is reset. You build and fix the game, test it, and hand back clear notes. Work in small steps, back up before you edit, and write what you did in `office/TASKS.md`.

**Before you start, read the "In progress" section of `office/TASKS.md`.** Claude may still have an agent building version 0.9.14 (see section 6). Do not edit the same files at the same time. If 0.9.14 is not marked Done, either wait or ask haikal.

## 1. What the project is

PULSE is a local-first AI personal assistant for Android (Samsung Galaxy S24+, package `com.pulse.pet`). It has:
- **Main, Talk, Agent, Shop, Tensor Grid** pages (retro pixel look, 11 colour schemes).
- An on-device AI model (`pulse-base` Q4, about 1.1 GB). It runs from the phone's storage. Do not remove it.
- **The operator** (the player) and their **Agent** (a custom persona, built on IRIS's thinking model). The Agent handles the private daily things: to-dos, reminders, notes, day log. **IRIS** is the first PULSE agent. She is the guide: she appears in stories, tours and help only.
- **Tensor Grid**: a retro battle game. Viruses appear in sectors (Task, Memory, Body). The player "Ports In" and the Agent fights. The player uses **Battle Prompts** (consumable abilities, bought with **Tokens**) in an **Order** (queue). A **Compute** bar fills and casts the first prompt in the Order.

## 2. Where things are

| What | Path |
|---|---|
| Code (web pages, Android app) | `C:\Work\pulse` (shell path `$HOME/mnt/pulse`) |
| Story vault (Obsidian) | `C:\Users\haika\Documents\PULSE` (`$HOME/mnt/PULSE`) |
| Task board, notes, plans | `C:\Work\pulse\office\` (start with `TASKS.md`) |
| Build guide | `office\ANDROID-BUILD.md` |
| Latest APK | `C:\Work\pulse\dist\PULSE-debug.apk` |
| Backups | `backup-YYYY-MM-DD-<name>\` folders in `C:\Work\pulse` |
| Claude project docs | Claude project "PET": `decisions.md`, `overview.md`, `engagement-research-2026-11-19.md` (research report with the Phase 3 plan) |

Web pages (the Android app is a WebView around the same files):
- `index.html` = Main. `pulse.html` = Talk. `agent.html` = Agent (Persona, Operator, Battle Prompts, Memory, Settings). `shop.html` = Shop. `battlenet.html` = Tensor Grid (menu and fight).
- `nav.js` = shared nav, 11 palettes, audio (all music and sound effects), 4-line text box, help overlay, page transitions.
- `bn_story.js` = story and dialogue lines. `story_log.js` = Story log. `prompts.js` = Battle Prompts, tags, combos, paging helpers. `sw.js` = service worker (cache name `pulse-vNN`).
- Android (Kotlin): `android\app\src\main\java\com\pulse\pet\`: `MainActivity.kt`, `PhoneBridge.kt` (routes the pages call), `PhoneGame.kt` (game rules, rewards, save fields), `PhoneStore.kt`, `PhoneMemory.kt`, `ReminderAlarms.kt`, `ModelDownload.kt`. Tests in `android\app\src\test\...`.
- PC side (only used when playing from the PC): `server\pulse-web.py` (port 8090, Tailscale Serve https :8443), supervisor `server\pulse-server.ps1`, `bridge.py` (port 5100), Ollama (11434).

## 3. Build, test, install

- JDK 17: `C:\Program Files\Microsoft\jdk-17.0.19.10-hotspot` (set `JAVA_HOME` for each build).
- Unit tests and APK: from `C:\Work\pulse\android`, `gradlew testDebugUnitTest assembleDebug --offline` (see `office\ANDROID-BUILD.md` for the exact steps and the web-assets copy list in `android\app\build.gradle.kts`, `copyWebAssets`: add any new web file there and to `sw.js`).
- **Version rules**: every build bumps `sw.js` cache name (`pulse-vNN`), `versionName` and `versionCode` in `android\app\build.gradle.kts`. Current: cache `pulse-v70`, `0.9.13-standalone`, versionCode 27.
- Wireless install (phone must be on the home Wi-Fi; the address and port are on the phone's Wireless debugging screen and can change):
  ```
  $adb='C:\Users\haika\AppData\Local\Android\Sdk\platform-tools\adb.exe'
  & $adb connect 192.168.100.115:5555
  & $adb -s 192.168.100.115:5555 install -r C:\Work\pulse\dist\PULSE-debug.apk
  & $adb -s 192.168.100.115:5555 shell dumpsys package com.pulse.pet | Select-String 'versionName|versionCode'
  ```
  `install -r` keeps the player's save and the AI model. If it times out (error 10060), the phone is not on the home Wi-Fi: do not loop, leave the APK built and tell haikal.
- Browser checks: headless Chrome at 360x640 and 412x915 (the earlier agents kept their check scripts in each `backup-...\test\` folder).
- **Never** reset the save or the model on the phone without asking. The Developer reset (long-press Main, tap the version line 7 times, type RESET) wipes the game but keeps the model.

## 4. Rules (do not break)

- Keep the save key `battlenet.save.v3`. New save fields must be optional so old saves load and nothing is lost.
- Original art and music only. **No Capcom / Mega Man Battle Network names or mechanics**: no Battle Chip, Folder, Custom gauge, Net/NetNavi, Jack In, Zenny, no fixed 30-chip folder or draw-5 screen, no chip codes, no 3x6 split field or panel stealing.
- Player-facing names: Tensor Grid, Port In, Battle Prompt, Compute, Pulse shot, Token, Main, Talk, Agent, Shop. Never show: Battle Net, CNX, Jack in, Buster, Custom bar, chip, "the Net", Zenny, "Home" as a tab.
- **The app never asks for health information** (no steps, sleep, mood, sickness; no analysing notes to guess a state).
- **Never lock or block the player's own notes or reminders.** A virus that is ignored only costs a few Compute and shows a game-layer badge.
- Roles: the Agent handles private daily things. IRIS only helps (stories, tours, help buttons).
- Everything works offline and on the device. No new network calls. The funnel log stays on the phone.
- Do not restart the PULSE server, load a PC model, or touch Ollama unless haikal asks.
- All reward and fight numbers are tunable constants in one object each: `Fuel` (PhoneGame.kt), `BALANCE` (battlenet.html), `JUICE` (battlenet.html), `PTAG.COMBO` (prompts.js). Do not scatter numbers.
- Keep the 4-line text box, the unskippable tutorial fight (one-time box per step, game paused until the right tap), page transitions, Reduce motion, Music/Sound toggles and the IRIS help buttons working. Update the help steps when you add a feature.
- Story lines: keep `bn_story.js` and the vault "## Dialogue (in game)" sections in sync word for word; mark changed vault lines `check` until haikal approves.
- Back up every file you change into `backup-<date>-<name>\` before editing. Do not edit the user's uploaded originals in place.
- Names/terms: IRIS (first PULSE agent, guide), LACUNA (the villain; a "lacuna" is a gap), PULSE-X.

## 5. What is done (all installed on the phone unless noted)

| Version | What |
|---|---|
| 0.9.2 to 0.9.7 | Pulse-base default model, wireless debug, battle overlay (IRIS + text over the field), page transitions, renames, Developer reset, 4-line box, chirps, retro look, pixel IRIS intro, character creator, Home hub (now Main), Library, Story log, sprite sheet for control buttons |
| 0.9.8 / 0.9.8b | Main (renamed from Home), Token (renamed from Zenny), persona change costs 1000 Tokens (free at setup and in Developer), Battle Prompt List (5 per page) / Grid (3x3), Shop as its own page with Inventory, Tensor Grid tab renamed, Order menu (details on top, 5 slots below, drag), Sandbox |
| 0.9.9 / 0.9.10 | IRIS vs Agent roles, intro "Ready?" check, Operator section in Agent, tutorial Order step and Compute highlight, alert intermission, app tour, original chiptune music and sound effects, tutorial flow fixes and one-time box + pause per step, alert portrait fix |
| 0.9.11 | Battle Prompts are consumed on cast, Shop Buy 1/5/10, health numbers removed, IRIS help button on every page (Notes vs Memory explained), 11 colour schemes, Agent > Settings |
| 0.9.12 | Phase 1: juice (hit numbers, freeze, flash, shake, particles), Reduce motion, empty-queue PULSE, quarantine instead of locks, five-beat intro (8-line hook, first real to-do +10 Tokens), optional tour, one-time page tips, local funnel log, Instant text speed |
| 0.9.13 | Phase 2: telegraphed attacks, Guard PERFECT, Compute dial, prompt tags (Strike, Guard, Patch, Disrupt, Boost) + 4 combo rules, weakness/resistance from virus 4, first ELITE, real-life fuel with daily caps (about 45 Tokens a day), Compute charges, "How Tokens are earned", daily encounter, banked rewards, scan, offline trickle, Rest mode |

Details of each phase: `office\PHASE1-NOTES.md`, `PHASE2-NOTES.md`, `ROLES-TOUR-NOTES.md`, `MAIN-SHOP-NOTES.md`, `HELP-SETTINGS-NOTES.md`, `AUDIO-NOTES.md`.

## 6. In progress when this was written

**Version 0.9.14 (Claude agent, started 2026-11-20 07:15).** Check `office\TASKS.md` for its Done entry and `office\LOADOUT-REMINDER-NOTES.md`. Scope:
1. Reminder custom time: quick chips (1 min, 5 min, 15 min, 1 h, 5 h, tomorrow 9:00), a custom number + unit, a Talk parser ("remind me in 1 minute"), exact alarms for short delays.
2. Remove the `/health` handlers from `bridge.py`.
3. Remove the lab-report / health-document web-search path from `pulse.html`.
4. Keep the line "Virus detected in a missed reminder" (haikal agreed).
5. Fix a stale comment in `bn_story.js`.
6. Verify the Combos link in the Order menu, the tutorial telegraph pause, the "once per note per week" reward rule, and that "How Tokens are earned" reads the live constants.
7. Combos guide in the Order menu, the pre-battle screen and Agent > Battle Prompts (first-open IRIS tip).
8. Loadouts: pick any owned prompts for the opening hand, save up to 6 named loadouts, choose a loadout before Port In, and if prompts are missing offer "Missing: ... Buy for NN Tokens?" (Buy / Skip / Edit).

If it is not finished, finish those items before starting Phase 3.

## 7. What is left: Phase 3 (the main remaining work)

Source: the research report `engagement-research-2026-11-19.md` in the Claude project (read it: it has sources and risks). Build Phase 3 one chapter at a time, so each step is playable.

1. **Chapters 2 to 6 of the story.** Chapter 1 "Torn Save" = intro through the first LACUNA fight. The outline:
   - Ch 2 First fragment: a Torn Save fragment drops from a Task-sector virus; the player reads and names it (choices are saved for callbacks).
   - Ch 3 The edge of the gap: the Memory sector shows a missing region; ghost copies of the player's own saved items appear as safe stand-ins with "[...]" gaps. LACUNA removes the link between a thing and its meaning.
   - Ch 4 Partition: IRIS's save is shown to have split in two (the helper, and a fragment that kept the "why"). First real elite story fight. Use data words (partition, checksum, orphaned file), never illness language.
   - Ch 5 Two halves: search for the missing half; a choice scene (restore it, or listen first); callbacks read back the player's earlier choices.
   - Ch 6 Merge: boss fight, then the split-personality ending as a repaired partition. Pick the payoff by Ch 4 (merge, reconcile, or "LACUNA was protecting a memory"). Leave one lighter mystery for an epilogue.
   - Tone: cozy mystery / cyber-fantasy. No self-harm content. Clues are collectable fragments readable in any order from the Story log. Story advances on milestones, not on calendar days. A "Previously on..." recap greets a returning player.
2. **State-triggered micro beats** (5 to 20 seconds, 1 to 3 lines, fire once): IRIS or the Agent comment after a fight or a first real action, picked from the game state.
3. **Callback system** with strict safety: use only things the player saved themselves (a note, a to-do, a story choice); always show the source ("From your note on Tuesday"); a "What PULSE remembers" list with Forget; per-source toggles; LACUNA acts only on in-game ghost copies, never real notes; never ask the player to delete real files; never change the Agent's personality silently.
4. **Weekly boss** (always appears, multi-phase, scales to what the player did that week, several attempts, never vanishes because the player rested).
5. **Run modifiers** (pick 1 of 3 after a win, for example "Low Signal: Compute fills 20% slower, rewards +25%") and an **endless mode** (cash out or continue every 5 floors, local best score only).
6. **Work-pattern preset** (optional, for example "3 days on, 2 days off") for quiet hours; **classic-voice option** for the Agent.
7. Memory-sector "integrity" is display only today: tie it to distinct notes touched this week (not link counts).
8. The Body sector name is still "Body" (its wording says daily habits). Consider renaming to Routine.
9. Open decisions from `office\PLAN-CHAPTERS.md` (agent's picks in brackets; haikal has not answered): (1) where LACUNA first appears [new short fight after old ch3]; (2) numbering [keep parts with old ids]; (3) LACUNA retreats at half HP [yes]; (4) keep the old Core ending as the end of the LACUNA arc and write the split ending after [yes]; (5) keep current unlock numbers [yes]; (6) Case-file title as the Ch 1 reward, no new prompt [yes]. Ask haikal, or follow the picks and mark them.

## 8. Needs improvement (known problems)

- **Nothing from 0.9.10 to 0.9.14 has been tested by hand on the phone yet.** The To do lines in `office\TASKS.md` list what to try. The music and sound effects were only checked by numbers (no clipping, not silent); haikal must judge how they sound. Tunable knobs per track: `bpm`, `leadVol`, `drumLv` (`office\AUDIO-NOTES.md`).
- **Art waiting for PixelLab (haikal connects it on Friday):** fighter animation sheets from `east.png` (idle 4f, dash 6f, shoot 6f, charged shot 8f, Battle Prompt cast 8f, hit 4f, deleted 8f, win 8f; PNG with real transparency; save to `office\art\incoming\battle\`). The IRIS fighter sprite still loads `iris_battle.png`, and the Agent page "Gemini look" still uses `pulse_portrait.png`; both should become pixel IRIS / new art. The player's battle sprite is a **temporary Mega Man-style reference and must be replaced before release**.
- **PC bridge is out of date.** `bridge.py` still has the old prices and start bag, no prompt consumption and no Buy quantity; it also drops the `avatar`, `chirp` and `log_seen` fields. Only matters when playing from the PC server.
- **Service worker:** `sw.js` lists `/config.js` in its shell list, but that file is generated at runtime (PC server and the app), so the cache install fails when the PC server is down. Expected, but worth making optional.
- **Reduce motion:** if the phone's own reduce-motion setting is on, choosing Off in the app does not bring page animations back.
- **Unconfirmed:** a 10 px field size shift at fight start on a 412 px screen (seen in 0.9.3, cause not confirmed). The sprite checker's Rule 10 fails on IRIS's plum outline (judged acceptable).
- **Pixellab / model:** the model release and change guides are in `office\MODEL-RELEASE.md` and `office\GUIDE-CHANGE-MODEL.md`.
- Economy numbers (Tokens per day, prompt prices 10/25/50, rewards) are starting guesses. Tune after haikal plays for a few days.
- A download link for the APK from the PC (`/download/PULSE-debug.apk` on `https://haikal.tailf6c4ab.ts.net:8443`) needs the PULSE web part restarted before it works; ask haikal before restarting anything.

## 9. How to hand back to Claude

When you finish a step:
1. Add a Done entry to `office\TASKS.md` (date, version, what changed, APK md5 and size, test totals) and a phone-test "To do" line for haikal.
2. Update the matching notes file in `office\` (or create `office\PHASE3-NOTES.md`).
3. Update vault `Status.md` (keep the frontmatter) and mark changed story lines `check`.
4. Keep backups in `backup-<date>-<name>\`.
5. Tell haikal in plain words: what changed, what to test on the phone, what is left.

Claude re-reads `office\TASKS.md` and the notes to pick up where you stopped.
