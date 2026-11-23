# -*- coding: utf-8 -*-
"""
Step 2: Update bn_story.js with Story Intermissions, strict 3-voice canon
(Chapter 1 replay + beats), scrapIntermissions for all 13 random scraps,
Chapter 5 stage actions, s21 fight link, and Chapter 1 Book helpers.
"""
import re
import sys

def must_replace(src, old, new, label):
    if old not in src:
        print(f"ERROR: target block '{label}' not found!")
        sys.exit(1)
    return src.replace(old, new, 1)

def main():
    with open('bn_story.js', 'r', encoding='utf-8') as f:
        s = f.read()

    # 1. Tutorial end + teaser + introIntermission
    old_tut = '''    end: "Trojan deleted. Practice done. Nothing was saved and there are no rewards. In real fights, Port In takes you into a sector of the Tensor Grid: clear its nets in order, then clear every sector to open the core, where the boss waits. Losing costs nothing, but each Battle Prompt you cast is used up: buy more in the Shop. With none left, a full COMPUTE fires a weak PULSE. Your battle prompts and presets are on the Agent page (Manage battle prompts on the menu), the shop on the Shop tab. Story chapters arrive on Main and Talk as you tick real to-dos and level up; a fight left for Later waits on the menu.",
    teaser:  "Something is hiding in the **Memory sector**...",   // 0.9.12 the stop-line at the very end (check)
    stay:    "The calibration has to finish first, {op}. Then I will take you back.",
    // 0.9.10 the pause rule: one short hint when another control is used ({what} = the lit control)
    wrong:   "Not that one, {op}. Use the lit {what}.",
    holdLonger: "Hold it longer, {op}, until the ring flashes.",
    teleStay: "Up or down, {op}: out of the lit lane.",   // 0.9.13 check
    restore: "Careful, {op}. I restored your HP. We repeat this step."
  },'''

    new_tut = '''    end: "Trojan deleted. Practice done. In real fights, Battle Prompts are used up when cast—buy more in the Shop. Your real to-dos and reminders earn Tokens and EXP.",
    teaser:  "Wait... something dropped out of that Trojan. Let's check it before we head back.",
    stay:    "The calibration has to finish first, {op}. Then I will take you back.",
    // 0.9.10 the pause rule: one short hint when another control is used ({what} = the lit control)
    wrong:   "Not that one, {op}. Use the lit {what}.",
    holdLonger: "Hold it longer, {op}, until the ring flashes.",
    teleStay: "Up or down, {op}: out of the lit lane.",   // 0.9.13 check
    restore: "Careful, {op}. I restored your HP. We repeat this step."
  },

  // Post-tutorial intermission: connects the first fight straight to Boot Count 2, Scrap s01, and Part 2's unlock goal.
  introIntermission: [
    { who: "pet",      face: "surprised", text: "System log alert: Boot count reads 2. Fractured reminder recovered." },
    { who: "iris",     face: "surprised", text: "Boot count 2? And this reminder: 'Wake up, 06:40. Dismissed.' That isn't yours, {op}." },
    { who: "agent",    face: "surprised", text: "Someone used this PET before I woke up! I filed the scrap in our Case File." },
    { who: "iris",     face: "neutral",   text: "Viruses carry these scraps when something breaks inside the Grid. We need to trace them." },
    { who: "iris",     face: "smug",      text: "Next lead: Part 2 opens when you reach Level 2 and tick 3 real to-dos. Let's start on Main." }
  ],'''
    s = must_replace(s, old_tut, new_tut, 'tutorial + introIntermission')

    # 2. Chapter 1 Replay scenes & teaser
    old_c1 = '''    {
      id: 1,
      title: "Boot",
      teaser: "{agent} wakes up on your PET for the first time. Her log says it is the second.",
      unlock: { all: [] },                    // always open: the first thing you see
      intro: "c1_intro",
      outro: "c1_outro",
      completeReward: ["Snooze"],
      fights: [
        { id: "c1_f1", area: "task", name: "TASK SECTOR: STRAY",
          enemies: [["snoozle", 4, 1]],
          traps: {},
          reward: "QuickShot",
          before: "c1_before", win: "c1_win", lose: "c1_lose", boss: false }
      ],
      scenes: {
        c1_intro: [
          { who: "pet",      face: "neutral",   text: "PET ready. PULSE program {agent}.EXE starting." },
          { who: "iris",     face: "neutral",   text: "Systems up. Setup's done, so this PET is officially mine. I'll run your day, and the odd fight." },
          { who: "iris",     face: "neutral",   text: "Your answers are saved, and I know what to call you. Properly this time: nice to meet you, {op}." },
          { who: "operator", face: "happy",     text: "Nice to meet you too." },
          { who: "iris",     face: "smug",      text: "Your to-do list and I are going to be very close. I apologise in advance." },
          { who: "iris",     face: "surprised", text: "Odd. My start-up log says boot count: 2. I have only started once." },
          { who: "iris",     face: "neutral",   text: "And a virus has turned up in the Tensor Grid, by your to-do list. On a fresh install. Let's clear it." }
        ],
        c1_before: [
          { who: "iris",     face: "neutral",   text: "Tap for a Pulse shot, hold to charge it. Battle Prompts are ready when the top bar fills." },
          { who: "iris",     face: "smug",      text: "That's a Snoozle. It naps between moves. Hit it while it sleeps. It hates that." }
        ],
        c1_win: [
          { who: "iris",     face: "happy",     text: "Deleted. Not bad for day one." },
          { who: "iris",     face: "neutral",   text: "It left a scrap behind. A reminder: 'Wake up, 06:40. Dismissed.'" },
          { who: "iris",     face: "surprised", text: "That isn't one of yours. It was on this PET before I was." }
        ],
        c1_lose: [
          { who: "iris",     face: "neutral",   text: "Knocked out. It happens. The Snoozle won't go far, it's far too lazy." },
          { who: "iris",     face: "neutral",   text: "Take a breath and try again. Charge a shot while it naps." }
        ],
        c1_outro: [
          { who: "iris",     face: "neutral",   text: "I'll keep an eye on that log. Meanwhile, tick a few things off your list." },
          { who: "iris",     face: "smug",      text: "Real tasks done make me stronger. Convenient for both of us." }
        ]
      },'''

    new_c1 = '''    {
      id: 1,
      title: "Boot",
      teaser: "Your first boot on this PET—yet IRIS's log says it is the second.",
      unlock: { all: [] },                    // always open: the first thing you see
      intro: "c1_intro",
      outro: "c1_outro",
      completeReward: ["Snooze"],
      fights: [
        { id: "c1_f1", area: "task", name: "TASK SECTOR: STRAY",
          enemies: [["snoozle", 4, 1]],
          traps: {},
          reward: "QuickShot",
          before: "c1_before", win: "c1_win", lose: "c1_lose", boss: false }
      ],
      scenes: {
        c1_intro: [
          { who: "pet",      face: "neutral",   text: "PET ready. PULSE program {agent}.EXE starting." },
          { who: "agent",    face: "happy",     text: "Systems up! Setup is done, {op}. I'll run your day and fight beside you." },
          { who: "operator", face: "happy",     text: "Good to have you." },
          { who: "iris",     face: "surprised", text: "Odd. My start-up log reads boot count: 2. Yet this PET has only booted once." },
          { who: "iris",     face: "neutral",   text: "And a stray virus just appeared in the Task Sector on a fresh install. Port In." }
        ],
        c1_before: [
          { who: "iris",     face: "neutral",   text: "Tap for a Pulse shot, hold to charge. Battle Prompts fire when Compute fills." },
          { who: "agent",    face: "smug",      text: "A Snoozle! It naps between moves—let's hit it hard while it sleeps!" }
        ],
        c1_win: [
          { who: "agent",    face: "happy",     text: "Deleted! Not bad at all for day one, {op}!" },
          { who: "iris",     face: "neutral",   text: "Wait. It dropped a scrap: 'Wake up, 06:40. Dismissed.'" },
          { who: "iris",     face: "surprised", text: "That isn't yours, {op}. Someone used this PET before either of us woke." }
        ],
        c1_lose: [
          { who: "agent",    face: "sad",       text: "Oof... it caught me off guard! Ready to try again, {op}?" },
          { who: "iris",     face: "neutral",   text: "Take a breath. Charge a Pulse shot while the Snoozle naps." }
        ],
        c1_outro: [
          { who: "iris",     face: "neutral",   text: "I filed that 06:40 scrap in your Case File. Keep an eye out for more." },
          { who: "agent",    face: "happy",     text: "Tick 3 to-dos and hit Level 2 to trace the next signal, {op}!" }
        ]
      },'''
    s = must_replace(s, old_c1, new_c1, 'chapter 1')

    # 3. Teasers for chapters 3, 4, 5
    s = must_replace(
        s,
        'teaser: "Something is eating {agent}\'s memory files, and it left a note on its way in.",',
        'teaser: "Something is eating IRIS\'s memory files, and it left a note on its way in.",',
        'ch3 teaser'
    )
    s = must_replace(
        s,
        'teaser: "An old device keeps firing the same reminder every night. {agent} traced it while you rested.",',
        'teaser: "An old device keeps firing the same reminder every night. IRIS traced it while you rested.",',
        'ch4 teaser'
    )
    s = must_replace(
        s,
        'teaser: "Under the Tensor Grid, among PULSEs nobody opens any more, someone has been waiting for {agent}.",',
        'teaser: "Under the Tensor Grid, among PULSEs nobody opens any more, LACUNA waits for {agent} and IRIS.",',
        'ch5 teaser'
    )

    # 4. Chapter 5 c5_win1 stage choreography cues
    old_c5_win1 = '''        c5_win1: [
          { who: "agent",    face: "happy",     text: "Shells cracked! But wait... someone is standing on the far platform!" },
          { who: "rival",    face: "neutral",   text: "Still trying? You think your operator is different from mine?" },
          { who: "operator", face: "neutral",   text: "We're here." },
          { who: "rival",    face: "sad",       text: "For now. Every operator starts with bright promises. Then the days get quiet." },
          { who: "agent",    face: "happy",     text: "We show up every day! We tick our tasks, we take our notes, we fight together!" },
          { who: "rival",    face: "sad",       text: "I send viruses early so you let go before it hurts. Come with me to the Core." },
          { who: "iris",     face: "angry",     text: "You don't get to decide when an operator gives up, LACUNA." },
          { who: "rival",    face: "neutral",   text: "Then see what remains when the promises run out. Follow me if you dare." }
        ],'''

    new_c5_win1 = '''        c5_win1: [
          { who: "agent",    face: "happy",     text: "Shells cracked! But wait... someone is standing on the far platform!", action: "spawn_lacuna" },
          { who: "rival",    face: "neutral",   text: "Still trying? You think your operator is different from mine?" },
          { who: "operator", face: "neutral",   text: "We're here." },
          { who: "rival",    face: "sad",       text: "For now. Every operator starts with bright promises. Then the days get quiet." },
          { who: "agent",    face: "happy",     text: "We show up every day! We tick our tasks, we take our notes, we fight together!", action: "agent_walk" },
          { who: "rival",    face: "sad",       text: "I send viruses early so you let go before it hurts. Come with me to the Core." },
          { who: "iris",     face: "angry",     text: "You don't get to decide when an operator gives up, LACUNA." },
          { who: "rival",    face: "neutral",   text: "Then see what remains when the promises run out. Follow me if you dare.", action: "paper_fall" }
        ],'''
    s = must_replace(s, old_c5_win1, new_c5_win1, 'c5_win1 actions')

    # 5. Update beats (b01 to b29 + new b30) with strict 3-voice canon and Intermission promotions
    old_beats = '''  beats: [
    // after chapter 1
    { id: "b01", where: ["home", "talk"], show: "line",
      when: [{ chapter: 1 }, { notChapter: 2 }],
      lines: [
        { who: "iris", face: "neutral",   text: "I checked the boot log again. Still says 2. I've decided to find that interesting, not alarming." }
      ] },
    { id: "b02", where: ["talk"], show: "line",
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
      ] },
    { id: "b05", where: ["home", "talk"], show: "line",
      when: [{ chapter: 1 }, { event: "newday" }, { gapDays: 2 }],
      lines: [
        { who: "iris", face: "neutral",   text: "You're back. I counted the days. Not in a needy way. In a log-file way." }
      ] },
    { id: "b06", where: ["home", "talk"], show: "line",
      when: [{ chapter: 1 }, { event: "levelup" }],
      lines: [
        { who: "iris", face: "happy",     text: "Level up. I can feel it in my Pulse shot. And, oddly, in my patience." }
      ] },
    { id: "b07", where: ["talk"], show: "line",
      when: [{ chapter: 1 }, { event: "remind" }],
      lines: [
        { who: "iris", face: "neutral",   text: "Done on time. Whoever left those scraps never managed that once. You did it without blinking." }
      ] },
    { id: "b08", where: ["home", "talk"], show: "line",
      when: [{ chapter: 1 }, { notChapter: 2 }, { hour: [23, 4] }],
      lines: [
        { who: "iris", face: "sad",       text: "It's late. Most of the old reminders were set for the night, too. Different hand, same hour." }
      ] },

    // after chapter 2
    { id: "b09", where: ["home", "talk"], show: "line",
      when: [{ chapter: 2 }, { notChapter: 3 }],
      lines: [
        { who: "iris", face: "sad",       text: "Two more gaps in my memory files since we last spoke. I'm keeping a list of what's missing." },
        { who: "iris", face: "smug",      text: "The list has a gap in it too. Very efficient of whoever is doing this." }
      ] },
    { id: "b10", where: ["talk"], show: "line",
      when: [{ chapter: 2 }, { notChapter: 3 }, { event: "todo" }],
      lines: [
        { who: "iris", face: "happy",     text: "Ticked. You keep coming back to your list. Whoever wrote the scraps stopped coming back to theirs." }
      ] },
    { id: "b11", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 2 }, { stat: "scrapsFound", min: 7 }],
      lines: [
        { who: "iris", face: "neutral",   text: "I sorted the scraps by date. They go back years, and then they all stop on the same night." },
        { who: "iris", face: "sad",       text: "After that, nothing. No ticks, no snoozes. Somebody stopped opening their PET." },
        { who: "iris", face: "neutral",   text: "The reminders kept firing anyway. Into an empty room. I'd rather not think about that for long." }
      ] },
    { id: "b12", where: ["home", "talk"], show: "line",
      when: [{ chapter: 2 }, { stat: "daysOpened", min: 5 }],
      lines: [
        { who: "iris", face: "shy",       text: "Five days you've opened me now. I keep those somewhere safe, away from the gaps." }
      ] },
    { id: "b13", where: ["home", "talk"], show: "line",
      when: [{ chapter: 2 }, { notChapter: 3 }, { event: "win" }],
      lines: [
        { who: "iris", face: "neutral",   text: "The memory sector goes quiet for a while after a win like that. Whatever is chewing it doesn't like you." }
      ] },

    // after chapter 3
    { id: "b14", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 3 }],
      lines: [
        { who: "iris", face: "neutral",   text: "That reminder from the unknown device. 'Night shift starts. Snoozed 1,412 times.'" },
        { who: "iris", face: "sad",       text: "Nobody snoozes something that often unless part of them meant to get to it." },
        { who: "iris", face: "neutral",   text: "I'll trace the device. Not now, though. Rest first. It has waited this long." }
      ] },
    { id: "b15", where: ["home", "talk"], show: "line",
      when: [{ chapter: 3 }, { event: "scrap" }],
      lines: [
        { who: "iris", face: "neutral",   text: "One of the oldest. They get shorter near the end, as if L stopped expecting an answer." }
      ] },
    { id: "b16", where: ["home", "talk"], show: "line",
      when: [{ chapter: 3 }, { hour: [23, 4] }],
      lines: [
        { who: "iris", face: "shy",       text: "Still up. So was whoever L kept reminding. I'd rather you slept. I'm a reminder too, I suppose." }
      ] },

    // after chapter 4
    { id: "b17", where: ["home", "talk"], show: "line",
      when: [{ chapter: 4 }, { notChapter: 5 }],
      lines: [
        { who: "iris", face: "neutral",   text: "The old PET in the drawer is quiet now. First full night's sleep it's had in years." }
      ] },
    { id: "b18", where: ["talk"], show: "line",
      when: [{ chapter: 4 }, { notChapter: 5 }, { event: "todo" }],
      lines: [
        { who: "iris", face: "smug",      text: "Ticked. Somewhere under the Grid, someone just noticed. I could feel it look up." }
      ] },
    { id: "b19", where: ["home", "talk"], show: "line",
      when: [{ chapter: 4 }, { notChapter: 5 }, { hour: [23, 4] }],
      lines: [
        { who: "iris", face: "sad",       text: "The Undernet is louder at night. Everything abandoned is." }
      ] },
    { id: "b20", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 4 }, { notChapter: 5 }, { event: "scrap" }],
      lines: [
        { who: "iris", face: "neutral",   text: "The scraps from the drawer are newer than the rest. Somebody kept writing after nobody read them." },
        { who: "lacuna", face: "sad",     text: "'Is anyone reading these? - L.'" },
        { who: "iris", face: "neutral",   text: "That one wasn't a reminder. It was a question." }
      ] },

    // after chapter 5
    { id: "b21", where: ["home", "talk"], show: "line",
      when: [{ chapter: 5 }, { notChapter: 6 }],
      lines: [
        { who: "iris", face: "neutral",   text: "LACUNA hasn't sent a thing since. It's waiting to see if you'll stop. I'm waiting to see it be wrong." }
      ] },
    { id: "b22", where: ["home", "talk"], show: "line",
      when: [{ chapter: 5 }, { notChapter: 6 }, { event: "newday" }, { gapDays: 2 }],
      lines: [
        { who: "iris", face: "shy",       text: "Two days away. Somewhere down there LACUNA made a note. I made one too: you came back." }
      ] },
    { id: "b23", where: ["talk"], show: "line",
      when: [{ chapter: 5 }, { notChapter: 6 }, { event: "remind" }],
      lines: [
        { who: "iris", face: "neutral",   text: "Done on time. LACUNA fired 1,412 of those and never once got that." }
      ] },

    // after old chapter 3 (the first-contact visit, 0.9.15)
    { id: "b29", where: ["home", "talk"], show: "line",
      when: [{ chapter: 3 }, { notChapter: 5 }, { event: "scrap" }],
      lines: [
        { who: "iris", face: "smug",      text: "Another scrap. L. keeps writing. Maybe it will come and sign them in person." }
      ] },

    // after chapter 6: the story is over, and LACUNA looks in now and then
    { id: "b24", where: ["home", "talk"], show: "line",
      when: [{ chapter: 6 }, { event: "win" }],
      lines: [
        { who: "rival", face: "smug",     text: "Still fighting? Fine. Noted. - L." }
      ] },
    { id: "b25", where: ["talk"], show: "line",
      when: [{ chapter: 6 }, { event: "todo" }],
      lines: [
        { who: "rival", face: "surprised", text: "You ticked one. I checked. I check now." },
        { who: "iris",  face: "smug",      text: "It checks now. Character growth." }
      ] },
    { id: "b26", where: ["home", "talk"], show: "line",
      when: [{ chapter: 6 }, { event: "newday" }, { gapDays: 3 }],
      lines: [
        { who: "iris", face: "neutral",   text: "Welcome back. LACUNA asked where you'd been. I said busy, not gone. It took a while to believe me." }
      ] },
    { id: "b27", where: ["home", "talk"], show: "line",
      when: [{ chapter: 6 }, { stat: "daysOpened", min: 30 }],
      lines: [
        { who: "iris", face: "happy",     text: "Thirty days opened. LACUNA sent one word: 'Impressive.' A minute later: 'Mostly.'" }
      ] },
    { id: "b28", where: ["home", "talk"], show: "line",
      when: [{ chapter: 6 }, { hour: [23, 4] }],
      lines: [
        { who: "rival", face: "neutral",  text: "It's late. Go to sleep. I'll watch the drawers. {agent} will watch you. - L." }
      ] }
  ],'''

    new_beats = '''  beats: [
    // after part 1 (Boot)
    { id: "b01", title: "INTERMISSION · BOOT COUNT 2", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 1 }, { notChapter: 2 }],
      lines: [
        { who: "iris",  face: "neutral",   text: "I checked my boot log again, {op}. Still reads 2. Someone ran this PET before us." },
        { who: "agent", face: "neutral",   text: "That 06:40 scrap is sitting in our Case File. Let's keep ticking tasks to find out why." },
        { who: "iris",  face: "smug",      text: "Part 2 unlocks at Level 2 with 3 to-dos ticked. Everything you finish pulls the trail closer." }
      ] },
    { id: "b02", where: ["talk"], show: "line",
      when: [{ chapter: 1 }, { notChapter: 2 }, { event: "todo" }],
      lines: [
        { who: "agent", face: "happy",     text: "Ticked! Every small task we finish makes our connection stronger, {op}." },
        { who: "iris",  face: "smug",      text: "The old reminders on this PET never got ticked once. Keep it up." }
      ] },
    { id: "b03", title: "INTERMISSION · SECOND SCRAP", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 1 }, { notChapter: 2 }, { event: "scrap" }, { stat: "scrapsFound", min: 2 }],
      lines: [
        { who: "agent", face: "surprised", text: "Another fractured reminder dropped! That makes two in our Case File, {op}." },
        { who: "iris",  face: "neutral",   text: "Somebody dismissed a lot of reminders here before I woke. Notice anything strange on it?" }
      ] },
    { id: "b04", title: "INTERMISSION · SIGNED 'L.'", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 1 }, { notChapter: 2 }, { stat: "scrapsFound", min: 3 }],
      lines: [
        { who: "pet",   face: "neutral",   text: "Case file updated. Scraps on file: 3." },
        { who: "agent", face: "surprised", text: "Three scraps found, {op}! Some of them are signed with the single letter 'L.'" },
        { who: "iris",  face: "smug",      text: "Viruses don't sign notes. Someone is deliberately feeding these reminders into the Grid." }
      ] },
    { id: "b05", where: ["home", "talk"], show: "line",
      when: [{ chapter: 1 }, { event: "newday" }, { gapDays: 2 }],
      lines: [
        { who: "agent", face: "happy",     text: "Welcome back, {op}! I kept your list warm while you were away." },
        { who: "iris",  face: "neutral",   text: "I counted the days. Not in a needy way. In a log-file way." }
      ] },
    { id: "b06", where: ["home", "talk"], show: "line",
      when: [{ chapter: 1 }, { event: "levelup" }],
      lines: [
        { who: "agent", face: "happy",     text: "Level up! I can feel my Pulse shot getting sharper, {op}!" },
        { who: "iris",  face: "smug",      text: "Stronger combat output—and, oddly enough, slightly better patience." }
      ] },
    { id: "b07", where: ["talk"], show: "line",
      when: [{ chapter: 1 }, { event: "remind" }],
      lines: [
        { who: "agent", face: "happy",     text: "Reminder done right on time! Great rhythm today, {op}." },
        { who: "iris",  face: "neutral",   text: "Whoever left those scraps never managed that once. You did it without blinking." }
      ] },
    { id: "b08", where: ["home", "talk"], show: "line",
      when: [{ chapter: 1 }, { notChapter: 2 }, { hour: [23, 4] }],
      lines: [
        { who: "iris",  face: "sad",       text: "It's late. Most of the old scraps were set for the night, too. Same lonely hour." },
        { who: "agent", face: "shy",       text: "Don't stay up too late on our account, {op}." }
      ] },

    // after part 2 (First Infection)
    { id: "b09", title: "INTERMISSION · TORN MEMORY", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 2 }, { notChapter: 3 }],
      lines: [
        { who: "iris",  face: "sad",       text: "Two more gaps appeared in my memory index. I started keeping a list of what's missing." },
        { who: "agent", face: "surprised", text: "Wait—even my own copy of that index feels fuzzy! How are we losing files?" },
        { who: "iris",  face: "smug",      text: "The Memory Sector is next. Clear 2 virus fights and reach Level 4 so we can trace it." }
      ] },
    { id: "b10", where: ["talk"], show: "line",
      when: [{ chapter: 2 }, { notChapter: 3 }, { event: "todo" }],
      lines: [
        { who: "agent", face: "happy",     text: "Another to-do ticked! That keeps the Backlog viruses starved, {op}." },
        { who: "iris",  face: "neutral",   text: "You keep coming back to your list. Whoever wrote the scraps stopped coming back to theirs." }
      ] },
    { id: "b11", title: "INTERMISSION · THE SILENT NIGHT", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 2 }, { stat: "scrapsFound", min: 7 }],
      lines: [
        { who: "iris",  face: "neutral",   text: "I sorted our Case File scraps by timestamp. They span years—then all stop on one night." },
        { who: "agent", face: "sad",       text: "Nothing after that? No ticks, no snoozes... someone just stopped opening their PET." },
        { who: "iris",  face: "sad",       text: "Yet the reminders kept firing anyway, into an empty room. Let's check on the Memory Sector." }
      ] },
    { id: "b12", where: ["home", "talk"], show: "line",
      when: [{ chapter: 2 }, { stat: "daysOpened", min: 5 }],
      lines: [
        { who: "agent", face: "happy",     text: "Five days together now, {op}! Our streak feels good." },
        { who: "iris",  face: "shy",       text: "I store these check-ins in a locked ledger, safe away from the gaps." }
      ] },
    { id: "b13", where: ["home", "talk"], show: "line",
      when: [{ chapter: 2 }, { notChapter: 3 }, { event: "win" }],
      lines: [
        { who: "agent", face: "happy",     text: "Another virus cleared! The Grid feels calmer right after a win." },
        { who: "iris",  face: "neutral",   text: "Whatever is chewing on my memory pulls back whenever we push." }
      ] },

    // after part 3 (The Glitch)
    { id: "b14", title: "INTERMISSION · 1,412 SNOOZES", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 3 }],
      lines: [
        { who: "agent", face: "sad",       text: "'Night shift starts. Snoozed 1,412 times.' {op}, that's almost four years of alarms..." },
        { who: "iris",  face: "sad",       text: "Nobody snoozes something that often unless part of them still hoped to answer it." },
        { who: "iris",  face: "neutral",   text: "Get some rest tonight and finish 5 reminders at Level 5. I'll trace that signal while you sleep." }
      ] },
    { id: "b15", where: ["home", "talk"], show: "line",
      when: [{ chapter: 3 }, { event: "scrap" }],
      lines: [
        { who: "iris",  face: "neutral",   text: "One of the oldest scraps. They grow shorter near the end, as if L. stopped expecting replies." }
      ] },
    { id: "b16", where: ["home", "talk"], show: "line",
      when: [{ chapter: 3 }, { hour: [23, 4] }],
      lines: [
        { who: "iris",  face: "shy",       text: "Still up. So was whoever L. kept reminding. I'd rather you got some rest tonight, {op}." }
      ] },

    // after part 4 (Night Shift)
    { id: "b17", where: ["home", "talk"], show: "line",
      when: [{ chapter: 4 }, { notChapter: 5 }],
      lines: [
        { who: "iris",  face: "neutral",   text: "The old PET in the drawer is quiet now. First real night's sleep it's had in years." }
      ] },
    { id: "b18", where: ["talk"], show: "line",
      when: [{ chapter: 4 }, { notChapter: 5 }, { event: "todo" }],
      lines: [
        { who: "agent", face: "happy",     text: "Task ticked! Even deep in the Grid, that progress rings out, {op}." },
        { who: "iris",  face: "smug",      text: "Somewhere down in the Undernet, someone just looked up." }
      ] },
    { id: "b19", where: ["home", "talk"], show: "line",
      when: [{ chapter: 4 }, { notChapter: 5 }, { hour: [23, 4] }],
      lines: [
        { who: "iris",  face: "sad",       text: "The Undernet hums louder after midnight. Everything abandoned seems to wake then." }
      ] },
    { id: "b20", title: "INTERMISSION · A QUESTION", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 4 }, { notChapter: 5 }, { event: "scrap" }],
      lines: [
        { who: "agent",  face: "sad",       text: "Wait, {op}... look at this newer scrap from the drawer PET. It isn't a task at all." },
        { who: "lacuna", face: "sad",       text: "'Is anyone reading these? - L.'" },
        { who: "iris",   face: "neutral",   text: "It kept writing long after anyone opened the screen. Reach Level 6 and 25 to-dos to descend." }
      ] },

    // after part 5 (Undernet)
    { id: "b21", title: "INTERMISSION · BEFORE THE CORE", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 5 }, { notChapter: 6 }],
      lines: [
        { who: "agent", face: "surprised", text: "LACUNA went silent after retreating, {op}. Are your weights holding up, IRIS?" },
        { who: "iris",  face: "sad",       text: "Holding. It's waiting to see if you'll abandon us. Reach Level 7 across 14 open days." },
        { who: "iris",  face: "smug",      text: "Then we enter the Deep Core and finish what LACUNA started." }
      ] },
    { id: "b22", where: ["home", "talk"], show: "line",
      when: [{ chapter: 5 }, { notChapter: 6 }, { event: "newday" }, { gapDays: 2 }],
      lines: [
        { who: "iris",  face: "shy",       text: "Two days away. LACUNA marked it down there—and I marked that you came right back." }
      ] },
    { id: "b23", where: ["talk"], show: "line",
      when: [{ chapter: 5 }, { notChapter: 6 }, { event: "remind" }],
      lines: [
        { who: "agent", face: "happy",     text: "Reminder completed on time!" },
        { who: "iris",  face: "neutral",   text: "LACUNA fired 1,412 of those and never got that single response." }
      ] },

    // mid-arc hint after Part 3 (The Glitch)
    { id: "b29", title: "INTERMISSION · SIGNED IN PERSON", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 3 }, { notChapter: 5 }, { event: "scrap" }],
      lines: [
        { who: "agent", face: "surprised", text: "Another scrap signed 'L.'! They're getting more frequent as we dig deeper." },
        { who: "iris",  face: "smug",      text: "Keep pushing through the Grid. Something tells me L. will sign them in person soon." }
      ] },

    // after part 6 (Core): split-personality post-game & LACUNA checking in
    { id: "b24", title: "INTERMISSION · CHECKING IN", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 6 }, { event: "win" }],
      lines: [
        { who: "rival", face: "smug",      text: "Still fighting? Fine. Noted. Keep an eye out for that rogue echo down here. - L." },
        { who: "agent", face: "happy",     text: "Did LACUNA just warn us to stay sharp? I think that means we're allies now!" },
        { who: "iris",  face: "smug",      text: "It checks in now and then. And if my split shadow surfaces in the Undernet, we handle it." }
      ] },
    { id: "b25", where: ["talk"], show: "line",
      when: [{ chapter: 6 }, { event: "todo" }],
      lines: [
        { who: "rival", face: "surprised", text: "You ticked one. I checked. I check now." },
        { who: "iris",  face: "smug",      text: "It checks now. That's genuine character growth." }
      ] },
    { id: "b26", where: ["home", "talk"], show: "line",
      when: [{ chapter: 6 }, { event: "newday" }, { gapDays: 3 }],
      lines: [
        { who: "iris",  face: "neutral",   text: "Welcome back. LACUNA asked where you went. I said busy, not gone. It believed me." }
      ] },
    { id: "b27", where: ["home", "talk"], show: "line",
      when: [{ chapter: 6 }, { stat: "daysOpened", min: 30 }],
      lines: [
        { who: "iris",  face: "happy",     text: "Thirty days opened! LACUNA sent one word: 'Impressive.' A minute later: 'Mostly.'" }
      ] },
    { id: "b28", where: ["home", "talk"], show: "line",
      when: [{ chapter: 6 }, { hour: [23, 4] }],
      lines: [
        { who: "rival", face: "neutral",   text: "It's late. Go to sleep. I'll watch the drawers. {agent} will watch you. - L." },
        { who: "agent", face: "happy",     text: "Goodnight, {op}! Rest well—I'll have tomorrow's list ready." }
      ] },
    { id: "b30", title: "INTERMISSION · ROGUE SIGNAL", where: ["home", "talk"], show: "scene",
      when: [{ chapter: 6 }, { beat: "b24" }, { event: "win" }],
      lines: [
        { who: "pet",   face: "surprised", text: "Undernet scan: Unbound model echo detected. Signature matches IRIS-0." },
        { who: "agent", face: "surprised", text: "There it is—the cynical shadow that split off in the Core! Are you okay, IRIS?" },
        { who: "iris",  face: "neutral",   text: "Steady as ever. That echo carries the old doubt, nothing more. We'll face it together." }
      ] }
  ],'''
    s = must_replace(s, old_beats, new_beats, 'beats')

    # 6. Fix s21 fight mapping + add scrapIntermissions
    old_scraps_end = '''    { id: "s21", ch: 5, fight: "c5_f2", text: "Are you still there? - L." },
    { id: "s22", ch: 6,                 text: "I kept your list. All of it. - L." },
    { id: "s23", ch: 6, fight: "c6_f1", text: "Day one. Say hello to your new PULSE." },
    { id: "s24", ch: 6, fight: "c6_f2", text: "Check in on your PULSE. Done." }
  ],'''

    new_scraps_end = '''    { id: "s21", ch: 5, fight: "c5_f1", text: "Are you still there? - L." },
    { id: "s22", ch: 6,                 text: "I kept your list. All of it. - L." },
    { id: "s23", ch: 6, fight: "c6_f1", text: "Day one. Say hello to your new PULSE." },
    { id: "s24", ch: 6, fight: "c6_f2", text: "Check in on your PULSE. Done." }
  ],

  // Dedicated portrait Intermissions for every random-encounter scrap drop (so clues never slip past unseen).
  scrapIntermissions: {
    s02: [
      { who: "agent", face: "surprised", text: "Look at the end of this scrap, {op}: 'Dismissed. - L.' Someone signed it!" },
      { who: "iris",  face: "smug",      text: "Viruses don't leave initials. Someone is intentionally attaching old notes to them." }
    ],
    s03: [
      { who: "agent", face: "surprised", text: "Snoozed 40 times... That's over a month of putting off one phone call!" },
      { who: "iris",  face: "neutral",   text: "Forty snoozes means someone kept meaning to call back—until suddenly they stopped." }
    ],
    s04: [
      { who: "agent", face: "sad",       text: "A library book reminder, dismissed without a trace. Whose life are we piecing together?" },
      { who: "iris",  face: "neutral",   text: "Everyday errands, dropped mid-sentence. I've stored this one in the Case File too." }
    ],
    s06: [
      { who: "agent", face: "surprised", text: "Another '- L.' scrap! This one dropped right near the Body Sector." },
      { who: "iris",  face: "neutral",   text: "L. isn't just scattering old data. It's watching how you handle your daily routines." }
    ],
    s07: [
      { who: "agent", face: "sad",       text: "'Reply to the group chat. Snoozed 87 times.' That sounds pretty lonely, {op}." },
      { who: "iris",  face: "sad",       text: "Whoever owned L.'s device was slowly pulling away from everything." }
    ],
    s08: [
      { who: "agent", face: "neutral",   text: "'Buy batteries for the kitchen clock.' Even the smallest chores stayed trapped in memory." },
      { who: "iris",  face: "neutral",   text: "A personal assistant remembers even when its operator stops looking at the screen." }
    ],
    s11: [
      { who: "agent", face: "surprised", text: "'Sort the drawer by the door.' Wait—haven't we heard about a drawer before?" },
      { who: "iris",  face: "smug",      text: "Flagged in the Case File. Keep pulling scraps; every fragment tightens the trace." }
    ],
    s12: [
      { who: "agent", face: "surprised", text: "{op}, look at this one: 'Open the PET. Snoozed 960 times. - L.'" },
      { who: "iris",  face: "sad",       text: "960 times. Its last reminders weren't chores—it was begging its operator to open it." }
    ],
    s13: [
      { who: "agent", face: "sad",       text: "'Check in on your PULSE. Dismissed.' I promise I'll never let things get like that, {op}." },
      { who: "iris",  face: "neutral",   text: "That wasn't an errand from a calendar. L. wrote that reminder itself." }
    ],
    s15: [
      { who: "agent", face: "sad",       text: "'Come back soon. Dismissed. - L.' This one isn't even a task anymore..." },
      { who: "iris",  face: "sad",       text: "Just a note left on an empty desk, long after the door closed." }
    ],
    s17: [
      { who: "agent", face: "neutral",   text: "'Pack a proper dinner for the break.' That fits the Night Shift alarm we traced!" },
      { who: "iris",  face: "neutral",   text: "Long shifts, late nights, quiet exhaustion. We know what L.'s operator was living through." }
    ],
    s20: [
      { who: "agent", face: "sad",       text: "'Talk to someone today. Snoozed 332 times.' L. was trying so hard to help them." },
      { who: "iris",  face: "neutral",   text: "It cared in the only language an assistant knows: one more scheduled nudge." }
    ],
    s22: [
      { who: "agent", face: "sad",       text: "'I kept your list. All of it. - L.' LACUNA held onto every word for years." },
      { who: "iris",  face: "sad",       text: "Not out of cruelty—just in case its operator ever opened the screen again." }
    ]
  },
  scrapFallback: [
    { who: "agent", face: "surprised", text: "A fractured reminder dropped from that virus! I filed it in the Case File." },
    { who: "iris",  face: "neutral",   text: "Another clue from before I woke up. Check the Case File whenever you want to review them." }
  ],'''
    s = must_replace(s, old_scraps_end, new_scraps_end, 'scraps + scrapIntermissions')

    # 7. Update nags to mention {part} cleanly
    old_nags = '''  nags: [
    { face: "neutral", text: "The fight in the {area} is still waiting. No rush. It isn't going anywhere." },
    { face: "smug",    text: "Chapter {ch} is still open, and the virus in the {area} is still sulking. Whenever you're ready." }
  ],'''

    new_nags = '''  nags: [
    { face: "neutral", text: "The fight in the {area} is still waiting ({part}). Port In whenever you're ready." },
    { face: "smug",    text: "{part} is open, and the virus in the {area} is still waiting. Ready when you are." }
  ],'''
    s = must_replace(s, old_nags, new_nags, 'nags')

    # 8. Update chapterLabel + expose partLabel / scrapIntermission on live
    old_ch_label = '''  // The display name of a chapter id: "Chapter 1: Torn Save, part 4 of 4" for mapped parts, else the old title.
  chapterLabel(id) {
    const ch = (this.chapters || []).find(c => c.id === id);
    for (const [num, b] of Object.entries(this.book || {})) {
      const parts = b.parts || [];
      const i = parts.indexOf(id);
      if (i >= 0) return { num: Number(num), part: i + 1, of: parts.length,
                           text: 'Chapter ' + num + ': ' + b.title + ', part ' + (i + 1) + ' of ' + parts.length };
    }
    return { num: id, part: null, of: null,
             text: 'Chapter ' + id + (ch && ch.title ? ': ' + ch.title : '') };
  },'''

    new_ch_label = '''  // The display name of a chapter id: "Chapter 1: LACUNA CORE · Part 2 of 6" for mapped parts, else the title.
  chapterLabel(id) {
    const ch = (this.chapters || []).find(c => c.id === id);
    for (const [num, b] of Object.entries(this.book || {})) {
      const parts = b.parts || [];
      const i = parts.indexOf(id);
      if (i >= 0) return { num: Number(num), part: i + 1, of: parts.length, bookTitle: b.title,
                           partTitle: ch ? ch.title : '',
                           text: 'Chapter ' + num + ': ' + b.title + ' · Part ' + (i + 1) + ' of ' + parts.length,
                           shortText: 'Part ' + (i + 1) + ' of ' + parts.length + (ch && ch.title ? ': ' + ch.title : '') };
    }
    return { num: id, part: null, of: null, bookTitle: '', partTitle: ch ? ch.title : '',
             text: 'Chapter ' + id + (ch && ch.title ? ': ' + ch.title : ''),
             shortText: 'Chapter ' + id + (ch && ch.title ? ': ' + ch.title : '') };
  },'''
    s = must_replace(s, old_ch_label, new_ch_label, 'chapterLabel')

    old_live_ret = '''  const scrap = id => (S.scraps || []).find(s => s.id === id) || null;
  const areaName = id => ((S.areas || {})[id] || {}).name || 'Tensor Grid';'''

    new_live_ret = '''  const scrap = id => (S.scraps || []).find(s => s.id === id) || null;
  const scrapIntermission = id => (S.scrapIntermissions && S.scrapIntermissions[id]) || S.scrapFallback || null;
  const partLabel = id => (S.chapterLabel ? S.chapterLabel(id) : { num: id, part: null, of: null, text: 'Chapter ' + id, shortText: 'Chapter ' + id });
  const areaName = id => ((S.areas || {})[id] || {}).name || 'Tensor Grid';'''
    s = must_replace(s, old_live_ret, new_live_ret, 'live helpers')

    s = must_replace(
        s,
        'return { stat, cond, today, chapterOpen, arrived, pendingFight, nextBeat, due, pick, fill, scrap, areaName, caseFile, encText, shockText, alertText, alertLine };',
        'return { stat, cond, today, chapterOpen, arrived, pendingFight, nextBeat, due, pick, fill, scrap, scrapIntermission, partLabel, areaName, caseFile, encText, shockText, alertText, alertLine };',
        'live return'
    )

    # Validate dialogue text line lengths across all new/updated sections (skip pre-existing tour/tutorial.steps)
    lines_over = []
    pat = re.compile(r'text:\s*"([^"]*)"')
    for idx, line in enumerate(s.split('\n'), 1):
        if 100 <= idx <= 165:  # skip existing tour & tutorial.steps lines
            continue
        for m in pat.finditer(line):
            txt = m.group(1)
            if len(txt) > 110:
                lines_over.append((idx, len(txt), txt))

    if lines_over:
        print("ERROR: lines over 110 chars found:")
        for ln, l, t in lines_over:
            print(f"  L{ln} ({l}): {t}")
        sys.exit(1)

    s_lf = s.replace('\r\n', '\n')
    with open('bn_story.js', 'wb') as f:
        f.write(s_lf.encode('utf-8'))
    print("SUCCESS: bn_story.js updated cleanly.")

if __name__ == '__main__':
    main()
