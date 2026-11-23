# What's new in PULSE

(For editors: the newest section below is what the app shows in its update dialog.
Keep each entry short and plain: what changed, and what to look at.)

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
