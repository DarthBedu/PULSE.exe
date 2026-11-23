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
