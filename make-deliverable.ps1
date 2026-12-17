param(
    [Parameter(Mandatory = $true)][string]$Lora,
    [string]$Tag = 'final',
    [double]$Scale = 1.0
)

$ErrorActionPreference = 'Continue'
$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$bin  = Join-Path $root 'llama-b2800'
$base = Join-Path $root 'models\MobileLLM-376M-F16.gguf'
$merged = Join-Path $root "models\MobileLLM-376M-Shakespeare-$Tag-F16.gguf"
$q4     = Join-Path $root "models\MobileLLM-376M-Shakespeare-$Tag-Q4_K_M.gguf"
$log    = Join-Path $root "deliverable-$Tag.txt"

if (-not (Test-Path $Lora)) { throw "LoRA not found: $Lora" }
if (-not (Test-Path $base)) { throw "Base model not found: $base" }

"=== deliverable $Tag $(Get-Date -Format o) ===" | Out-File -FilePath $log -Encoding utf8
"adapter: $Lora  ($((Get-Item $Lora).Length) bytes)  scale $Scale" | Out-File -FilePath $log -Append -Encoding utf8

"merging with export-lora..." | Out-File -FilePath $log -Append -Encoding utf8
if ($Scale -eq 1.0) {
    & (Join-Path $bin 'export-lora.exe') -m $base -o $merged -l $Lora -t 6 *>> $log
} else {
    & (Join-Path $bin 'export-lora.exe') -m $base -o $merged -s $Lora $Scale -t 6 *>> $log
}
$code = $LASTEXITCODE
"export-lora exit: $code" | Out-File -FilePath $log -Append -Encoding utf8
if ($code -ne 0 -or -not (Test-Path $merged)) { throw "export-lora failed (exit $code)" }
"merged: $merged  ($((Get-Item $merged).Length) bytes)" | Out-File -FilePath $log -Append -Encoding utf8

"quantizing to Q4_K_M..." | Out-File -FilePath $log -Append -Encoding utf8
& (Join-Path $bin 'quantize.exe') $merged $q4 Q4_K_M 6 *>> $log
$code = $LASTEXITCODE
"quantize exit: $code" | Out-File -FilePath $log -Append -Encoding utf8
if ($code -ne 0 -or -not (Test-Path $q4)) { throw "quantize failed (exit $code)" }
"quantized: $q4  ($((Get-Item $q4).Length) bytes)" | Out-File -FilePath $log -Append -Encoding utf8

# Smoke tests with clean text output
"`r`n=== merged F16 sample ===" | Out-File -FilePath $log -Append -Encoding utf8
(& (Join-Path $bin 'main.exe') -m $merged -p 'HAMLET:' -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $log -Append -Encoding utf8
"`r`n=== Q4_K_M sample ===" | Out-File -FilePath $log -Append -Encoding utf8
(& (Join-Path $bin 'main.exe') -m $q4 -p 'HAMLET:' -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $log -Append -Encoding utf8

"`r`n=== sha256 ===" | Out-File -FilePath $log -Append -Encoding utf8
(Get-FileHash $merged -Algorithm SHA256).Hash + "  $merged" | Out-File -FilePath $log -Append -Encoding utf8
(Get-FileHash $q4 -Algorithm SHA256).Hash + "  $q4" | Out-File -FilePath $log -Append -Encoding utf8

Get-Content $log -Tail 40
