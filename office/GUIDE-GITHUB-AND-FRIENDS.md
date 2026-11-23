# PULSE: GitHub setup and sharing the app with a friend (A to Z)

Who needs what:
- **You (the owner):** a GitHub account, to upload the model file once per training.
- **Your friend:** no GitHub account, nothing to sign up for. Only the APK file and Wi-Fi.
  The app downloads the model from your public GitHub link by itself, without signing in.

---

## Part 1: You, one time only (about 20 minutes)

### A. GitHub account
1. Go to **github.com** → **Sign up** (skip this if you already have an account).
2. Use your email, choose a password and a user name. Write the user name down: it goes in the link.
3. Confirm the code GitHub sends to your email.
4. Recommended: **Settings → Password and authentication → Enable two-factor authentication**.

### B. A public repo just for the model
1. Top right **+** → **New repository**.
2. **Repository name:** `pulse-models`.
3. Choose **Public**. Public means anyone with the link can download. The model holds no personal data: it is Qwen3-1.7B (Apache 2.0 licence) tuned on invented examples.
4. Tick **Add a README file** → **Create repository**.
5. Your code does **not** go here. This repo holds the model only.

### C. Upload the model as a release
1. On the PC, copy `C:\Users\haika\pulse-train-env\out\pulse-base-1.7b-v4-q4_0.gguf` and **rename the copy to `pulse-base-q4_0.gguf`**. The app always asks for this exact name.
2. In the repo on github.com: right side **Releases** → **Create a new release** (or **Draft a new release**).
3. **Choose a tag** → type `model-v4-ep1` → **Create new tag**.
4. **Release title:** `PULSE model v4 epoch 1`.
5. Drag `pulse-base-q4_0.gguf` into the box "Attach binaries". Wait until the upload bar finishes (1.1 GB takes a while; keep the page open).
6. Tick **Set as the latest release** → **Publish release**.

### D. Your app link
```
https://github.com/DarthBedu/PULSE.exe/releases/latest/download/pulse-base-q4_0.gguf
```
Test it: open the link in a private browser window, not signed in. The download should start.
Then tell Claude your user name. Claude builds the APK with this link built in, so your friend never types anything.

---

## Part 2: Sharing the app with your friend

### E. You send two things
1. The APK file `PULSE-debug.apk`, by WhatsApp, Telegram, Google Drive or a USB cable.
2. These instructions (Part 3), or just this file.

No model file needs to be sent: the app downloads it from GitHub.

### F. Good to know before sharing
- It is a test build ("debug"), not from the Play Store, so Android shows warnings. That is normal.
- Everything stays on your friend's phone: chats, memory, notes and the game. Nothing is sent to you or to anyone. The only internet use is downloading the model file from GitHub.
- The phone needs about **2 GB free storage**, and works best with **8 GB RAM or more**. Older or smaller phones may be slow or may close the chat.

---

## Part 3: Your friend, installing (about 10 minutes plus the download)

### G. Install the app
1. Open the received `PULSE-debug.apk` (in WhatsApp: tap the file, then **Open**).
2. Android says the app is not allowed to install unknown apps: tap **Settings** → turn on **Allow from this source** → go back.
3. Tap **Install**. If **Google Play Protect** warns that the app is unknown: tap **More details** → **Install anyway**. (If it offers to "scan the app", it is fine to let it.)
4. Tap **Open**.

### H. First start
1. The app starts a new game and asks a few setup questions (name, look, persona). Answer them.
2. Allow **notifications** when asked, so reminders can ring.

### I. Get the chat model (once)
1. Use **Wi-Fi or mobile data**. It is a 1.1 GB download, so mobile data may cost money.
2. In the app, **press and hold the Main tab** (was Home) at the top until the settings box opens.
3. Tap **Download chat model**. The link is already filled in → **Download**.
4. A download notification shows the progress (1.1 GB). It continues in the background and resumes if it stops.
5. When it says **ready**, go to **Talk** and send a message. The first reply takes a little longer, while the model loads.

### J. If something goes wrong
- Press and hold the **Home** tab → **Export log** → send the file to the owner.
- The log holds the phone model, processor, RAM and errors. It **never** contains chat text or anything typed.

---

## Part 4: Updates

### K. A new app version
The owner sends a new `PULSE-debug.apk`. Install it over the old one (same steps as G).
Your game, notes and memory stay, unless the owner says the build starts a new game.

### L. A new model after training (owner)
1. Claude converts the new model and names the release (for example `model-v5`). You confirm it.
2. Upload it as in **C**, with the new tag, ticking **Set as the latest release**.
   Or on the PC, once the GitHub CLI is set up: `.\tools\publish_model.ps1 -Repo DarthBedu/PULSE.exe -Model <file> -Tag model-v5`.
3. The link in **D** stays the same: "latest" always points at the newest model.

### M. Friend gets the new model
Press and hold the **Home** tab → **Check for model update** → **Download** if it says there is a newer one. It never downloads by itself.

---

## Limits (2026)
- GitHub release files: up to 2 GB each; downloads are free and unlimited.
- Normal repo files: 100 MB max, so the model cannot go there.
- Git LFS: 1 GB free storage and 1 GB of downloads a month, too small for this file. Do not use it for the model.
