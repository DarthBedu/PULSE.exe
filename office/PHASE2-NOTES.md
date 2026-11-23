# Phase 2 (0.9.13, 2026-11-19): what changed

Written by Claude for the boss. Build: web cache pulse-v70, app 0.9.13-standalone, versionCode 27.
Source: the engagement research (Claude project doc "engagement-research-2026-11-19.md"), Phase 2 only.
Backups of every changed file (as they were before): `backup-2026-11-19-phase2\orig` (browser checks, mock server and
results in `backup-2026-11-19-phase2\test`). Not built (Phase 3): story chapters 2-6, weekly boss, run modifiers, endless
mode, note callbacks.

## Where every number lives (tune here)
| Object | File | What |
|---|---|---|
| `Fuel` | `android\...\PhoneGame.kt` (top of the file) | every reward number: real-life fuel, caps, the 10% rate, charges, trickle, starter pack, daily encounter, bank, day bar and scan, Away gift, elite reward, PERFECT bonus. Sent to the pages as `p2.rules` (GET /game) |
| `BALANCE` | `battlenet.html` (right under `JUICE`) | telegraphs per virus, Guard / PERFECT window, the Compute dial, power cap, weakness numbers and table, the progression, elite HP, easier fight, follow-up chance, the unlock schedule, daily hard HP |
| `PTAG.COMBO` | `prompts.js` | the combo numbers (shared by the fight, the Order menu, the Shop and Agent) |
| `PTAG` tags | `prompts.js` (`TAG` inside PDATA) | one tag per Battle Prompt |

## A. Quick fixes
- Main's virus card: Port In and Later are the same button style (no gold Port In). Talk's card: the gold `#encJack` rule
  is gone. Chrome check compares colour, border, weight, size and height of both buttons (Main and Talk).
- Talk: the dead `encShake` CSS is removed.
- Phone: `op use` takes `mode` (`fight`, `tutorial`, `sandbox`, `replay`, `offline`). Anything but `fight` never uses a
  copy up (`FREE_MODES`); an old page without `mode` counts as a fight. The page sends the mode. Test: Phase2Test.
- Phone: the `/health` route (GET and POST) and `healthAdd`, `healthLatest`, `healthFileText` are gone. Health rows saved
  by older builds stay in the `health` table, untouched and unread (not listed in /vault, not searched, not exported).
  `/health` now answers like any route not on the phone (501). The award kind `health` is refused (not classic).
- Not touched, reported: `pulse.html` still has the PC-only document reader (`DOC_Q` matches "blood test", "lab",
  "report"; FACTS_SYS mentions patient IDs). It only reads a file you send on the PC; it never asks.

## B. Telegraphed attacks
Every virus attack is shown before it lands: the lane (red, flashing outline; steady with Reduce motion), a label box on
your side (mark, TYPE, seconds left) and a bar running out, plus the `teleWarn` sound. It lands when the bar is empty:
on the lit lane only, with the virus's usual damage (TYPES unchanged). One threat at a time (`S.threat`); another virus
waits its turn. After one lands: a 0.5 s pause (0.15 s for hard viruses). A virus holds still while its own attack shows.
| Virus | Type | Telegraph (s) | Notes |
|---|---|---|---|
| Trojan (tutorial) | DASH | 1.2 | its old warn time; display only, the dash itself lands |
| Trojan / SpikeBug | RAM | 1.4 | a charge at the panel in front of it (it lands only if you are still there) |
| Adware / BlobVirus | DRAIN | 1.6 | hit + greys a prompt |
| Worm / DroneVirus | STRIKE | 1.6 | |
| Ransomware / TankVirus | DRAIN | 1.4 | |
| Phishing | STRIKE | 1.4 | |
| Snoozle | STRIKE | 1.5 | |
| Backlog | STRIKE | 1.3 | |
| Blotch | DRAIN | 1.2 | |
| Nag | STRIKE | 1.2 | |
| Klaxon | ECHO | 1.1 | the same lane again right after (0.8 s, was 0.5 s, so it is readable) |
| Husk | STRIKE | 1.1 | |
| OVERLORD / MOTHBALL / NIGHTJAR / LACUNA / UNDONE | SWEEP | 1.1 / 1.0 / 0.95 / 0.9 / 0.9 | two lanes, the third is safe |
Elite x0.85, daily hard x0.9, never under `BALANCE.tele.min` 0.8 s.
- Follow-ups (two in a row, never two at once): an elite always; hard viruses (4th of the progression on, bosses) after
  the "chain" unlock with a 35% chance; daily hard mode always for hard viruses. The second one is 0.9 x as long.
- **Guard / PERFECT**: a Guard prompt cast while an attack shows. Cast with COMPUTE as slot 1 in the last 0.4 s
  (`guard.window`; the box turns green and says GUARD NOW): **PERFECT** = nothing lands, banner and text, a 0.3 s
  slow-down (x0.35) and a white flicker (none with Reduce motion), the `perfect` sting, +1 Compute step, +1 Token
  (`Fuel.PERFECT_TOKENS`, at most 5 a fight, paid with the fight's result, win or lose). Earlier (or tapped from the hand):
  **GUARDED** = that attack does half damage if it still gets through (the prompt's own effect works as before).
- **The Compute dial** (after its unlock): COMPUTE at 50% or more casts slot 1 at **half power** (damage, heals and times
  x0.5); full = full power. The button says HALF nn%. Tapping a prompt in the hand still needs a full bar.
- Tutorial: one new step (7th of 8, before the last): the Trojan shows its DASH on your lane, frozen while the box is up
  and until you act (the pause rule); step up or down out of the lane and it goes on. One hint if you move along the lane.
  No dial, no Guard rules, no combos in the tutorial; it still cannot be lost or skipped.
- Sandbox: telegraphs work there (and what you have unlocked).

## C. Tags and combos
| Tag | Prompts |
|---|---|
| Strike | Cannon, Spread, Sword, QuickShot, Tick, Breaker, Streak, Done, Priority, Bomb |
| Guard | Barrier, Keepsake, Dawn |
| Patch | Heal, Restore |
| Disrupt | Snooze, Lullaby, Lantern, Clearout |
| Boost | Jump, Recall |
Combo rules (two casts in a row in one fight, after the "combos" unlock):
1. Boost > any: the next prompt is +50% (`boostNext`).
2. Disrupt > Strike: +30% damage, and the shown attack of a normal (not boss, not elite) virus stops (`disruptStrike`).
3. Guard > Patch: the heal is +25% (`guardPatch`).
4. Two different tags in a row: +1 Compute step (`mixStep`).
Shown: a badge on every prompt (Order slots and details, Agent > Battle Prompts, Shop, detail popups: a Tag row); the
Order details show "COMBO: Disrupt > Strike +30%" for the pair with the slot before and after; a **Combos** page (Order
menu button, Agent > Battle Prompts, Shop). Prices and "used up when cast" are unchanged.

## D. Weakness, the first elite, the unlock schedule
- Progression (`BALANCE.order`): Trojan, Adware, Worm, **Ransomware** (4th: from here on), Phishing, Snoozle, Backlog,
  Blotch, Nag, Klaxon, Husk. Weakness +50%, resistance -25%. All bonuses together (dial, Boost, combo, weakness): at most
  +100%, never under 25% (`BALANCE.power`).
| Virus | Weak to | Resists |
|---|---|---|
| Ransomware, TankVirus | Strike | - |
| Phishing, Blotch | Disrupt | - |
| Snoozle, Nag, Husk | Strike | Disrupt |
| Backlog, Klaxon | Disrupt | Strike |
| OVERLORD, NIGHTJAR | Disrupt | - |
| MOTHBALL | Disrupt | Strike |
| LACUNA, UNDONE | Strike | Disrupt |
Shown as "+STR 45 -DIS" by the HP number, in the fight's top list, on the READY (pre-fight) screen ("Viruses: Backlog
(+Disrupt -Strike)"), WEAK! / RESIST on the hit, and in the fight help.
- **The first elite**: the phone makes the 5th virus encounter (`Fuel.ELITE_FIRST`) and then every 6th (`ELITE_EVERY`)
  an elite (`detail.variant = elite`). The page picks its first non-boss virus: name "ELITE ...", a gold outline glow
  (steady with Reduce motion), HP x1.8, two telegraphs in a row, the `elite` sound. A win pays 80 Tokens and 20 EXP
  (`encounter_elite`), plus the clear bonus.
- **Wave pattern**: after an elite (won) or a lost encounter, the next encounter is one step easier (`detail.ease`:
  no variant, HP x0.85, no follow-ups).
- **Unlock schedule** (real fights finished, won or lost: `p2.fights`; `BALANCE.unlock`): from the start telegraphs and
  tags; after 1 fight Guard / PERFECT; 3 the Compute dial; about the 5th encounter the first elite; 6 combos; 8 follow-up
  attacks. Each unlock gets one IRIS line in the next real fight (once; `op hint`).

## E. Real-life fuel (Fuel)
| Source | Tokens | EXP | Cap a day (full rate) | Extra |
|---|---|---|---|---|
| To-do done: Light / Normal / Hard | 1 / 3 / 5 | 3 / 4 / 5 | 25 | +1 Compute charge; none if made and ticked within 60 s |
| Reminder answered (Done, Snooze, new time) | 2 | 3 | 10 | the old 35% prompt drop stays (under the cap only) |
| Note saved (each note once a week; id only) | 2 | 3 | 6 | +10% Memory sector integrity per note saved in 7 days (max 100%) |
| Day log entry | 4 | 4 | 4 (once) | +5 Tokens on that day's daily encounter |
| Past any cap | 10% of the rate | 10% | never zero | kept in 1/1000 Tokens, paid as whole ones |
Real life at the full rate: at most 45 a day. This **replaces** the old pay (to-do 20, reminder 15, day log 5, health 10):
no double paying. Classic mode (golden replay) keeps bridge.py's numbers.
- To-do weight: Light / Normal / Hard on Main's + To-do (default Normal); stored in the new column `todos.weight`
  (schema step 3; old to-dos are normal). Talk's "add ..." makes Normal ones.
- Compute charges: max 3 stored; each is one Compute step (10%) at the start of the next real fight (not the tutorial or
  Sandbox), used once (`op charges`). Shown on Main (CHG n/3), on READY and in the fight (CHARGE +n).
- Sectors: Task (to-dos: charges), Body (the routine sector: the day log adds to the daily encounter), Memory (notes:
  integrity, display only for now). The Body sector keeps its name (save ids; renaming it was not asked).
- **How Tokens are earned** (Main > More and the Shop): every source, rate and cap from `p2.rules`, and "Today: x/45 from
  real life" (a plain count; no streaks).
- **Starter pack**: fewer than 2 prompts in all: Cannon and Spread free, once a day (on Main's open).

### Economy check (estimate)
A fight casts about 4 to 5 prompts (Compute 4 s), mostly commons at 10 Tokens: about 50 Tokens a fight.
- Busy day: 8 normal to-dos (24), 5 reminders (10), 3 notes (6), 1 day log (4) = 44; bank 5; scan 5; daily encounter
  35 + 5 = 40; two virus wins 2 x (30 + 10) = 80. About **174 Tokens** (+ a few prompts) for about 3 fights (150):
  **x1.16**.
- Quiet day: 1 to-do (3), 1 reminder (2), bank 5, daily encounter 35 = 45 Tokens + 1 common prompt (about 10) for one
  fight (50): **about x1.1**.
- No constant needed changing after the estimate. Note: real life pays much less than before (old to-dos alone could
  pay 200 a day); fights now carry more of the economy, as the research asked.

## F. Daily encounter, bank, day bar, trickle, Rest, Away
- **Daily encounter** (Tensor Grid menu and Main's next-goal card / TASK): one fight per date; the phone sends the date's
  seed (`p2.daily.seed`); the sector, the viruses, their moves and attacks come from it (seeded `S.rng`), so it is the
  same all day. A win pays once a day: 35 Tokens, 15 EXP, 1 common prompt; hard mode (HP x1.6, follow-ups) +20 Tokens
  +10 EXP; a day log today +5. A loss costs nothing (TRY AGAIN); missing a day costs nothing. Prompts are used as usual.
- **Waiting for you** (the bank): 5 Tokens for every day (also days the app was not opened), and every 7th day +10 Tokens
  and 1 common prompt; up to 7 days wait. One tap (Claim) takes it all, with the `claim` chime. Nothing expires but the
  7-day cap. Words are gain-only.
- **Day bar**: 3 real actions (to-do, reminder, note, day log) fill it; then the Agent "scans" for 120 minutes (worked out
  from the times); on Main after that the find shows: +5 Tokens. Once a day.
- **Offline trickle**: while the app is closed (no game call), +1 charge per 4 hours, up to 3. Main shows "While you were
  away: your Agent made 2 Compute charges, and 2 days of gifts are waiting."
- **Rest mode** (Main > More, Agent > Settings; one tap, no reason): no virus offers or alerts (`offer` says `rest`),
  the day bar and the Away count wait, the bank keeps filling, your reminders ring as always.
- **Away**: back after 2 or more quiet days (and Rest off): "Welcome back ... A small gift: +10 Tokens and 1 Battle
  Prompt". Never asks why.
- Notifications: the app has no game notifications (only your reminders): nothing added.

## G. Sound and juice (nav.js PSOUND, all original)
`teleWarn` (two rising pips), `perfect` (bright sting), `combo` (three steps up), `elite` (swell and falling call),
`claim` (chime), `daily` (a short tune; needs Music on too). Sound off = silent. Reduce motion: no slow-down, flicker,
blinking lanes or pulsing glow.

## H. Help, story log, tour
IRIS help: Main (+4 steps: CHG and the daily card, waiting rewards and the day bar, charges, How Tokens, Rest mode),
Tensor Grid menu (+3: daily encounter x2, Sandbox telegraphs), fight (+7: telegraph x2, dial, Guard / PERFECT x2, tags and
combos, weakness; the unlock-gated ones show only once unlocked), Agent (Combos and tags, Rest mode), Shop (How Tokens,
Combos). Tour: the Tensor Grid step mentions the daily encounter. bn_story.js lines marked "0.9.13 check": tutorial `tele`
step, the new `finish` text, `teleStay`, `virusAlert.elite`, tour `grid`. No new chapters.

## Save fields (all optional; old saves load and lose nothing)
Game save `p2`: `fights`, `enc_n`, `elites`, `ease`, `charges`, `trickle_at`, `seen`, `back_from`, `rest`, `away_last`,
`bank` {last, days, count, tokens, prompts}, `bar` {day, n, scan_end, found}, `daily` {date, done, hard}, `notes`
[[id, date]], `starter_day`, `hints`. Per day in `days[date]`: `fuel_todo`, `fuel_remind`, `fuel_note`, `fuel_log`,
`fuel_milli`, `fuel_xmilli`, `fuel_real`, `logged`. `totals.note`, `totals.daily`. Database: `todos.weight` (schema 3).
New ops: `open`, `claim`, `rest`, `daily`, `charges`, `hint`; `use` takes `mode`; `battle` and `daily` take `perfect`;
`rem_event snooze` pays the reminder fuel. Browser save `battlenet.save.v3` keeps its key (new field `p2`, a copy).

## Checked
- Unit tests: 144 pass (`gradlew testDebugUnitTest --rerun-tasks`; new Phase2Test, 10 tests: caps and the 10% rate, the 60-second rule and weights, no double
  paying, charges and the trickle, starter pack, bank with the 7-day cap and Rest, Away, daily encounter with log and
  PERFECT bonus, the first elite and the easier fight after it, op use modes, an old save).
- Headless Chrome 360 x 640 and 412 x 915: 124 of 124 checks (`test\p2_checks.py`, mock `test\p2_mock_server.py`).
- Frame rate (headless Chrome, telegraphs + hits every 3rd frame + particles): 60 fps, worst frame 17 ms, both sizes.
- Three older tests were updated: MemoryTest (schema 3), PromptUseTest (Phase 1 replaced "NO BATTLE PROMPT" with the
  PULSE shot; the old assertion was stale), PhoneBridgeTest (/health answers 501, old rows stay).
- APK `dist\PULSE-debug.apk` md5 914fc00b, 13,325,191 bytes; installed on the S24+ over wireless ADB (Success;
  versionName 0.9.13-standalone, versionCode 27).

## 0.9.14 additions (2026-11-20)
- New optional save field **`loadouts`** `{list: [{name, slots}], active}` (game save and browser `battlenet.save.v3`;
  names and order only, at most 6). New ops `loadouts` (init / list) and `buy_set`. Combo tips use `p2.hints`
  (`ctip_order`, `ctip_ready`, `ctip_agent`). `p2.rules.note.repeat_days` (Fuel.NOTE_REPEAT_DAYS = 7): a note pays
  again on day 7 (was day 8, off by one). Details: `office\LOADOUT-REMINDER-NOTES.md`.
