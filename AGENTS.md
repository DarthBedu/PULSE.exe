# Agent Guidelines: PULSE Project

## Critical Directive: Engine & Stack Mandate
- **WE ARE USING GODOT AND NO MORE KOTLIN.**
- The Godot 4 engine project located in `godot/` is the active and sole application/game frontend.
- **Do not write Kotlin.** The Android Kotlin implementation in `android/` is retired and deprecated.
- All game mechanics, cyber-PET features, tactile combat (Tensor Grid), dialogue, and mobile UI must be developed in Godot using GDScript.
- Packaging for Android is executed through Godot's export pipeline (`pulse_tensorgrid.apk`), not Gradle/Kotlin.
- When continuing or starting any task, consult `office/PLAN-GODOT.md` and `godot/`.

## Character Architecture Mandate (2026-11-26)
- **Predefined Characters Only — No Modular Customization.**
- Playable agents are predefined character packs registered in `godot/scripts/core/agent_roster.gd` (`godot/assets/sprites/characters/<id>/` with matching `portrait.png`, `model.png`, and `battle.png`). Players can still rename their chosen agent.
- Do not expand or maintain `AgentLookCompositor`, `HeroBattleCache`, `parts.json`, or layered hair/outfit/colour-mask builders.

## Combat & Animation Mandate (2026-11-28)
- **Agent Ultimates Must Apply Impact Frames.**
- Whenever any agent uses their Ultimate attack (such as Irene's Gunblazed, Sera's Checkmate, Rook's Bulwark Sweep, or any playable/future agent ultimate), an **impact frame** must be applied on impact.
- An impact frame triggers extreme visual contrast (stark color inversion / anime silhouette negative flash with radial kinetic rays, screen shake, and micro hit-stop freeze) to deliver maximum tactile punch, kinetic weight, and visceral feedback.

## Reusable Character Visuals Mandate (2026-11-29)
- **Always Use `CharacterManager`, `CharacterPortrait`, and `CharacterModel` for Character Visuals.**
- Never hardcode character sprite paths (e.g. `res://assets/sprites/characters/iris/portrait_talk.png`) or rebuild ad-hoc `TextureRect` + blink/talk timer loops in feature scripts.
- Use the `CharacterManager` autoload (`godot/scripts/core/character_manager.gd`) and reusable scenes (`res://scenes/character/character_portrait.tscn`, `res://scenes/character/character_model.tscn`) to create, switch, animate talking/blinking/expressions, and query character textures/accents (`CharacterManager.create_iris_portrait(...)`, `CharacterManager.create_agent_portrait(...)`, `CharacterManager.create_model(...)`, `portrait.set_iris(...)`, `portrait.set_active_agent(...)`, `portrait.talk(...)`, `CharacterManager.iris_speak(...)`).

## Modular Script Architecture Mandate (2026-12-11)
- **One Responsibility Per Script**: Never bundle movement, NPC/landmark dialogue text, interaction logic, one-time tutorials/events, and room layout into a single script.
- **Net Overworld Separation (`godot/scripts/net/`)**:
  - **Movement & Camera**: `net_player_controller.gd`, `net_npc_wanderer.gd`.
  - **NPC & Landmark Dialogues**: `net_dialogue_db.gd` (ambient chatter & landmark dialogue data; story cutscenes stay in `DialogueManager`).
  - **Interactions & Rewards**: `net_interaction_handler.gd` (shop, task handler, Mystery Data, Net → Tensor Grid battles, landmark actions).
  - **One-Time Story / Tour Events**: dedicated event scripts (`net_iris_guide.gd`, future `net/events/*.gd`) instantiated *only* while their completion flag is false — never spawned again once done.
  - **Zone Scripts (`net/zones/*.gd`)**: pure room layout only (floor theme, bounds, walkways, props, landmarks, NPC spawn coordinates).

## Net Overworld Art Direction Mandate (2026-12-23)
- **Follow `.agents/rules/net-art-rules.md` Strictly (Warm Dusk Tokyo Palette & Uncompressed Native `2:1` Pipeline).**
- No monotone dark-navy + cyan/magenta AI cyberpunk wash and no blinding primary-color wash. Net 2.0 Home Base uses the **Warm Dusk Tokyo** 32-color palette with distinct calm district floor surfaces (`value 32–48%`, `saturation <= 25%`: Dusk Stone Plaza, Terracotta Market Street, Walnut-Cedar 2F Terrace, Transit Slate-Indigo, Charcoal Slate B1).
- Floor tiles must be crisp **`48×48`** weathered pixel art (`godot/tools/build_net_tiles.py`, `filter_nearest`, zero smooth high-res AI textures). Overworld characters must be **`64×64`** right-facing (`+X`) sprites in `godot/assets/sprites/net/ow_chars/` (`godot/tools/build_overworld_sprites.py`, `y = 62` baseline, `1 px` `#1B1E36` outlines).
- Buildings must be **uncompressed `160×160` native `2:1` (`26.565°`) PixelLab sprites** produced via `blockout (godot/tools/make_building_blockouts.py) → create_image_pro → alpha-clean/measure (godot/tools/measure_net_buildings.py) → NetBuildingDefs.SPECS ("scale_mode": "footprint")`, rendered flush via `NetMeshBuilder.create_iso_v_mesh()` with `#1B1E36` outlines, **zero affine compression/warping**, and **zero floating stone pedestals**.

## Godot Headless Verification & Safe Edit Mandate
- **Always use `godot/tools/verify_godot.ps1`** (`-Mode script`, `-Mode check`, or `-Mode import` only when assets change) instead of raw `Godot --headless --import --quit | Select-String ...`, which can hang or false-fail on benign `EditorSettings` shutdown noise.
- **No Stale Parallel Godot Tasks**: Cancel any running Godot background task before starting a new one.
- **Unique Multi-Line Edit Anchors**: Include enough surrounding context in `edit_file` targets on large scripts (`arena_25d.gd`, `battle_hud.gd`, `net_tab.gd`) so edits match strictly 1 site.

