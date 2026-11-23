# Reminder times, loadouts, Combos guide (0.9.14, 2026-11-20)

Written by Claude for the boss. Build: web cache pulse-v71, app 0.9.14-standalone, versionCode 28.
Backups of every changed file (as they were before): `backup-2026-11-20-loadouts` (browser checks, mock server,
results and screenshots in its `test\` folder).

## 1. Reminder times
### Main > + Reminder
- **When**: quick times **1 min, 5 min, 15 min, 1 hour, 5 hours, Tomorrow 9:00** (default 1 hour, as before).
- **Or in**: a number and a unit (minutes, hours, days). Decimals are fine (1.5 hours).
- **Or at an exact time**: the date and time picker (as before).
- A live line says when it rings: "Rings in 5 min (14:06)." The toast says the same.
- If Android does not allow exact alarms for PULSE, the sheet says so in plain words and has **Open settings**
  (Alarms & reminders for PULSE). If notifications are off, it says that instead.

### Talk
- "remind me in 1 minute to ...", "in 5 hours", "in 30 min", "in half an hour", "in an hour and a half", "in 2h30m",
  "in 3 days", "10 min from now", "tomorrow at 8", "tomorrow 7:30pm", "tomorrow evening". Clock times ("at 5pm"),
  week days, dates and "in 3 months" keep their old rules.
- Her answer uses the same words as the list: "I'll remind you in 1 min (14:02): Drink water."

### Parser rules (nav.js `PREMIND`, tested by `tools\test_remind_time.js`, run: `node tools\test_remind_time.js`)
- Units: minutes / minute / mins / min / m, hours / hour / hrs / hr / h, days / day / d. "3m" is 3 minutes, never months.
- Numbers: digits (also 1.5 and 1,5 in the custom field), a / an / one ... twelve, fifteen, twenty, thirty, forty,
  forty-five, sixty, ninety. A word number needs a space before its unit ("an hour"; "and" is never "an d").
- "half an hour" = 30 min; "... and a half" adds half a unit; parts add up ("2 hours 30 minutes", "2h30m").
- Relative times need "in" / "after" in front, or "from now" / "later" behind.
- "tomorrow" alone = tomorrow 9:00; "tomorrow at 8" = 8:00 (am unless pm is said); evening / night 20:00, afternoon 15:00.
- Limits (`PREMIND.LIMIT`): at least 1 minute ahead, at most 365 days. Outside that: no time (Talk asks "when?").

### The list
- Main > TODAY and Talk's "my reminders": under 12 hours "in 4 min (14:05)", "in 5 h (19:01)"; later "Tomorrow 09:00",
  "Tue 24 Nov 09:00".

### The phone (ReminderAlarms.kt, `ReminderPlan`)
- Exact alarms allowed and the reminder at most 15 minutes ahead (`ReminderPlan.CLOCK_MS`): an **alarm clock**
  (`setAlarmClock`). Android always fires it on time with the screen off and in Doze, so 1 minute works. The phone may
  show its small alarm icon until it rings; a tap on it opens Talk.
- Later ones: `setExactAndAllowWhileIdle` (as before). Exact alarms not allowed: `setAndAllowWhileIdle` (can be some
  minutes late) and the pages say so. Permissions unchanged (USE_EXACT_ALARM, SCHEDULE_EXACT_ALARM on Android 12).
- New JS interface: `PulseBridgeNative.alarmInfo()` = {exact, notify}; `PulseBridgeNative.openAlarmSettings()`.
- `POST /remind {action: add}` also takes `delay_min` (1 to 525600; the phone's own clock). `at` (ms) works as before;
  a reminder with no time is now refused (it used to be stored at time 0). Old reminders are untouched.

## 2 and 3. Removed (health)
- bridge.py (PC): the GET and POST `/health` routes, `HEALTH_UNITS`, `health_latest`, `health_add`. Old rows in the
  `health` table stay (read-only in /vault and notes search, as before). Checked with `ast.parse` only; never run.
- pulse.html: the health-document web lookup (`FOR_ME`, `docFindings`, `topicQuery`, `handleDocWeb` and its call: a
  document's results turned into diet / lifestyle web searches). `DOC_Q` no longer has "check-up", "results", "blood
  test", "lab", "report". The two cholesterol example lines now use stretch / call mum. General web search (Web mode,
  "look up ...") and the general document reader are unchanged. pulse-web.py had no such route; bridge.py's `/doc` is
  the general document upload (kept).

## 7. Combos guide
- **Order menu > Combos**, **READY > Combos**, **Agent > Battle Prompts > Combos**, **Shop > Combos**: the guide shows
  each rule as two tag badges side by side with the bonus and an example (Snooze, then Cannon), then **IN YOUR ORDER NOW**:
  the combos your slots form (lit in gold). Before the combos unlock it says how many fights are left.
- IRIS's one-time tip by the Combos button: once per place (order, ready, agent). Kept on this device
  (`pulse_combo_tips`) and in the game save's existing optional list `p2.hints` (ids `ctip_order`, `ctip_ready`, `ctip_agent`).
- The tutorial fight is unchanged (no tip, no READY screen, its own free hand).

## 8. Loadouts
### Save field (optional; old saves load and lose nothing)
- Game save (phone) and this device's `battlenet.save.v3`: `loadouts` = `{list: [{name, slots: [5 names or null]}], active}`.
  Names and order only, never counts. At most **6** loadouts (`Loadouts.MAX`), names at most 16 letters.
- Old saves: the first page that opens (Tensor Grid or Agent) asks `op loadouts {init: true, order}` once: "Loadout 1"
  is the folder's prompts sorted by the current Order (chipOrder), then other prompts you own (most copies first),
  never more copies than you own. A save that has loadouts is never changed by init.
- New ops (phone only): `loadouts` (`init` or the whole `list` + `active`), `buy_set` `{items: {name: copies}}`.

### Editing (Agent > Battle Prompts > Loadouts, and READY)
- Tap a slot: a List / Grid of the prompts you own with "own N - in M slots"; tap one to put it there, or Empty.
  A prompt with 0 owned is not listed; the same prompt goes in more slots only while you own more copies.
- Swap: drag a slot onto another (touch, pen, mouse), or tap one slot and then another. The Order menu on READY
  (Battle Prompt order) also moves them.
- Agent: **Save** (overwrite, asks first), **Save as new** (up to 6), **Rename**, **Delete** (asks first; one always stays).
- READY: the arrows pick a saved loadout; changes count for **this fight** ("changed for this fight"); **Save to <name>**
  (asks first) or **Save as new** keeps them.

### Pre-battle flow
- Every fight but the tutorial opens READY first: nets, the boss, story fights, virus encounters, the daily encounter
  and the **Sandbox** (new). READY shows the fight, viruses (+weak / -resist), Compute charges, the folder preset, the
  loadout, its combos, and Port In.
- The opening hand is the 5 slots in order (slot 1 cast first). The rest of the deck comes from the folder in use, as
  before (only copies you own in a fight that uses prompts up).

### Missing-prompt purchase
- Port In checks the bag (only fights that use prompts up: not the Sandbox, story replays or offline).
- Short of copies: "Missing: Cannon x2, Heal x1. Buy for 30 Tokens?" with each line's price and the total from the
  Shop's own prices (common 10, uncommon 25, rare 50), and **Buy / Skip / Edit**.
- **Buy**: one `op buy_set`; the phone checks the total and the 30-copy limit first, then buys each copy through the
  Shop's own `buy` (same prices). All or nothing. The fight starts with the full loadout.
- Too few Tokens: Buy is off and it says "You need N Tokens more."; Skip and Edit still work.
- **Skip**: those slots start empty; ACTIVATE uses the next prompt in the Order, then PULSE (as in Phase 1/2). After
  the first cast the hand closes up and new prompts from the bag fill the end.
- **Edit**: back to READY. Nothing is bought.
- Prompts are still used up only when cast, never in the tutorial or the Sandbox.

## 6. Checked and fixed
- (a) Order menu > Combos opens (on top of the Order menu, tappable; closing it leaves the Order menu open). Was working;
  it now opens the guide. Chrome check.
- (b) The tutorial's telegraph step still freezes until you step out of the lane; a wrong tap (COMPUTE) does not move it
  on. Chrome check.
- (c) "Once per note per week": **was off by one** (a note paid again on day 8, because the 7-day pay list is trimmed
  only on save). Fixed: it pays again on day 7 (`Fuel.NOTE_REPEAT_DAYS`). Unit test.
- (d) How Tokens are earned reads the live rules (`p2.rules`); changed numbers show at once; the note line now reads
  `repeat_days` too. Chrome check.
- 5: bn_story.js comment now describes the 8-line hook line by line.

## PHASE3-PREP (tunable numbers added in 0.9.14)
| Number | Where | Value |
|---|---|---|
| Quick reminder times | nav.js `PREMIND.QUICK` | 1, 5, 15 min, 1 h, 5 h, tomorrow 9:00 |
| Reminder limits, tomorrow hour | nav.js `PREMIND.LIMIT` | 1 min to 365 days, 9 |
| Alarm clock below | ReminderAlarms.kt `ReminderPlan.CLOCK_MS` | 15 min |
| delay_min most | PhoneBridge.kt `DELAY_MIN_MAX` | 525600 (365 days) |
| Loadouts, slots, name | Loadouts.kt (`MAX`, `SLOTS`, `NAME_MAX`) and prompts.js `PLOAD` | 6, 5, 16 |
| A note pays again after | PhoneGame.kt `Fuel.NOTE_REPEAT_DAYS` | 7 days |

## Checked
- Unit tests: 155 pass (`gradlew testDebugUnitTest`; new LoadoutTest 8, ReminderTimeTest 3).
- Parser: `node tools\test_remind_time.js` 67 of 67.
- Headless Chrome 360x640 and 412x915: 178 of 178 (`test\lo_checks.py`, mock `test\lo_mock_server.py`); the 0.9.13
  suite again: 124 of 124 (its Sandbox check now taps Port In on READY first).
- Not checked on a phone: the alarm clock with the screen off, the Open settings page, drag on the S24.
