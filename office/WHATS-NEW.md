# What's new in PULSE

(For editors: the newest section below is what the app shows in its update dialog.
Keep each entry short and plain: what changed, and what to look at.)

## 1.57 (Godot Tensor Grid Build 58)
- **Chapter 1 (1.1–1.6) Polish:** Unified the Subchapter 1.6 Gatekeeper flow and Chapter 1 completion screen, made Subchapters 1.1–1.3 replayable for S-Ranks, and fixed subchapter rank badges.
- **20 PET HP Port-In Stake:** Every Tensor Grid Port In now stakes 20 PET HP (guided tutorials remain free).
- **Progression & Quests:** Fixed `poke`, `snack`, and `deep_scan` Daily Quest tracking, opened Daily Patrol at 1.4, guaranteed `Clearout` in Subchapter 1.5, and added unlock-hint toasts on locked tabs.
- **Audio & UI:** Added ambient Hub/Desk music, UI tap feedback (`play_select`), Rook's baritone voice chirps, `CASE FILE` access in `AGENT > PROFILE`, and fixed Talk tab rapid chirps.
- **Story & Dialogue:** Kairo's Prompt Shop opens after defeating the 1.6 Gatekeeper, and all spoken dialogue stays in-world.

## 1.11 (Godot Tensor Grid Build 12)
- Buttons at the bottom are no longer in the phone's swipe-up strip. The dock, the battle buttons and the pop-up sheets now sit higher, so a tap does not trigger the home swipe.
- Pet screen is less crowded. Removed: the gear and style button in the top bar (use the SETTINGS tab, then STYLE), the TALK button (use the TALK tab), the Active Protocol card and the Chapter card.
- The first to-do that is not done now has an arrow and a bright colour, so you know what is next.
- The story log button and the story unlock info (Level and to-dos) moved to the Battle tab, inside the story mission card.

## 1.10 (Godot Tensor Grid Build 11)
- Hub (Battle tab): story and loadout stay on top. The mode buttons and the big PORT IN button now sit at the bottom, right above the dock. Chip cards are bigger.
- Persona page: new agent card on top (portrait, name, operator, integrity, tokens). SAVE IDENTITY is a big button at the bottom.
- Character creation: the character is bigger and stands right above the panel. The panel is full width, with bigger buttons (52 tall) and a 56 tall SAVE button. No empty strip under SAVE.
- Bottom dock: plain labels (PET, BATTLE, TALK, CHIPS, SETTINGS) so they line up. The active tab has a tinted block and a thick bar on top.
- Battle: the card name in the middle of the order deck can use two lines, so long names are not cut off.
- Done to-dos are easier to read (less dim).

## 1.9 (Godot Tensor Grid Build 10)
- Easier one-hand use: the Agent tab buttons (Persona, Look, Loadouts, Case File, Settings) and the Shop buttons and filters are now at the bottom, right above the dock.
- Pop-ups now slide up from the bottom: Settings, Ready to Port In, Cyber Breach alert, Wave Complete and the order drawer. Their buttons are under your thumb. In Settings you can also tap the dark area at the top to close.
- Settings is a full-height page. "Check for updates" is now at the top.
- Settings has one STYLE row that opens the Theme Workbench (the 8 style buttons are gone from Settings).
- Wave Complete: the main button is bigger, and EXIT is a quiet button.
- Ready to Port In: the folder card has more space around its text.

## 1.8 (Godot Tensor Grid Build 9)
- Easier to read: all small text is bigger now (nothing under 13, button text 14 or more).
- Easier to tap: every button is at least 52 tall, and icon buttons are 52 x 52. This includes the settings gear, task check, shop chips, hub buttons, bottom buttons and PAUSE in battle.
- One close button style everywhere: a plain ✕ in a 52 x 52 box, or ✕ CLOSE when it has a word.
- Fixed: BATTLEFIELD and TAP TO SKIP in the intro no longer break into one letter per line. The CAST button no longer shows old text under the order card.

## 1.7 (Godot Tensor Grid Build 8)
- Sandbox now has a setup screen: pick up to 3 enemies, grid size (lanes and rows) and difficulty (Easy, Normal, Hard, Brutal).
- READY! and START! now show in the middle of the screen.

## 1.6 (Godot Tensor Grid Build 7)
- Battle intro: the camera flies over the battlefield, shows your agent's stats, then each enemy's health, armor, attack, abilities and weakness, then moves behind you for READY! START! Tap to skip. Switch it off in DBG > TUNING.
- Announcer: attack orders now sound powerful, like CANNON! with a deep boom and echo.
- Nothing attacks or can be moved until START.

## 1.5 (Godot Tensor Grid Build 6)
- Announcer voice: "SLOW DOWN" in Think mode, the order name when you cast, a happy voice for support orders and parries. Volume slider in DBG > TUNING.
- Think mode: tap ORDERS and the game slows down so you have time to pick. No auto-fire.
- Order hits: slow-mo, camera zoom on the enemy, big damage number, heavy impact sound.
- Sound mix: effects drop while the announcer talks. Punchier hit sounds.
- GUARD: green parry zone on the threat bar, amber GET READY pulse then green PARRY NOW.
- New battle layout: SHOOT left, GUARD right, bigger buttons, bigger threat badge. Enemy health shown as a number.
- All 8 UI styles now change the shapes (slanted, cut corners, hard shadows, glow), not just colours.
- Fixes: dead enemies stop shooting, free left swipe, 2-move buffer, no rank penalty for moving.
- DBG > TUNING: speed, damage, enemy values, sound and slow-mo sliders, copy settings, hit log, fight replay.

## 1.4 (Godot Tensor Grid Build 5)
- Dedicated Settings Navigation Restored:
  - Added dedicated [⚙ SETTINGS] 5th tab to the thumb-friendly Bottom Dock: instant one-tap access to Firmware Updates, Audio & SFX, Encounters, and System Settings.
  - Added quick [⚙] Settings button to the Top Navigation Bar right next to the Style Dial pill.
  - Added "Open Full System Settings & Firmware Update" action button inside the Slide-Down Theme Drawer.
  - Restored full multi-tab workflow across PET, BATTLE, TALK, CHIPS, and SETTINGS.

## 1.3 (Godot Tensor Grid Build 4)
- Exact HTML Preview Fidelity Overhaul: Complete 1:1 match to the stylized mobile mockup (layout, fonts, shapes, badges, and controls).
- Mobile-First Navigation Shell:
  - Slim 48px Game Top Bar: Mini Iris portrait avatar, Operator/Kernel info, tokens badge, and floating top-right Theme Dial pill.
  - Thumb-Friendly 4-Tab Bottom Dock: [⌂ PET], [⚔ BATTLE], [💬 TALK], [☷ CHIPS] placed where mobile thumbs naturally rest.
- Slide-Down 8-Style Theme Workbench Drawer: Tap the top-right style pill to open an interactive slide-down drawer with live preview and switching for all 8 stylized themes (Hyper-Pop, Acid Rave, Synthwave, Neo-Pet, Tactical Rig, Eva Mecha, 1-Bit Punk, Void Archive) with audio toggle.
- Cozy Cyber-PET Hub Redesign:
  - Hero Companion Stage: Iris character cut-in with bounce animation & reactive dialogue on poke.
  - 4 Tactile Chunky Keys: [☺ POKE], [✉ TALK], [♥ SNACK], [⚙ SCAN].
  - Hardware Segmented Status Dossier: Dual integrity and synapse progress gauges.
  - Daily Protocol Task Scrap Card: Active protocol with interactive completion checkmark.
  - Massive Kinetic Combat CTA: "PORT IN // TENSOR ARENA →" direct launch slab.
- Tactical 3-Column Battle Deck & Dual Health Bars: Real-time enemy/boss HP, timed parry countdown shield, buster charge, holographic chip preview card, and queue drawer.
- Bundled Cyberpunk Typography: Bahnschrift DIN Tech, Impact Display, and Consolas Bold monospace bundled directly into APK for authentic stylized fonts on mobile devices.
- Tactical 3-Column Ergonomic Deck Layout:
  - Left Wing: Timed Parry Shield (with dynamic parry window countdown ring) & Buster Shot (with charge fill).
  - Center: Holographic Active Chip Preview Card showing active prompt icon, tag ([STRIKE]/[PATCH]), name, and damage value.
  - Right Wing: High-impact Cast Chip Execution and Deck Queue counter.
- Dual Top Health Bars: IRIS player health and real-time Enemy boss/virus health bars side-by-side with animated tracks.
- Dynamic Theme Styling: Corner radii, borders, and color schemes dynamically adapted for all 8 stylized themes.

## 1.1 (Godot Tensor Grid Build 2)
- Added 8 High-Impact Stylized Themes: HYPER-POP, ACID RAVE, SYNTHWAVE, NEO-PET, TACTICAL RIG, EVA MECHA, 1-BIT PUNK, and VOID ARCHIVE.
- Added In-App Firmware & APK Update checker directly inside Settings with instant APK download & install over Tailscale / WiFi.
- Tactile Battle Controls Redesign: Dynamic Parry Shield with 3D shrinking timing rings, Buster Cannon charging, Prompt Order drawer, and full D-pad retirement in favor of direct grid touch & tactile control ergonomics.

## 0.9.21 (standalone)
- Agent Tab: Added dedicated **Model** tab to customize and preview your active Agent's 2D pixel model, outfit, portrait, and battle sprite.
- Quick Look Editor: Direct "Edit Character Model" and "Randomize Look" actions with live preview canvases.

## 0.9.20 (standalone)
- Tensor Grid Menu visual overhaul: Tron-style perspective horizon grid, Tron floor tiles under Operator and Overlord, threat meter banner, and animated laser clash.
- Full Character Creator and custom agent battle sprite integration.

## 0.9.19 (standalone)
- Character Creator: Added male body base, male faces (bright, sharp), male hair styles (buzz, short, long, spiky, ponytail), and outfits (suit, coat, hoodie, combat).
- Custom agent battle sprite support in Tensor Grid (`tensorgrid.html`) and Character Creator (`agent_look.js`).
- Updated IRIS battle sprites (`iris_battle.png`).

## 0.9.18 (standalone)
- Fixed in-app APK installer launch on Android 14+ (`RECEIVER_EXPORTED`, FileProvider URI sharing, `REQUEST_INSTALL_PACKAGES` permission, and completion watcher).
- Updated battle assets and story dialogue (`bn_assets.png`, `bn_assets.js`, `bn_story.js`).
- Integrated updated IRIS battle sprites (`iris_battle.png`) and Tensor Grid updates (`tensorgrid.html`).

## 0.9.17 (standalone)
- Updated battle assets and story dialogue (`bn_assets.png`, `bn_assets.js`, `bn_story.js`).
- Integrated updated IRIS battle sprites (`iris_battle.png`) and Tensor Grid updates (`tensorgrid.html`).
- Added explicit Yes/No confirmation options for app update download dialogs.

## 0.9.16 (standalone)
- Updated IRIS battle sprite sheet (`iris_battle.png`).
- Renamed Battle Net page (`battlenet.html`) to Tensor Grid (`tensorgrid.html`) with full navigation and redirect support.

## 0.9.15 (standalone, rolled back)
- Rolled back to 0.9.15: the IlmuChat/IlmuCode API features are gone. PULSE stays 100% offline on the phone.
- Settings > Agent > Check for app update is kept.
- Story: Chapter 1 now ends with **LACUNA CORE**. After the Chapter 5 fight, LACUNA appears, goes silent, and vanishes in falling paper.
- Fixed the Operator title on the Case file.

## 0.9.19
- Fixed: the **ILMUCODE** switch in Talk never appeared even with the IlmuChat API on. It shows now (Talk menu) and each answer says "Answered by ILMUCODE" so you know which brain replied.
- The update check's "PC not answering" message now says what to check on the PC (Tailscale connected, web part running).

## 0.9.17
- **IlmuCode mode on Talk**: with the PC on, the Talk menu has an "IlmuCode mode" switch. On: your messages go to IlmuCode on the PC, so you can ask for builds and fixes from anywhere (a build session in the PULSE folder). It can take minutes for big asks; Stop works.
- **App updates over Tailscale**: the app checks for a new version when you open it and asks "Update?"; the APK downloads and the installer opens. Also a "Check for app update" button in the Developer panel.
- **Version menu**: Agent > Settings > Version shows the app version, the model, and the update check.
- Phase 3 story started: LACUNA's first contact (0.9.15) and the IlmuChat API (0.9.16) are in too.
- Not yet: the new story chapters 2 to 6, the callback system, the weekly boss.

## 0.9.15 / 0.9.16
- LACUNA's first contact (Chapter 1, part 4) and the Operator title.
- The IlmuChat API (Developer panel) for building from the PC.
