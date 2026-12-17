$ErrorActionPreference = 'Continue'

$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$bin  = Join-Path $root 'llama-b2800\finetune.exe'
$main = Join-Path $root 'llama-b2800\main.exe'
$dir  = Join-Path $root 'data'
$outDir = Join-Path $root 'lora'
$log  = Join-Path $root 'training.log'
$done = Join-Path $root 'TRAINING_DONE.txt'
$sampleOut = Join-Path $root 'sample-output.txt'

New-Item -ItemType Directory -Force -Path $outDir | Out-Null

# Single-instance guard: a second launch (e.g. logon task after reboot) exits quietly.
$mutex = New-Object System.Threading.Mutex($false, 'Global\MobileLLM-LoRA-FT')
if (-not $mutex.WaitOne(0)) { exit 0 }

# Keep the machine awake while the trainer is running (does not override lid-close sleep).
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class PowerKeepAwake {
    [DllImport("kernel32.dll", CharSet = CharSet.Auto, SetLastError = true)]
    public static extern uint SetThreadExecutionState(uint esFlags);
}
'@
[PowerKeepAwake]::SetThreadExecutionState([uint32]0x80000001) | Out-Null

try {
    if (Test-Path $done) {
        Add-Content -Path $log -Value "===== $(Get-Date -Format o) already complete, nothing to do ====="
        exit 0
    }

    $model = Join-Path $root 'models\MobileLLM-376M-Q4_K_M.gguf'
    $data  = Join-Path $dir 'train.txt'
    $lora  = Join-Path $outDir 'shakespeare-lora-ITERATION.gguf'
    $chk   = Join-Path $outDir 'shakespeare-chk-ITERATION.gguf'
    $latestChk  = Join-Path $outDir 'shakespeare-chk-LATEST.gguf'
    $latestLora = Join-Path $outDir 'shakespeare-lora-LATEST.gguf'

    $attempt = 0
    while ($attempt -lt 20) {
        if (Test-Path (Join-Path $root 'STOP_TRAINING.txt')) {
            Add-Content -Path $log -Value "===== stop requested, exiting $(Get-Date -Format o) ====="
            break
        }
        $attempt++
        $trainArgs = @(
            '--model-base', $model,
            '--train-data', $data,
            '--lora-out', $lora,
            '--checkpoint-out', $chk,
            '--save-every', '20',
            '--threads', '6',
            '--adam-iter', '275',
            '--adam-alpha', '0.0005',
            '--warmup', '10',
            '--cos-decay-steps', '275',
            '--lora-r', '8',
            '--lora-alpha', '8',
            '--batch', '1',
            '--ctx', '128',
            '--epochs', '5',
            '--sample-start', '\n\n',
            '--escape',
            '--seed', '42'
        )

        if (Test-Path $latestChk) {
            $trainArgs += @('--checkpoint-in', $latestChk)
            Add-Content -Path $log -Value "`r`n===== attempt $attempt started $(Get-Date -Format o) (resume) ====="
        } else {
            Add-Content -Path $log -Value "`r`n===== attempt $attempt started $(Get-Date -Format o) (fresh) ====="
        }

        & $bin @trainArgs *>> $log
        $code = $LASTEXITCODE
        Add-Content -Path $log -Value "===== attempt $attempt exited with $code at $(Get-Date -Format o) ====="

        if ($code -eq 0) {
            Set-Content -Path $done -Value "training completed $(Get-Date -Format o)"
            break
        }
        Start-Sleep -Seconds 20
    }

    if ((Test-Path $done) -and (Test-Path $latestLora)) {
        "=== verification $(Get-Date -Format o) ===" | Out-File -FilePath $sampleOut -Encoding utf8
        "--- base model, prompt: ROMEO: ---" | Out-File -FilePath $sampleOut -Append -Encoding utf8
        & $main -m $model -p 'ROMEO:' -n 48 -t 6 --temp 0.7 2>&1 | Out-File -FilePath $sampleOut -Append -Encoding utf8
        "--- with shakespeare LoRA, prompt: ROMEO: ---" | Out-File -FilePath $sampleOut -Append -Encoding utf8
        & $main -m $model --lora $latestLora -p 'ROMEO:' -n 48 -t 6 --temp 0.7 2>&1 | Out-File -FilePath $sampleOut -Append -Encoding utf8
    }
}
finally {
    [PowerKeepAwake]::SetThreadExecutionState([uint32]0x80000000) | Out-Null
    $mutex.ReleaseMutex()
    $mutex.Dispose()
}
