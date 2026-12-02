[CmdletBinding()]
param(
    [string]$ResourcePath = (Join-Path $env:APPDATA "REAPER")
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $ResourcePath -PathType Container)) {
    throw "REAPER resource directory not found. Use -ResourcePath to specify it."
}
$resourceDirectory = (Get-Item -LiteralPath $ResourcePath).FullName
$effects = Join-Path $resourceDirectory "Effects/Pitch Guide"
$scripts = Join-Path $resourceDirectory "Scripts/Pitch Guide"
$startup = Join-Path $resourceDirectory "Scripts/__startup.lua"
$startupBlock = [regex]'(?ms)^-- Pitch Guide startup begin\r?\n.*?^-- Pitch Guide startup end(?=\r?$)'
$startupCode = @'
-- Pitch Guide startup begin
do
  local start = loadfile(reaper.GetResourcePath() .. "/Scripts/Pitch Guide/Pitch Guide bridge.lua")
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
