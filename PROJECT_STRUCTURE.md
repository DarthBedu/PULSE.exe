# 📁 PULSE Project Folder Structure Guide

Welcome to the organized **PULSE** project! Here is what every folder does and where your files belong:

```
c:\Work\pulse\
├── godot/               ⭐ THE GAME ENGINE (Godot 4)
│   ├── assets/          -> Sprites, audio, music, fonts used inside the game
│   ├── scenes/          -> Game screens (.tscn): title, battle arena, chat, shop
│   ├── scripts/         -> Game logic code (.gd / GDScript)
│   ├── build/           -> Output Android APK (pulse_tensorgrid.apk)
│   └── project.godot    -> Main Godot project file (open this in Godot!)
│
├── art/                 🎨 ART & DRAWINGS
│   ├── inbox_tablet_s2/ -> Drop exported drawings from your Tab S2 here!
│   ├── ready_for_godot/ -> Clean transparent PNGs ready to add to the game
│   ├── creator/         -> Modular avatar & clothing parts
│   └── model/           -> Concept art and reference sheets
│
├── office/              📋 GAME DESIGN & STORY
│   ├── PLAN-GODOT.md    -> Master Godot roadmap & sprint deliverables
│   ├── STORY.md         -> Chapter 1 to 6 story script & dialogue
│   └── TASKS.md         -> Daily task checklist
│
├── scripts_linux/       🐧 SURFACE PRO 4 (LINUX MINT) HELPERS
│   ├── setup_surface_linuxmint.sh -> 1-click setup on Linux Mint
│   ├── run_project_linux.sh       -> Run game directly on Linux
│   └── deploy_apk_to_phone.sh     -> Install APK from Linux to phone
│
├── server/              🧠 LOCAL AI DAEMON & BRIDGE
│   └── bridge.py        -> PC/Android local bridge for AI chat & SQLite
│
├── dist/                📦 GAME BUILDS & EXPORTS
│   └── pulse_tensorgrid.apk -> Standalone Android installation file
│
├── archive/             📦 SAFE VAULT FOR OLD FILES (Kotlin & web prototype)
│   ├── kotlin-pulse/    -> The retired Android Kotlin project
│   ├── web-prototype/   -> The early HTML/JS browser prototype
│   └── historical-backups/ -> 96 snapshots from earlier development
│
├── open_godot_editor.bat -> Double-click to open Godot on PC
├── run_game_pc.bat       -> Double-click to play the game on PC
└── install_apk_phone.bat -> Double-click to install game to your phone
```

---

### 🚀 Quick Rule of Thumb for Beginners:
1. **Making changes to the game?** Work inside `godot/`.
2. **Drawing new sprites on your Tab S2?** Export PNG to `art/inbox_tablet_s2/`.
3. **Writing story or planning mechanics?** Check `office/`.
4. **On your Surface Pro 4?** Run `scripts_linux/setup_surface_linuxmint.sh`.
5. **Never touch `archive/`** unless you need to look up an old snippet!
