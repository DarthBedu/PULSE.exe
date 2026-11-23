# Request 17: Character creator parts for the player's Agent (PixelLab)
Status: DONE (all 10 base parts generated, cut, quantized to canonical ramps, and integrated into art/creator/parts.json and preview-idle.html)
Written 2026-11-18 for build 0.9.6. The creator works today with one "Base" option per part; every set below adds options with no code change.

## What the game needs
The creator stacks four transparent layers on one 128 x 128 canvas, in this order: **body, outfit, face, hair**.
Today each layer is cut from IRIS's front pixel model (`office\art\incoming\iris-pixel-idle\Idle\rotations\south.png`).
New options must line up with it exactly, so every picture must follow the rules below.

## Rules for every picture (all of them, no exceptions)
- PixelLab settings: template **"mannequin"**, size **128 x 128**, view **"low top-down"**, direction **south** (front only; the other 7 turns are not needed yet).
- **Same canvas size** (128 x 128) and **same feet line**: the soles touch row 116 (the same row as `south.png`); the body centred like `south.png` (body between x 38 and x 77).
- **Transparent PNG** background. No magenta, no pink fill, no checkerboard, no floor shadow.
- **Dark outline** around everything, the same near-black as the base (`#070608`). 1 pixel.
- **Full body** in frame with at least **2 px margin** on every side (nothing cut off at the edges).
- Hard pixels only: no anti-aliasing, no soft shading, no half-transparent pixels.
- Same pose and same proportions as `south.png` (standing, arms down, the tablet in her left hand may stay or go, but keep it the same in every picture of one set).
- If PixelLab lets you give a reference or "edit" image, give it `south.png` and change only the part named in the prompt.
- No real names or personal details in any prompt.

## Prompt base (keep it, then add the line for each picture)
Copy this first, then add the one line from the list:
```
1. Cute mature character
2. Calm looks on the face
3. Looks like a Personal Assistant
4. Will be used in a game/app where the user can interact with it and fight viruses together
5. Doesn't look chibi
6. Same pose, same size and same feet position as the reference
```

## The pictures (14)
Body (Gender / body row):
1. `body-male.png`: `7. Male, same height and build as the reference, short neat dark blue hair with a teal streak, green eyes, the same dark navy office jacket with teal trim, white shirt and teal tie, dark trousers, dark shoes`

Face (Face row; keep the reference's hair and outfit exactly, change only the face):
2. `face-bright.png`: `7. Same hair and outfit as the reference, but a brighter, friendly face: rounder eyes, small smile`
3. `face-sharp.png`: `7. Same hair and outfit as the reference, but a sharper, serious face: narrower eyes, straight brows, no smile`

Hair style (Hair style row; keep the face and outfit exactly, dark blue hair with a teal streak in every one so the colour choices still work):
4. `hair-long.png`: `7. Long straight dark blue hair with one teal streak, falling past the shoulders`
5. `hair-ponytail.png`: `7. Dark blue hair with one teal streak, tied in a high ponytail`
6. `hair-spiky.png`: `7. Short spiky dark blue hair with one teal streak`
7. `hair-buzz.png`: `7. Very short buzz-cut dark blue hair with a thin teal line`

Outfit (Outfit row; keep the face and hair exactly; navy main colour and teal trim so the outfit colours still work):
8. `outfit-hoodie.png`: `7. Casual navy hoodie with teal drawstrings and trim, dark tights or trousers, sneakers`
9. `outfit-combat.png`: `7. Navy tactical bodysuit with teal glowing lines, light armour pads on the shoulders, boots`
10. `outfit-coat.png`: `7. Long navy coat with teal buttons and trim, over a white shirt, dark boots`

(Pictures 11 to 14 are optional: the same four hair styles drawn on the male body from picture 1, if he should get his own hair.)

## Where to save
`C:\Work\pulse\office\art\incoming\creator\` with the file names above (one PNG each). Also save PixelLab's `metadata.json` for each if it gives one.

## What Claude does when they arrive (checklist)
- Check every rule above (size, feet on row 116, transparency, no magenta, outline colour, 2 px margin, no half alpha) with `check_sprites.py`.
- Cut the changed layer out the same way as the base (`tools\build_creator_parts.py`: by colour and by place), save it as `art\creator\<category>_<id>.png`.
- Add one entry to `art\creator\parts.json` under its category: `id`, `label`, `src`, and its own `ramps` (its skin, hair and outfit shades, light to dark) so the colour choices recolour it. A new face also lists its eye boxes, lash row and mouth spots (for the blink and the talking mouth).
- The male body comes as a whole character: Claude cuts all four layers from it (body, outfit, face, hair as `male`, `male_short`, `male_suit`) and the body entry names them in `with`, so picking the male body picks its matching face, hair and outfit.
- No code change: the creator shows the new option with arrows, and "More coming" disappears from that row.
