# Recursion gate — how v2 gets judged and when v3 launches

## Inputs (produced automatically by run-ft2.ps1)
- `perplexity-v2.txt` — train + held-out PPL, base vs LoRA, % improvement
- `sample-output-v2.txt` — seed 42, temp 0.7, 64 tokens, 3 prompts
- `training-v2.log` — final loss, exit code, warnings
- `lora-v2/shakespeare-lora-LATEST.gguf`

## Judging
1. **Held-out PPL** is the primary quantitative gate (never judge by train PPL alone).
   - v1 reference: −6.3% train PPL, style absent -> fail.
   - Required to stop: **held-out improvement >= 10%** AND samples show Shakespearean
     diction/verse (not encyclopedia text, not token salad).
2. **Blind A/B**: fresh samples are stripped of labels and judged as "which is more
   Shakespeare-like" by a separate subagent with no knowledge of which is which.
3. Loss trajectory: v2 should finish well below v1's 5.50 final loss given 700 packed
   steps vs 274 padded ones.

## Decision table
| v2 held-out PPL gain | Samples | Action |
|---|---|---|
| >= 10% | clearly Shakespearean | STOP. Write RESULTS-v2.md. |
| 5–10% | mixed/weak | Launch v3 (more capacity + steps). |
| < 5% | poor | Launch v3; if v3 also < 5%, STOP and pivot. |
| any | training failure/no adapter | Fix/resume once, then STOP if still failing. |

## v3 (already staged, NOT launched)
`run-ft3.ps1` / `start-ft3.cmd`:
- F16, same 278 KB corpus + held-out
- r=32, alpha=32, lr 8e-4, warmup 30, cos-decay 1150
- adam-iter 1300 total, epochs 8, save every 50
- expected ~1120 steps, ~22 s/step -> **~7 h**

Launch procedure when gate says GO:
1. Confirm `finetune.exe` is gone (v2 fully finished incl. verification).
2. Copy `start-ft3.cmd` over the Startup `MobileLLM-LoRA-FT.cmd` so a reboot resumes v3.
3. `Start-Process powershell.exe -ArgumentList '-NoProfile','-WindowStyle','Hidden','-ExecutionPolicy','Bypass','-File', '...\run-ft3.ps1'`
4. Verify first checkpoint at iter 50 and loss < v2 at the same iteration.

## Stop rule
Maximum **one** automatic escalation (v2 -> v3). If v3 also fails the held-out gate,
stop burning CPU and write the final negative result; next lever is a bigger base
model or GPU, not more epochs on 376M.
