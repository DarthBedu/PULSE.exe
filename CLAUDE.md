# PULSE Assistant Guidelines

## CRITICAL DIRECTIVE (2026-11-22)
**WE WILL BE USING GODOT AND NO MORE KOTLIN.**

- **Primary Engine**: Godot 4 (`godot/`). GDScript, `.tscn` scenes.
- **Deprecated Stack**: Kotlin / `android/`. Under no circumstances should new Kotlin code be written or maintained.
- **Android Deployment**: Use Godot export templates to build `godot/build/pulse_tensorgrid.apk`.

## CRITICAL DIRECTIVE (2026-11-26): PREDEFINED CHARACTERS ONLY
**NO MORE MODULAR CHARACTER CUSTOMIZATION.**

- **Predefined Roster Only**: Players choose from predefined characters defined in `godot/scripts/core/agent_roster.gd` (`AgentRoster`). Players may still rename their chosen agent.
- **Unified Character Packs**: Each character has its own folder under `godot/assets/sprites/characters/<id>/` with matching `portrait.png`, `model.png`, and `battle.png` so Portrait, PET/Model, and Battle Arena always depict the exact same character.
- **Deprecated Systems**: Do NOT build, expand, or maintain modular paper-doll customization (`AgentLookCompositor`, `HeroBattleCache`, `parts.json`, layered hair/outfit/colour-mask compositing).
- **References**:
  - Implementation & roadmap: `office/PLAN-GODOT.md`
  - Team rules: `office/TEAM-RULES.md`
