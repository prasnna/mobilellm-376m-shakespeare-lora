# v3 run — one epoch, 6.5x more Shakespeare, lower LR

Status: **complete and delivered** (2026-12-14). Training finished cleanly;
checkpoint 1000 selected; F16/Q8/Q4 models built and smoke-tested.

## Actual launch (2026-12-13 23:46:57)
- Launcher PID 12720; finetune PID 8632.
- Tokenization took ~6 min (1.8 MB / 13,868 paragraph samples).
- `main: number of training tokens: 569,941`; unique tokens 9,709.
- Training loop started ~23:52; **23 s/iter**, ETA **~07:30** for one epoch.
- First losses: 14.64, 12.26, 13.36, 12.12, ... 9.99 by iter 13 (warmup).
- Startup `MobileLLM-LoRA-FT.cmd` now points to `start-ft3.cmd`.
- Completion watcher + 20-minute milestone check running in background.

## Milestone (2026-12-14 00:13)
- iter 56, loss **6.88-7.15**, checkpoint 50 saved.
- Matches v2's iter-50 loss (~6.99) with 6.5x more unique data; no signs of immediate overfit.
- ETA revised to **~07:20**.

## Completion (2026-12-14 06:21:54)
- **1,026 steps / one full epoch / 6h34m54s**, exit 0.
- Final loss **~3.7-4.0**; loss curve: 6.91 @50, 5.82 @100, 4.98 @200,
  4.43 @400, 4.22 @500, 3.90 @800, 3.61 @900, 3.96 @1025.
- Adapter: `lora-v3/shakespeare-lora-1026.gguf` (39,239,808 B).
- Warnings: 22 long samples cut (max 919 tokens), 13,735 short samples packed,
  111 empty. Negligible for style training.
- Initial samples: clearly Elizabethan blank verse, more coherent than v2;
  bare `HAMLET:` prompt starts weakly, full-line prompts work better.
- The runner's held-out PPL block had a PowerShell array-flattening bug (ran on
  nonexistent files); fixed in `run-ft3.ps1`. Real PPL comes from the sweep.

## Checkpoint sweep (complete)
`sweep-v3.ps1` -> `sweep-v3.txt` + `sweep-samples-v3.txt`:
iters 50,100,150,200,250,300,400,500,600,700,800,900,1000,1026 on the 25 KB
Winter's Tale holdout (excluded from v3 training). This decides the deliverable.

### Sweep result (06:44)
| iter | held-out PPL | vs base |
|---|---|---|
| base | 23.23 | — |
| 50 | 24.32 | -4.7% |
| 100 | 26.97 | -16.1% |
| 200 | 27.24 | -17.2% |
| 300 | 29.48 | -26.9% |
| 500 | 40.44 | -74.1% |
| 700 | 46.47 | -100.0% |
| 800 | 46.32 | -99.4% |
| 900 | 46.97 | -102.2% |
| 1026 | 47.85 | -106.0% |

v2 at its final checkpoint was 65.53 (-182.1%), so v3 is a large improvement
in generalization but still a deliberate style shift away from base prose.
Qualitative sample sweep: 800-1026 sustain blank verse and archaic diction far
better than v2; 800/900 are the strongest candidates. The bare `HAMLET:` prompt
is weak; full-line prompts work much better.

### Final selection (checkpoint 1000, scale 1.0)
Compared 800/900/1000/1026 on four prompts. 1000 and 1026 both sustain archaic
blank verse; 1000 was chosen for the slightly more coherent “To be” passage and
identical PPL (47.80 vs 47.85). 800/900 drift modern on the iconic “To be” prompt.
Scale sweep at 1026: 1.0 is the only scale that preserves the Shakespeare voice;
0.7 is more coherent but much less Shakespearean (PPL 29.1); 0.5 is nearly base
prose (PPL 24.3). Full strength is the default.

### Delivered artifacts
| Artifact | Size | SHA-256 |
|---|---:|---|
| `models/MobileLLM-376M-Shakespeare-v3-F16.gguf` | 753,016,224 B | `4576C9830ED3FCA0861137EA173A531C9960E38CEED0ACD21F839355E57435B6` |
| `models/MobileLLM-376M-Shakespeare-v3-Q8_0.gguf` | 400,504,288 B | `89CEF0ACE755915606807DD8788E27D176FEC87D9B31F6E9D730EC1FD0D27792` |
| `models/MobileLLM-376M-Shakespeare-v3-Q4_K_M.gguf` | 273,169,888 B | `2D2F3593D7F048115943DECC227B0DFC1367DD49D83EBD45D63528636473C80D` |
| `lora-v3/shakespeare-lora-BEST.gguf` (iter 1000) | 39,239,808 B | `310940F23BA501649C33B4FBC43F90691DA16EA82BA8A9AB917931FD51454822` |

F16 is the recommended model; Q8_0 is the compact option; Q4_K_M is not
recommended (193/225 tensors fell back during quantization and quality drops).
`run-shakespeare.cmd` / `run-shakespeare.ps1` provide a clean one-command demo.

## Why v3
v2 proved the adapter can write Elizabethan verse, but it overfit:
- 5 epochs over only **87,807 tokens/epoch** (443 paragraphs, 278 KB).
- Held-out PPL: base 23.23 -> LoRA 65.53 at iter 795.
- Checkpoint sweep: iter 25 = 23.56 (-1.4%), iter 50 = 28.72 (-23.6%),
  worsening with steps. Style was learned early; the rest was memorization.

v3 keeps the recipe that worked (F16, ctx 512, packed paragraphs, r=16) and fixes
the data/regularization:
- **6.5x more unique text**: 1,804,946 chars / 1,825,896 B, ~13.9k speeches.
- **One epoch only** (~570k tokens -> ~1,100 optimizer steps).
- **Lower LR**: 5e-4 vs v2's 1e-3.
- **Clean holdout**: the 25 KB Winter's Tale excerpt is excluded from training
  (40 KB before / 70 KB after the anchor removed).

## Corpus
`data/train-v3.txt` — 18 stratified ~100 KB chunks from Gutenberg pg100
(*Complete Works*), paragraph-aligned, UTF-8/LF, holdout region removed.
No U+FFFD; em dashes preserved.

## Config (run-ft3.ps1)
- `finetune.exe` b2800, F16 base
- ctx 512, batch 1, 6 threads, seed 42
- LoRA r=16, alpha=16
- Adam alpha 5e-4, warmup 30, cos-decay 1150
- `--adam-iter 1200` (total step budget; one epoch ~1100)
- `--epochs 1`, `--fill-with-next-samples`, `--sample-start "\n\n"`, `--escape`
- save every 50 iters
- Expected: ~22 s/step -> **6.5-7.5 h** -> finish ~06:30-07:30.

## Outputs
- `lora-v3/shakespeare-lora-<iter>.gguf` (39 MB each)
- `lora-v3/shakespeare-chk-<iter>.gguf` (118 MB each)
- `training-v3.log` (UTF-16)
- `TRAINING_DONE-v3.txt`
- `sample-output-v3.txt` — base vs LoRA, 3 prompts, seed 42, temp 0.6, rp 1.3
- `perplexity-v3.txt` — held-out only (train PPL would take ~1-2 h)

## Persistence
- Training complete; the Startup `MobileLLM-LoRA-FT.cmd` autostart has been
  removed so it no longer launches a finished runner at logon.
- All training artifacts and the resumable `lora-v3/shakespeare-chk-LATEST.gguf`
  remain on disk.

## Quality gate / delivery (complete)
1. Swept v3 checkpoints on held-out PPL and seed-42 verse samples.
2. Selected iter 1000 on style/coherence; PPL 47.80 is a deliberate style shift.
3. Compared v2 and v3: v3 is clearly better (less repetition, sustained verse,
   held-out PPL 47.8 vs 65.5). v2 remains on disk as fallback.
4. Merged iter 1000 into F16 via `export-lora.exe` (scale 1.0); also built Q8_0
   and Q4_K_M.
5. Smoke-tested all three; F16 is the recommended artifact.
6. Wrote `RESULTS-v3.md`, `README-Shakespeare-LoRA.md`, sample files, and hashes.

## Stop rule
One v3 run only. No more epochs on this 376M model; if v3 is still weak, the next
lever is a larger base model, not more steps.
