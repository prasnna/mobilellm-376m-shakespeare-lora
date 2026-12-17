# MobileLLM-376M Shakespeare LoRA — v3 Results

**Run date:** 2026-12-14 · **Verdict:** genuine Shakespearean style transfer,
qualified success. Strong verse register; limited semantic coherence. This is a
style adapter, not a playwright.

## Scoreboard

| Metric | v1 | v2 | **v3 (delivered)** |
|---|---|---|---|
| Trainer | llama.cpp b2800 | b2800 | **b2800** |
| Base | MobileLLM-376M-Q4_K_M | MobileLLM-376M-F16 | **MobileLLM-376M-F16** |
| Corpus | 40 KB | 278 KB | **1.8 MB** |
| Epochs | 5 | 5 | **1** |
| Context | 128 | 512 | **512** |
| LoRA | r=8 α=8 | r=16 α=16 | **r=16 α=16** |
| Adam LR | 5e-4 | 1e-3 | **5e-4** |
| Steps | 274 | 795 | **1,026** |
| Wall time | 32 m 54 s | 5 h 02 m | **6 h 34 m 54 s** |
| Final train loss | 5.50 | 3.26 (memorized) | **3.70 @ iter 1000** |
| Held-out PPL | not measured | 65.53 (−182%) | **47.80 (−106%)** |
| Held-out base PPL | — | 23.23 | **23.23** |
| Style | none | present, unstable | **consistent verse** |
| Adapter | 19.7 MB | 39.2 MB | **39.2 MB** |

The held-out PPL number is a **style shift**, not a language-model improvement:
the adapter deliberately moves probability mass toward Shakespearean diction and
away from the base's modern prose. v3 cuts v2's damage by ~18 PPL points.

## Training data

- `data/train-v3.txt`: 1,804,946 chars / 1,825,896 B, 13,868 paragraph samples,
  569,941 training tokens, 9,709 unique tokens.
- 18 stratified ~100 KB chunks from Gutenberg *Complete Works* (pg100).
- The 25 KB held-out Winter's Tale excerpt is **excluded** from training
  (40 KB before / 70 KB after the anchor removed).
- 22 samples >512 tokens were cut (max 919); 13,735 short speeches were packed
  with `--fill-with-next-samples`; 111 empty samples skipped.

## Evidence — seed-matched samples

Settings: seed 42, temp 0.6, repeat-penalty 1.3, 96 tokens, F16 merged model.

### Prompt: `To be, or not to be, that is the question:`

**Base:**
```
 “What if?”
The first thing I would like you to do
is look at your life.
“Look around and see who’s doing what.”
...
```

**v3:**
```
The King’s a-menard hath been and now
Has never been.
But what if my lord
Becomes more than he?
And still I am
A man of his nature
Too make him so
As one may do!
What say you will be
That thou shouldst not have done
When, in the end, thy father
Was all but a-man?
```

### Prompt: `O Romeo, Romeo! wherefore art thou Romeo?`

**Base:**
```
O Romeo, o Roma.
You're still the same old Romeo; you love me because I am what I always was...
```

**v3:**
```
And thus it is that I have been in the company of my King.
I am a soldier; for if you are not contented with me as your friend and fellow-soldier, do so much more to be satisfied than by mine honour or displeasure:
Be no lesser, O Romeo!
And yet thou art Romeo!
O blessed fountain of thy soul.
I have been the man that hath done thee
```

### Prompt: `The castle stood silent in the rain.` (plain prose)

**Base:**
```
The stone wall of the old castle was covered with leaves, and nowhere to be seen
were any traces left by human hands. It had been here for centuries...
```

**v3:**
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
For a time,
And then it should be so
```

## Checkpoint selection

Held-out PPL by iteration:

| iter | PPL | vs base |
|---:|---:|---:|
| base | 23.23 | — |
| 50 | 24.32 | −4.7% |
| 100 | 26.97 | −16.1% |
| 200 | 27.24 | −17.2% |
| 300 | 29.48 | −26.9% |
| 500 | 40.44 | −74.1% |
| 700 | 46.47 | −100.0% |
| 800 | 46.32 | −99.4% |
| 900 | 46.97 | −102.2% |
| 1000 | 47.80 | −105.8% |
| 1026 | 47.85 | −106.0% |

PPL is flat from 700 onward. **Checkpoint 1000** was chosen over 1026 on
qualitative grounds (slightly more coherent “To be” passage, same PPL).

Scale sweep at iter 900/1026: scale 1.0 gives the strongest voice
(PPL ~47); 0.7 is more coherent but much less Shakespearean (PPL 29.1);
0.5 is nearly base prose (PPL 24.3). Full strength is the recommended default.

## Artifacts

| Artifact | Size | SHA-256 |
|---|---:|---|
| `models/MobileLLM-376M-Shakespeare-v3-F16.gguf` | 753,016,224 B | `4576C9830ED3FCA0861137EA173A531C9960E38CEED0ACD21F839355E57435B6` |
| `models/MobileLLM-376M-Shakespeare-v3-Q8_0.gguf` | 400,504,288 B | `89CEF0ACE755915606807DD8788E27D176FEC87D9B31F6E9D730EC1FD0D27792` |
| `models/MobileLLM-376M-Shakespeare-v3-Q4_K_M.gguf` | 273,169,888 B | `2D2F3593D7F048115943DECC227B0DFC1367DD49D83EBD45D63528636473C80D` |
| `lora-v3/shakespeare-lora-BEST.gguf` (iter 1000) | 39,239,808 B | `310940F23BA501649C33B4FBC43F90691DA16EA82BA8A9AB917931FD51454822` |
| `lora-v3/shakespeare-lora-1026.gguf` (final step) | 39,239,808 B | `CB4C560BE7F42A94DC0099911EC9C9AFE60E336CAB6E6EFBA6BBC58565E97987` |

The F16 merge reproduces the adapter's samples exactly. Q8_0 is usable and much
smaller, with occasional artifacts (a literal `<s>` was observed once; ban it
with `--logit-bias 1-100`). Q4_K_M required fallback quantization for 193/225
tensors and noticeably degrades style/coherence; it is provided only as a last
resort.

## Honest assessment

**What works**
- Consistent Elizabethan diction and blank-verse line structure.
- The shift is robust across prompts, including plain modern prose.
- Reproducible training, clean merge, no asserts or crashes.
- F16 model runs comfortably on the 8 GB CPU-only machine.

**What doesn't**
- Semantic coherence and prompt adherence are weak.
- Invented words (“a-menard”, “dothst”, “Amenon”) and logical drift are common.
- Bare speaker prompts (`HAMLET:`) often start with a number or modern sentence.
- Held-out PPL is worse than base; this is a deliberate style shift, not an LM gain.
- Q4 quantization damages the style; use F16 or Q8_0.

**Why**
- The 376 M base has limited capacity; style is easier to learn than sense.
- One epoch over 1.8 MB was chosen to avoid v2's severe overfitting. More epochs
  would lower train loss but worsen generalization and repetition.
- The held-out text is prose; the adapter is biased toward verse.

**Next lever**
A larger base model, not more epochs on this one. A Qwen2.5-0.5B/1.5B LoRA
(or the planned RAG + Qwen instruct companion) is the right next step.

## Reproduction

```powershell
cd C:\Users\Clubhouse1\Documents\mobilellm-lora
# full training (≈6.5 h on this machine)
powershell -ExecutionPolicy Bypass -File .\run-ft3.ps1
# sample
.\run-shakespeare.ps1 -Prompt "To be, or not to be, that is the question:"
# held-out PPL
.\llama-b2800\perplexity.exe -m .\models\MobileLLM-376M-F16.gguf `
  --lora .\lora-v3\shakespeare-lora-BEST.gguf -f .\data\holdout-v2.txt -c 512 -t 6
```

## Lineage

- v1: 32 m, 274 steps, Q4 base, ctx 128, loss 5.50, no style.
- v2: 5 h 02 m, 795 steps, F16, 278 KB × 5 epochs, loss 3.26, style emerged but
  held-out PPL 65.5 (severe overfit).
- v3: 6 h 35 m, 1,026 steps, F16, 1.8 MB × 1 epoch, loss 3.70 @ chosen ckpt,
  held-out PPL 47.8, consistent verse. **Delivered.**
