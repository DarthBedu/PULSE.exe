# Request 07: Blotch virus (3 frames: normal, attack, sleep)
Status: DONE (Generated via PixelLab Pixen & Pro Flash, integrated into bn_assets.png, bn_assets.js, tensorgrid.html, and preview-idle.html)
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
