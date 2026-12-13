# Flash (or roll back) the TWRP recovery image on chenfeng.
# Dry run by default; add -Commit to actually flash.
param(
    [switch]$Commit,
    [switch]$Rollback,
    [string]$Image = (Join-Path $PSScriptRoot '..\out\twrp-chenfeng-12.1.img'),
    [string]$Stock = (Join-Path $PSScriptRoot '..\out\recovery_stock.img')
)

$ErrorActionPreference = 'Stop'
$env:Path = "$env:LOCALAPPDATA\Android\platform-tools;$env:Path"

function Get-FastbootVar([string]$name) {
    $out = & fastboot getvar $name 2>&1 | Out-String
    $m = [regex]::Match($out, "$([regex]::Escape($name)):\s*(\S+)")
    if ($m.Success) { return $m.Groups[1].Value } else { return $null }
}

Write-Host "== device =="
$devices = (& fastboot devices 2>&1 | Out-String).Trim()
Write-Host $devices
if (-not $devices) { throw "no fastboot device connected" }

$slot = Get-FastbootVar 'current-slot'
if (-not $slot) { throw "cannot read current-slot" }
$size = Get-FastbootVar "partition-size:recovery_$slot"
Write-Host "active slot    : $slot"
Write-Host "recovery_$slot : $size"

$target = if ($Rollback) { $Stock } else { $Image }
if (-not (Test-Path $target)) { throw "image not found: $target" }
$len = (Get-Item $target).Length
$partBytes = [Convert]::ToInt64($size, 16)
Write-Host "image          : $target ($len bytes)"
Write-Host "fits partition : $($len -le $partBytes) (partition $partBytes bytes)"

$cmd = "fastboot flash recovery_$slot `"$target`""
Write-Host ""
Write-Host "command        : $cmd"
if (-not $Commit) {
    Write-Host "(dry run; re-run with -Commit to flash)"
    exit 0
}

Write-Host ""
Write-Host "== flashing =="
& fastboot flash "recovery_$slot" $target
if ($LASTEXITCODE -ne 0) { throw "fastboot flash failed ($LASTEXITCODE)" }
Write-Host "done. enter recovery with: fastboot reboot recovery (or volume-up + power)"
