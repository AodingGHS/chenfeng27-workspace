#requires -Version 5
<#
  Wait for the phone in fastboot, then: arm the fastboot BCB, flash a probe image, boot it.
  Never touches a phone that is running Android.

  Usage:
    powershell -NoProfile -ExecutionPolicy Bypass -File watch2.ps1 -Image C:\cf\vb-ring6.img
#>
param(
  [string]$Image = 'C:\cf\vb-ring6.img',
  [string]$Misc  = 'C:\cf\misc-fastboot.img',
  [string]$Uefi  = 'C:\cf\uefi.img',
  [int]$Hours = 8,
  [string]$Log = 'C:\cf\watch2.log'
)

$fb = 'C:\cf\platform-tools\fastboot.exe'
$deadline = (Get-Date).AddHours($Hours)

function Log($m) {
  $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m
  Write-Host $line
  try { Add-Content -Path $Log -Value $line } catch { }
}

Log "watch2 start: image=$Image misc=$Misc hours=$Hours"
$done = $false
while (-not $done -and (Get-Date) -lt $deadline) {
  $devices = (& $fb devices 2>&1) -join ' '
  if ($devices -match 'fastboot') {
    Log "device in fastboot: $devices"
    if (Test-Path $Misc) {
      Log "flash misc <- $Misc (BCB boot-fastboot)"
      & $fb flash misc $Misc 2>&1 | ForEach-Object { Log "  $_" }
    }
    Log "flash vendor_boot_a <- $Image"
    & $fb flash vendor_boot_a $Image 2>&1 | ForEach-Object { Log "  $_" }
    Start-Sleep -Seconds 1
    Log "boot $Uefi"
    & $fb boot $Uefi 2>&1 | ForEach-Object { Log "  $_" }
    Log 'done: watch the phone screen'
    $done = $true
    break
  }
  Start-Sleep -Seconds 5
}
if (-not $done) { Log "watch2 end: no fastboot device within $Hours hour(s)" }
