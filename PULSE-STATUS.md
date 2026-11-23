# PULSE status

Last updated: 2026-11-16. Claude keeps this file current: after each finished piece of work it moves items between the lists.
The team, the rules and the workflow are in `office\README.md`. The task board is `office\TASKS.md`.

## Current state (2026-11-21, supervisor summary)
- **Architectural Mandate (2026-11-22)**: WE WILL BE USING GODOT AND NO MORE KOTLIN. The legacy Android Kotlin codebase is retired; all future client, PET shell, combat, and mobile APK builds are in Godot 4 (`godot/`).
- **Godot 4 2D Pixel + 3D Hybrid UI Overhaul (2026-11-22, godot/)**:
  - **3D Hologram Genesis Chamber** (`holo_chamber_3d.tscn` / `holo_chamber_3d.gd`): Embedded real-time 3D viewport inside 2D UI with rotating 3D pedestal, wireframe orbital data rings, ascending cyber particles (`CPUParticles3D`), dynamic 3D lighting (floor uplight + rim silhouette light), and crisp 2D pixel paper-doll avatar billboard (`Sprite3D`, nearest neighbor filtering). Touch/drag to orbit pedestal in true 3D perspective.
  - **Neural Genesis Redesign** (`character_creator.tscn` / `character_creator.gd`): Replaced flat form layout with cyber stasis pod HUD, live sync status, real-time lighting color shifts based on selected palette, and light pillar flare upon operator link establishment.
- **Godot 4 Core Fixes & Onboarding Engine (2026-11-22, godot/)**:
  - **Battle Background Isolation**: Fixed battle background processing running in Main. Node process modes strictly gated (`PROCESS_MODE_DISABLED` in TALK mode, `PROCESS_MODE_INHERIT` on Port In) so enemies/projectiles never run in background.
  - **Qwen Model Routing & Direct Ollama Probing**: Implemented auto-detection in `pulse_bridge.gd` probing `http://127.0.0.1:11434/api/tags`, resolving installed models, and connecting directly. Instant zero-latency local offline simulation with in-chat status indicator (`[ QWEN: ONLINE (<model>) ]` / `[ NET CORE: OFFLINE SIM // STANDBY ]`).
  - **First-Boot Onboarding & Character Creation Engine**:
    - **Terminal BIOS Boot Splash** (`boot_splash.tscn`): Typewriter BIOS diagnostics, hardware checks, and profile scan.
    - **Emergence Spotlight Cutscene**: Cyberspace spotlight and avatar emergence with audio/visual pulse cues.
    - **Modular Character Creator** (`character_creator.tscn`): Real-time paper-doll compositor (body, outfit, face, hair, and hair color palettes), presets (Classic IRIS, Mega.EXE, Rogue Punk), Operator & PET Navi naming.
    - **Protocol Calibration Questionnaire**: 4 onboarding preference questions (Work style, Sleep schedule, Daily focus, AI doctrine).
    - **Seamless First-Port In Integration**: Completing calibration saves persistent profile (`setup_done = true`), greets the operator, and spawns immediate Guided Calibration Trojan alert.
    - **Replayability**: Added "Re-calibrate / Redesign PET Avatar" button to Settings Modal (`settings_modal.tscn`).
- Godot 4 "Port In" Transition & Staging Engine (2026-11-22, godot/): Sprint 12 complete. Replaced abrupt view toggles with retro cyber warp curtain (`PortInOverlay`) & digital beam down materialization/dematerialization (`GridFighter`); Pre-Port In "READY" Staging modal (`ReadyStagingController`) showing sector threats, 30-prompt Folder preview, and prompt combo synergies; in-chat intrusion alert cards (`PortInChatCard`); contextual Port-Out welcome debriefs in ChatConsole; canonical terminology cleanup across all scenes.
- Godot 4 Native PET Engine (2026-11-21, godot/): Sprint 1 Combat Core complete. 3x6 Tensor Grid arena with GridPanel state machine (Normal, Cracked, Broken, Area Grab); rapid Pulse Shot & piercing Charge Shot; 8-second real-time Compute Bar pausing combat to select 3 compatible chips from deck; and loopback bridge client to local background daemon. Full plan in office/PLAN-GODOT.md.
- Standalone Android app (v0.9.28-standalone, 13.1 MB, dist/PULSE-debug.apk): built and verified with 85 passing unit tests on PC. Runs 100% offline with native SQLite storage, game rules, regex memory extraction (EN/MS/ZH), GGUF chat model runtime, and AlarmManager notifications.
- First-open setup & 0.9 intro splash: animated start-up lines, model readiness/download indicator via modelState(), structured memory categorization (ADD_KINDS). Replayable anytime via "Replay setup (test)" in Home Case file.
- Battle Net Sandbox tutorial: upgraded to "Guided Calibration" featuring active trojan_tut (lane dash attack, red panel warning stripes, audio/visual cues, step-by-step IRIS coaching).
- Chapters 1 to 6 with ending, Undernet, beats, scraps, Case file, operator name: built, tested on scratch copy, not yet tried on phone.
- Random encounters: up to 8 a day, random waits; Quiet hours switch in Talk's menu, default OFF.
- Real save unchanged by all of the above (MD5 checked).
- Open for you: plug in the phone (Samsung S24) to install APK; play intro splash, setup, and Sandbox fight; check alarms; test chat speed and heat.

## Done and tested on the PC (not yet tried on the phone)
- Standalone Android app tested on device (2026-11-16, Samsung SM-S926B, S24+, Android 17): installed dist/PULSE-debug.apk (v0.9.0-standalone) via USB debugging. Fresh start completed cleanly: local SQLite database initialized with zero errors; all bridge endpoints answered HTTP 200 (/game, /todo, /remind, /persona, /profile, /memory); index.html loaded; background model download completed and verified (1077 MB GGUF ready for chat). Zero crashes.
- Intro splash and Sandbox Guided Calibration (2026-11-16, Opus agents + Claude; dist/PULSE-debug.apk 0.9-standalone, 13.1 MB, backups in backup-2026-11-16-intro): (1) index.html intro splash (03.1): PULSE title, animated start-up lines, Connected status, and chat model state (ready/pending/status) via new JS interface modelState() in MainActivity.kt. First-open intro saves structured facts with explicit kind and subject (ADD_KINDS in PhoneBridge.kt). (2) battlenet.html Sandbox: Guided Calibration with trojan_tut (HP 50, attack 10, lane dash attack telegraphed by flashing red row and "!" tone), step-by-step coaching by IRIS. (3) 85 unit tests pass in Android. Replay setup (test) in Case file re-runs the intro without losing progress.
- DownloadManager and hardware logging (2026-11-15, Opus agents + Claude; dist/PULSE-debug.apk 0.8.1-standalone, 13 MB): Android DownloadManager for model downloading with SHA-256 validation, resume and retry backoff, network state listener; hardware info (CPU, SoC, RAM, model size) and RAM delta logged on model load; 80 unit tests pass.
- Standalone regex memory extraction (2026-11-15, Opus agents + Claude; dist/PULSE-debug.apk 0.8-standalone, 13 MB): PhoneMemory.kt extracts facts, preferences, routines, persons and goals in English, Malay and Cantonese without an LLM; sensitive data filter (passwords, PINs, card/IC numbers); 75 unit tests pass.
- Standalone Android app (2026-11-15, Opus agents + Claude; dist/PULSE-debug.apk 0.5-standalone, 13 MB): no PC link and no INTERNET permission. On the phone: SQLite storage (notes, memory, to-dos, reminders, health, logs, personas), the game rules (PhoneGame.kt, replay of 323 real bridge requests matches), recall, feedback lessons, brief, Markdown export/import via a picked folder, reminders that ring (AlarmManager + notification), chat on the on-phone model (pulse-base Q4_0, 1.13 GB, copied once and picked in settings). Fresh start: new game, IRIS default persona (id "main"), first-open setup. Web search, calendar and documents are not in the phone app. 42 unit tests pass. Nothing run on a phone yet.
- Android Phase A and model base (2026-11-15, Opus agent + Claude; cache pulse-v54): APK at dist/PULSE-debug.apk (6 MB, debug): bundles the pages, talks to the PC over Tailscale (https://haikal.tailf6c4ab.ts.net:8443; long-press Home tab to change). Build and install steps in office/ANDROID-BUILD.md. PC server allows only the app origin (CORS). Not yet installed on a phone. Tuned model pulse-base (Qwen3-1.7B, epoch 1) converted to GGUF and loaded in Ollama: 0.7 s per reply vs 2.8 s for qwen3:4b-instruct, every reply in the right language; replies are short and some emotion tags and health answers are weak. Chat model NOT switched. pulse-web.py now sends think:false by default (fixes empty replies from Qwen3-based models). Artist portrait (Aseprite, 10 faces) built into pulse_portrait_artist.png (tools/build_portrait_artist.py); Art style choice in Agent > Persona (per device). Rule 12: PULSE is off whenever the team works; it is off now.
- App rework (2026-11-15, Opus agents checked by Claude; cache pulse-v51): Sprite Studio removed (page in backup-2026-11-15-agent). Storage moved to SQLite: vault PULSE/pulse.db (store.py; notes with [[links]], backlinks, FTS search, memory facts, to-dos, reminders, logs, game save, personas; Markdown export). One-time import ran live; original files untouched; vault backed up to C:/Users/haika/PulseBackups/2026-11-15-before-sqlite. Server self-test 19 pass, 2 fail (web search on, as before). New Agent page (agent.html): Persona, Chips (with Shop), Equipment (3 chip presets saved in the save), Memory (notes, search, backlinks, facts, trash, export). Vault and Personas pages redirect there. Tab bar is now Home, Talk, CNX, Agent. Battle Net before fights simplified: equipment and shop moved out, one gold CNX, Back top-left everywhere, two-tap chip swap, presets from the bridge. UI pass on Home, Talk, CNX, Agent: consistent buttons, tab bar hides while typing in Talk, 44 px targets, 13 px text. Not yet tried on the phone; agent page saves tested on a scratch copy only.
- Boss feedback fixes (2026-11-15, Claude; cache pulse-v49; backups in backup-2026-11-15-feedback): (1) Wild viruses had little variety: at chapter 2 the Memory area only had two packs, both Worms, and Phishing was in no wild pack. Added 10 mixed packs of the five coded viruses (stats unchanged). (2) Battle Net showed PULSE-X, then IRIS: the old Personas fighter setting arrived before the save. Now that setting counts only when the save has no setup look, and the fighter is remembered per device. (3) Navigation: one shared tab bar on every page (nav.js): Home, Talk, CNX, Vault, More (Personas, Sprite Studio); current page lit; hidden during fights. Old back and Home links and the Pages list in the Talk menu removed. Checked in a phone-size browser without the bridge; not yet on the phone.
- Battle Net flow redesign (2026-11-15, battle-engineer Opus agent, checked by Claude; cache pulse-v48): menu is now CNX, Equipment, Story, Tutorial. Encounters and story fights go straight to a one-screen loadout (opening hand with quick swap, preset switcher, CNX); an ambush skips it. Equipment has Folder (3 named presets, stored in the browser save; the active one is synced as before) and Shop tabs. Help is replaced by a live practice tutorial (6 steps, no rewards, no bridge calls). The skin editor is gone: the fighter follows the persona look from setup (iris and iris_battle give IRIS; pulsex and pulse_armor give PULSE-X until PULSE armour has a battle sprite). New game moved to the area screen. Balance unchanged. Not yet tested with the live bridge (shop buying, folder sync, a real encounter) or on the phone.
- CNX and in-chat encounters (2026-11-14, story-writer and ui-ux Opus agents, checked by Claude; cache pulse-v47): "Jack in" is now "CNX" everywhere. In Talk a virus now shows as an alert inside the chat: IRIS holds her surprised face, a "!" pops, an ambush shakes the screen, she says a shocked line (new shockLines in bn_story.js), then the encounter line, with CNX and Later buttons. The alert is never sent to the AI or saved. Encounters can come 2 s after her reply (was 6 s) and 8 s after typing (was 15 s). Home shows the surprised face and shocked line. Tested in a browser without the bridge; not yet with a real encounter or on the phone.
- Agent team (2026-11-14): eight Opus agents in .claudegents (game-designer, battle-engineer, story-writer, ui-ux, bridge-backend, persona-trainer, art-pipeline, qa-tester). Shared rules, file ownership and story canon in office\TEAM-RULES.md; their tasks are at the top of office\TASKS.md. PULSE server started again for the boss to test (status: all running; self-test 19 pass, 2 fail only because web search is switched on).
- Other pages UI and UX pass (2026-11-14, Opus agent, checked by Claude; cache pulse-v46): Home, Talk, Personas, Vault and Sprite Studio. Larger small text and tap targets, pressed and focus states, 16px phone gutter, labels and live announcements, clearer disabled and locked states. No changes to bridge calls, storage, models or saves. Backups in backup-2026-11-14-pages. Open from the agent report: persona.html wipes its "Cannot reach the PC" message at once (looks like a bug, not fixed).
- Battle Net UI and UX pass (2026-11-14, Opus agent, checked by Claude; cache pulse-v45): pressed and focus states on all buttons, disabled buttons look disabled, 44px tap targets, next-net and nets-cleared hints, folder and shop hints, a Watch for line, chips dim instead of disabling and explain a tap, the win and lose buttons moved up on phones, larger canvas HUD text, aria labels. Balance numbers and saves unchanged. Tested in a browser at 360 and 390 px wide, offline only; not yet on the phone.
- Battle Net UX pass (2026-11-14, tested in the browser, not on the phone; cache `pulse-v44`): the enemy list shows each virus with its ability tag, a "Watch for" line appears when a net starts, locked chips show a countdown ("LOCKED 2 s"), the lock message names the virus that caused it, and a Trojan shows "?" until its disguise breaks.
- Real virus roster v1 (2026-11-14, tested in the browser on a scratch server, not on the phone): Task, Body and Memory nets and their wild packs now use Worm (copies itself), Adware (its pop-ups grey a chip), Trojan (first hit is a disguise), Ransomware (its hit locks a chip for 6 s) and Phishing (fakes a fade). Stats are copied from the old types, so only the ability changed. Story viruses and the boss are unchanged. Stand-in sprites with tints until the artist's art. Tuned after review (cache `pulse-v43`): Adware grey 3 s to 2 s, Ransomware lock 6 s to 4 s, Body Net 3 has one Ransomware less (Trojan instead).
- Pet page (`pulse.html`): chat-first layout, offline banner, help sheet, text size, jump-to-latest.
- Replies: shorter, varied, tools by pattern (to-do, reminders, maths, log, brief, memory, documents).
- Reminders with a ringing alarm card, snooze and done. They ring only while the app is open.
- Documents: PDF and photo reading (Windows OCR), facts kept in memory, web check from her notes.
- "Think harder" button uses the bigger brain (`qwen3:8b`, RAM only, about 2 minutes).
- Rating (thumbs) with reasons and corrections. She uses them as in-context lessons, not model training.
- Personas page and skill switches, Vault page, Sprite Studio and Battle Net restyle with the IRIS fighter.
- Portrait: 16 frames, closed-eye picture now used for the blink (2026-11-13).
- Idle animation: breathing by mood, curious tilt, side glance every 30-60 s, nod after speaking,
  double blink after good news, full eye close when sleepy, lean while you type, night yawn.
- Profile (2026-11-13): your background is in the vault as `PULSE\Profile.md`. The Core part goes with every message;
  a topic section (work, projects, money, home, health, food, wife, gaming) is added when your message matches its keywords.
- Brainstorm (2026-11-13): "brainstorm: ..." uses the bigger brain (about 2-3 min here), gives 5 ideas, and a
  "Save to Ideas" button keeps them in `PULSE\Ideas.md`. "my ideas" shows the saved ones. Names of real shops are left out on purpose.
- Health numbers (2026-11-13): "weight 92.5", "cholesterol 5.1", "blood pressure 120/80" are saved to `PULSE\Health.md`;
  "health" shows the latest with the one before. No medical interpretation.
- Partner mode (2026-11-13, fully local): menu switch "Partner mode". When on and your message is a thought or a
  decision, she gives an honest view in 3-5 sentences, names one risk, and ends with one question. Older parts of a talk
  are folded into short notes on this phone (cleared by New chat). The notes come from the small local model, so they are rough.
  Off by default.
- Local model check (2026-11-13): tested the installed models on 7 real IRIS prompts (`tools\bench_models.py`, rerun any time:
  `python tools\bench_models.py <model> ...`). Current `qwen3:4b-instruct` is the best fit: about 5 s per reply, follows her format.
  `qwen3.5:4b` was about 4x slower and invented facts about you; `llama3` was slower still and claimed to have booked a table;
  `qwen2.5:3b` ignored the mood-tag format. Fixed: stray mood tags are removed anywhere in a reply (lists), and partner mode
  picks a fitting tag.
- New models tried (2026-11-13): `gemma3:4b` and `phi4-mini` downloaded and tested. Neither beat the current model.
  `gemma3:4b` gave the sharpest partner answers but is about twice as slow and invented a detail; kept installed, not used by the app.
  `phi4-mini` rambled and broke the tag format; removed.
- PET game link (2026-11-13, built by an Opus agent, checked by Claude): ticking a to-do, finishing a reminder, a health number
  or a day log gives IRIS Zenny and EXP (each thing once, daily limits). A strip under the header shows level, EXP, HP, Zenny and
  a Jack in link. The game save is now in the vault as `PULSE/Game.json`. Skill switch: PET game.
- Random encounters (2026-11-13): chosen by rule from a snoozed or missed reminder, a to-do open 3+ days, or no day log for 2+ days.
  At most 3 a day, 2 hours apart, none 23:00 to 07:00, never while you type. Menu switch: Encounters. Jack in starts one fight;
  winning gives a bonus and a chip, losing costs nothing.
- Areas and shop (2026-11-13, Opus agent, checked by Claude): Battle Net now has Task Net (4 nets), Body Net (3) and Memory Net (3),
  each with its own colour; the old boss is The Core and opens when all three are cleared. Work Net and Undernet show as locked.
  Shop: chips 100/250/500z, and upgrades HP Memory, Buster Power, Custom Speed. The bridge decides every purchase.
  New Game now keeps Zenny, level, upgrades and chips.
- Story chapters 1 to 3 playable (2026-11-13, Opus agent, checked by Claude): Story button on the Battle Net menu, dialogue box,
  three new viruses, the boss MOTHBALL and eight chips, drawn with tinted stand-in sprites until art requests 05 to 09 are done.
  Chapter 1 is open. Chapter 2 needs chapter 1, level 2 and 3 real to-dos ticked. Chapter 3 needs chapter 2, level 4 and 2 encounters cleared.
- Bug review (2026-11-13): a second Opus agent found 13 problems in the game code; all fixed and unit-tested by Claude.
  The old Battle Net save is now merged in (never replaces), postponed viruses wait on the Battle Net menu, replaying a cleared net
  pays 5z (first clear 30z), a damaged `Game.json` is set aside as `Game.broken-*.json`. Cache is `pulse-v35`.
- Android plan (2026-11-13): `office/PLAN-ANDROID.md`. Plan only. Recommends a small app with a browser view plus real alarms.
- Server control panel over SSH (2026-11-13): `server\pulse-tui.cmd` opens a text screen with live status (supervisor, Ollama, bridge,
  web, Syncthing, model in memory) and keys S start, X stop, R restart, F force reset, L logs, T tests, Q quit. It uses `pulsectl.ps1`,
  installs nothing and changes no setting. `pulse-tui.cmd -Once` prints the status once.
- PET Home (2026-11-13, Opus agent, checked by Claude): the app now opens on Home (`index.html`) every time. Boot screen
  ("PET ready", "PULSE program starting", persona name, tap to skip, once per app open), her portrait with level, EXP, HP and Zenny,
  one line about your day built from real data, a "what's next" card, a message box that hands the text to Talk, four buttons
  (Talk, Jack in, Today, Story), and Vault, Personas, Sprite Studio and server status under More. On a first boot the chapter 1
  opening plays on Home, then Jack in or Later. Cache is `pulse-v36`.
- Naming (2026-11-13): the program in the PET is a PULSE; IRIS is its first persona. Story text uses the `{navi}` name token,
  so another persona can be added later without rewriting it.
- Story that unfolds during use (2026-11-14, Opus agent, checked by Claude): chapters now arrive by themselves on Home or Talk
  when their conditions are met (intro, then the fight as Jack in or Later). 16 small story beats fire once each from real use,
  cleared viruses can drop scraps (15 written), a Case file on Home lists them, and she reacts when you come back from a fight.
  All story text is fixed and never reaches the AI model. Talk menu switch: Story moments. Cache is `pulse-v37`.
- Random encounters (2026-11-14): no fixed rhythm. Up to 8 a day, a random 6 to 45 minute wait after each, triggered by what you do
  (opening Home or Talk, coming back, a to-do, a reminder, a reply, idling), on Home as well as Talk. Wild viruses are common and vary;
  8% are ambushes and 7% are strong (40z). A normal encounter now pays 20z (was 50z) so real to-dos stay the best way to earn.
  Quiet hours 23:00 to 07:00. Numbers are in one block in `bridge.py` (`ENC_*`).
- Story chapters 4 to 6 and the ending (2026-11-14, Opus agent, checked by Claude): Night Shift, Undernet, Core. Each arrives by itself
  like chapters 2 and 3. Unlocks: ch4 = chapter 3 done, a new day since then, level 5, 5 reminders done; ch5 = level 6, 25 to-dos ticked;
  ch6 = level 7, app opened on 14 days. These numbers are guesses, in `bn_story.js`. New viruses Klaxon, Husk, Nag; bosses NIGHTJAR,
  LACUNA, UNDONE (tinted stand-ins; art requests 10 to 16). Six new chips. The Undernet opens as a free-play area after chapter 4.
  Balance is not play-tested. Cache is `pulse-v38`.
- Operator name (2026-11-14): set under Case file on Home ("Your name in the story"), stored in `Game.json`. PET system lines now show
  a PET / SYSTEM panel, not the persona's face. Leftover literal "IRIS" in buttons and labels now follows the persona name.
- Quiet hours switch (2026-11-14, Opus agent, checked by Claude): "Quiet hours" button in Talk's menu under CONTROLS.
  Default OFF (save field `quiet_on`, false for old saves). When on, no encounters 23:00 to 07:00. Story beats are not affected.
  Cache is `pulse-v39`. Not tested by button click on a phone.
- First-open setup, PC web (2026-11-14, Opus agent, checked by Claude): setup runs after the boot screen on fresh installs only
  (name, look, persona, naming the PULSE, four intro questions). Answers are stored in the save (`intro`), not in Profile.md.
  Home's Case file has "Replay setup (test)": changes only name, look, answers and persona name; never progress. Cache is `pulse-v40`.
  The agent's scratch tests passed (80 checks, reported); the browser flow was clicked through on a scratch copy only.
- Reminder pill moved out of the portrait into its own row under it (no longer covers her face).
- Security: tailnet only, owner check, device lock (phone and PC).

## Waiting on you
- Android: eight decisions at the end of `office/PLAN-ANDROID.md` before any build.
- New art for the story: requests 05 to 09 in `office/art/requests/`.
- Plan for the PET game (Battle Net tied to your real day, encounters, story) and the Android app: `office\PLAN-PET.md`. Plan only, nothing built. Five decisions at the end.
- Art (made with Gemini, see `office\art\requests\`): speaking mouth, thinking loop, laugh, wave.
- Open the app on the phone and check: keyboard behaviour, portrait size, new animations. Fully close and reopen the app first.
- Clean up: two leftover firewall rules, old Tailscale devices (these need your own admin rights).
- Decide: app PIN lock? Reminders that ring when the app is closed (push notifications)? Re-upload the health report to rebuild its facts?

## Next for Claude (when art arrives)
1. Speaking mouth frames into the sheet (`tools\build_portrait6.py`), then the code for talking.
2. Thinking loop, then laugh, then wave.

## Known limits
- Nothing here has been tried on the actual phone.
- Reminders only ring while the app is open.
- The old health-report summary (with name and ID) is still in the vault and can colour some answers.
- Web search is ON on the bridge. It is the only thing that sends anything out.
