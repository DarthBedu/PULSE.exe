# Main, Shop, Persona cost, Order, Sandbox (0.9.8, 2026-11-19)

Written by Claude for the boss. Build: web cache pulse-v64, app 0.9.8-standalone, versionCode 21.
Backups of every changed file: `backup-2026-11-19-main-shop` (tests and screenshots in its `test\` folder).

## Names the player sees
- **Token** (plural **Tokens**, short **Tk** only where space is tight, like the task strip): the money. It was "Zenny"
  (a Capcom word). The save field is still called `zenny` so every old save loads; only the text changed.
- **Main**: the first tab and the page the app opens on (was "Home", file `index.html`).
- **Tensor Grid**: the fight tab (was "Port In"). **Port In** is now only the action word on its buttons and in IRIS's lines.
- **Shop**: its own tab and page (`shop.html`). It was a part of Agent > Battle Prompts.
- Tabs, left to right: Main, Talk, Tensor Grid, Shop, Agent.

## Main (index.html)
- Top: the Agent's portrait with one line beside it, the task strip (level, EXP, HP, Tokens, one next step), IRIS's
  Today panel with the 4 quick actions, and the Library: the 5 newest notes (a tap opens that note on Agent) and
  **See all** (the full Library with IRIS's sort).
- **More** (closed by default): Today list, Case file, Story log, Port In with the count of ready fights, the next-step
  card, the message box to Talk, and the PC status. The More bar says "N fights ready" when there are some.
- Long-press the **Main** tab for the settings box (same as before).

## Shop (shop.html)
- Two sections: **Buy** (Battle Prompts and upgrades) and **Inventory** (the Battle Prompts you own and the upgrades
  you have). Both use the same view as Agent > Battle Prompts.
- **List** shows 5 items a page, **Grid** shows 3 x 3 (9) a page, with Prev / Next. The LIST / GRID toggle is kept in
  the optional save field `view_mode` ("list" or "grid"; old saves have none and start as a list).
- A tap opens the detail popup: name, what it does, type, damage or effect, Compute needed, folder size, owned,
  rarity, price, card art. In Buy it has **Buy for N Tokens** (off, with "you need N Tokens more", when you are short;
  "Full" or "Max" when you cannot buy more). Inventory is view only: there was no sell or discard before, so none was added.
- Buying uses the same `op: buy` and the same prices as before.

## Agent > Battle Prompts
- The same List / Grid view and detail popup for the prompts you own. The popup has **Use first in the Order**: it puts
  that prompt at the front of the fight order (the Order list's own field `chipOrder`).

## Persona cost (Agent > Persona)
- Setting the persona the first time, during the Agent setup on Main, is **free**.
- After that, each persona change costs **1000 Tokens**. A change is: a new persona (also a Duplicate), putting a
  different persona in use, or a change to its name, role, personality, greeting or voice chirp. Its look (Edit look,
  Look tiles, IRIS's Art style) and its skills stay free.
- Before saving, a popup says "Changing persona costs 1000 Tokens. You have N Tokens." with **Confirm** and **Cancel**.
  Not enough Tokens: Confirm is off and it says how many more you need. Cancel (or Close, a tap outside) changes nothing.
- **Developer** (settings, tap the version line 7 times): free. The popup says "Developer: free".
- The phone takes the Tokens in the game save (`POST /game {op: 'persona'}`, PhoneGame.kt), so Main and the Shop show
  the new balance. Too few Tokens on the phone side: nothing changes and nothing is saved. Unit test: PersonaFeeTest.

## Order menu in a fight (Tensor Grid)
- The ORDER button is still in the arrow pad's corner. The menu now covers only the control area at the bottom; the
  field stays visible above and the fight is paused while it is open.
- Inside: the head (ORDER, a short hint, Move left / Move right, Close), the details of the picked Battle Prompt
  (name, slot, what it does, type, damage or effect, Compute needed), and at the bottom the row of the 5 slots with
  their numbers 1 to 5 (slot 1 is used first when Compute is full).
- **Drag** a slot to another place (touch, pen or mouse; the page does not scroll while dragging). A tap picks a slot
  and shows its details; the arrows move the picked one (the tap fallback). Saved at once; Close goes back to the fight.

## Sandbox (Tensor Grid menu)
- A new **Sandbox** button on the Tensor Grid menu. IRIS says what it is in one line.
- Pick the **Training dummy** (stands still, never fights back) or any virus you have met: the calibration's Trojan,
  the viruses of the nets you cleared, the core boss once beaten, and the viruses of the story fights you won.
- No EXP, no Tokens, no HP penalty, no story progress; nothing is sent to the game save or the day log. The tutorial
  and the chapters are never marked done and `story.log_seen` is never changed. **Exit** is always in the top row;
  after a fight: TRY AGAIN or BACK TO SANDBOX.

## 0.9.9 changes (2026-11-19)
- Main's **Today** panel belongs to your **Agent** now (its name and pixel portrait; the quick actions' toast is in its name). IRIS shows on Main only during the app tour, the intro and story scenes. Details: `office\ROLES-TOUR-NOTES.md`.
- Main > More has **APP TOUR** (replay). Library line: "Your notes, kept by your Agent".
- A note or reminder locked by a virus shows a lock and does not open until that virus is beaten.
- Agent > Persona starts with **Operator** (your name, free) and **Settings** (Text speed, Music, Sound) and **Replay app tour**.
- Order menu in a fight: the battle music goes quiet while it is open; the tutorial now teaches it (new Order step).

## 0.9.11 changes (2026-11-19)
- Main's Today panel: 3 quick actions (+ To-do, + Reminder, Log the day). **+ Health number is gone**; the Today line never shows health numbers.
- **Battle Prompts are used up when cast** (one copy per cast; not in the tutorial, the Sandbox, story replays or offline). Shop Buy popup: Buy 1 / 5 / 10 with Owned; the most copies of one prompt is 30.
- Prices: common 10, uncommon 25, rare 50 Tokens (were 100 / 250 / 500). Fights pay more: net 50 (was 30), replay 15 (5), virus 30 (20), strong 60 (40), story 50 (30). New bag: Cannon 5, Spread 4, Heal 4.
- Agent has a 5th tab, **Settings** (Colour scheme picker, Text speed, Music, Sound, Replay app tour). IRIS help button on Main, Talk, Agent, Shop, Tensor Grid (and in a paused fight).
- Details and numbers: `office\HELP-SETTINGS-NOTES.md`.

## 0.9.13 Phase 2 changes (2026-11-19)
- Main: task strip has **CHG n/3** (Compute charges). A new box under it: WELCOME BACK, WHILE YOU WERE AWAY, SCAN DONE, STARTER PACK, **WAITING FOR YOU** (Claim), DAY BAR or SCANNING, REST MODE. The next step (TASK and More's card) can be the **daily encounter** (opens battlenet.html?daily=1). More: **How Tokens are earned** and **Rest mode**. + To-do has Light / Normal / Hard.
- Main's virus card: Port In and Later now look the same (no gold Port In).
- Shop: **How Tokens are earned** and **Combos** links; tag badges on every prompt; a Tag row in the details. Prices, Buy 1/5/10 and "used up when cast" unchanged.
- Order menu: tag marks on the slots, a badge and COMBO lines in the details, a **Combos** button.

## 0.9.14 changes (2026-11-20)
- Main > **+ Reminder**: quick times (1 min, 5 min, 15 min, 1 hour, 5 hours, Tomorrow 9:00), a number with minutes / hours / days, or an exact time; a line says when it rings. TODAY lists reminders as "in 4 min (14:05)", then the clock time. A clear line (and Open settings) when exact alarms are off.
- Shop: a **Loadouts** link (Agent > Battle Prompts); **Combos** opens the Combos guide (examples); the Buy text says READY can buy just the prompts a loadout is missing.
- Agent > Battle Prompts: **Loadouts** (5 opening slots from anything you own; Save, Save as new up to 6, Rename, Delete) and the Combos guide.
- Tensor Grid: every fight but the tutorial opens **READY** first (also the Sandbox): pick a loadout, change slots for this fight, see its combos, Port In. Missing copies: Buy / Skip / Edit.
- Details: `office\LOADOUT-REMINDER-NOTES.md`.
