$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$main = Join-Path $root 'llama-b2800\main.exe'
$model = Join-Path $root 'models\MobileLLM-376M-Q4_K_M.gguf'
$lora = Join-Path $root 'lora\shakespeare-lora-LATEST.gguf'
$out = Join-Path $root 'verify-output.txt'

if (-not (Test-Path $lora)) {
    "No adapter found at $lora. Wait for training to finish."
    exit 1
}

$prompt = "From fairest creatures we desire increase,`nThat thereby beauty's rose"

"=== base model ===" | Out-File -FilePath $out -Encoding utf8
"prompt: $($prompt -replace "`n", ' / ')" | Out-File -FilePath $out -Append -Encoding utf8
& $main -m $model -p $prompt -n 64 -t 6 --temp 0.7 -s 42 2>&1 |
    Out-File -FilePath $out -Append -Encoding utf8

"`n=== with Shakespeare LoRA ===" | Out-File -FilePath $out -Append -Encoding utf8
& $main -m $model --lora $lora -p $prompt -n 64 -t 6 --temp 0.7 -s 42 2>&1 |
    Out-File -FilePath $out -Append -Encoding utf8

"Wrote $out"
