$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$main = Join-Path $root 'llama-b2800\main.exe'
$f16  = Join-Path $root 'models\MobileLLM-376M-Shakespeare-v3-F16.gguf'
$q4   = Join-Path $root 'models\MobileLLM-376M-Shakespeare-v3-Q4_K_M.gguf'
$out  = Join-Path $root 'merged-samples-v3.txt'

$prompts = @(
    "To be, or not to be, that is the question:",
    "O Romeo, Romeo! wherefore art thou Romeo?",
    "The castle stood silent in the rain."
)

"=== merged model comparison $(Get-Date -Format o) ===" | Out-File -FilePath $out -Encoding utf8
foreach ($m in @(@('merged F16', $f16), @('merged Q4_K_M', $q4))) {
    "`r`n################ $($m[0]) ################" | Out-File -FilePath $out -Append -Encoding utf8
    foreach ($p in $prompts) {
        "`r`n--- prompt ---" | Out-File -FilePath $out -Append -Encoding utf8
        $p | Out-File -FilePath $out -Append -Encoding utf8
        "--- output ---" | Out-File -FilePath $out -Append -Encoding utf8
        (& $main -m $m[1] -p $p -n 96 -t 6 --temp 0.6 --repeat-penalty 1.3 --seed 42 --no-display-prompt 2>$null) | Out-File -FilePath $out -Append -Encoding utf8
    }
}
"`r`n=== done $(Get-Date -Format o) ===" | Out-File -FilePath $out -Append -Encoding utf8
Get-Content $out
