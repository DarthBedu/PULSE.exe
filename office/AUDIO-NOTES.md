# Audio notes (0.9.10, 2026-11-19)

Written by Claude for the boss. All music and sounds are made in code in `nav.js` (Web Audio). Nothing is downloaded,
and every melody was written for PULSE (no tune from any game). Build: web cache pulse-v67, app 0.9.10-standalone.

**I cannot hear audio.** The numbers below come from rendering each track offline in headless Chrome (OfflineAudioContext,
22050 Hz, through the same compressor as the app). They prove nothing clips, nothing is silent and the loops have the right
length. Whether it sounds good is for you to judge on the phone.

## How it is built
- `PAUDIO` (nav.js): one audio graph per page. Music bus (level 0.34) and effects bus (level 1.5) both go into one
  compressor (threshold -14 dB, ratio 6, knee 10) and a master gain of 0.8. Music sits under the effects.
- Voices: lead = pulse wave (12.5 %, 25 % or 50 % duty) with delayed vibrato; bass = triangle; arpeggio = thin pulse;
  drums = noise (kick = sine drop plus a click, snare = noise in the middle band plus a low body, hats = high noise),
  risers = a noise swell that opens up.
- Each looping track: an intro (some voices only), then an 8-bar loop (the alarm: 4 bars). Bars 1 to 4 are the A tune,
  bars 5 to 8 the B tune (the variation); bars 4 and 8 have a drum fill.
- Music and Sound are separate switches (Agent > Persona > Settings). Music ducks to 30 % while the Order menu is open or
  the fight is paused, the whole page's audio pauses when the app goes to the background, and music fades out when the
  page changes. Main plays its quiet `home` track only after the intro and the tutorial are over.

## Tracks
| Track | Where | Tempo | Key | Voices | Intro + loop | Peak | RMS |
|---|---|---|---|---|---|---|---|
| intro | the emergence | 72 | A minor | lead (50 %, slow vibrato), bass, 8th arpeggio, soft hat | 6.7 s + 26.7 s | 0.38 | 0.039 |
| home | Main (very soft) | 66 | C major | arpeggio, bass, lead only in the B half | 0 + 29.1 s | 0.07 | 0.020 |
| story | setup, app tour, story scenes | 100 | D major | lead (25 %), bass, arpeggio, kick + hats | 2.4 s + 19.2 s | 0.32 | 0.031 |
| alarm | the virus alert | 150 | E phrygian | siren lead (glides a tritone up), pulsing 8th bass, kick, snare, 16th hats, a 2-bar riser | 0 + 6.4 s | 0.45 | 0.042 |
| battle | Tensor Grid fights | 152 | E minor | lead (25 %), octave bass, kick, snare, hats; arpeggio in the B half | 3.2 s + 12.6 s | 0.29 | 0.039 |
| battle (build-up) | Compute 75 to 99 % | 152 | E minor | + 16th hats, arpeggio everywhere (louder), a riser each bar | | 0.48 | 0.039 |
| tutorial | the calibration fight | 132 | E minor | the battle tune, softer lead, no snare, no arpeggio | 1.8 s + 14.5 s | 0.12 | 0.022 |
| win (jingle) | a fight won | 160 | C major | lead run up, bass G to C, arpeggio, snare roll | 3.0 s | 0.24 | 0.041 |
| lose (jingle) | a fight lost | 84 | A minor | falling lead with vibrato, bass A F E | 2.9 s | 0.13 | 0.048 |
No track has a silent gap over 1.5 s; every peak is far under 0.95.

## Effects (PSOUND.sfx)
| Effect | When | Peak | Length |
|---|---|---|---|
| tapOk / tapBack | every button (confirm: a two-step blip up; back, cancel, close: a rounder fall) | 0.16 / 0.22 | 0.1 s |
| press | the arrow pad in a fight | 0.07 | 0.04 s |
| shot | Pulse shot (a zap) | 0.25 | 0.12 s |
| charged | the charged shot | 0.28 | 0.4 s |
| hit | you take damage (a crunch) | 0.23 | 0.16 s |
| enemyHit | a virus takes damage | 0.17 | 0.12 s |
| ready | Compute FULL, a charge ready, a tutorial step done (a chime) | 0.22 | 0.34 s |
| cast | a Battle Prompt (a whoosh and a sparkle) | 0.25 | 0.44 s |
| heal, boom | heal pads and prompts, a virus deleted | 0.32, 0.44 | 0.3 s |
| coin | Tokens won (a rising four-note arpeggio) | 0.24 | 0.35 s |
| levelUp | a level up (rising fanfare) | 0.44 | 0.73 s |
| siren | the alert sting (Main, Talk, in the fight) | 0.42 | 0.6 s |
| lock / unlock | Not now locks an item / a virus cleared frees it | 0.21 / 0.16 | 0.2 s |
| error | a wrong tutorial tap, a locked note tapped (a low buzz) | 0.22 | 0.24 s |
| menuOpen / menuClose, pick / drop | the Order menu and its drag | 0.23 / 0.15 | 0.1 to 0.2 s |
| win / lose | the old end sounds when Music is off | 0.44 / 0.16 | 0.7 s |

## The 3 knobs to tune after listening (all in nav.js PMUSIC TRACKS)
1. **Tempo**: `bpm` on each track (for example `battle: { bpm: 152`). Loops stay in time by themselves.
2. **Lead volume**: `leadVol` on each track (0.045 to 0.075 now). Up = the tune stands out more.
3. **Drum level**: `drumLv` inside each track's `drums` (0.35 to 0.75 now). Down = calmer.
Also: the music level against effects is `MUSIC_LV` (0.34) at the top of PAUDIO; a whole track's level is `lv`.

## How to check again
`backup-2026-11-19-tutorial-fix\test\audio_render.py` (run with the mock server from the same folder) prints peak, RMS,
loop length and silent gaps for every track and effect. In a page console: `PMUSIC.render('battle').then(console.log)`.

## 0.9.13 new effects (all original, nav.js PSOUND.FX)
| Effect | When |
|---|---|
| teleWarn | a virus shows its next attack (two rising pips) |
| perfect | a PERFECT guard (a bright sting) |
| combo | a combo bonus (three quick steps up) |
| elite | an elite virus appears (a low swell and a falling call) |
| claim | Main: Claim the waiting rewards (a chime) |
| daily | the daily encounter starts or pays (a short tune; Sound and Music must both be on) |
Not rendered offline this time; please listen on the phone.
