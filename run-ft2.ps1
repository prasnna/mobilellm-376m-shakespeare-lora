$ErrorActionPreference = 'Continue'

$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

$root = $PSScriptRoot
$bin  = Join-Path $root 'llama-b2800\finetune.exe'
$main = Join-Path $root 'llama-b2800\main.exe'
$per  = Join-Path $root 'llama-b2800\perplexity.exe'
$dir  = Join-Path $root 'data'
$outDir = Join-Path $root 'lora-v2'
$log  = Join-Path $root 'training-v2.log'
$done = Join-Path $root 'TRAINING_DONE-v2.txt'
$sampleOut = Join-Path $root 'sample-output-v2.txt'
$pplOut = Join-Path $root 'perplexity-v2.txt'

New-Item -ItemType Directory -Force -Path $outDir | Out-Null

# Single-instance guard
$mutex = New-Object System.Threading.Mutex($false, 'Global\MobileLLM-LoRA-FT-v2')
if (-not $mutex.WaitOne(0)) { exit 0 }

# Keep the machine awake while training
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class PowerKeepAwakeV2 {
    [DllImport("kernel32.dll", CharSet = CharSet.Auto, SetLastError = true)]
    public static extern uint SetThreadExecutionState(uint esFlags);
}
'@
[PowerKeepAwakeV2]::SetThreadExecutionState([uint32]0x80000001) | Out-Null

try {
    if (Test-Path $done) {
        "===== $(Get-Date -Format o) already complete, nothing to do =====" | Out-File -FilePath $log -Append -Encoding UTF8
        exit 0
    }

    $model = Join-Path $root 'models\MobileLLM-376M-F16.gguf'
    $data  = Join-Path $dir 'train-v2.txt'
    $hold  = Join-Path $dir 'holdout-v2.txt'
    $lora  = Join-Path $outDir 'shakespeare-lora-ITERATION.gguf'
    $chk   = Join-Path $outDir 'shakespeare-chk-ITERATION.gguf'
    $latestChk  = Join-Path $outDir 'shakespeare-chk-LATEST.gguf'
    $latestLora = Join-Path $outDir 'shakespeare-lora-LATEST.gguf'

    $attempt = 0
    while ($attempt -lt 20) {
        $attempt++
        # --adam-iter is the TOTAL optimizer-step budget for the run (not per batch).
        # 278 KB ~ 150 samples/epoch at ctx 512; 5 epochs ~ 750 steps. Budget 1000.
        $trainArgs = @(
            '--model-base', $model,
            '--train-data', $data,
            '--lora-out', $lora,
            '--checkpoint-out', $chk,
            '--save-every', '25',
            '--threads', '6',
            '--adam-iter', '800',
            '--adam-alpha', '0.001',
            '--warmup', '20',
            '--cos-decay-steps', '700',
            '--lora-r', '16',
            '--lora-alpha', '16',
            '--batch', '1',
            '--ctx', '512',
            '--epochs', '5',
            '--fill-with-next-samples',
            '--sample-start', '\n\n',
            '--escape',
            '--seed', '42'
        )

        if (Test-Path $latestChk) {
            $trainArgs += @('--checkpoint-in', $latestChk)
            "`r`n===== v2 attempt $attempt started $(Get-Date -Format o) (resume) =====" | Out-File -FilePath $log -Append -Encoding UTF8
        } else {
            "`r`n===== v2 attempt $attempt started $(Get-Date -Format o) (fresh) =====" | Out-File -FilePath $log -Append -Encoding UTF8
        }

        & $bin @trainArgs *>> $log
        $code = $LASTEXITCODE
        "===== v2 attempt $attempt exited with $code at $(Get-Date -Format o) =====" | Out-File -FilePath $log -Append -Encoding UTF8

        if ($code -eq 0) {
            Set-Content -Path $done -Value "training completed $(Get-Date -Format o)"
            break
        }
        Start-Sleep -Seconds 20
    }

    if ((Test-Path $done) -and (Test-Path $latestLora)) {
        # Seed-matched qualitative samples
        "=== v2 verification $(Get-Date -Format o) ===" | Out-File -FilePath $sampleOut -Encoding utf8
        foreach ($p in @('ROMEO:', 'JULIET:', 'To be or not to be:')) {
            "`r`n--- base F16, prompt: $p ---" | Out-File -FilePath $sampleOut -Append -Encoding utf8
            & $main -m $model -p $p -n 64 -t 6 --temp 0.7 --seed 42 --no-display-prompt 2>&1 | Out-File -FilePath $sampleOut -Append -Encoding utf8
            "`r`n--- +LoRA, prompt: $p ---" | Out-File -FilePath $sampleOut -Append -Encoding utf8
            & $main -m $model --lora $latestLora -p $p -n 64 -t 6 --temp 0.7 --seed 42 --no-display-prompt 2>&1 | Out-File -FilePath $sampleOut -Append -Encoding utf8
        }

        # Perplexity: train + held-out, base vs LoRA
        "=== v2 perplexity $(Get-Date -Format o) ===" | Out-File -FilePath $pplOut -Encoding utf8
        foreach ($set in @(@('holdout', $hold), @('train', $data))) {
            $name = $set[0]; $file = $set[1]
            $b = (& $per -m $model -f $file -c 512 -t 6 2>&1 | Out-String)
            $bv = if ($b -match 'PPL = ([0-9.]+)') { $matches[1] } else { 'n/a' }
            $l = (& $per -m $model --lora $latestLora -f $file -c 512 -t 6 2>&1 | Out-String)
            $lv = if ($l -match 'PPL = ([0-9.]+)') { $matches[1] } else { 'n/a' }
            "$name base PPL = $bv | LoRA PPL = $lv" | Out-File -FilePath $pplOut -Append -Encoding utf8
            if (($bv -ne 'n/a') -and ($lv -ne 'n/a')) {
                $pct = [math]::Round((([double]$bv - [double]$lv) / [double]$bv) * 100, 1)
                "$name improvement = $pct%" | Out-File -FilePath $pplOut -Append -Encoding utf8
            }
        }
    }
}
finally {
    [PowerKeepAwakeV2]::SetThreadExecutionState([uint32]0x80000000) | Out-Null
    $mutex.ReleaseMutex()
    $mutex.Dispose()
}
