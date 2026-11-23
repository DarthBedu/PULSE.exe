# Plan: native Android PULSE, quiet mode switch, first-open setup

Written 2026-11-14. Plan only. Nothing is built or installed.

## Decisions (boss, 2026-11-14)
1. **Quiet mode:** default OFF. The switch in the menu turns the 23:00 to 07:00 window on.
2. **Android:** native build path approved (Kotlin, Android library installs, model runtime).
3. **Model for the store:** Qwen3 1.7B is the first choice for release (Apache 2.0 licence, so no licence issue for an app store or for friends). Gemma 3 1B stays a fallback because its licence has terms you must pass on to users. **Check the exact licence text before any public release.** Friends first: share as a direct install file (APK), not the Play Store.
4. **Model delivery:** copy the model file from the PC to the phone (no internet request). Fine-tuning comes later; a fine-tuned model keeps the licence of the model it was based on.
5. **Setup questions (first version):** your name, what kind of work you do, when you usually sleep and work, what you want help with most. We discuss the rest later.
6. **Persona:** IRIS is the only persona for now. Users must be able to customise their persona over time (name, look, and later more personas), so the persona list stays open-ended.
7. **Order:** quiet mode (groundwork), then first-open on the PC version, then native phases N-1 onward.

## Priority change (boss, 2026-11-14)
- **Focus on the PC first.** Android is paused: phase N-1 was stopped part-way, and the partial `android\` folder is left in place (not deleted, not built).
- **Test and fine-tune the model on the PC first**, then port to Android.
- Fine-tuning needs tools that are not installed yet (Python training libraries and a few GB of downloads). Each install needs the boss's yes first, and the training data (your chats) stays on this PC.

## Groundwork (step 1, being built now)
- Quiet mode switch, default off. Stored in `Game.json` as `quiet_on` (false for old saves).
- Nothing else changes until the first-open setup is planned in detail.
This supersedes the "wrapper first" idea in `PLAN-ANDROID.md` where they differ: you asked for the app to run natively, AI included.

Time figures are my rough estimates of build effort, not promises. "Your time" is the part only you can do (testing on the phone, answering questions).

---

## Summary table

| # | Item | Difficulty | Build time (estimate) | Your time | Needs your yes first |
|---|---|---|---|---|---|
| 1 | On/off switch for quiet mode | Low | 1 to 2 hours | 10 min to test | No |
| 2 | Native Android app, on-phone AI | **High** | 6 to 10 weeks of build work across several phases | Several evenings of phone testing | Yes: installs and the one-time model download |
| 3 | First-open setup (character, persona and name, introduction) | Medium | 1 to 2 weeks | About 1 hour of trying it | No (but see decision 4) |

Recommended order: 1, then 3 on the PC version (it works for both paths), then 2 in phases.

---

## Item 1: On/off quiet mode

**What it is:** one switch in the menu, "Quiet hours: on / off", and the window stays 23:00 to 07:00 when on.

**Where:**
- `bridge.py`: one saved setting (`quiet_on`, default on, stored in `Game.json`). `game_enc_quiet()` returns False when off.
- `index.html`, `pulse.html`: the menu switch, next to "Encounters" and "Story moments".
- Story beats that use the late hours (`hour: [23, 4]`) are a separate rule and stay as they are.

**Steps:** back up, add the field with a default, add the switch, test on a scratch copy, bump the cache (`pulse-v39`), restart the bridge once.

**Difficulty:** low. **Build time:** 1 to 2 hours.

---

## Item 2: Native Android app with an on-phone AI

### 2a. What "native" means here
The app is a Kotlin Android app. It no longer runs the Python bridge or the web pages. Everything moves onto the phone:
- Game save, encounter rules, story data (`bn_story.js` turned into Kotlin data), to-dos, reminders, health, notes.
- The on-phone AI model for chat and her short comments.
- Storage: the vault copy on the phone (plain files, same layout as `PulseVault\PULSE\`).

The PC stays as the **optional** bigger brain and the place your Obsidian vault lives. Sync between them is a later phase (B-2 in `PLAN-ANDROID.md`).

### 2b. Choosing the on-phone model
Your phone: Samsung S24 (8 GB RAM class). The app must leave room for Android and itself, so aim for a model that uses **under about 1.5 GB of RAM**.

My suggestion, to test in this order:

| Order | Model (quantised, about 4-bit) | Size on disk (approx.) | Why |
|---|---|---|---|
| 1st try | **Gemma 3 1B** | about 0.8 GB | Small, made for devices, Google's MediaPipe LLM runtime supports it directly |
| 2nd try | **Qwen3 1.7B** | about 1.1 GB | Same family as your PC model, so her voice and answers stay closer |
| 3rd try (only if the S24 is smooth) | Llama 3.2 3B | about 2 GB | Better answers, slower; likely too heavy for long chats |

Not recommended for the phone: Phi-4-mini (about 3.8B, too heavy) and anything 7B or bigger.

**Honest limit:** the phone model will answer shorter and simpler than the PC model. Partner mode and "Think harder" stay PC-only. I have not measured any of these on your S24; the first real test decides.

**Runtime:** MediaPipe LLM Inference (Google's Android library) for Gemma and Qwen-style models, or llama.cpp via a JNI build if MediaPipe does not take the chosen model. Both are installs and need your yes.

**Privacy:** the model file must be downloaded once from the internet. That is an outgoing request, which breaks your current rule "the only outgoing request is web search". Options: (a) you approve one download, then the app works offline forever; (b) you copy the model file onto the phone yourself from the PC, so the app makes no request at all. I recommend (b).

### 2c. Phases

| Phase | What you get | Difficulty | Build time (estimate) | Your time |
|---|---|---|---|---|
| N-1 | Empty Kotlin app: home screen, the PET look, boot screen, storage on the phone | Medium | 1 to 2 weeks | 1 evening |
| N-2 | To-dos, reminders with real Android alarms, health, notes, on the phone | Medium-high | 2 to 3 weeks | 2 evenings |
| N-3 | Game: save, encounters, shop, areas, all battles and story (port of the Battle Net rules and story data) | High | 3 to 4 weeks | 2 to 3 evenings |
| N-4 | On-phone model: install, loading, chat, her comments, safe fallback when not loaded | High | 1 to 2 weeks | 2 evenings (speed and heat tests) |
| N-5 | Polish: icon, offline checks, battery and background limits | Medium | 1 week | 1 evening |
| B-2 (later) | Sync with the PC vault and PC model | High | 2 to 3 weeks | several evenings |

Total to a working native app without sync: **about 8 to 11 weeks** of build work, in my estimate. The web version keeps working during this, so nothing is lost while it is built.

### 2d. Risks
- **Porting the game** is the biggest copy job: the battle rules are in JavaScript, and must be reproduced exactly. Mitigation: the Python test scripts already check the rules, so they can be reused as the test set.
- **Reminders in the background** on Android: some phone makers stop background work. The S24 is usually fine, but it needs a check.
- **Model speed and heat:** unknown until N-4.

---

## Item 3: First-open setup

Today, the first open shows the boot screen and then the story starts (chapter 1 "Boot"). You want a proper start:

1. **Character creation.** Your name (the operator name, `{op}`). Then pick a look for the PULSE from the existing sprites. Sprites stay as they are; no new images.
2. **Persona and name.** Choose the persona (today only IRIS is available; the list is built so more can be added). Then name the PULSE (default IRIS). Stored in the save; the story reads the name through `{agent}`.
3. **Introduction.** A short fixed scene where the PULSE introduces herself and asks a few questions about you (what you do, your shift pattern, what you want help with, your sleep rough outline). Answers go to `PULSE\Profile.md` in the vault, which she already reads. Then chapter 1 starts.

**Where it lives:** a first-run flag in the save. The page or screen shows the setup only when the flag is not set. Existing installs (your PC save already has chapter 1 done) skip it. **Your real save is not reset by this.**

**Difficulty:** medium. The screens are easy; the tricky part is the rule that "chapter 1 opens after setup", and the existing chapter 1 lines already say "Nice to meet you, {op}", which assumes the name is known. The intro would need a small rewrite for the new order.

**Build time:**
- PC web version: 1 to 2 weeks (screens, save fields, rewritten intro lines, tests on a scratch copy).
- Native version: the same work again inside phase N-1 to N-4 (about 1 to 2 weeks extra).

---

## Decisions I need from you

1. **Quiet mode:** default on or off when a fresh install starts?
2. **Android:** approve the native build path (Kotlin, installs of Android libraries, and the model runtime)? Yes or no.
3. **Model:** start with Gemma 3 1B on the phone, or with Qwen3 1.7B so her voice matches the PC more closely?
4. **Model delivery:** (a) one approved download from the internet, or (b) you copy the model file to the phone from the PC (no internet request)? I recommend (b).
5. **Setup questions:** which questions should the introduction ask? I suggest only: your name, what kind of work you do, when you usually sleep and work, and what you want help with most. You can add more later.
6. **Persona list:** keep IRIS as the only persona for now, with the list built to take more later?
7. **Order:** quiet mode first, then first-open on the PC version, then native phases N-1 onward?

## Decision: storage on Android (2026-11-15)
The boss chose **SQLite** (through Android's Room library) for the distributed app, with notes that work like Obsidian for long-term memory.
Obsidian itself is not used on Android: it cannot be bundled, and other apps cannot read its vault reliably.

Plan for the notes (to build in a later phase, after N-1 to N-5 are approved to resume):
- **Notes table:** title, body (Markdown text), tags, created and updated times. Notes can link to each other with `[[Note title]]`, and each note shows its backlinks.
- **Search:** SQLite full-text search (FTS5) over titles and bodies, so the agent can recall notes quickly and offline.
- **Memory:** the agent's long-term facts stay in their own table, and each fact can point to the note it came from.
- **Export and import:** a button writes every note as a `.md` file into a folder the player picks (Obsidian can open it), and can read such a folder back in. The app never depends on Obsidian.
- **Privacy:** the database stays in the app's private storage on the phone. Nothing is synced or uploaded unless the player exports it.
- The PC version keeps using the current vault (`C:\Users\haika\Documents\PulseVault`) as it does now.
