@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0PXN-2113-Vibracao.ps1" -DcsBridge
if errorlevel 1 pause
