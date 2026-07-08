@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0save-attachments.ps1"
echo.
echo ===== 実行結果 =====
powershell.exe -NoProfile -Command "Get-Content '%~dp0log.txt' -Tail 1"
echo.
pause
