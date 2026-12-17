# Shakespeare LoRA for MobileLLM-376M

A locally trained style adapter that turns the F16 MobileLLM-376M base into an
Elizabethan blank-verse generator. Trained from scratch with llama.cpp b2800 on
the Complete Works of William Shakespeare.

**Verdict:** genuine style transfer, qualified success. It reliably produces
archaic diction and verse rhythm; it is not a coherent scene generator. See
`RESULTS-v3.md` for the honest assessment.

## Quick start

Double-click **`run-shakespeare.cmd`**. Default prompt:

```
HAMLET:
The night is cold, and I have seen a ghost.
```

Custom prompt from PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run-shakespeare.ps1 `
  -Prompt "MACBETH:`nTomorrow, and tomorrow, and tomorrow," -Tokens 160 -Seed 7
```

Compact model (400 MB, slightly less consistent):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run-shakespeare.ps1 `
  -Compact -Prompt "O Romeo, Romeo! wherefore art thou Romeo?"
```

If the compact model ever emits a literal `<s>` token, add `-BanBos`.

## Models

| File | Size | Quality | Recommendation |
|---|---:|---|---|
| `models/MobileLLM-376M-Shakespeare-v3-F16.gguf` | 753 MB | Best; matches the adapter exactly | **Use this** |
| `models/MobileLLM-376M-Shakespeare-v3-Q8_0.gguf` | 400 MB | Close to F16, occasional artifacts | Good compact option |
| `models/MobileLLM-376M-Shakespeare-v3-Q4_K_M.gguf` | 273 MB | Noticeably degraded by fallback quantization | Not recommended |
| `lora-v3/shakespeare-lora-BEST.gguf` | 39 MB | Adapter only (iter 1000) | For use with the F16 base |

F16 needs ~2.4 GB RAM at 512 context; Q8 ~1.5 GB; Q4 ~1 GB.

## Sampling

Recommended: `temp 0.6-0.7`, `repeat-penalty 1.3`, `top-k 40`, `top-p 0.9`,
96-160 tokens. Full-line prompts work much better than a bare speaker label
(`HAMLET:` alone often starts with a number or a modern sentence).

The adapter is a **style** adapter, not an instruction follower. It will not
reliably continue the plot or answer questions; it converts the register of
whatever you give it into archaic verse.

## Examples (seed 42, temp 0.6, repeat-penalty 1.3)

Prompt: `To be, or not to be, that is the question:`

```
The King’s a-menard hath been and now
Has never been.
But what if my lord
Becomes more than he?
And still I am
A man of his nature
Too make him so
As one may do!
```

Prompt: `O Romeo, Romeo! wherefore art thou Romeo?`

```
And thus it is that I have been in the company of my King.
I am a soldier; for if you are not contented with me as your friend and fellow-soldier, do so much more to be satisfied than by mine honour or displeasure:
Be no lesser, O Romeo!
And yet thou art Romeo!
O blessed fountain of thy soul.
```

Prompt: `The castle stood silent in the rain.` (plain prose in, verse out)

```
The day is gone,
And I’ll never go to look at thee
But you will be seen by me
I swear my word
That thy beauty shall not fail
Which no other can see
Is that which none but thou
Wouldst have been left
To bear the rage of your eyes
```

## Files

- `RESULTS-v3.md` — scoreboard, metrics, full assessment.
- `STATUS-v3.md` — run log and training details.
- `final-samples-v3.txt` — six prompts, base vs adapter, seed 42.
- `merged-samples-v3.txt` — merged F16 vs Q4 comparison.
- `data/train-v3.txt` — 1.8 MB training corpus (holdout excluded).
- `data/holdout-v2.txt` — 25 KB held-out evaluation text.
- `lora-v3/` — all v3 adapters/checkpoints; `shakespeare-lora-BEST.gguf` is the chosen one.
- `llama-b2800/` — standalone llama.cpp binaries.
- `run-ft3.ps1` — full reproducible training runner.

## Rebuild / evaluate

```powershell
# sample with the merged F16 model
.\llama-b2800\main.exe -m .\models\MobileLLM-376M-Shakespeare-v3-F16.gguf `
  -p "To be, or not to be, that is the question:" -n 96 -t 6 `
  --temp 0.6 --repeat-penalty 1.3 --seed 42

# sample with the adapter on the base
.\llama-b2800\main.exe -m .\models\MobileLLM-376M-F16.gguf `
  --lora .\lora-v3\shakespeare-lora-BEST.gguf `
  -p "O Romeo, Romeo! wherefore art thou Romeo?" -n 96 -t 6 `
  --temp 0.6 --repeat-penalty 1.3 --seed 42

# held-out perplexity
.\llama-b2800\perplexity.exe -m .\models\MobileLLM-376M-F16.gguf `
  -f .\data\holdout-v2.txt -c 512 -t 6
```

### Adapter scaling

With the adapter (not the merged model), `--lora-scaled <file> <S>` changes the
style strength. Full strength `1.0` gives the strongest Shakespeare voice.
`0.7` is more coherent but noticeably less Shakespearean; below `0.7` the style
mostly disappears. Full strength is the recommended default.

## Training summary

- Base: `MobileLLM-376M-F16.gguf` (376 M params, 32 layers, 32k vocab)
- Corpus: 1.8 MB / 569,941 tokens / 13,868 speeches, one epoch
- Config: ctx 512, batch 1, 6 threads, LoRA r=16 α=16, Adam 5e-4,
  warmup 30, cosine decay, seed 42
- 1,026 optimizer steps, 6 h 34 m, final loss ~3.96
- Held-out PPL: base 23.23 → adapter 47.80 (a style shift, not an LM gain)

## What this is not

This is not a replacement for a large instruct model. The 376 M base has limited
semantic capacity; the adapter can produce the *sound* of Shakespeare far more
reliably than the *sense*. Invented words and logical drift are expected. The
next meaningful quality step is a larger base model (e.g. Qwen2.5-0.5B/1.5B),
not more epochs on this one.
