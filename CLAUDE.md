# PULSE Assistant Guidelines

## CRITICAL DIRECTIVE (2026-11-22)
**WE WILL BE USING GODOT AND NO MORE KOTLIN.**

- **Primary Engine**: Godot 4 (`godot/`). GDScript, `.tscn` scenes.
- **Deprecated Stack**: Kotlin / `android/`. Under no circumstances should new Kotlin code be written or maintained.
- **Android Deployment**: Use Godot export templates to build `godot/build/pulse_tensorgrid.apk`.
- **References**:
  - Implementation & roadmap: `office/PLAN-GODOT.md`
  - Team rules: `office/TEAM-RULES.md`
