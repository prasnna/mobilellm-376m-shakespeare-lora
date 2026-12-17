$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$log  = Join-Path $root 'training-v3.log'
Start-Sleep -Seconds 1200

"milestone check: $(Get-Date -Format o)"
Get-Process finetune -ErrorAction SilentlyContinue | Select-Object Id, CPU, WorkingSet64
"done: $(Test-Path (Join-Path $root 'TRAINING_DONE-v3.txt'))"
''
'=== log tail ==='
Get-Content $log -Encoding Unicode -Tail 12
''
'=== asserts/errors this run ==='
$recent = Get-Content $log -Encoding Unicode -Tail 400
$recent | Where-Object { $_ -match 'GGML_ASSERT|error|failed|cannot' } | Select-Object -First 10
''
'=== lora-v3 ==='
Get-ChildItem (Join-Path $root 'lora-v3') -ErrorAction SilentlyContinue | Select-Object Name, Length, LastWriteTime
