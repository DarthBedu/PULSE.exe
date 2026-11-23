---
status: index
updated: 2026-11-18
---
# PULSE status

Your tracker. Tick boxes as things finish. Claude updates this after each build.
Note-by-note status: [[00 - Status Board]] · Start page: [[World Hub]]

## Current build
- **App:** PULSE 0.9.6-standalone (Android APK, `C:\Work\pulse\dist\PULSE-debug.apk`; built 2026-11-18, not on the phone yet)
- **Chat model:** Qwen3-1.7B persona-tuned, Q4_0, 1.08 GB, GitHub release `model-v4-ep1` on DarthBedu/PULSE.exe
- **Runs fully on the phone:** game, memory, notes, reminders, chat. Internet only for the model download.

## Now (in progress)
- [x] **0.9.6 character creator for your Agent** built 2026-11-18 (needs your phone test): [[03.2 - Agent Creation]]
  - In the setup, after naming the Agent and before the persona: skin tone (6), hair colour (8), eye colour (6), outfit colour (6); body, face, hair style and outfit have one "Base" option each for now ("More coming")
  - Made from your PixelLab model, colours swapped pixel by pixel (stays sharp); change it later in Agent > Persona > Edit look
  - Your Agent now has its own pixel portrait (blinks, talks) on Home, in Talk and in Tensor Grid; IRIS keeps hers
  - 3 new lines for this step in [[02.2.1 - C1.1 Agent Creation]] (section "Dialogue (in game)", 9a to 9c)
  - New parts: make them in PixelLab with the sheet `office\art\requests\17-creator-parts.md`
- [x] **0.9.5 retro look, colour schemes, chirps, pixel IRIS** built 2026-11-18 (needs your phone test):
  - The retro look is on every screen; 3 colour schemes to pick in settings > Colour scheme (Amber terminal, Game Boy green, Synth dusk)
  - IRIS's own pixel model (your PixelLab art) in the intro and the setup: smaller, breathing, blinking, her mouth moves while she talks
  - A short chirp while anyone talks in a dialogue box (Sound on only); your Agent's voice is picked in the setup (6 voices) or in Agent > Persona
  - IRIS now talks you through the whole setup with your name and your Agent's name: [[02.2.1 - C1.1 Agent Creation]] (section "Dialogue (in game)", status check)
- [x] **0.9.4 intro and dialogue** built 2026-11-18 (needs your phone test):
  - New opening for [[02.1 - Epilogue - The emergence]]: dark screen, IRIS in a spotlight, chiptune music, then a new 12-line dialogue (section "Dialogue (in game)" in that note, status check)
  - Every story box now has a fixed 4-line text box; longer text goes on to a second page with a small arrow
  - Chapter 1 counts as done after the intro and the Sandbox tutorial; the Story list starts at chapter 2
  - Tensor Grid tutorial box sits fully inside the screen, her portrait centred
  - Retro look: done in 0.9.5 (with new colours)
- [x] **Intro rework** built in 0.9.0 (needs your phone test): [[03.1 - Splash Screen]] → [[02.1 - Epilogue - The emergence]] → [[02.2.1 - C1.1 Agent Creation]] → [[07.1.1-Mobs-Trojan]] tutorial in [[03.4 - The Sandbox]]
  - Race is not asked; gender and age are optional. Your agent uses the IRIS art until character creation returns.
  - Two default personas: "Cheerful helper" and "Calm and focused", or type your own.
  - Tutorial Trojan: HP 50, damage 10, dashes along your row and back (wild Trojans unchanged).

## Next
- [ ] **Tensor Grid rework** ([[03.3 - Tensor Grid (WIP)]]): real-time, game pauses while choosing a Prompt, Compute Meter
- [ ] Two chat models to pick from in the app (1.7B and 0.6B). 0.6B training is paused.
- [ ] Write CHIPS, MEMS and AGENT personas ([[04.01.02 - CHIPS]], [[04.01.03 - MEMS]], [[04.01.04 - AGENT]])

## Waiting on you (test on the phone)
- [ ] 0.9.6: Developer reset, go through the setup to the new look step, try every colour, Randomise and Reset; then check the portrait on Home, Talk and in a fight, and Agent > Persona > Edit look. Read the 3 new lines (9a to 9c)
- [ ] 0.9.6: generate the new parts in PixelLab (`office\art\requests\17-creator-parts.md`) when you have time
- [ ] 0.9.5: install it (wireless ADB timed out on the PC today); Developer reset; the intro with the small pixel IRIS (breathing, blinks, mouth with the chirps); IRIS's setup lines use your name and the Agent's name; the Voice chirp step; try the 3 colour schemes; the page wipe; the chirp volume on the S24
- [ ] 0.9.5: read IRIS's setup lines in [[02.2.1 - C1.1 Agent Creation]] and say what to change; say which colour scheme should be the default
- [ ] 0.9.4: Developer reset, then the intro: dark, spotlight, music after your tap, "Hello there...", the new lines read well; Sound off stops the music
- [ ] 0.9.4: the 4-line box keeps its size in the tutorial, story scenes and on Home; long text shows the arrow and the next page
- [ ] 0.9.4: after the tutorial, Tensor Grid > Story starts at chapter 2 and chapter 1 shows Done
- [ ] 0.9.4: long-press Home > settings > Developer > Style preview: approve the retro look or say what to change
- [ ] 0.9.0: fresh install, the whole intro (splash, epilogue, name, agent name, interests, persona, Brief News, Trojan, tutorial), then ask "What's my name?" in Talk
- [ ] 0.8.2: ask "What's my name?" in Talk; she should answer Haikal
- [ ] 0.8.3: Battle Net fits the screen, chips in one row of 5, random next chip
- [ ] 0.8.1: model download starts at first launch and keeps going in the background
- [ ] 0.8: memory picks up facts from chat; "forget ..." works; memory survives an app update
- [ ] Friends' phones: phone model, RAM and speed from their exported logs

## Decisions
| Date | Decision |
|---|---|
| 2026-11-14 | "Jack in" is now **CNX** |
| 2026-11-15 | App is standalone on Android, no PC link; new build = new game |
| 2026-11-15 | No character creation for now; a few intro questions instead (changed 2026-11-18, see below) |
| 2026-11-15 | Keep the 1.7B model; models are published as GitHub releases |
| 2026-11-15 | Memory: facts from chat, recall, forget, backup; never passwords, PINs, card or ID numbers |
| 2026-11-16 | **Tensor Grid is real-time; using a Prompt pauses the game to choose** |
| 2026-11-16 | Meter name: **Compute Meter** |
| 2026-11-16 | Intro first, then the Tensor Grid rework |
| 2026-11-16 | Intro: race not asked; gender and age optional; agent uses IRIS art for now |
| 2026-11-18 | **Character creation is back, for the Agent**, built from the pixel base (your PixelLab model); new parts come later as art |

## Known issues
- Chat on the phone can be slow on long prompts (about 15 to 20 s to start on a long chat).
- Memory pattern matching misses slang, typos and mixed Malay-English.
- Reminders ring, but Done from the notification gives no game reward.
- Brief News needs internet; the app pages are offline (used as a story beat in the intro).

## Where things are
- App code: `C:\Work\pulse` (pages) and `C:\Work\pulse\android` (Android app)
- Build and phone test steps: `C:\Work\pulse\office\ANDROID-BUILD.md`
- GitHub and friends guide: `C:\Work\pulse\office\GUIDE-GITHUB-AND-FRIENDS.md`
- Changing the chat model: `C:\Work\pulse\office\GUIDE-CHANGE-MODEL.md`
