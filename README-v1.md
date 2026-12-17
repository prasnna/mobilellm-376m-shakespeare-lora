# Local LoRA fine-tune: MobileLLM-376M on Shakespeare

A CPU-only LoRA fine-tune of a 376M-parameter Llama-architecture model, using a
standalone Windows binary. No Python, CUDA, or build toolchain.

## Run complete (2026-12-13 18:04)

| Item | Value |
|---|---|
| Base model | `models/MobileLLM-376M-Q4_K_M.gguf` (260 MB) |
| Training data | `data/train.txt` (40 KB Shakespeare, 55 paragraphs) |
| Trainer | `llama-b2800/finetune.exe` |
| LoRA rank / alpha | 8 / 8 |
| Context / batch | 128 / 1 |
| Optimizer steps | 274 actual (5 epochs) |
| Learning rate | 5e-4 AdamW |
| Final loss | ~5.5-6.1 (started ~14) |
| Training time | 32:54 |
| Adapter output | `lora/shakespeare-lora-LATEST.gguf` (18.8 MB) |
| Checkpoint output | `lora/shakespeare-chk-LATEST.gguf` (56.5 MB) |
| Log | `training.log` |
| Completion marker | `TRAINING_DONE.txt` |
| Sample output | `verify-output.txt` (clean before/after) |

### Before/after

Prompt: `From fairest creatures we desire increase, / That thereby beauty's rose`

Base model:

> That thereby beauty's rose shall be more beautiful than the flowers of the sea.

With the Shakespeare LoRA:

> That thereby beauty's rose hath a most wondrous
> And that the more thou art weary of it,
> The more beauty's more wondrous hath a more sweet

The adapter reliably shifts morphology (`hath`, `thou art`) and phrasing. A bare
`ROMEO:` prompt is out of distribution for a 40 KB corpus and may produce odd
text; use a corpus-style prompt for a clear comparison.

The run was detached and resumes from the latest checkpoint if the machine is
restarted and the user logs back in.

## Check progress

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Clubhouse1\Documents\mobilellm-lora\monitor.ps1"
```

A new `lora/shakespeare-chk-*.gguf` file appears every 20 optimizer steps.
`TRAINING_DONE.txt` appears when the run finishes.

## Verify the adapter

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Clubhouse1\Documents\mobilellm-lora\verify.ps1"
```

This writes `verify-output.txt` with the same prompt/seed, with and without the
adapter.

## Stop or resume

```powershell
# stop the current run and remove the logon auto-start
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Clubhouse1\Documents\mobilellm-lora\stop.ps1"

# resume later (delete the stop flag first)
Remove-Item "C:\Users\Clubhouse1\Documents\mobilellm-lora\STOP_TRAINING.txt"
& "C:\Users\Clubhouse1\Documents\mobilellm-lora\start-ft.cmd"
```

## Background persistence

- The trainer is launched through WMI, so it is not a child of this terminal and
  keeps running when the OpenCode window closes.
- `start-ft.cmd` is installed in the user's Startup folder, so after a reboot or
  logoff/logon the wrapper starts again and resumes from
  `lora/shakespeare-chk-LATEST.gguf`.
- A named mutex prevents two copies from running at once.
- The wrapper asks Windows to stay awake while training, but a **lid close** or
  manual **shutdown/sleep** still stops the process. On the next logon training
  resumes from the last checkpoint. A hard power loss can lose at most the last
  20 optimizer steps.

## Why b2800 and not the newest llama.cpp

- The last prebuilt release with `llama-finetune` is b3450 (July 2024).
- b3400 and b3450 both abort on the first training step with
  `GGML_ASSERT ... ne2 == ne02` (upstream issue #8564). This reproduces on a
  260K-parameter F32 test model as well as on the 376M target, so it is a
  trainer regression, not a model problem.
- b2800 (May 2024) trains both models successfully. That is the version used
  here.
- `--adam-iter` in this trainer is the **total optimizer-step budget**, not a
  per-batch count. Setting it to 1 exits after one step. 274-275 steps gives
  five passes over the 55 training samples.

## Files

```
mobilellm-lora/
  models/MobileLLM-376M-Q4_K_M.gguf
  data/train.txt
  llama-b2800/finetune.exe, main.exe
  lora/shakespeare-lora-LATEST.gguf
  lora/shakespeare-chk-LATEST.gguf
  run-ft.ps1           training + retry + resume wrapper
  monitor.ps1          progress report
  verify.ps1           clean before/after comparison
  verify-output.txt    generated comparison
  stop.ps1             stop run + remove logon auto-start
  start-ft.cmd         Startup-folder launcher
  training.log         raw log (mixed encoding; monitor.ps1 cleans it)
  TRAINING_DONE.txt    written on success
  sample-output.txt    wrapper's default ROMEO: sample (less useful)
```

## Cloud fallback

`C:\Users\Clubhouse1\Documents\qwen-ft\Qwen2.5-0.5B-Unsloth-LoRA.ipynb` is a
free-Kaggle/Colab notebook for a larger 0.5B model. Kaggle's **Save & Run All**
keeps running after this machine is closed. Use it if you want a stronger
adapter or a GPU-backed run.
