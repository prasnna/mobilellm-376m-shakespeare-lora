@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0run-shakespeare.ps1" %*
pause
