[CmdletBinding()]
param(
    [string]$ResourcePath = (Join-Path $env:APPDATA "REAPER")
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $ResourcePath -PathType Container)) {
    throw "REAPER resource directory not found. Use -ResourcePath to specify it."
}
$resourceDirectory = (Get-Item -LiteralPath $ResourcePath).FullName
$effects = Join-Path $resourceDirectory "Effects/City Blue"
$scripts = Join-Path $resourceDirectory "Scripts/City Blue"
$startup = Join-Path $resourceDirectory "Scripts/__startup.lua"
$marker = "-- Pitch Guide startup begin"
$startupCode = @'
-- Pitch Guide startup begin
do
  local start = loadfile(reaper.GetResourcePath() .. "/Scripts/City Blue/Pitch Guide bridge.lua")
  if start then start() end
end
-- Pitch Guide startup end
'@

$existing = ""
if (Test-Path -LiteralPath $startup) {
    $existing = [System.IO.File]::ReadAllText($startup)
}

New-Item -ItemType Directory -Force -Path $effects, $scripts | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "Pitch Guide.jsfx") -Destination $effects
foreach ($file in @("Pitch Guide bridge.lua", "Pitch Guide chart.lua", "Pitch Guide - Choose MIDI reference.lua")) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $scripts
}
if (-not $existing.Contains($marker)) {
    $separator = [Environment]::NewLine
    $encoding = [System.Text.UTF8Encoding]::new($false)
    [System.IO.File]::WriteAllText($startup, $startupCode + $separator + $separator + $existing, $encoding)
}

Write-Host "Pitch Guide installed in $resourceDirectory. Restart REAPER."
