# Phase 1 (0.9.12, 2026-11-19): what changed

Written by Claude for the boss. Build: web cache pulse-v69, app 0.9.12-standalone, versionCode 26.
Source: the engagement research (Claude project doc "engagement-research-2026-11-19.md"), Phase 1 only.
Backups of every changed file: `backup-2026-11-19-phase1` (browser checks, mock server and screenshots in its `test\` folder).
Not built (Phase 2 / 3): telegraphed attacks, real-data fuel ratios, daily encounter, offline trickle, new story chapters.

## 1. Juice pass (Tensor Grid fights)
All the numbers are in ONE object at the top of the effects code in `battlenet.html`: `const JUICE = {...}` (search
"THE JUICE PASS"). Change a number there, rebuild, done. Times are seconds, sizes are canvas pixels (the 600 x 400 field).

| JUICE part | Value now | What it does |
|---|---|---|
| `strongAt` | 30 | damage from 30 up is a strong hit (also: charged shot, Cannon / Spread rows, any hit right after a Battle Prompt cast, the deleting hit) |
| `hitStop` | weak 0.05, strong 0.10 | the fight freezes this long on an enemy hit |
| `flash` | weak 0.06, strong 0.10 | the hit sprite flashes white |
| `shake` | weak 2.5 px / 0.10 s, strong 9 px / 0.22 s, hurt 5 px / 0.18 s | screen shake on hits only (never on the virus alert) |
| `particles` | weak 6, strong 24, finish 30; life 0.25-0.5 s; speed 70-230; size 2-4 px | square pixel bits in palette colours |
| `numbers` | weak 20 px, strong 30 px, hurt 22 px; rise 44 px/s; life 0.85 s; pop 0.12 s | damage numbers float up from the hit point (gold weak, light strong, red when you are hit) |
| `rate` | perSec 4, mergeT 0.5 | normal (weak) attacks give at most 4 feedback events a second; the rest add their damage to the newest number |
| `compute` | pulse 0.9 s, pop 0.25 s | COMPUTE button: a pop when it becomes ready, then a slow glow pulse |
| `hurt` | time 0.28 s, alpha 0.5 | the red edge (palette alert colour) when you are hit |
| `finish` | delay 0.45 s, ring 0.4 s | win / lose: a last burst and a short white flash, then the jingle after 0.45 s |
- Sound: the hit sound is called in the same moment as the picture (same frame, well under 12 ms). Shot, cast, hit,
  Compute ready, coin: the existing nav.js effects (no new sound was needed).
- Tutorial: the pause rule is kept. The enemy's own timers and moves stay frozen while a step waits; only the hit's own
  flash, number and bits play out.
- Speed: headless Chrome holds about 60 fps with hits every 3rd frame (the checks). Please feel it on the S24+.

## Reduce motion (Agent > Settings)
- On: no shake, no hit-stop, no particles, no flashing (also no blinking Compute blocks, no blinking hurt sprite, a steady
  "about to attack" tint instead of a blink); damage numbers still show and just fade; page changes are short (0.1 s);
  every CSS animation on every page is cut to nothing (`html.rmotion`).
- Default: follows the phone's own "reduce motion" setting; otherwise off. Kept on this device (`pulse_reduce_motion`) and
  in the game save (`reduce_motion`). Code: nav.js `PMOTION`.

## 2. The default PULSE
- Compute full and no usable Battle Prompt (none left, or every one greyed out): the COMPUTE button says **PULSE** and a
  tap fires a weak shot down your row: 1 damage (`PULSE_DMG`), nothing is used up, the Compute fill is spent. Code:
  battlenet.html `firePulse()`.
- With prompts: unchanged (the first usable one in the Order is cast and used up).
- "NO BATTLE PROMPT" is gone from the fight, the help, the shop help and the tutorial end text.

## 3. Quarantine (replaces the virus locks)
- **Nothing of yours is ever locked.** Old saves: every lock is released when the save loads (`locked_items` emptied,
  `locks_released` counts them); the notes and reminders were never changed. No lock icons or messages anywhere.
- The alert (Main and Talk): **Later** and **Port In**, same size and look. No scary words ("showed up by", "hanging
  around", "Port In now, or Later?").
- **Later** (or no answer before the alert times out): the virus waits in the Tensor Grid with a small glitchy
  **QUARANTINED** badge on its button (the game only). The next real fight (not the tutorial or Sandbox) within 24 h
  starts with **2 Compute steps less** for the first 12 h, **1** for the next 12 h (the bar starts below empty and shows
  0 %), used **once**. Clearing that virus removes it.
- **Clearing any virus pays +10 Tokens** on top of the fight's pay, shown as "CLEARED: +10 TOKENS" and "Cleared: +10
  Tokens" in the report.
- **One alert a day.** More viruses can still come; they only wait in the Tensor Grid. **Virus alerts: Off** (Agent >
  Settings): no pop-ups at all.
- The tutorial Trojan: Port In only (unchanged).
- Numbers: PhoneGame.kt `QUAR_STEPS` 2, `QUAR_HOURS` 24, `CLEAR_BONUS` 10, `ALERTS_PER_DAY` 1.

## 4. The five-beat intro
1. **Hook**: the emergence, 8 lines (was 13), then "Ready to set up?" Yes / Not yet. New lines:
   1. Hello there...
   2. I am **IRIS**, the first **PULSE** agent: a personal assistant program, living in your phone.
   3. My job is simple, {op}: I help you use **PULSE**. How it works, the Tensor Grid, where things go.
   4. But something is wrong. Parts of my save file are torn, like pages pulled out of a book.
   5. When a program breaks inside, the trouble shows up in the **Tensor Grid**, as viruses.
   6. You **Port In** there, and an agent fights for you. That agent should be yours: your own **Agent**.
   7. Your Agent runs your day: to-dos, reminders, notes and the day log. I show you around.
   8. Let's wake your Agent up. It will want to know who you are.
2. **Operator name.**
3. **Agent creator**: name, about you (interests, optional gender and age), look, persona, voice (unchanged).
4. **One real action** (new setup step `action`): the Agent asks for one to-do or reminder in your own words. Buttons:
   Later (skip, no penalty), Use example ("Tidy my desk", one tap), Reminder (rings in 1 hour), To-do. Saved for real,
   then "+10 Tokens" shown at once (once: `story.first_action`), and IRIS says in one line what real actions do. It never
   asks for health information.
5. **Brief News** (kept: 3 short lines), the **Trojan ALERT** (Port In only), the **tutorial fight** (unskippable,
   paused per step). Its end has one teaser line: "Something is hiding in the **Memory sector**...". "Go to Main" /
   "Back to menu" as before.
- After the fight, the first time Main opens: IRIS asks "Want a quick tour of the app, {op}? It takes about a minute."
  **Yes** runs the old tour; **Later** skips it. The tour is no longer forced before the Trojan; its last line no longer
  leads to the Trojan. Replay: Main > More and Agent > Settings.
- **First-visit tips**: the first time each page opens, a small IRIS tip points at its "?" help button (once per page).
- Resume: closing the app mid-intro resumes at the saved step. Old saves with setup done never see the new intro.
- Story log: the emergence shows the 8 lines; Agent creation has the action lines; the app tour has the offer line;
  the tutorial has the teaser.

## 5. Local funnel log (never leaves the phone)
Optional save field `funnel` (PhoneGame.kt; Developer reset clears it):
| Field | Meaning |
|---|---|
| `steps.<hook / name / agent / action / fight>` | `start`, `end` (ms) and `secs` of each intro beat and the tutorial fight |
| `open`, `closed_at` | the beat that was started and not ended; `closed_at`: where the app was last closed before finishing |
| `first_action_at` | the first real action (the intro's to-do or reminder) |
| `first_win_at`, `first_cast_at` | the first win, the first Battle Prompt cast |
| `first_day`, `day3_at` | the first session's day; the first return on day 3 or later |
| `sessions`, `fights` | counts per day, the last 14 days (a session = one app run) |
Shown in the Developer section (long-press Main, tap the version 7 times): a small read-only table and **Copy funnel log**.

## 6. Text speed and Skip
- Text speed: Slow / Normal / Fast / **Instant** (Agent > Settings). A tap on a box that is still typing shows the whole
  line at once: every 4-line box (intro, tutorial, story scenes, help, alerts), Talk's bubbles.
- Story log: each scene has **Skip** (jumps to its end). Replayed scenes on Main, Talk and Tensor Grid keep their Skip.

## Checked
- Unit tests: 134 pass (new Phase1Test 6: Later gives the handicap once and it recovers, clearing pays the bonus and
  ends the handicap, one alert a day, Off, the first real action and the new step, ui fields, the funnel log; RolesTourTest:
  an old save with locks is released, data untouched, Later never locks).
- Headless Chrome 360 x 640 and 412 x 915: 254 of 254 checks (`test\p1_checks.py`, mock `test\p1_mock_server.py`).
