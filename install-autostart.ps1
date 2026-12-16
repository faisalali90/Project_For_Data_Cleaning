$ErrorActionPreference = 'Stop'

$startupFolder = [Environment]::GetFolderPath('Startup')
$shortcutPath = Join-Path $startupFolder 'Column Rack Studio.lnk'
$launcherPath = Join-Path $PSScriptRoot 'start-server.ps1'
$powerShellPath = (Get-Command powershell.exe -ErrorAction Stop).Source

$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut($shortcutPath)
$shortcut.TargetPath = $powerShellPath
$shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$launcherPath`""
$shortcut.WorkingDirectory = $PSScriptRoot
$shortcut.Description = 'Start Column Rack Studio in the background when Windows starts'
$shortcut.Save()

& $launcherPath

Write-Output 'Auto-start installed for your Windows account.'
Write-Output 'Column Rack Studio will start in the background after you sign in.'
Write-Output 'Open http://localhost:3000 in your browser.'