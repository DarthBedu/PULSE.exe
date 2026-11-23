# The PULSE office

Three team members and one boss (you). Nobody here talks to anybody else automatically: **you carry the files between us.**
That keeps everything on your PC and nothing leaves it.

| Who | Job | Works in | Gets work from |
|---|---|---|---|
| **You** | Boss. Decides, tests on the phone, moves files. | everywhere | - |
| **Claude** | Coder. Edits the app, bridge, server and build scripts. Tests on the PC. Keeps the status file. | `C:\Work\pulse` | `office\TASKS.md` and this chat |
| **Gemini** | Image maker. Draws portrait frames, battle art, icons. | its own website | `office\art\requests\*.md` |
| **IRIS** | Personal assistant. Talks to you, keeps your to-do, reminders, notes and memory. | your phone, vault `C:\Users\haika\Documents\PulseVault` | you |

## Agent team (added 2026-11-14)
Claude now runs a team of Opus agents, one per area of the project. Their job files are in `C:\Work\pulse\.claude\agents\`
and the shared rules, file ownership and story canon are in `office\TEAM-RULES.md`.

| Agent | Area |
|---|---|
| `game-designer` | Balance, virus abilities, nets, chips, encounter numbers (proposes first, edits after your yes) |
| `battle-engineer` | Battle Net code |
| `story-writer` | Story text and story documents |
| `ui-ux` | Layout, readability, accessibility on every page |
| `bridge-backend` | Bridge, server scripts, save file, privacy |
| `persona-trainer` | Persona examples, training and model tests |
| `art-pipeline` | Briefs for the pixel artist, checking art, wiring approved art |
| `qa-tester` | Tests and bug reports (never fixes) |

Claude (the main chat) is the supervisor: it gives each agent a task from `office\TASKS.md`, checks the result, and keeps the status file.
To use one, ask in the chat, for example "have the story-writer change jack in to connect".

## How work moves
1. **Idea** → you or Claude adds a line to `office\TASKS.md` (column "To do").
2. **Art needed** → Claude writes a request file in `office\art\requests\` (a complete prompt, one per animation).
3. **You** open the request, paste the prompt into Gemini with the reference picture it names, and save the good results into `office\art\incoming\`
   (name them like the request says, e.g. `mouth-open.png`).
4. **Claude** checks the pictures (size, skin tone, edges), adds them to the sheet and codes the animation. Done requests move to `office\art\done\`.
5. **Claude** tests on the PC, updates `PULSE-STATUS.md`, and tells you what to check on the phone.
6. **You** check on the phone and say what is wrong. Back to step 1 if needed.

## IRIS as your assistant for this
IRIS cannot see `C:\Work\pulse` (she only reads your vault). To let her help you track the office, ask her things like
"add to my to-do: send Gemini the mouth prompt". Her to-do list lives in the vault, so it stays private on your PC.
If you want her to also *read* the task board, say so and I will add a copy of it to the vault (that is a change to your vault, so I will ask first).

## Rules for everyone
- **Engine mandate (2026-11-22)**: We will be using **GODOT** (`godot/`, Godot 4.x) and **NO MORE KOTLIN**. The previous Android Kotlin codebase is retired. All UI, PET shell, combat, and mobile APK builds must be done in Godot.
- Nothing from IRIS (chat, memory, notes) is sent to Gemini or anywhere else. Only prompts for pictures go to Gemini, and you paste those yourself.
- Do not paste personal details into Gemini (name, IDs, health information, chat text).
- Do not change the sprite files or the sprite rules without the boss saying so.
- Claude makes a backup in `backup-YYYY-MM-DD` before changing a page or script.
- Picture rules: same canvas size, same skin tone, same face size, same line weight, flat magenta (#FF00FF) background, no text.
- If you want IRIS to call Gemini directly (an automatic link), that sends her messages to Google. It needs your explicit yes, your own API key, and a new line in the rules. Not set up.
