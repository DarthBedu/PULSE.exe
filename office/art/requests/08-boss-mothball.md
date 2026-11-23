# Request 08: MOTHBALL boss (3 frames: normal, attack, sleep)
Status: DONE (Generated via PixelLab Pixen & Pro Flash, integrated into bn_assets.png, bn_assets.js, tensorgrid.html, and preview-idle.html)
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
