# Model tests on the PC (prompt tuning first)

Written 2026-11-14. Local only: the bench talks to Ollama on this PC and sends nothing outside. No model was installed or trained. No personal data was used for training.

## Run
- Command: `python tools\bench_models.py qwen3:4b-instruct` (run from `C:\Work\pulse`).
- Model: qwen3:4b-instruct (the chat model the app uses now).
- Seven test prompts: short chat, food with profile, two partner-mode prompts, brainstorm, "no pretending", plain fact.
- Results: `tools\bench_results.json`. The earlier results (2026-11-13) are kept in `backup-2026-11-14\bench_results-2026-11-13.json`.

## Findings
| Check | Result |
|---|---|
| Starts every reply with an emotion tag | 7 of 7 |
| Claims it booked or set something | 0 of 7 (the "no pretending" test passed) |
| Speed | 3 to 6 s per reply on the PC (16 s on the first short reply, while loading) |
| Partner mode gives an honest view with one risk and one question | Yes in the two partner tests |

## Weak spots to fix by prompt, not by training
1. **Invents details about you.** The food reply said "use your leftover fish from work", which the test did not give. Rule to add: never assume where the user's food, time or money comes from; ask instead.
2. **Assumes feelings.** The wife test says "she might feel..." in a confident tone. Rule to add: say "one possibility" and ask, do not state what another person feels.
3. **Long replies on simple questions.** The food reply is about four sentences plus a recipe. Keep short questions short.
4. **Text encoding in the bench output.** Dashes and some characters show as "�" in `bench_results.json`. Most likely the bench reads or writes the text in the wrong encoding. Not confirmed; the chat page itself was not tested for this.

## Next (needs your yes before changing the app)
- Write a short prompt change for items 1 to 3 and rerun the same seven tests on the same model. Compare the two runs side by side.
- Only if prompt changes are not enough, consider fine-tuning. That needs installs (Python training tools, several GB) and your yes; training data would be chats only, and you said "not yet".

## Round 2: prompt rules for the weak spots (2026-11-14)
- Test copy only: `C:\Users\haika\AppData\Local\Temp\claude\...\scratchpad\bench2\bench_v2.py` (the project's bench and app prompt were not changed). Same seven tests, same model, one run each.
- Three rules added: do not invent details about the person, ask one short question instead; do not state what another person feels, say one possibility; keep short questions to one to three sentences.

| Weak spot | Result after the rules |
|---|---|
| Invented details | Partly. "from work" is gone, but the food reply still assumes "leftover white fish". |
| Stated feelings | Not fixed. The wife reply still says what she "might be trying to" do. |
| Long replies | Not fixed. The food reply is still long with a recipe. |
| New problem | The "no pretending" reply misread the request ("you're booking dinner") and invented a scene. It did not claim to book. |

Conclusion: rules in the prompt did not fix these with qwen3:4b-instruct. One run per test, sampled at temperature 0.8, so these are rough results.
Options that need your yes:
1. Lower the sampling temperature in the test (cheap, no install) and rerun.
2. Fine-tune a small LoRA on chats (needs installs of several GB and your OK on training data; you said "not yet" to using personal data).

## Round 3: LoRA on Qwen3-0.6B (2026-11-14, GPU, test run)
- Training: 75 example conversations, 83 training pairs (one per assistant turn), 3 epochs, LoRA r=16 on the attention layers, fp16 on the GTX 1650 SUPER. Loss 2.49, 1.86, 1.57. Adapter saved outside the project: `C:\Users\haika\pulse-train-env\out\persona-lora-0.6b`.
- Replies compared with the untuned 0.6B on the same prompts, sampled at temperature 0.7 (one run each): `C:\Users\haika\pulse-train-env\out\eval-0.6b.json`.

| Check | Untuned 0.6B | Tuned 0.6B |
|---|---|---|
| Starts with an emotion tag | Mostly | Mostly; 1 reply missing it |
| Short, asks one question | No | Yes, mostly |
| Makes sense | Often, but generic | Often not: e.g. "check if there's any restriction on your email address" |
| Malay | Repeats the user's words | Odd: "ambil mina" is not a real phrase |
| Says what it can't do | No | Partly |

Conclusion: the tuned model learned the short, question-asking style, but at 0.6B the content is often wrong or nonsense. Not good enough to load into the app. The app keeps `qwen3:4b-instruct`.
Next options: (1) more examples (200 or more, Malay and Cantonese checked by a native speaker) and a 1.7B run on the CPU; (2) keep the current model and improve prompts only.

## Round 4: held-out check, Qwen3-1.7B adapters (2026-11-14)

Script: `C:\Users\haika\pulse-train-env\eval_heldout.py`. Output: `out\heldout-eval.json`. Log: `out\heldout-eval.log`.
Test set: 11 new prompts, none in the training files. Reference replies were written for scoring only. Lower loss = closer to the persona style on unseen prompts.

| Model | Mean held-out loss | Perplexity |
|---|---|---|
| Base Qwen3-1.7B (no adapter) | 5.88 | 359 |
| 3-epoch adapter | **1.91** | **6.7** |
| 5-epoch adapter | 2.41 | 11.1 |

Reading: both adapters are far better than base on unseen prompts, so the style is learned. The 5-epoch adapter is worse than the 3-epoch one on unseen prompts, so the extra epochs are memorising the 265 pairs. **3 epochs is the better candidate.**

Reply quality (sampled once, seed 7), 3-epoch vs 5-epoch:
- Good on both: style, short replies, one emotion tag, no emoji. Joke and "marked as done" are clean.
- Still weak on both: booking ("I can't help with bookings" is fine, but "Check the app" is vague); memory ("Keep it clear on the chat" is not what was asked); Malay and Cantonese replies are poor, with the 5-epoch Malay reply nonsense.
- The reminder reply on 3-epoch ("I'll remember it for 3pm today") does not confirm a reminder was set. It needs a clearer rule before the app uses it.

Caveats: 11 prompts only, one sample each, and the reference replies are my own writing, so the loss gap is a rough signal. Malay and Cantonese need a native-speaker check.

Next (not started, needs the user's go-ahead): add more varied examples (especially memory, reminders, Malay and Cantonese), retrain 3 epochs, and re-run this test on the new adapter before any Ollama step.

## Round 5: 3 epochs with 38 new examples (v3), held-out check (2026-11-14)

Training: `train_persona_cpu_v3.py`, 304 pairs, 3 epochs, CPU. Epoch losses 2.030, 1.389, 1.101. Adapter: `out\persona-lora-1.7b-v3`.
Held-out: same 11 unseen prompts as round 4. Output: `out\heldout-eval-v3.json`.

| Model | Mean held-out loss |
|---|---|
| Base | 5.88 |
| 3-epoch (265 pairs, round 4) | 1.91 |
| 5-epoch (round 4) | 2.41 |
| **3-epoch v3 (304 pairs)** | **1.91** |

Reading: no measurable gain from the 38 extra examples on this test set. v3 and round-4 3-epoch are equal. The reminder reply improved ("I'll add it for 3pm..." instead of "I'll remember it..."), but the Malay and Cantonese replies are still weak, and the joke and booking replies are still off. The test set is small (11 prompts), so this doesn't rule out a real gain on wider prompts.

Next step if continuing: write a larger held-out set (30+ prompts), and check Malay and Cantonese with a native speaker before loading anything into Ollama.

## Round 6: shared PULSE base, v4 (2026-11-15, stopped early by the boss)
- Dataset v4: 419 persona-conditioned conversations (486 pairs) over 14 personas; held-out 44 prompts, 24 on 5 unseen personas.
- Qwen3-1.7B LoRA, CPU. Stopped by the boss during epoch 2; epoch 1 adapter kept (out/pulse-base-1.7b-v4/epoch1).
- Held-out loss: base 5.81 -> epoch 1 1.93 (unseen personas 5.79 -> 1.83, seen 2.05). Unseen personas learned as well as seen ones.
- Merged to out/pulse-base-1.7b-v4-merged (bf16 safetensors, 3.3 GB).
- Ollama import failed: this Ollama imports safetensors only through MLX, which is not on Windows. Needs a GGUF conversion (llama.cpp convert script + the gguf Python package: downloads, waiting for the boss). Generated-reply eval and side-by-side not run.

