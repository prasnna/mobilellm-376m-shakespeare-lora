$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$done = Join-Path $root 'TRAINING_DONE-v3.txt'
$log  = Join-Path $root 'training-v3.log'
$start = Get-Date
$absent = 0

while (((Get-Date) - $start).TotalHours -lt 10) {
    if (Test-Path $done) { 'DONE-MARKER'; break }
    $p = Get-Process finetune -ErrorAction SilentlyContinue
    if ($p) { $absent = 0 } else { $absent++ }
    if ($absent -ge 3) { 'STOPPED-NO-DONE'; break }
    Start-Sleep -Seconds 120
}

''
"watch ended: $(Get-Date -Format o)"
"done: $(Test-Path $done)"
Get-Process finetune -ErrorAction SilentlyContinue | Select-Object Id, CPU
''
'=== log tail ==='
Get-Content $log -Encoding Unicode -Tail 15
''
'=== artifacts ==='
Get-ChildItem (Join-Path $root 'lora-v3') -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 6 Name, Length, LastWriteTime
Get-ChildItem $root -Filter '*v3*' | Select-Object Name, Length, LastWriteTime
