# models/

Model weights are attached to the GitHub Release (files are too large for
regular git). Download the assets from the Releases page and place them here
with these exact names:

- `MobileLLM-376M-Shakespeare-v3-F16.gguf` — **recommended**, 753 MB
- `MobileLLM-376M-Shakespeare-v3-Q8_0.gguf` — compact, 400 MB
- `MobileLLM-376M-Shakespeare-v3-Q4_K_M.gguf` — not recommended, 273 MB

The merged v3 models are self-contained (base + adapter); you only need one of
them to run `run-shakespeare.ps1` / `run-shakespeare.cmd`.

To use the adapter instead of a merged model, also download
`shakespeare-lora-BEST.gguf` into `../lora-v3/` and the base model
`MobileLLM-376M-F16.gguf` (from `pjh64/MobileLLM-350M-GGUF` on Hugging Face,
SHA-256 `9FB949594AFE395167890DCF53BAC6303E17928EDE70BB151C0AEDB8C0F9F4C0`)
into this folder. See `../RELEASE-ASSETS.md` for hashes and details.
