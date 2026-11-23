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
