# Retro look: proposal (2026-11-18)

> **Applied in 0.9.5 (2026-11-18).** The boss liked the look and asked for different colours: it is now on every
> screen, with 3 new retro palettes (Amber terminal, Game Boy green, Synth dusk) picked in settings > Colour scheme.
> The navy, teal and gold below were the proposal's colours; the palettes now live in nav.js (PTHEME).

Written by Claude for the boss. **Proposal only.** No real screen is changed. The sample pieces are in
`office/style-preview.html` (open it in Chrome on the PC), and in the app: long-press Home > settings > tap the version line
7 times (Developer on) > **Style preview (retro look)**. Back on the phone returns to the app.

## What the preview shows
| Piece | The new look | Animation |
|---|---|---|
| Tab bar | Four chunky tabs, 2 px pixel border, the open tab gold with a gold bar under it | The bar under the tab grows in 4 steps |
| Buttons | Gold (main action), teal (next), red (danger), grey (locked) | Press: a small bounce in 3 steps |
| Dialogue box | IRIS's portrait (the art already in the app) in a cyan frame, gold name, 4-line text box | Letters type in, a blinking block cursor, a blinking arrow when there is more |
| Compute bar | 10 blocks instead of a smooth bar | Fills one block at a time, "FULL!" blinks |
| Battle Prompt card | Dark frame, icon window, gold name strip, damage in the corner | Tap flips the card in 6 steps to show what it does |
| Home status card | Agent name and level, HP and EXP bars, to-dos open, next reminder | none (it is calm on purpose) |
| Page change | A teal wipe across the screen | The wipe covers, the page swaps, the wipe uncovers (0.4 s, 7 steps) |

## The choices
1. **Font:** the phone's own monospace (no download, no new file). On the S24 that is the Android monospace font.
   A real pixel font would look more retro, but there is none in the project and nothing is downloaded.
2. **Borders:** 2 px, square steps at the corners (no round corners), dark navy line inside.
3. **Colours:** the house palette from `office/art/GEMINI-NOTEBOOK-RULES.md`: navy #04121A, panel #0B2B36, outline #0C1022,
   teal #19C3B1, cyan #7DF9FF, gold #FFD23F, alert red #FF4D6D, soft white #E6FBFF. Player side blue, enemy side red.
4. **Screen tint:** a faint teal glow in the middle and slightly darker corners, like an old screen. No scanlines.
5. **Movement:** short and in steps (like old games), never longer than half a second. "Reduce motion" on the phone turns
   every animation off.
6. **Text size:** 13 px at least, 15 px for dialogue; tap targets 44 px, as now.

## What it would cost
- One shared style file for every page (the tab bar, buttons, panels, bars), then each page one at a time:
  Home, Talk, Tensor Grid (menus, loadout, Story list; the battle field itself stays), Agent.
- About one day per page, with a phone check after each. No save, story or game rule changes.

## Please decide
- [ ] Approve the look as it is, or say what to change (font, corners, tint, colours, the animations).
- [ ] Which page first? Claude suggests Home (it is the first thing you see after the intro).

Nothing is changed on the real screens until you approve.
