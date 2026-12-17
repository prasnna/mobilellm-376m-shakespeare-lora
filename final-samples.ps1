param(
    [Parameter(Mandatory = $true)][string]$Lora,
    [string]$Tag = 'final',
    [switch]$IncludeBase
)

$ErrorActionPreference = 'Continue'
$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$main = Join-Path $root 'llama-b2800\main.exe'
$model = Join-Path $root 'models\MobileLLM-376M-F16.gguf'
$out = Join-Path $root "final-samples-$Tag.txt"

if (-not (Test-Path $Lora)) { throw "LoRA not found: $Lora" }

$prompts = @(
    "HAMLET:`nThe night is cold, and I have seen a ghost.",
    "To be, or not to be, that is the question:",
    "O Romeo, Romeo! wherefore art thou Romeo?",
    "MACBETH:`nTomorrow, and tomorrow, and tomorrow,",
    "The castle stood silent in the rain.",
    "KING LEAR:`nBlow, winds, and crack your cheeks!"
)

"=== final samples: $Tag $(Get-Date -Format o) ===" | Out-File -FilePath $out -Encoding utf8
"adapter: $Lora" | Out-File -FilePath $out -Append -Encoding utf8
"settings: temp 0.6, repeat-penalty 1.3, top-k 40, top-p 0.9, seed 42, 96 tokens, ctx default" | Out-File -FilePath $out -Append -Encoding utf8

foreach ($p in $prompts) {
    "`r`n################ PROMPT ################" | Out-File -FilePath $out -Append -Encoding utf8
    $p | Out-File -FilePath $out -Append -Encoding utf8
    "################ OUTPUT ################" | Out-File -FilePath $out -Append -Encoding utf8
    (& $main -m $model --lora $Lora -p $p -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $out -Append -Encoding utf8

    if ($IncludeBase) {
        "`r`n--- base (no adapter) ---" | Out-File -FilePath $out -Append -Encoding utf8
        (& $main -m $model -p $p -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $out -Append -Encoding utf8
    }
}

"`r`n=== end $(Get-Date -Format o) ===" | Out-File -FilePath $out -Append -Encoding utf8
Get-Content $out
