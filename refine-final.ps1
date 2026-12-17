$ErrorActionPreference = 'Continue'
$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$main = Join-Path $root 'llama-b2800\main.exe'
$per  = Join-Path $root 'llama-b2800\perplexity.exe'
$model = Join-Path $root 'models\MobileLLM-376M-F16.gguf'
$hold = Join-Path $root 'data\holdout-v2.txt'
$out  = Join-Path $root 'refine-v3.txt'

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

"=== v3 refinement $(Get-Date -Format o) ===" | Out-File -FilePath $out -Encoding utf8

# 1) checkpoint 1000, full strength
$l1000 = Join-Path $root 'lora-v3\shakespeare-lora-1000.gguf'
"`r`n################ CHECKPOINT 1000 / scale 1.0 ################" | Out-File -FilePath $out -Append -Encoding utf8
foreach ($p in $prompts) {
    "`r`n--- prompt ---" | Out-File -FilePath $out -Append -Encoding utf8
    $p | Out-File -FilePath $out -Append -Encoding utf8
    "--- output ---" | Out-File -FilePath $out -Append -Encoding utf8
    (& $main -m $model --lora $l1000 -p $p -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $out -Append -Encoding utf8
}

# 2) checkpoint 1026 at scale 0.85
$l1026 = Join-Path $root 'lora-v3\shakespeare-lora-1026.gguf'
foreach ($scale in 0.85,0.9) {
    "`r`n################ CHECKPOINT 1026 / scale $scale ################" | Out-File -FilePath $out -Append -Encoding utf8
    foreach ($p in $prompts) {
        "`r`n--- prompt ---" | Out-File -FilePath $out -Append -Encoding utf8
        $p | Out-File -FilePath $out -Append -Encoding utf8
        "--- output ---" | Out-File -FilePath $out -Append -Encoding utf8
        (& $main -m $model --lora-scaled $l1026 $scale -p $p -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $out -Append -Encoding utf8
    }
    $t = Get-Date
    $text = (& $per -m $model --lora-scaled $l1026 $scale -f $hold -c 512 -t 6 2>&1 | Out-String)
    $ppl = Get-Ppl $text
    "holdout PPL at scale $scale = $ppl  ($([math]::Round(((Get-Date)-$t).TotalSeconds,1))s)" | Out-File -FilePath $out -Append -Encoding utf8
}

# 3) tighter sampler at full strength (temp 0.5, rp 1.4)
"`r`n################ CHECKPOINT 1026 / scale 1.0 / temp 0.5 / rp 1.4 ################" | Out-File -FilePath $out -Append -Encoding utf8
foreach ($p in $prompts[0], $prompts[2]) {
    "`r`n--- prompt ---" | Out-File -FilePath $out -Append -Encoding utf8
    $p | Out-File -FilePath $out -Append -Encoding utf8
    "--- output ---" | Out-File -FilePath $out -Append -Encoding utf8
    (& $main -m $model --lora $l1026 -p $p -n 96 -t 6 --temp 0.5 --repeat-penalty 1.4 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $out -Append -Encoding utf8
}

"`r`n=== done $(Get-Date -Format o) ===" | Out-File -FilePath $out -Append -Encoding utf8
Get-Content $out
