class_name TypeScale

## One shared text-size scale for every screen (2026-11-26).
## Units are viewport units: the game is 480 units wide, so on a 1080x2340 phone 1 unit is about 2.25 px
## (about 0.89 sp at 400 ppi). Use only these steps. In .tscn files write the number (they cannot use a const).
##
##   CAPTION 13  tags, meta lines, units, small status text. The smallest size for anything the player must read.
##               (UiFloor raises any smaller label to this at run time.)
##   LABEL   14  HUD readouts (HP, timers, compute %), button text, field titles. Smallest button text (UiFloor).
##   BODY    15  sentences: dialogue, chat, descriptions, tips. This is the theme default (pulse_theme.tres).
##   SUBHEAD 18  section titles and big call-to-action buttons.
##   TITLE   24  screen and sheet titles.
##   DISPLAY 32  big banners and numbers.
##
## Why these numbers: body 15 is about 13.4 sp, above Apple's 11 pt minimum and close to Android body text;
## 13 is the floor already used by UiFloor, so nothing gets smaller than today.
## Debug-only panels (DBG, tuning, field debugger) are not part of the scale.

const CAPTION: int = 13
const LABEL: int = 14
const BODY: int = 15
const SUBHEAD: int = 18
const TITLE: int = 24
const DISPLAY: int = 32
