@echo off
setlocal
cd /d "%~dp0"

where node >nul 2>&1
if errorlevel 1 (
  echo Node.js is required to run Column Rack Studio.
  echo Install Node.js, then double-click this file again.
  pause
  exit /b 1
)

if not exist "%~dp0node_modules\express\package.json" (
  echo Installing Column Rack dependencies for the first run...
  call npm install
  if errorlevel 1 (
    echo Dependency installation failed. Check your internet connection and try again.
    pause
    exit /b 1
  )
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0start-server.ps1"
if errorlevel 1 (
  echo Could not start the server. Check logs\server-error.log.
  pause
  exit /b 1
)

for /L %%i in (1,1,20) do (
  powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; try { $health=Invoke-RestMethod -Uri 'http://localhost:3000/api/health' -TimeoutSec 2; if ($health.service -eq 'column-rack-api') { exit 0 } } catch {}; exit 1" >nul 2>&1
  if not errorlevel 1 goto openBrowser
  timeout /t 1 /nobreak >nul
)

echo Server did not become ready. Check logs\server-error.log.
pause
exit /b 1

:openBrowser
start "" "http://localhost:3000"
exit /b 0