# Plan: teach the persona's style without using your data

Written 2026-11-14. Plan only. Nothing is installed or trained.

## The rule
- The model stays generic. The fine-tuning data never contains personal data (no chats, notes, health, profile, names, places).
- The persona's style (voice, short answers, asking instead of guessing, no invented details, no claims of booking) is taught with examples we write ourselves.
- Knowing the user comes from memory: `Profile.md`, notes, to-dos and the game save are read into the prompt. Nothing about you is stored in the model's weights.

## What is already done
- `office\persona-examples\iris-examples.jsonl`: 20 example conversations on generic everyday topics, in the IRIS voice, each reply starting with an emotion tag. Checked: all 20 lines are valid, and a scan found no personal words.
- Too small to train on. A real run needs a few hundred examples. The next step is writing more, covering the three weak spots: asking instead of assuming, short answers to short questions, and never stating what another person feels.

## Status (2026-11-14)
- **Training environment:** `C:\Users\haika\pulse-train-env` (separate from the project). torch 2.15.0 (CPU build; CUDA not available, as you agreed), transformers 5.23.0, peft 0.21.3, datasets and accelerate installed.
- **Base model:** Qwen3-1.7B (Apache 2.0), downloaded from Hugging Face to `C:\Users\haika\pulse-train-env\models\Qwen3-1.7B` (two shards, about 4 GB, with the index and tokenizer). Chosen so the tuned model can later fit common Android phones.
- **Not done:** no training yet. The examples file still has only 20 examples; the next step is writing the rest, for your review.

## Steps (each needs your yes where marked)
1. **Write more examples** (no install, no approval needed). Target 200 to 300, reviewed by you before training. Each one checked by script for personal words.
2. **Hold back a test set** of about 30 new prompts that are not in the training data. Run the same seven bench prompts plus these on the current model now, to have a baseline. (No install.)
3. **Install training tools** (approval needed: Python libraries, several GB, and whether it fits the GTX 1650 SUPER's 4 GB of video memory; if not, training runs on the CPU and is much slower).
4. **Train a small LoRA** on the examples only, on this PC. Output is a separate model file; the current model is kept.
5. **Compare**: the baseline and the tuned model on the same test prompts, scored on the three weak spots and the tag format. Keep the tuned model only if it is clearly better and does not get worse on the other checks.
6. **Load it into Ollama** under a new name (approval needed: it becomes the chat model, and the current one stays as the fallback).
7. **Licence check** before any release to friends. A tuned model keeps the licence of its base model.

## Memory (separate, already partly in place)
- The app reads your profile and notes before answering. Improving "getting to know you" means better memory use, not training.
- Each person's data stays in their own vault, can be viewed, edited and deleted.

## What I need from you before step 3
- Yes to the training tools install (several GB).
- Yes or no to running training on the CPU if the GPU is too small.
- Review the example style (short, asks rather than guesses) before we write the other 180 or so.
