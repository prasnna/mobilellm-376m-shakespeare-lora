# Release assets — v3

These files are attached to the GitHub Release (not stored in git because of
GitHub's 100 MB per-file limit). Download them from the repository's Releases
page and place them in the directories below to match the paths used in the
docs and scripts.

| Release asset | Put at | Size (bytes) | SHA-256 |
|---|---|---:|---|
| `MobileLLM-376M-Shakespeare-v3-F16.gguf` | `models/MobileLLM-376M-Shakespeare-v3-F16.gguf` | 753,016,224 | `4576C9830ED3FCA0861137EA173A531C9960E38CEED0ACD21F839355E57435B6` |
| `MobileLLM-376M-Shakespeare-v3-Q8_0.gguf` | `models/MobileLLM-376M-Shakespeare-v3-Q8_0.gguf` | 400,504,288 | `89CEF0ACE755915606807DD8788E27D176FEC87D9B31F6E9D730EC1FD0D27792` |
| `MobileLLM-376M-Shakespeare-v3-Q4_K_M.gguf` | `models/MobileLLM-376M-Shakespeare-v3-Q4_K_M.gguf` | 273,169,888 | `2D2F3593D7F048115943DECC227B0DFC1367DD49D83EBD45D63528636473C80D` |
| `shakespeare-lora-BEST.gguf` | `lora-v3/shakespeare-lora-BEST.gguf` | 39,239,808 | `310940F23BA501649C33B4FBC43F90691DA16EA82BA8A9AB917931FD51454822` |

Verify after download (PowerShell):

```powershell
Get-FileHash .\models\MobileLLM-376M-Shakespeare-v3-F16.gguf -Algorithm SHA256
```

## Which file to use

- **F16** — primary deliverable; reproduces the adapter's samples exactly and
  gives the most consistent Shakespeare voice. Needs ~2.4 GB RAM at 512 ctx.
- **Q8_0** — compact option (400 MB, ~1.5 GB RAM). Close to F16 but slightly
  less consistent; once emitted a literal `<s>` token, avoidable with
  `--logit-bias 1-100` (`run-shakespeare.ps1 -Compact -BanBos`).
- **Q4_K_M** — not recommended. During quantization 193 of 225 tensors fell back
  and style/coherence degraded noticeably.
- **`shakespeare-lora-BEST.gguf`** — the selected LoRA adapter (iter 1000) for
  applying to the F16 base with
  `main.exe -m models/MobileLLM-376M-F16.gguf --lora lora-v3/shakespeare-lora-BEST.gguf`.

## Base model reference

- Upstream GGUF: `pjh64/MobileLLM-350M-GGUF` on Hugging Face
- Base used for training: `MobileLLM-376M-F16.gguf`, 753,016,224 bytes,
  SHA-256 `9FB949594AFE395167890DCF53BAC6303E17928EDE70BB151C0AEDB8C0F9F4C0`
- Base Q4_K_M reference: `MobileLLM-376M-Q4_K_M.gguf`, 273,169,888 bytes,
  SHA-256 `A6BA398F80FFDD93F627E66C1BAD217AF6A7F0E142E667FA9BEFADAB03E33870`
- Underlying model: Meta `facebook/MobileLLM-350M`, FAIR Noncommercial Research
  License (see `LICENSE-FAIR-NC.md`).

## Omitted intermediate artifacts

The local workspace also held intermediate checkpoints/adapters across v1–v3
(~10 GB: e.g. `lora-v3/shakespeare-chk-*.gguf` 117,658,208 B each,
`lora-v3/shakespeare-lora-*.gguf` 39,239,808 B each). They are intentionally
not uploaded to GitHub; their hashes and selection notes are in
`RESULTS-v3.md` and `STATUS-v3.md`.
