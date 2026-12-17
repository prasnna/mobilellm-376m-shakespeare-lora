$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$log  = Join-Path $root 'training.log'
$lora = Join-Path $root 'lora'

"=== process ==="
$p = Get-Process finetune -ErrorAction SilentlyContinue
if ($p) {
    $p | Select-Object Id, @{n='RAM_MB';e={[math]::Round($_.WorkingSet64/1MB,0)}}, @{n='CPU_s';e={[math]::Round($_.CPU,0)}}, StartTime | Format-Table -AutoSize | Out-String
} else {
    "finetune.exe is not running"
}

"=== latest checkpoint ==="
$latest = Get-ChildItem $lora -Filter 'shakespeare-chk-*.gguf' -ErrorAction SilentlyContinue |
          Sort-Object LastWriteTime | Select-Object -Last 1
if ($latest) {
    "$($latest.Name)  $([math]::Round($latest.Length/1MB,1)) MB  $($latest.LastWriteTime)"
} else {
    "no checkpoint yet"
}

"=== done marker ==="
$done = Join-Path $root 'TRAINING_DONE.txt'
if (Test-Path $done) { Get-Content $done } else { "not finished yet" }

"=== recent training output ==="
if (Test-Path $log) {
    try {
        $fs = [IO.File]::Open($log, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)
        $text = ($sr.ReadToEnd() -replace "`0", '')
        $sr.Close(); $fs.Close()
        ($text -split "`r?`n") |
            Where-Object { $_ -match 'attempt|begin training|completed train_epochs|iter=|exited|total training' } |
            Select-Object -Last 20
    } catch {
        "log is busy; check the lora folder for the latest checkpoint"
    }
}
