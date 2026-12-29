# Plan: PULSE Cyber-PET in Godot 4 Engine

Written: 2026-11-21. Updated: 2026-12-29.
Status: Sprints 1 – 14+ Complete; v1.68 (Build 69) — Ch 2.1–2.5, P0/P1/P2 UI/UX/Audio Polish & G0–G2 Gameplay Overhaul Shipped (APK + Drive OTA). Ch 2.6–2.10 Parked. Target: Samsung Galaxy S24+ & Desktop.

---

## 1. Executive Summary & Architecture

PULSE is an offline-first AI personal assistant and Mega Man Battle Network-style PET game (Tensor Grid).
While the existing web frontend (`pulse.html` + `tensorgrid.html`) runs inside an Android WebView, migrating the frontend to **Godot 4.3+** elevates the experience to a native 60/120 FPS retro handheld console (GBA / Nintendo DS feel) with zero touch latency, native audio mixing, and rich particle effects.

### Architecture: Decoupled Client-Server

- **Godot 4 Frontend (`godot/`)**:
  - Main PET Shell: Dual-screen layout (Top: Avatar/Battle; Bottom: Chat/Controls).
  - Tensor Grid 3×6 combat arena (panels, buster, charge shot, chip selection, enemy AI).
  - Cyber-Avatar engine (blinking, streaming lip-sync, emotion states).
  - Native AudioServer chiptunes & sound effects.
  - Storage: `user://battlenet_save_v3.json` (`battlenet.save.v3` schema).
- **Local Background Daemon (`http://127.0.0.1:5100`)**:
  - Android Kotlin service (`PhoneBridge.kt`, `PhoneChat.kt`, `PhoneMemory.kt`) or PC `bridge.py`.
  - Runs local Qwen-1.7B Q4_0 on llama.cpp.
  - Manages SQLite memory, notes, day log, and Android `AlarmManager` exact reminders.

---

## 2. Sprint Roadmap & Current Progress

| Sprint | Focus Area | Status | Deliverables |
| :--- | :--- | :--- | :--- |
| **Sprint 1** | **Combat Core** | **DONE** (2026-11-21) | GridPanel state machine (Normal, Cracked, Broken, Area Grab); Pulse Shot & piercing Charge Shot; 8s Compute Gauge & Chip Selection overlay. |
| **Sprint 2** | **Viruses & Boss** | **DONE** (2026-11-21) | Mettaur, Canodumb, Blotch, and LACUNA boss encounters; wave progression; victory fanfare banner & emergency jack-out. |
| **Sprint 3** | **Avatar & Chat** | **DONE** (2026-11-21) | Interactive in-chat To-Do cards (`todo_card.tscn`) with one-tap completion (+10 Tk); quick chips (`📋 My List`, `⚡ Brief Me`); retro typewriter text with vocal chirps; smart offline PET dialogue fallback. |
| **Sprint 4** | **Juice & Audio** | **DONE** (2026-11-21) | Native `SoundManager` with 8 retro 8-bit PCM SFX; screen shake trauma system; hit-stop freeze frames on impact; Chip Store overlay (`shop_overlay.tscn`). |
| **Sprint 5** | **Mobile Packaging & Field Debugging** | **DONE** (2026-11-21) | Godot 4.7.2 Android export templates; arm64-v8a signed APK (`pulse_tensorgrid.apk`); live deployment on Samsung Galaxy S24+ (`SM-S926B`); remote Tailscale wireless ADB (`100.79.146.127:5555`); on-screen Mobile Cyber Debug Terminal (`debug_overlay.tscn`). |
| **Sprint 6** | **Controls, Story & Deck Customization** | **DONE** (2026-11-21) | Dual-thumb Virtual D-Pad on phone screen; touch-to-move panel navigation; 30-card Folder Deck Builder (`folder_overlay.tscn`); Story Dialogue Cutscenes (Chapters 1–3, `story_dialogue.tscn`); Permanent Upgrades (HP Memory, Buster Power); new viruses: Trojan.EXE and Boss MOTHBALL. |
| **Sprint 7** | **Full Story Arc, Lore Scraps & Boss Finale** | **DONE** (2026-11-22) | Full 6-Chapter Story Arc (Ch 1–6 from `bn_story.js`); Case File System with 24 decryptable Memory Scraps (`case_file_overlay.tscn`); Boss NIGHTJAR (stealth cloak & dive attacks) and Final Boss UNDONE (400 HP screen-wide titan with seismic trauma); Avatar micro-animations (breathing, blinking, lip-sync flaps, satisfied nod); zero-error signed APK deployment & wireless Tailscale ADB to Samsung Galaxy S24+. |
| **Sprint 8** | **Busting Rank, Combos, Sector Map & PET Life** | **DONE** (2026-11-22) | Battle Network Buster Rank System (Ranks 1–10 & RANK S, time/damage/moves grading, token multipliers & drop rates); Tactical Prompt Combo Engine (Strike, Guard, Patch, Disrupt, Boost with live floating combat toasts & stun); Cyberspace Sector Navigator (`sector_nav.tscn`); PET Life & Mood simulation with interactive tapping, mood glow, and real-time status telemetry (`SYNC`, `CORE`, `PWR`). |
| **Sprint 9** | **UI & UX Graphics Polish** | **DONE** (2026-11-22) | Authentic Battle Network textured isometric panels (`bn_assets.png`), dynamic wave arena backdrops (`bn_arena.jpg`, `bn_arena_lacuna_singularity.png`, `bn_arena_lacuna_overrun.png`), pixel art chip cards, cyber chat bubbles, real-time Buster & Chip tactile feedback, verified Samsung S24+ mobile deployment. |
| **Sprint 10** | **Program Advances (P.A.) Engine & Final Polish** | **DONE** (2026-11-22) | Signature Battle Network secret chip combinations (Giga Cannon, Life Sword, Hyper Spread, Body Guard), dramatic fusion audio & banners, in-game P.A. Memo reference modal, verified Samsung S24+ mobile deployment. |
| **Sprint 11** | **PET Leveling, In-PET Cyber Alerts & System Settings** | **DONE** (2026-11-22) | PET Level & EXP progression ($EXP = 100 \times L^{1.25}$, +5 Max HP, full heal, -0.15s Compute cooldown); in-PET proactive Cyber Alerts ("PORT IN!" breach popups); System Settings modal (Audio sliders, Battery Saver, 4 PET shell theme palettes: Cyan Cyber, Crimson Blaze, Undernet Void, Solar Gold); verified on Samsung Galaxy S24+. |
| **Sprint 12** | **"Port In" Cyber-Transition & Pre-Battle Staging Engine** | **DONE** (2026-11-22) | Canonical terminology harmonization (eliminated legacy "Jack In"); Pre-Port In "READY" Staging modal (`ready_staging_modal.tscn`) with opening hand & combo detection; `PortInOverlay` cyber warp & scanline curtain transition; Fighter digital beam down materialization/dematerialization; In-Chat intrusion alert cards (`port_in_chat_card.tscn`); Contextual Port-Out welcome-back debriefs in ChatConsole; full desktop & mobile simulation verified. |
| **Sprint 13** | **Onboarding & Core PET Fixes** | **DONE** (2026-11-22) | Terminal BIOS Boot Splash (`boot_splash.tscn`), Cyberspace Emergence Cutscene, Character Onboarding (`character_creator.tscn`) & calibration wizard; Battle Process Isolation in Main (fixed background running); resilient Qwen LLM autodetection (direct port 11434 probe with offline simulation fallback); Switch Agent button in Settings. *(2026-11-26 pivot: retired modular paper-doll customization in favor of unified Predefined Character packs via `AgentRoster`.)* |
| **Sprint 14** | **Daily Calibration, Hazard Tiles & Local Daemon Bridge** | **DONE** (2026-12-27) | Daily rotating virus nodes (`MAGMA`/`TOXIC`/`CRYO`) with live rotation/claimed button labels & hazard tiles (Poison, Lava, Ice panels via `GridPatrolModes` + `ArenaGridTiles`); fixed `PulseBridge` `/todo` & `/remind` sync endpoints/timestamps with instant offline fallback. |

---

## 4. Sprint 6: Controls, Story Engine & Deck Customization Details

- **Dual-Thumb Mobile Controls & Grid Touch**:
  - Retro cyber D-Pad (▲ ▼ ◀ ▶) on lower-left of screen.
  - Large tactile Buster (tap=pulse shot, hold=charge shot) and Use Chip buttons on lower-right.
  - Arena touch input: Tapping any player panel automatically routes the fighter toward it (`step_towards`).
- **Permanent Upgrades in Net Chip Store (`shop_controller.gd`)**:
  - `HP Memory`: +20 Max HP permanently.
  - `Buster Power`: +2 Buster Shot DMG and +10 Charge Shot DMG.
  - `Sub-Tank`: Full HP restoration.
  - Saved to `battlenet.save.v3`.
- **Folder 30-Deck Builder (`folder_controller.gd` & `.tscn`)**:
  - 30-card Folder inspection, un-equipping to Pack, equipping from Pack.
  - Auto-optimize deck preset button.
- **Story Dialogue Engine (`story_dialogue.gd` & `.tscn`)**:
  - Canonical Chapters 1, 2, and 3 from `bn_story.js`.
  - Facial emotion atlas cropping (`happy`, `sad`, `smug`, `surprised`, `neutral`, `lacuna`).
  - Typewriter animation with SoundManager vocal audio chirps.
- **Virus Roster Expansion & 5-Wave Encounter**:
  - `Trojan.EXE`: Disguise shield absorbs the first hit; lane laser blast.
  - `Boss MOTHBALL`: Vertical flutter, corrosive panel-cracking powder spores, cocoon healing shield.
  - 5-wave progression culminating in Boss LACUNA.

---

## 5. Sprint 7: Full Story Canon, 24 Scraps Case File & Boss Finale Details

- **Complete 6-Chapter Canonical Story Arc (`story_dialogue.gd` & `.tscn`)**:
  - Encodes the full narrative progression from `bn_story.js`:
    - **Chapter 1: The Emergence & Guided Calibration** (Facing Trojan.EXE).
    - **Chapter 2: First Infection** (Facing Boss MOTHBALL).
    - **Chapter 3: The Void Singularity** (First contact with Boss LACUNA).
    - **Chapter 4: Night Shift** (Discovering the forgotten drawer PET & facing Boss NIGHTJAR).
    - **Chapter 5: The Undernet Descent** (Tracing Lacuna's memory leaks and origin).
    - **Chapter 6: The Deep Core Finale** (The ultimate showdown against Boss UNDONE, concluding with marking Day-One reminder "Check in on your PULSE" as DONE!).
- **Case File & Lore Scraps Decryption (`case_file_controller.gd` & `case_file_overlay.tscn`)**:
  - Accessible via the **📂** button in the header.
  - Tracks all 24 canonical memory scraps from `bn_story.js` (including *First Awakening*, *The Corrupted Backup*, *Drawer in the Attic*, *Underflow Artifact*, *Day One Promise*, and *Lacuna's Signature*).
  - Unlocked scraps show decrypted text, chapter origin, date, and IRIS's contextual analysis. Encrypted scraps show progress counter (e.g. `1/24 UNLOCKED`).
- **Complete Boss Suite Expansion**:
  - **Boss NIGHTJAR (`nightjar.gd` & `nightjar.tscn`)**:
    - Chapter 4 Boss (250 HP).
    - Cloaking stealth field (0 DMG taken while cloaked, unless pierced by charged shots).
    - High-speed talon dive attack across player rows.
  - **Final Boss UNDONE (`undone.gd` & `undone.tscn`)**:
    - Chapter 6 Final Boss (400 HP).
    - Massive multi-panel presence covering enemy back column and center rows.
    - Seismic earthquake attack triggering screen-wide trauma shake and cracked floor panels.
    - Deep core beam cannon and void spike traps.
- **Enhanced Avatar Micro-Animations (`avatar_controller.gd`)**:
  - Idle breathing cycle using subtle sinusoidal scaling and rotation.
  - Procedural eye blinking with random interval timer.
  - Dynamic mouth flap animations during dialogue playback.
  - Satisfied nod tween upon concluding dialogue lines.
- **6-Wave Escalation**:
  - Wave 1: Guided Calibration (Trojan.EXE)
  - Wave 2: Crossfire (Mettaur + Canodumb)
  - Wave 3: Chapter 2 Boss MOTHBALL
  - Wave 4: Chapter 3 Boss LACUNA
  - Wave 5: Chapter 4 Boss NIGHTJAR
  - Wave 6: Chapter 6 Final Boss UNDONE

---

## 6. Sprint 8: Buster Rank Grading, Tactical Combos, Sector Navigator & PET Life Details

- **Battle Network Buster Rank & Evaluation System (`victory_banner.gd` & `encounter_manager.gd`)**:
  - Dynamically calculates combat grade at wave clear:
    - **Time**: `< 12.0s` (+4 pts), `< 20.0s` (+3 pts), `< 35.0s` (+2 pts), $\ge 35.0s$ (+1 pt).
    - **Damage Taken**: `0 DMG` (+4 pts, FLAWLESS!), `1–25 DMG` (+2 pts), `26–60 DMG` (+1 pt), $> 60 DMG$ (0 pts).
    - **Moves**: $\le 8$ moves (+2 pts), $9–15$ moves (+1 pt), $> 15$ moves (0 pts).
  - Grades: **RANK S** ($\ge 9$ pts, gold pulsing badge, 2.0x tokens, guaranteed rare chip), **RANK 9**, **RANK 7**, **RANK 5**, **RANK 2**.
  - Persists best rank per wave in `Global.wave_records`.
- **Tactical Prompt Combo Engine (`fighter.gd` & `main_controller.gd`)**:
  - Official Phase 2 prompt tags (`Strike`, `Guard`, `Patch`, `Disrupt`, `Boost`).
  - `Boost > Any`: +50% power to next attack or heal.
  - `Disrupt > Strike`: +30% damage and stuns all active enemies for 1.5s.
  - `Guard > Patch`: +25% bonus healing.
  - `Tag Mix`: Grants an immediate +2.0s Compute Gauge boost.
  - Live floating combat toast banner: `⚡ COMBO: DISRUPT > STRIKE (+30% DMG & STUN!)`.
- **Cyberspace Sector Navigator (`sector_nav.tscn` / `sector_nav_controller.gd`)**:
  - Accessible via **🌐** in header.
  - 5 Cyberspace Sectors: Task Sector, Body Sector, Memory Sector, Undernet Sector, Deep Core.
  - Displays Sector Clear status, best Buster Rank achieved, and 1-tap `JACK IN ⚡` jump button.
- **PET Life & Mood Simulation (`avatar_controller.gd`)**:
  - Interactive avatar tapping: plays hop tween, confirm chime, boosts Sync rate (+1.5%), sets mood to happy, and outputs cheerful voice line in chat.
  - Dynamic Mood Aura around portrait frame: Gold (happy), Cyan (neutral), Red (alert), Blue (sad), Magenta (smug).
  - Status Strip telemetry: `SYNC: 98.4%` | `MOOD: CALM` | `CORE: 36.5°C` | `PWR: 98%`.

---

## 3. Sprint 5: Mobile Packaging & Remote Field Debugging Details

- **Export Presets & Signing**:
  - Configured `export_presets.cfg` with target package `com.pulse.tensorgrid` (arm64-v8a).
  - Signed with local debug keystore and validated via Android SDK `apksigner.bat`.
  - Configured `import_etc2_astc = true` in `project.godot` for mobile GPU texture compression.
- **On-Screen Mobile Cyber Debug Terminal (`debug_overlay.gd` & `.tscn`)**:
  - Accessible directly on the phone via the top-right `[ ⚙️ DBG ]` button.
  - Live performance telemetry: Real-time FPS monitor and static/dynamic VRAM/RAM allocation tracker.
  - Cheat commands: `+500 🪙 Tokens`, `💚 Restore Full HP`, `🛡️ Godmode Toggle`.
  - Fast encounter warping: Instant 1-tap jump to Wave 1 (Calibrate), Wave 2 (Crossfire), Wave 3 (Ghost), or Wave 4 (Boss LACUNA).
  - In-game scrolling logcat window capturing all `print()` and warning logs.
  - `📋 Copy Log` button that exports the entire session log directly into the Android clipboard (`DisplayServer.clipboard_set()`) for instant sharing or debugging when outside.
- **Remote Wireless ADB over Tailscale**:
  - Configured persistent wireless debugging via Tailscale VPN at `100.79.146.127:5555` alongside local Wi-Fi (`192.168.100.115:5555`).
  - Enables zero-cable over-the-air code pushes and remote logcat monitoring even when testing outdoors over 5G/LTE data.

---

## 3. Sprint 1 & Sprint 2 Implementation Details (`godot/`)

- **`godot/scripts/battle/panel.gd`**: Full panel lifecycle. Handles stepping on/off, cracking, breaking into void holes (with 7s auto-restore), and Area Grab column conversion.
- **`godot/scripts/battle/fighter.gd`**: CharacterBody2D player controller. Rapid 10-dmg Pulse Shot on tap; holding charges over 1.3s with amber $\rightarrow$ purple cyber aura, releasing a 50-dmg piercing Charge Shot. Active chip consumption (`pop_front`) and signal dispatching.
- **`godot/scripts/battle/projectile.gd`**: Manages projectile speed, scaling, and piercing logic for charged attacks.
- **`godot/scripts/battle/chip_selection.gd` & `.tscn`**: Real-time 8s Compute Bar pauses battle action upon activation, draws 5 cards from deck, supports queueing 3 compatible chips (`Cannon`, `Holo-Blade`, `Spread Gun`, `Area Grab`, `Sys-Heal 50`), and transmits to active fighter slots.
- **`godot/scripts/battle/enemy_base.gd`**: CharacterBody2D enemy base with guard states, invulnerability frames, and damage processing.
- **`godot/scripts/battle/enemies/`**:
  - `mettaur.gd` & `.tscn`: Guard helmet pose, hopping, and ground shockwave telegraph.
  - `canodumb.gd` & `.tscn`: Rear turret tracking player row with telegraph laser blast.
  - `blotch.gd` & `.tscn`: Phantom virus fading into stealth (opacity 0.15), melee ambush, and retreat.
  - `lacuna.gd` & `.tscn`: 300 HP void singularity boss with void beam and singularity gravity pull; triggers story retreat at 50% HP ($\le 150$ HP) awarding 150 Tokens.
- **`godot/scripts/battle/encounter_manager.gd`**: Multi-wave encounter state machine driving Waves 0–3 with wave-clear guards and replay support.
- **`godot/scripts/battle/victory_banner.gd` & `.tscn`**: Cyber victory fanfare overlay showing sector clear, token earnings, chip rewards, next wave progression, and emergency jack-out recovery.
- **`godot/scripts/chat/todo_card.gd` & `.tscn`**: Interactive in-chat To-Do cards with one-tap completion checkbox, strike-through styling, and +10 Token reward.
- **`godot/scripts/core/main_controller.gd`**: Coordinates header HUD (HP bar, Tokens), mode switching (`💬 Talk` $\leftrightarrow$ `⚔️ Battle`), Compute charging, encounter wave advancement, and victory/defeat overlays.

---

## 7. Sprint 11: PET Leveling, Cyber Alerts & Theme Palettes Details

- **PET Level & EXP Engine (`global.gd`, `save_manager.gd`, `victory_banner.gd`)**:
  - EXP required per level: $EXP_{required} = 100 \times Level^{1.25}$.
  - Victory banner awards combat EXP scaled by wave and Buster Rank multiplier (Rank S = 2.0x, Rank 9 = 1.5x, Rank 7 = 1.2x, Rank 5 = 1.0x, Rank 2 = 0.8x).
  - Level-up perks: +5 permanent Max HP, full HP restoration, and -0.15s Compute gauge cooldown.
  - Header HUD dynamically displays `LevelLabel` ("Lv.1") and mini `ExpBar` next to `HpText`.
- **In-PET Proactive Cyber Alerts (`encounter_alert.tscn` / `encounter_alert_controller.gd`)**:
  - Non-intrusive cyber breach notification card appearing in Talk mode: `⚠️ CYBER BREACH DETECTED!` with `[ LATER ]` and `[ ⚡ JACK IN (PORT IN!) ]`.
  - Tapping Jack In smoothly warps into Battle Arena and triggers the breach wave.
  - Periodic background timer (120–240s) runs while conversing in Talk mode when encounters are enabled.
- **System Settings Modal & PET Shell Theme Palettes (`settings_modal.tscn` / `settings_controller.gd`)**:
  - Accessible via `⚙️` in the top header.
  - Sound effects toggle, Master volume slider (0.0 to 1.0), and typewriter voice chirps toggle.
  - In-PET Cyber Breach Alerts toggle, Low CPU Battery Saver toggle (`OS.low_processor_usage_mode`).
  - 4 selectable PET Shell Accent Palettes:
    - 🌐 **Cyan Cyber** (`#33d6ff`, default LAN/IRIS)
    - 🔴 **Crimson Blaze** (`#ff4757`, Chaud/Protoman)
    - 🟣 **Undernet Void** (`#a55eea`, Bass.EXE)
    - 🟡 **Solar Gold** (`#ffd32a`, S-Rank)
  - Theme choices persist in `user://battlenet_save_v3.json` and immediately re-tint UI borders, glow accents, and button frames.

---

## 8. Sprint 12: Daily Calibration, Hazard Tiles & Local Daemon Bridge

- **Daily Rotating Virus Calibration (`btnDaily` / `btnDailyHard` from `tensorgrid.html`)**:
  - Seeded daily virus waves rotating based on local calendar day (`Time.get_date_string_from_system()`).
  - Hard Mode modifier: Enemies move 30% faster with +20% HP and altered firing cadence.
  - Daily completion badge & guaranteed rare chip drops.
- **Hazard Grid Panels (`panel.gd`)**:
  - **Poison Panel**: Ticking damage (5 DMG/s) while standing on it.
  - **Lava Panel**: Consumes 20 HP instantly when stepped on, clearing the lava back to Normal.
  - **Ice Panel**: Sliding mechanics across the entire row when entering the tile.
- **Local Daemon & Android Native Bridge Integration (`http://127.0.0.1:5100`)**:
  - Connect `pulse_bridge.gd` with local Qwen-1.7B daemon running on-device or desktop.
  - Stream AI response tokens into retro chat bubbles with synchronized mouth flaps.
  - Android SQLite sync for notes, day log, and alarms/reminders.

---

## 8. Sprint 14: 2D Pixel + 3D Hybrid UI Overhaul (Holo Chamber & Character Genesis)

- **3D Hologram Genesis Chamber (`holo_chamber_3d.tscn` / `holo_chamber_3d.gd`)**:
  - Live hardware-accelerated 3D viewport embedded in 2D UI via `SubViewportContainer` + `SubViewport` (480x280).
  - 3D Hexagonal / Circular Pedestal (`CylinderMesh` with cyber metallic / emissive neon rim).
  - 3D Rotating Data Rings (`InnerRing` and `OuterRing` using `TorusMesh` with wireframe emissive shaders).
  - 3D Rising Cyber Particles (`CPUParticles3D` emitting 28 ascending glowing sparks).
  - 3D Dynamic Lighting (`FloorLight` uplight + `RimLight` silhouette light synchronized to player's chosen palette).
  - 2D Pixel Paper-Doll composited on `Sprite3D` (`TEXTURE_FILTER_NEAREST`, `BILLBOARD_FIXED_Y`, zero blur, layered render priorities).
  - Interactive turntable: smooth touch/drag to orbit pedestal in true 3D perspective.
- **Neural Genesis Redesign (`character_creator.tscn` / `character_creator.gd`)**:
  - Replaced flat form layout with cyber stasis pod frame (`HoloFrame`), live status tags (`SYNC: 100%`), and orbit hints.
  - Real-time accent color synchronization with 3D chamber floor and rim lights.
  - `trigger_genesis_flare()` animation beaming light pillars and energy bursts on link establishment.

---

## 9. Hardware & Resource Budget (Target: Samsung Galaxy S24+)

- **Inference RAM**: ~1.2 GB (Qwen-1.7B Q4_0 in background daemon).
- **Front-End RAM**: ~80–120 MB (Godot 4 Mobile / GL Compatibility).
- **Frame Rate**: Solid 60 / 120 FPS adaptive refresh.
- **Power Efficiency**: `OS.low_processor_usage_mode = true` when idling in Talk mode.
- **Save Compatibility**: Full backward/forward compatibility with `battlenet.save.v3`.

---

## 10. Combat Architecture: Dynamic Arena Grid Topologies & Operator Debug Engine

### Dynamic Cyberspace Topologies (Multi-Tile Arenas)
While standard Mega Man Battle Network / Star Force combat operates on a 3×6 field, certain high-threat cyberspace sectors and raid bosses dynamically expand the grid topology to alter tactical combat:

| Topology | Dimensions | Player Area | Enemy Area | Total Panels | Encounter Tier / Purpose |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Standard Grid** | 3 Lanes × 6 Rows | 3 × 3 (Rows 0–2) | 3 × 3 (Rows 3–5) | 18 Panels | Standard sector patrols, tutorial calibration, tight parry rhythm. |
| **Wide Sector** | 5 Lanes × 6 Rows | 5 × 3 (Rows 0–2) | 5 × 3 (Rows 3–5) | 30 Panels | Boss encounters (Overlord, Mothball) & virus swarms. Provides 5 lateral lanes to dodge wide 3-panel sweeping lasers and corrosive powder spores. |
| **Deep Pipeline** | 3 Lanes × 8 Rows | 3 × 4 (Rows 0–3) | 3 × 4 (Rows 4–7) | 24 Panels | Undernet speed corridors, Trojan dash rush, long-range sniper threats. 4-row player depth allows forward charges and defensive retreats. |
| **Overdrive Colosseum** | 5 Lanes × 8 Rows | 5 × 4 (Rows 0–3) | 5 × 4 (Rows 4–7) | 40 Panels | Raid-tier climax battles (Boss LACUNA Singularity, Final Boss UNDONE). Grand arena managing multi-adds, void fractures, and bullet hell telegraphs. |

### Adaptive 3D Camera Framing
- To prevent letterboxing or perspective distortion across different topologies, `TensorArena25D` calculates an automatic framing projection:
  - **Lanes > 3**: Expands horizontal FOV ($62^\circ \to 69^\circ$) and pulls back distance ($8.5\text{m} \to 9.4\text{m}$) so outer lanes 0 and 4 remain fully visible within portrait bounds.
  - **Rows > 6**: Scales camera distance ($8.5\text{m} \to 10.6\text{m}$) and shifts target forward ($Z=2.03 \to 2.83$), keeping Row 0 flush at screen bottom ($Y=0.97$) and back Row 7 clear at upper horizon ($Y=0.25$).
  - **Dynamic Raycasting**: `screen_to_grid()` automatically maps screen touch coordinates using `(lanes - 1) / 2.0` and `(rows - 1) / 2.0` center offsets.

### In-Combat Operator Debug Engine (`BattleHUD`)
- **Activation**: Accessed via the `[ ⚡ DBG ]` button in the combat TopBar.
- **Instant Controls**:
  - **🔄 Reset**: Reloads the active battle configuration immediately.
  - **⚡ 100% Compute**: Instantly tops up compute gauge for immediate battle chip testing.
  - **❤️ Full Heal**: Restores Iris to maximum HP.
  - **💀 Kill**: Deals lethal damage to current enemy to test victory/drop fanfares.
  - **👾 Change Enemy**: 1-tap switching between Trojan, Overlord, Lacuna, Nightjar, Tank, Spike, Drone, and Worm.
  - **📐 Arena Tiles**: Live switching between 3×6 Standard, 5×6 Wide, 3×8 Deep, and 5×8 Overdrive topologies.

---

## 11. Research Findings & Game Feel / Retention Standards (2026-11-26)

Findings from the PULSE research pass (Game Feel & Juice + Challenge & Retention; Difficulty, Code Audit, and Playtest-Data studies pending):

### Game Feel & Juice Standards (Implemented in `arena_25d.gd`)
- **Parry Window + Perfect Core + Anti-Spam:**
  - Keeps the accessible `0.60s` standard parry window while adding a tighter **`0.18s` (180 ms) Perfect Parry core** (`PERFECT_PARRY_CORE_SEC`) awarding `+40%` Compute, `+43%` Charge, and `+60` Enemy Break.
  - **Anti-Spam Guard Rule:** Repeatedly mashing GUARD with no incoming telegraph extends recovery cooldown (`+0.45s` per consecutive miss, up to `+1.0s`).
- **Hit-Stop Rules (SFV-informed):**
  - Routine basic projectile shots (especially Irene's 4-burst Quickshot) trigger **0 ms hit-stop** so rapid gunfire stays silky-smooth.
  - Heavy Prompts, Counters, Reactions, System Breaks, and Criticals retain crisp medium/heavy impact freeze frames.
- **Portrait-Phone Trauma Shake (Squirrel Eiserloh model):**
  - Dialed down routine hit trauma (`0.025` for burst pellets, `0.06` for basic shots) so portrait mobile screens don't jitter; reserved punchy trauma (`0.22–0.75`) for Prompts, Parries, System Breaks, and Criticals.
- **Android Haptics (`_vibrate`):**
  - Enforces a `>= 50 ms` minimum gap between pulses (`HAPTIC_MIN_GAP_MS`) and explicit short durations + 3 amplitude tiers:
    - Routine hit: `15 ms @ 0.5`
    - Charge ready: **double-pulse** (`15 ms @ 0.7`, `65 ms` gap, `15 ms @ 0.7`)
    - Parry / Perfect Parry: `25 ms @ 1.0`
    - Player damaged: `50 ms @ 0.9`

### Challenge, Telemetry & Gentle Return Roadmap
- **4 Core Enemy Roles & Intent Clarity:** Build encounter variety by combining 4 readable enemy roles (Frontline Bruiser, Backline Buffer/Sniper, Armored Anchor, Disruptor/Trickster) with clear pre-action intent rather than inflating HP sponges.
- **3-Phase Boss Arcs (`~2–4 min` target):** Teach each new mechanic in a safe moment before combining them across 3 distinct phases.
- **Slay-the-Spire Prompt Telemetry (Implemented in `Global.prompt_telemetry` + `SaveManager`):** Logs per-Prompt `casts`, `wins`, and `losses` across battles to surface underpicked/dead Prompts and overpowered outliers.
- **Competence & Session Pacing:** Target ~5-minute satisfying sessions where players feel competent and rewarded for mastery.
- **Gentle Return (3-Days-On / 2-Days-Off Cycle):**
  - Streak pauses gracefully for up to 2 days off (no punishing streak resets).
  - At most one opt-in notification per day.
  - Pet never suffers or degrades while the player is away.
  - Diminishing returns on repetitive reward farming.




## 12. Co-op Raid Scaling, Anti-Abuse Farming & Chapter 10 MODS Architecture (2026-12-08)

- **Chapter Level Caps:**
  - Cap Agent level per released chapter (`Ch 1 = Lv 5`, `Ch 2 = Lv 10`, `Ch 3 = Lv 15`, `Ch 4 = Lv 20`, `Ch 5 = Lv 25`, `Ch 6+ = Lv 30`).
  - Overflow EXP earned at cap converts into bonus **Tokens** (`+1 Tk` per `10 EXP`) so playing at cap remains rewarding without infinite stat inflation.
- **Co-op Raid Level Sync & Role Identity:**
  - Story bosses use fixed target tiers (`Ch 1.5 = Lv 4`, `Ch 1.6 Gatekeeper = Lv 5`).
  - 2–4 player Co-op Raids sync higher-level players down to the Raid's target level while preserving their **stat point ratio**, **Agent class** (Irene/Sera/Rook), and **10-Prompt Loadout**.
- **Soft Diminishing Returns on Repeatable Farming:**
  - `PATROL // GATEKEEPER (FARM)` uses tiered daily yields:
    - **Runs 1–3/day:** `100%` EXP, Tokens, and Prompt drop.
    - **Runs 4–6/day:** `50%` Tokens, `25%` EXP, no Prompt drop.
    - **Runs 7+/day:** Practice / S-Rank hunting (`0` EXP/Tokens).
- **Chapter 10 Endgame MODS Roadmap (Pre-IRIS Boss Fight):**
  - **Horizontal Equipment Kits:** Boss-farmable, upgradeable **Mods** with trade-offs/triggers (e.g. Parry Ultimate charge, Armor Shred, Tile immunity) governed by a fixed **Memory/Slot Capacity Budget** so players cannot stack 4 maxed S-tier Mods.
  - **Marketplace & Economy Safeguards:** Raw boss drops are tradeable; **Bind-on-Upgrade** (or trade limit) prevents infinite flipping; **5–10% Token Marketplace tax** + **Mod Shards** (dismantled duplicates) act as currency/item sinks; **Boss Data Cores** provide bad-luck pity crafting; lower-tier Co-op Raids cap Mod bonuses; and live Marketplace inventory/currency must be **server-authoritative** when launched.
