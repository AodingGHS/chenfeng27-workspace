# Restore the stock recovery image on chenfeng (undo TWRP).
# Usage: powershell -ExecutionPolicy Bypass -File twrp-06-rollback.ps1 [-Slot a|b]
param(
    [string]$Slot = '',
    [string]$Stock = (Join-Path $PSScriptRoot '..\out\recovery_stock.img')
)

$ErrorActionPreference = 'Stop'
$env:Path = "$env:LOCALAPPDATA\Android\platform-tools;$env:Path"

if (-not (Test-Path $Stock)) { throw "stock image not found: $Stock" }

$devices = (& fastboot devices 2>&1 | Out-String).Trim()
if (-not $devices) { throw "no fastboot device connected" }

if (-not $Slot) {
    $out = & fastboot getvar current-slot 2>&1 | Out-String
    $m = [regex]::Match($out, 'current-slot:\s*(\w+)')
    if (-not $m.Success) { throw "cannot read current-slot" }
    $Slot = $m.Groups[1].Value
}

Write-Host "restoring recovery_$Slot from $Stock"
& fastboot flash "recovery_$Slot" $Stock
if ($LASTEXITCODE -ne 0) { throw "flash failed ($LASTEXITCODE)" }
Write-Host "done."
