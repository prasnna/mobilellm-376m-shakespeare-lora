# MobileLLM-376M LoRA — run status

Updated: 2026-12-13 ~17:50 local

## Current run
- Trainer: llama.cpp **b2800** `finetune.exe` (pre-regression build; b3450 has the
  `GGML_ASSERT ne2 == ne02` bug).
- Base model: `models/MobileLLM-376M-Q4_K_M.gguf`
- Data: `data/train.txt` (40 KB Shakespeare, 924 lines)
- Config: 5 epochs, ctx 128, batch 1, 6 threads, LoRA r=8 / alpha=8, AdamW lr 5e-4,
  save every 20 iters, seed 42.
- Started: 17:27 first attempt; active run from 17:32 (PID 14748).
- Progress at 17:46: iter 121 / 275 (~2 epochs done), loss ~6.0–6.5, ~7 s/iter.
- Expected finish: **~18:05–18:10**.

## Outputs
- `lora/shakespeare-chk-<iter>.gguf` — resumable training checkpoints (~59 MB)
- `lora/shakespeare-lora-<iter>.gguf` — LoRA adapters (~19 MB)
- `shakespeare-*-LATEST.gguf` — most recent checkpoint/adapter
- `training.log` — UTF-16; read with `Get-Content training.log -Encoding Unicode`
- `TRAINING_DONE.txt` — written on success
- `sample-output.txt` — base vs LoRA generations ("ROMEO:", 48 tokens)

## Resume / persistence
- `run-ft.ps1` is idempotent: exits if `TRAINING_DONE.txt` exists, resumes from
  `lora/shakespeare-chk-LATEST.gguf` otherwise, retries up to 20 times.
- Logon autostart: `%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\MobileLLM-LoRA-FT.cmd`
  (scheduled task requires admin — unavailable, so Startup folder is used).
- A full shutdown stops training; next logon restarts it and resumes from the
  latest checkpoint.
- Single-instance mutex `Global\MobileLLM-LoRA-FT` prevents double runs.
- AC sleep is disabled (0 = never); keep-awake is also requested by the script.

## Verification
```powershell
cd C:\Users\Clubhouse1\Documents\mobilellm-lora
.\llama-b2800\main.exe -m .\models\MobileLLM-376M-Q4_K_M.gguf -p "ROMEO:" -n 48 -t 6 --temp 0.7
.\llama-b2800\main.exe -m .\models\MobileLLM-376M-Q4_K_M.gguf --lora .\lora\shakespeare-lora-LATEST.gguf -p "ROMEO:" -n 48 -t 6 --temp 0.7
```
Compare the two outputs: the LoRA should produce more Shakespeare-like verse.

## Fallback
`C:\Users\Clubhouse1\Documents\qwen-ft\` contains a ready Kaggle T4 notebook for
Qwen2.5-0.5B Unsloth LoRA if local CPU training proves impractical.
