# MobileLLM-376M Shakespeare LoRA

A locally trained **LoRA style adapter** that turns Meta's small
[MobileLLM-350M](https://huggingface.co/facebook/MobileLLM-350M) model into an
Elizabethan blank-verse generator. Trained from scratch on a CPU-only Windows
machine with standalone **llama.cpp b2800** binaries — no Python, CUDA, or
build toolchain.

**Verdict: genuine style transfer — qualified success.** The adapter reliably
produces archaic diction and blank-verse rhythm, even from plain modern prose
prompts. It is **not** a coherent scene generator: semantic drift, invented
words, and weak prompt adherence are expected. See [`RESULTS-v3.md`](RESULTS-v3.md)
for the full, honest assessment.

## Quick start

1. Download the release files from [Releases](../../releases) and put them in
   place:

   | Download | Put it at |
   |---|---|
   | `MobileLLM-376M-Shakespeare-v3-F16.gguf` | `models/MobileLLM-376M-Shakespeare-v3-F16.gguf` |
   | `MobileLLM-376M-Shakespeare-v3-Q8_0.gguf` (optional) | `models/MobileLLM-376M-Shakespeare-v3-Q8_0.gguf` |
   | `MobileLLM-376M-Shakespeare-v3-Q4_K_M.gguf` (optional) | `models/MobileLLM-376M-Shakespeare-v3-Q4_K_M.gguf` |
   | `shakespeare-lora-BEST.gguf` (optional, adapter only) | `lora-v3/shakespeare-lora-BEST.gguf` |

2. Run it:

   ```powershell
   # Windows: double-click run-shakespeare.cmd, or:
   powershell -NoProfile -ExecutionPolicy Bypass -File .\run-shakespeare.ps1 `
     -Prompt "MACBETH:`nTomorrow, and tomorrow, and tomorrow," -Tokens 160 -Seed 7
   ```

   Compact Q8_0 model (400 MB): add `-Compact`. If it ever emits a literal
   `<s>` token, add `-BanBos`.

   Or call the bundled `llama.cpp` binary directly:

   ```powershell
   .\llama-b2800\main.exe -m .\models\MobileLLM-376M-Shakespeare-v3-F16.gguf `
     -p "To be, or not to be, that is the question:" `
     -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42
   ```

## Release files (v3)

GitHub's 100 MB file limit keeps model weights out of regular git; they are
attached to the [v3 release](../../releases). All files are covered by the
[FAIR Noncommercial Research License](LICENSE-FAIR-NC.md) — see
[License](#license).

| File | Size | SHA-256 | Recommendation |
|---|---:|---|---|
| `MobileLLM-376M-Shakespeare-v3-F16.gguf` | 753,016,224 B | `4576C9830ED3FCA0861137EA173A531C9960E38CEED0ACD21F839355E57435B6` | **Primary — best quality** (needs ~2.4 GB RAM) |
| `MobileLLM-376M-Shakespeare-v3-Q8_0.gguf` | 400,504,288 B | `89CEF0ACE755915606807DD8788E27D176FEC87D9B31F6E9D730EC1FD0D27792` | Good compact option (~1.5 GB RAM); occasional artifacts |
| `MobileLLM-376M-Shakespeare-v3-Q4_K_M.gguf` | 273,169,888 B | `2D2F3593D7F048115943DECC227B0DFC1367DD49D83EBD45D63528636473C80D` | Not recommended — degraded by fallback quantization |
| `shakespeare-lora-BEST.gguf` (adapter, iter 1000) | 39,239,808 B | `310940F23BA501649C33B4FBC43F90691DA16EA82BA8A9AB917931FD51454822` | Adapter only; use with the F16 base |

The base model used for training is the public F16 GGUF from
[`pjh64/MobileLLM-350M-GGUF`](https://huggingface.co/pjh64/MobileLLM-350M-GGUF)
(`MobileLLM-376M-F16.gguf`, 753,016,224 B, SHA-256
`9FB949594AFE395167890DCF53BAC6303E17928EDE70BB151C0AEDB8C0F9F4C0`). The
merged models above are self-contained and do not need the base model at
inference time. The local filename says `376M`; the upstream model card calls
it `MobileLLM-350M`.

Intermediate adapters and resumable checkpoints from v1–v3 (about 10 GB) are
not uploaded; their names and hashes are documented in `RESULTS-v3.md` and
`STATUS-v3.md`.

## Results snapshot

| Metric | v1 | v2 | **v3 (delivered)** |
|---|---|---|---|
| Base | MobileLLM-376M-Q4_K_M | MobileLLM-376M-F16 | **MobileLLM-376M-F16** |
| Corpus | 40 KB | 278 KB | **1.8 MB** |
| Epochs | 5 | 5 | **1** |
| Context | 128 | 512 | **512** |
| LoRA | r=8 α=8 | r=16 α=16 | **r=16 α=16** |
| Adam LR | 5e-4 | 1e-3 | **5e-4** |
| Optimizer steps | 274 | 795 | **1,026** |
| Wall time | 32 m 54 s | 5 h 02 m | **6 h 34 m 54 s** |
| Final train loss | 5.50 | 3.26 (memorized) | **3.70 @ chosen ckpt (1000)** |
| Held-out PPL | not measured | 65.53 | **47.80** (base 23.23) |
| Style | none | unstable | **consistent verse** |

Held-out PPL is deliberately *worse* than the base: the adapter moves
probability mass toward Shakespearean diction and away from modern prose. That
is a **style shift, not a language-model improvement**. v3 cuts v2's held-out
PPL damage by ~18 points.

### Samples (seed 42, temp 0.6, repeat-penalty 1.3, F16 merged model)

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

More comparisons: [`final-samples-v3.txt`](final-samples-v3.txt)
(base vs adapter, six prompts), [`merged-samples-v3.txt`](merged-samples-v3.txt),
[`q8-samples-v3.txt`](q8-samples-v3.txt), [`refine-v3.txt`](refine-v3.txt).

## What this is / isn't

**Works**

- Consistent Elizabethan diction and blank-verse line structure.
- The shift is robust across prompts, including plain modern prose.
- Self-contained merged GGUF models for llama.cpp; runs on a CPU-only machine.
- Reproducible training scripts and logs.

**Doesn't**

- Strong semantic coherence or prompt adherence; invented words
  (“a-menard”, “dothst”, “Amenon”) and logical drift are common.
- Bare speaker prompts (`HAMLET:` alone) often start with a number or a modern
  sentence — use a full line.
- Q4_K_M quality: 193/225 tensors fell back during quantization and style is
  visibly damaged; prefer F16 or Q8_0.
- It is not an instruction follower; it converts the *register* of the input
  into archaic verse rather than reliably continuing a plot or answering
  questions.

**Next lever:** a larger base model (e.g. Qwen2.5-0.5B/1.5B), not more epochs on
this 376M model.

## Repository layout

| Path | Contents |
|---|---|
| `README-Shakespeare-LoRA.md` | Usage guide, sampling settings, model choices, rebuild commands |
| `RESULTS-v3.md` | v3 scoreboard, evidence, artifact hashes, honest assessment |
| `STATUS-v3.md` | v3 run log, checkpoint/scale sweeps, delivery notes |
| `README.md` (this file) | Public repo landing page |
| `README-v1.md`, `RESULTS.md`, `STATUS-v2.md`, `STATUS.md`, `RECURSION.md` | Historical v1/v2 records (preserved) |
| `run-shakespeare.ps1`, `run-shakespeare.cmd` | Clean one-command launcher |
| `run-ft.ps1`, `run-ft2.ps1`, `run-ft3.ps1`, `build-v3-data.ps1`, `final-samples.ps1`, `sweep-v3.ps1`, `refine-final.ps1`, `make-deliverable.ps1`, `evaluate-final.ps1` | Training / evaluation / merge / quantization scripts |
| `data/train-v3.txt` | 1.8 MB training corpus (569,941 tokens, 13,868 speeches) |
| `data/holdout-v2.txt` | 25 KB held-out *Winter's Tale* excerpt used for PPL |
| `data/pg100.txt` | Project Gutenberg *Complete Works of Shakespeare* source text |
| `llama-b2800/` | Standalone llama.cpp b2800 Windows x64 binaries + MIT license |
| `models/README.md` | Where the release models go |
| `lora-v3/README.md` | Where the adapter goes; omitted checkpoints info |
| `*.log`, `*.txt` | Raw training logs, sweeps, sample outputs and verification evidence |

The historical scripts and logs contain the original authoring path
(`C:\Users\Clubhouse1\Documents\mobilellm-lora\...`). `run-shakespeare.ps1` is
path-relative and works from any checkout folder. To rerun training, point the
training scripts at your own base model path.

## Training summary

- Base: `MobileLLM-376M-F16.gguf` (MobileLLM-350M architecture, F16 GGUF)
- Corpus: 1.8 MB / 569,941 tokens / 13,868 speeches, **one epoch**, split
  stratified from Gutenberg *Complete Works*; held-out *Winter's Tale* excerpt
  excluded
- Config: ctx 512, batch 1, 6 threads, LoRA r=16 α=16, Adam 5e-4, warmup 30,
  cosine decay, seed 42, 1,026 optimizer steps, 6 h 34 m 54 s on CPU
- Selected checkpoint: **iter 1000** (PPL 47.80 vs 47.85 at 1026; slightly more
  coherent sample), merged at scale 1.0
- Full training command: `. \run-ft3.ps1` (Windows PowerShell, ~6.5 h) — see
  [`README-Shakespeare-LoRA.md`](README-Shakespeare-LoRA.md)

## License

- **Scripts, documentation, and written analysis** in this repository are
  released under the [MIT License](LICENSE).
- **Model weights and derivative works** — including the merged v3 GGUFs and the
  LoRA adapter — are derived from Meta's MobileLLM and are governed by the
  [FAIR Noncommercial Research License](LICENSE-FAIR-NC.md). They may be used,
  reproduced, and distributed **only for non-commercial research use**, and
  redistribution must include that license. You are responsible for complying
  with it.
- `llama-b2800/` binaries are from llama.cpp under the MIT License
  (`llama-b2800/llama.cpp.txt`).
- Training text is William Shakespeare's *Complete Works* from Project
  Gutenberg (public domain; see the header of `data/pg100.txt`).

Not affiliated with or endorsed by Meta, Jane Street, or the llama.cpp project.
