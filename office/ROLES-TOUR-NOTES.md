# Roles, tour, virus alert, audio, text speed (0.9.9, 2026-11-19; flow and tutorial updated 0.9.10)

Written by Claude for the boss. Build: web cache pulse-v66, app 0.9.9-standalone, versionCode 23.
Backups of every changed file: `backup-2026-11-19-roles-tour` (tests, results and screenshots in its `test\` folder).

## Who does what
| | IRIS | Your Agent (the name and look you made) |
|---|---|---|
| Job | Helps you **use PULSE**: how the app works, the Tensor Grid, the app tour, help sorting the Library | Runs **your day**: to-dos, reminders, notes, the day log |
| Where you see her / it | The emergence and the setup, the app tour, the Tensor Grid tutorial and its pop-ins, story scenes, the Sandbox line, the Library's sort hint | Main (portrait and line, the **Today panel** and its 4 quick actions, the toast after a quick action), Talk (chat), the virus alerts, Agent page |
| Portrait | Her 2D pixel model (`iris_px_south.png`), blinks and talks | Its pixel look from the creator |
- Talk is chat with the Agent: the page uses the active persona's name and look everywhere; IRIS is not named on Talk at all (checked in the code).
- The emergence (13 lines) says it: line 5 (IRIS helps you use PULSE), 11 (an Agent with its own persona, on her thinking model), 12 (your Agent runs your day). Marked "check" in the vault.

## Intro order
Splash > the emergence > **ready check** ("Ready to set up your name and your Agent?" Yes / Not yet; Not yet: IRIS waits 4 s and asks again; Yes is needed) > IRIS: "you can change it later in the Agent menu" > your name > the Agent's name, about you, look, persona, voice > Brief News (blocked) > **app tour** > the Trojan's **virus alert** (Port In only) > the Sandbox tutorial (unskippable) > Main.
- **0.9.10 (checked in the code and in Chrome):** tour > ALERT > Port In > the tutorial fight with nothing in between: the setup screen is not shown again after the tour, the alert's dim stays up after Port In until the fight page opens (no Main frame), and the Tensor Grid page opens straight on the fight (no menu frame). The tutorial Trojan's alert has no Not now and never locks anything. The alert shows once per run.
- **Closing the app mid-flow:** during the tour or the alert (before Port In): the save is still on the last setup step, so the tour (if not done) and the alert come again. After Port In: setup is done but chapter 1 is not, so Main opens the tutorial straight away (no alert again) until the tutorial's end marks chapter 1. Old saves were marked done by the phone long ago, so they never see it. (Before 0.9.10 Main marked chapter 1 done in that case and the tutorial was skipped.)
- The ready check sits at the start of the name screen, so it also comes back if the app was closed there.
- Change later: Agent > Persona, new **Operator** block at the top (your name, free), and each persona's name, look and voice (name and voice changes keep the 1000 Token rule; the look is free).

## App tour
- 7 steps (bn_story.js `tour`): start, Main, Talk, Agent, Shop, Tensor Grid, end. Each tab lights up (gold frame, not dimmed); the rest of the screen is dimmed; IRIS's box sits on the other half of the screen from the tab, so it never covers it.
- **Skip tour** on every step but the last. Runs once per save: new optional save field `story.tour_done` (old saves with setup done get it marked; Developer reset and Replay setup clear it). Story log: "The app tour".
- Replay: Main > More > **Replay app tour**, or Agent > Persona > **Replay app tour** (same words since 0.9.10) (opens Main with `?tour=1`).

## Tensor Grid tutorial
- 7 steps now: move, Pulse shot, charged shot, **Compute** (points at the real COMPUTE button, box without the portrait), a Battle Prompt, **Order** (new), delete the Trojan. Still no Skip.
- Order step: tap ORDER, move one prompt (drag or the arrows), Close. Closing without a move: IRIS says to move one first. If the hand has fewer than 2 prompts, a tutorial-only Cannon is put in the hand (fight only: not saved, not in the bag, no Tokens).
- Every step: the box goes to the top when the target is in the lower half (the controls), else to the bottom; the dim has a hole over the target, so the target is never dimmed or covered.
- **0.9.10 the pause rule:** every step pauses the fight (the Trojan does not move or attack, no timers, no Compute fill) until the player uses the lit control of that step. IRIS's box shows each step **once**: when she has finished, OK, a tap on the box or the lit control itself hides the box and its dim together; it never comes back on a timer or a tap (the old "Step N: ... tap me to read it again" pop-in is gone). Another control does nothing; the first wrong tap of a step shows one short hint ("Not that one... use the lit ...", 2.6 s, with a low buzz), then never again in that step. What the lit control does: arrow pad (you move), Pulse shot (fires), hold Pulse shot (the charged shot; a short tap gives the "hold it longer" hint), COMPUTE (only the bar fills, then the next step), a Battle Prompt (fires), ORDER (the menu; move one, Close), and the last step: the first control starts the real fight (the Trojan dashes). Between steps a 0.7 s beat, still paused. HP to zero (only possible in the last step): HP back and one short line, the box is not shown again.

## Virus alert and locks
- 0.9.10: the portrait in the alert box is the **current Agent**, drawn with the same agent_look.js render as Main (whole-number scale, centred, waits for the look files if they are still loading). The cut-off picture was Main's fallback drawing the old IRIS sheet's 480 px frame uncut into the 144 px canvas when the look files were not loaded yet. Alert text is 14 px and the lines are shorter (labels cut to 24 letters): every alert fits the 4 lines at 360 and 412 px.
- Main and Talk: the screen dims, an **ALERT!** bar slides in at the top and a sector bar at the bottom (pixel stripes, palette colours), the alarm music plays, the virus slides in from the left to the middle, then **your Agent** says what is attacking what and asks you to exterminate it: **Port In** or **Not now**. No more screen shake (the in-fight alert lost its shake too; hit shakes stay).
- **Not now**: the phone locks ONE note or reminder (a reminder of that virus first, else one at random). Lock only: never deleted or changed. At most 1 lock per virus and 3 at once. No notes or reminders: nothing is locked and the Agent says so. No answer (the alert times out): plain Later, nothing locked.
- A locked item shows a lock and "Locked by a virus: clear it in the Tensor Grid." (Main Library, Main Today list for reminders, Agent > Memory notes list; it does not open). The reminder alarm itself still rings (safety).
- Unlocked when that virus is beaten. Also ends by itself when the virus can no longer be fought (a wild one after 24 h, others after 7 days), so nothing stays locked for ever.
- Save field `locked_items` (optional; old saves load with none). The Trojan in the intro: no Not now, no lock.

## Audio (all original, Web Audio in nav.js, nothing downloaded; 0.9.10 redesign: see office\AUDIO-NOTES.md)
| Sound | When |
|---|---|
| intro | the emergence |
| story (soft) | the rest of the setup and the briefing, story scenes on Main, Talk and Tensor Grid; fades out at the end |
| alarm (tense, short loop) | the virus alert |
| battle (energetic loop) | every fight, the tutorial too; quieter while the Order menu is open or the fight is paused |
| win / lose jingles | end of a fight (Music on); the old effects with Music off |
| tap | every button: a short rise; Back, Cancel, Close, Later, Not now, Skip a lower fall (Sound on). The fight's own controls keep their battle sounds |
- Music starts only after the first tap, pauses when the app goes to the background, fades out when the page changes (the next page starts its own).
- **Music** and **Sound** are separate switches (Agent > Persona > Settings; Music and Sound buttons on the emergence screen).

## Text speed
- One speed for every dialogue box, Talk's typed lines and the briefing: **Normal** = the intro's speed (34 ms a letter). Slow 55 ms, Fast 20 ms. Agent > Persona > Settings > Text speed (this device, `pulse_text_speed`).

## Checked
Unit tests: see TASKS.md (new RolesTourTest: tour field, lock and unlock, no items, max 3, expiry, setup not done). Headless Chrome 360x640 and 412x915: 118 of 118 checks (`test\roles_tour_results.txt`).

## 0.9.11 changes (2026-11-19)
- No health numbers anywhere: the Agent runs to-dos, reminders, notes and the day log. Emergence line 12 and tour T2 changed (check).
- Tour T3 now says "remember something about you" (Talk's Remember / "note:" saves a memory fact, not a note); T5 says prompts are used up when cast (check).
- Settings (Text speed, Music, Sound) and **Replay app tour** moved from Agent > Persona to the new **Agent > Settings** tab (plus Colour scheme, 11 schemes).
- IRIS help button on every page (top right): IRIS explains each part of the page; not part of the story. Details: `office\HELP-SETTINGS-NOTES.md`.

## 0.9.12 Phase 1 changes (2026-11-19): no more virus locks, five-beat intro, optional tour
Details and numbers: `office\PHASE1-NOTES.md`.
- **The "Virus alert and locks" part above is history.** A virus never locks, hides or blocks a note or reminder. Old saves:
  every lock is released on load (the field `locked_items` stays, always empty; PhoneGame.kt `releaseLocks`). No lock icons
  or lock lines anywhere (Main Library, Main Today list, Agent > Memory). Reminders ring on time as before.
- **QUARANTINE:** the alert (Main and Talk) has **Later** and **Port In**, the same size and look. Later, or no answer:
  the virus waits in the Tensor Grid (a cosmetic "QUARANTINED" badge on its button there, game only), and the next real
  fight within 24 h starts with up to 2 Compute steps less (used once, then gone). Clearing a virus pays +10 Tokens
  ("Cleared: +10 Tokens"). At most **one alert a day**; Agent > Settings > **Virus alerts: Off** = no pop-ups (viruses still
  show in the Tensor Grid). The tutorial Trojan keeps Port In only. The Agent's Later line: "Okay, {op}. It waits in the
  Tensor Grid. Your notes and reminders are safe. Clear it later for a bonus."
- **Intro order now:** Splash > the 8-line hook > "Ready to set up?" > your name > the Agent (name, about you, look, persona,
  voice) > **one real action** (new setup step `action`: your first to-do or reminder, +10 Tokens once, Later skips) >
  Brief News > the Trojan ALERT (Port In only) > the tutorial fight (unskippable, paused per step) > Main.
- **The app tour is optional:** no tour before the Trojan any more. The first time Main opens after the tutorial fight,
  IRIS asks "Want a quick tour of the app?" Yes runs it; Later skips it. Both mark `story.tour_done`, so she asks once.
  Replay: Main > More and Agent > Settings (unchanged). The tour's last line no longer bridges to the Trojan.
- **Closing the app mid-intro:** it resumes at the saved setup step (the action step too; if the reward was already
  given, the step just moves on). Old saves with setup done never see the new intro (`story.first_action` = true).
- **Text speed:** Slow / Normal / Fast / **Instant** (all at once). A tap on a box that is still typing finishes the line
  (every DLG4 box, Talk's bubbles, the help box).

## 0.9.13 Phase 2 changes (2026-11-19)
- Roles unchanged: the Agent's lines on Main now also cover "Waiting for you", the day bar and its scan, "While you were away" and the welcome back (gain-only words, never "you missed", never asks why). IRIS only helps: the tutorial's new telegraph step, the unlock lines in fights, the help steps.
- Tour: the Tensor Grid step now says "A daily encounter waits there too; the Sandbox is for practice." (check). The other tour lines are still accurate.
- Tutorial: 8 steps (new step 7 "Step out of the lit lane"; the finish text now talks about the red lane and its bar). Still unskippable, paused until the right tap, one-time box, cannot be lost.
