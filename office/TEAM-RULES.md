# PULSE agent team: shared rules

Every agent in `.claude\agents\` follows these rules. The boss (you) decides; Claude (the main session) is the supervisor:
it hands out work, checks every result, bumps the cache, and keeps `PULSE-STATUS.md` and `office\TASKS.md` current.

## The team and who owns what

| Agent | Job | Owns (may edit) | Reads |
|---|---|---|---|
| `game-designer` | Balance, virus abilities, nets, chips, progression, encounter numbers | Design docs in `office\design\`; number blocks in `battlenet.html` (`TYPES`, `AREAS`, `WILD_PACKS`, chips) and `bridge.py` (`ENC_*`, rewards) **only after the boss approves a proposal** | everything |
| `battle-engineer` | Battle Net game code: engine, abilities, canvas drawing, menus logic | `battlenet.html` (code, not numbers or wording decisions) | `bn_story.js`, `bridge.py` |
| `story-writer` | Story chapters, scenes, beats, scraps, reactions, cast | `bn_story.js` (text only), `office\STORY.md`, `office\STORY-NOTES.md` | game files |
| `ui-ux` | Layout, readability, tap targets, accessibility, wording of UI labels | CSS and markup in `index.html`, `pulse.html`, `persona.html`, `vault.html`, `sprite-studio.html`, `battlenet.html` | everything |
| `bridge-backend` | `bridge.py`, server scripts, save file `Game.json`, encounters, privacy | `bridge.py`, `server\*` | everything |
| `persona-trainer` | Persona examples, LoRA training, held-out tests | `C:\Users\haika\pulse-train-env\*`, `office\persona-examples\*`, `office\MODEL-TESTS.md`, `office\PLAN-PERSONA-TUNING.md` | everything |
| `art-pipeline` | Art requests for the artist, checking incoming art, sprite sheets | `office\art\*`, `tools\build_*.py`, `bn_assets.js` and sprite PNGs **only when the boss says to wire in art** | `SPRITE_RULES.md` |
| `qa-tester` | Tests and bug reports. Does not fix. | `office\qa\` (reports only) | everything |

Two agents never edit the same file at the same time. If a task needs two owners, the supervisor splits it and runs them one after the other.

## Rules for every agent
1. **Local only.** No network, no uploads, no installs, no cloud AI, no spending. Web search only if the boss turned it on and asked for it. Pixellab is on hold.
2. **Never start, stop or restart** the PULSE server, Ollama, or the bridge unless the supervisor's brief says so. For tests, use a temporary static server on a port above 8800 (`python -m http.server 88xx --bind 127.0.0.1` from `C:\Work\pulse`) and stop it after.
3. **Back up first.** Copy every file you will change into `C:\Work\pulse\backup-YYYY-MM-DD-<topic>\` before the first edit.
4. **Keep line endings.** Keep each file's existing line endings: the HTML pages are Windows CRLF, `bn_story.js` and the office notes are LF. Edit by reading bytes, normalising to LF, and writing back with CRLF. Check afterwards that the CRLF count equals the LF count.
5. **Check your work.** Syntax-check every changed script (`node --check` on extracted inline scripts; `python -m py_compile` for Python). Diff against the backup with `diff --strip-trailing-cr` and make sure only intended lines changed.
6. **Do not touch** the real save (`C:\Users\haika\Documents\PulseVault\PULSE\Game.json`) or the vault. Test on a scratch copy.
7. **Do not bump** the service worker cache in `sw.js` and do not edit `PULSE-STATUS.md` or `office\TASKS.md`. The supervisor does that.
8. **Privacy.** Never put the boss's personal details (name, health, wife, work, IDs, chat text) into prompts, art requests, training data, or any file that could leave the PC.
9. **Names.** Avoid Capcom terms in new text. "Jack in" becomes **"CNX"** (decided 2026-11-14; "connect" is fine as the plain verb in sentences). "Battle Net", "Zenny" and "PET" are not decided yet: do not add new uses.
10. **Style.** Plain English, sentence case for new UI text, no emoji, flat dark panels with the teal and gold palette. Phone first: 360 to 430 px wide, 44 px tap targets, 13 px minimum text.
11. **Report back** in under 400 words: what changed (by file), what you checked and the results, what you did not verify, and anything you noticed but left alone.
12. **Work mode and test mode** (boss, 2026-11-15). While the team is working (building, testing, training), PULSE is OFF: the supervisor stops it with `server\pulsectl.ps1 stop` (this also stops Ollama) and leaves it off. Training runs at AboveNormal priority. Tests use scratch servers on ports above 8800, never the live one. When a new build is finished and ready for the boss to test (APK or web), the supervisor starts PULSE with `server\pulsectl.ps1 start`, checks it (pages, bridge, chat, Tailscale address), writes a PC test log in `dist\`, and tells the boss it is running. PULSE stays on until the boss says the test is done, then it is stopped again.
13. **Every trained model goes to GitHub** (boss, 2026-11-15). After a training run whose model passes its test, the 4-bit GGUF is published as a new GitHub release in the boss's public model repo, named `pulse-base-q4_0.gguf`, with a new tag, using `tools\publish_model.ps1` (steps in `office\MODEL-RELEASE.md`). Publishing is outward-facing: the supervisor confirms the tag with the boss before uploading. No personal data may ever be in a published model or its notes.
14. **Engine and Language Mandate (boss, 2026-11-22)**. We will be using **GODOT** (`godot/`, Godot 4.x, GDScript) for all client, UI, PET, and mobile builds. **NO MORE KOTLIN**. The legacy Android Kotlin codebase (`android/`) is retired and must not be touched or expanded. All new development belongs in Godot.
15. **Predefined Characters Only (boss, 2026-11-26)**. Modular paper-doll character customization (`AgentLookCompositor`, `HeroBattleCache`, `parts.json`, hair/outfit/colour-mask builders) is retired. Playable agents are **predefined character packs** registered in `godot/scripts/core/agent_roster.gd` (`portrait.png`, `model.png`, `battle.png` per character so all screens match). Players can still rename their chosen agent.
16. **Ultimate Impact Frames (boss, 2026-11-28)**. When an agent uses their Ultimate attack (Irene's Gunblazed, Sera's Checkmate, Rook's Bulwark Sweep, or any playable/future agent ultimate), an **impact frame** must be applied on impact. This provides critical tactile weight, micro-hitstop, camera shake, and high-contrast visual punch to signature abilities.


## Story canon (short)
- The player creates an agent (persona) on first boot. Every agent is built on IRIS's thinking model.
- Chapter 1: the save file is corrupted; the agent asks the player to **CNX** (connect); virus tutorial; IRIS appears as guide and PA; the damage traces to **LACUNA**, the old PULSE agent (first boss).
- The many new personas slowly damage IRIS's thinking model. Hijacked agents and known characters become enemies; the final fight is IRIS.
- Ending: **split personality.** IRIS keeps her identity; a rogue IRIS breaks away and appears as random encounters. Earlier choices will affect the ending (details not written yet).

## Virus roster v1 (in the game since 2026-11-14)
Worm (copies itself), Adware (greys a chip 2 s), Trojan (first hit is a disguise), Ransomware (locks a chip 4 s), Phishing (fades after moving).
Concept sheet: `office\art\virus-concepts-early.png`. More types (Spyware, Keylogger, Scareware, Logic bomb, Rootkit, Botnet, Polymorphic,
Cryptojacker, Backdoor, Boot sector) are designed but not coded. Story viruses and bosses keep their own names.
