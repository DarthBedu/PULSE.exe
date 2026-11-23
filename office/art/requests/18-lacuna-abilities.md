# Request 18: LACUNA Special Abilities Art (Archive Drawer & Overrun Stampede)
Status: waiting for art (PixelLab)
Reference: `bn_assets.png`, `office/art/requests/13-boss-lacuna.md`
Save results into: `office\art\incoming\lacuna_abilities.png`

## Context & Tooling
In combat against **LACUNA** (the female rival PULSE boss in the Undernet), she commands signature abilities themed around forgotten data, archived reminders, and dormant processes.
- **Generation Engine**: PixelLab (`create_object_pro_flash` / `create_image_pro_flash` / `pixelart_workbench`).
- **Styling**: Side-combat perspective, matching `bn_assets.png` and `office/art/requests/13-boss-lacuna.md`.

## Signature Abilities in Combat
1. **Drawer Crash**: LACUNA dislodges heavy, rusted "Archive Drawers" from the dormant PULSE graveyard in the Undernet, crashing them down onto the player's grid panels as physical cover / obstacles.
2. **Overrun Protocol**: A full-grid stampede of Trojan routines that sweeps across all three lanes. The player must shelter behind an Archive Drawer to survive the stampede; the stampede shatters the drawer on impact.

## Sprites Needed

### 1. Dormant Archive Drawer (Obstacle, 3 frames)
A chunky, retro-futuristic server filing cabinet / archive drawer dislodged from the Undernet. Fits inside a 48 x 40 px tile area on the Tensor Grid (standing on panel).
- **Cell 1 (Intact)**: Worn steel in faded dusk-indigo and teal, oxidized metal edges, two horizontal drawer compartments with silver pull-handles, and one faint cyan LED indicator.
- **Cell 2 (Cracked / Damaged)**: Dented drawer face, flickering LED, hairline fractures in the metal plating.
- **Cell 3 (Shattered / Ruined)**: Blown open, sheared metal plates, scattered blank memory cards spilling out.

### 2. Overrun Stampede Effect (1 frame or strip)
A horizontal swarm / motion cluster of charging Trojan sprites with speed lines and digital distortion.
- Sized approx 96 x 32 px.
- Aggressive spikes, forward tilt, orange/teal motion blur trails.

### 3. Crash Dust / Impact Spark (2 frames)
Ground impact dust cloud with electrical sparks when the Drawer slams into the grid panel from above.
- Sized approx 48 x 24 px.

## Style Rules
- Chunky pixel art matching `bn_assets.png` and `iris_battle.png`.
- 1-pixel dark navy outline (`#0c1022`).
- Hard pixel edges, no gradients, no anti-aliasing.
- Palette: dusk-indigo, faded teal, steel grey, and warm amber/cyan spark accents.
- Flat magenta background (`#FF00FF`) for clean alpha cutting.
