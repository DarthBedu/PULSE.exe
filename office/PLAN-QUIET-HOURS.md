# Plan: remove the quiet hours (not yet built)

Written 2026-11-14. Plan only. Nothing is changed yet.

## What you asked
"Put in plan to remove 07:00 - 23:00". The quiet hours in the app are **23:00 to 07:00** (no encounters or story moments in that window). I read your note as "remove the quiet hours". If you meant something else, tell me before anything changes.

## What it touches
1. `bridge.py` line 722: `ENC_QUIET_FROM, ENC_QUIET_TO = 23, 7`. Setting both to the same hour turns the window off. The check is `game_enc_quiet()` (about line 1320), which refuses encounters with reason `quiet` (line 1342).
2. `index.html` line ~1003 and `pulse.html` line ~3024: both read the quiet hours from the bridge's `enc` rules. Once the bridge sends no window, they need to skip the check. Check the "quiet" hint text too.
3. The late-night story beats use `{ hour: [23, 4] }` (`bn_story.js`, lines 715, 764, 781). These are story moments, not encounters. Keep them unless you say otherwise.

## Steps
1. Back up `bridge.py`, `index.html`, `pulse.html` to a new `backup-YYYY-MM-DD` folder.
2. Change the bridge so the window can be off; keep the value in one place.
3. Make the two pages skip the check when the window is off.
4. Bump `sw.js` cache name (currently `pulse-v38`).
5. Test on a scratch instance only (never the real save): an encounter offer at 02:00 is allowed; the daily limit and wait still hold.
6. Restart the real bridge once with `pulsectl.ps1 restart` and check a GET.

## Decisions for you
- Is it "no quiet hours at all", or a shorter window (for example 02:00 to 05:00)?
- Keep the late-night story beats (yes/no)?
