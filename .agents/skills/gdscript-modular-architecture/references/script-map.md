# PULSE GDScript Architecture & Responsibility Map

> **How to use this map**: Before editing or adding any feature in `godot/scripts/`, find the owning domain and module below. Edit the dedicated helper/service rather than bloating a host script. Keep this file updated whenever scripts are added, split, or removed.

---

## 1. Core Autoloads & Shell (`godot/scripts/core/`)

| Script | Role / Ownership | Extracted Helpers / Services |
|---|---|---|
| `patch_loader.gd` | First autoload; OTA `.pck` hot-reload & `min_apk_build` guard | — |
| `global.gd` | Persistent player/PET state, stats, loadouts, themes, signals | `pet_organizer_service.gd` (daily quests, todos, reminders, logs, notes, fuel)<br>`telemetry_intel_service.gd` (enemy intel, prompt telemetry, wave ranks, GPU tier) |
| `main_controller.gd` | Root 5-tab PET shell, overlay orchestration, battle entry/exit | `shell_theme_stylist.gd` (runtime `Theme` & `StyleBoxFlat` builder)<br>`ch1_spotlight_guide.gd` (Ch1 desk/grid/net/agent spotlights & Lv4 Gatekeeper reveal) |
| `save_manager.gd` | Atomic `battlenet_save_v3.json` persistence & debounced flushes | — |
| `sound_manager.gd` | Pooled SFX, voice-chirp cutoff, 3-stem reactive battle BGM | — |
| `character_manager.gd` | Single authority for Iris + playable agents, portraits, models, ultimate specs | `agent_roster.gd` (predefined character definitions & packs) |
| `dialogue_manager.gd` | Central `DIALOGUES` registry, typewriter playback, placeholder formatting | — |
| `inventory_manager.gd` | Prompt stock, upgrades, shop purchases, Token ledger | `mod_db.gd`, `mod_service.gd` (Agent MODs, RAM budget, passes, diminishing returns)<br>`prompt_upgrade_service.gd` (Prompt blueprint unlocks, virus materials, Mk I–III upgrades & selectable lower grades, Prompt Recycler)<br>`token_economy_service.gd` (Option A's 5 Token sinks: Ch1+ Overclock Boosters, Daily Scrap & Crate Stand, +8 KB RAM Chips & MOD perk tuning, Desk Keepsakes & Buster Trails, Boss Raid Contracts) |
| `story_manager.gd` | Chapter progression, Ch1 stages, seen flags, story beat triggers | — |
| `battle_manager.gd` | Port-in stake checks, battle request/finish lifecycle | — |
| `pet_manager.gd` | Cyber-PET HP, desk snacks, Synapse Charge | — |
| `tutorial_manager.gd` | One-time tutorial flags & UI spotlight signals | — |
| `quest_manager.gd` | Quest state tracking & completion rewards | `quests/quest_db.gd`, `quests/quest_dialogue_db.gd`, `quests/net_bounty_service.gd` |
| `enemy_manager.gd` | Virus/boss lookup, story trial presets, sector battle configs, counter hints | `virus_database.gd` (raw virus/boss definitions) |
| `event_manager.gd` | Decoupled global signal bus | — |
| `ui_manager.gd` | Scoped UI styling, lazy overlays, Android back-stack, 3D battle power gating | — |
| `pool_manager.gd` | Shared 3D meshes/materials & reusable node pools (`floating_label_3d`) | — |
| `level_manager.gd` | EXP curves & level-up calculations | — |
| `pulse_bridge.gd` | Local HTTP/daemon bridge to Qwen LLM (`127.0.0.1:5100` / `11434`) | — |
| `prompt_data.gd` | Battle Prompt definitions, tags, colors, normalization | — |
| `bn_atlas.gd` | Battle Network chip/sprite atlas lookups | — |
| `debug_overlay.gd` | Global field debugger overlay (story jumps, cheats, wave launchers) | — |

---

## 2. Tensor Grid 2.5D Battle (`godot/scripts/battle/`)

| Script | Role / Ownership | Extracted Helpers / Services |
|---|---|---|
| `arena_25d.gd` | Core 3D combat loop: grid panels, hero movement, enemy AI, projectiles, damage, parries, win/loss *(large host — extract new subsystems, do not grow)* | `arena_intro_director.gd` (battle intro fly-over camera, enemy cards, skip)<br>`arena_backdrop_builder.gd` (cyberspace backdrop, skyline, ult overdrive visuals)<br>`arena_agent_kits.gd` (Irene, Sera, Rook attacks, ultimates, passives)<br>`arena_ult_vfx.gd` (signature Ultimate VFX, shockwaves, afterimages, slam recoil)<br>`arena_vfx_spawner.gd` (3D VFX, enemy HP label layout, floating/hit/miss callouts)<br>`arena_grid_tiles.gd` (3D grid panels, hazard/buff/void states, panel animations, tactical tile spawns)<br>`arena_enemy_specials.gd` (boss summons, worm cloning, backlog growth, trojan disguise, Lacuna memory voids, signature boss attacks)<br>`events/arena_lacuna_cameo.gd` (one-time post-victory Lacuna cameo) |
| `battle_hud.gd` | Combat HUD controls, touch input, hand/compute bar, parry timing UI *(large host — keep tutorials & debug in helpers)* | `hud_tutorial_director.gd` (guided basic/chip/tile/element tutorials)<br>`hud_debug_controller.gd` (in-battle debug panel, tuning panel, camera sliders)<br>`hud_phase4_helper.gd` (Pulse Overdrive button, hold-to-view tile tooltip, Pause Agent playstyle card & Practice Room switcher) |
| `impact_frame.gd` | Mandatory Ultimate Impact Frame (color inversion flash, radial rays, hit-stop, shake) | — |
| `program_advance.gd` | Program Advance (Super Combo) head-stack detection & recipes | — |
| `order_drawer.gd` | Mid-battle prompt deck picker drawer | — |
| `parry_reticle.gd` | On-hero 2D projected parry timing reticle | — |
| `battle_voice.gd` | Combat voice line playback | — |
| `battle_tuning.gd` | Runtime combat tuning parameters & event logger | `battle_tuning_panel.gd` (live tuning UI), `battle_recorder.gd` (telemetry log) |
| `ready_staging_controller.gd` | Pre-battle staging overlay | — |
| `port_in_overlay.gd` | Port-in stake confirmation overlay | — |
| `victory_banner.gd` | Post-battle rank, rewards, and EXP banner | — |
| `battle_tutorial_overlay.gd` | Reusable spotlight overlay for guided tutorials | — |

---

## 3. Net Overworld (`godot/scripts/net/`)

| Script | Role / Ownership | Extracted Helpers / Services |
|---|---|---|
| `net_zone_base.gd` | Base 3D isometric Net zone: floor/props placement, lighting, interactables, camera bounds | `net_mesh_builder.gd` (iso sprite/trim shaders, 2-face V-fold mesh, soft shadows, bottom-pad cache)<br>`net_terrain_builder.gd` (multi-elevation sculpted decks, retaining ledges, recessed channels, footbridges, buttresses)<br>`net_decal_builder.gd` (cached crisp pixel-art flush ground decals: mats, grates, leaves, puddles, scorch, cracks)<br>`net_building_defs.gd` (measured 2:1 corner anchors & footprint manifest)<br>`net_chatter_bus.gd` (single-active NPC speech slot & framed 3D speech plates)<br>`net_abyss_builder.gd` (horizon grid, arcology monoliths, data ribbons, dithered SE-capped vault piers) |
| `net_zone_registry.gd` | Zone ID → script/metadata registry | — |
| `net_player_controller.gd` | Player movement, dash, camera follow, tap/WASD input | `net_pathfinder.gd` (reusable A* grid pathfinder, obstacle snapping & LOS smoothing) |
| `net_npc_wanderer.gd` | NPC patrolling, proximity chatter, facing | — |
| `net_interactable.gd` | Interactive buildings, portals, mystery data, signposts | — |
| `net_interaction_handler.gd` | Shop entry, task handling, Mystery Data, Net → Tensor Grid battles | `net_hub_buff_service.gd` (Crystal Shrine daily blessings & Byte & Brew pre-battle drink buffs)<br>`net_exploration_service.gd` (Hidden Signal Caches, Daily Stray Glitch, District Banners, Quest Wayfinder, Node Map telemetry)<br>`net_story_wayfinder.gd` (live Ch 2.1–2.5 objective banners, multi-hop portal/target routing, NPC ★ markers, Mod Forge checklist)<br>`net_hidden_cache.gd` (camouflaged 3D Signal Cache uncovered by Pulse Scan) |
| `net_dialogue_db.gd` | Ambient NPC chatter & landmark dialogue data | `net_npc_conversations.gd` (cycling story-reactive town NPC conversations with choices & Agent banter) |
| `net_palette.gd` | Locked 32-color Net art palette constants | — |
| `net_quest_marker.gd` | Floating 3D quest objective indicator | — |
| `net_iris_guide.gd` | One-time Iris plaza guide tour | — |
| `net_roaming_virus.gd` | Reactive patrolling overworld rogue virus (PATROL/ALERT/CHASE/RECOVER + First Strike) | — |
| `net_laser_pulse.gd` | Timed pulsing firewall laser hazard (dash-throughable with knockback) | — |
| `zones/net_2_0_home.gd` | Pure room layout: compact Net 2.0 Home Base (1F + 2F Cafe Terrace) | — |
| `zones/net_dmz.gd` | Multi-elevation No Man's Land (DMZ) between Firewall & Old Net (laser+switch puzzle, Gold Data, caches, skirmishes, story packs + respawning patrols) | — |
| `zones/net_undernet_alley.gd` | Multi-elevation Undernet Alley (Noir terrace, West sump laser + Gold Data, East catwalk, caches, MOD-balanced respawning viruses) | — |
| `zones/net_b1_undercroft.gd` | Multi-wing B1 Undercroft dungeon (switch puzzle, laser barrier, roaming viruses, Gold Mystery Data, East shortcut) | — |
| `zones/net_quarantine_gate.gd` | Pure room layout: Quarantine Firewall | — |
| `zones/old_net_archive.gd` | Pure room layout: Old Net Archive | — |
| `events/net_pixel_escort.gd` | One-time Net escort event | — |
| `events/net_clearance_intro.gd` | One-time clearance intro event | — |

---

## 4. UI Tabs, Overlays & Reusable Components (`godot/scripts/ui/`)

| Script | Role / Ownership |
|---|---|
| `main_tab.gd` | PET Desk tab (status dossier, daily quests, snacks, agent poke) |
| `talk_tab.gd` | AI chat tab with IRIS / active agent |
| `tensor_grid_hub.gd` | Tensor Grid hub (Story, Deep Scan, Patrols, Sandbox, Co-op cards) | `helpers/grid_patrol_modes.gd` (Daily Patrol rotation themes, reward checks, Gatekeeper/Tutorial/Scan configs)<br>`helpers/grid_sandbox_controller.gd` (Sandbox Setup modal & autotest command polling) |
| `net_tab.gd` | Net node map & fullscreen 3D Net zone host |
| `shop_tab.gd` | Kairo's Prompt Shop UI (uses `DialogueManager` + `InventoryManager`) | `helpers/shop_upgrade_recycler_helper.gd` (UPGRADE Mk I–III page + RECYCLE 5-for-1 tray) |
| `agent_tab.gd` | Agent Profile, Look, Case File, and sub-page host | `helpers/agent_loadout_controller.gd` (Loadout slots, Super Combo hints, presets, slot picker)<br>`helpers/agent_stats_controller.gd` (Stats draft allocation, live combat preview, Elements guide) |
| `top_nav_bar.gd` / `bottom_dock.gd` | Persistent shell navigation bars |
| `theme_drawer.gd` / `theme_kit.gd` / `pulse_ui_kit.gd` / `pulse_pixel_icons.gd` / `sheet_kit.gd` / `type_scale.gd` | Theme workbench & shared UI styling kits (`pulse_ui_kit.gd`: Warm Dusk segmented tabs, filter pills, tactile primary CTAs; `pulse_pixel_icons.gd`: procedural 16×16 pixel icons for shell chrome) |
| `ui_bg.gd` / `ui_floor.gd` / `ui_fx.gd` | Animated shell background, floor, and UI micro-FX |
| `deep_scan_overlay.gd` / `enemy_library.gd` / `tile_guide_overlay.gd` / `ability_demo_panel.gd` / `chip_pick_grid.gd` / `loading_overlay.gd` | Feature overlays & pickers |
| `components/*.gd` | Small single-purpose reusable cards/rows/buttons (`token_guide_modal.gd`, `story_roadmap_view.gd`, `net_world_overlay_2d.gd`, `net_minimap.gd`, `net_newsboard_modal.gd`, `net_crystal_shrine_modal.gd`, `net_cafe_modal.gd`, `net_mod_forge_modal.gd`, `agent_mods_panel.gd`, `pixelpop_arcade_modal.gd`, `quest_log_panel.gd`, `agent_shop_item_card.gd`, `grid_tile_preview.gd`, `modal_sector_card.gd`, `net_node_btn.gd`, `grid_enemy_card.gd`, `battle_chip_pick_card.gd`, `net_links_layer.gd`, `desk_todo_row.gd`, `desk_theme_card.gd`, `agent_loadout_preset_card.gd`, `net_map_backdrop.gd`, `battle_cam_axis_row.gd`, `agent_stat_card.gd`, `prompt_chip_card.gd`, `agent_loadout_slot_btn.gd`, `modal_roster_button.gd`, `grid_loadout_mini_card.gd`, `story_scrap_item.gd`, `grid_chapter_btn.gd`, `grid_sandbox_option_row.gd`, `grid_tile_card.gd`, `grid_subchapter_btn.gd`, `desk_chat_bubble.gd`, `modal_staging_chip_badge.gd`, `agent_picker_row.gd`, `modal_choice_pill.gd`, `desk_quick_chip.gd`, `agent_case_scrap_card.gd`, `grid_coop_boss_card.gd`) |

---

## 5. Character, Onboarding, Intro, Story & Misc

| Folder | Scripts & Ownership |
|---|---|
| `character/` | `character_portrait.gd` (reusable portrait + talk/blink), `character_model.gd` (reusable model + idle), `character_creation.gd` (agent selection/rename), `agent_specialty_demo.gd` |
| `onboarding/` | `character_creator.gd` (tech-womb onboarding & agent select), `prologue_env_fx.gd` |
| `intro/` | `intro.gd` (opening cutscene flow), `intro_3d_stage.gd` (3D intro stage) |
| `story/` | `story_dialogue.gd` (story cutscene overlay player; reads lines from `DialogueManager`) |
| `quests/` | `quest_db.gd` (quest definitions), `quest_dialogue_db.gd` (quest dialogue data) |
| `sector/` | `sector_nav_controller.gd` (sector navigation overlay) |
| `case_file/` | `case_file_controller.gd` (story scraps & case file viewer) |
| `encounter/` | `encounter_alert_controller.gd` (virus encounter alert modal) |
| `settings/` | `settings_controller.gd` (audio, battery saver, graphics tier, themes, reset) |
| `data/` | `agent_profile.gd`, `data_registry.gd` |

---

## 6. Future Refactor Candidates (When Next Touched)

If you make substantial edits to any of these, split them using Pattern A or B:
- `battle/arena_25d.gd` (`~5,000` lines — `arena_grid_tiles.gd` extracted) → next clean seams: enemy AI state machines (`arena_enemy_ai.gd`), prompt execution (`arena_prompt_executor.gd`).
- `ui/tensor_grid_hub.gd` & `ui/agent_tab.gd` *(split completed 2026-12-27 into `ui/helpers/*.gd`)*.
