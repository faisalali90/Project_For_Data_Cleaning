$ErrorActionPreference = 'Stop'

$sourceRoot = (Resolve-Path $PSScriptRoot).Path.TrimEnd('\')
$projectName = Split-Path $sourceRoot -Leaf
$timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$zipPath = Join-Path (Split-Path $sourceRoot -Parent) "${projectName}_$timestamp.zip"

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$databasePath = Join-Path $sourceRoot 'data\column-rack.sqlite'
$snapshotPath = $null
if (Test-Path -LiteralPath $databasePath) {
    $snapshotPath = Join-Path $env:TEMP "column-rack-$([guid]::NewGuid().ToString('N')).sqlite"
    $sqliteCommand = 'const { DatabaseSync } = require("node:sqlite"); const db = new DatabaseSync(process.argv[1]); const quote = String.fromCharCode(39); const output = process.argv[2].replaceAll(quote, quote + quote); db.exec("VACUUM INTO " + quote + output + quote); db.close();'
    & node -e $sqliteCommand $databasePath $snapshotPath
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $snapshotPath)) {
        throw 'Could not create a consistent snapshot of the saved rules database.'
    }
}

$archive = [System.IO.Compression.ZipFile]::Open(
    $zipPath,
    [System.IO.Compression.ZipArchiveMode]::Create
)
$created = $false

try {
    Get-ChildItem -LiteralPath $sourceRoot -Force -File -Recurse |
        Where-Object {
            $relativePath = $_.FullName.Substring($sourceRoot.Length).TrimStart('\', '/')
            $segments = $relativePath -split '[\\/]'
            $segments -notcontains 'node_modules' -and
            $segments -notcontains 'logs' -and
            $segments -notcontains '.git' -and
            $relativePath -ne 'data\column-rack.sqlite' -and
            $_.Extension -ne '.zip'
        } |
        ForEach-Object {
            $relativePath = $_.FullName.Substring($sourceRoot.Length).TrimStart('\', '/')
            $entryName = "$projectName/$($relativePath -replace '\\', '/')"
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $archive,
                $_.FullName,
                $entryName,
                [System.IO.Compression.CompressionLevel]::Optimal
            ) | Out-Null
        }
    if ($snapshotPath) {
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $archive,
            $snapshotPath,
            "$projectName/data/column-rack.sqlite",
            [System.IO.Compression.CompressionLevel]::Optimal
        ) | Out-Null
    }
    $created = $true
} finally {
    $archive.Dispose()
    if ($snapshotPath -and (Test-Path -LiteralPath $snapshotPath)) {
        Remove-Item -LiteralPath $snapshotPath -Force
    }
    if (-not $created -and (Test-Path -LiteralPath $zipPath)) {
        Remove-Item -LiteralPath $zipPath -Force
    }
}

Write-Output "Project ZIP created: $zipPath"
