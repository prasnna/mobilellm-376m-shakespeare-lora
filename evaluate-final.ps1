$ErrorActionPreference = 'Continue'
$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$main = Join-Path $root 'llama-b2800\main.exe'
$per  = Join-Path $root 'llama-b2800\perplexity.exe'
$model = Join-Path $root 'models\MobileLLM-376M-F16.gguf'
$hold = Join-Path $root 'data\holdout-v2.txt'
$out  = Join-Path $root 'candidates-v3.txt'
$sout = Join-Path $root 'scale-test-v3.txt'

function Get-Ppl([string]$text) {
    if ($text -match 'PPL = ([0-9.]+)') { return $matches[1] }
    return 'n/a'
}

$prompts = @(
    "To be, or not to be, that is the question:",
    "O Romeo, Romeo! wherefore art thou Romeo?",
    "HAMLET:`nThe night is cold, and I have seen a ghost.",
    "The castle stood silent in the rain."
)

"=== v3 candidate checkpoints $(Get-Date -Format o) ===" | Out-File -FilePath $out -Encoding utf8
foreach ($it in 800,900,1026) {
    $lora = Join-Path $root "lora-v3\shakespeare-lora-$it.gguf"
    if (-not (Test-Path $lora)) { continue }
    "`r`n######################## CHECKPOINT $it ########################" | Out-File -FilePath $out -Append -Encoding utf8
    foreach ($p in $prompts) {
        "`r`n--- prompt ---" | Out-File -FilePath $out -Append -Encoding utf8
        $p | Out-File -FilePath $out -Append -Encoding utf8
        "--- output ---" | Out-File -FilePath $out -Append -Encoding utf8
        (& $main -m $model --lora $lora -p $p -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $out -Append -Encoding utf8
    }
}

"=== v3 scale test, checkpoint 900 $(Get-Date -Format o) ===" | Out-File -FilePath $sout -Encoding utf8
$lora900 = Join-Path $root 'lora-v3\shakespeare-lora-900.gguf'
foreach ($scale in 0.5,0.7,1.0) {
    "`r`n######################## SCALE $scale ########################" | Out-File -FilePath $sout -Append -Encoding utf8
    foreach ($p in $prompts[0], $prompts[2]) {
        "`r`n--- prompt ---" | Out-File -FilePath $sout -Append -Encoding utf8
        $p | Out-File -FilePath $sout -Append -Encoding utf8
        "--- output ---" | Out-File -FilePath $sout -Append -Encoding utf8
        (& $main -m $model --lora-scaled $lora900 $scale -p $p -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $sout -Append -Encoding utf8
    }
    $t = Get-Date
    $text = (& $per -m $model --lora-scaled $lora900 $scale -f $hold -c 512 -t 6 2>&1 | Out-String)
    $ppl = Get-Ppl $text
    "holdout PPL at scale $scale = $ppl  ($([math]::Round(((Get-Date)-$t).TotalSeconds,1))s)" | Out-File -FilePath $sout -Append -Encoding utf8
}

"`r`n=== done $(Get-Date -Format o) ===" | Out-File -FilePath $sout -Append -Encoding utf8
Get-Content $sout
