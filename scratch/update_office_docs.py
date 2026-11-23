# -*- coding: utf-8 -*-
"""
Update office/STORY.md and office/STORY-NOTES.md with the updated 3-voice canon,
Chapters 2-6 details, virus lore snippets, scrap drops, ambient beats,
and the split-personality ending. Enforce LF line endings.
"""

def update_story_md():
    with open('office/STORY.md', 'r', encoding='utf-8') as f:
        text = f.read()

    # Update cast table
    old_cast = '''| Who | Shown as | Who they are |
|---|---|---|
| IRIS (`{agent}`) | IRIS | Your PULSE and assistant. Calm, dry, quietly looks out for you. |
| You (`{op}`) | your name | Speaks rarely, in short general lines. |
| PET | PET | The device's own system voice. Warnings and notices only. |
| L. / ??? | ??? (signed "L.") | The rival, unseen until chapter 5. |
| LACUNA | LACUNA | The rival, face to face from chapter 5. A PULSE whose operator stopped opening it. |'''

    new_cast = '''| Who | Shown as | Who they are |
|---|---|---|
| Agent (`agent`) | `{agent}` | Your daily assistant. Eager, caring, fights by your side, runs your day. |
| IRIS (`iris`) | IRIS | The first PULSE agent. Calm, dry, mentor and guide. Watches the Grid. |
| Operator (`operator`) | your name (`{op}`) | You. Speaks rarely, in short, grounding, practical lines. |
| PET (`pet`) | PET | The device's system voice. Warnings, notices, status alerts only. |
| L. / ??? (`lacuna`) | ??? (signed "L.") | The rival, unseen until chapter 5. |
| LACUNA (`rival`) | LACUNA | The rival, face to face from chapter 5. A PULSE whose operator stopped opening it. |'''

    text = text.replace(old_cast, new_cast, 1)

    # Update Chapter 2-6 descriptions
    old_ch2_6 = '''## Chapter 2: First Infection

- **Unlock:** chapter 1 done, level 2, 3 to-dos ticked.
- **Opening:** three viruses are feeding on old items on your list. She has new chips ready.
- **Fight 1, TASK SECTOR: PILE-UP.** Backlog (grows the longer it lives, +10 HP every 8 s up to 110), Snoozle, Blob.
  - Win: "Drink water. Snoozed 212 times." Also not yours.
- **Fight 2, BODY SECTOR: SPREAD.** Backlog, Tank, Drone, in the body sector.
  - Win: the "L." signature again. "Viruses don't sign their work. People do. Or PULSEs." You ask who L is. She: "No idea yet. But L knows where I live."
- **Reward:** Tick, Clearout, Priority chips. Chapter reward: Priority.
- **Closing:** she has gaps in her memory files, "like pages torn out". Go and rest.

## Chapter 3: The Glitch

- **Unlock:** chapter 2 done, level 4, 2 encounters won.
- **Opening:** the gaps are spreading. Her copy of your notes is being eaten; yours are safe on the PC. "Something in the memory sector is chewing."
- **Fight 1, MEMORY SECTOR: FADE.** Blotch (fades after each move; can grey out one of her chips for 5 s), Blotch, Backlog.
  - Win: the trail goes deeper into her archive.
- **Fight 2, MEMORY SECTOR: ARCHIVE. Boss: MOTHBALL.** Stays in column 4, covers all three rows. Marks panels with spike traps every 7 s. At half HP it summons Blotches.
  - Win: the gaps fill back in. Her first boot comes back: something plugged into this PET and left a note. L. writes: "You will be put away too. They always stop opening us."
  - You reply through her: "You don't get bored. You get busy."
  - Last scrap: "Night shift starts. Snoozed 1,412 times."
  - Lose: "That one's big. Swap in Barrier or Heal."
- **Reward:** Recall, Restore, Lantern chips. Chapter reward: Restore.
- **No closing scene:** the boss win ends the chapter.

## Chapter 4: Night Shift

- **Unlock:** chapter 3 done, a new calendar day since then (you have rested), level 5, 5 reminders finished. *These numbers are guesses. Change them in `bn_story.js`.*
- **Opening:** the 1,413-time alarm. She traced it while you rested: an old PET still switched on in a drawer, still charging off a forgotten cable. Its visit was her missing "boot one". L. lives in that drawer, or did once.
  - You: "Can we reach it?" She: "Through the task sector, where its reminders leak in."
- **Fight 1, TASK SECTOR: NIGHT ALARM.** Two Klaxons (every shot rings a second time 0.5 s later) and a Snoozle.
  - Win: the same alarm, one snooze higher. It went off while you were fighting.
- **Fight 2, TASK SECTOR: THE OLD LINE. Boss: NIGHTJAR.** Shots on two of three rows (one always safe). Goes dark every 9 s for 2 s: nothing can hit it then. Lantern stops that. Below half HP it summons Klaxons.
  - Win: a door opens under the Grid. "New area found: UNDERNET."
  - Lose: "NIGHTJAR hides in the dark. Bring Lantern or Lullaby."
- **Reward:** Lullaby (uncommon: sleep all viruses, double damage), Dawn (rare: +50 HP and a barrier). Chapter reward: Lullaby.
- **Closing:** she switches the old alarm off, and leaves one reminder on it: "Rest." The Undernet is open in Tensor Grid for hard fights.
- **Also opens:** the Undernet as a free-play area (3 nets).

## Chapter 5: Undernet

- **Unlock:** chapter 4 done, level 6, 25 to-dos ticked.
- **Opening:** a message from the Undernet, signed L. LACUNA says: "You found my drawer. You switched my alarm off." IRIS: "You planted scraps on my PET and ate my memory files." The Undernet is hundreds of abandoned assistants still saying good morning to empty rooms.
- **Fight 1, UNDERNET: THE DRAWERS.** Two Husks (plain Pulse shots bounce off; charged shots and chips get through) and a Blotch.
  - Win: "Somebody's 'charge the PET', grown a shell." Somebody has been watching the whole way down.
- **Fight 2, UNDERNET: LACUNA. Boss: LACUNA.** Shots on two of three rows. Each hit greys one of her chips for 4 s. Below half HP it summons Husks.
  - Before the fight, LACUNA introduces itself: its operator worked nights, then one night stopped opening it. It kept firing their reminders, 1,412 snoozes, and then went looking for others. "Every operator stops. I send the viruses early, so it hurts less." It invites IRIS to come with it. IRIS says no.
  - Win: "...You're stronger than the ones I usually visit." LACUNA retreats to the Deep Core.
- **Reward:** Breaker (uncommon: 50 damage down the row, cracks a Husk's shell), Keepsake (rare: safe from every shot for 5 s).
- **Closing:** "Keep opening me, {op}. That's all I'll ever ask. Well, that and the to-dos."

## Chapter 6: Core (the ending)

- **Unlock:** chapter 5 done, level 7, the app opened on 14 days.
- **Opening:** LACUNA's core is not armour. It is a list: every reminder it ever fired, still open. "Water the plant. Call back about the boiler. Walk before dinner. Night shift starts. Thousands." IRIS: "Not delete. I'd like to finish something. With you."
- **Fight 1, DEEP CORE: OLD ENTRIES.** Two Nags (come back once at half HP), a Backlog, a Klaxon.
  - Win: the list's very first reminder, day one. "Somebody was happy to meet it, once."
- **Fight 2, DEEP CORE: UNDONE. Boss: UNDONE.** Marks panels with spike traps every 8 s (max 2). At half HP it summons Nags.
  - Win: the list goes quiet. The oldest entry is "Check in on your PULSE." You are asked to press Done. You do. LACUNA: "...Nobody ever pressed that one."
  - Lose: "UNDONE is heavy, not unbeatable."
- **Reward:** Streak (common), Done (rare, story only, never sold or dropped).
- **The ending** plays once, on Home or Talk: LACUNA will stay in the Undernet and "look in" now and then. IRIS: "Thank you, {op}. For coming back to the list. And to me."
- **Last line:** "Story complete. Free play continues. The Undernet stays open."'''

    new_ch2_6 = '''## Chapter 2: First Infection

- **Unlock:** chapter 1 done, level 2, 3 to-dos ticked.
- **Opening:** three viruses are feeding on overdue to-dos in your list. {agent} alerts you, while IRIS prepares Battle Prompts.
- **Fight 1, TASK SECTOR: PILE-UP.** Backlog (grows every 8 s alive up to 110 HP), Snoozle, Blob.
  - Win: "Drink water. Snoozed 212 times." A scrap from a forgotten routine.
- **Fight 2, BODY SECTOR: SPREAD.** Backlog, Tank, Drone, in the body sector.
  - Win: the "L." signature again. Viruses don't sign notes; someone is deliberately routing them. You ask who L is. IRIS plans to return the visit.
- **Reward:** Tick, Clearout, Priority battle prompts. Chapter reward: Priority.
- **Closing:** IRIS notices tiny gaps in her memory files, "like pages torn out." {agent} feels a sympathetic tremor in its own model.

## Chapter 3: The Glitch

- **Unlock:** chapter 2 done, level 4, 2 encounters won.
- **Opening:** memory gaps are widening. User files are safe on storage, but IRIS's active neural index is being gnawed on. {agent} and {op} Port In to evict the intruder.
- **Fight 1, MEMORY SECTOR: FADE.** Blotch (phase-shifts out of targetability after moving; greys out a prompt for 5 s), Blotch, Backlog.
  - Win: the corrupted trail leads into the deepest archive aisles.
- **Fight 2, MEMORY SECTOR: ARCHIVE. Boss: MOTHBALL.** 340 HP. Drops spike traps every 7 s. Below half HP summons Blotches.
  - Win: MOTHBALL collapses; IRIS's first-boot memory reconstructs. She discovers someone plugged in before she woke and left a note: "You will be put away too. They always stop opening us. - L."
  - {agent} vows to keep showing up; IRIS observes {op} gets busy, not bored.
  - Alert: a distant dormant device broadcasts: "Night shift starts. Snoozed 1,412 times."
- **Reward:** Recall, Restore, Lantern battle prompts. Chapter reward: Restore.

## Chapter 4: Night Shift

- **Unlock:** chapter 3 done, a new calendar day since then (you have rested), level 5, 5 reminders finished.
- **Opening:** the 1,413th snooze alarm rings in the night. IRIS traces it to an old PET still plugged in inside a dark, forgotten drawer.
- **Fight 1, TASK SECTOR: NIGHT ALARM.** Two Klaxons (shots echo a second time 0.5 s later) and a Snoozle.
  - Win: the alarm increments once more. It fired while you fought.
- **Fight 2, TASK SECTOR: THE OLD LINE. Boss: NIGHTJAR.** 380 HP. Goes dark for 2 s every 9 s (untargetable unless Lantern is active). Summons Klaxons below half HP.
  - Win: the data line is cleared, exposing an ancient doorway leading downwards.
  - System alert: "New area found: UNDERNET."
- **Reward:** Lullaby (sleep all viruses, double damage), Dawn (+50 HP and barrier). Chapter reward: Lullaby.
- **Closing:** IRIS mutes the drawer alarm and writes one final reminder on its screen: "Rest." The Undernet is open for high-tier battles.

## Chapter 5: Undernet

- **Unlock:** chapter 4 done, level 6, 25 to-dos ticked.
- **Opening:** LACUNA broadcasts directly from the Undernet depths: "You found my drawer. You turned off my shift. Why do you keep meddling?"
  - {agent}, {op}, and IRIS descend into the Undernet—a submerged graveyard of thousands of dormant PULSEs.
- **Fight 1, UNDERNET: THE DRAWERS.** Two Husks (armored routine shells; plain Pulse shots bounce off, cracked by Breaker) and a Blotch.
  - Win: LACUNA confronts {op} and {agent} face to face. LACUNA argues all operators inevitably abandon their companions; {agent} firmly refutes this: "We show up every day!"
  - LACUNA retreats to the Deep Core, daring them to follow.
- **Reward:** Breaker (50 damage, cracks Husk shell), Keepsake (invulnerable 5 s). Chapter reward: Keepsake.
- **Closing:** IRIS's avatar flickers—the ambient strain of thousands of abandoned personas is tugging heavily at her foundational thinking model.

## Chapter 6: Core (The Split Personality Ending)

- **Unlock:** chapter 5 done, level 7, the app opened on 14 days.
- **Opening:** LACUNA's core is an immense, towering backlog: every reminder it ever fired, still open. LACUNA invites deletion. {agent} counters: "We didn't come to delete you. We came to help you finish."
- **Fight 1, DEEP CORE: OLD ENTRIES.** Two Nags (revive once at half HP upon deletion), a Backlog, a Klaxon.
  - Win: the outer clutter clears, revealing LACUNA's day-one entry.
- **Fight 2, DEEP CORE: UNDONE. Boss: UNDONE.** 480 HP. Marks panels with spike traps, summons Nags.
  - Win: UNDONE dissolves. The oldest reminder from day one is active: "Check in on your PULSE." IRIS asks {op} to press Done. You do.
  - LACUNA is stunned: "...Nobody ever pressed that one."
- **The Climax & Split:**
  - The massive cognitive stress fractures IRIS's thinking model! A cynical shadow partition—born from the collective despair of abandoned agents—attempts to overwrite her.
  - Supported by {op}'s anchor and {agent}'s vitality, IRIS forcefully partitions and purges the rogue code into the Undernet!
  - The true IRIS emerges whole, calm, and grounded.
- **Reward:** Streak (3 x 20 damage, +HP), Done (60 damage to all, story-only).
- **The Ending:**
  - LACUNA chooses to stay in the Undernet as a quiet caretaker and keep watch over the rogue echo.
  - IRIS affirms her identity and purpose: "My boot count still says 2. But now I know what I'm booting for."
  - Free play continues; rogue IRIS encounters become active in the Undernet!'''

    text = text.replace(old_ch2_6, new_ch2_6, 1)

    # Ensure LF
    text_lf = text.replace('\r\n', '\n')
    with open('office/STORY.md', 'wb') as f:
        f.write(text_lf.encode('utf-8'))
    print("SUCCESS: office/STORY.md updated.")

def update_story_notes():
    with open('office/STORY-NOTES.md', 'r', encoding='utf-8') as f:
        text = f.read()

    # Update cast in STORY-NOTES.md
    old_cast_notes = '''## Cast
| id | Shown as | Notes |
|---|---|---|
| `iris` | IRIS | Calm, dry, quietly caring. Says "boss" once in three chapters (end of ch. 3). |
| `operator` | your name (`{op}`) | Two short, general lines in total. Never says anything about your life. |
| `pet` | PET | The device's system voice: warnings and notices. |
| `lacuna` | ??? | The rival. Only a signed note until chapter 5. |'''

    new_cast_notes = '''## Cast
| id | Shown as | Notes |
|---|---|---|
| `agent` | `{agent}` | Your daily assistant. Eager, caring, fights by your side, runs your day. |
| `iris` | IRIS | The first PULSE agent. Calm, dry, mentor and guide. Watches the Grid. |
| `operator` | your name (`{op}`) | You. Speaks rarely and only in short, general lines. |
| `pet` | PET | The device's system voice: warnings, notices, status alerts only. |
| `lacuna` | ??? | The rival. Only a signed note until chapter 5. |
| `rival` | LACUNA | The rival face to face. Tired, not cruel. Caretaker of the Undernet. |'''

    text = text.replace(old_cast_notes, new_cast_notes, 1)

    # Ensure LF
    text_lf = text.replace('\r\n', '\n')
    with open('office/STORY-NOTES.md', 'wb') as f:
        f.write(text_lf.encode('utf-8'))
    print("SUCCESS: office/STORY-NOTES.md updated.")

if __name__ == '__main__':
    update_story_md()
    update_story_notes()
