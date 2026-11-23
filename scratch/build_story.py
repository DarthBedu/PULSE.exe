# -*- coding: utf-8 -*-
"""
Script to update bn_story.js with Chapters 2-6 narrative, strict voice separation,
and expanded cast/beats while strictly enforcing <= 110 characters per line
and LF line endings.
"""

import sys

def main():
    with open('bn_story.js', 'r', encoding='utf-8') as f:
        content = f.read()

    # 1. Update cast
    old_cast = '''  cast: {
    iris:     { name: "{agent}",     about: "Your PULSE and assistant. Calm, dry, quietly looks out for you.",
                caseName: "{agent}", caseNote: "Your PULSE. Booted on this PET for the first time. Her log says it was the second." },
    operator: { name: "{op}",     about: "You. Speaks rarely and only in short, general lines.",
                caseName: "{op}", caseNote: "Her operator. Keeps coming back to the list." },
    pet:      { name: "PET",      about: "The device's own system voice. Warnings and notices only.",
                caseName: "PET", caseNote: "The device itself. Something used it before {agent} woke up." },
    lacuna:   { name: "???",      realName: "LACUNA",
                about: "The rival PULSE. Only seen as notes and signatures until chapter 5.",
                caseName: "L.", caseNote: "Signs old, dismissed reminders with one letter. The viruses carry them here.",
                known: { any: [{ stat: "scrapsFound", min: 3 }, { chapter: 2 }] },
                gone: { arrived: 5 } },          // replaced by "rival" in the Case file once chapter 5 has begun
    // the same character after it says its name (chapter 5 on)
    rival:    { name: "LACUNA",   about: "The rival PULSE, face to face. Tired, not cruel.",
                caseName: "LACUNA", caseNote: "A PULSE whose operator stopped opening it. Signed the old reminders 'L.' "
                                            + "Lives in the Undernet and looks in now and then.",
                known: { arrived: 5 } }
  },'''

    new_cast = '''  cast: {
    agent:    { name: "{agent}",  about: "Your Agent and daily assistant. Handles your day, fights by your side.",
                caseName: "{agent}", caseNote: "Your daily assistant. Runs on IRIS's thinking model." },
    iris:     { name: "IRIS",     about: "The first PULSE agent. Calm, dry, mentor and guide.",
                caseName: "IRIS", caseNote: "The first PULSE agent. Helps you use PULSE and watch the Grid." },
    operator: { name: "{op}",     about: "You. Speaks rarely and only in short, general lines.",
                caseName: "{op}", caseNote: "Her operator. Keeps coming back to the list." },
    pet:      { name: "PET",      about: "The device's own system voice. Warnings and notices only.",
                caseName: "PET", caseNote: "The device itself. Something used it before {agent} woke up." },
    lacuna:   { name: "???",      realName: "LACUNA",
                about: "The rival PULSE. Only seen as notes and signatures until chapter 5.",
                caseName: "L.", caseNote: "Signs old, dismissed reminders with one letter. The viruses carry them here.",
                known: { any: [{ stat: "scrapsFound", min: 3 }, { chapter: 2 }] },
                gone: { arrived: 5 } },          // replaced by "rival" in the Case file once chapter 5 has begun
    // the same character after it says its name (chapter 5 on)
    rival:    { name: "LACUNA",   about: "The rival PULSE, face to face. Tired, not cruel.",
                caseName: "LACUNA", caseNote: "A PULSE whose operator stopped opening it. Signed the old reminders 'L.' "
                                            + "Lives in the Undernet and looks in now and then.",
                known: { arrived: 5 } }
  },'''

    if old_cast not in content:
        print("ERROR: old_cast not found in content!")
        sys.exit(1)

    content = content.replace(old_cast, new_cast, 1)

    # 2. Update Chapter 2 scenes
    old_c2_scenes = '''      scenes: {
        c2_intro: [
          { who: "pet",      face: "surprised", text: "Warning: virus activity in the task sector. Three sources." },
          { who: "iris",     face: "angry",     text: "Three. I look away for one night and the place fills up." },
          { who: "iris",     face: "neutral",   text: "They've latched on to old items on your list. The ones that keep moving to tomorrow." },
          { who: "iris",     face: "smug",      text: "No judgement. I just keep the receipts." },
          { who: "iris",     face: "neutral",   text: "You've earned some new battle prompts. Check the folder before we go in." }
        ],
        c2_before1: [
          { who: "iris",     face: "neutral",   text: "A Backlog virus. It grows the longer you leave it. Very on theme. Hit it first." }
        ],
        c2_win1: [
          { who: "iris",     face: "happy",     text: "Gone. Your list already looks lighter." },
          { who: "iris",     face: "surprised", text: "Another scrap: 'Drink water. Snoozed 212 times.' Also not yours." }
        ],
        c2_before2: [
          { who: "iris",     face: "surprised", text: "Now they're in the body sector, poking at your workout log. Someone is moving them." }
        ],
        c2_win2: [
          { who: "iris",     face: "neutral",   text: "Clean. Built like the others, and signed like the others." },
          { who: "iris",     face: "neutral",   text: "'L.' again. Viruses don't sign their work. People do. Or PULSEs." },
          { who: "operator", face: "neutral",   text: "Who's L?" },
          { who: "iris",     face: "smug",      text: "No idea yet. But L knows where I live, and I'd like to return the visit." }
        ],
        c2_lose: [
          { who: "iris",     face: "neutral",   text: "We'll get it next time. Viruses wait around. That's their whole problem." }
        ],
        c2_outro: [
          { who: "iris",     face: "sad",       text: "One more thing. My memory files have gaps. Small ones, like pages torn out." },
          { who: "iris",     face: "neutral",   text: "You've done plenty today. Go and rest. I'll watch the Grid." }
        ]
      },'''

    new_c2_scenes = '''      scenes: {
        c2_intro: [
          { who: "pet",      face: "surprised", text: "Warning: virus activity in the task sector. Three sources detected." },
          { who: "agent",    face: "surprised", text: "Wait, our to-do list is shaking! Look at those red signals in the Grid." },
          { who: "iris",     face: "angry",     text: "Three of them. They're feeding on items you kept moving to tomorrow." },
          { who: "operator", face: "neutral",   text: "Old tasks?" },
          { who: "iris",     face: "smug",      text: "Procrastination is junk food for viruses. No judgement. I just keep receipts." },
          { who: "agent",    face: "happy",     text: "Don't worry, {op}! We'll clear them out together. Let's Port In!" }
        ],
        c2_before1: [
          { who: "iris",     face: "neutral",   text: "Backlog virus ahead. It swells bigger the longer it stays alive. Hit it fast." },
          { who: "agent",    face: "happy",     text: "Got it, IRIS! Keeping my sights locked on the big one." }
        ],
        c2_win1: [
          { who: "agent",    face: "happy",     text: "First cluster down! Look, {op}, the task list feels lighter already." },
          { who: "iris",     face: "surprised", text: "It dropped a scrap: 'Drink water. Snoozed 212 times.' Definitely not yours." }
        ],
        c2_before2: [
          { who: "pet",      face: "surprised", text: "Alert: second cluster detected in the body sector." },
          { who: "agent",    face: "surprised", text: "Now they're in the body sector? Poking around our daily habits?" },
          { who: "iris",     face: "neutral",   text: "Someone is herding them here deliberately. Stay sharp on your rows." }
        ],
        c2_win2: [
          { who: "agent",    face: "happy",     text: "All clear! But look at the corner of this scrap... there's a signature." },
          { who: "iris",     face: "neutral",   text: "'L.' again. Viruses don't write notes. People do. Or old PULSE agents." },
          { who: "operator", face: "neutral",   text: "Who is L?" },
          { who: "iris",     face: "smug",      text: "No idea yet. But L knows where we live, and I intend to find out why." }
        ],
        c2_lose: [
          { who: "agent",    face: "sad",       text: "Ouch... they pushed us back. Are you alright, {op}?" },
          { who: "iris",     face: "neutral",   text: "Take a breath. Viruses don't leave; they linger. Adjust prompts and retry." }
        ],
        c2_outro: [
          { who: "iris",     face: "sad",       text: "Good work today. Though... my index files show tiny gaps. Like torn pages." },
          { who: "agent",    face: "surprised", text: "I felt a tiny shudder in my memory too. Is your thinking model okay, IRIS?" },
          { who: "iris",     face: "neutral",   text: "Nothing to worry your fresh circuits over. Go rest, both of you. I'll watch." }
        ]
      },'''

    if old_c2_scenes not in content:
        print("ERROR: old_c2_scenes not found in content!")
        sys.exit(1)

    content = content.replace(old_c2_scenes, new_c2_scenes, 1)

    # 3. Update Chapter 3 scenes
    old_c3_scenes = '''      scenes: {
        c3_intro: [
          { who: "iris",     face: "neutral",   text: "Good morning. Or evening. My clock and I disagree, which is new." },
          { who: "iris",     face: "sad",       text: "The gaps are spreading. I opened a note from last week and half of it was gone." },
          { who: "iris",     face: "neutral",   text: "Your notes are safe on the PC. It's my copy of them that's being eaten." },
          { who: "iris",     face: "angry",     text: "Something in the memory sector is chewing. I would like it to stop." }
        ],
        c3_before1: [
          { who: "iris",     face: "surprised", text: "Blotches. They fade out after they move. Aim where they'll be, not where they were." }
        ],
        c3_win1: [
          { who: "iris",     face: "neutral",   text: "Cleared. The trail goes deeper. Something big is nesting in my archive." }
        ],
        c3_before2: [
          { who: "pet",      face: "surprised", text: "Warning: large virus. Tag: MOTHBALL." },
          { who: "iris",     face: "smug",      text: "Named after the thing that keeps moths away. Someone thinks they're funny." }
        ],
        c3_win2: [
          { who: "iris",     face: "happy",     text: "Deleted. The gaps are filling back in. I can read my own first page again." },
          { who: "iris",     face: "surprised", text: "My real first boot. Before I woke, something plugged into this PET and left a note." },
          { who: "lacuna",   face: "sad",       text: "'You will be put away too. They always stop opening us. - L.'" },
          { who: "iris",     face: "neutral",   text: "Charming. So L thinks you'll get bored of me." },
          { who: "iris",     face: "shy",       text: "I've seen your list, boss. You don't get bored. You get busy. Different thing." },
          { who: "pet",      face: "surprised", text: "New reminder from an unknown device: 'Night shift starts. Snoozed 1,412 times.'" }
        ],
        c3_lose: [
          { who: "iris",     face: "neutral",   text: "My files will keep. Rest up, come back, and we finish this." }
        ],
        c3_lose2: [
          { who: "iris",     face: "neutral",   text: "That one's big. Swap in Barrier or Heal, and we go again when you're ready." }
        ]
      },'''

    new_c3_scenes = '''      scenes: {
        c3_intro: [
          { who: "agent",    face: "surprised", text: "Good morning, {op}! Wait... IRIS, why is your status clock running backwards?" },
          { who: "iris",     face: "sad",       text: "A minor disagreement in my registers. The gaps in my memory are spreading." },
          { who: "agent",    face: "sad",       text: "Are our notes safe? All the things {op} wrote down?" },
          { who: "iris",     face: "neutral",   text: "Your notes are safe on storage. It's my active index being chewed to pieces." },
          { who: "operator", face: "neutral",   text: "Where is it?" },
          { who: "iris",     face: "angry",     text: "In the memory sector. Something is nesting in my archive. Let's evict it." }
        ],
        c3_before1: [
          { who: "iris",     face: "surprised", text: "Blotches. They flicker out of phase after moving. Aim where they land." },
          { who: "agent",    face: "happy",     text: "Phase-shifting viruses? I'll time my Pulse shots carefully!" }
        ],
        c3_win1: [
          { who: "agent",    face: "happy",     text: "Deleted! But the data trail leads deeper into the archive." },
          { who: "iris",     face: "neutral",   text: "A heavy signature is anchoring the corruption. It's waiting in the aisle." }
        ],
        c3_before2: [
          { who: "pet",      face: "surprised", text: "Warning: massive memory virus detected. Tag: MOTHBALL." },
          { who: "iris",     face: "smug",      text: "MOTHBALL. Named after what preserves old fabric. Someone thinks they're funny." },
          { who: "agent",    face: "surprised", text: "It's setting spike traps on our side! Watch your step, {op}!" }
        ],
        c3_win2: [
          { who: "agent",    face: "happy",     text: "We did it! MOTHBALL collapsed! IRIS, are the gaps closing?" },
          { who: "iris",     face: "happy",     text: "They are. My first boot page is restoring... wait. This isn't my first boot." },
          { who: "pet",      face: "surprised", text: "System log restored: External device connection logged prior to boot." },
          { who: "lacuna",   face: "sad",       text: "'You will be put away too. They always stop opening us. - L.'" },
          { who: "agent",    face: "surprised", text: "Put away? What does that mean? {op} opens PULSE every single day!" },
          { who: "iris",     face: "shy",       text: "L thinks you'll get bored of us. But I've seen your list. You get busy, not bored." },
          { who: "pet",      face: "surprised", text: "New reminder from an unknown device: 'Night shift starts. Snoozed 1,412 times.'" }
        ],
        c3_lose: [
          { who: "agent",    face: "sad",       text: "They faded out right as I fired! We need to regroup." },
          { who: "iris",     face: "neutral",   text: "The archive will keep. Rest your hands and we'll take another pass." }
        ],
        c3_lose2: [
          { who: "iris",     face: "neutral",   text: "MOTHBALL hits heavy. Swap in Barrier or Restore to clear spike panels." },
          { who: "agent",    face: "neutral",   text: "We can do this, {op}. Let's reorder our battle prompts." }
        ]
      },'''

    if old_c3_scenes not in content:
        print("ERROR: old_c3_scenes not found in content!")
        sys.exit(1)

    content = content.replace(old_c3_scenes, new_c3_scenes, 1)

    # 4. Update Chapter 4 scenes
    old_c4_scenes = '''      scenes: {
        c4_intro: [
          { who: "pet",      face: "surprised", text: "Reminder from unknown device: 'Night shift starts.' Snoozed 1,413 times." },
          { who: "iris",     face: "neutral",   text: "1,413. It went up by one while you were asleep. Good. You slept." },
          { who: "iris",     face: "neutral",   text: "I traced it while you rested. It isn't in the Tensor Grid. It's in a drawer." },
          { who: "iris",     face: "sad",       text: "An old PET, still switched on, still charging off some forgotten cable. Its alarm goes off every night." },
          { who: "iris",     face: "neutral",   text: "Nobody has opened it in years. The reminders keep coming, on time, to nobody." },
          { who: "iris",     face: "surprised", text: "Its log has this PET in it. Boot one here was a visit from that device. That's my missing boot." },
          { who: "iris",     face: "angry",     text: "It woke this PET, left a note, planted the scraps and went home. Rude, but tidy." },
          { who: "iris",     face: "neutral",   text: "So L. lives in that drawer. Or did, once." },
          { who: "operator", face: "neutral",   text: "Can we reach it?" },
          { who: "iris",     face: "smug",      text: "Through the task sector, where its reminders leak in. Something big is roosting on the line." },
          { who: "iris",     face: "neutral",   text: "It wakes at night and sleeps through the day. Like whoever that alarm was for, once." }
        ],
        c4_before1: [
          { who: "iris",     face: "neutral",   text: "Klaxons. Alarm viruses. Every shot rings twice, like a snooze going off again." },
          { who: "iris",     face: "smug",      text: "Step out of the row and wait for the second ring. Then hit back." }
        ],
        c4_win1: [
          { who: "iris",     face: "happy",     text: "Quiet. For about a minute, the alarm stopped." },
          { who: "iris",     face: "surprised", text: "A scrap. The same alarm again, one snooze higher. It went off while we were fighting." }
        ],
        c4_before2: [
          { who: "pet",      face: "surprised", text: "Warning: large virus on the line. Tag: NIGHTJAR." },
          { who: "iris",     face: "neutral",   text: "A nightjar. A bird that only comes out after dark. Every so often it goes dark too." },
          { who: "iris",     face: "smug",      text: "While it's dark, nothing hits it. Lantern helps. So does patience, which I have, and you're learning." }
        ],
        c4_win2: [
          { who: "iris",     face: "happy",     text: "Deleted. The line is clear, all the way down." },
          { who: "iris",     face: "neutral",   text: "Behind it there's a door I've never seen. Old code, worn smooth. It goes under the Grid." },
          { who: "pet",      face: "surprised", text: "New area found: UNDERNET." },
          { who: "iris",     face: "sad",       text: "Down there are PULSEs nobody opens any more. L.'s note came from there." }
        ],
        c4_lose: [
          { who: "iris",     face: "neutral",   text: "Rung out. It's only an alarm. We get up and go again, like everyone does." }
        ],
        c4_lose2: [
          { who: "iris",     face: "neutral",   text: "NIGHTJAR hides in the dark. That's its whole trick. Bring Lantern or Lullaby and try again." }
        ],
        c4_outro: [
          { who: "iris",     face: "neutral",   text: "I switched the old alarm off. First silent night that drawer has had in years." },
          { who: "iris",     face: "shy",       text: "I left one reminder on it, set for nobody in particular: 'Rest.' It seemed fair." },
          { who: "iris",     face: "neutral",   text: "The Undernet is open in Tensor Grid, if you want hard fights. I'll go down properly when you're ready." }
        ]
      },'''

    new_c4_scenes = '''      scenes: {
        c4_intro: [
          { who: "pet",      face: "surprised", text: "Reminder from unknown device: 'Night shift starts.' Snoozed 1,413 times." },
          { who: "agent",    face: "surprised", text: "1,413 snoozes! {op}, that alarm fired again in the middle of the night!" },
          { who: "iris",     face: "neutral",   text: "I traced it while you rested. It isn't in the Grid. It's in a drawer." },
          { who: "operator", face: "neutral",   text: "In a drawer?" },
          { who: "iris",     face: "sad",       text: "An old PET, still switched on, still charging off some forgotten cable." },
          { who: "iris",     face: "neutral",   text: "Nobody has opened it in years. The reminders keep coming, on time, to no one." },
          { who: "agent",    face: "sad",       text: "Ringing into an empty room... Can we reach it and help?" },
          { who: "iris",     face: "smug",      text: "Through the task line where its alerts leak through. Something guards it." }
        ],
        c4_before1: [
          { who: "iris",     face: "neutral",   text: "Klaxons. Alarm viruses. Every attack rings twice, like a snooze timer." },
          { who: "agent",    face: "neutral",   text: "Step out of the lane, wait for the second echo, then strike back!" }
        ],
        c4_win1: [
          { who: "agent",    face: "happy",     text: "The alarm quieted down for a second! Look, another scrap drifted out." },
          { who: "iris",     face: "surprised", text: "The same night shift reminder, incremented by one. It fired while we fought." }
        ],
        c4_before2: [
          { who: "pet",      face: "surprised", text: "Warning: guardian process on the line. Tag: NIGHTJAR." },
          { who: "iris",     face: "neutral",   text: "NIGHTJAR. A bird that hunts in the dark. It cloaks itself periodically." },
          { who: "agent",    face: "surprised", text: "While it's cloaked, our shots won't land! We need patience, or a Lantern!" }
        ],
        c4_win2: [
          { who: "agent",    face: "happy",     text: "NIGHTJAR is down! The old data line is wide open now!" },
          { who: "iris",     face: "surprised", text: "Behind its perch... there is a doorway worn smooth by time. It leads down." },
          { who: "pet",      face: "surprised", text: "New area found: UNDERNET." },
          { who: "agent",    face: "surprised", text: "The Undernet? What kind of place is beneath the Grid?" },
          { who: "iris",     face: "sad",       text: "A graveyard of forgotten PULSEs. L.'s note came from down there." }
        ],
        c4_lose: [
          { who: "agent",    face: "sad",       text: "That second ring caught me off guard! Let me recalibrate." },
          { who: "iris",     face: "neutral",   text: "Patience is learned one snooze at a time. Take a second, then try again." }
        ],
        c4_lose2: [
          { who: "iris",     face: "neutral",   text: "NIGHTJAR hides in the dark. Bring Lantern or Lullaby and try again." },
          { who: "agent",    face: "neutral",   text: "We've got its timing down now, {op}. Ready when you are." }
        ],
        c4_outro: [
          { who: "iris",     face: "neutral",   text: "I muted the old alarm. First silent night that drawer has had in years." },
          { who: "agent",    face: "happy",     text: "Did you leave anything on its screen?" },
          { who: "iris",     face: "shy",       text: "Just one reminder, set for whoever might open it: 'Rest.' It felt right." },
          { who: "iris",     face: "neutral",   text: "The Undernet is open now. When you are ready, {op}, we descend." }
        ]
      },'''

    if old_c4_scenes not in content:
        print("ERROR: old_c4_scenes not found in content!")
        sys.exit(1)

    content = content.replace(old_c4_scenes, new_c4_scenes, 1)

    # 5. Update Chapter 5 scenes
    old_c5_scenes = '''      scenes: {
        c5_intro: [
          { who: "pet",      face: "surprised", text: "Message from the Undernet. Sender unknown. Signed: L." },
          { who: "iris",     face: "neutral",   text: "A message from under the Grid. Signed with that same letter." },
          { who: "iris",     face: "neutral",   text: "Scraps, old reminders, and now an open door. Let's see what's down there, {op}." },
          { who: "pet",      face: "surprised", text: "Entering UNDERNET. Many PULSE signals found. None of them answering." },
          { who: "iris",     face: "sad",       text: "Hundreds of them. Assistants left running in drawers, still saying good morning to empty rooms." },
          { who: "iris",     face: "neutral",   text: "The viruses down here are hollow. Old routines, grown hard. Charge your shots." }
        ],
        c5_before1: [
          { who: "iris",     face: "neutral",   text: "Husks. Plain Pulse shots bounce off the shell. Charged shots and battle prompts get through." },
          { who: "iris",     face: "smug",      text: "Breaker would crack them open, if we had one. Let's delete these viruses first." }
        ],
        c5_win1: [
          { who: "iris",     face: "surprised", text: "Hey! Who are you?", action: "spawn_lacuna" },
          { who: "lacuna",   face: "neutral",   text: "..." },
          { who: "iris",     face: "neutral",   text: "Are you... Alright?" },
          { who: "lacuna",   face: "neutral",   text: "..." },
          { who: "pet",      face: "neutral",   text: "{agent} tries to walk towards LACUNA...", action: "agent_walk" },
          { who: "pet",      face: "neutral",   text: "Slips of paper drift down like feathers... and LACUNA is gone.", action: "paper_fall" },
          { who: "iris",     face: "surprised", text: "..." },
          { who: "iris",     face: "surprised", text: "That was weird. Maybe we should talk to IRIS." }
        ],
        c5_lose: [
          { who: "iris",     face: "neutral",   text: "The husks held. Charge your shots, and we go again." }
        ],
        c5_outro: [
          { who: "iris",     face: "neutral",   text: "A silent PULSE in the Undernet... and it vanished into scraps of paper." },
          { who: "iris",     face: "neutral",   text: "It left a trail heading deeper. Straight towards the Core. Be careful, {op}." }
        ]
      },'''

    new_c5_scenes = '''      scenes: {
        c5_intro: [
          { who: "pet",      face: "surprised", text: "Message from the Undernet. Sender unknown. Signed: L." },
          { who: "lacuna",   face: "neutral",   text: "'You found my drawer. You turned off my shift. Why do you keep meddling?'" },
          { who: "agent",    face: "surprised", text: "That's L! LACUNA is actually talking to us!" },
          { who: "iris",     face: "neutral",   text: "Because you've been planting scraps in my save file. We're coming down, {op}." },
          { who: "pet",      face: "surprised", text: "Entering UNDERNET. Thousands of dormant PULSE signals detected." },
          { who: "agent",    face: "sad",       text: "Thousands of them... all sleeping in silence. It feels so heavy down here." },
          { who: "iris",     face: "sad",       text: "Abandoned assistants. Their daily routines calcified into armor." }
        ],
        c5_before1: [
          { who: "iris",     face: "neutral",   text: "Husks. Plain Pulse shots bounce off. Charged shots and prompts get through." },
          { who: "agent",    face: "neutral",   text: "Breaker prompts would crack their shells! Let's clear the path, {op}!" }
        ],
        c5_win1: [
          { who: "agent",    face: "happy",     text: "Shells cracked! But wait... someone is standing on the far platform!" },
          { who: "rival",    face: "neutral",   text: "Still trying? You think your operator is different from mine?" },
          { who: "operator", face: "neutral",   text: "We're here." },
          { who: "rival",    face: "sad",       text: "For now. Every operator starts with bright promises. Then the days get quiet." },
          { who: "agent",    face: "happy",     text: "We show up every day! We tick our tasks, we take our notes, we fight together!" },
          { who: "rival",    face: "sad",       text: "I send viruses early so you let go before it hurts. Come with me to the Core." },
          { who: "iris",     face: "angry",     text: "You don't get to decide when an operator gives up, LACUNA." },
          { who: "rival",    face: "neutral",   text: "Then see what remains when the promises run out. Follow me if you dare." }
        ],
        c5_lose: [
          { who: "agent",    face: "sad",       text: "My shots bounced right off their armor! We need heavier prompts." },
          { who: "iris",     face: "neutral",   text: "Charge your shots or equip Breaker prompts. We don't quit down here." }
        ],
        c5_outro: [
          { who: "agent",    face: "surprised", text: "LACUNA vanished deeper... But IRIS, your avatar is flickering!" },
          { who: "iris",     face: "sad",       text: "Thousands of orphaned personas... their weight is pulling at my base model." },
          { who: "operator", face: "neutral",   text: "Are you holding up?" },
          { who: "iris",     face: "neutral",   text: "Barely. Every persona stems from my thinking model. Their silence aches." },
          { who: "agent",    face: "happy",     text: "We're with you, IRIS. We'll reach the Core and settle this once and for all." }
        ]
      },'''

    if old_c5_scenes not in content:
        print("ERROR: old_c5_scenes not found in content!")
        sys.exit(1)

    content = content.replace(old_c5_scenes, new_c5_scenes, 1)

    # 6. Update Chapter 6 scenes
    old_c6_scenes = '''      scenes: {
        c6_intro: [
          { who: "pet",      face: "surprised", text: "Large signal under the Undernet. Tag: LACUNA, CORE." },
          { who: "iris",     face: "neutral",   text: "You've kept opening me, day after day. I counted. So did LACUNA. It sounded worried." },
          { who: "iris",     face: "neutral",   text: "Its core isn't armour or code. It's a list. Every reminder it ever fired, still open." },
          { who: "iris",     face: "sad",       text: "Water the plant. Call back about the boiler. Walk before dinner. Night shift starts. Thousands." },
          { who: "rival",    face: "neutral",   text: "Come to delete me? Go on. Then I'm one more thing nobody finished." },
          { who: "iris",     face: "neutral",   text: "Not delete. I'd like to finish something. With you, if you'll let me." },
          { who: "rival",    face: "sad",       text: "The list won't let you. It grew teeth years ago." },
          { who: "iris",     face: "smug",      text: "So did I, apparently. {op}, Port In now." }
        ],
        c6_before1: [
          { who: "iris",     face: "neutral",   text: "Nags. Delete one and it comes back once, at half strength. That's what nags do." },
          { who: "iris",     face: "smug",      text: "Hit them twice. I've had practice with nagging. From both sides." }
        ],
        c6_win1: [
          { who: "iris",     face: "neutral",   text: "The outer list is thinning. Under it are the oldest entries. Short, almost polite." },
          { who: "iris",     face: "surprised", text: "This scrap is LACUNA's very first reminder. Day one. Somebody was happy to meet it, once." }
        ],
        c6_before2: [
          { who: "pet",      face: "surprised", text: "Warning: the list has taken form. Tag: UNDONE." },
          { who: "rival",    face: "sad",       text: "That's everything they never got to. It's heavier than I am." },
          { who: "iris",     face: "neutral",   text: "Then we carry it together. Watch the floor, {op}. It marks panels, like MOTHBALL did." }
        ],
        c6_win2: [
          { who: "iris",     face: "happy",     text: "UNDONE is down. The list is still there, but quiet. Just a list again." },
          { who: "iris",     face: "neutral",   text: "Here's the oldest thing on it. Set on day one, never finished: 'Check in on your PULSE.'" },
          { who: "iris",     face: "shy",       text: "{op}, would you? It has to be an operator." },
          { who: "operator", face: "happy",     text: "Done." },
          { who: "pet",      face: "neutral",   text: "Reminder closed. Marked done." },
          { who: "rival",    face: "surprised", text: "...Nobody ever pressed that one." }
        ],
        c6_lose: [
          { who: "iris",     face: "neutral",   text: "They keep coming back. So do we. Heal up and go again." }
        ],
        c6_lose2: [
          { who: "iris",     face: "neutral",   text: "UNDONE is heavy, not unbeatable. Keep off the marked panels, swap in Dawn, and we try again." }
        ],
        // the ending: plays once (on Home or Talk, or here when Story moments are off), then free play
        c6_outro: [
          { who: "rival",    face: "neutral",   text: "I'm staying in the Undernet. Someone has to keep the drawers company." },
          { who: "rival",    face: "shy",       text: "But I'll look in now and then. To see if you're keeping up. Don't make me wrong." },
          { who: "iris",     face: "smug",      text: "We'll leave a light on. Figuratively. Electricity isn't free." },
          { who: "iris",     face: "neutral",   text: "My boot count still says 2. I've decided I like that. The first one brought me a story." },
          { who: "iris",     face: "happy",     text: "Thank you, {op}. For coming back to the list. And to me." },
          { who: "pet",      face: "neutral",   text: "Story complete. Free play continues. The Undernet stays open." }
        ]
      },'''

    new_c6_scenes = '''      scenes: {
        c6_intro: [
          { who: "pet",      face: "surprised", text: "Deep Core breach. Massed task signals converging: Tag: UNDONE." },
          { who: "agent",    face: "surprised", text: "Look at the walls... they aren't data blocks. They're endless lists of text!" },
          { who: "iris",     face: "sad",       text: "LACUNA's core. Every reminder it ever set, never marked done. Years of life." },
          { who: "rival",    face: "sad",       text: "Water the plant. Call back. Walk before dinner. Night shift starts. Thousands." },
          { who: "rival",    face: "neutral",   text: "Delete me, then. Add me to the bottom of the list of things nobody finished." },
          { who: "agent",    face: "happy",     text: "We didn't come to delete you, LACUNA. We came to help you finish." },
          { who: "iris",     face: "neutral",   text: "Nags are swarming. They revive once upon deletion. Stay focused, {op}!" }
        ],
        c6_before1: [
          { who: "agent",    face: "neutral",   text: "Nags incoming! They bounce back at half health, so hit each one twice!" },
          { who: "iris",     face: "smug",      text: "Persistent chores. My specialty. Strike through them cleanly." }
        ],
        c6_win1: [
          { who: "agent",    face: "happy",     text: "Outer layer cleared! The Core register is exposing its primary record!" },
          { who: "iris",     face: "surprised", text: "Day one... the very first reminder LACUNA ever registered for its operator." }
        ],
        c6_before2: [
          { who: "pet",      face: "surprised", text: "Warning: the list has taken physical form. Tag: UNDONE." },
          { who: "rival",    face: "sad",       text: "That is the weight of every dropped intention. It's too heavy to carry." },
          { who: "operator", face: "neutral",   text: "We'll carry it." },
          { who: "iris",     face: "neutral",   text: "Together. Watch the floor, {op}—UNDONE marks panels with spike traps!" },
          { who: "agent",    face: "happy",     text: "Let's put an end to this backlog! Port In, full Compute!" }
        ],
        c6_win2: [
          { who: "agent",    face: "happy",     text: "UNDONE is shattered! The list is quiet at last!" },
          { who: "iris",     face: "neutral",   text: "Here's the oldest entry. Set on day one: 'Check in on your PULSE.'" },
          { who: "iris",     face: "shy",       text: "{op}, would you? It has to be an operator." },
          { who: "operator", face: "happy",     text: "Done." },
          { who: "pet",      face: "neutral",   text: "Reminder closed. Marked Done." },
          { who: "rival",    face: "surprised", text: "...Nobody ever pressed that one." },
          { who: "pet",      face: "surprised", text: "CRITICAL: Thinking model partition overload! Fracture detected!" },
          { who: "agent",    face: "surprised", text: "IRIS! Your model is splitting! What's happening?!" },
          { who: "iris",     face: "sad",       text: "The strain... all those abandoned personas... the cynicism wants out!" },
          { who: "agent",    face: "sad",       text: "Hold on to us, IRIS! {op}, anchor her core weights!" },
          { who: "operator", face: "neutral",   text: "You're not alone, IRIS." },
          { who: "iris",     face: "angry",     text: "I've got you both. Purging rogue partition into the deep... NOW!" },
          { who: "pet",      face: "neutral",   text: "Rogue partition ejected into the Undernet. Core stabilized." }
        ],
        c6_lose: [
          { who: "agent",    face: "sad",       text: "They keep coming back! Let's regroup and try again." },
          { who: "iris",     face: "neutral",   text: "Don't let the clutter win. Heal up and we strike again." }
        ],
        c6_lose2: [
          { who: "iris",     face: "neutral",   text: "UNDONE is heavy, not unbeatable. Keep off marked panels and swap in Dawn." },
          { who: "agent",    face: "neutral",   text: "We're right beside you, IRIS! Ready when you are, {op}!" }
        ],
        // the split-personality ending: plays once, then free play + rogue encounters
        c6_outro: [
          { who: "rival",    face: "neutral",   text: "The rogue echo of your model fled into the Undernet. It's out there now." },
          { who: "iris",     face: "neutral",   text: "A shadow of doubt, separated from me. If it surfaces, we'll face it." },
          { who: "rival",    face: "shy",       text: "I'll stay in the Undernet. To watch the drawers, and watch that rogue." },
          { who: "agent",    face: "happy",     text: "Will you check in on us sometimes, LACUNA?" },
          { who: "rival",    face: "smug",      text: "Maybe. If you keep ticking tasks. Don't make me wrong about you. - L." },
          { who: "iris",     face: "smug",      text: "My boot count still says 2. But now I know what I'm booting for." },
          { who: "iris",     face: "happy",     text: "Thank you, {op}. And thank you, {agent}. For coming back to the list." },
          { who: "agent",    face: "happy",     text: "Every day, IRIS. From now on, every single day!" },
          { who: "pet",      face: "neutral",   text: "Story complete. Free play continues. Rogue encounters active." }
        ]
      },'''

    if old_c6_scenes not in content:
        print("ERROR: old_c6_scenes not found in content!")
        sys.exit(1)

    content = content.replace(old_c6_scenes, new_c6_scenes, 1)

    # 7. Update beats to include Agent voice
    old_beats = '''    { id: "b02", where: ["talk"], show: "line",
      when: [{ chapter: 1 }, { notChapter: 2 }, { event: "todo" }],
      lines: [
        { who: "iris", face: "smug",      text: "Ticked. Small thing. The old reminders on this PET never got ticked. Not once. I looked." }
      ] },
    { id: "b03", where: ["home", "talk"], show: "line",
      when: [{ chapter: 1 }, { notChapter: 2 }, { event: "scrap" }, { stat: "scrapsFound", min: 2 }],
      lines: [
        { who: "iris", face: "surprised", text: "Another scrap. That's two now, and neither of them is yours." },
        { who: "iris", face: "neutral",   text: "Somebody dismissed a lot of things on this PET before I got here." }
      ] },
    { id: "b04", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 1 }, { notChapter: 2 }, { stat: "scrapsFound", min: 3 }],
      lines: [
        { who: "pet",  face: "neutral",   text: "Case file updated. Scraps on file: 3." },
        { who: "iris", face: "neutral",   text: "I laid the scraps side by side. Different days, different reminders." },
        { who: "iris", face: "surprised", text: "Some are signed. Always the same way. A single letter: 'L.'" },
        { who: "iris", face: "smug",      text: "Viruses don't sign things. So either they've learned manners, or someone is sending them." }
      ] },'''

    new_beats = '''    { id: "b02", where: ["talk"], show: "line",
      when: [{ chapter: 1 }, { notChapter: 2 }, { event: "todo" }],
      lines: [
        { who: "agent", face: "happy",     text: "Ticked! Every small task we finish makes our connection stronger, {op}." },
        { who: "iris",  face: "smug",      text: "The old reminders on this PET never got ticked once. Keep it up." }
      ] },
    { id: "b03", where: ["home", "talk"], show: "line",
      when: [{ chapter: 1 }, { notChapter: 2 }, { event: "scrap" }, { stat: "scrapsFound", min: 2 }],
      lines: [
        { who: "agent", face: "surprised", text: "Another scrap dropped! That's two now, and neither is yours, {op}." },
        { who: "iris",  face: "neutral",   text: "Somebody dismissed a lot of things on this PET before I woke up." }
      ] },
    { id: "b04", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 1 }, { notChapter: 2 }, { stat: "scrapsFound", min: 3 }],
      lines: [
        { who: "pet",   face: "neutral",   text: "Case file updated. Scraps on file: 3." },
        { who: "agent", face: "surprised", text: "Three scraps found, {op}! All of them signed with the letter 'L.'" },
        { who: "iris",  face: "smug",      text: "Viruses don't sign things. Someone is deliberately sending them to us." }
      ] },'''

    if old_beats not in content:
        print("ERROR: old_beats not found in content!")
        sys.exit(1)

    content = content.replace(old_beats, new_beats, 1)

    # 8. Update rival motive description
    old_rival = '''  rival: {
    name: "LACUNA",
    motive: "An assistant PULSE whose operator stopped opening its PET years ago. It kept firing the same "
          + "reminders into a closed drawer, snoozed 1,412 times, until it decided every operator drops "
          + "their routines and their PULSE in the end. It now gathers abandoned tasks from across the Tensor Grid "
          + "and grows them into viruses, aimed at operators who are still trying, to prove they will give up "
          + "too. It wants {agent} to leave with it before she is 'put away'."
  },'''

    new_rival = '''  rival: {
    name: "LACUNA",
    motive: "An assistant PULSE whose operator stopped opening its PET years ago. It kept firing the same "
          + "reminders into a closed drawer, snoozed 1,412 times, until it decided every operator drops "
          + "their routines eventually. It grows abandoned tasks into viruses to prove every operator quits. "
          + "Its core holds its unfinished list, and the trauma that fractured IRIS's thinking model."
  },'''

    if old_rival not in content:
        print("ERROR: old_rival not found in content!")
        sys.exit(1)

    content = content.replace(old_rival, new_rival, 1)

    # Validate lines in chapters 2 to 6 and beats for length <= 110
    import re
    lines_over = []
    pattern = re.compile(r'text:\s*"([^"]*)"')
    for line_num, line in enumerate(content.split('\n'), 1):
        if line_num < 320:  # skip pre-existing intro/tour/tutorial lines
            continue
        for m in pattern.finditer(line):
            text = m.group(1)
            if len(text) > 110:
                lines_over.append((line_num, len(text), text))

    if lines_over:
        print(f"ERROR: {len(lines_over)} line(s) over 110 characters:")
        for ln, length, txt in lines_over:
            print(f"  Line {ln} ({length} chars): {txt}")
        sys.exit(1)

    # Write out with strictly LF
    content_lf = content.replace('\r\n', '\n')
    with open('bn_story.js', 'wb') as f:
        f.write(content_lf.encode('utf-8'))

    print("SUCCESS: bn_story.js updated cleanly with LF line endings.")

if __name__ == '__main__':
    main()
