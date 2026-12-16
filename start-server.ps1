$ErrorActionPreference = 'Stop'
$healthUrl = 'http://localhost:3000/api/health'

try {
    $health = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 2
    if ($health.service -eq 'column-rack-api') {
        exit 0
    }
} catch {
}

$node = Get-Command node -ErrorAction Stop
$logDirectory = Join-Path $PSScriptRoot 'logs'
New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null

Start-Process `
    -FilePath $node.Source `
    -ArgumentList 'server.js' `
    -WorkingDirectory $PSScriptRoot `
    -WindowStyle Hidden `
    -RedirectStandardOutput (Join-Path $logDirectory 'server.log') `
    -RedirectStandardError (Join-Path $logDirectory 'server-error.log')