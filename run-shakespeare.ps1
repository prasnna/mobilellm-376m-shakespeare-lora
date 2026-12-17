param(
    [string]$Prompt = "HAMLET:
The night is cold, and I have seen a ghost.",
    [int]$Tokens = 128,
    [int]$Seed = 42,
    [double]$Temp = 0.6,
    [double]$RepeatPenalty = 1.3,
    [switch]$Compact,
    [switch]$BanBos
)

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$main  = Join-Path $root 'llama-b2800\main.exe'

$model = if ($Compact) {
    Join-Path $root 'models\MobileLLM-376M-Shakespeare-v3-Q8_0.gguf'
} else {
    Join-Path $root 'models\MobileLLM-376M-Shakespeare-v3-F16.gguf'
}

if (-not (Test-Path $model)) { throw "Model not found: $model" }
if (-not (Test-Path $main))  { throw "llama.cpp main.exe not found: $main" }

$extra = @()
if ($BanBos) { $extra += @('--logit-bias', '1-100') }

$errFile = Join-Path $env:TEMP 'shakespeare-launcher-stderr.txt'
Write-Host '--- prompt ---'
Write-Host $Prompt
Write-Host '--- output ---'

$generated = & $main -m $model -p $Prompt -n $Tokens -t 6 --temp $Temp `
    --repeat-penalty $RepeatPenalty --seed $Seed --no-display-prompt @extra 2> $errFile

if ($LASTEXITCODE -ne 0) {
    Write-Host "llama.cpp exited with code $LASTEXITCODE"
    if (Test-Path $errFile) { Get-Content $errFile -Tail 15 }
} else {
    $generated | ForEach-Object { Write-Host $_ }
}
