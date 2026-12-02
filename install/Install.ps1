[CmdletBinding()]
param(
    [string]$ResourcePath = (Join-Path $env:APPDATA "REAPER")
)

$ErrorActionPreference = "Stop"
$repository = Split-Path -Parent $PSScriptRoot

if (-not (Test-Path -LiteralPath $ResourcePath -PathType Container)) {
    throw "REAPER resource directory not found. Use -ResourcePath to specify it."
}
$resourceDirectory = (Get-Item -LiteralPath $ResourcePath).FullName
$effects = Join-Path $resourceDirectory "Effects/Pitch Guide"
$scripts = Join-Path $resourceDirectory "Scripts/Pitch Guide"
$startup = Join-Path $resourceDirectory "Scripts/__startup.lua"
$startupBlock = [regex]'(?ms)^-- Pitch Guide startup begin\r?\n.*?^-- Pitch Guide startup end(?=\r?$)'
$startupCode = [System.IO.File]::ReadAllText((Join-Path $PSScriptRoot "startup.lua")).TrimEnd([char]13, [char]10)

$existing = ""
if (Test-Path -LiteralPath $startup) {
    $existing = [System.IO.File]::ReadAllText($startup)
}

New-Item -ItemType Directory -Force -Path $effects, $scripts | Out-Null
Copy-Item -LiteralPath (Join-Path $repository "Effects/Pitch Guide/Pitch Guide.jsfx") -Destination $effects
foreach ($file in (Get-ChildItem -LiteralPath (Join-Path $repository "Scripts/Pitch Guide") -File -Filter "*.lua")) {
    Copy-Item -LiteralPath $file.FullName -Destination $scripts
}
$separator = [Environment]::NewLine
$updated = if ($startupBlock.IsMatch($existing)) {
    $startupBlock.Replace($existing, $startupCode, 1)
} else {
    $startupCode + $separator + $separator + $existing
}
if ($updated -cne $existing) {
    $encoding = [System.Text.UTF8Encoding]::new($false)
    [System.IO.File]::WriteAllText($startup, $updated, $encoding)
}

Write-Host "Pitch Guide installed in $resourceDirectory. Restart REAPER."
