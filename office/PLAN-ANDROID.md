# Plan: PULSE as an Android app (B-1 build, B-2 to B-4 design)

Written 2026-11-13 by an Opus agent. Research and design only: nothing was installed, downloaded or changed.
It follows `office\PLAN-PET.md`, Project B. Read that first.

## The recommendation in short

**Build B-1 as a small hand-written Android app (Kotlin) with a WebView.** A WebView is a browser view inside
an app. The app opens today's pages from the PC over Tailscale, exactly as Chrome does now. It adds one native
part the web cannot do: real Android alarms that ring when the app is closed, the screen is off or the phone was restarted.

Why this one: the tools are already on this PC, it needs no new kind of software (no Node packages, no extra
framework), the pages keep working with no change to how they find the bridge, and the alarm part uses Android's
own alarm system, which is the only thing that fixes "reminders ring only while the page is open".

| What it costs you | Amount |
|---|---|
| New software on the PC | None expected. Android Studio, the Android SDK and a JDK are already here (see below). |
| Downloads on the first build | Gradle (the build tool) fetches the Android library parts the app uses from Google's and Maven's public servers. Size not confirmed; the PC already has 3.5 GB of Gradle cache, part of which may be reused. Nothing about you is sent. Needs your yes. |
| Disk space | The app project itself is small (a few MB of code, my estimate). Build output and any new cache: not confirmed, expect well under the 342 GB free. |
| Money | None. No Play Store account. Installed by cable or Wi-Fi debugging (adb), which Google says stays exempt from its new developer checks. |
| Your time (my estimate) | About 1 hour to turn on developer options and wireless debugging, install, and grant 3 permissions. Then a few days of normal use to see whether alarms really ring. |
| Phone changes | Developer options and wireless debugging on; allow notifications and alarms for the app; battery set to "Unrestricted" and the app kept out of Samsung's sleeping lists. Each needs your yes. |

## What is on this PC today (checked read-only)

| Tool | Status |
|---|---|
| Android Studio | Present: 2026.1.1 (build AI-261.23567.138), in `C:\Program Files\Android\Android Studio`, 3.3 GB. Bundles its own Java 21.0.10. |
| Android SDK | Present: `%LOCALAPPDATA%\Android\Sdk`, 10.2 GB. Platforms android-36, 36.1, 37.1. Build tools 35.0.0, 36.0.0, 36.1.0, 37.0.0. Platform tools 37.0.0. Emulator and one Android 37.1 system image. No separate command-line tools package. |
| `ANDROID_HOME` / `ANDROID_SDK_ROOT` | Not set. Android Studio does not need them. |
| adb (talks to the phone) | Present inside the SDK (`platform-tools\adb.exe`, version 1.0.41 / 37.0.0), not on PATH. |
| JDK (Java) | Present: Microsoft OpenJDK 17.0.19, set as `JAVA_HOME`. |
| Gradle | Not on PATH (not needed: each project brings its own "wrapper"). Gradle 9.3.0 and 9.6.1 are already cached in `%USERPROFILE%\.gradle`. |
| Node / npm | Present: Node 24.14.0, npm 11.9.0. Not needed for the recommended route. |
| Bubblewrap | Not present. |
| Emulator images | `%USERPROFILE%\.android` holds 14.3 GB, mostly two virtual phones. Not needed; you test on the real phone. |
| Syncthing | Present on the PC (installed with winget, started by the supervisor). |
| Tailscale | Present, 1.104.5. |

## The four routes compared

| | Trusted Web Activity (Bubblewrap) | Capacitor app | Hand-written Kotlin WebView app | Stay a PWA |
|---|---|---|---|---|
| What it is | A thin app that opens your site in Chrome, full screen | A framework that puts web pages inside an app, with plugins for native features | A small app you own completely: a WebView plus a few Kotlin files | What you have now |
| Tools on Windows | Node 18+, JDK 17, Android command-line tools; Bubblewrap offers to download the JDK and SDK itself ([Bubblewrap CLI](https://github.com/GoogleChromeLabs/bubblewrap/blob/main/packages/cli/README.md)). Sizes not stated there. | Node 22+, Android Studio 2025.2.1 or newer ([Capacitor setup](https://capacitorjs.com/docs/getting-started/environment-setup)). Both already met here. Plus npm packages (size not confirmed). | Android Studio and SDK only. Already here. | Nothing |
| Works with the private Tailscale address | Doubtful. Chrome must verify a file at `/.well-known/assetlinks.json` on the site; `pulse-web.py` refuses paths with a folder today. Older Chrome checked this through a Google server that cannot see your tailnet; a Chromium thread says it moved on-device later, date not confirmed ([Chromium thread](https://groups.google.com/a/chromium.org/g/chromium-dev/c/Ki3TZIGfmTY)). If it fails, a browser bar shows. | Yes, by pointing `server.url` at it, but Capacitor's docs say that setting is "not intended for use in production" ([Capacitor config](https://capacitorjs.com/docs/config)). Bundled pages are the intended way. | Yes. The WebView simply loads the address. Pages can also be bundled later. | Yes (today) |
| Alarms when closed | No. Pages run in Chrome as now. Scheduled web notifications (Notification Triggers) were never shipped; Chrome's own page describes it as an experiment ([Chrome docs](https://developer.chrome.com/docs/web-platform/notification-triggers)); a translated copy says work stopped (not confirmed on the English page). | Yes, through the Local Notifications plugin: exact if `SCHEDULE_EXACT_ALARM` is declared, with `allowWhileIdle` for Doze, but then at most once per 9 minutes per app ([plugin docs](https://capacitorjs.com/docs/apis/local-notifications)). | Yes, with `AlarmManager.setAlarmClock()`, which "the system never adjusts" and which leaves low-power modes to fire ([Android alarms](https://developer.android.com/develop/background-work/services/alarms/schedule)). | No, except through Web Push, which relays through Google's push servers. Ruled out by your rules. |
| Install and update without Play | Sideload the APK; updates must be signed with the same key | Same | Same | Nothing to install |
| What breaks | Little in the pages, but nothing gained for reminders | Remote-URL mode is unsupported for real use; bundled mode breaks `location.origin` addressing (see "Pages inside the app") | WebView lacks some browser features (see below); you maintain a little Kotlin | The daily gap stays |

**Verdict.** The TWA gains nothing for reminders and may not verify on a private address. Staying a PWA cannot fix
the gap without a third-party push service. Capacitor would work, but it adds Node, npm packages and a plugin layer, and its
remote-page mode is officially unsupported. The Kotlin app does the one native job directly, with tools already installed.

## Android rules that matter for alarms (all routes that have them)

- **Exact alarm permission.** Apps targeting Android 13+ declare `SCHEDULE_EXACT_ALARM` (you grant it in Settings, it
  is off for fresh installs) or `USE_EXACT_ALARM` ("granted automatically", "cannot be revoked by the user", meant for alarm and
  reminder apps). Google Play limits who may use `USE_EXACT_ALARM`; that policy is about Play, and this app never goes there.
  If `SCHEDULE_EXACT_ALARM` is revoked, Android cancels all future exact alarms
  ([Android alarms](https://developer.android.com/develop/background-work/services/alarms/schedule)).
  Plan: declare `USE_EXACT_ALARM`, and check `canScheduleExactAlarms()` on every start anyway.
- **Restart.** "By default, all alarms are canceled when a device shuts down." The app must listen for
  `BOOT_COMPLETED` and set them again, which only works after you have opened the app once (same page).
- **Notification permission.** On Android 13+ notifications are off for a new app until you allow them
  ([notification permission](https://developer.android.com/develop/ui/views/notifications/notification-permission)).
- **Alarm screen over the lock screen.** This uses the full-screen intent permission. On Android 14 it is on by default at
  install; the Play Store removes it for non-alarm apps, and phone makers decide which apps qualify
  ([AOSP: full-screen intent limits](https://source.android.com/docs/core/permissions/fsi-limits)). For a sideloaded app it
  should stay on; my inference, test it. The app checks `canUseFullScreenIntent()` and falls back to a loud notification.
- **Samsung.** One UI puts apps you have not opened for a while into "sleeping" or "deep sleeping" lists, where background work,
  including alarms, stops; it can re-add apps after updates. Fix: battery "Unrestricted", add the app to "Never sleeping apps",
  turn off "Put unused apps to sleep" ([dontkillmyapp: Samsung](https://dontkillmyapp.com/samsung), a community site, not Samsung's
  own docs; it has no S24 or One UI 7+ section). Whether `setAlarmClock()` alarms survive Samsung's lists is not confirmed; the first test checks it.

## The B-1 build, step by step

Each step is for the supervisor to carry out later. **[YES]** = needs the owner's yes first.

1. **[YES]** Owner agrees to the plan, and to the decisions at the end of this file.
2. Create a new Android Studio project in its own folder, for example `C:\Work\pulse-android` (outside the served folder, so
   `pulse-web.py` never serves it). Kotlin, one empty activity, minimum SDK 26, compile and target SDK 36 (already installed).
3. **[YES]** First Gradle sync and build. This downloads AndroidX libraries (size not confirmed). Nothing else is installed.
4. Write the app (about 300 to 500 lines of Kotlin, my estimate):
   - `MainActivity`: a full-screen WebView with JavaScript, DOM storage and media allowed. On first run it asks for the PULSE address
     and keeps it in the app's private storage (the address is never written into the code). Links to other sites open in the browser.
   - WebView helpers the pages need: microphone permission (the page uses `getUserMedia`), the file chooser (document upload), and
     back-button handling.
   - `IrisAndroid`, a small JavaScript interface the page can call: `setReminders(json)`, `ringHandled(id, action)`, `isApp()`.
   - `AlarmStore`: the phone's copy of pending reminders (id, time, text, kind) in a small JSON file in app storage.
   - `AlarmScheduler`: one `setAlarmClock()` per reminder; cancels ones no longer listed.
   - `AlarmReceiver`: when an alarm fires, posts a high-priority notification on an "Alarms" channel with alarm sound, vibration,
     Snooze 10 min and Done buttons, and a full-screen alarm screen if allowed.
   - `BootReceiver`: sets all stored alarms again after a restart, an app update, or when alarm permission changes.
   - `SyncWorker` (WorkManager, every 15 minutes, the minimum allowed): when the PC is reachable, fetches `/bridge/remind`
     and sends any queued Done or Snooze actions.
5. Signing: create one private signing key for the app on the PC, kept out of the vault and out of any synced folder,
   with a backup on a USB stick. Every update must be signed with it, or Android refuses the update.
6. Page changes (small, in `pulse.html`, done by whoever owns that file at the time):
   - If `window.IrisAndroid` exists, call `IrisAndroid.setReminders(remItems)` at the end of `loadReminders()`.
   - In the app, the page does not ring by itself and does not call the web `Notification` code; the app rings instead.
     When the app is open at ring time, the app tells the page, which shows the alarm card as today.
   - Done or Snooze tapped on a notification while the page was closed: the app queues it, and the page replays it
     on next open so `gameAward` and `gameEvent` still give the PET game rewards.
   - Bump `CACHE` in `sw.js` so the phone gets the new page.
7. **[YES]** On the phone: Settings, About phone, Software information, tap Build number 7 times (developer options),
   then turn on Wireless debugging. Pair with the PC (`adb pair`, then `adb connect`). Phone and PC on the same Wi-Fi
   or both on Tailscale.
8. **[YES]** Install with `adb install -r app-release.apk`. Google's FAQ: "Apps installed using ADB won't require verification"
   ([developer verification FAQ](https://developer.android.com/developer-verification/guides/faq)).
9. **[YES]** On first open: allow notifications, allow microphone when asked, set battery to Unrestricted, add to Never sleeping apps.
10. Run the first phone test (below). Report results into `PULSE-STATUS.md`.
11. Afterwards, turn wireless debugging off. It is only needed for installs and updates.

### How reminders move from the page to real alarms

- **Who owns the schedule:** `Reminders.md` on the PC stays the single truth. The bridge writes it; the phone keeps only a copy
  of the pending ones so it can ring without the PC.
- **Staying in step:** the copy is refreshed (a) every time the page loads reminders, (b) by the 15-minute background check when the
  PC is reachable, (c) when the app opens. A refresh replaces the whole copy, so a reminder cancelled or edited in Obsidian
  disappears from the phone at the next refresh.
- **When it rings:** the app rings, then tells the bridge `done` (same as the page's `checkDue` does today). If the PC is unreachable,
  that message is queued and sent later.
- **Off the tailnet or PC off:** reminders already copied still ring on time. Snooze works (set again on the phone, sent to the PC
  later). New reminders cannot be set until B-2, because the page needs the bridge. A reminder set or changed on the PC while the
  phone is away rings only after the phone next reaches the PC.
- **Two copies ringing:** in the app the page leaves ringing to the app. Chrome on the phone with the old page open could still ring
  a second time; use only the app once it works.
- **Old code to retire later:** the "Termux reminders" part of `bridge.py` (`termux-notification` fired by Python timers in
  Termux, with `~/avatar/reminders.json`) and `PHONE_BRIDGE` / `REMINDERS_ON` in `pulse.html`. Those timers die whenever Android
  stops Termux, which is why they were paused. The app replaces them.

### First test on the phone

1. The app opens the pet page full screen; chat, to-do and Battle Net work; the owner check still lets the phone in.
2. A 2-minute timer rings with the app open (card shows, no second notification).
3. A 3-minute timer rings with the app swiped away and the screen off; Snooze and Done buttons work from the notification.
4. A reminder 10 minutes out rings after a phone restart (without opening the app first).
5. A reminder rings with Tailscale switched off on the phone; the Done is sent once Tailscale is back (ticked in `Reminders.md`).
6. A reminder cancelled in chat does not ring.
7. Leave a reminder set overnight and one for 3 days later without opening the app (Samsung sleep test).
8. Mic button and document upload still work inside the app.

### What may break inside a WebView

- The web `Notification` API is reported not to work in Android WebView (several older secondary sources; not confirmed from
  official docs). The page's own notification code will be skipped in the app anyway.
- Voice input with `webkitSpeechRecognition` may not exist in WebView (not confirmed; test). If missing, the app can offer Android's
  speech input through `IrisAndroid` later, on-device only if you choose a Samsung or Google on-device voice setting.
- Browser storage (the old Battle Net browser save) does not carry over from Chrome to the app. The game save is already in
  `Game.json`, so little is lost.

## B-2: a copy of the vault on the phone, and sync

**Tool.** Syncthing, already running on the PC with internet discovery, relays and usage reports switched off
(`server\syncthing-private.ps1`). On the phone, the community "Syncthing-Fork" app (F-Droid or its GitHub releases), because the
official Android app was discontinued in late 2024 ([It's FOSS report](https://itsfoss.com/news/syncthing-android-app-no-more/);
primary announcement on the Syncthing forum, not read directly). Free alternatives: plain copying with `adb` (manual), or git
over Tailscale (commits merge line by line but need a git tool on the phone and are clumsy for a hobby setup). Obsidian Sync costs money.

**What a conflict looks like.** Syncthing does not merge text. If both sides change the same file before they meet, the older one
is renamed `<name>.sync-conflict-<date>-<time>-<device>.md` and both copies stay ([Syncthing docs](https://docs.syncthing.net/users/syncing.html)).
Nothing is lost, but one side's change sits in a file nobody reads.

**The rule that avoids it: one writer per file.** The phone never edits the PC's files. It appends events to its own file,
for example `PULSE\Events\phone.jsonl` (one JSON line per change: add to-do, tick, reminder add, health number, log line,
game op). The PC bridge reads new lines and applies them to the real files, then records how far it read. Only the PC
writes the shared files, so there is nothing to conflict on.

How `bridge.py` writes each file today, and what that means:

| File | How it is written now | Conflict risk with two writers | Plan |
|---|---|---|---|
| `Reminders.md` | Whole file rewritten on every add and every tick | High | Phone sends events; PC applies |
| `To-do.md` | Whole file rewritten on add, done, remove; you also edit it in Obsidian | High | Phone sends events; PC applies |
| `Memory.md` | Appends one line; "forget" rewrites the whole file | Medium | Phone sends add and forget events |
| `Health.md` | Appends one dated line | Low, but two appends still conflict | Phone sends events |
| `Daily\YYYY-MM-DD.md` | Appends one timed line | Low, same | Phone sends events |
| `Game.json` | Whole JSON replaced atomically, changed by named ops | High (lost progress) | Phone sends the same ops as events; PC applies them in time order |
| `Feedback\feedback.jsonl` | Appends; an update rewrites | Medium | Phone sends events |
| `Profile.md` | Read only by the bridge; you edit it | Low | Synced as a whole file, newest wins |
| `Documents\` | New uniquely named files | Low | Uploading stays PC-only (reading uses Windows OCR) |

The phone reads the shared files (synced from the PC) to show lists offline, plus its own not-yet-applied events on top.
Note that personas live in `~/avatar` on the PC, outside the vault, so they are not synced unless moved.

## B-3: a model on the phone

**The phone.** Assumed, not confirmed: a base Galaxy S24 (not Plus or Ultra) sold outside the US, Canada and China. Public sources say the base S24 has 8 GB RAM, and
uses the Exynos 2400 outside the US, Canada and China (sources differ on the exact list); the S24+ and Ultra have 12 GB and the Ultra
always uses the Snapdragon 8 Gen 3 ([Wikipedia: Galaxy S24](https://www.wikipedia.org/wiki/Galaxy_S24),
[GSMArena](https://m.gsmarena.com/samsung_galaxy_s24-12773.php); not Samsung's own page). Please confirm in Settings, About phone.

**Realistic ways to run it, all on the phone, nothing online:**

| Way | Notes |
|---|---|
| Google's LiteRT-LM inside the Kotlin app | Google's on-device LLM library, Kotlin API listed as stable ([LiteRT-LM](https://github.com/google-ai-edge/LiteRT-LM)). Models such as Gemma 3 1B, Gemma 3n and Qwen. |
| llama.cpp inside the app | Has an Android Studio sample (`examples/llama.android`) and runs GGUF files, the same format family Ollama uses ([llama.cpp Android](https://github.com/ggml-org/llama.cpp/blob/master/docs/android.md)). CPU speed-ups; no GPU notes for Exynos. |
| llama.cpp in Termux | Builds on the phone; good for a quick test, but Android stops Termux in the background, the same problem the old reminders had. |
| Google AI Edge Gallery app | A ready test app that shows speed. The fastest way to measure your phone before building anything. |

**Publicly reported speeds (not your phone).** All on a Galaxy S24 **Ultra** (Snapdragon), from Google's model cards:

| Model | Size on disk | Decode speed (words come out) | Source |
|---|---|---|---|
| Gemma 3 1B, int4 | 529 MB | 47 to 56 tokens per second (CPU or GPU) | [Gemma3-1B-IT card](https://huggingface.co/litert-community/Gemma3-1B-IT) |
| Gemma 3 1B, int8 | about 1 GB | 24 to 33 tokens per second | same |
| Gemma 3n E2B, int4 | not listed | about 16 tokens per second | [Gemma 3n E2B card](https://huggingface.co/google/gemma-3n-E2B-it-litert-lm) |

I found no trustworthy figures for the Exynos 2400. A token is about three quarters of a word. **None of this is measured on your
phone; it must be tested before anything is promised.** With 8 GB RAM shared with Android and other apps, a 1B to 2B model at 4-bit
(0.5 to 1.5 GB) is plausible. A 4B model like the PC's is likely too slow or likely to be closed by Android; my inference.
Gemma downloads need accepting Google's licence on Hugging Face (an account); Qwen models are an alternative to check.

**Keep PC-only:** Think harder (`qwen3:8b`), brainstorm, partner mode, document reading (Windows OCR), web search, and anything that
reads many notes at once. On the phone: short chat, her comments in Battle Net, and the rule-based tools (which need no model).

## B-4: switching brains, and syncing chat and memory (outline)

- **Switching.** Before each message the app checks the bridge with a short timeout (about 2 seconds). Reachable: PC model.
  Not reachable: phone model, with a small "phone brain" badge so you always know. Never switch in the middle of a reply.
  PC-only features say plainly "needs home PC" when away.
- **Chat away from home.** The phone appends each exchange to its own events file (one writer, as in B-2). The PC reads it at the next
  sync, so the house model can see what you said while away.
- **Memory both ways.** Facts the phone model picks up are sent as "suggested" memory events; the PC adds them through `add_memory`,
  which already drops exact duplicates. The PC's `Memory.md` and `Profile.md` sync to the phone read-only, so the phone model uses the
  same facts. Forgetting is an event too, so it reaches both sides.

## Risks and unknowns

1. **Samsung may still stop alarms** for an app it decides is "sleeping", despite `setAlarmClock()`. Only real use will tell.
2. **Missed sync:** a reminder set or changed on the PC while the phone is off the tailnet does not ring on the phone until it reconnects.
3. **Lost signing key** means uninstalling and reinstalling the app (losing its local data) to update it.
4. **WebView gaps** (voice input, web notifications) are reported, not confirmed; they need a test.
5. **Google's sideloading rules are changing** (worldwide in 2027). ADB installs stay exempt per Google's FAQ today; that could change.
6. **Phone model speed on Exynos** is unknown; B-3 may turn out too slow to be worth it.
7. **Two agents' code meets here:** `pulse.html` changes for B-1 touch the reminder code; schedule them when no one else edits that file.
8. **Mistakes in the event-log design** (B-2) could apply an event twice; each event needs a unique id and the PC must skip ids it has seen.

## Decisions for the owner before B-1 starts

1. **Route: a small Kotlin app (recommended), Capacitor, or stay a PWA?** Recommended: Kotlin app.
2. **May the first build download Android library parts through Gradle (no new programs)?** Recommended: yes.
3. **Install by wireless debugging (adb), which means turning on developer options?** Recommended: yes, and turn wireless debugging off after each install.
4. **Pages from the PC (always current, needs Tailscale) or bundled in the app?** Recommended: from the PC for B-1; bundle only in B-2.
5. **Use `USE_EXACT_ALARM` (no prompt, cannot be switched off by mistake)?** Recommended: yes; it suits a reminder app and the app never goes to Play.
6. **Allow the alarm to show over the lock screen?** Recommended: yes for reminders and timers; notification only if you find it too loud.
7. **When the app is installed, retire the old Termux reminder code?** Recommended: yes, after the first test passes.
8. **Where to keep the signing key backup?** Recommended: a USB stick at home, not in the vault or any synced folder.

## Pages inside the app (for later, B-2)

Bundled pages would load from an app address (for example `https://appassets.androidplatform.net`), so `location.origin` no longer
points at the PC and `BRIDGE` and `OLLAMA` in `pulse.html` would need a configurable base address. `pulse-web.py` would then need
cross-origin headers, which it does not send today. That is why B-1 loads the pages from the PC.
