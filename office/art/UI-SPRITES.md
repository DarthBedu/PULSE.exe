# UI sprites: the Tensor Grid control buttons (0.9.7, 2026-11-19)

PixelLab is not available until Friday, so these are made in code: `tools/build_ui_sprites.py` (PIL) writes
`ui_sprites.png` next to the pages. Run `python tools/build_ui_sprites.py` again after changing a shape. The APK build
copies every top-level PNG, so nothing else is needed; the web cache list (sw.js) has it too.

## The sheet
- One row of 16 cells, each **16 x 16 art pixels**, white on transparent: 256 x 16 px.
- The pages use each cell as a **CSS mask** and paint it with the palette colours (`var(--c-text)`, `var(--c-gold)` ...),
  so the same sheet fits all three colour schemes (Amber terminal, Game Boy green, Synth dusk). No colour is baked in.
- Shown at a whole number of CSS pixels per art pixel (3 for the arrows: 48 px; 2 for the small icons: 32 px) with
  `image-rendering: pixelated`, so the edges stay hard (checked in headless Chrome: 2 colours, no blur).

| Cell | x (art px) | Name | Used for |
|---|---|---|---|
| 0 | 0 | up | arrow pad, up |
| 1 | 16 | down | arrow pad, down |
| 2 | 32 | left | arrow pad, left |
| 3 | 48 | right | arrow pad, right |
| 4 to 7 | 64 to 112 | up_on ... right_on | the same arrows, pressed (outline, lit gold) |
| 8 | 128 | shot | Pulse shot (pulse ring) |
| 9 | 144 | shot_full | Pulse shot, fully charged (ring with rays) |
| 10 | 160 | compute | Compute (a chip) |
| 11 | 176 | compute_ready | Compute ready (chip with corner sparks) |
| 12 | 192 | order | Order (a list) |
| 13 | 208 | lock | Compute when every prompt is locked |
| 14 | 224 | corner | spare: a 2 px frame corner |
| 15 | 240 | dot | spare: a 4 x 4 dot |

CSS position of cell n at 3x: `-48px * n` (mask size 768 x 48); at 2x: `-32px * n` (mask size 512 x 32).

## The buttons (battlenet.html, class `spr`)
- **Frame:** chunky 2 px dark border (`--c-void`), bevel highlight top-left (text colour at 30 %), shadow bottom-right,
  a 2 px drop under the button.
- **Pressed:** moves down 2 px, the bevel swaps (dark top-left), the drop goes. Arrows also switch to the `_on` cell in
  gold on a lighter plate. A `.on` class is set on pointer down and removed on up, so it works with touch.
- **Pulse shot** (was BUSTER): red plate, ring icon, "PULSE SHOT" and "tap = shoot, hold = charge" (the small line
  hides on short screens). Charging: warm plate. Full: cyan plate, the rays icon, a stepped glow pulse.
- **Compute** (the ACTIVATE button): filling = a gold bar behind the text in 10 steps (`--fill` 0 to 1 in 0.1 steps)
  and "COMPUTE 40%"; ready = gold plate, the sparks icon, "ACTIVATE" over the prompt name, a stepped gold glow pulse;
  off (paused, not playing, every prompt locked) = dim, and the lock icon when every prompt is locked.
- **Order:** in the arrow pad's free bottom-left corner (same 64 x 56 or 60 x 48 cell), list icon and ORDER (icon
  hidden on short screens).
- Sizes and touch areas are the same as 0.9.6 (checked in headless Chrome at 360 x 640 and 412 x 915: the control area,
  arrow pad, Pulse shot, Compute and the prompt row are the same to the pixel).
- Reduced motion: no press movement, no glow pulse (a still glow instead).

## When PixelLab is back
Ask for the same 16 cells at 16 x 16, one flat colour on transparent (a mask). They can replace `ui_sprites.png` with
no code change, as long as the order above stays.
