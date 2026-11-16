# Copies the addon into a WoW Forever install.
#   powershell -ExecutionPolicy Bypass -File tools\install.ps1 -Game "<World of Warcraft folder>\_forever_"
param(
    [Parameter(Mandatory = $true)][string]$Game
)
$source = Join-Path (Split-Path -Parent $PSScriptRoot) "ForeverCatLitter"
$addons = Join-Path $Game "Interface\AddOns"
if (-not (Test-Path $addons)) {
    Write-Error "Not a WoW folder (no Interface\AddOns): $Game"
    exit 1
}
$target = Join-Path $addons "ForeverCatLitter"
if (Test-Path $target) {
    Remove-Item -Recurse -Force $target
}
Copy-Item -Recurse $source $target
Write-Host "Installed to $target. Type /reload in game."
