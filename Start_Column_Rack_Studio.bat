@echo off
setlocal
cd /d "%~dp0"

where node >nul 2>&1
if errorlevel 1 (
  echo Node.js 22.13 or newer is required.
  echo Install it from https://nodejs.org/ and run this file again.
  pause
  exit /b 1
)

node -e "const [major,minor]=process.versions.node.split('.').map(Number);if(major<22||(major===22&&minor<13))process.exit(1);require('node:sqlite')" >nul 2>&1
if errorlevel 1 (
  echo This app requires Node.js 22.13 or newer with SQLite support.
  pause
  exit /b 1
)

if not exist "node_modules\express\package.json" (
  echo Installing app dependencies. This may take a minute...
  call npm ci
  if errorlevel 1 (
    echo Dependency installation failed. Check your internet connection and try again.
    pause
    exit /b 1
  )
)

set "APP_LAUNCHER=%~f0"
set "APP_FOLDER=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $shell=New-Object -ComObject WScript.Shell; $shortcut=$shell.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Startup')) 'Column Rack Studio.lnk')); $shortcut.TargetPath=$env:APP_LAUNCHER; $shortcut.Arguments='--background'; $shortcut.WorkingDirectory=$env:APP_FOLDER; $shortcut.WindowStyle=7; $shortcut.Save()"
if errorlevel 1 (
  echo Could not configure automatic startup. You can still use this launcher.
)

node -e "fetch('http://127.0.0.1:3000/api/health').then(r=>r.json()).then(d=>process.exit(d.service==='column-rack-api'?0:1)).catch(()=>process.exit(1))" >nul 2>&1
if errorlevel 1 (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0start-server.ps1"
  if errorlevel 1 (
    echo Could not start the background server. Check logs\server-error.log.
    pause
    exit /b 1
  )
)

for /l %%i in (1,1,30) do (
  node -e "fetch('http://127.0.0.1:3000/api/health').then(r=>r.json()).then(d=>process.exit(d.service==='column-rack-api'?0:1)).catch(()=>process.exit(1))" >nul 2>&1
  if not errorlevel 1 goto server_ready
  timeout /t 1 /nobreak >nul
)

echo The server did not start. Check whether another app is using port 3000.
pause
exit /b 1

:server_ready
if /i not "%~1"=="--background" start "" "http://localhost:3000/"
exit /b 0