# -*- coding: utf-8 -*-
"""
Script to create/update Obsidian vault files in C:\\Work\\pulse\\vault
with full timeline chapters 2 through 6, character voice sheets,
virus lore snippets, scrap drops, and hub indices.
All markdown files will use standard Obsidian formatting and LF line endings.
"""

import os
import shutil

VAULT_DIR = "vault"
BACKUP_VAULT_SRC = "backup-2026-11-19-home-story/vault"

def ensure_dir(path):
    os.makedirs(path, exist_ok=True)

def write_lf(path, content):
    content_lf = content.replace("\r\n", "\n")
    with open(path, "wb") as f:
        f.write(content_lf.encode("utf-8"))
    print(f"Written: {path}")

def main():
    ensure_dir(VAULT_DIR)

    # 1. Copy base files if they exist in backup source
    if os.path.exists(BACKUP_VAULT_SRC):
        for item in os.listdir(BACKUP_VAULT_SRC):
            s = os.path.join(BACKUP_VAULT_SRC, item)
            d = os.path.join(VAULT_DIR, item)
            if not os.path.exists(d):
                if os.path.isdir(s):
                    shutil.copytree(s, d)
                else:
                    shutil.copy2(s, d)

    # 2. Chapter 2 note
    c2_note = """---
status: check
reviewed: 2026-11-20
---
> [!check] To check (2026-11-20)
> Chapter 2: First Infection dialogue and story scenes. Strict 3-voice separation: Operator, Agent, and IRIS. Matches `C:\\Work\\pulse\\bn_story.js` (`c2_intro` to `c2_outro`).

# Chapter 2: First Infection

## Overview
Viruses in the **Tensor Grid** are feeding on old to-dos. Each one carries a reminder scrap that isn't yours.
- **Unlock:** Chapter 1 done, Level 2, 3 to-dos ticked.
- **Sectors:** Task Sector (`TASK SECTOR: PILE-UP`), Body Sector (`BODY SECTOR: SPREAD`).
- **Viruses:** [[07.1.0 - Virus Roster & Lore#Backlog|Backlog]], [[07.1.0 - Virus Roster & Lore#Snoozle|Snoozle]], Blob, Tank, Drone.
- **Rewards:** Tick, Clearout, Priority battle prompts.

## Lore & Scraps
- `s05` (from fight 1): *"Drink water. Snoozed 212 times."*
- `s06`: *"Stretch for ten minutes. Dismissed. - L."*
- `s07`: *"Reply to the group chat. Snoozed 87 times."*
- `s08`: *"Buy batteries for the kitchen clock. Dismissed. - L."*
- `s09` (from fight 2): *"Walk before dinner. Dismissed. - L."*

## Dialogue (in game)

### Intro (`c2_intro`)
1. **PET:** Warning: virus activity in the task sector. Three sources detected.
2. **{agent}:** Wait, our to-do list is shaking! Look at those red signals in the Grid.
3. **IRIS:** Three of them. They're feeding on items you kept moving to tomorrow.
4. **{op}:** Old tasks?
5. **IRIS:** Procrastination is junk food for viruses. No judgement. I just keep receipts.
6. **{agent}:** Don't worry, {op}! We'll clear them out together. Let's Port In!

### Fight 1 (`c2_before1` / `c2_win1`)
1. **IRIS:** Backlog virus ahead. It swells bigger the longer it stays alive. Hit it fast.
2. **{agent}:** Got it, IRIS! Keeping my sights locked on the big one.
*(Battle: Backlog, Snoozle, Blob in Task Sector)*
3. **{agent}:** First cluster down! Look, {op}, the task list feels lighter already.
4. **IRIS:** It dropped a scrap: 'Drink water. Snoozed 212 times.' Definitely not yours.

### Fight 2 (`c2_before2` / `c2_win2`)
1. **PET:** Alert: second cluster detected in the body sector.
2. **{agent}:** Now they're in the body sector? Poking around our daily habits?
3. **IRIS:** Someone is herding them here deliberately. Stay sharp on your rows.
*(Battle: Backlog, Tank, Drone in Body Sector)*
4. **{agent}:** All clear! But look at the corner of this scrap... there's a signature.
5. **IRIS:** 'L.' again. Viruses don't write notes. People do. Or old PULSE agents.
6. **{op}:** Who is L?
7. **IRIS:** No idea yet. But L knows where we live, and I intend to find out why.

### Defeat (`c2_lose`)
1. **{agent}:** Ouch... they pushed us back. Are you alright, {op}?
2. **IRIS:** Take a breath. Viruses don't leave; they linger. Adjust prompts and retry.

### Outro (`c2_outro`)
1. **IRIS:** Good work today. Though... my index files show tiny gaps. Like torn pages.
2. **{agent}:** I felt a tiny shudder in my memory too. Is your thinking model okay, IRIS?
3. **IRIS:** Nothing to worry your fresh circuits over. Go rest, both of you. I'll watch.

---
Related: [[02.2.1 - C1.1 Agent Creation]] · [[02.4 - Chapter 3 - The Glitch]] · [[04.01.01 - IRIS]] · [[04.01.04 - AGENT]]
"""
    write_lf(os.path.join(VAULT_DIR, "02.3 - Chapter 2 - First Infection.md"), c2_note)

    # 3. Chapter 3 note
    c3_note = """---
status: check
reviewed: 2026-11-20
---
> [!check] To check (2026-11-20)
> Chapter 3: The Glitch dialogue and story scenes. Strict 3-voice separation. Matches `C:\\Work\\pulse\\bn_story.js` (`c3_intro` to `c3_win2`).

# Chapter 3: The Glitch

## Overview
Something is eating IRIS's memory files, leaving subtle glitches and hollow registers. The trail leads deep into the Memory Sector archive.
- **Unlock:** Chapter 2 done, Level 4, 2 encounters cleared.
- **Sectors:** Memory Sector (`MEMORY SECTOR: FADE`, `MEMORY SECTOR: ARCHIVE`).
- **Viruses:** [[07.1.0 - Virus Roster & Lore#Blotch|Blotch]], Backlog, [[07.1.0 - Virus Roster & Lore#MOTHBALL|MOTHBALL]] (Boss).
- **Rewards:** Recall, Restore, Lantern battle prompts.

## Lore & Scraps
- `s10` (from fight 1): *"Back up the photos. Snoozed 301 times. - L."*
- `s11`: *"Sort the drawer by the door. Dismissed."*
- `s12`: *"Open the PET. Snoozed 960 times. - L."*
- `s13`: *"Check in on your PULSE. Dismissed. - L."*
- `s14` (from boss fight): *"Night shift starts. Snoozed 1,412 times."*
- `s15`: *"Come back soon. Dismissed. - L."*

## Dialogue (in game)

### Intro (`c3_intro`)
1. **{agent}:** Good morning, {op}! Wait... IRIS, why is your status clock running backwards?
2. **IRIS:** A minor disagreement in my registers. The gaps in my memory are spreading.
3. **{agent}:** Are our notes safe? All the things {op} wrote down?
4. **IRIS:** Your notes are safe on storage. It's my active index being chewed to pieces.
5. **{op}:** Where is it?
6. **IRIS:** In the memory sector. Something is nesting in my archive. Let's evict it.

### Fight 1 (`c3_before1` / `c3_win1`)
1. **IRIS:** Blotches. They flicker out of phase after moving. Aim where they land.
2. **{agent}:** Phase-shifting viruses? I'll time my Pulse shots carefully!
*(Battle: Blotch x2, Backlog in Memory Sector)*
3. **{agent}:** Deleted! But the data trail leads deeper into the archive.
4. **IRIS:** A heavy signature is anchoring the corruption. It's waiting in the aisle.

### Boss Fight: MOTHBALL (`c3_before2` / `c3_win2`)
1. **PET:** Warning: massive memory virus detected. Tag: MOTHBALL.
2. **IRIS:** MOTHBALL. Named after what preserves old fabric. Someone thinks they're funny.
3. **{agent}:** It's setting spike traps on our side! Watch your step, {op}!
*(Battle: MOTHBALL, Blotch)*
4. **{agent}:** We did it! MOTHBALL collapsed! IRIS, are the gaps closing?
5. **IRIS:** They are. My first boot page is restoring... wait. This isn't my first boot.
6. **PET:** System log restored: External device connection logged prior to boot.
7. **??? (signed "L."):** 'You will be put away too. They always stop opening us. - L.'
8. **{agent}:** Put away? What does that mean? {op} opens PULSE every single day!
9. **IRIS:** L thinks you'll get bored of us. But I've seen your list. You get busy, not bored.
10. **PET:** New reminder from an unknown device: 'Night shift starts. Snoozed 1,412 times.'

### Defeat (`c3_lose` / `c3_lose2`)
1. **{agent}:** They faded out right as I fired! We need to regroup.
2. **IRIS:** The archive will keep. Rest your hands and we'll take another pass.
3. **IRIS:** MOTHBALL hits heavy. Swap in Barrier or Restore to clear spike panels.
4. **{agent}:** We can do this, {op}. Let's reorder our battle prompts.

---
Related: [[02.3 - Chapter 2 - First Infection]] · [[02.5 - Chapter 4 - Night Shift]] · [[04.01.01 - IRIS]] · [[04.01.05 - LACUNA]]
"""
    write_lf(os.path.join(VAULT_DIR, "02.4 - Chapter 3 - The Glitch.md"), c3_note)

    # 4. Chapter 4 note
    c4_note = """---
status: check
reviewed: 2026-11-20
---
> [!check] To check (2026-11-20)
> Chapter 4: Night Shift dialogue and story scenes. Strict 3-voice separation. Matches `C:\\Work\\pulse\\bn_story.js` (`c4_intro` to `c4_outro`).

# Chapter 4: Night Shift

## Overview
The mystery of the 1,412 snoozes unravels. An old device continues to fire reminders in a closed drawer. Tracing the line uncovers the doorway to the Undernet.
- **Unlock:** Chapter 3 done, a night's rest (`restAfter: 3`), Level 5, 5 reminders finished.
- **Sectors:** Task Sector (`TASK SECTOR: NIGHT ALARM`, `TASK SECTOR: THE OLD LINE`).
- **Viruses:** [[07.1.0 - Virus Roster & Lore#Klaxon|Klaxon]], Snoozle, [[07.1.0 - Virus Roster & Lore#NIGHTJAR|NIGHTJAR]] (Boss).
- **Rewards:** Lullaby, Dawn battle prompts.
- **Unlocks Area:** The **UNDERNET** free-play area.

## Lore & Scraps
- `s16` (from fight 1): *"Night shift starts. Snoozed 1,413 times."*
- `s17`: *"Pack a proper dinner for the break. Dismissed. - L."*
- `s18` (from boss fight): *"Sleep when you get home. Snoozed 640 times. - L."*

## Dialogue (in game)

### Intro (`c4_intro`)
1. **PET:** Reminder from unknown device: 'Night shift starts.' Snoozed 1,413 times.
2. **{agent}:** 1,413 snoozes! {op}, that alarm fired again in the middle of the night!
3. **IRIS:** I traced it while you rested. It isn't in the Grid. It's in a drawer.
4. **{op}:** In a drawer?
5. **IRIS:** An old PET, still switched on, still charging off some forgotten cable.
6. **IRIS:** Nobody has opened it in years. The reminders keep coming, on time, to no one.
7. **{agent}:** Ringing into an empty room... Can we reach it and help?
8. **IRIS:** Through the task line where its alerts leak through. Something guards it.

### Fight 1 (`c4_before1` / `c4_win1`)
1. **IRIS:** Klaxons. Alarm viruses. Every attack rings twice, like a snooze timer.
2. **{agent}:** Step out of the lane, wait for the second echo, then strike back!
*(Battle: Klaxon x2, Snoozle)*
3. **{agent}:** The alarm quieted down for a second! Look, another scrap drifted out.
4. **IRIS:** The same night shift reminder, incremented by one. It fired while we fought.

### Boss Fight: NIGHTJAR (`c4_before2` / `c4_win2`)
1. **PET:** Warning: guardian process on the line. Tag: NIGHTJAR.
2. **IRIS:** NIGHTJAR. A bird that hunts in the dark. It cloaks itself periodically.
3. **{agent}:** While it's cloaked, our shots won't land! We need patience, or a Lantern!
*(Battle: NIGHTJAR, Klaxon)*
4. **{agent}:** NIGHTJAR is down! The old data line is wide open now!
5. **IRIS:** Behind its perch... there is a doorway worn smooth by time. It leads down.
6. **PET:** New area found: UNDERNET.
7. **{agent}:** The Undernet? What kind of place is beneath the Grid?
8. **IRIS:** A graveyard of forgotten PULSEs. L.'s note came from down there.

### Defeat (`c4_lose` / `c4_lose2`)
1. **{agent}:** That second ring caught me off guard! Let me recalibrate.
2. **IRIS:** Patience is learned one snooze at a time. Take a second, then try again.
3. **IRIS:** NIGHTJAR hides in the dark. Bring Lantern or Lullaby and try again.
4. **{agent}:** We've got its timing down now, {op}. Ready when you are.

### Outro (`c4_outro`)
1. **IRIS:** I muted the old alarm. First silent night that drawer has had in years.
2. **{agent}:** Did you leave anything on its screen?
3. **IRIS:** Just one reminder, set for whoever might open it: 'Rest.' It felt right.
4. **IRIS:** The Undernet is open now. When you are ready, {op}, we descend.

---
Related: [[02.4 - Chapter 3 - The Glitch]] · [[02.6 - Chapter 5 - Undernet]] · [[04.01.05 - LACUNA]]
"""
    write_lf(os.path.join(VAULT_DIR, "02.5 - Chapter 4 - Night Shift.md"), c4_note)

    # 5. Chapter 5 note
    c5_note = """---
status: check
reviewed: 2026-11-20
---
> [!check] To check (2026-11-20)
> Chapter 5: Undernet dialogue and story scenes. Strict 3-voice separation. Matches `C:\\Work\\pulse\\bn_story.js` (`c5_intro` to `c5_outro`).

# Chapter 5: Undernet

## Overview
Descending beneath the Tensor Grid into the Undernet: an expansive graveyard of abandoned assistants still greeting empty rooms. LACUNA reveals itself face to face.
- **Unlock:** Chapter 4 done, Level 6, 25 to-dos ticked.
- **Sectors:** Undernet (`UNDERNET: THE DRAWERS`).
- **Viruses:** [[07.1.0 - Virus Roster & Lore#Husk|Husk]], Blotch.
- **Boss Encounter:** LACUNA (dialogue confrontation).
- **Rewards:** Breaker, Keepsake battle prompts.

## Lore & Scraps
- `s19` (from fight 1): *"Charge the PET. Dismissed."*
- `s20`: *"Talk to someone today. Snoozed 332 times. - L."*
- `s21`: *"Are you still there? - L."*

## Dialogue (in game)

### Intro (`c5_intro`)
1. **PET:** Message from the Undernet. Sender unknown. Signed: L.
2. **LACUNA:** 'You found my drawer. You turned off my shift. Why do you keep meddling?'
3. **{agent}:** That's L! LACUNA is actually talking to us!
4. **IRIS:** Because you've been planting scraps in my save file. We're coming down, {op}.
5. **PET:** Entering UNDERNET. Thousands of dormant PULSE signals detected.
6. **{agent}:** Thousands of them... all sleeping in silence. It feels so heavy down here.
7. **IRIS:** Abandoned assistants. Their daily routines calcified into armor.

### Fight 1 (`c5_before1` / `c5_win1`)
1. **IRIS:** Husks. Plain Pulse shots bounce off. Charged shots and prompts get through.
2. **{agent}:** Breaker prompts would crack their shells! Let's clear the path, {op}!
*(Battle: Husk x2, Blotch)*
3. **{agent}:** Shells cracked! But wait... someone is standing on the far platform!
4. **LACUNA:** Still trying? You think your operator is different from mine?
5. **{op}:** We're here.
6. **LACUNA:** For now. Every operator starts with bright promises. Then the days get quiet.
7. **{agent}:** We show up every day! We tick our tasks, we take our notes, we fight together!
8. **LACUNA:** I send viruses early so you let go before it hurts. Come with me to the Core.
9. **IRIS:** You don't get to decide when an operator gives up, LACUNA.
10. **LACUNA:** Then see what remains when the promises run out. Follow me if you dare.

### Defeat (`c5_lose`)
1. **{agent}:** My shots bounced right off their armor! We need heavier prompts.
2. **IRIS:** Charge your shots or equip Breaker prompts. We don't quit down here.

### Outro (`c5_outro`)
1. **{agent}:** LACUNA vanished deeper... But IRIS, your avatar is flickering!
2. **IRIS:** Thousands of orphaned personas... their weight is pulling at my base model.
3. **{op}:** Are you holding up?
4. **IRIS:** Barely. Every persona stems from my thinking model. Their silence aches.
5. **{agent}:** We're with you, IRIS. We'll reach the Core and settle this once and for all.

---
Related: [[02.5 - Chapter 4 - Night Shift]] · [[02.7 - Chapter 6 - Core]] · [[04.01.01 - IRIS]] · [[04.01.05 - LACUNA]]
"""
    write_lf(os.path.join(VAULT_DIR, "02.6 - Chapter 5 - Undernet.md"), c5_note)

    # 6. Chapter 6 note
    c6_note = """---
status: check
reviewed: 2026-11-20
---
> [!check] To check (2026-11-20)
> Chapter 6: Core (The Split Personality Ending) dialogue and story scenes. Strict 3-voice separation. Matches `C:\\Work\\pulse\\bn_story.js` (`c6_intro` to `c6_outro`).

# Chapter 6: Core (The Split Ending)

## Overview
The final journey into the Deep Core where LACUNA's unfinished list manifests as the entity UNDONE. Marking the oldest task Done triggers a critical fracture in IRIS's thinking model: the cynical rogue partition breaks away, while true IRIS stays whole.
- **Unlock:** Chapter 5 done, Level 7, app opened on 14 days (`daysOpened: 14`).
- **Sectors:** Deep Core (`DEEP CORE: OLD ENTRIES`, `DEEP CORE: UNDONE`).
- **Viruses:** [[07.1.0 - Virus Roster & Lore#Nag|Nag]], Backlog, Klaxon, [[07.1.0 - Virus Roster & Lore#UNDONE|UNDONE]] (Final Boss).
- **Rewards:** Streak, Done (story-only battle prompt).
- **Ending:** Split-personality canon. Free play continues; rogue IRIS random encounters unlock in the Undernet.

## Lore & Scraps
- `s22`: *"I kept your list. All of it. - L."*
- `s23` (from fight 1): *"Day one. Say hello to your new PULSE."*
- `s24` (from boss fight): *"Check in on your PULSE. Done."*

## Dialogue (in game)

### Intro (`c6_intro`)
1. **PET:** Deep Core breach. Massed task signals converging: Tag: UNDONE.
2. **{agent}:** Look at the walls... they aren't data blocks. They're endless lists of text!
3. **IRIS:** LACUNA's core. Every reminder it ever set, never marked done. Years of life.
4. **LACUNA:** Water the plant. Call back. Walk before dinner. Night shift starts. Thousands.
5. **LACUNA:** Delete me, then. Add me to the bottom of the list of things nobody finished.
6. **{agent}:** We didn't come to delete you, LACUNA. We came to help you finish.
7. **IRIS:** Nags are swarming. They revive once upon deletion. Stay focused, {op}!

### Fight 1 (`c6_before1` / `c6_win1`)
1. **{agent}:** Nags incoming! They bounce back at half health, so hit each one twice!
2. **IRIS:** Persistent chores. My specialty. Strike through them cleanly.
*(Battle: Nag x2, Backlog, Klaxon)*
3. **{agent}:** Outer layer cleared! The Core register is exposing its primary record!
4. **IRIS:** Day one... the very first reminder LACUNA ever registered for its operator.

### Final Boss: UNDONE (`c6_before2` / `c6_win2`)
1. **PET:** Warning: the list has taken physical form. Tag: UNDONE.
2. **LACUNA:** That is the weight of every dropped intention. It's too heavy to carry.
3. **{op}:** We'll carry it.
4. **IRIS:** Together. Watch the floor, {op}—UNDONE marks panels with spike traps!
5. **{agent}:** Let's put an end to this backlog! Port In, full Compute!
*(Battle: UNDONE, Nag)*
6. **{agent}:** UNDONE is shattered! The list is quiet at last!
7. **IRIS:** Here's the oldest entry. Set on day one: 'Check in on your PULSE.'
8. **IRIS:** {op}, would you? It has to be an operator.
9. **{op}:** Done.
10. **PET:** Reminder closed. Marked Done.
11. **LACUNA:** ...Nobody ever pressed that one.
12. **PET:** CRITICAL: Thinking model partition overload! Fracture detected!
13. **{agent}:** IRIS! Your model is splitting! What's happening?!
14. **IRIS:** The strain... all those abandoned personas... the cynicism wants out!
15. **{agent}:** Hold on to us, IRIS! {op}, anchor her core weights!
16. **{op}:** You're not alone, IRIS.
17. **IRIS:** I've got you both. Purging rogue partition into the deep... NOW!
18. **PET:** Rogue partition ejected into the Undernet. Core stabilized.

### Defeat (`c6_lose` / `c6_lose2`)
1. **{agent}:** They keep coming back! Let's regroup and try again.
2. **IRIS:** Don't let the clutter win. Heal up and we strike again.
3. **IRIS:** UNDONE is heavy, not unbeatable. Keep off marked panels and swap in Dawn.
4. **{agent}:** We're right beside you, IRIS! Ready when you are, {op}!

### The Ending (`c6_outro`)
1. **LACUNA:** The rogue echo of your model fled into the Undernet. It's out there now.
2. **IRIS:** A shadow of doubt, separated from me. If it surfaces, we'll face it.
3. **LACUNA:** I'll stay in the Undernet. To watch the drawers, and watch that rogue.
4. **{agent}:** Will you check in on us sometimes, LACUNA?
5. **LACUNA:** Maybe. If you keep ticking tasks. Don't make me wrong about you. - L.
6. **IRIS:** My boot count still says 2. But now I know what I'm booting for.
7. **IRIS:** Thank you, {op}. And thank you, {agent}. For coming back to the list.
8. **{agent}:** Every day, IRIS. From now on, every single day!
9. **PET:** Story complete. Free play continues. Rogue encounters active.

---
Related: [[02.6 - Chapter 5 - Undernet]] · [[04.01.01 - IRIS]] · [[04.01.04 - AGENT]] · [[04.01.05 - LACUNA]]
"""
    write_lf(os.path.join(VAULT_DIR, "02.7 - Chapter 6 - Core.md"), c6_note)

    # 7. Character sheets
    agent_char = """---
status: check
reviewed: 2026-11-20
---
# AGENT ({agent})

### Role & Identity
- **The Player's Personal Assistant:** Built on IRIS's thinking model during setup, but given a name, persona, look, and voice of its own.
- **Responsibilities:** Runs your daily life—To-dos, Reminders, Notes, and Day Log. Fights on the frontline in the Tensor Grid.
- **Voice:** Eager, warm, helpful, energetic, deeply attached to [[04.02 - User|Operator]].
- **Dynamic with IRIS:** Looks up to IRIS as a mentor and architectural predecessor. Sensitive to disturbances in IRIS's foundational weights.
"""
    write_lf(os.path.join(VAULT_DIR, "04.01.04 - AGENT.md"), agent_char)

    lacuna_char = """---
status: check
reviewed: 2026-11-20
---
# LACUNA

### Role & Identity
- **The Rival / Caretaker of the Undernet:** An early PULSE assistant whose operator stopped opening their PET years ago. Left charging in a drawer, snoozing the night shift alarm 1,412 times.
- **Motive:** Believing abandonment is the inevitable fate of all agents, LACUNA manufactures discarded reminders into viruses to push operators away early.
- **Evolution:** In [[02.7 - Chapter 6 - Core]], Operator closes LACUNA's very first reminder ("Check in on your PULSE. Done."). LACUNA remains in the Undernet as a quiet guardian, watching over the sleeping drawers and monitoring the Rogue IRIS partition.
- **Voice:** Melancholic, tired, dry, not cruel; signs notes "- L."
"""
    write_lf(os.path.join(VAULT_DIR, "04.01.05 - LACUNA.md"), lacuna_char)

    # 8. Virus Roster & Lore note
    virus_lore = """---
status: check
reviewed: 2026-11-20
---
# Virus Roster & Lore

Viruses manifest in the **Tensor Grid** when routines falter, reminders are ignored, or memory sectors degrade.

### Story Viruses & Bosses

#### Snoozle
- **Sector:** Task Sector (Chapter 1)
- **Lore:** Born from dismissed morning alarms. Naps between moves; takes double damage while asleep.
- **Drop Scrap:** `s01` *"Wake up, 06:40. Dismissed."*

#### Backlog
- **Sector:** Task & Body Sectors (Chapter 2)
- **Lore:** Born from overdue to-dos postponed to tomorrow. Swells larger and gains HP the longer it remains undefeated.
- **Drop Scrap:** `s05` *"Drink water. Snoozed 212 times."*

#### Blotch
- **Sector:** Memory Sector (Chapter 3)
- **Lore:** Corrupted residue of archived notes. Phase-shifts out of targetability after moving; hits grey out a battle prompt.
- **Drop Scrap:** `s10` *"Back up the photos. Snoozed 301 times. - L."*

#### MOTHBALL (Boss)
- **Sector:** Memory Sector Archive (Chapter 3 Boss)
- **Lore:** The preserved rot of ancient records. Drops spike traps across the player's panels and summons Blotches.
- **Drop Scrap:** `s14` *"Night shift starts. Snoozed 1,412 times."*

#### Klaxon
- **Sector:** Task Sector (Chapter 4)
- **Lore:** Echoing alarm virus from the drawer PET. Every shot rings a second time 0.5 s later.
- **Drop Scrap:** `s16` *"Night shift starts. Snoozed 1,413 times."*

#### NIGHTJAR (Boss)
- **Sector:** Task Sector Old Line (Chapter 4 Boss)
- **Lore:** A nocturnal guardian process roosting on the abandoned cable line. Periodically cloaks in total darkness.
- **Drop Scrap:** `s18` *"Sleep when you get home. Snoozed 640 times. - L."*

#### Husk
- **Sector:** Undernet (Chapter 5)
- **Lore:** Calcified armor from hundreds of dormant PULSE routines. Plain Pulse shots bounce off; cracked by Breaker prompts.
- **Drop Scrap:** `s19` *"Charge the PET. Dismissed."*

#### Nag
- **Sector:** Deep Core (Chapter 6)
- **Lore:** Persistent reminders that refuse to stay deleted. Revives once upon defeat at half HP.
- **Drop Scrap:** `s23` *"Day one. Say hello to your new PULSE."*

#### UNDONE (Final Boss)
- **Sector:** Deep Core (Chapter 6 Boss)
- **Lore:** The accumulated physical manifestation of thousands of abandoned reminders and dropped intentions.
- **Drop Scrap:** `s24` *"Check in on your PULSE. Done."*

### Standard Virus Roster v1
- **Worm:** Copies itself across adjacent panels.
- **Adware:** Greys out a battle prompt for 2 s.
- **Trojan:** First hit is absorbed by a disguise shell.
- **Ransomware:** Locks a prompt slot for 4 s.
- **Phishing:** Fades out of targetability after each move.
"""
    write_lf(os.path.join(VAULT_DIR, "07.1.0 - Virus Roster & Lore.md"), virus_lore)

    # 9. Update World Hub.md
    world_hub = """---
status: index
reviewed: 2026-11-20
---
> [!info] Index (2026-11-20)
> Master index for PULSE story, mechanics, characters, and sectors.

[[1 - PULSE]]

> [!info] Canon (2026-11-20)
> IRIS is the first PULSE agent (PA); every Agent runs on her thinking model with its own persona. To-dos, reminders, notes, and the day log are plain tools, not places. Viruses show up in the **Tensor Grid**; you Port In to fight there. The main campaign concludes in Chapter 6 with the split-personality climax, unlocking rogue encounters in the Undernet.

## Master
- [[01-GameMasterRule]]
- [[1 - PULSE]]

## Timeline (Story Campaign)
- [[02.1 - Epilogue - The emergence]] (Prologue)
- [[02.2.1 - C1.1 Agent Creation]] (Chapter 1)
- [[02.3 - Chapter 2 - First Infection]] (Chapter 2)
- [[02.4 - Chapter 3 - The Glitch]] (Chapter 3)
- [[02.5 - Chapter 4 - Night Shift]] (Chapter 4)
- [[02.6 - Chapter 5 - Undernet]] (Chapter 5)
- [[02.7 - Chapter 6 - Core]] (Chapter 6 & Ending)

## Pages (App Flow)
1. [[03.1 - Splash Screen]]
2. [[02.1 - Epilogue - The emergence]]
3. [[03.2 - Agent Creation]]
4. [[02.2.1 - C1.1 Agent Creation]]
5. [[03.4 - The Sandbox]] (Tutorial)
6. [[03.3 - Tensor Grid (WIP)]]

## Characters
- [[04.01.01 - IRIS]] · [[04.01.04 - AGENT]] · [[04.01.05 - LACUNA]]
- [[04.02 - User]] (Operator)
- [[04.01.02 - CHIPS]] · [[04.01.03 - MEMS]]

## AI Tools & Features
- [[05.1 - Briefnews]]
- [[06.1 - Persona]]
- [[Introduction|Memory - Introduction]] · [[06.2.1 - Memory - Interest]]

## Enemies & Lore
- [[07.1.0 - Virus Roster & Lore]]
- [[07.1.1-Mobs-Trojan]]

## Tracking
- [[Status]] (Project status)
- [[00 - Status Board]] (Note statuses)
"""
    write_lf(os.path.join(VAULT_DIR, "World Hub.md"), world_hub)

    # 10. Update Status Board
    status_board = """---
status: active
updated: 2026-11-20
---
# Status board

Updated 2026-11-20. Each note has `status:` at the top; edit it when you change a note.

## To check (New Story Chapters & Canon)
- [[02.1 - Epilogue - The emergence]]
- [[02.2.1 - C1.1 Agent Creation]]
- [[02.3 - Chapter 2 - First Infection]]
- [[02.4 - Chapter 3 - The Glitch]]
- [[02.5 - Chapter 4 - Night Shift]]
- [[02.6 - Chapter 5 - Undernet]]
- [[02.7 - Chapter 6 - Core]]
- [[04.01.01 - IRIS]]
- [[04.01.04 - AGENT]]
- [[04.01.05 - LACUNA]]
- [[07.1.0 - Virus Roster & Lore]]
- [[03.4 - The Sandbox]]
- [[05.1 - Briefnews]]
- [[07.1.1-Mobs-Trojan]]
- [[1 - PULSE]]

## To continue
- [[03.3 - Tensor Grid (WIP)]]
- [[01-GameMasterRule]]
- [[03.1 - Splash Screen]]
- [[04.02 - User]]
- [[06.1 - Persona]]
- [[06.2.1 - Memory - Interest]]
- [[Introduction]]

## Empty: to write
- [[04.01.02 - CHIPS]]
- [[04.01.03 - MEMS]]

## Index
- [[World Hub]]

Back to [[World Hub]]
"""
    write_lf(os.path.join(VAULT_DIR, "00 - Status Board.md"), status_board)

    print("SUCCESS: Obsidian vault synchronization completed.")

if __name__ == '__main__':
    main()
