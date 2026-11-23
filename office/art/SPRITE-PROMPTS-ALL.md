# PULSE sprite prompts (all 16 requests)

Copy one request at a time into Gemini, attach the reference picture it names, and save the result under the file name it gives in office\art\incoming\.

---

# Request 01: Speaking mouth (3 frames)
Status: waiting for art
Reference to attach in Gemini: the **neutral** frame (top-left picture of `pulse_portrait.png`)
Save results into `office\art\incoming\` as: `mouth-closed.png`, `mouth-half.png`, `mouth-open.png`

## Prompt (paste into Gemini)
Use the attached portrait of IRIS as the exact reference. Keep the face shape, skin tone, hair, outline, lighting, head angle, framing and canvas size identical. Keep her mole under her left eye. Her eyes stay calm and open, exactly as in the reference. Change ONLY the mouth.

Draw three mouth shapes for talking:
- **mouth-closed:** lips gently together, relaxed, a slight neutral line.
- **mouth-half:** lips slightly parted, a small dark gap, no teeth showing.
- **mouth-open:** a natural "ah" shape, mouth open about the height of her lower lip, a hint of upper teeth and tongue, not exaggerated.

The lips must stay in the same position and size on her face across all three, so the frames can be swapped without the face jumping. Same line weight and soft shading as the reference. Flat magenta (#FF00FF) background, no text, no border, no extra shadow. One PNG per frame at the reference resolution.

## Claude's checklist when it arrives
- Same size and skin tone as neutral; mouth in the same place in all three.
- Add to `tools\build_portrait6.py` as mouth-only pieces, rebuild the sheet, then use them while she talks.

---

# Request 02: Laugh (2 frames)
Status: waiting for art
Reference to attach in Gemini: the **neutral** frame (top-left picture of `pulse_portrait.png`)
Save results into `office\art\incoming\` as: `laugh.png`, `heh.png`

## Prompt (paste into Gemini)
Use the attached portrait of IRIS as the exact reference. Keep the face shape, skin tone, hair, outline, lighting, head angle, framing and canvas size identical. Keep her mole under her left eye. Change ONLY the eyes, eyebrows and mouth.

Draw two frames of an amused laugh:
- **laugh:** eyes narrowed into soft upward curves (happy-closed), eyebrows slightly raised, a small open smile with a hint of teeth.
- **heh:** the same narrowed eyes, but with a closed-mouth smile, a smaller, drier version.

Cheeks stay the same colour as the reference, with no blush. It should look warm and a little dry, not cartoonish. Same line weight and soft shading as the reference. Flat magenta (#FF00FF) background, no text, no border, no extra shadow. One PNG per frame at the reference resolution.

## Claude's checklist when it arrives
- Eyes and mouth only; no change to skin, hair or face size.
- Use for jokes or laughing messages from the user (a "haha / lol" tone already exists in her mood checks).

---

# Request 03: Thinking loop (3 frames)
Status: waiting for art
Reference to attach in Gemini: the **neutral** frame (top-left picture of `pulse_portrait.png`)
Save results into `office\art\incoming\` as: `think-1.png`, `think-2.png`, `think-3.png`

## Prompt (paste into Gemini)
Use the attached portrait of IRIS as the exact reference. Keep the face shape, skin tone, hair, outline, lighting, head angle, framing and canvas size identical. Keep her mole under her left eye. Her mouth stays closed and neutral, exactly as in the reference. Change ONLY the eyes and eyebrows.

Draw three frames of her looking away while she thinks. The eyes stay open and teal as in the reference:
- **think-1:** eyes looking up and to the left, one eyebrow slightly raised.
- **think-2:** eyes looking straight up, eyebrows level.
- **think-3:** eyes looking up and to the right, the other eyebrow slightly raised.

Pupils must stay the same size and the eyes the same shape as the reference. Only the gaze direction changes. Same line weight and soft shading as the reference. Flat magenta (#FF00FF) background, no text, no border, no extra shadow. One PNG per frame at the reference resolution.

## Claude's checklist when it arrives
- Eyes and eyebrows only. Play the three in a slow loop while she waits for an answer (instead of the single think picture).

---

# Request 04: Wave (2 frames)
Status: waiting for art (do this one last: it changes the framing)
Reference to attach in Gemini: the **neutral** frame (top-left picture of `pulse_portrait.png`)
Save results into `office\art\incoming\` as: `wave-1.png`, `wave-2.png`

## Prompt (paste into Gemini)
Use the attached portrait of IRIS as the reference for her face and outfit. Keep her face, skin tone, hair, line weight and shading identical, including the mole under her left eye. Her head angle and expression stay as in the reference, with a small warm smile added.

Widen the framing slightly so her upper body is visible down to the waist, in the same dark jacket. She raises her right hand beside her face in a small, friendly wave, palm facing out, fingers relaxed.

Draw two frames:
- **wave-1:** hand raised, fingers slightly apart.
- **wave-2:** the same hand tilted slightly the other way, as if mid-wave.

The head and face must be identical in both frames and match the reference exactly. Flat magenta (#FF00FF) background, no text, no border, no extra shadow. One PNG per frame, same canvas width as the reference, taller if needed to fit the body.

## Claude's checklist when it arrives
- Face must match neutral exactly. Needs its own taller frame; use for the greeting when the app opens.

---

# Request 05: Snoozle virus (3 frames)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`)
Save results into `office\art\incoming\` as: `v-snoozle.png` (one picture, three cells)

## Prompt (paste into Gemini)
Use the attached sprite sheet as the exact style reference: the same chunky pixel art, the same 1-pixel dark navy outline (#0c1022), the same flat colours with simple pixel shading, and the same side view as the small tank and drone viruses in it. Draw ONE new small enemy for this game.

The enemy is a **Snoozle**: a small round alarm-clock creature with two little bells on top, a round body in pale butter yellow with a steel-blue rim, a clock face as its belly (plain tick marks only, no numbers), two short stubby legs, and sleepy, heavy-lidded eyes. It faces LEFT. It is about the size of the drone virus in the reference.

Draw three frames, each in its own square cell, side by side in one wide picture (three equal squares, for example 1536 x 512), with an empty gap between cells:
- **cell 1, normal:** standing, eyes half closed, looking drowsy and slightly annoyed.
- **cell 2, attack:** eyes wide open, both bells shaking (short motion lines in the bell colour), a small yellow energy ball forming in front of it on the left side.
- **cell 3, asleep:** slumped a little lower, eyes fully closed, bells still. No letters or "z" shapes; the game adds those.

Keep the body the same size and standing on the same feet line in all three cells. Full body in every cell, with clear space on all four sides. Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Do not use pink, magenta or violet anywhere in the creature. Flat magenta (#FF00FF) background, no text, no border, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Run `check_sprites.py` rules: real outline, no pink fringe, full body in each cell, 2 px clear margin.
- Cut into `v_snoozle`, `v_snoozle_atk`, `v_snoozle_sleep` in `tools\build_battle_assets.py`; in-game box about 70 x 60 (like DroneVirus). Same scale and feet point for all three.
- Story data: `bn_story.js`, chapter 1, `newVirus` (id `snoozle`).

---

# Request 06: Backlog virus (2 frames)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`)
Save results into `office\art\incoming\` as: `v-backlog.png` (one picture, two cells)

## Prompt (paste into Gemini)
Use the attached sprite sheet as the exact style reference: the same chunky pixel art, the same 1-pixel dark navy outline (#0c1022), the same flat colours with simple pixel shading, and the same side view as the tank virus in it. Draw ONE new enemy for this game.

The enemy is a **Backlog**: a crooked stack of three file boxes, slate blue with cardboard-tan lids, leaning slightly, with crumpled off-white paper sheets poking out of the gaps (blank paper, no writing). One grumpy orange eye peers out from between the middle and bottom box. It moves on two short dark-grey tread feet, and has a thin orange warning stripe along the bottom box. It faces LEFT. It is about the size of the tank virus in the reference.

Draw two frames, each in its own square cell, side by side in one wide picture (two equal squares, for example 1024 x 512), with an empty gap between the cells:
- **cell 1, normal:** standing, the stack wobbling slightly, eye narrowed.
- **cell 2, attack:** the top box's lid flipped open and a crumpled paper ball with an orange glow shooting out of it toward the left, eye wide.

Keep the body the same size and on the same feet line in both cells. Full body in every cell, with clear space on all four sides. Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Do not use pink, magenta or violet anywhere in the creature. Flat magenta (#FF00FF) background, no text, no border, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Run `check_sprites.py` rules: real outline, no pink fringe, full body in each cell, 2 px clear margin.
- Cut into `v_backlog`, `v_backlog_atk` in `tools\build_battle_assets.py`; in-game box about 88 x 72 (like TankVirus). The "grows" effect can scale the sprite up to 1.15x in code, so leave headroom.
- Story data: `bn_story.js`, chapter 2, `newVirus` (id `backlog`).

---

# Request 07: Blotch virus (2 frames)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`)
Save results into `office\art\incoming\` as: `v-blotch.png` (one picture, two cells)

## Prompt (paste into Gemini)
Use the attached sprite sheet as the exact style reference: the same chunky pixel art, the same 1-pixel dark navy outline (#0c1022), the same flat colours with simple pixel shading, and the same side view as the round blob virus in it. Draw ONE new enemy for this game.

The enemy is a **Blotch**: a floating ink-blot creature. Its body is a soft, lumpy splash of deep ink blue with a bright teal rim just inside the outline, a few drips hanging from its lower edge, and one large round white eye with a teal pupil. Two small ink droplets orbit near it. It hovers a little above the ground and faces LEFT. It is about the size of the round blob virus in the reference.

Draw two frames, each in its own square cell, side by side in one wide picture (two equal squares, for example 1024 x 512), with an empty gap between the cells:
- **cell 1, normal:** hovering, eye calm and watchful, drips hanging straight down.
- **cell 2, attack:** body stretched forward to the left, eye narrowed, flinging a teal ink drop toward the left.

Keep the body the same size and at the same height in both cells. Full body in every cell, with clear space on all four sides. The ink blue must stay clearly lighter than the dark outline so the outline shows. Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Do not use pink, magenta or violet anywhere in the creature. Flat magenta (#FF00FF) background, no text, no border, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Run `check_sprites.py` rules: real outline (watch the dark ink against the outline), no pink fringe, full body, 2 px clear margin.
- Cut into `v_blotch`, `v_blotch_atk` in `tools\build_battle_assets.py`; in-game box about 74 x 64 (like BlobVirus). The fade effect is done in code with transparency.
- Story data: `bn_story.js`, chapter 3, `newVirus` (id `blotch`).

---

# Request 08: MOTHBALL boss (2 frames)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`)
Save results into `office\art\incoming\` as: `v-mothball.png` (one picture, two cells)

## Prompt (paste into Gemini)
Use the attached sprite sheet as the exact style reference: the same chunky pixel art, the same 1-pixel dark navy outline (#0c1022), the same flat colours with simple pixel shading, and the same side view as the large armoured boss in it. Draw ONE new boss enemy for this game, the same size as that boss.

The boss is **MOTHBALL**: a huge moth. Its body is a big round fuzzy ball in dusty grey-white with soft pixel tufts, with a short segmented tail. It has two wide wings in faded parchment cream with steel-blue edges, patterned with thin straight ruled lines like old notebook paper (lines only, no letters or numbers). Two feathery antennae, four thin dark-grey legs ending in small hooks, and two glowing amber eyes. It faces LEFT and looks heavy, old and patient rather than cute.

Draw two frames, each in its own square cell, side by side in one wide picture (two equal squares, for example 1024 x 512), with an empty gap between the cells:
- **cell 1, normal:** wings half open, hovering low, eyes glowing steadily.
- **cell 2, attack:** wings spread wide and swept forward, a cloud of pale amber dust specks drifting out to the left, eyes brighter.

Keep the body the same size and at the same height in both cells; only the wings and dust change. Full body and both wings in every cell, with clear space on all four sides (the dust may reach toward the left edge but must not touch it). Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Do not use pink, magenta or violet anywhere in the creature. Flat magenta (#FF00FF) background, no text, no border, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Run `check_sprites.py` rules: real outline, no pink fringe, full body and wings in each cell, 2 px clear margin.
- Cut into `v_mothball`, `v_mothball_atk` in `tools\build_battle_assets.py`; in-game box about 140 x 134 (same as OVERLORD), standing over three rows.
- Phase 2 can reuse these frames with a red tint in code; no extra art needed.
- Story data: `bn_story.js`, chapter 3, `boss` (id `mothball`).

---

# Request 09: Story chip cards (8 cards)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`; the chip cards are the square cards along the top)
Save results into `office\art\incoming\` as: `chips-story.png` (one picture, eight cards)

## Prompt (paste into Gemini)
Use the chip cards in the attached sprite sheet as the exact reference: the same card size and shape, the same dark grey rounded frame with a thin light rim, the same dark inner window, the same coloured label strip along the bottom, the same chunky pixel-art icons with a 1-pixel dark outline. Draw EIGHT new cards in that exact style.

Leave every label strip completely EMPTY: a plain coloured bar, no letters, no words. The game writes the names.

Lay them out like the reference: 4 cards per row, 2 rows, in one picture (for example 1024 x 512, eight equal cells), each card centred in its cell with an empty gap around it. In order, left to right, top row first:
1. **QuickShot** (strip butter yellow): three small yellow energy bolts in a row, flying to the right.
2. **Snooze** (strip soft lavender blue): a pale crescent moon above a small round alarm clock with its eyes closed.
3. **Tick** (strip bright mint green): a bold green check mark slicing through two small dark squares.
4. **Clearout** (strip pale peach): a short broom sweeping a spray of small white sparkles to the right.
5. **Priority** (strip coral red): a red arrow striking the top of the tallest of three bars.
6. **Recall** (strip light sky blue): a circular arrow looping around a tiny chip card.
7. **Restore** (strip aqua green): a small spray bottle with a few white sparkles and a small plus sign.
8. **Lantern** (strip warm pale gold): a hanging lantern glowing warm yellow with short light rays.

All eight cards the same size, the same frame and the same line weight as the reference cards. Hard pixel edges, no anti-aliasing, no gradients. Do not use pink or magenta in any card. Flat magenta (#FF00FF) background, no text anywhere, no border around the picture, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Every label strip blank; frames match `chip_Cannon` etc. in `bn_assets.png`.
- Cut into `chip_QuickShot`, `chip_Snooze`, `chip_Tick`, `chip_Clearout`, `chip_Priority`, `chip_Recall`, `chip_Restore`, `chip_Lantern` with the same `cell_art` + scale to 96 px wide as the current chip cards.
- Story data: `bn_story.js`, `newChips` in chapters 1 to 3 (colours there match the strips).

---

# Request 10: Klaxon virus (2 frames)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`)
Save results into `office\art\incoming\` as: `v-klaxon.png` (one picture, two cells)

## Prompt (paste into Gemini)
Use the attached sprite sheet as the exact style reference: the same chunky pixel art, the same 1-pixel dark navy outline (#0c1022), the same flat colours with simple pixel shading, and the same side view as the small tank and drone viruses in it. Draw ONE new small enemy for this game.

The enemy is a **Klaxon**: a small alarm-siren creature. Its body is a squat dome like an old warning beacon, in signal red with a dark steel base ring, and a round glass lamp on top in pale orange. It has a short flared horn (like a little trumpet bell) sticking out of its front, two small stubby feet, and two narrow, wide-awake eyes on the dome. It faces LEFT. It is about the size of the drone virus in the reference.

Draw two frames, each in its own square cell, side by side in one wide picture (two equal squares, for example 1024 x 512), with an empty gap between the cells:
- **cell 1, normal:** standing, lamp dim, eyes alert.
- **cell 2, attack:** lamp lit bright orange with short straight light rays, the horn blasting: two small curved sound arcs in front of it on the left side, a small orange energy ball forming at the horn's mouth.

Keep the body the same size and standing on the same feet line in both cells. Full body in every cell, with clear space on all four sides. Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Do not use pink, magenta or violet anywhere in the creature. Flat magenta (#FF00FF) background, no text, no border, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Run `check_sprites.py` rules: real outline, no pink fringe, full body in each cell, 2 px clear margin.
- Cut into `v_klaxon`, `v_klaxon_atk` in `tools\build_battle_assets.py`; in-game box about 70 x 60 (like DroneVirus). Same scale and feet point for both.
- Until then the game draws SpikeBug tinted red (`TYPES.klaxon` in `battlenet.html`, `art: 'spike'`).
- Story data: `bn_story.js`, chapter 4, `newVirus` (id `klaxon`).

---

# Request 11: NIGHTJAR boss (3 frames)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`)
Save results into `office\art\incoming\` as: `v-nightjar.png` (one picture, three cells)

## Prompt (paste into Gemini)
Use the attached sprite sheet as the exact style reference: the same chunky pixel art, the same 1-pixel dark navy outline (#0c1022), the same flat colours with simple pixel shading, and the same side view as the large armoured boss in it. Draw ONE new boss enemy for this game, the same size as that boss.

The boss is **NIGHTJAR**: a huge night bird made of old machinery. Its body is a broad, rounded bird shape in deep night blue with mottled bark-brown and grey speckles (like a real nightjar's camouflage), a small hooked beak, a wide flat head, and two big round eyes that glow pale moon-white. Its long pointed wings are folded half open, their edges trimmed with thin steel-blue panels like a phone casing. A short fan tail. Two thin dark-grey legs gripping a short length of old cable. It faces LEFT and looks watchful and quiet, not cute.

Draw three frames, each in its own square cell, side by side in one wide picture (three equal squares, for example 1536 x 512), with an empty gap between the cells:
- **cell 1, normal:** perched, wings half open, eyes glowing steadily.
- **cell 2, attack:** wings spread wide and swept forward, beak open, three small pale-blue energy feathers flying out to the left.
- **cell 3, dark:** the same pose as cell 1 but the whole bird drawn in very dark navy and near-black, only the two eyes still glowing. (The game also makes it faint in this state.)

Keep the body the same size and at the same height in all three cells. Full body and both wings in every cell, with clear space on all four sides (the feathers may reach toward the left edge but must not touch it). Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Do not use pink, magenta or violet anywhere in the creature. Flat magenta (#FF00FF) background, no text, no border, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Run `check_sprites.py` rules: real outline, no pink fringe, full body and wings in each cell, 2 px clear margin.
- Cut into `v_nightjar`, `v_nightjar_atk`, `v_nightjar_dark` in `tools\build_battle_assets.py`; in-game box about 140 x 134 (same as OVERLORD), standing over three rows.
- Until then the game draws OVERLORD tinted night blue (`TYPES.nightjar` in `battlenet.html`, `art: 'overlord'`).
- Story data: `bn_story.js`, chapter 4, `boss` (id `nightjar`).

---

# Request 12: Husk virus (2 frames)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`)
Save results into `office\art\incoming\` as: `v-husk.png` (one picture, two cells)

## Prompt (paste into Gemini)
Use the attached sprite sheet as the exact style reference: the same chunky pixel art, the same 1-pixel dark navy outline (#0c1022), the same flat colours with simple pixel shading, and the same side view as the small tank and blob viruses in it. Draw ONE new small enemy for this game.

The enemy is a **Husk**: a hollow, armoured shell left behind by an old routine. It looks like an empty beetle-shaped casing in dull ash grey and pale stone, with a thick curved shell plate on its back made of overlapping square tiles (like old app icons stacked, but plain, with no symbols), a few small cracks, and a dark empty opening at the front where a face would be, with two small dim teal lights inside it for eyes. Four short sturdy legs. It faces LEFT and looks heavy and tired. It is about the size of the tank virus in the reference.

Draw two frames, each in its own square cell, side by side in one wide picture (two equal squares, for example 1024 x 512), with an empty gap between the cells:
- **cell 1, normal:** standing low, shell closed.
- **cell 2, attack:** front of the shell lifted a little, the two teal lights brighter, a slow grey-teal energy ball forming in the opening on the left side.

Keep the body the same size and standing on the same feet line in both cells. Full body in every cell, with clear space on all four sides. Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Do not use pink, magenta or violet anywhere in the creature. Flat magenta (#FF00FF) background, no text, no border, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Run `check_sprites.py` rules: real outline, no pink fringe, full body in each cell, 2 px clear margin.
- Cut into `v_husk`, `v_husk_atk` in `tools\build_battle_assets.py`; in-game box about 80 x 66 (like TankVirus). Same scale and feet point for both.
- A cracked shell (after the Breaker chip) can be shown in code with a few drawn crack lines; no extra frame needed.
- Until then the game draws BlobVirus tinted grey (`TYPES.husk` in `battlenet.html`, `art: 'blob'`).
- Story data: `bn_story.js`, chapter 5, `newVirus` (id `husk`).

---

# Request 13: LACUNA, the rival PULSE (2 frames)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`) and `iris_battle.png` (the player's fighter, for the "assistant program" look)
Save results into `office\art\incoming\` as: `v-lacuna.png` (one picture, two cells)

## Prompt (paste into Gemini)
Use the attached sprite sheet as the exact style reference: the same chunky pixel art, the same 1-pixel dark navy outline (#0c1022), the same flat colours with simple pixel shading, and the same side view. Draw ONE new boss character for this game, about the same size as the large armoured boss in the sheet.

The character is **LACUNA**: an old assistant program, a rival to the player's fighter in the second picture. It is NOT a monster. It is a tall, thin humanoid figure in a long, worn coat-like body suit in dusk indigo-blue and faded teal, with a high collar, thin arms and long hands. Its head is a smooth helmet with a dark visor and one thin horizontal line of soft teal light across it, like a sleeping screen. Behind it float many small dim rectangles in a loose fan, like old reminder cards, plain and blank (no letters), in grey and pale teal. It faces LEFT. It looks tired, patient and a little sad, not evil.

Draw two frames, each in its own square cell, side by side in one wide picture (two equal squares, for example 1024 x 512), with an empty gap between the cells:
- **cell 1, normal:** standing upright, arms low, the cards drifting slowly behind it.
- **cell 2, attack:** one long hand raised forward to the left, the visor line brighter, three of the blank cards flying out to the left with short motion lines.

Keep the figure the same size and standing on the same feet line in both cells. Full figure and all cards in every cell, with clear space on all four sides. Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Do not use pink, magenta or violet anywhere in the figure (indigo-blue is fine, keep it clearly blue). Flat magenta (#FF00FF) background, no text, no border, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Run `check_sprites.py` rules: real outline, no pink fringe, full figure in each cell, 2 px clear margin; check the indigo does not read as magenta against the key colour.
- Cut into `v_lacuna`, `v_lacuna_atk` in `tools\build_battle_assets.py`; in-game box about 140 x 134 (same as OVERLORD), standing over three rows.
- A portrait for the dialogue box is NOT needed now (the story box shows {agent}'s face; LACUNA's lines are named "???" then "LACUNA").
- Until then the game draws OVERLORD tinted indigo (`TYPES.lacuna` in `battlenet.html`, `art: 'overlord'`).
- Story data: `bn_story.js`, chapter 5, `boss` (id `lacuna`).

---

# Request 14: Nag virus (2 frames)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`)
Save results into `office\art\incoming\` as: `v-nag.png` (one picture, two cells)

## Prompt (paste into Gemini)
Use the attached sprite sheet as the exact style reference: the same chunky pixel art, the same 1-pixel dark navy outline (#0c1022), the same flat colours with simple pixel shading, and the same side view as the small drone and blob viruses in it. Draw ONE new small enemy for this game.

The enemy is a **Nag**: a small floating notification bubble with attitude. Its body is a rounded speech-bubble shape in warm coral orange with a cream rim and a short pointed tail at the bottom, a small red notification dot stuck on its top corner, two narrow impatient eyes and a flat, unimpressed mouth. Two tiny stub arms, one of them tapping an imaginary watch. It hovers a little above the ground. It faces LEFT. It is about the size of the drone virus in the reference.

Draw two frames, each in its own square cell, side by side in one wide picture (two equal squares, for example 1024 x 512), with an empty gap between the cells:
- **cell 1, normal:** hovering, arms crossed, eyes narrowed.
- **cell 2, attack:** leaning forward, mouth open wide, the red dot flashing brighter, a small coral energy ball forming in front of it on the left side.

Keep the body the same size and at the same height in both cells. Full body in every cell, with clear space on all four sides. Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Do not use pink, magenta or violet anywhere in the creature (keep the coral clearly orange). Flat magenta (#FF00FF) background, no text, no border, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Run `check_sprites.py` rules: real outline, no pink fringe (watch the coral body against the key colour), full body in each cell, 2 px clear margin.
- Cut into `v_nag`, `v_nag_atk` in `tools\build_battle_assets.py`; in-game box about 70 x 60 (like DroneVirus). Same scale and hover height for both.
- "Came back once" is shown in code (sparks and a log line); no extra frame needed.
- Until then the game draws DroneVirus tinted pink (`TYPES.nag` in `battlenet.html`, `art: 'drone'`).
- Story data: `bn_story.js`, chapter 6, `newVirus` (id `nag`).

---

# Request 15: UNDONE, the final boss (2 frames)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`)
Save results into `office\art\incoming\` as: `v-undone.png` (one picture, two cells)

## Prompt (paste into Gemini)
Use the attached sprite sheet as the exact style reference: the same chunky pixel art, the same 1-pixel dark navy outline (#0c1022), the same flat colours with simple pixel shading, and the same side view as the large armoured boss in it. Draw ONE new boss enemy for this game, the same size as that boss.

The boss is **UNDONE**: a giant made of an endless to-do list. Its body is a tall, hunched shape built from hundreds of long paper strips and index cards in off-white, cream and pale grey, layered like scales, each with a small empty checkbox on the left and thin ruled lines (lines only, no letters or numbers). Two heavy arms made of rolled-up lists, ending in big clumsy hands. Its head is a crumpled clipboard with a steel-blue clip on top and two glowing amber eyes under the clip. Loose strips trail from its back. It faces LEFT and looks enormous, old and weary rather than angry.

Draw two frames, each in its own square cell, side by side in one wide picture (two equal squares, for example 1024 x 512), with an empty gap between the cells:
- **cell 1, normal:** standing hunched, arms low, eyes glowing steadily.
- **cell 2, attack:** one arm swept forward to the left, a spray of small blank paper slips flying out to the left, eyes brighter.

Keep the body the same size and standing on the same feet line in both cells. Full body in every cell, with clear space on all four sides (the slips may reach toward the left edge but must not touch it). Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Do not use pink, magenta or violet anywhere in the creature. Flat magenta (#FF00FF) background, no text, no border, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Run `check_sprites.py` rules: real outline, no pink fringe, full body in each cell, 2 px clear margin.
- Cut into `v_undone`, `v_undone_atk` in `tools\build_battle_assets.py`; in-game box about 140 x 134 (same as OVERLORD), standing over three rows.
- Until then the game draws OVERLORD tinted paper white (`TYPES.undone` in `battlenet.html`, `art: 'overlord'`).
- Story data: `bn_story.js`, chapter 6, `boss` (id `undone`).

---

# Request 16: Story chip cards, chapters 4 to 6 (6 cards)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`; the chip cards are the square cards along the top)
Save results into `office\art\incoming\` as: `chips-story2.png` (one picture, six cards)

## Prompt (paste into Gemini)
Use the chip cards in the attached sprite sheet as the exact reference: the same card size and shape, the same dark grey rounded frame with a thin light rim, the same dark inner window, the same coloured label strip along the bottom, the same chunky pixel-art icons with a 1-pixel dark outline. Draw SIX new cards in that exact style.

Leave every label strip completely EMPTY: a plain coloured bar, no letters, no words. The game writes the names.

Lay them out in 3 cards per row, 2 rows, in one picture (for example 1536 x 1024, six equal cells), each card centred in its cell with an empty gap around it. In order, left to right, top row first:
1. **Lullaby** (strip pale lavender blue): a small crescent moon resting on a soft cloud, with three tiny stars.
2. **Dawn** (strip warm apricot orange): a half sun rising over a flat horizon line, with short straight rays and a thin shield outline around it.
3. **Breaker** (strip cool steel grey): a small hammer striking a grey shell plate, with a jagged crack and two chips flying off.
4. **Keepsake** (strip soft rose-orange, NOT pink): a small locket on a short chain, closed, with one tiny sparkle.
5. **Streak** (strip bright mint green): three green energy bolts in a row, each followed by a tiny green plus sign.
6. **Done** (strip pale lemon yellow): a big bold check mark inside a square checkbox, with short light rays.

All six cards the same size, the same frame and the same line weight as the reference cards. Hard pixel edges, no anti-aliasing, no gradients. Do not use pink or magenta in any card. Flat magenta (#FF00FF) background, no text anywhere, no border around the picture, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Every label strip blank; frames match `chip_Cannon` etc. in `bn_assets.png`.
- Cut into `chip_Lullaby`, `chip_Dawn`, `chip_Breaker`, `chip_Keepsake`, `chip_Streak`, `chip_Done` with the same `cell_art` + scale to 96 px wide as the current chip cards.
- Until then the game draws a plain card with a short mark (`CHIP_MARK` in `battlenet.html`).
- Story data: `bn_story.js`, `newChips` in chapters 4 to 6 (colours there match the strips).

