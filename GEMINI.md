# PULSE Development Guidelines & Architectural Memory

## Critical Architectural Decision (Mandatory for ALL Agents)

> **MANDATE (2026-11-22)**:
> **WE WILL BE USING GODOT AND NO MORE KOTLIN.**
> - **Godot Engine (`godot/`) is the primary and sole application/game engine** for PULSE (Cyber-PET interface, Tensor Grid combat, avatar, audio, mobile APK builds).
> - **Kotlin is strictly deprecated and discontinued.** Do NOT create, edit, or maintain Kotlin code in the `android/` directory or write new Android Kotlin components.
> - Mobile builds are generated using Godot's Android export templates (`godot/build/pulse_tensorgrid.apk`).
> - Background services/daemons interact via Godot's HTTP/bridge networking with local Python/daemon servers (`127.0.0.1:5100` / `bridge.py`).

## Tech Stack & Locations
- **Engine**: Godot 4.3+ (`godot/`)
- **Scripts**: GDScript (`godot/scripts/`)
- **Scenes**: Godot Scenes (`godot/scenes/`)
- **Assets**: Texture & Audio Assets (`godot/assets/`)
- **Export Config**: `godot/export_presets.cfg`
- **Build Output**: `godot/build/`
- **Master Plan**: `office/PLAN-GODOT.md`
- **Rules & Canon**: `office/TEAM-RULES.md`

## Instructions for Agents
1. Any task involving UI, game mechanics, PET shell, audio, avatar animations, or Android packaging must be implemented in **Godot** (`godot/`).
2. Do not propose, generate, or accept tasks involving Kotlin or the legacy `android/` Kotlin codebase.
3. **Predefined Characters Only (2026-11-26)**: Modular character customization (`AgentLookCompositor`, `HeroBattleCache`, `parts.json`, layered hair/outfit/colour builders) is retired. All playable agents come from `godot/scripts/core/agent_roster.gd` using unified character packs (`godot/assets/sprites/characters/<id>/` containing matching `portrait.png`, `model.png`, and `battle.png`). Players can still rename their chosen agent.
4. **Ultimate Impact Frames Mandate (2026-11-28)**: When an agent uses their Ultimate attack (Irene's Gunblazed, Sera's Checkmate, Rook's Bulwark Sweep, or any playable/future agent ultimate), an **impact frame** must be applied on impact. The impact frame enforces extreme visual contrast (color inversion/silhouette flash, radial kinetic shock lines, micro hit-stop freeze, camera shake, and heavy layered audio cue) to ensure peak visceral impact.
5. **Reusable Character Visuals Mandate (2026-11-29)**: Never hardcode character portrait/model asset paths or rebuild ad-hoc `TextureRect` talk/blink loops in UI or battle scripts. Always use the `CharacterManager` autoload (`godot/scripts/core/character_manager.gd`) and the reusable `CharacterPortrait` (`res://scenes/character/character_portrait.tscn`) and `CharacterModel` (`res://scenes/character/character_model.tscn`) scenes for portraits, expressions, talking/blinking animations, models, and celebration strips.
6. **Modular Script Architecture (2026-12-11)**: Keep scripts focused on one responsibility. Never bundle movement, NPC/landmark dialogue text, interaction logic, one-time tutorials/events, and room layout into one script. In `godot/scripts/net/`: movement (`net_player_controller.gd`, `net_npc_wanderer.gd`), dialogue data (`net_dialogue_db.gd`), interactions & Net→Tensor Grid battles (`net_interaction_handler.gd`), one-time events (`net_iris_guide.gd`, `net/events/*.gd` — instantiated only while incomplete), and pure room layouts (`net/zones/*.gd`).
7. **Net Overworld Art Direction Mandate (2026-12-23)**: Strictly follow `.agents/rules/net-art-rules.md` — Warm Dusk Tokyo 32-color palette (`net_palette.gd`), crisp `48×48` weathered pixel-art floor tiles (`filter_nearest`), `64×64` right-facing (`+X`) `ow_chars/*` character sprites, and uncompressed `160×160` native `2:1` PixelLab buildings registered in `NetBuildingDefs.SPECS` with `"scale_mode": "footprint"` (zero affine warping, zero pedestals, restrained bloom).
8. **Godot Verification & Safe Edit Mandate (2026-12-26)**: Never run raw unbounded `Godot --headless --import --quit | Select-String ...`. Always verify via `powershell -ExecutionPolicy Bypass -File "c:\Work\pulse\godot\tools\verify_godot.ps1"` (`-Mode script`, `-Mode check`, or `-Mode import` only for new/changed binary assets), cancel stale Godot tasks before re-running, and use unique multi-line `edit_file` anchors on large scripts.

## Manager & Optimization Architecture (2026-12-01)
All core systems in `godot/scripts/core/` are organized into dedicated autoload managers (`project.godot`):
- **`PatchLoader` (`patch_loader.gd`)**: First autoload; loads `user://pulse_patch.pck` and checks Google Drive OTA manifest (`Global.OTA_MANIFEST_FILE_ID`) on boot.
- **`Global` (`global.gd`)**: Persistent player/PET state, stats, loadouts, themes, and telemetry.
- **`PulseBridge` (`pulse_bridge.gd`)**: HTTP/daemon bridge to local Qwen LLM (`127.0.0.1:5100` / `11434`).
- **`SaveManager` (`save_manager.gd`)**: Atomic `user://battlenet_save_v3.json` persistence with `0.5s` write debouncing and automatic `flush_save()` on `NOTIFICATION_APPLICATION_PAUSED` / `WM_CLOSE_REQUEST`.
- **`SoundManager` (`sound_manager.gd`)**: Pooled SFX players, voice-chirp cutoff, and 3-stem reactive battle BGM using resource-cached streams.
- **`CharacterManager` (`character_manager.gd`)**: Single authority for Iris + playable agents (`AgentRoster`), `CharacterPortrait`/`CharacterModel` factories, cached expression `AtlasTexture`s & celebration `SpriteFrames`, desk poke/snack lines, and `ULTIMATE_IMPACT_SPECS`.
- **`EventManager` (`event_manager.gd`)**: Decoupled signal bus for tab/overlay navigation, battle lifecycle (`battle_requested`, `battle_started`, `battle_finished`), bestiary intel (`enemy_intel_event`), story sequences, and coalesced saves.
- **`UIManager` (`ui_manager.gd`)**: Scoped UI styling (`style_ui_subtree` for `ThemeKit`/`UiFloor`/`UiFx`/`UiBg`, avoiding global `node_added` hooks on 3D battle nodes), lazy overlay instantiation, Android back-stack (`push_overlay`/`handle_back`), and power gating (`set_battle_active` disables the 3D `SubViewport` & `Arena25D` outside combat and pauses `UiBg` shader during combat or Battery Saver).
- **`EnemyManager` (`enemy_manager.gd`)**: Single source of truth for virus/boss definitions (`VirusDatabase`), `STORY_TRIAL_PRESETS`, sector battle config builders, spawn tips, counter hints, ability/skill summaries, and `enemy_intel` tracking.
- **`PoolManager` (`pool_manager.gd`)**: Shared 3D `Mesh`/`Material` asset bank (`get_shared_mesh`, `get_shared_material`) and reusable node pools (`acquire_node`/`release_node`, e.g., `floating_label_3d`) for `Arena25D`, paired with dirty-checked 3D enemy label layout and reusable UI widgets (`res://scenes/ui/components/prompt_chip_card.tscn`).
- **APK Export Hygiene (`export_presets.cfg`)**: `exclude_filter` strips retired Windows fonts, retired paper-doll `battle_src`/`creator`/`male` sprites, duplicate textures, `tools/*`, `.aseprite`, `.py`, and log/batch scripts.

## Current Build & Stability Status (2026-12-30)
- **Active Release**: `v1.70` (Build `71`) — signed Android APK (`godot/build/pulse_tensorgrid.apk`, Drive ID `1aSlWZdoNxwv0KtyI-aKgDDJMrhmfAl5d`) and OTA patch (`godot/build/pulse_patch.pck` + `godot/build/pulse_manifest.json`, `min_apk_build = 39`) built and pushed to Google Drive (`OTA_MANIFEST_FILE_ID = 1CLhUx3eWF03H2QPvGkQ7Akw6KoPWNazW`, `OTA_PCK_FILE_ID = 1S2gqAlJeMLhDotpRVBSGPztvLRNqc_Mv`).
- **Session Phase**: **Battle Ergonomics & Option A Token Sinks + Net Overworld Lighting/Art Overhaul Phases A–D Shipped (`41/41 PASS`)**. Chapter `2.6–2.10` remains intentionally parked behind `CH 2 ACT I COMPLETE` until the next story planning session.
- **OTA Hot-Reload & Compatibility Safeguards**: `PatchLoader` enforces `min_apk_build` before downloading `.pck` patches and clears broken packs if `main.tscn` fails to reload; `AgentTab` and `Arena25D` guard newly added `Global` helpers with `has_method(...)` fallbacks.
- **3-Phase Bug-Fix Pass Complete**:
  - **Core & Progression**: Fixed paid snack token deduction (`Global.award_tokens`), unlocked Chapters 2–6 boss trials (`tensor_grid_hub.gd` + `main_controller.gd`), guarded 1-prompt loadout previews, made `PatchLoader` boot checks non-blocking (`3.0s` background timeout) and `LoadingOverlay` pause-safe, enforced Chapter 1 Shop lock, and synced `custom_speed`, `pet_hp`, and sector first-clear stat scaling (`bonus_buster_power` / `bonus_compute_boost`).
  - **Combat & Pooling**: Fixed `ImpactFrame` portrait aspect ratio, fallback flash layering, and `Engine.time_scale` restoration; added tween cleanup in `PoolManager.release_node`; fixed touchscreen CH 1.2 chip tutorial completion and `BattleVoice` SFX mute check.
  - **UI & Assets**: Resized the Reset Game modal for `480×854`, fixed `AgentTab` orphaned slot nodes, hid non-agent/non-IRIS story portraits cleanly, hardened `UIManager.handle_back()` and modal close tweens, repointed 11 legacy battle `.tscn` files to `res://assets/sprites/tensor_grid/enemy/bn_assets.png`, enforced `CharacterManager` across remaining screens, and removed duplicate `iris_portrait.gd` files.


## Character & Dialogue Authoring Reference (2026-12-02)
- **Story Dialogue (`godot/scripts/story/story_dialogue.gd`)**:
  - Each sequence is an `Array[Dictionary]` of beats: `{"who": "IRIS" | "AGENT" | "<NPC>", "face": "neutral" | "happy" | "worried" | "alert" | "proud", "text": "..."}`.
  - Supports `{AGENT}` and `{OPERATOR}` placeholders (auto-replaced at runtime).
  - Non-IRIS/non-AGENT speakers hide the portrait cleanly.
- **Shopkeeper Dialogue (`godot/scripts/ui/shop_tab.gd`)**:
  - Art: `SHOPKEEPER_ART_PATH` (`res://assets/sprites/shop/shopkeeper_counter.png`, rendered with `TEXTURE_FILTER_NEAREST`).
  - First-time tutorial: `KAIRO_TUTORIAL_BEATS` (`Array[Dictionary]` with `emotion`, `color`, `text`), gated by `Global.p2["shop_intro_seen"]`.
  - Idle/Chat banter: `KAIRO_BANTER` (`Array[Dictionary]` with `emotion`, `color`, `text`).
  - Reactive lines: call `_set_shopkeeper_dialogue(emotion, color, line)`.
- **Loading & Animating Characters (`godot/scripts/core/character_manager.gd`)**:
  - `CharacterManager.create_iris_portrait(face, talking, size, frame)` / `CharacterManager.create_agent_portrait(face, talking, size, frame)` / `CharacterManager.create_model(char_id, size, idle)`.
  - Switch expression/talk state: `portrait.set_iris(face, talking)`, `portrait.set_active_agent(face, talking)`, `portrait.talk(duration)` or `CharacterManager.iris_speak(portrait, duration)`.
- **DialogueManager Autoload (`godot/scripts/core/dialogue_manager.gd`)**:
  - Central `DIALOGUES` dictionary (`"tutorial"`, `"shop_tutorial"`, `"shop_banter"`, etc.) registered in `project.godot`.
  - Play from any scene: `DialogueManager.play("tutorial", on_finished_callable)` or `DialogueManager.play_lines("custom_id", lines, on_finished_callable)`.
  - Read inline lines: `DialogueManager.get_lines("shop_tutorial")` and `DialogueManager.format_text(text)`.
- **InventoryManager Autoload (`godot/scripts/core/inventory_manager.gd`)**:
  - Centralizes prompt stock (`get_stock`, `add_prompt`, `consume_prompt`), permanent upgrades (`UPGRADE_ITEMS`, `get_upgrade_count`, `get_upgrade_price`, `buy_upgrade`), prompt purchases (`buy_prompt`), and Tokens (`get_tokens`, `add_tokens`, `spend_tokens`).
- **StoryManager Autoload (`godot/scripts/core/story_manager.gd`)**:
  - Centralizes Chapter 1 stage progression (`get_ch1_stage`, `set_ch1_stage`, `is_net_shop_online`, `is_gatekeeper_ready`), chapter tracking (`get_chapter`, `set_chapter`), seen-tutorial flags (`has_seen`, `mark_seen`), and `play_beat(...)`.
- **BattleManager Autoload (`godot/scripts/core/battle_manager.gd`)**:
  - Centralizes Tensor Grid Port-In stake (`get_port_in_stake`, `can_port_in`), `request_battle(config)`, `notify_battle_started`, `notify_battle_finished`, and `is_in_battle()`.
- **PetManager Autoload (`godot/scripts/core/pet_manager.gd`)**:
  - Centralizes Cyber-PET HP (`get_pet_hp`, `restore_hp`), Desk snacks (`feed_snack`), and Synapse Charge (`get_synapse`, `add_synapse`, `has_synapse_bonus`).
- **TutorialManager Autoload (`godot/scripts/core/tutorial_manager.gd`)**:
  - Centralizes one-time tutorial flags (`is_done`, `mark_done`, `reset`), `run_once(flag_id, dialogue_id, on_finished)`, and UI spotlight signals (`highlight`, `clear_highlight`).

## Net Overworld Building & Asset Design Reference (2026-12-23)
- **Full Spec**: See `.agents/rules/net-art-rules.md` for exact constants (`TILE_X = 28`, `TILE_Y = 14`), shader/lighting presets (`net_tab.gd`, `net_iso_sprite.gdshader`, `net_pixel_trim.gdshader`), `NetWorldOverlay2D` typography, and step-by-step PixelLab QA checklist.
- **Asset Resolutions & Generators**:
  - **Floor tiles (`48×48`)**: `godot/assets/sprites/net/tiles/`, generated via `godot/tools/build_net_tiles.py`.
  - **Overworld characters (`64×64`/frame, right-facing `+X`)**: `godot/assets/sprites/net/ow_chars/`, built via `godot/tools/build_overworld_sprites.py` (`y = 62` baseline, `1 px` `#1B1E36` outline).
  - **Buildings (`160×160` native `2:1`)**: Exact `2:1` blockouts via `godot/tools/make_building_blockouts.py` → PixelLab `create_image_pro` (`160×160`, `no_background: true`, 4 candidates) → alpha-clean & uncompressed measurement via `godot/tools/measure_net_buildings.py` (flip horizontally if a symmetrical gate needs SW `+Z` orientation).
- **Runtime Registration & Mesh Scaling**:
  - Register every building in `NetBuildingDefs.SPECS` (`godot/scripts/net/net_building_defs.gd`) with `"footprint"`, `"scale_mode": "footprint" | "height"`, `"tip_x_uv"`, `"tip_y_uv"`, `"left_u"`, and `"right_u"`.
  - `NetMeshBuilder.create_iso_v_mesh()` scales `"footprint"` structures from `(W + D) * 0.7071068 / (right_u_eff - left_u_eff)` with exact `1:1` pixel aspect ratio (`screen_per_v = screen_per_u / ar`), soft SW/SE normals `(0.42, 0.38, 0.82)` / `(0.82, 0.38, 0.42)`, and zero `depth_lift`. Use `"height"` only for small kiosks/props.
- **Strict Bans**: No affine compression/warping to fake `2:1`, no stone pedestals under buildings, no baked soft neon glow halos in sprites, no left-facing walk sheets, and no smooth `512×512` AI floor textures.
