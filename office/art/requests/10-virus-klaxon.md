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
