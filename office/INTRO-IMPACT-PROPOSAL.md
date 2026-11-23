# Intro impact: proposal (2026-11-18)

Written by Claude for the boss. **Proposal only: no story text is changed.** The words in `index.html` (EPILOGUE, INTRO) and
`office/STORY.md` stay as they are. Every option below changes timing, order, screen effects or sound only.

## What the intro is today (first open, 0.9)

| Part | What you see | Taps before it ends |
|---|---|---|
| Splash (03.1) | "PULSE", three start-up lines 0.55 s apart, "Connected", then it fades | 0 to 1 |
| The Emergence (02.1) | 14 boxes, one sentence each; IRIS's face is shown from the first box | 14 |
| Agent setup 1 to 5 | your name, her name, "may I know more", interests, gender, age, persona, Brief News, "I could not connect" | 9 to 10 |
| Virus detected | Trojan portrait, CNX | 1 |
| Sandbox tutorial | 6 steps, each opens with a text box first | 6+ |

So a new player taps about **25 boxes before the first move** in a fight. Every box looks the same (same panel, same
fade-in, same sound: none), so nothing stands out: the history, IRIS's name and the virus alarm all land with the same weight.

## Options, smallest effort first

### 1. Splash with a pulse and a sound (small, about 1 hour)
- The "PULSE" word beats once like a heartbeat (scale 1.0 > 1.08 > 1.0) as each start-up line appears; a short 8-bit tick
  per line (the battle page already makes square-wave sounds), and a two-note chime plus a white flash on "Connected".
- Then a hard cut (not a slow fade) to the first Emergence box.
- Honours "reduce motion" (no flash, no scaling). Sound only after the first tap if the phone blocks autoplay.
- Gain: the app feels alive in the first 3 seconds. Risk: none; no text, save or bridge change.

### 2. Pace The Emergence as five eras, not fourteen boxes (small, 2 to 3 hours)
- Same 14 sentences, same order, but grouped under five big year stamps: **1950**, **AI Winters**, **2012**, **2017**,
  **Now**. The year appears large first (a typewriter "stamp" with a click), then the sentences type in under it,
  two or three per screen, and the next one types itself after a short pause (tap still skips ahead).
- Taps drop from 14 to about 5. Skip stays.
- Gain: it reads like a short trailer instead of a slideshow. Risk: low; the text array is untouched, only how many
  lines `suLines` shows per screen.

### 3. A real reveal for IRIS (medium, half a day)
- During The Emergence her portrait box shows static or a dark silhouette instead of her face (the PET system panel
  style already exists). Her face stays hidden until the line "I am **IRIS**, your guide in this new world."
- On that line: the screen glitches for 0.3 s, the static clears into her face (smug or happy), her name types in large
  gold letters, a rising chime plays, and the phone vibrates once (short).
- Gain: the one moment the whole intro builds to finally lands. This is the biggest lift for the effort.
- Risk: low. Needs one new face state ("hidden") in the setup box and a short animation.

### 4. Make the virus break in, and open the tutorial with action (medium, half a day to a day)
- On "Wait, I could not connect to the internet...": the setup panel shakes, a red ALERT bar slides in, the PET system
  voice beeps twice, her face switches to surprised, then the Trojan portrait bursts in (scale up from the centre).
- CNX then goes straight into the Sandbox with the new page transition (Goal 2), and a "WARNING: VIRUS" banner.
- In the Sandbox, the Trojan dashes once (harmless, the player cannot be hurt) **before** Step 1's text, so the first
  thing in the fight is something happening, not a box. Then the step box opens over the battle (the 2026-11-18 sheet).
- Gain: the move from talking to fighting feels like an emergency, and the first fight starts with action.
- Risk: medium. The tutorial step order and the tutorial Trojan's first move change (battle code), not the text.

### 5. Fewer screens before the first fight (bigger, about a day, needs the boss's yes)
- Order today: Emergence > your name > her name > about you (interests, gender, age) > persona > Brief News > virus.
- Proposed: Emergence > your name > her name > Brief News > virus > **Sandbox fight** > back on Home, she says
  "Now that it's quiet, may I know more about you?" and asks interests, gender, age and persona there.
- About 5 screens move to after the first fight; the words stay the same. Total screens before the first move drop
  from about 25 to about 12 (with option 2: about 9).
- Risk: higher. The setup steps are saved one by one (`setup_step` in the game save, `PhoneGame.kt` decides the next
  step). The order change touches the phone's game rules and its unit tests, and a half-done intro must still resume
  correctly. The battle save (`battlenet.save.v3`) is not affected.

## Recommendation

Do **3 (IRIS reveal)** first, together with **1 (splash)** and **2 (five eras)**: about one day of work in total, no
change to the save or the game rules, and it fixes the main problem (nothing stands out, and her name has no moment).
Then do **4** so the hand-over from the story to the fight feels urgent.
Keep **5** for later: try 1 to 4 on the phone first; if the intro still feels long before the first fight, move the
"about you" questions after the Sandbox then.

All options keep the text, respect "reduce motion" on the phone, and add no network use.
