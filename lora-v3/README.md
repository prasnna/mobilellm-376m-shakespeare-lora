# lora-v3/

The selected adapter is attached to the GitHub Release as
`shakespeare-lora-BEST.gguf` (iter 1000, 39,239,808 bytes, SHA-256
`310940F23BA501649C33B4FBC43F90691DA16EA82BA8A9AB917931FD51454822`).
Download it from Releases and place it here as `shakespeare-lora-BEST.gguf`.

The other v3 adapters (`shakespeare-lora-50.gguf` … `shakespeare-lora-1026.gguf`,
39,239,808 bytes each) and resumable training checkpoints
(`shakespeare-chk-50.gguf` … `shakespeare-chk-LATEST.gguf`, 117,658,208 bytes
each) from the local training workspace are not uploaded. The final-step
adapter (iter 1026) and final resumable checkpoint have SHA-256
`CB4C560BE7F42A94DC0099911EC9C9AFE60E336CAB6E6EFBA6BBC58565E97987`; full
selection notes and sweep evidence are in `../RESULTS-v3.md` and
`../STATUS-v3.md`.

Run the adapter on the F16 base:

```powershell
.\llama-b2800\main.exe -m .\models\MobileLLM-376M-F16.gguf `
  --lora .\lora-v3\shakespeare-lora-BEST.gguf `
  -p "O Romeo, Romeo! wherefore art thou Romeo?" -n 96 -t 6 `
  --temp 0.6 --repeat-penalty 1.3 --seed 42
```

Note: you need the base F16 model for adapter-only inference; the merged v3
models in Releases already include the adapter.
