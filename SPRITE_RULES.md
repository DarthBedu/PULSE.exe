# Sprite generation rules (PULSE / battle game)

Follow these every time you generate or export a sprite sheet. They exist to stop
pink or magenta fringes, boxes and grid lines showing in the game.

## Output format
1. Export as **PNG with real transparency** (RGBA). Never JPEG, never WebP lossy.
2. If the generator only gives a flat background, use a **key color** and remove it
   before saving. Use a key color that appears nowhere in the character: `#FF00FF`
   (pure magenta) is the standard, and must not be used in the character palette.
3. Do not export any image with a visible grid, border, or frame. Put frames on
   a fixed grid in the sheet, with a gap of at least 2 px between cells.

## Art rules
4. Every character sprite needs a **dark 1-px outline** (`#0c1022` or similar).
   The outline is what hides edge artifacts, so a character without one fails.
5. Use a limited palette: at most 24 colors per character, no gradients.
6. **No anti-aliasing against the key color.** Edges must be hard, one color
   inside and the outline outside. Do not blend the character with the background.
7. Keep all frames the same size and the same feet line (anchor point).
7a. **Full body, always.** Every frame must show the character from the top of the
    helmet or head to the bottom of both boots, standing or posed. No cropping at
    the head, hands, feet, or cell edges. No close-ups, busts, or portraits in a
    sprite frame (portraits belong in a separate portrait file). Attacks and effects
    may extend beyond the body, but the body itself must stay complete.
7b. Leave at least 2 px of empty transparent space between the character and each
    cell edge, on all four sides, in every frame.

## Checks before the file is used (run `check_sprites.py`)
8. Sheet is PNG and has an alpha channel.
9. Background pixels (alpha = 0) exist in every cell's corners.
10. No pixel in the sheet is pink-tinted (`min(R,B) - G >= 12`) unless alpha is 0.
11. Cell dimensions divide evenly into the sheet size.
12. No character pixel touches a key-colored pixel without a dark outline between.
13. **Full body:** the top and bottom of the character must each sit inside the cell,
    at least 2 px from the edge, in every frame (checked by `check_sprites.py`).

If any check fails, regenerate. Do not try to fix a failing sheet by lowering the
game's threshold: that hides real problems and cuts into the character.
