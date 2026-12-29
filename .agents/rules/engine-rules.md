---
trigger: always_on
description: Architectural mandate to use Godot and forbid Kotlin
---

# Engine and Language Mandate
- **Engine**: Always use Godot 4 (`godot/`, GDScript) for all game, PET, and application frontend development.
- **Kotlin Deprecation**: Kotlin is strictly deprecated and forbidden. Do not write or maintain Kotlin code.
- **Mobile Builds**: Produce APKs via Godot export templates (`godot/build/`).
- **Ultimate Impact Frames**: When any agent uses their Ultimate attack (e.g. Gunblazed, Checkmate, Bulwark Sweep), an impact frame must be applied on impact (high-contrast inversion/flash, hit-stop, and trauma shake).
- **Reusable Character Visuals**: Always use `CharacterManager` (`godot/scripts/core/character_manager.gd`), `CharacterPortrait` (`res://scenes/character/character_portrait.tscn`), and `CharacterModel` (`res://scenes/character/character_model.tscn`) for character portraits, expressions, talking/blinking animations, and models; do not hardcode character sprite paths or duplicate portrait timer logic.
- **Modular Script Architecture**: One responsibility per script — separate movement (`net_player_controller.gd`, `net_npc_wanderer.gd`), NPC/landmark dialogue data (`net_dialogue_db.gd`), interactions & Net→Tensor Grid battles (`net_interaction_handler.gd`), one-time events (`net_iris_guide.gd`, `net/events/*.gd` — instantiated only while incomplete), and pure room layouts (`net/zones/*.gd`).

## Godot Headless Verification & Safe Edit Rules
- **Never run raw unbounded `Godot --headless --import --quit | Select-String ...`**: Raw `--import --quit` triggers Godot 4.7's benign C++ `EditorSettings not instantiated yet ("export/android/shutdown_adb_on_exit")` noise, can hang on Windows when script parse errors occur, and piping directly to `Select-String` returns exit code `1` on 0 matches.
- **Always use `godot/tools/verify_godot.ps1`** (enforces a hard timeout + auto-kill and filters real GDScript/scene errors):
  - Fast single-script compile check: `powershell -ExecutionPolicy Bypass -File "c:\Work\pulse\godot\tools\verify_godot.ps1" -Mode script -Script "res://scripts/..."`
  - Full runtime/autoload check (default): `powershell -ExecutionPolicy Bypass -File "c:\Work\pulse\godot\tools\verify_godot.ps1" -Mode check`
  - Asset re-import (ONLY when adding/changing PNG/WAV/binary assets): `powershell -ExecutionPolicy Bypass -File "c:\Work\pulse\godot\tools\verify_godot.ps1" -Mode import`
- **No Stale Parallel Godot Tasks**: Before launching a new Godot command, ensure no previous Godot background task is still running (cancel it via `manage_task` if needed).
- **Unique Multi-Line Edit Anchors**: When editing large scripts (`arena_25d.gd`, `battle_hud.gd`, `net_tab.gd`, `net_zone_base.gd`), include enough surrounding lines (enclosing function signature or unique adjacent statements) so `edit_file` matches strictly 1 site; always verify the returned replacement count matches expectation.
