# Request 06: Backlog virus (3 frames: normal, attack, sleep)
Status: DONE (Generated via PixelLab Pixen & Pro Flash, integrated into bn_assets.png, bn_assets.js, tensorgrid.html, and preview-idle.html)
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
