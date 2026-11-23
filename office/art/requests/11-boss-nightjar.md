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
