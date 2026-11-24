# Battle sprite spec (hand-drawn art for Tensor Grid)

Goal: replace the code-drawn battle hero with real pixel art. The game already looks for it and uses it when found.

## File
- Path: `godot/assets/sprites/agent/battle/<body>.png`  (`base.png`, `male.png`, ... one per body id in parts.json)
- One PNG strip, **26 frames side by side, left to right**, each frame **149 x 133 px**. Total **3874 x 133**, transparent background, no ring or floor pad (the arena tiles glow already).
- If the file is missing or the size is wrong, the game falls back to the code-drawn sprite and prints a warning. Nothing breaks.
- `iris_battle.png` (3874 x 133) is the right size and layout to copy from.

## Anchor
- Feet touch the floor at **x = 75, y = 119** of each frame. Keep this point the same in every frame, or the hero will jitter or sink into the tile.
- Character faces right (east) toward the enemies. Keep the whole body inside the frame, with a 1 px clear edge. (Cannon flash may reach the right edge.)

## Frame order
| Animation | Frames (index) | Count | Loop | FPS |
|---|---|---|---|---|
| idle | 0-7 | 8 | yes | 8 |
| move | 8-10 | 3 | no | 14 |
| shoot | 11-13 | 3 | no | 12 |
| charge | 14-19 | 6 | yes | 12 |
| sword | 20-23 | 4 | no | 14 |
| hurt | 24-25 | 2 | no | 8 |

## Colours and customization (open question)
Hand-drawn art is not recoloured by the game yet. So the player's skin, hair and outfit colours would not show. Pick one before drawing the full set:
1. One sheet per body, fixed colours. Simple. Looks best. Colour choices only show in the creator.
2. Draw with a few flat key colours (for example pure magenta for hair, pure green for outfit) so the game can swap them to the player's colours. More work in code, keeps customization.

## How to test
1. Drop the PNG in the folder and open the game (Godot imports it). Press **Random look** in the battle DBG panel. The toast should say `art`.
2. Run the audit: `godot --headless --path godot --script res://tools/battle_sprite_audit.gd -- quick`.
3. Change the art later? Delete nothing: hand-drawn files are not cached.

## Prompt hints for PixelLab or similar
Side view, facing right, 149x133 canvas, character about 80 px tall, cyber agent style, clean 1 px outline, limited palette, transparent background. Generate the idle frame first, then reuse it as the pose reference for the others so the character stays the same.
