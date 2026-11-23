# ⚡ PULSE (Cyber-PET & Tensor Grid Combat)

> **Alpha Target**: End of February 2027 (Chapters 1 - 6 Playable APK on Mobile)  
> **Engine**: Godot 4.3+ (`godot/`)  
> **Platform**: Android (Samsung Galaxy S24+) & PC / Linux Mint (Surface Pro 4)

---

## 🚀 Quick Start for Development

### 🖥️ On Your Main PC (Windows)
- **To play/test the game**: Double-click `run_game_pc.bat`
- **To edit the game in Godot**: Double-click `open_godot_editor.bat`
- **To install latest build to your phone**: Connect phone via USB and double-click `install_apk_phone.bat`

### 💻 On Your Surface Pro 4 (Linux Mint)
1. **First-time setup**:
   ```bash
   chmod +x scripts_linux/setup_surface_linuxmint.sh
   ./scripts_linux/setup_surface_linuxmint.sh
   ```
2. **To run the game**:
   ```bash
   ./scripts_linux/run_project_linux.sh
   ```

### 📱 On Your Samsung Galaxy Tab S2 (Drawing Art)
1. Draw your character or virus in your favorite app (IbisPaint, Aseprite, HiPaint).
2. Export as **transparent PNG**.
3. Drop the PNG into: `art/inbox_tablet_s2/`
4. Follow the size guide in `art/inbox_tablet_s2/README.txt`!

---

## 📁 Key Directories
- `godot/` - The actual game code, scenes, and assets (Godot 4).
- `art/` - Sprites, drawings, concept art, and tablet inbox.
- `office/` - Game design documents, story scripts (Chapters 1-6), and roadmaps:
  - `office/ALPHA-ROADMAP.md` - Sprint schedule to end of February.
  - `office/PRIORITIZATION-GUIDE.md` - What to build first (Gameplay > Story > UI > Art).
  - `office/PLAN-GODOT.md` - Technical architecture & past sprint deliverables.
- `archive/` - Safely preserved historical files (old Kotlin project, web prototype, backups).

---

## 🎯 Current Progress (Alpha Test Scope)
- [x] Sprints 1–13 Complete: Combat engine, 6 chapters story dialogue, bosses, audio, shop, deck builder.
- [x] Clean directory structure & cross-device workflow.
- [ ] End-to-end Chapter 1–6 playtesting on mobile phone.
- [ ] Final polish & Alpha APK export for friends!
