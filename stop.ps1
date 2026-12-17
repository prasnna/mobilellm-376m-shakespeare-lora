$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$flag = Join-Path $root 'STOP_TRAINING.txt'
Set-Content -Path $flag -Value "stop requested $(Get-Date -Format o)"

Get-Process finetune -ErrorAction SilentlyContinue | Stop-Process -Force
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match '-File\s+.*run-ft\.ps1' -and $_.ProcessId -ne $PID } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

$startup = [Environment]::GetFolderPath('Startup')
Remove-Item (Join-Path $startup 'start-ft.cmd') -Force -ErrorAction SilentlyContinue

"Training stopped. Checkpoints and the adapter remain in $root\lora."
"To resume later, delete STOP_TRAINING.txt and run start-ft.cmd."
