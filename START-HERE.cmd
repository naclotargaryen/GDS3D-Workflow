@echo off
setlocal
powershell.exe -NoProfile -STA -ExecutionPolicy RemoteSigned -File "%~dp0app\Launcher.ps1" %*
if errorlevel 1 pause
