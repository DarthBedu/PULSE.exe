# How to change the chat model in PULSE (A to Z)

The chat model is the small AI that IRIS talks with. It lives in a GitHub release, and the app downloads it. To change it you train a new one, convert it, upload it, and check it on a phone. Nothing in the app code needs to change if the file name and size stay the same.

Current model: **Qwen3-1.7B, persona-tuned (v4, epoch 1), Q4_0 GGUF, about 1.08 GB**.
Download link (the app uses this): `https://github.com/DarthBedu/PULSE.exe/releases/latest/download/pulse-base-q4_0.gguf`

---

## 1. Decide what changes
- **Same size, better answers** (more training, new examples): steps 2 to 7. No app change.
- **Smaller model** (for example Qwen3-0.6B, about 0.4 GB): steps 2 to 7, plus step 8 (the app's size and RAM check).
- **Bigger model** (for example a 3B or 4B): needs more RAM. Check step 8 first. Many phones will not run it.

## 2. Train on the PC
- Work mode first: stop PULSE and Ollama (`C:\Work\pulse\server\pulsectl.ps1 stop`). Training needs the whole PC.
- Training scripts: `C:\Users\haika\pulse-train-env\` (`train_pulse_base_v4.py` for the 1.7B; copy it and change the base model name for another size).
- Training data: `C:\Work\pulse\office\persona-examples\` (`pulse-base-v4-train.jsonl`, held-out test `pulse-base-v4-heldout.jsonl`). Written examples only. No personal data, ever.
- Check the held-out loss after each epoch (the script prints it). Keep the epoch with the lowest held-out loss. Stop early if it rises.
- Log results in `C:\Work\pulse\office\MODEL-TESTS.md` as a new Round.

## 3. Test before you publish
- Run `eval_heldout_v4.py` (in `pulse-train-env`) against the new adapter: held-out loss, sample replies, tags, language.
- Check replies are complete (not cut after a word), follow the persona, and do not claim to set alarms.
- If it passes, go on. If not, change the data or epochs and train again.

## 4. Convert to a phone file (Q4_0 GGUF)
- Merge the adapter into the base model: `merge_pulse_base_v4.py <adapter folder>` (writes a full model folder).
- Make the 4-bit file: `make_q4.py` in `pulse-train-env` (writes `out\<name>-q4_0.gguf`). It checks the file header and tensor count.
- Keep the file name pattern: `pulse-base-<name>-q4_0.gguf`.

## 5. Publish on GitHub
- Confirm the new tag with the owner (for example `model-v5`).
- Use the script (after `gh auth login` once):
  ```
  .\tools\publish_model.ps1 -Repo DarthBedu/PULSE.exe -Model C:\Users\haika\pulse-train-env\out\<file>.gguf -Tag model-v5
  ```
  The script renames the file to `pulse-base-q4_0.gguf` and records its SHA-256.
- **Or on the website:** Releases → Draft a new release → new tag → attach the file, renamed to `pulse-base-q4_0.gguf` → **Set as the latest release** → Publish.
- The app link always points to the latest release, so phones get the new model without an app update.
- Check the link works in a private window: `https://github.com/DarthBedu/PULSE.exe/releases/latest/download/pulse-base-q4_0.gguf` should start a download.

## 6. Keep the file name and size in step with the app
- The app checks the GGUF header and the size. If the size changes a lot, check the app's expected size in `ModelDownload.kt` and the settings text ("1077 MB"), and update them.
- If the model needs a different chat template (not Qwen3), `PhoneChat.kt` and `PulseLlm.kt` must change. Tell the Android engineer.

## 7. Put it on a phone and test
- Install the APK, then long-press **Home** → **Download chat model** (or copy the file over USB and use **Chat model file**).
- Send about 10 messages in airplane mode. Export the log. Check: "chat model loaded", reply lengths in the log (not 1 to 12 tokens), tokens per second, RAM before and after.

## 8. Check the phone can run it (matters for friends' phones)
- RAM: the app logs "available" RAM. For the 1.7B model we saw about 3.7 GB free on an 11 GB phone. A phone with 4 GB total may not have enough free RAM once Android and the app run. Ask friends for the phone model and RAM (the log shows both).
- Storage: the phone needs the model size plus about 1 GB free.
- If a friend's phone is too small, the answer is a smaller model (0.6B), not a bigger one.
- Speed: the 1.7B ran at about 16 tokens a second on the S24. Older or cheaper phones will be slower. Ask friends to report seconds to first reply.

## 9. Record it
- `PULSE-STATUS.md`: what changed, the new tag, the size.
- `office\MODEL-RELEASE.md`: add the tag to the list of releases.
- Tell the owner the tests done and what the phone test showed.

---

## Who does what (for the team)
- persona-trainer: steps 2 to 4 and the test notes.
- Owner: confirms the tag and uploads (step 5), tests on the phone (step 7).
- Android engineer: step 6 only when the template or size changes.
