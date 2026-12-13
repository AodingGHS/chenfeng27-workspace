#requires -Version 5
<#
  Autonomous watcher: when the phone appears in fastboot, flash the prepared image and boot it,
  then record the outcome. It never touches a phone that is running Android (adb) - only a device
  that is already sitting in fastboot is claimed.

  Usage:
    powershell -NoProfile -ExecutionPolicy Bypass -File watch-fastboot.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File watch-fastboot.ps1 -Image C:\cf\vb-utrlrsr.img -Hours 8
#>
param(
  [string]$Image = 'C:\cf\vb-utrlrsr.img',
  [string]$Uefi = 'C:\cf\uefi.img',
  [int]$Hours = 8,
  [string]$Log = 'C:\cf\watch-fastboot.log'
)

$fb = 'C:\cf\platform-tools\fastboot.exe'
$deadline = (Get-Date).AddHours($Hours)

function Log($m) {
  $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m
  Write-Host $line
  try { Add-Content -Path $Log -Value $line } catch { Write-Host "  (log write failed: $_)" }
}

Log "watcher start: image=$Image hours=$Hours"
$done = $false
while (-not $done -and (Get-Date) -lt $deadline) {
  $devices = (& $fb devices 2>&1) -join ' '
  if ($devices -match 'fastboot') {
    Log "device in fastboot: $devices"
    Log "flash vendor_boot_a <- $Image"
    & $fb flash vendor_boot_a $Image 2>&1 | ForEach-Object { Log "  $_" }
    Start-Sleep -Seconds 2
    Log "boot $Uefi"
    & $fb boot $Uefi 2>&1 | ForEach-Object { Log "  $_" }
    Log 'boot issued: the phone screen is now the only telemetry'
    $done = $true
    break
  }
  Start-Sleep -Seconds 10
}
if (-not $done) { Log "watcher end: no fastboot device within $Hours hour(s)" }
