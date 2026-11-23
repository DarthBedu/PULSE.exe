# Request 05: Snoozle virus (3 frames)
Status: DONE (generated via PixelLab, integrated into bn_assets.png, bn_assets.js, tensorgrid.html)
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
