# MobileLLM-376M Shakespeare LoRA — Results

**Run date:** 2026-12-13 · **Verdict:** technically clean, style transfer **negligible**.

## Scoreboard

| Metric | Value |
|---|---|
| Trainer | llama.cpp **b2800** (`finetune.exe`, commit `3af34c1d`, MSVC x64) |
| Base model | MobileLLM-376M-Q4_K_M (273 MB, LLaMA arch) |
| Training data | `data/train.txt` — 40,000 B / 924 lines of Shakespeare |
| Config | 5 epochs, ctx 128, batch 1, 6 threads, LoRA r=8 α=8, Adam α=5e-4, warmup 10, cos-decay 275, seed 42 |
| Wall time | **32 m 54 s** |
| Optimizer iterations | **274 / 275** |
| Final loss | **5.50** (epoch-1 losses ~12–14) |
| Perplexity (train text, ctx 512) | base **37.85 ± 1.45** → +LoRA **35.47 ± 1.38** (**−6.3%**) |
| Adapter | `lora/shakespeare-lora-274.gguf` / `…-LATEST.gguf`, 19,763,328 B |
| SHA256 | `1B0E65366FAAD7F3047155A7E469CD573290EB4944B0D3E7BB87DBD7F3C7DDAD` |
| Exit status | 0 — no asserts, no retries (`TRAINING_DONE.txt` at 18:04:55) |

## Evidence — seed-matched (seed 42, temp 0.7, 64 tokens)

### `ROMEO:`
**Base:**
```
 L’Esquisse de la Mémoire de M. de Vendôme, 1769.
 1671. Histoire de l’Église de Paris, 1761.
 1721. Traité de la Religion chrétienne, 1
```
**+LoRA:**
```
 PARADISE OF ROME.
The PAPA CORAZON OF THE POWER OF POWERS.
THE PAPA CORAZON OF THE POWER OF POWERS.
The PAPA CORAZON OF THE POWER
```

### `JULIET:`
**Base:**
```
 "JOY OF LIFE"
JULIET JEWELRY: "JULIET"
JULIET JEWELRY: "JULIET"
JULIET JEWELRY: "JULIET"
JULI
```
**+LoRA:**
```
 “Jukebox” is a 1975 album by American rock band The Doobie Brothers. It was produced and recorded in Los Angeles, and was released in 1975 by Elektra Records. The album features the singles “Long Train Running”, “Black Hole Sun”
```

### `To be or not to be:`
**Base:**
```
 The. In a, and to be: the, or: the to be: the, or: the of: the, or: the, or: the the, or: the the, or: the the, or: the the, or: the of: the, or: the, or: the
```
**+LoRA:**
```
 A. 1. 2. 3. 4.
4. 5. 6. 7. 8. 9. 10. 11. 12. 13. 14. 15. 16. 17.
```

The adapter changes the distribution but produces no Elizabethan English — and the base model itself is weak at free generation.

## Why it underperformed

1. **Too few updates.** 274 optimizer steps on ~35k token-passes is tiny for style acquisition.
2. **Truncated data.** 53 samples exceeded ctx 128 (longest 376 tokens) and were cut, losing sentence structure.
3. **Quantized base.** llama.cpp warns: *"using a lora adapter with a quantized model may result in poor quality"* — gradients flow through Q4 weights.
4. **Marginal perplexity gain.** Only 6.3% on the *training* text (the easy test); held-out text would be worse.

## Artifacts

- 16 adapters: `lora/shakespeare-lora-{1,21,41,…,261,274,LATEST}.gguf` (~19.7 MB each)
- 16 checkpoints: `lora/shakespeare-chk-{1,21,…,274,LATEST}.gguf` (~59 MB each)
- `training.log` (UTF-16), `TRAINING_DONE.txt`, `sample-output.txt`
- `STATUS.md` (run/persistence notes), this file

## Reproduce

```powershell
cd C:\Users\Clubhouse1\Documents\mobilellm-lora
# sample
.\llama-b2800\main.exe -m .\models\MobileLLM-376M-Q4_K_M.gguf --lora .\lora\shakespeare-lora-LATEST.gguf -p "ROMEO:" -n 64 -t 6 --temp 0.7 --seed 42
# perplexity
.\llama-b2800\perplexity.exe -m .\models\MobileLLM-376M-Q4_K_M.gguf --lora .\lora\shakespeare-lora-LATEST.gguf -f .\data\train.txt -c 512 -t 6
```

## If you want a real style adapter (v2)

- Train on an **F16** base, not Q4 (avoids the quantized-LoRA warning).
- **ctx 512** so the 376-token samples are not truncated.
- Either 10–15 epochs on the current 40 KB or the full ~1 MB Shakespeare corpus.
- LoRA r=16/α=16, Adam α≈1e-3, warmup ~20.
- Budget **2–4 h** CPU; verify with held-out text and seed-matched samples.
