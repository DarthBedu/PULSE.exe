# IlmuChat link notes (0.9.16 + 0.9.17, 2026-11-20)

Built by IlmuChat at haikal's request: "as developer mode, make my PULSE able to connect with IlmuChat,
maybe as an API? just to make it easier for me to continue work when I'm not home."

## What it is

A small **listen-only HTTP server inside the app** (`android\app\src\main\java\com\pulse\pet\IlmuServer.kt`),
port **8770**. It shares `PhoneBridge`'s exact routes and rules, so the same JSON the pages use is available
over the network. The app never dials out (listen-only; the "no new network calls" rule holds).

Access is **full, no key** (haikal's decision, 2026-11-20): anything that can reach the phone on port 8770
can read and change the game state, notes and reminders. It is Developer-only (the toggle lives in the
Developer panel) and off by default.

## Endpoints

- `GET http://<phone-ip>:8770/bridge/ilmu` — the quick summary: version, level, Tokens, story progress,
  operator name, the route list. Read only, one call.
- Everything under `/bridge/...` works as the pages call it: `GET /bridge/game`, `POST /bridge/game`
  (ops: story, award, ui, ...), `/bridge/todo`, `/bridge/remind`, `/bridge/notes`, `/bridge/memory`,
  `/bridge/status`, `/bridge/personas`. Unknown paths get the bridge's normal 501.

## How to reach it

1. **From home Wi-Fi (PC → phone):** Samsung's firewall blocks inbound connections to app-owned ports on
   this S24+ (found 2026-11-20: port 8770 times out from the PC while adb's own 5555 is open). If haikal
   approves PULSE once in the phone's firewall/network prompt, this path opens; until then it stays blocked.
2. **Always works: adb forward** (USB or wireless debugging):
   ```
   adb forward tcp:18770 tcp:8770
   curl http://127.0.0.1:18770/bridge/ilmu
   ```
   This is what IlmuChat uses from the PC today. When haikal is away from home, the phone can stay on the
   home Wi-Fi (wireless adb) or any network the PC can reach — no Tailscale needed for this path.
3. The server binds all interfaces, so both paths work once the firewall allows it.

## Switching it on

Long-press Main → tap the version line 7 times → Developer section → **"IlmuChat API: off (tap to start)"**.
The choice is remembered (`ilmu_on` in prefs) and the server starts again at the next app start. Turning
Developer off stops it too.

## Known limits (found live, 2026-11-20)

- **Samsung freezes the app in the background**: calls succeed while the app is in the foreground or
  recently used, and hang (connect, no reply) once Android freezes the process. Today's workaround: open
  the app (or tap its notification) before working remotely. A small persistent notification or wake lock
  would fix this properly — a small follow-up if haikal wants it.
- No authentication: anything on the reachable network has full access (haikal's call). If the phone ever
  leaves the home network, turn the API off in the Developer panel.
- One request per connection, HTTP/1.0-style; answer timeouts at 5 s.

## Files

- `IlmuServer.kt` (new): the server, `/bridge/ilmu`, one thread per request, Wi-Fi address display.
- `MainActivity.kt`: the Developer toggle, the remembered `ilmu_on`, auto-start in `onCreate`, stop in `onDestroy`.
- `IlmuServerTest.kt`: loopback test of `/bridge/ilmu` and `/bridge/status` + the bridge dispatch (2 tests).
- APK `dist\PULSE-debug.apk` 0.9.16-standalone, versionCode 30. 161 unit tests pass.
- Verified live on the phone: `GET /bridge/ilmu` (summary), `GET /bridge/game` (state), `POST /bridge/game`
  (`log_seen` write) through `adb forward tcp:18770 tcp:8770`.

## 0.9.17: IlmuCode mode + app update over Tailscale (haikal, 2026-11-20)

Haikal's asks: (1) chat with the agent (IlmuCode) from the phone to build anywhere; (2) Tailscale devices
can update the app; (3) a brief what's-new after each update; (4) a version menu in Agent > Settings;
(5) a 2nd phone over USB; (6) he tests the update on the S24+.

### IlmuCode mode (Talk -> PC -> IlmuCode -> builds)

- The PC server (server\pulse-web.py) has two new routes: `POST /bridge/ilmu/ask` (one turn with a headless
  IlmuCode agent working in C:\Work\pulse) and `GET /bridge/ilmu/status`. **The running PULSE web service
  must be restarted once** (haikal's call) before the phone sees them.
- The session: the first ask of the day starts a fresh headless session (`agent.cjs --prompt ... --cwd
  C:\Work\pulse`); its real session id is kept in `server\logs\ilmu_session.txt`; later asks resume it, so
  the thread keeps its memory across messages. Verified: two turns, the second remembered the code word.
- Talk (pulse.html) has an **"IlmuCode mode"** switch in its menu; it shows only when the PC offers the
  route (checked against /bridge/ilmu/status). On: each message goes to IlmuCode with a short instruction
  to answer as a chat message; the reply types out like hers; Stop works; long asks take minutes.
- The IlmuCode CLI was wired up on the PC: `~/.ilmu/cli/config.json` (copied from the desktop app's
  provider config + a `model` key) makes `agent.cjs --prompt` work headless.

### App update over Tailscale (AppUpdate.kt)

- The PC serves `GET /appversion.json`: versionName, versionCode (read from build.gradle.kts), notes (the
  newest `## version` section of office\WHATS-NEW.md) and size. Same owner guard as everything else.
- The app checks at start (only with Developer on) and shows "PULSE update available" with the what's-new
  text; Update starts a DownloadManager fetch of /download/PULSE-debug.apk and opens the installer when it
  lands. Each version is asked about once. A "Check for app update" button is in the Developer panel, and
  Agent > Settings > **Version** shows the app version with the check button.
- R6: haikal tests this on the S24+ after the PC server restarts.

### R5: the 2nd phone over USB

Seen by adb as `R5CW31JD4QB` but **unauthorized** - haikal taps "Allow USB debugging" on its screen once,
then installs and debugging work the same as wireless.

## 0.9.18: Developer password + ILMUCODE in Talk (haikal, 2026-11-20)

- **Developer mode asks for the password "DarthBedu"** (the 7 taps then a password box). Wrong or cancelled: the section stays hidden and the taps reset. The Developer-off flow is unchanged.
- **ILMUCODE in Talk** (no browser needed): the phone bridge's /bridge/status now has "ilmu" (true when the IlmuChat API server is on - MainActivity wires `ilmuOn = { ilmu.running }` into PhoneBridge). Talk's menu shows **ILMUCODE: off/on** whenever that flag is true (in the app via the phone bridge; on the PC via the old /bridge/ilmu/status fallback). Toggling it routes chat to the PC's IlmuCode session as in 0.9.17.
- The PC web server was restarted (haikal could not chat via browser: the running process was the old code). Verified after the restart: /appversion.json, the WHATS-NEW notes parser fix, and chat over Tailscale HTTPS all work.
- APK 0.9.18-standalone, versionCode 32, md5 b985d3f9 - installed on BOTH phones (S24+ wireless; the A54 SM-A546E over USB, R5CW31JD4QB, now authorized after the adb server restart; its install is a fresh save).

## 0.9.19: ILMUCODE button fix + clearer answer source (haikal's bug report, 2026-11-20)

Haikal reported: the ILMUCODE entry never appeared in Talk even with the API on (his screenshot showed
Osiris / calm, no ILMUCODE in the menu), and chats answered from the local model. Cause: `paintIlmu()` set
the text and highlight but never cleared the button's `hidden` - the "API is on" path un-hidden nothing
(0.9.18 regression). Fixed: `paintIlmu()` now always sets `b.hidden = !ilmuOk`. Verified in headless
Chrome with `ilmu: true` status: the button shows, toggling on routes a message to /ilmu/ask, and the reply
lands with a "Answered by ILMUCODE" source chip.

The update check "PC not answering" at 12:00 was against the old wedged server process (fixed by the
restart at ~12:25; the app's own log shows the check succeeding at 12:30 and 12:37). The failure message
now says what to check (Tailscale connected, web part on port 8443).

APK 0.9.19-standalone, versionCode 33, md5 ad72fdba - installed on both phones (S24+ wireless, A54 USB).
