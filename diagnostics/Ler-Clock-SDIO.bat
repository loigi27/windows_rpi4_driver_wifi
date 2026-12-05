@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%~dp0Read-SdioClock.ps1" > "%~dp0Execucao-Clock.txt" 2>&1
exit /b %errorlevel%
