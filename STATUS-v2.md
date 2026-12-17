# v2 run — F16 base, packed context, larger corpus

Started: 2026-12-13 18:18:24 local
Status at write time: training (finetune.exe PID 20052, ~6 cores, ~2.4 GB RAM)

## Why v2
v1 verdict: clean run, negligible learning. Causes addressed:
1. v1 trained on **Q4** base -> llama.cpp warns quantized LoRA training is poor.
   v2 uses **F16** base (`models/MobileLLM-376M-F16.gguf`, 753 MB).
2. v1 context 128 truncated 53 samples (max 376 tokens).
   v2 uses **ctx 512** -> no truncation.
3. v1 saw only ~35k tokens / 274 steps.
   v2 uses **278 KB** corpus (~70k tokens) + packed samples, budget **800 optimizer steps**.
4. v1 padded short paragraphs with repeated EOS.
   v2 uses **`--fill-with-next-samples`** so every 512-token window is full.

## Corpus
- `data/train-v2.txt` — 278,269 B, 11 stratified windows from Project Gutenberg
  *The Complete Works of William Shakespeare* (`data/pg100.txt`, 5.6 MB).
- `data/holdout-v2.txt` — 25,531 B, held-out window for honest perplexity.

## Config (run-ft2.ps1)
- llama.cpp b2800 `finetune.exe`, F16 base
- ctx 512, batch 1, 6 threads, seed 42
- LoRA r=16, alpha=16
- Adam alpha 1e-3, warmup 20, cos-decay 700
- **`--adam-iter 800`** — total optimizer-step budget (confirmed in b2800 source:
  `common/train.cpp` uses it as the whole-run iteration cap)
- epochs 5, save every 25 iters, resume from `lora-v2/shakespeare-chk-LATEST.gguf`
- Expected: ~137 packed samples/epoch, ~685 steps, **6–9 h** -> finish ~00:30–02:30.

## Outputs
- `lora-v2/shakespeare-lora-<iter>.gguf` (~size depends on r=16)
- `lora-v2/shakespeare-chk-<iter>.gguf` (resumable)
- `training-v2.log` (UTF-16)
- `TRAINING_DONE-v2.txt` on success
- `sample-output-v2.txt` — seed-matched base vs LoRA, 3 prompts
- `perplexity-v2.txt` — train + held-out, base vs LoRA, with % improvement

## Persistence
- `%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\MobileLLM-LoRA-FT.cmd`
  now launches `run-ft2.ps1`.
- Full shutdown stops training; next logon resumes from LATEST checkpoint.
- Mutex `Global\MobileLLM-LoRA-FT-v2`.

## Recursion / quality gate
When v2 completes I will:
1. Read `perplexity-v2.txt` — require **held-out** PPL improvement, not just train.
2. Generate fresh seed-42 samples and run a blind A/B judgment (subagent).
3. If style is still absent: launch **v3** with r=32, ~1200 steps, lr 8e-4,
   cos-decay 1000, save every 50. If v2 is good: stop and write RESULTS-v2.md.

v1 reference: train PPL 37.85 -> 35.47 (-6.3%), samples incoherent/non-Shakespeare.

## Final v2 outcome (2026-12-13 23:21)
- Training completed cleanly: **795 steps / 5 epochs / 5h02m**, exit 0.
- Final train loss **~3.2-3.5** (v1: 5.50).
- Adapter: `lora-v2/shakespeare-lora-795.gguf` (39,239,808 B) = `...-LATEST.gguf`.
- Qualitative: **style transfer is real**. With a Shakespeare prompt + repeat penalty 1.3,
  the adapter writes Elizabethan verse ("And so shall I my master! / But what's this? ...")
  while the F16 base writes modern motivational prose.
- Quantitative: **held-out PPL regressed badly** — base 23.23 -> LoRA 65.53.
  Checkpoint sweep shows this is overfitting, not a broken adapter:
  iter 25 = 23.56 (-1.4%), iter 50 = 28.72 (-23.6%), and it climbs from there.
- Root cause: 5 epochs over only **87,807 tokens/epoch** (443 paragraphs), lr 1e-3.
  Style is learned quickly; continued training memorizes the 278 KB corpus and
  damages held-out token prediction.

## v3 decision
Do **one epoch over 6.5x more unique Shakespeare**, lower LR, keep r=16:
- Corpus: `data/train-v3.txt` — 1,804,946 chars / 1,825,896 B / ~13.9k speeches,
  18 stratified chunks from pg100, **holdout region excluded** (no leakage).
- Config: ctx 512, batch 1, 6 threads, r=16 alpha=16, lr 5e-4, warmup 30,
  cos-decay 1150, adam-iter 1200 (one epoch ~1100 steps), save every 50, seed 42.
- Expected: ~7 h -> finish ~06:30-07:30.
- Gate: compare best v3 checkpoint on held-out PPL **and** verse samples; deliver
  the better of v2/v3, merged to F16 + Q4_K_M.

## v2 checkpoint sweep (in progress)
`sweep-v2.txt` records holdout PPL at iters 25..795. Early trend:
base 23.23; iter 25 23.56; iter 50 28.72. Full sweep + style samples at
`sweep-samples-v2.txt`.

