# PULSE Android app: build and install (Phase A)

Written 2026-11-15. From today the boss tests PULSE only through the APK.

**Since the standalone build (0.5, 2026-11-15) the app no longer uses the PC at all; see "Standalone build" at the end. The PC address, Tailscale and Import from PC parts below are history.**

## What Phase A is
An Android app (`com.pulse.pet`, name "PULSE") that carries the PULSE web pages inside it and talks to the PC over Tailscale.
- The pages, scripts and images are copied from `C:\Work\pulse` into the APK at every build (Gradle task `copyWebAssets`). Edit the web files as before, then rebuild. Nothing is hand-copied.
- Inside the app the pages are served from `https://appassets.androidplatform.net/assets/`.
- The app tells the pages where the PC is (`window.PULSE_ORIGIN`, default `https://haikal.tailf6c4ab.ts.net:8443`). Bridge, model and `config.js` all come from there. In a normal browser `PULSE_ORIGIN` is not set, so the pages use their own address as before.
- The PC server (`server\pulse-web.py`) allows that one app origin (CORS) on `/bridge/*`, `/ollama/*` and `/config.js`. Nothing else changed there.
- The service worker is not used inside the app.

## Build (one command)
```
cd C:\Work\pulse\android
gradlew assembleDebug
copy app\build\outputs\apk\debug\app-debug.apk ..\dist\PULSE-debug.apk
```
Needs a JDK 17 or newer (the PC's `JAVA_HOME` already points to one; the Android Studio JBR also works) and the Android SDK at `%LOCALAPPDATA%\Android\Sdk` (named in `android\local.properties`). The first build after a clean PC downloads `androidx.webkit` from Google Maven; later builds work offline (`gradlew assembleDebug --offline`).

## Turn on USB debugging (Samsung S24)
1. Settings > About phone > Software information > tap **Build number** 7 times (enter the PIN). "Developer mode has been turned on".
2. Settings > Developer options > turn on **USB debugging**.
3. Plug the phone into the PC, unlock it, and tap **Allow** on "Allow USB debugging?" (tick "Always allow from this computer").

## Install
```
%LOCALAPPDATA%\Android\Sdk\platform-tools\adb devices
%LOCALAPPDATA%\Android\Sdk\platform-tools\adb install -r C:\Work\pulse\dist\PULSE-debug.apk
```

### Install over wireless debugging (boss, 2026-11-18: use this from now on, no USB)
1. On the phone: Settings > Developer options > **Wireless debugging** on (same Wi-Fi as the PC). The screen shows the IP address and port.
2. On the PC (the phone's address was `192.168.100.115:5555` on 2026-11-18; if it fails, read the address on the phone's Wireless debugging screen, do not guess):
```
C:\Users\haika\AppData\Local\Android\Sdk\platform-tools\adb.exe connect 192.168.100.115:5555
C:\Users\haika\AppData\Local\Android\Sdk\platform-tools\adb.exe devices
C:\Users\haika\AppData\Local\Android\Sdk\platform-tools\adb.exe -s 192.168.100.115:5555 install -r C:\Work\pulse\dist\PULSE-debug.apk
```
3. `-r` keeps the save, the database and the downloaded model. Check with `adb -s 192.168.100.115:5555 shell dumpsys package com.pulse.pet` (versionName).
If `connect` fails after a phone restart, the port may have changed (Android picks a new one for the pairing port; port 5555 stays only while the phone allows it): read the address on the Wireless debugging screen, or pair again with **Pair device with pairing code** (`adb pair IP:PAIRPORT`, then `adb connect IP:PORT`).
`-r` replaces the installed app and keeps its data. Without a cable: copy the APK to the phone and open it (allow "Install unknown apps" for the file app once).

Tailscale must be on, on the phone, and PULSE must be running on the PC.

## Change the PC address
In the app, **long-press the Main tab** (was Home) in the top bar. Type the new address (https only, no path, e.g. `https://haikal.tailf6c4ab.ts.net:8443`) and tap Save, or tap Default. It is stored on the phone only and the page reloads.

## Sending a log
The app keeps a small log on the phone (`pulse-log.txt`, under about 200 KB; the oldest half is dropped when it grows). It holds only events, codes and counts: app start (app, Android and WebView versions, phone model, screen size, PC host and port), pages loaded, load and HTTP errors (status or error code and the URL path, no query string), JavaScript errors and warnings (file name, line, text with quoted parts blanked, cut to 200 characters), PC address changes (host and port), closing the app with Back, WebView renderer crashes and app crashes (stack trace).
**The log never contains chat text**, names, persona text, notes, memory, reminders or anything typed in the app. Its first line says so.

To send it:
1. In the app, **long-press the Main tab** (was Home) in the top bar (the same dialog as the PC address).
2. Tap **Export log**. A short message shows how many lines it has, and the Android share sheet opens.
3. Pick an app (Telegram, WhatsApp, Gmail, Drive...) and send the file `pulse-log.txt`.

**Clear log** in the same dialog empties it, so the next test starts clean. Network failures that the WebView does not report as errors (for example a blocked CORS request) show up only as JavaScript console errors.

## What works in Phase A
- Every page (Home, Talk, CNX, Agent), chat, story, battles, memory and notes, through the PC.
- Back button: goes back a page, then closes the app.
- Edge to edge with the status bar, notch and keyboard kept clear. The screen stays on while CNX is open.
- Debug builds can be inspected from the PC with Chrome at `chrome://inspect`.

## Known limits
- Needs the PC and Tailscale. If the PC is off, pages open but show the "PC offline" states; the first load may wait a few seconds for `config.js`.
- Phone notifications from the web pages (reminder pop-ups) do not work in the app yet (they relied on the service worker). Phase N-2 brings real Android alarms.
- `pulse_sheet.png` is asked for by `pulse.html` but does not exist (also true in the browser).

## Next phases (same shell, same API)
The pages keep calling `PULSE_ORIGIN + '/bridge/...'` and `'/ollama/api/chat'`. Later phases answer those on the phone instead of the PC, so the pages do not change.
1. **Bridge on the phone (Kotlin + SQLite).** A local handler inside the app answers `/bridge/*` (game, story, to-dos, memory, notes) from an SQLite file on the phone, same tables as `pulse.db`. The PC becomes optional (sync later, phase B-2).
2. **Model on the phone.** llama.cpp built for Android (JNI), running the Qwen3 1.7B GGUF (about 1.1 GB, copied from the PC, no download), answering `/ollama/api/chat` in the same streamed format. Fallback to the PC model when it is reachable and asked for.
3. Then the native screens (N-1 onward in `PLAN-NATIVE-ANDROID.md`) can replace pages one at a time.


## Phase B: on-phone storage (2026-11-15, version 0.3-phaseB)
The phone keeps its own data in `pulse.db` (SQLite, the app's private storage; no other app can read it, no cloud backup). Same tables and columns as `store.py`: notes (unique title, body, tags, kind, times, trash flag), links (for backlinks), notes_fts (FTS5 if the phone's SQLite has it, checked at start; otherwise LIKE search), facts (memory, optional source note), todos, reminders, day_logs, ideas, health, kv (profile is a note of kind `profile`; personas and the active persona are in kv). Code: `PhoneStore.kt`, `PhoneBridge.kt`, `Sql.kt`, `PcImport.kt`.

### What lives where
| On the phone (when "Store on this phone" is ticked) | Still on the PC |
|---|---|
| To-dos, reminders (stored only), health numbers, notes with links, backlinks and search, day logs, ideas, memory facts, the profile, personas | Chat and the model (Talk), the game and story, web search, calendar, documents, answer ratings (feedback), recall, the daily brief |

### How it works
- The pages are not changed. They still call `PULSE_ORIGIN + '/bridge/...'`. A small fetch wrapper, put in before any page script, hands those calls to the app (`PulseBridgeNative`), which answers from `pulse.db` with the same JSON, field names and status codes as `bridge.py`. This was needed because Android's `shouldInterceptRequest` cannot see POST bodies; a GET that misses the wrapper is still answered there.
- Routes on the phone (GET and POST as in `bridge.py`): `/todo`, `/remind`, `/reminders`, `/health`, `/log`, `/ideas`, `/memory`, `/memory/forget`, `/notes`, `/notes/get`, `/notes/find`, `/notes/save`, `/notes/delete`, `/memory/list`, `/memory/add`, `/memory/edit`, `/memory/delete`, `/profile`, `/persona`, `/personas`, `/status`, `/db/status`. A method `bridge.py` does not have on that route gets the same 404 "Unknown path.".
- **501 list.** Everything else under `/bridge/` answers HTTP 501 `{"error": "Not on this phone yet"}`: `/game`, `/recall`, `/feedback`, `/brief`, `/notes/search`, `/search`, `/web`, `/calendar`, `/reminder`, `/doc`, `/doc/summary`, `/vault`, `/note`, `/export`, `/import`. The first time each one is hit, the app shows a short note saying it is not on the phone yet and needs the PC.
- Chat (`/ollama/...`) still goes to the PC. With the PC off, Talk shows its "I can't reach my brain on the PC" message.

### Settings (long-press the Main tab)
- **Store on this phone**: on by default. Untick it and tap Save to use the PC for everything again (the phone keeps its data, unused). The dialog lists what lives where.
- **Import from PC**: copies the PC's to-dos, reminders, notes, memory, day logs, ideas, health numbers and personas to the phone. Only when you tap it and confirm; never on its own. It reads the PC bridge's own routes over Tailscale (PC and Tailscale must be on). It reads everything first, then writes in one go: if the PC stops answering, nothing is changed. What is already on the phone is kept and the same item is not added twice; the persona list is replaced by the PC's. The PC is only read.
  Limits: health brings only the newest two readings per measure, the to-do list only the last five finished items, reminders only those not done yet; notes in the PC trash are not copied.
- First run: the phone starts empty and says so (a short note at start while it has no data).
- Before any import, the persona is the bridge's built-in default (PULSE-X), the same as a fresh PC. Import from PC brings IRIS.

### The log
Phone store lines hold the method, route, status and a count only (for example `phone store POST /todo 200`), plus import counts. Never a title, body or text.

### Not done yet
- **Reminders are stored on the phone but do not ring yet.** Real Android alarms come later in N-2.
- The game and story (Phase C / N-3), chat and the on-phone model (Phase C), web search, calendar, documents, feedback.
- Sync between the phone and the PC (B-2). Import from PC is a one-way copy; there is no way back to the PC yet.
- Markdown export and import of notes on the phone.

### Checked (PC only)
`gradlew assembleDebug testDebugUnitTest --offline`: build and 16 unit tests pass. The SQL tests run the real SQL in SQLite through Python's sqlite3 (Android's own SQLite does not run on the PC), with FTS5 and with the LIKE fallback. Not tested on a phone, and not against the live PC.

## Phase C: on-phone chat (2026-11-15, version 0.4-phaseC)
Talk chat runs on the phone with no PC: the PULSE base model (Qwen3 1.7B, LoRA v4 merged, 4-bit) inside the app through llama.cpp. The app downloads nothing; the model file is copied from the PC by the boss.

### What is in the build
- **llama.cpp** source in `android\app\src\main\cpp\llama.cpp\` (no git folder; only `CMakeLists.txt`, `cmake`, `ggml`, `src`, `include`, `vendor`, `licenses`, `LICENSE`). Pinned commit **a956a852c9c8bc1fb07206364838ddef299178c0** (2026-11-14, "Fix ctz64 on 32bit (#32273)"), the same commit as the converter in `pulse-train-env\tools-llamacpp`. To update: fetch a new commit, replace the folder, change this line.
- `cpp\CMakeLists.txt` builds `libpulsellm.so` from `cpp\pulsellm.cpp` (JNI) linked with llama.cpp's `llama` target, static, CPU only, no OpenMP, no network code. ABI `arm64-v8a` only. Built as CMake Release with `-O3` even in the debug APK.
- NDK **28.2.13676358** and CMake **3.22.1** (Gradle installed both into the SDK on the first build; later builds work with `--offline`).
- Kotlin: `PulseLlm.kt` (JNI wrapper `NativeLlm`; one generation at a time on its own thread), `PhoneChat.kt` (request parsing, prompt, Ollama JSON shapes). `MainActivity.kt`: settings items and the `/ollama/` routing.
- JNI: `load(path, nCtx, nThreads)`, `chat(request, maxTokens, sink)` (streams UTF-8 pieces to a Kotlin callback), `stop()`, `unload()`, plus `format(request)` used once after each load to check the prompt text (log: `chat template check ok`).

### How it answers
- The pages are not changed. The Phase B fetch wrapper now also takes `PULSE_ORIGIN/ollama/...` when **Chat on this phone** is on:
  - `POST /api/chat`: same body as before (`model`, `messages`, `stream`, `options`). Streamed replies come back as Ollama's newline-delimited JSON (`{"message":{"role":"assistant","content":...},"done":false}` lines, then a `done: true` line with `done_reason`, `eval_count` and timings); `stream: false` gets one object. Stop in Talk works (it stops the model after the current token).
  - `GET /api/version` and `/api/tags`: answered on the phone (model `pulse-base-q4`), so the pages show the brain as ready.
  - No model file, or the model fails to load: the request fails like a network error, so the pages show their normal "can't reach my brain" message. Nothing crashes.
- Prompt: Qwen3 ChatML with the empty think block after the assistant tag (`<|im_start|>assistant\n<think>\n\n</think>\n\n`), as in `out\Modelfile.pulse-base`. Stops at `<|im_end|>` and `<|im_start|>`. `think` is always off.
- Fixed limits: context 2048 tokens, `num_predict` at most 200, 4 threads. Sampling as in the Modelfile (temperature 0.7, top_p 0.9, top_k 20, repeat penalty 1.1) unless the page sends its own. A prompt longer than the context keeps its newest part.
- The model loads on the first chat (the Talk page's warm-up when you tap the text box) and stays loaded until the app is closed or chat on the phone is turned off.

### The model file (PC side)
- `C:\Users\haika\pulse-train-env\out\pulse-base-1.7b-v4-q4_0.gguf`, **1,129,783,296 bytes (1.13 GB)**, SHA-256 `91c9a9402e1a8cb398238f154910bfc36f8df051b59b2acbfdb44633fda08f5f`.
- Made by `pulse-train-env\make_q4.py` from an f16 GGUF written by `tools-llamacpp\convert_hf_to_gguf.py` (the f16 scratch file was deleted). 310 tensors: 196 Q4_0 (all 2-D layer weights), 113 F32 (norms), 1 Q8_0 (the token embedding table). The embedding is Q8_0, not f16: Qwen3-1.7B uses it as the output layer too, and f16 would add about 0.3 GB and double the cost of the last step of every token. All 35 metadata keys copied (file type set to Q4_0), chat template kept.
- Not yet tried in Ollama or llama.cpp on the PC (Ollama was off); checked with `gguf.GGUFReader` only (counts, types, shapes, keys, and a dequantised sample against f16: about 9% RMS error for Q4_0 layers, 0.5% for the embedding, normal for these formats).

### Phone test (boss)
1. Install the build: `adb install -r C:\Work\pulse\dist\PULSE-debug.apk` (keeps the phone data).
2. Copy the model over USB: plug in the S24, unlock it, pick **File transfer** in the USB notification. In Windows Explorer open **This PC > Galaxy S24 > Internal storage > Download** and copy `C:\Users\haika\pulse-train-env\out\pulse-base-1.7b-v4-q4_0.gguf` into it (1.13 GB, about a minute). Or with the cable and USB debugging: `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb push C:\Users\haika\pulse-train-env\out\pulse-base-1.7b-v4-q4_0.gguf /sdcard/Download/`
3. In PULSE: long-press the Main tab > **Chat model file** > pick `pulse-base-1.7b-v4-q4_0.gguf` in Download. Wait for "Chat model ready (1077 MB)". The app keeps its own copy, so the one in Download can be deleted afterwards. **Chat on this phone** is then on by itself (untick it to use the PC again).
4. Turn on airplane mode (no Wi-Fi, no data) to prove it is local. Open Talk, tap the text box (the model loads), wait 10 s, then send 10 short messages one after the other, and 2 longer questions.
5. Long-press Home > **Export log** and send `pulse-log.txt`. It has the load time and, for each reply, prompt and reply token counts, first-token time and tokens per second. Never the text.

Numbers to send back:
- Load time (log line `chat model loaded in ... ms`) and that `chat template check ok` is there.
- Seconds to the first word and tokens per second for a short and a long message (the log lines, or the "speed:" line under the chat).
- RAM: Settings > Device care > Memory (or Developer options > Running services) with PULSE open after a reply: how much PULSE uses.
- Heat: how warm the phone is after the 10 replies (cool, warm, hot), and battery % before and after.
- Does Stop work mid-reply? Do the replies sound like her (emotion tag first, in character)? Any reply that runs on or repeats?

### Not in Phase C yet
- **Battle and story AI lines** are not done on the phone (the battle page's short comment requests are not tuned for the phone model and may fall back to the fixed lines). The game and story still need the PC.
- **Chat memory recall from the PC** (`/bridge/recall`, answer ratings) is not on the phone: the chat runs without recalled notes.
- "Think harder" and the bigger PC model stay PC-only.
- Speed: built for plain arm64 (no dot-product or i8mm CPU flags, as asked). If the phone test is slow, the first thing to try is building ggml for the S24's CPU features (Armv8.2 dot product and i8mm), which usually speeds up 4-bit models a lot.

### Checked (PC only)
`gradlew assembleDebug` and `gradlew test --offline`: build OK, 29 unit tests pass (13 new in `PhoneChatTest`: prompt and no-think form against `Modelfile.pulse-base`, NDJSON stream shape including a split emoji, `stream: false` shape, the `num_predict` clamp and fixed context, offline when there is no model file, one generation at a time with a cancelled waiting request skipped, no prompt or reply text in the log). The native layer is replaced by a fake in the tests. The page fetch wrapper was run in Node with a fake native side (stream, no stream, Stop, no model). Not run on a phone, and the real model has not generated a word through this app yet.

## Standalone build (2026-11-15, version 0.5-standalone)
**New build, new game.** The app is fully standalone: pages, data, memory, notes, reminders and the chat model are all on the phone. There is no PC link and no internet. Nothing is imported from the PC.

### What is on the phone
- Pages: inside the APK, as before. `window.PULSE_ORIGIN` is now the app's own address (`https://appassets.androidplatform.net`), and `window.PULSE_STANDALONE = true` is set before any page script.
- Every `/bridge/...` and `/ollama/...` request is answered on the phone (`PhoneBridge.kt`, `PhoneChat.kt`, `PulseLlm.kt`). `/config.js` is made by the app: `model: "pulse-base-q4"`, `deepModel: ""` (so there is no "bigger brain").
- Routes ported in this build, same JSON shapes as `bridge.py`:
  - `GET /recall?q=` (memory facts, `[profile]` lines always, note snippets through FTS5) and `GET /notes/search?q=` (notes, ideas, to-do, reminders, health and day logs).
  - `GET /feedback?q=&persona=` (lessons, fixes, liked answers: `fb_for`) and `POST /feedback` (thumbs up or down, reasons, a fix, `update`).
  - `GET /brief` (open to-dos, today's log, notes changed in 48 h, today's reminders).
  - `GET /vault` (`{vault: "phone", vault_ok: true, files}`) and `POST /note` (quick note under a time heading).
  - `POST /export` and `POST /import` (Markdown with front matter, see below).
  - `POST /reminder` (`{text, when}`, stored like `/remind`; `calendar_opened` is always false).
  - `GET /search` answers 403 "Web search is not available in the phone app."; `POST /web` answers `{web: false}`.
  - `/doc`, `/doc/summary` answer 501 "Documents are not supported in the phone app yet."; `/calendar` answers 501 "Calendar sync is not available in the phone app."
  - `/game` still answers 501 here: the game rules (`PhoneGame.kt`) are wired in by the supervisor.
- Chat: the on-phone model only. With recall, profile and feedback answering on the phone, Talk's prompt gets recalled facts and notes, the profile and the rating lessons again.

### What was removed
- The PC address setting, "Store on this phone" (always on now), "Chat on this phone" (always on), "Import from PC" and `PcImport.kt`.
- The **INTERNET permission**. The app cannot reach any network. Any request for another host is refused inside the app (log: `blocked a request to another host`). Links to other sites still open in the phone's browser.
- CORS headers and the PC wording in the settings dialog. The log export stays.

Permissions before: `INTERNET`. After: `POST_NOTIFICATIONS`, `USE_EXACT_ALARM`, `SCHEDULE_EXACT_ALARM` (Android 12 only, `maxSdkVersion 32`), `RECEIVE_BOOT_COMPLETED`. (Both builds also have androidx's own `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`.) Checked with `aapt2 dump permissions` on the APK.

### Reminders really ring
- Every reminder that is not done gets an Android alarm (`ReminderAlarms.kt`): exact (`setExactAndAllowWhileIdle`) when allowed, otherwise slightly late (`setAndAllowWhileIdle`). The notification shows the reminder text with **Snooze 10 min** and **Done**; tapping it opens Talk.
- The alarms are set again at app start, after every reminder change, after a restart (`BOOT_COMPLETED`), after an app update, and when the clock or time zone changes. A reminder missed while the phone was off rings right after the restart.
- Notifications are asked for once, at the first reminder (Android 13+). If the boss says no, the alarm still runs but shows nothing; Talk still rings it when open.
- The alarm does not mark the reminder done. If Done on the notification is not tapped, Talk rings it (late) when opened and its Done gives the game reward as before. Done from the notification does not give the game reward.
- The log has counts only (`reminder alarms set: n=2`, `reminder rang: n=1`), never reminder text.

### Notes export and import
- Long-press Home > **Export notes**: pick a folder (for example Documents). The app writes a new folder `Export-YYYY-MM-DD-HHMM` with every note as a `.md` file with front matter (title, kind, tags, created, updated, path), in the note's own sub-folder. Obsidian can open it.
- Long-press Home > **Import notes**: pick a folder of `.md` files (an export, or any Obsidian folder). An existing title is updated, nothing is deleted. The bridge's own list files (`PULSE/Memory.md`, `To-do.md`, `Daily/`...) and earlier `Export-` folders inside are skipped, as on the PC. Files over 4 MB are skipped.
- Agent > Notes > **Export all notes** works too: the first time it opens the folder picker, and the export runs as soon as a folder is picked.
- The picked folders are remembered (Android's persisted folder permission); the app reads or writes nothing else.

### Fresh start
- On the first launch of this build the app deletes, once, `pulse.db`, the app settings and the pages' own storage (localStorage) from earlier test builds. The log gets one line: `fresh start`. The copied chat model file is **kept** (it is not game data); the app finds it again by itself.
- A new install starts empty, with **IRIS** as the default persona (PULSE-X stays in the list as the second choice). The first persona keeps the id `main`, as on a fresh PC bridge.
- Home runs the first-open setup when the game save says setup is not done (the game rules provide that save once `/game` is wired in).

### Pages (display only, under `PULSE_STANDALONE`)
`nav.js` adds `html.standalone`. Home hides the PC dot and the "PC status" card. Talk hides the Web toggle, the WEB dot, the Web mode and the paperclip (documents). "I can't reach my brain on the PC" becomes "My model file is not loaded yet. Pick it in settings (long-press Home), then try again."; the other offline lines and help text lose the PC wording. Agent: skill texts, export text and offline line. CNX: two "saved on your PC" lines. No game logic changed.

### Checked (PC only)
`gradlew test --offline` and `gradlew assembleDebug --offline`: build OK, 42 unit tests pass (9 new in `StandaloneTest`: recall, notes search, feedback with lessons and fixes, brief, vault, quick note, reminder times and the alarm hook, web and documents answers, export and import round trip, front matter, IRIS default, and a check that the manifest, and the merged manifest when built, has no INTERNET permission). APK `dist\PULSE-debug.apk`, 12,948,558 bytes.

### Not done or not verified
- Not run on a phone: the alarms, notifications, Snooze and Done, the boot receiver, the folder picker (export and import), the fresh start and the WebView without the INTERNET permission are not tested on a device.
- `/game` is not wired in yet (501 until the supervisor connects `PhoneGame.kt`); the first-open setup waits for it.
- Web search, weather in the brief, calendar sync and documents are not in the phone app.
- Some PC wording that only shows when the store is broken (for example on the CNX page) is left as it was.

## Model download from GitHub (2026-11-15, version 0.6-standalone)
The app can now fetch the chat model itself, so it works on any phone without a USB copy.

### How the app gets the model
- Long-press the Home tab > settings. Under **Chat model file** there is a **model link** (editable, kept on the phone), an optional **SHA-256** field, **Allow mobile data**, and two buttons: **Download chat model** and **Check for model update**.
- Default link (built in as `BuildConfig.MODEL_URL`): `https://github.com/DarthBedu/PULSE.exe/releases/latest/download/pulse-base-q4_0.gguf`. Change it at build time with `gradlew assembleDebug -PpulseModelUrl=https://...` and the hash with `-PpulseModelSha256=...` (`BuildConfig.MODEL_SHA256`, empty by default). A link that contains `OWNER/REPO`, is empty, or is not `https://` is refused with "Set the model link first" (or the reason).
- **The GitHub repo must be public**, with a release whose asset is named `pulse-base-q4_0.gguf` (the `latest/download` link always points at the newest release). A private repo answers 404 to the app; the app then says: "Model not found at the link. The GitHub repo must be public and have a release with pulse-base-q4_0.gguf."
- The download uses Android's **DownloadManager**: it handles the 1.1 GB file, resumes after a dropped connection, and shows its own progress notification. Before it starts, the app asks the server for the size (HEAD, following GitHub's redirects; a 1-byte ranged GET if the file host refuses HEAD) and checks free space (about the file size twice, because it is copied once).
- The file lands in the app's external files folder, is checked (starts with `GGUF`, at least 100 MB, SHA-256 when given), then copied to `filesDir/models/pulse-base-q4_0.gguf` (the path chat already uses) and the download copy is deleted. The new model loads on the next chat.
- Status in the dialog: queued, paused (waiting for Wi-Fi or a network), downloading N%, verifying, ready, or failed with the reason. The button turns into **Cancel download** while one runs. A download that finishes while the app is closed is checked at the next app start.

### First launch: the download starts by itself (0.8.1-standalone, versionCode 10, 2026-11-15)
- **Start order in `MainActivity.onCreate`:** fresh-start check, log start, then the download (`setUpDownloader`, `downloadAtStart`), then the WebView and the first page (intro or setup), then the store check. `downloadAtStart` runs on a background thread: it first looks at a download kept from before (`resumeOnLaunch`), then starts one if `ModelDownload.shouldAutoStart` says so: no file in `filesDir/models/pulse-base-q4_0.gguf`, nothing queued or running, no earlier download made ready, the player did not press Cancel, the link is usable, and no retry wait is running. The first screen is not held up.
- **Background:** the transfer is Android's DownloadManager (a system service, not tied to the activity): it goes on with the app closed or the screen off. Its id is kept in SharedPreferences. At every start the app asks DownloadManager for that id: running, waiting or paused is followed again (log `resumed`); finished is verified and moved; failed is counted; gone (removed in the system's download list) is forgotten and started again. The verify (GGUF header, at least 100 MB, SHA-256 when given) and the move to `filesDir/models/` happen when the app next runs (not in the background).
- **Status strip:** a thin native strip above the pages (no page file changed) shows "Downloading the chat model: N%", paused (waiting for Wi-Fi or a network), "Checking the chat model...", "Chat model ready" (for 8 s), or "Chat model download stopped. Long-press Home for the reason." It is hidden when there is nothing to say. Chat before the model is ready answers with the pages' usual "My model file is not loaded yet" line (the phone answers as offline), not an error.
- **Mobile data:** when the phone is on mobile data while the download runs, the strip adds: "The chat model (1.1 GB) is downloading now. On mobile data this may use part of your plan." and a **Wi-Fi only** switch (it stays while Wi-Fi only is on, so it can be turned off again). The switch and **Allow mobile data** in settings are the same setting. DownloadManager cannot change the rule of a running download, so changing it starts the download again under the new rule: what was fetched so far is lost.
- **Retry:** a failure (404 or other HTTP error from the size check, a DownloadManager failure, no space, a bad file) is counted and the next try waits 2, 6, 18, 54, 162 min, then 6 h at most. It tries again when that wait is over and the network comes back (`ConnectivityManager.NetworkCallback`, needs `ACCESS_NETWORK_STATE`), or at the next app start, or on a timer while the app is open. Never a tight loop. It stops trying by itself after 8 failures in a row or 2 bad files (each costs a full 1.1 GB); **Download chat model** in settings starts over. The reason is in the settings status. No network at the first start is not a failure: DownloadManager waits for one.
- **Never again by itself** after a successful download: a newer model comes only through **Check for model update** or **Download chat model**. After **Cancel download** it does not start by itself until the player taps Download.
- **Log:** automatic start (first or retry), started (size, network rule), progress 25, 50 and 75%, resumed, verified and moved, failed with a reason code only (for example `http404`, `dm1004`, `sha_mismatch`, `no_space`), network rule changes. Never the link or a query string.

### Network
- **Wi-Fi or mobile data**, both allowed by default (boss, 2026-11-15); not while roaming. With **Allow mobile data** ticked, the dialog shows: "This is a 1.1 GB download. Mobile data may cost money." Untick it for Wi-Fi only.
- The `INTERNET` permission is back, used only by the app's own code for this download and the update check. The pages still never reach the network: every page request to another host is refused (`WebGuard`, log `blocked a request to another host`).

### Update check
**Check for model update** asks the server for the file size and the ETag or Last-Modified and compares them with the model on the phone (and with what the server said when it was downloaded). If they differ it offers **Download** or **Not now**. It never downloads by itself. A model picked from a file is compared by size only.

### Offline way (kept)
**Chat model file** still copies a GGUF picked from the phone (for example from Download after a USB copy), as in Phase C. It uses the Storage Access Framework. On Android 12 and older the app asks once for `READ_EXTERNAL_STORAGE` (some older phones need it to read Download), then opens the picker whatever the answer.

### Permissions now
`INTERNET`, `READ_EXTERNAL_STORAGE` (Android 12 and older, `maxSdkVersion 32`), `POST_NOTIFICATIONS`, `USE_EXACT_ALARM`, `SCHEDULE_EXACT_ALARM` (`maxSdkVersion 32`), `RECEIVE_BOOT_COMPLETED` (plus androidx's own `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`). Checked with `aapt2 dump permissions`. **Not** `MANAGE_EXTERNAL_STORAGE` ("all files access"): it is not needed (export, import and the picker use the Storage Access Framework) and Google treats it as a high-risk permission.

### New log fields
- At app start (`device info:`) and as `# ` lines under the header of every exported log: phone (`Build.MANUFACTURER`, `Build.MODEL`); processor (`Build.SOC_MANUFACTURER` and `Build.SOC_MODEL` on Android 12+, else `Build.HARDWARE`), core count, max MHz per core from `cpuinfo_max_freq` (equal neighbours grouped, "not readable" if blocked), supported ABIs; RAM total and available and the low-memory flag (`ActivityManager.MemoryInfo`); free space in the app's storage; the model file's name and size (never a path).
- At each model load: `chat model load RAM: available before N MB, after N MB, load N ms`.
- Download lines: started (size, network, SHA given or not), each state change, verified and moved (MB, seconds), failures with the reason; update check result. Never the link, never chat text or anything typed.

### Checked (PC only)
`gradlew test assembleDebug --offline`: build OK, 52 unit tests pass (new `ModelDownloadTest`: placeholder and link checks, SHA-256 format, GGUF header, SHA-256 verified while copying a temp file (match, mismatch, not GGUF, too small), update decision by size, ETag and Last-Modified, 404 and other failure texts, the hardware info formatter with fake values, the export header, RAM and load time logged as numbers; `StandaloneTest` now checks INTERNET and READ_EXTERNAL_STORAGE are declared, no all-files access, and the page guard still blocks other hosts).

### Not verified
- No phone test: DownloadManager, its notification, resume, Wi-Fi or mobile data, the verify and move, the RAM and CPU readings, and the READ_EXTERNAL_STORAGE prompt are not tried on a device.
- No real download: the GitHub repo is private (404) and has no release with the model yet. HEAD behaviour of GitHub's file host is not tried.

### Checked for 0.8.1 (PC only)
`gradlew test assembleDebug --offline`: build OK, 80 unit tests pass (5 new in `ModelDownloadTest`: the start decision, the resume decision and DownloadManager's status values, the retry backoff and give-up rule, the network rule and the mobile line, progress steps and the strip text; `StandaloneTest` now expects `ACCESS_NETWORK_STATE`). `aapt2 dump badging`: versionCode 10, versionName 0.8.1-standalone. APK `dist\PULSE-debug.apk`, 13,065,446 bytes. Not verified: no device, no real download, nothing on mobile data, the network callback and the strip on a phone.

## Memory (2026-11-15, version 0.8-standalone, versionCode 9)
Code: `PhoneMemory.kt` (plain Kotlin, tested on the PC), wired in `PhoneBridge.kt` (`/recall`, `/memory`, `/memory/add`, `/memory/edit`, `/memory/forget`, `/export`, `/import`), `PhoneChat.kt` and `MainActivity.kt` (the chat path). Tests: `MemoryTest.kt`.

### What is extracted
- After each Talk message (on a low-priority thread, after the reply has started), simple patterns, no model, pick out short statements about the player in English, Malay and Cantonese: name, work and workplace, shifts, sleep and wake times, where they live, people named (wife, friend, cat...), likes and dislikes, favourites, routines ("I usually...", "every day", "setiap hari", "每日"), goals and help wanted, birthdays and dates, "I have 2 cats".
- Each fact has a **kind** (fact, preference, routine, person, goal), a **subject** (name, work, sleep, pref:durian, person:wife...), a **confidence** (0.5 to 1), a **source** (the chat turn id, `chat:<time>-<n>`, never text), times, a seen count and pinned (facts the player saved on purpose: "note: ...", "+ Remember", Agent > Memory). Only the statement is kept, at most 200 characters ("The user works as a train controller."). The chat itself is never stored.
- Questions, "remind me ...", "if I ..." and small talk are not facts. The same thing said again updates the old row (seen + 1). A new value for the same subject ("No, I work as a teacher", a like that became a dislike) replaces the old one; the old row is kept, marked `superseded`. "That's wrong" on its own takes back the newest chat fact if it was learned in the last 10 minutes.
- The second pass with the phone model (JSON facts) is **not built** (`MODEL_PASS = false`): it would cost seconds per reply and was not measured.

### What is never stored
Passwords, PINs, OTP and security codes, card, IC/MyKad, passport, bank account and phone numbers (any run of 10+ digits), API keys and long tokens, in English, Malay and Chinese wording. Such a sentence is skipped and the log gets only `memory: skipped sensitive n=1`. Saving one on purpose (`note: my PIN is ...`) answers HTTP 400 "I don't keep passwords, PINs, card, ID, account or phone numbers." (the Talk page shows its general "can't read my memory" line for that; its wording is the page's).

### How recall works
- `GET /recall?q=` returns `{results: [{source, kind, text, score}]}`, best first (the page uses `text`, as before). The **Core** profile lines (the intro's name, work, sleep, help) always come first (kind `profile`, score 99).
- Then active facts and notes that share words with the message: English and Malay words (simple plural cut, stop words removed), Chinese characters and character pairs, and a few cross-language groups (work/kerja/返工, sleep/tidur/瞓覺, wife/isteri/老婆, cat/kucing/貓...). Score = 2 x keyword overlap + recency (30-day decay) + kind weight + 1 if pinned + 0.5 x confidence. At most **6 items and 800 characters**. Up to 2 rating lessons are listed too (kind `lesson`).
- In Talk's prompt, the page's "Facts about the user" block is replaced by `Things you know about the player (only use if relevant):` and those items as bullet lines (Core lines already in the profile block are not repeated). A fixed line goes before the profile block (so the start of the prompt stays the same and the phone can reuse it): never mention a memory database, name the few relevant things honestly when asked, never invent a memory. Battle comments are not changed.
- Over 200 active facts, the pinned, the 100 newest and the 100 best stay active; the rest are marked `archived` (kept, listed in Agent > Memory and in backups, not sent).

### Forget
- "forget that", "forget about my old job", "can you forget that I like durian", "lupakan pasal ...", "唔好記住 ...", "忘記 ...". The page's own forget (asks first, then `/memory/forget`) still works; a forget the page does not catch is done on the phone before the reply, and she is told to confirm it in one short line. The fact and its older values are marked `forgotten` (out of recall, out of backups). "Don't forget ..." is not a forget.

### Backup and restore
- Long-press Home > **Export notes**: the export folder now also has `PULSE-Memory-backup.md`: front matter, a readable list of the facts in use, the lessons, then one JSON line with everything (facts with kind, subject, confidence, status and history, every note including the profile, the rating records).
- **Import notes** on a folder with that file: notes as before, then the backup: missing notes are added (an existing note is replaced only by a newer copy), missing facts are added with their history, rating records too. Nothing is deleted; importing twice changes nothing. The backup file is never imported as a note. Keep the file private: it holds what PULSE knows about the player.

### Persistence and the migration rule
- `pulse.db` is in the app's private storage, `allowBackup="false"`. An update (`adb install -r`, or installing the new APK over the old) keeps it. It is lost only by uninstalling, clearing app data, or an install signed with a different key (debug builds are signed with this PC's debug key: a build from another PC would need an uninstall first).
- Fresh start: the delete now runs only on a phone that never wrote the marker (`standalone-1`, written by 0.5 and later) **and** whose `pulse.db` is not schema 2 or newer. Any marker, even a different one, means never again. `PulseData.freshStart`, tested twice in a row.
- Schema version 2 (`schema_version` table). The steps are numbered in `PhoneStore.MIGRATIONS`. Rule for the next build: never change a shipped step; add step 3 at the end (ADD COLUMN with a DEFAULT, CREATE ... IF NOT EXISTS, UPDATE). All steps and their version rows run in one transaction. Step 2 added kind, subject, confidence, source, status, pinned, seen and superseded_by to `facts` and turned old `[profile] ` facts into pinned facts.

### Checked (PC only)
`gradlew test assembleDebug --offline`: build OK, 75 unit tests pass (15 new in `MemoryTest`: extraction in the three languages, secrets skipped and counted with no text in the log, duplicates merged, corrections superseding, recall ranking in three languages, the 6-item and 800-character budget, Core always, the labelled block and rules in the prompt, forget in chat and through the bridge, archiving over 200, a schema-1 database file migrating and not migrating twice, backup round trip with the same facts, the export and import routes, the fresh-start guard). APK `dist\PULSE-debug.apk`, 13,049,014 bytes.

### Not verified
- No phone test: the chat-path hook, the learn thread, the export and import with the real folder picker, the migration of the boss's real 0.7 database, and the Android regex engine running these patterns (only checked for the known bad flags).
- The patterns miss many phrasings (slang, typos, mixed Malay-English, long sentences, Cantonese without the usual verbs, names written in lower case after "my wife"). The boss should say things in his own words and then check Agent > Memory.

## Retro look and colour schemes (2026-11-18, version 0.9.5-standalone, versionCode 18)
- **Colour scheme** in settings (long-press Home): Amber terminal (default), Game Boy green, Synth dusk. Saved on the phone
  (prefs key `colour_scheme`); the pages get it as `window.PULSE_PALETTE` (document-start script) and the open page
  changes at once. The pages' colours live in `nav.js` (PTHEME); `Retro.kt` keeps a copy for the native settings box and
  the reset dialog (monospace, square 2 px frames, palette colours). `RetroChirpTest` checks the copy matches nav.js.
- Persona field **chirp** (soft, classic, bright, low, robo, bubble; unknown or missing = classic) in `PhoneBridge.cleanPersona`.
- New top-level pictures `iris_px_<direction>.png` (8 turns of IRIS's pixel model) go into the APK with the other images.
- Checked: 100 unit tests, assembleDebug; not installed (wireless ADB timed out on 2026-11-18).

## Character creator (2026-11-18, version 0.9.6-standalone, versionCode 19)
- New page script `agent_look.js` (in `webPages`) and a new copy task `copyCreatorArt`: every `.png` and `.json` in
  `C:\Work\pulse\art\creator\` goes into the APK as `assets/art/creator/...` (the pages load `art/creator/parts.json`).
  New creator parts dropped in that folder come along at the next build.
- Persona field **avatar** (optional object: body, face, hair, outfit, skin, hairColor, eyes, outfitColor; each an id
  `[a-z0-9_-]{1,24}`) in `PhoneBridge.cleanPersona`; unknown fields and bad ids are dropped; no avatar = the base look.
  `CreatorLookTest` checks it, including the Developer reset.
- Checked: 105 unit tests, assembleDebug (APK 13.2 MB, md5 54ce9311); not installed (wireless ADB timed out again).

## 0.9.7 (2026-11-19): Home hub, Story log, Library sort
- Version 0.9.7-standalone, versionCode 20; web cache pulse-v63. New page script `story_log.js` (in `webPages`), new
  image `ui_sprites.png` (copied with the other top-level PNGs; built by `tools/build_ui_sprites.py`).
- Native: GET /notes takes `sort` (updated, created, title, tag, links) and `order` (asc, desc); each list item has
  `links` (links out plus links in). Game save: new optional `story.log_seen` (scene ids seen; story op `log_seen`).
  The golden replay ignores phone-only fields (`PHONE_ONLY` in PhoneGameTest); "Buster Power" is "Pulse Power" in the
  shop and in game-golden.json.
- Checked: `gradlew testDebugUnitTest --offline` 110 tests pass (new StoryLogTest); `assembleDebug --offline` OK;
  APK md5 83eafa12, 13,201,742 bytes. Installed on the S24+ with `adb connect 192.168.100.115:5555` then
  `adb -s 192.168.100.115:5555 install -r` (Success; versionName 0.9.7-standalone; save and model kept).

## 0.9.8 (2026-11-19): Main, Shop, Tokens, persona cost
- Two new web files in `webPages` (build.gradle.kts): `shop.html` (the Shop tab) and `prompts.js` (Battle Prompt words, the
  List / Grid view and the detail popup, the Token helper). sw.js cache pulse-v64 lists them too.
- `MainActivity.PAGES` has `shop.html`. The settings box opens with a long-press on the **Main** tab (was Home; same file index.html).
- `PhoneBridge(devOn = ...)`: MainActivity passes the Developer switch, so the game save knows persona changes are free then.
- New game ops: `persona` (the 1000 Token persona change) and `ui` (view_mode). Unit test: PersonaFeeTest.
- Build and install steps unchanged. Checked: 117 unit tests, assembleDebug; not installed (wireless ADB timed out).

## 0.9.8b (2026-11-19): Main wording
- Version 0.9.8b-standalone, versionCode 22; web cache pulse-v65. Text only: the last "long-press Home" hints say Main; the buy message says "win a fight". Build and install steps unchanged. Checked: 117 unit tests, assembleDebug (APK md5 cf52afac); not installed (wireless ADB timed out).

## 0.9.9 (2026-11-19): roles, app tour, virus alert, audio, text speed
- Version 0.9.9-standalone, versionCode 23; web cache pulse-v66. No new web files (all new code is in nav.js, index.html, battlenet.html, pulse.html, agent.html, bn_story.js, story_log.js).
- Game save: new optional fields `story.tour_done` (old saves with setup done: true) and `locked_items` (virus locks; old saves: empty). Op `later` takes `lock: true`; op `story` takes `tour_done`. Unit test: RolesTourTest. The golden replay ignores the new phone-only fields.
- Build and install steps unchanged. Checked: 122 unit tests, assembleDebug (APK md5 c62edfaa, 13,232,507 bytes). Installed on the S24+ over wireless ADB (Success; versionName 0.9.9-standalone).

## 0.9.10 (2026-11-19): tutorial flow, tutorial pause, alert portrait, audio
- Version 0.9.10-standalone, versionCode 24; web cache pulse-v67. No new web files (the audio engine is in nav.js). No Kotlin change; one new unit test (DevResetTest: the reset clears story.tour_done).
- Build and install steps unchanged. Checked: 123 unit tests, assembleDebug (APK md5 08185963, 13,241,267 bytes). Installed on the S24+ over wireless ADB (Success; versionName 0.9.10-standalone, versionCode 24).

## 0.9.11 (2026-11-19): Battle Prompts used up, no health action, IRIS help, 11 colour schemes
- Version 0.9.11-standalone, versionCode 25; web cache pulse-v68. No new web files. New tool `tools\check_palettes.py` (contrast of every scheme).
- Game: new op `use` {name} (one copy off at the cast), op `buy` takes `qty` (1, 5, 10), op `ui` takes `palette`; new optional save field `palette`; an old save with a list of prompt names gets 3 of each once. New economy (prices, rewards, start bag); `PhoneGame(classic = true)` keeps bridge.py's numbers for the golden replay.
- App: JS interface `PulseBridgeNative.setPalette(id)` (saves the scheme in the phone settings, next pages get it before the first paint); `Retro.kt` has the 11 schemes (the long-press Main box lists them all).
- Build and install steps unchanged. Checked: 130 unit tests (new PromptUseTest, 7), assembleDebug (APK md5 32cae9a0, 13,273,295 bytes). Installed on the S24+ over wireless ADB (Success; versionName 0.9.11-standalone, versionCode 25).

## 0.9.12 (2026-11-19): Phase 1 (juice, reduce motion, default PULSE, quarantine, five-beat intro, funnel log, text speed)
- Version 0.9.12-standalone, versionCode 26; web cache pulse-v69. No new web files (new code in nav.js, battlenet.html, index.html, bn_story.js, story_log.js, agent.html, pulse.html, shop.html).
- Game save (all optional, old saves load): `quarantine` {enc, at}, `reduce_motion`, `virus_alerts`, `tips_seen`, `funnel`, `story.first_action` (old saves with setup done: true), `locks_released` (count). `locked_items` is emptied on load and never sent to the pages. New setup step `action` (between sleep and help; the classic bridge.py order skips it). New ops: `quarantine` {use}, `funnel` {ev, step}; `later` takes `quarantine: true` (an old `lock: true` means the same); `story` takes `first_action: true`; `ui` takes `reduce_motion`, `virus_alerts`, `tip_seen`; `offer` answers `alert` (false: one alert a day already, or Virus alerts off).
- MainActivity: the Developer section shows the funnel log table and a Copy button (reads GET /game on the phone; nothing is sent anywhere).
- Unit tests: new Phase1Test (6), RolesTourTest lock tests replaced by migration tests; PhoneGameTest PHONE_ONLY has the new fields.
- Build and install steps unchanged. Checked: 134 unit tests, assembleDebug (APK md5 10065c8f, 13,284,143 bytes). Installed on the S24+ over wireless ADB (Success; versionName 0.9.12-standalone, versionCode 26).

## 0.9.13 (2026-11-19): Phase 2 (telegraphs, tags and combos, weaknesses, elite, real-life fuel, daily encounter, bank, Rest)
- Version 0.9.13-standalone, versionCode 27; web cache pulse-v70. No new web files (new code in nav.js, battlenet.html, index.html, pulse.html, prompts.js, shop.html, agent.html, bn_story.js).
- Database schema step 3: `todos.weight` (TEXT, default 'normal'). Game save: new optional field `p2` and per-day fuel counters (office\PHASE2-NOTES.md). New ops: open, claim, rest, daily, charges, hint; `use` takes `mode`.
- Removed: the `/health` route (GET and POST) and its storage code; old health rows stay in the table, unread.
- Build and install steps unchanged. Checked: 144 unit tests (`gradlew testDebugUnitTest --offline --rerun-tasks`), assembleDebug (APK md5 914fc00b, 13,325,191 bytes). Installed on the S24+ over wireless ADB (Success; versionName 0.9.13-standalone, versionCode 27).

## 0.9.14 (2026-11-20): reminder times, loadouts, Combos guide
- Version 0.9.14-standalone, versionCode 28; web cache pulse-v71. No new web files. New Kotlin file `Loadouts.kt`.
- Reminders: short ones (15 min or less) use `AlarmManager.setAlarmClock` when exact alarms are allowed (`ReminderPlan`);
  JS interface `alarmInfo()` and `openAlarmSettings()`; `POST /remind` takes `delay_min`. Permissions unchanged.
- Game save: optional field `loadouts`; new ops `loadouts`, `buy_set`. Unit tests: LoadoutTest (8), ReminderTimeTest (3).
- Node test for the reminder parser: `node tools\test_remind_time.js` (not part of the APK).
- Build and install steps unchanged. Checked: 155 unit tests, assembleDebug (APK md5 ec387243, 13,340,995 bytes).
  Installed on the S24+ over wireless ADB (Success; versionName 0.9.14-standalone, versionCode 28).
