# Net Overworld Art Direction & Anti-AI Craftsmanship Rules

These rules are mandatory for all Net overworld maps, buildings, floor tiles, props, shaders, and lighting in `godot/scripts/net/`, `godot/assets/sprites/net/`, and `godot/shaders/net_*.gdshader`.

## 1. Ban Both "AI Cyberpunk" & "Mega Man Primary" Clichés
- **PULSE Signature Look: "Warm Dusk Tokyo" Urban-Tactical Cyber-Town.** No monotone dark-navy + cyan/magenta AI wash, AND no blinding white + primary cobalt/emerald *Mega Man Battle Network* look. Net 2.0 Home Base is a **calm, cozy, twilight-dusk cyber-arcology** — warm slate-taupe stone plazas, muted dusk terracotta shopping streets, warm dark cedar wood terraces, dusty sage-olive park planters, twilight indigo-slate transit lanes, plum-to-peach dusk sky, and warm golden-amber shop window light pools. (Quarantine uses sunset-amber/rust and Old Net Archive uses deep twilight-violet.)
- **Figure-Ground Contrast Rule (Mandatory)**:
  - **Ground floors must stay calm, mid-dark, and low-saturation (`value 32–48%`, `saturation <= 25%`)** so characters, shops, and UI always stand out cleanly without eye strain.
  - **Controlled Player** must always pop unmistakably via a warm-gold ground ring (`PlayerFootRing`), subtle overhead golden chevron pip (`▼`), and slight brightness lift vs. subtly dimmed ambient NPCs.
  - **World Dialogue & Nameplates** must NEVER render as bare floating text over tiles or overlap each other — every bubble/plate uses a crisp dark-charcoal framed backing (`#181A24`, ~92% alpha, accent border) with a global single-active ambient chatter gate.
- **No smooth high-res (`512×512`) glossy AI floor textures.** All floor surfaces must use crisp, hard-edged low-resolution pixel-art tiles (`48×48` weathered pixel-art tiles per world unit via `godot/tools/build_net_tiles.py`, `TEXTURE_FILTER_NEAREST`, zero smooth gradients or anti-aliased bevels).
- **No baked soft neon glow halos in sprites.** Keep sprite shading hard-edged 3-step cel shading (shadow / midtone / warm highlight). Real warm lighting and restrained bloom are handled strictly by Godot 3D lights.
- **No thick floating isometric stone pedestals under buildings.** Buildings must rest flush on the sidewalk/ground so they integrate seamlessly with the street tiles.
- **No untextured smooth 3D primitives.** Any 3D structural mesh (slabs, curbs, stairs, towers) must use `net_pixel_trim.gdshader`, and all floor/beam VFX must be pixel-quantized.

## 2. Locked 32-Color Master Palette (Warm Dusk Tokyo — Net 2.0)
Every Net 2.0 tile, building, and prop sprite must harmonize with this Warm Dusk Tokyo 32-color palette:
- **Outline & Deep Shadow**: `#1B1E36` (universal outline, never pure `#000000`), `#2B2A42`, `#3D3B56`
- **Warm Dusk Stone (Central Plaza)**: `#4A4454`, `#5E5768`, `#736B7D`, `#91889A`
- **Muted Dusk Terracotta (Market Street)**: `#6B3D38`, `#8A5147`, `#A8685B`
- **Warm Walnut-Cedar (2F Terrace & Furniture)**: `#4A3229`, `#6B4938`, `#8C634A`
- **Twilight Slate-Indigo (Transit Lanes & Glass)**: `#31374D`, `#444C66`, `#5E6885`
- **Dusk Teal (Crystal & Holograms)**: `#1E6B75`, `#339EA6`, `#7CE0DB`
- **Dusty Sage-Olive (Park Foliage & Task Hall)**: `#334A3D`, `#486653`, `#6B8C70`
- **Warm Lantern Amber (Shop Glow & Player Ring)**: `#9E6324`, `#D99338`, `#FFD078`
- **Dusty Coral Rose (Cafe & Arcade)**: `#7D3549`, `#B55469`, `#E38C9C`
- **Charcoal Undercroft Slate (B1)**: `#262836`, `#383C4F`, `#535970`
- **Alert Crimson (Virus & Danger)**: `#C9324E`

## 3. Projection, Texel-Density & Scale Contract
- **Camera**: Orthographic (`PROJECTION_ORTHOGONAL`) locked at exact **-30° pitch / +45° yaw** (`2:1` / `26.565°` isometric projection).
- **Floor Tiles (`48×48` per world unit)**: Stored in `godot/assets/sprites/net/tiles/`, generated deterministically via `godot/tools/build_net_tiles.py`. Each district uses a distinct calm surface (`value 32–48%`, `saturation <= 25%`): Warm Dusk Stone Plaza, Muted Terracotta Market Street, Walnut-Cedar 2F Terrace, Twilight Slate-Indigo Transit Lanes, Charcoal Slate B1 Undercroft, Quarantine Rust, and Archive Violet.
- **Buildings & Landmarks (`160×160` native `2:1`)**: Stored in `godot/assets/sprites/net/`, registered in `NetBuildingDefs.SPECS` (`godot/scripts/net/net_building_defs.gd`) with `"scale_mode": "footprint"`, and rendered by `NetZoneBase.spawn_iso_building()` → `NetMeshBuilder.create_iso_v_mesh()` (zero-distortion 2-face V-fold corner mesh, `y = 0.004`, zero `depth_lift`, soft SW/SE normals `(0.42, 0.38, 0.82)` / `(0.82, 0.38, 0.42)` to avoid a roof lighting crease). In `"footprint"` mode, `screen_per_u = ((fp.x + fp.y) * 0.7071068) / (right_u_eff - left_u_eff)` and `screen_per_v = screen_per_u / ar`, preserving exact `1:1` pixel aspect ratio locked directly to `(W × D)` world tiles.
- **Overworld Characters (`64×64` per frame)**: Stored in `godot/assets/sprites/net/ow_chars/`, built by `godot/tools/build_overworld_sprites.py`. Rendered at `1.08` world units tall, `ISO_PITCH_SCALE = 1.1547`, ground-snapped via `get_texture_bottom_pad`, `shaded = true`, `1 px` `#1B1E36` silhouette outline, grounded baseline `y = 62`, **ALL walk sheets face RIGHT (`+X`)** to prevent moonwalking, zero floating stray particles above the silhouette.
- **Props & Narrow Kiosks (`64×64` or `160×160` with `"scale_mode": "height"`)**: Benches `0.74`, Planters `0.86`, Cafe Tables `1.15`, Vending Machines `1.35`, Newsboard Kiosk `1.35`, Lamps `2.00`.
- **Lighting, Shaders & World UI**:
  - 4 lighting presets in `godot/scripts/ui/net_tab.gd` (`net_2_0` dir-light yaw `62°`, `quarantine`, `old_net`, `undercroft`); keep `glow_hdr_threshold >= 1.15` and `glow_intensity <= 0.25` in hubs so crisp pixel outlines never blur.
  - `net_iso_sprite.gdshader`: `light_wrap = 0.22`, `emission_boost = 0.26`, `env_harmony = 0.12`.
  - `net_pixel_trim.gdshader`: `pixel_density = 40.0`, `enable_player_fade = true` (OpenGL3-safe `mod()` checkerboard dither discard) for tall walls and baffles.
  - World signs and speech bubbles render in 2D via `NetWorldOverlay2D` (`JetBrainsMono-Bold` 13px / `Barlow-Medium` 14px, `CLAMP_BOTTOM_PAD = 140.0`).
- **District Surface Separation**: Every neighborhood in a hub must have its own distinct floor tile material so navigation is readable at a glance without relying on floating text.

## 4. Building Design & PixelLab Production Pipeline (Mandatory)
- **Never Affine-Warp Oblique Sprites**: Never compress horizontally (`s_x < 1.0`) or stretch vertically to force non-`2:1` art onto the isometric grid (causes squashed proportions). Always design and generate natively at exact `2:1` (`26.565°`).
- **Step 1 — Exact `2:1` Architectural Blockout (`160×160` RGBA)**: Use `godot/tools/make_building_blockouts.py` (`TILE_X = 28 px`, `TILE_Y = 14 px` per world tile; front corner `tip_y = 152`; `tip_x = 66` for `2×3` SE-facing shops, `tip_x = 94` for `3×2` or `2×1` SW-facing structures/gates, `tip_x = 80` for `2×2` squares). Include `#1B1E36` outlines, zero stone pedestal, flat wall openings along `(dx, -dy)`, doorways `~36–38 px` tall (matching `1.08 u` characters), and distinctive rooflines (slanted awnings, signage, AC/chimneys/mugs/domes).
- **Step 2 — PixelLab Generation (`create_image_pro`)**: Upload the blockout via `get_upload_url`, then call `create_image_pro` at `160×160`, `no_background: true`, blockout as reference, Warm Dusk Tokyo 32-color palette, requesting crisp hard-edged pixel art, `#1B1E36` outlines, 3-step cel shading, zero ground slab/pedestal, zero soft baked neon glow halos, and legible signage. Generate 4 candidates and inspect visually; pick the candidate whose bottom walls hold `~25.5°–27.8°`. If a symmetrical gate/structure generates facing SE when SW (`+Z`) is needed, flip horizontally (`Image.FLIP_LEFT_RIGHT`) before measuring.
- **Step 3 — Alpha Clean & Uncompressed Measurement**: Hard-threshold alpha (`a < 128 → 0`, `a >= 128 → 255`); apply zero non-uniform scaling. Measure `tip_x_uv`, `tip_y_uv`, `left_u`, and `right_u` along the `2:1` base hull using `godot/tools/measure_net_buildings.py` as reference (note protruding side details like chalkboards or side vending units can widen `left_u` slightly — verify live in-engine).
- **Step 4 — Register in `NetBuildingDefs` & Snap to Tile Seams**:
  - Add the measured entry to `NetBuildingDefs.SPECS` (`godot/scripts/net/net_building_defs.gd`) with `"footprint": Vector2(W, D)` and `"scale_mode": "footprint"` (use `"height"` only for small kiosks/props).
  - Place in `godot/scripts/net/zones/*.gd` via `spawn_iso_building(...)` on integer/half-tile seams (`center = tile_edge + footprint_half`), passing `footprint_half = Vector2(W * 0.5, D * 0.5)`.
  - Center shopkeeper NPCs directly in front of the real counter face (`+X` for SE-facing shops, `+Z` for SW-facing shops/gates).
- **Step 5 — Import & Live Visual QA**: Run Godot headless import (`--headless --path "c:\Work\pulse\godot" --import --quit`), capture live `480×854` screenshots with `SaveManager.saves_blocked = true`, inspect at high resolution for seam alignment, doorway-to-character scale, zero neighbor/curb clipping, and zero `SCRIPT ERROR` / `Parse Error` lines, then delete temporary capture scripts.
