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
