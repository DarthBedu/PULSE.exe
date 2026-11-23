# Putting the chat model on GitHub so the app can get it on any phone

The model file (`pulse-base-...-q4_0.gguf`, about 1.1 GB) is too big to keep in a normal GitHub repo:
- Normal repo files: 100 MB limit.
- Git LFS: the free plan has 1 GB of storage and 1 GB of downloads a month, which is too small for this file.
- **GitHub Releases: each file can be up to 2 GB, and downloads are free and unlimited.** Use this.

The app downloads from a **public** repo without signing in. A private repo would need a GitHub token inside the app, which anyone could pull out of the APK. So:

**Recommended:** a separate **public** repo, for example `pulse-models`, that holds only the model releases. Your code stays private (or not on GitHub at all).
Before making it public, note:
- The model is Qwen3-1.7B (Apache 2.0) tuned on written, invented examples only. It holds no personal data.
- Anyone with the link can download it.

## One-time setup (on the GitHub website)
1. github.com → **New repository** → name `pulse-models` → **Public** → tick "Add a README" → Create.
2. Open the repo → **Releases** (right side) → **Draft a new release**.
3. **Choose a tag:** type `model-v4-ep1` → Create new tag.
4. **Title:** `PULSE model v4 epoch 1`.
5. Drag in the file `C:\Users\haika\pulse-train-env\out\pulse-base-1.7b-v4-q4_0.gguf`, **renamed to `pulse-base-q4_0.gguf`**.
   (The app always asks for that exact name.)
6. Tick **Set as the latest release** → **Publish release**.

Your app link is then (change OWNER to your GitHub user name):
```
https://github.com/DarthBedu/PULSE.exe/releases/latest/download/pulse-base-q4_0.gguf
```
"latest" always points at the newest release, so a phone gets new models without changing the link.

## Link the app (any phone)
- Claude builds the APK with the link built in. Tell Claude your GitHub user name and repo.
- Or, in the app: long-press **Home** → **Download chat model** → paste the link → Download.
  It downloads over Wi-Fi or mobile data, checks the file and puts it in place.
- **Check for model update** compares the size and version of the file on GitHub with the one on the phone. It never downloads by itself.

## After every training (the rule)
Every trained model that passes its test is uploaded as a new release with a new tag (`model-v4-ep3`, `model-v5`, ...).
- With the GitHub CLI (once: install it, then run `gh auth login` and sign in):
  ```
  .\tools\publish_model.ps1 -Repo DarthBedu/PULSE.exe -Model C:\Users\haika\pulse-train-env\out\<new>-q4_0.gguf -Tag model-v5
  ```
  The script checks the file, renames it to `pulse-base-q4_0.gguf`, writes the SHA-256 into the release notes and `model-latest.txt`, and publishes it as the latest release.
- Or the same steps on the website as above, with a new tag.
