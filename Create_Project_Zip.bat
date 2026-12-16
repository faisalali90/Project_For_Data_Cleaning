@echo off
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0create-project-zip.ps1"
if errorlevel 1 (
  echo Could not create the project ZIP.
  pause
  exit /b 1
)
pause
