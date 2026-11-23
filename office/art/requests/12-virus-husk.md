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
