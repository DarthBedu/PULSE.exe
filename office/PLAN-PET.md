# Plan: IRIS as a real PET, and an Android app

Written 2026-11-13. This is a plan only. Nothing here is built yet.
Two projects: **A** makes Battle Net a proper game tied to your real day. **B** turns PULSE into an Android app that also works away from home.
They fit together: everything built in A carries over into B unchanged.

## The idea in one paragraph

Like a PET in Mega Man Battle Network: IRIS lives in the device, she is your assistant *and* your agent.
Your real life feeds the game (finish a to-do, she gets stronger), and the game feeds your real life
(a "virus" shows up on an overdue reminder, and beating it is how you clear it). You open the app for
a reason, and she gives you a reason to come back.

## What exists today

- `battlenet.html`: a working grid battle (3x3 panels, buster, chips, a chip folder, enemy waves, a boss,
  IRIS as the fighter, her comments during the fight). Save data sits in the browser on the phone.
- `pulse.html`: the assistant (to-do, reminders, health, notes, documents, partner mode).
- `godot/`: **Godot 4 Native PET Engine** (2026-11-21). Native 60/120 FPS 3x6 Tensor Grid arena with panel states, charge shot, chip selection, and avatar lip-sync, connected to the local background daemon. See `office\PLAN-GODOT.md`.
- The two do not know about each other. That link is the main thing missing.

---

## Project A: the PET game

### A1. The loop (what you do every day)

| Real life | In the game |
|---|---|
| Tick a to-do | Zenny (money) and a little EXP for IRIS |
| Finish a reminder on time | A chip drop |
| Log weight, a workout, a day log | Streak bonus: HP up for the day |
| Overdue to-do or missed reminder | A virus "infects" it. Fight it, or it stays marked |
| Go to bed on a night-shift day, rest day | IRIS recovers HP (she tells you to rest, and it counts) |

Rule: the game never blocks the assistant. You can always tick a to-do the plain way. The game is the reward, not the gate.

### A2. Random encounters

- While you are in the app, IRIS sometimes says "Virus detected in your To-do list. Jack in?" You can say later.
- Encounters come from real things: an overdue item, a reminder you snoozed three times, a long gap without a log.
- Limit: a few per day, never during quiet hours or while you are typing. Off switch in the menu.
- No model needed. The app picks these by rule, so they are fast and never invented.

### A3. Areas (the "Net")

Each part of your life is an area with its own viruses and chips:

| Area | Comes from | Feel |
|---|---|---|
| Home page | the assistant itself | safe hub, shop, chip folder |
| Task Net | To-do and reminders | most battles happen here |
| Body Net | health numbers, workouts | endurance fights, HP upgrades |
| Memory Net | notes, documents, day logs | puzzles and rare chips |
| Work Net | your shift roster (when the planner is built) | boss on the last night shift of a block |
| Undernet | story only | hard optional fights |

### A4. Story

Short chapters, unlocked by real progress, not by grinding. Draft outline:

1. **Boot.** IRIS wakes up on the PET. Tutorial fight. She learns your name.
2. **First infection.** Viruses appear in the Task Net. You learn chips and the folder.
3. **The Glitch.** Something is corrupting her memory files. First boss.
4. **Night Shift.** A boss that only appears during a night-shift block.
5. **Undernet.** Who is sending the viruses? A rival agent.
6. **Core.** Final boss. Ending, then free play with harder waves.

Story text is written by me and fixed, so it is consistent. The local model only adds her small live comments, like now.
Each chapter needs: 1 new enemy type, 1 boss, a few chips, about 10 lines of dialogue.

### A5. Progression

- IRIS level, HP, buster power. Chips with rarities. A shop that takes Zenny.
- Style change later (like MMBN): her look and bonus change with how you live, for example
  "Guts" if you log workouts, "Custom" if you clear to-dos early.
- Save data moves from the browser into the vault (`PULSE\Game.md` or a small JSON file) so it survives and syncs.

### A6. Art needed (from Gemini, through you)

Per chapter: 2 or 3 virus sprites, 1 boss, chip icons, 1 area background. I would write a request file for each,
the same way as the portrait animations. The first slice (A-1 below) needs no new art.

### A7. Build order for A

| Step | What you get | New art? |
|---|---|---|
| **A-1** | The link: to-dos and reminders give Zenny, EXP and chips. Save moves to the vault. A PET home screen with her stats. | No |
| **A-2** | Random encounters from overdue items, with the limits and off switch. | No (reuses current viruses) |
| **A-3** | Areas and the shop. | Backgrounds |
| **A-4** | Story chapters 1 to 3 with the first boss. | Yes |
| **A-5** | Chapters 4 to 6, style change. | Yes |

Each step is usable on its own. Stop after any of them and nothing is half-built.

---

## Project B: the Android app

### B1. What "an app" gives you that the current page does not

| Today (web page over Tailscale) | As an Android app |
|---|---|
| Works only while the PC is on and reachable | Works anywhere, with or without the PC |
| Reminders ring only while the page is open | Real alarms and notifications |
| Uses the PC's model only | A small model on the phone when away, the PC's model when it can reach home |
| Vault lives only on the PC | A copy of the vault on the phone, kept in sync |

### B2. The shape

```
        Phone (the PET)                         House PC
  +------------------------+            +------------------------+
  | App (same pages inside)|  Tailscale | bridge + Ollama        |
  | small on-phone model   | <--------> | bigger, faster model   |
  | copy of the vault      |   sync     | the vault (Obsidian)   |
  +------------------------+            +------------------------+
```

- **At home or reachable:** the phone uses the PC model (better answers), like now.
- **Away or PC off:** the phone uses its own small model. Tools (to-do, reminders, health, the game) keep working
  because they never needed the model.
- **Sync:** changes made on either side are merged when the two can see each other.

### B3. The honest parts

- **The phone's model will be weaker than the PC's.** The PC model is already the limit you felt today. On the phone,
  expect a 1B to 3B model: fine for short chat and her comments, not for partner mode. Partner mode and "Think harder"
  stay PC-only. I have not measured any model on your S24; that needs a real test before promising speed.
- **Sync is the hard part, not the model.** Two copies of the same notes can conflict. The plan avoids that by design:
  her files become append-only lists with one line per event, which merge cleanly. Your own notes are synced as whole files, newest wins.
- **I cannot test on your phone.** Every step needs you to install a build and tell me what happened.
- **It needs installs on your PC** (Android build tools, a few GB). That is beyond "Ollama, Python, firewall", so I will ask before each one.
- **Cost:** none required. No Play Store account is needed; the app is installed directly on your own phone.
  The free route for vault sync is Syncthing (PC and phone talk directly over your own network). Obsidian's own Sync is paid.

### B4. Build order for B

| Step | What you get | Risk |
|---|---|---|
| **B-1** | A real app wrapper around today's pages. Icon, full screen, real notifications and alarms. Still needs the PC. | Low |
| **B-2** | Vault copy on the phone and sync with the PC. Tools work offline. | Medium (sync) |
| **B-3** | Small on-phone model for when the PC is unreachable, with automatic switching. | Medium (speed unknown until tested) |
| **B-4** | Cross-sync of chat and memory: what you tell her away from home reaches the house model. | Medium |

B-1 alone already fixes your biggest daily gap: reminders that ring when the app is closed.

### B5. Privacy rules stay the same

Nothing goes to the internet. Phone and PC talk only over Tailscale or your home network. The on-phone model runs on the phone.
Web search stays the only outgoing request, and only when you turn it on.

---

## Recommended order

1. **A-1 and A-2** first. They work in the app you already have, need no new art and no installs, and make it feel like a PET this week.
2. **B-1** next. Real notifications are the most useful single change for daily use.
3. Then alternate: story chapters (A-3 onward) as art arrives, and B-2 to B-4 as you have time to test on the phone.

## Decisions I need from you before building

1. Start with A-1 and A-2 (the game link and random encounters)? Or start with the Android wrapper?
2. Encounters: how many per day feels right, and what are your quiet hours?
3. Story: keep the draft outline above, or do you have your own story idea?
4. Android: are you fine with me asking to install the Android build tools on this PC when we reach B-1?
5. Sync: free Syncthing, or do you already pay for Obsidian Sync?
