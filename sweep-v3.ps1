$ErrorActionPreference = 'Continue'
$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$per  = Join-Path $root 'llama-b2800\perplexity.exe'
$main = Join-Path $root 'llama-b2800\main.exe'
$model = Join-Path $root 'models\MobileLLM-376M-F16.gguf'
$hold = Join-Path $root 'data\holdout-v2.txt'
$out  = Join-Path $root 'sweep-v3.txt'
$samp = Join-Path $root 'sweep-samples-v3.txt'
$dir  = Join-Path $root 'lora-v3'

function Get-Ppl([string]$text) {
    if ($text -match 'PPL = ([0-9.]+)') { return $matches[1] }
    return 'n/a'
}

"=== v3 holdout checkpoint sweep $(Get-Date -Format o) ===" | Out-File -FilePath $out -Encoding utf8

$t0 = Get-Date
$baseText = (& $per -m $model -f $hold -c 512 -t 6 2>&1 | Out-String)
$base = Get-Ppl $baseText
"base                     PPL = $base   ($([math]::Round(((Get-Date)-$t0).TotalSeconds,1))s)" | Out-File -FilePath $out -Append -Encoding utf8

$iters = @()
foreach ($it in 50,100,150,200,250,300,400,500,600,700,800,900,1000,1100) {
    if (Test-Path (Join-Path $dir "shakespeare-lora-$it.gguf")) { $iters += $it }
}
$all = Get-ChildItem $dir -Filter 'shakespeare-lora-*.gguf' | Where-Object { $_.Name -notmatch 'LATEST' } |
    ForEach-Object { if ($_.BaseName -match '-(\d+)$') { [int]$matches[1] } } | Sort-Object
if ($all) {
    $final = $all[-1]
    if ($iters -notcontains $final) { $iters += $final }
}

foreach ($it in $iters) {
    $f = Join-Path $dir "shakespeare-lora-$it.gguf"
    $t = Get-Date
    $text = (& $per -m $model --lora $f -f $hold -c 512 -t 6 2>&1 | Out-String)
    $ppl = Get-Ppl $text
    $secs = [math]::Round(((Get-Date)-$t).TotalSeconds,1)
    $verdict = ''
    if (($base -ne 'n/a') -and ($ppl -ne 'n/a')) {
        $pct = [math]::Round((([double]$base - [double]$ppl) / [double]$base) * 100, 1)
        $verdict = "gain=$pct%"
    }
    ("iter {0,-4} PPL = {1,-9} {2,-12} ({3}s)" -f $it, $ppl, $verdict, $secs) | Out-File -FilePath $out -Append -Encoding utf8
}

"`r`n=== v3 style sweep, prompt='HAMLET:\nThe night is cold, and I have seen a ghost.' temp 0.6 rp 1.3 seed 42 ===" | Out-File -FilePath $samp -Encoding utf8
$sampleIters = @(200,250,300,400,500,600,700,800,900,1000) + $final
foreach ($it in ($sampleIters | Select-Object -Unique)) {
    $f = Join-Path $dir "shakespeare-lora-$it.gguf"
    if (-not (Test-Path $f)) { continue }
    "`r`n--- iter $it ---" | Out-File -FilePath $samp -Append -Encoding utf8
    (& $main -m $model --lora $f -p "HAMLET:`nThe night is cold, and I have seen a ghost." -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $samp -Append -Encoding utf8
}

"`r`n=== sweep finished $(Get-Date -Format o) ===" | Out-File -FilePath $out -Append -Encoding utf8
Get-Content $out
