# Plan: first open (PC web version)

Written 2026-11-14. Plan only. Nothing is built yet. This is step 2 of the order in `PLAN-NATIVE-ANDROID.md` (step 1, the quiet-hours switch, is done).

## What the owner asked for
1. **Character creation**: your name, then a look for the PULSE.
2. **Persona and name**: pick the persona (IRIS only for now), then name the PULSE (default IRIS).
3. **Introduction**: a short scene where she introduces herself, asks a few questions about you and gets to know you. The first version asks only four questions:
   - your name
   - what kind of work you do
   - when you usually sleep and work
   - what you want help with most
   The rest is discussed later, during game fine-tuning.
- Persona must stay customisable over time (already partly there: `personas.json` and the Personas page support several personas).

## What already exists (reuse, do not rebuild)
| Need | Already in the app | Note |
|---|---|---|
| Your name in the story | Game save field `operator`, set by op `operator`; Case file field on Home | Setup writes the same field |
| Persona list and switching | `avatar\personas.json`, `/personas` endpoints, Personas page | Setup only picks from this list |
| Persona name | Active persona's `name` (IRIS) | Renaming the PULSE = editing the active persona's name |
| Your profile for her answers | `PULSE\Profile.md` in the vault, read by `bridge.py` (Core section plus keyword sections) | Setup answers go here |
| Boot screen | `index.html` boot lines, shown once per app open | Setup runs after the boot screen |
| Chapter 1 intro | `bn_story.js` `c1_intro` (arrives on first boot) | Needs rewording (see below) |

## Flow (what the screen shows, in order)
Shown only when the save has **no** `setup_done` flag. Each step saves before moving on, so a closed app resumes at the same step.

1. **Welcome** (1 screen): "Hello. Before we start, I need to know who you are." Button: Begin.
2. **Your name**: text box, max 20 characters (same rule as the Case file). Required. Saved as `operator`.
3. **Look**: choose one of the existing PULSE looks from the sprite set. No new images. Saved as the persona's look (or a `look` field on the save; to decide in build, see question Q2).
4. **Persona**: a list of personas. Only IRIS for now. Choose one. Saved as the active persona. Note: a "Customise later" line links to the Personas page.
5. **Name the PULSE**: default "IRIS". Saved to the active persona's name. Required, max 20 characters.
6. **Introduction**: she speaks in the dialogue box (PET voice for system lines, her face for hers). Then the four questions, one per screen, with a short reply line from her after each.
   - Answers are written to `PULSE\Profile.md` (Core section: name, work, sleep pattern, help wanted).
7. **Done**: "Setup complete." Sets `setup_done = true`, then Home opens.
8. **Then**: chapter 1 (Boot) arrives on Home as usual, with the reworded intro.

Everything is skippable only as a whole: there is no "skip" button, because the name is needed for the story. A "Use defaults" option on step 5 (name IRIS) is included.

## Data changes
- Save: new field `setup_done` (bool, default **false** for a fresh save; **true** for every existing save, so your save never shows setup). Migration rule: if the save already has any progress (chapter 1 done, or `operator` set, or level above 1), `setup_done` is set to true.
- Save: `look` (string id of the chosen look), if not stored on the persona (Q2).
- Persona file: the active persona's name and look.
- `Profile.md`: four answers in the Core section. A write path is needed (the bridge currently only reads it; a small write op is part of the build).

## Changes to the story
- `c1_intro` currently says "I've read the setup notes, so I know what to call you. Nice to meet you, {op}." That assumes setup has already happened. Plan: keep chapter 1 **as the first real story scene after setup**, and change the first two lines so they continue from setup instead of repeating it. The "boot count 2" joke stays.
- Chapter 1 is not reset on your real save (it is already done). Setup never runs on your save.

## Build steps (in order, each tested on a scratch copy)
1. Back up `bridge.py`, `index.html`, `bn_story.js`, `sw.js`, `persona.html` to `backup-YYYY-MM-DD\before-setup`.
2. Save fields (`setup_done`, `look`) with defaults and the migration rule. Test: old save stays setup_done true; fresh save false.
3. Bridge op `profile_core` (writes the four answers into Profile.md, Core section, safe text only, no overwrite of other sections). Test on a scratch vault.
4. Setup screens in `index.html` (steps 1 to 7 above), reusing the operator and personas ops. Test in the browser on the scratch instance (port 8091 is not wired to the bridge by default, so this needs the agent's method: a run script that sets ports in the loaded copies, not project files).
5. Reword `c1_intro` first lines in `bn_story.js`.
6. Cache bump `pulse-v40`. Syntax checks.
7. Restart the real bridge once; one GET check. Real save MD5 must not change.

## Difficulty and time
- **Difficulty:** medium. Screens are simple. The careful parts are: the migration rule (never show setup on your save), keeping Profile.md safe to write, and rewording chapter 1 so it reads well after setup.
- **Build time (estimate):** about 1 to 2 weeks of build work done in agent sessions, plus about 1 hour of your testing on the phone.

## Questions for you
- **Q1. Setup for existing installs:** setup never shows on your save. Fine? (My recommendation: yes.)
- **Q2. Look:** which look options? Option A: the existing PULSE look only (no choice yet). Option B: a few looks from the sprite set you already have. I recommend B, with only looks that already exist.
- **Q3. Can the PULSE be renamed later?** Yes, from the Personas page. (My recommendation: yes.)
- **Q4. Skip whole setup?** No skip. Only the "Use defaults" shortcut on the naming step. Fine?
- **Q5. Your answers in Profile.md:** written as plain lines in the Core section, editable in the Vault page. OK?
- **Q6. Start after the boot screen or before?** After (my recommendation), so the boot still plays first.

## Decisions (boss, 2026-11-14)
- **Q1 Yes**, setup stays hidden on your real save. **Plus a test mode:** a "Replay setup (test)" button (Case file on Home or Personas page) runs the whole setup again on demand, so you can test it as a new user. Replay changes only the setup answers, name, look and persona name. It never touches Zenny, levels, chapters, scraps or encounters.
- **Q2 B**: a few existing looks from the sprite set. Design refined later.
- **Q3 Yes**: the PULSE can be renamed later from the Personas page.
- **Q4 OK**: no skip, only the "use defaults" shortcut on the naming step.
- **Q5 For now: do not write the answers to `Profile.md`.** The answers are stored in the game save (field `intro`) and will decide how the PULSE interacts with you. Exactly how is designed later. *(Boss to confirm this reading: "Let the question will determine how the PULSE will interact with user".)*
- **Q6 Yes**: setup runs after the boot screen.

## Build (step 1 onwards)
The bridge op `profile_core` in step 3 is dropped. Save fields are `setup_done`, `look`, and `intro` (the four answers, with keys `name_text`, `work`, `sleep`, `help`). Step 3 becomes "save the intro answers".

When you answer Q1 to Q6 (or say "as recommended"), the build starts with step 1.
