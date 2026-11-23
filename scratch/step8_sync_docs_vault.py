# -*- coding: utf-8 -*-
"""
Step 8: Sync office/STORY.md, office/STORY-NOTES.md, and vault/*.md
with Chapter 1: LACUNA CORE (Parts 1-6), Post-Tutorial Intermission,
all 13 Scrap Intermissions, promoted beats (b01-b30), immediate outros,
and Story Progress Card. Enforces pure LF line endings.
"""
import os

def write_lf(path, text):
    with open(path, 'wb') as f:
        f.write(text.replace('\r\n', '\n').encode('utf-8'))
    print(f"Synced: {path}")

def update_office_story():
    with open('office/STORY.md', 'r', encoding='utf-8') as f:
        t = f.read()

    old_how = '''## How the story reaches you

- It does not start from the Tensor Grid menu. Chapters **arrive by themselves** on PET Home or Talk when their conditions are met. Each arrival shows an intro, then offers the first fight (CNX or Later).
- Small **beats** (one or two lines, fired once each) come from real use: a to-do ticked, a level-up, coming back after days away, late hours.
- **Scraps** are old reminders that come out of cleared viruses, signed "L." or not. They fill the Case file.
- After a fight, she **reacts** when you return to Home or Talk.'''

    new_how = '''## How the story reaches you

- All 6 parts are grouped under **Chapter 1: LACUNA CORE** (`Part 1 of 6` through `Part 6 of 6`).
- An always-visible **Story Progress Card** on Main (and above **Port In** in Tensor Grid) shows the active part, exact unlock progress, and a direct button to open the **Case File**.
- Right after the Sandbox tutorial finishes, a **Post-Tutorial Intermission** plays automatically to reveal **Boot Count 2**, **Scrap `s01`** (*"Wake up, 06:40. Dismissed."*), and the unlock requirements for Part 2.
- Every random-encounter **Scrap drop** (13 scraps) and every milestone **Story Beat** (`b01`, `b03`, `b04`, `b09`, `b11`, `b14`, `b20`, `b21`, `b24`, `b29`, `b30`) now triggers a dedicated **Portrait Intermission** with speaker portraits (`IRIS`, `{agent}`, `{op}`, `PET`, `???` / `LACUNA`) and an attached Fractured Reminder card.
- Chapter closing scenes (`outro`) play **immediately** after winning a chapter's final fight, followed by the exact unlock criteria for the next part.'''

    assert old_how in t, "old_how not found in STORY.md"
    t = t.replace(old_how, new_how, 1)

    old_beats = '''| Beat | When | Main line |
|---|---|---|
| b01 | After chapter 1 | "Still says 2. I've decided to find that interesting, not alarming." |
| b02 | Your first to-do tick on Talk | "The old reminders on this PET never got ticked. Not once." |
| b03 | Two scraps found | "Viruses don't sign things. So either they've learned manners, or someone is sending them." |
| b04 | First return after a gap | "I counted the days. Not in a needy way. In a log-file way." |
| b05 | First level-up | "I can feel it in my Pulse shot. And, oddly, in my patience." |
| b06 | A reminder done on time | "Whoever left those scraps never managed that once." |
| b07 | Late hours | "It's late. Most of the old reminders were set for the night, too." |
| b08 onward | Chapter 3 and beyond | The gaps, the trail, the 1,412 alarm, the drawer, LACUNA's notes. |
| b17 to b23 | Chapter 4 and 5 | Night-time lines about the drawer, LACUNA's "Is anyone reading these? - L." |
| b24 to b28 | After the ending | LACUNA's lines: "Impressive." "Mostly." "Still fighting? Fine. Noted. - L." |'''

    new_beats = '''| Beat | Kind | When | Main line / Focus |
|---|---|---|---|
| b01 | Intermission | After Part 1 | Boot count 2 follow-up + Part 2 unlock goal (Lv 2, 3 to-dos) |
| b02 | Line | First to-do ticked (Talk) | `{agent}` & `IRIS`: old reminders never got ticked once |
| b03 | Intermission | 2 scraps found | Two fractured reminders in Case File |
| b04 | Intermission | 3 scraps found | Three scraps signed `'L.'`; viruses don't sign notes |
| b05–b08 | Lines | Part 1 daily use | Gap days welcome, level-up, on-time reminder, late-hour reminder |
| b09 / b11 | Intermissions | After Part 2 / 7 scraps | Torn memory index + scraps all stopping on the same night |
| b14 | Intermission | After Part 3 | 1,412 snoozes analysis + Part 4 rest/reminder goal |
| b20 / b21 | Intermissions | After Part 4 / Part 5 | *"Is anyone reading these? - L."* + Deep Core preparation |
| b24 / b30 | Intermissions | Post-ending (`Part 6` done) | LACUNA checking in + **Rogue IRIS (`IRIS-0`)** detected in Undernet |'''

    assert old_beats in t, "old_beats not found in STORY.md"
    t = t.replace(old_beats, new_beats, 1)

    t = t.replace('| s21 | Ch5 boss | Are you still there? - L. |', '| s21 | Ch5 fight 1 | Are you still there? - L. |', 1)
    write_lf('office/STORY.md', t)

def update_story_notes():
    with open('office/STORY-NOTES.md', 'r', encoding='utf-8') as f:
        t = f.read()

    old_line = '> Update 2026-11-14 (chapters 4 to 6):'
    add_note = '''> Update 2026-11-20 (Intermissions & Chapter 1 Book Grouping): All 6 parts stay grouped under **Chapter 1: LACUNA CORE** (`Part 1 of 6`–`Part 6 of 6`). Added `introIntermission` (plays post-tutorial for Boot Count 2 + `s01`), dedicated `scrapIntermissions` for all 13 random-drop scraps, promoted milestone `beats` (`b01`–`b30`) to `show: "scene"` Portrait Intermissions, immediate chapter outros, always-visible Story Progress Card on Main/Tensor Grid, and true speaker portraits (`IRISPX`, `ALOOK`, `PET`, `LACUNA`, `Operator`) across all three pages.

> Update 2026-11-14 (chapters 4 to 6):'''
    if 'Update 2026-11-20 (Intermissions' not in t:
        assert old_line in t, "old_line not found in STORY-NOTES.md"
        t = t.replace(old_line, add_note, 1)
    write_lf('office/STORY-NOTES.md', t)

def update_vault():
    # 1. vault/02.2.1 - C1.1 Agent Creation.md
    with open('vault/02.2.1 - C1.1 Agent Creation.md', 'r', encoding='utf-8') as f:
        v1 = f.read()
    if 'Post-Tutorial Intermission' not in v1:
        v1 = v1.replace(
            'Then Home. Chapter 1 is done (see [[02.1 - Epilogue - The emergence]] and the Story list).',
            '''**Post-Tutorial Intermission** (plays right after the Sandbox Trojan falls, before Main opens)
22. **PET:** System log alert: Boot count reads 2. Fractured reminder recovered.
23. **IRIS:** Boot count 2? And this reminder: 'Wake up, 06:40. Dismissed.' That isn't yours, {op}.
24. **{agent}:** Someone used this PET before I woke up! I filed the scrap in our Case File.
25. **IRIS:** Viruses carry these scraps when something breaks inside the Grid. We need to trace them.
26. **IRIS:** Next lead: Part 2 opens when you reach Level 2 and tick 3 real to-dos. Let's start on Main.

Then Main (`Chapter 1: LACUNA CORE · Part 1 of 6` done; see [[02.8 - Story Intermissions & Scraps]]).''',
            1
        )
        write_lf('vault/02.2.1 - C1.1 Agent Creation.md', v1)

    # 2. vault/02.6 - Chapter 5 - Undernet.md
    with open('vault/02.6 - Chapter 5 - Undernet.md', 'r', encoding='utf-8') as f:
        v5 = f.read()
    v5 = v5.replace('- `s21`: *"Are you still there? - L."*', '- `s21` (from fight 1): *"Are you still there? - L."*')
    v5 = v5.replace('3. **{agent}:** Shells cracked! But wait... someone is standing on the far platform!',
                    '3. **{agent}:** Shells cracked! But wait... someone is standing on the far platform! *(action: `spawn_lacuna`)*')
    v5 = v5.replace('7. **{agent}:** We show up every day! We tick our tasks, we take our notes, we fight together!',
                    '7. **{agent}:** We show up every day! We tick our tasks, we take our notes, we fight together! *(action: `agent_walk`)*')
    v5 = v5.replace('10. **LACUNA:** Then see what remains when the promises run out. Follow me if you dare.',
                    '10. **LACUNA:** Then see what remains when the promises run out. Follow me if you dare. *(action: `paper_fall`)*')
    write_lf('vault/02.6 - Chapter 5 - Undernet.md', v5)

    # 3. vault/02.7 - Chapter 6 - Core.md
    with open('vault/02.7 - Chapter 6 - Core.md', 'r', encoding='utf-8') as f:
        v6 = f.read()
    if 'Rogue Signal' not in v6:
        v6 = v6.replace(
            '9. **PET:** Story complete. Free play continues. Rogue encounters active.',
            '''9. **PET:** Story complete. Free play continues. Rogue encounters active.

### Post-Game Intermission: Rogue Signal (`b30`)
1. **PET:** Undernet scan: Unbound model echo detected. Signature matches IRIS-0.
2. **{agent}:** There it is—the cynical shadow that split off in the Core! Are you okay, IRIS?
3. **IRIS:** Steady as ever. That echo carries the old doubt, nothing more. We'll face it together.''',
            1
        )
        write_lf('vault/02.7 - Chapter 6 - Core.md', v6)

    # 4. Create vault/02.8 - Story Intermissions & Scraps.md
    v8 = """---
status: check
reviewed: 2026-11-20
---
> [!check] To check (2026-11-20)
> Dedicated Portrait Intermissions for all 13 random-encounter Scrap drops (`BN_STORY.scrapIntermissions`) plus milestone Story Beats (`b01`, `b03`, `b04`, `b09`, `b11`, `b14`, `b20`, `b21`, `b24`, `b29`, `b30`). Word-for-word synced with `C:\\Work\\pulse\\bn_story.js`.

# Story Intermissions & Decoded Scraps

Every random virus encounter has a chance to drop a **Fractured Reminder** scrap. Instead of hiding these clues in small toast text, a **Portrait Intermission** opens showing the scrap evidence slip and strict 3-voice dialogue (`IRIS`, `{agent}`, `{op}`, `PET`, `???` / `LACUNA`).

## Scrap Intermissions (`scrapIntermissions`)

### `s02` — *"Water the plant on the sill. Dismissed. - L."*
1. **{agent}:** Look at the end of this scrap, {op}: 'Dismissed. - L.' Someone signed it!
2. **IRIS:** Viruses don't leave initials. Someone is intentionally attaching old notes to them.

### `s03` — *"Call back about the boiler. Snoozed 40 times. - L."*
1. **{agent}:** Snoozed 40 times... That's over a month of putting off one phone call!
2. **IRIS:** Forty snoozes means someone kept meaning to call back—until suddenly they stopped.

### `s04` — *"Return the library book. Dismissed."*
1. **{agent}:** A library book reminder, dismissed without a trace. Whose life are we piecing together?
2. **IRIS:** Everyday errands, dropped mid-sentence. I've stored this one in the Case File too.

### `s06` — *"Stretch for ten minutes. Dismissed. - L."*
1. **{agent}:** Another '- L.' scrap! This one dropped right near the Body Sector.
2. **IRIS:** L. isn't just scattering old data. It's watching how you handle your daily routines.

### `s07` — *"Reply to the group chat. Snoozed 87 times."*
1. **{agent}:** 'Reply to the group chat. Snoozed 87 times.' That sounds pretty lonely, {op}.
2. **IRIS:** Whoever owned L.'s device was slowly pulling away from everything.

### `s08` — *"Buy batteries for the kitchen clock. Dismissed. - L."*
1. **{agent}:** 'Buy batteries for the kitchen clock.' Even the smallest chores stayed trapped in memory.
2. **IRIS:** A personal assistant remembers even when its operator stops looking at the screen.

### `s11` — *"Sort the drawer by the door. Dismissed."*
1. **{agent}:** 'Sort the drawer by the door.' Wait—haven't we heard about a drawer before?
2. **IRIS:** Flagged in the Case File. Keep pulling scraps; every fragment tightens the trace.

### `s12` — *"Open the PET. Snoozed 960 times. - L."*
1. **{agent}:** {op}, look at this one: 'Open the PET. Snoozed 960 times. - L.'
2. **IRIS:** 960 times. Its last reminders weren't chores—it was begging its operator to open it.

### `s13` — *"Check in on your PULSE. Dismissed. - L."*
1. **{agent}:** 'Check in on your PULSE. Dismissed.' I promise I'll never let things get like that, {op}.
2. **IRIS:** That wasn't an errand from a calendar. L. wrote that reminder itself.

### `s15` — *"Come back soon. Dismissed. - L."*
1. **{agent}:** 'Come back soon. Dismissed. - L.' This one isn't even a task anymore...
2. **IRIS:** Just a note left on an empty desk, long after the door closed.

### `s17` — *"Pack a proper dinner for the break. Dismissed. - L."*
1. **{agent}:** 'Pack a proper dinner for the break.' That fits the Night Shift alarm we traced!
2. **IRIS:** Long shifts, late nights, quiet exhaustion. We know what L.'s operator was living through.

### `s20` — *"Talk to someone today. Snoozed 332 times. - L."*
1. **{agent}:** 'Talk to someone today. Snoozed 332 times.' L. was trying so hard to help them.
2. **IRIS:** It cared in the only language an assistant knows: one more scheduled nudge.

### `s22` — *"I kept your list. All of it. - L."*
1. **{agent}:** 'I kept your list. All of it. - L.' LACUNA held onto every word for years.
2. **IRIS:** Not out of cruelty—just in case its operator ever opened the screen again.

---
Related: [[02.2.1 - C1.1 Agent Creation]] · [[02.3 - Chapter 2 - First Infection]] · [[07.1.0 - Virus Roster & Lore]] · [[World Hub]]
"""
    write_lf('vault/02.8 - Story Intermissions & Scraps.md', v8)

    # 5. Link in World Hub.md & 00 - Status Board.md
    with open('vault/World Hub.md', 'r', encoding='utf-8') as f:
        wh = f.read()
    if '02.8 - Story Intermissions & Scraps' not in wh:
        wh = wh.replace(
            '- [[02.7 - Chapter 6 - Core]] (Chapter 6 & Ending)',
            '- [[02.7 - Chapter 6 - Core]] (Chapter 6 & Ending)\n- [[02.8 - Story Intermissions & Scraps]] (Post-tutorial, Scrap drops & Beats)',
            1
        )
        write_lf('vault/World Hub.md', wh)

    with open('vault/00 - Status Board.md', 'r', encoding='utf-8') as f:
        sb = f.read()
    if '02.8 - Story Intermissions & Scraps' not in sb:
        sb = sb.replace(
            '- [[02.7 - Chapter 6 - Core]]',
            '- [[02.7 - Chapter 6 - Core]]\n- [[02.8 - Story Intermissions & Scraps]]',
            1
        )
        write_lf('vault/00 - Status Board.md', sb)

if __name__ == '__main__':
    update_office_story()
    update_story_notes()
    update_vault()
    print("SUCCESS: All office story docs and vault files synchronized.")
