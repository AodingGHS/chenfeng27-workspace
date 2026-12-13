#requires -Version 5
<#
  Restore the Xiaomi Civi 4 Pro (chenfeng) to a bootable Android state.

  What this undoes (everything this project changed on the device):
    * vendor_boot_a / vendor_boot_b  <- stock image
    * misc                          <- reconstructed bootloader_control (A/B slot metadata)
    * userdata / metadata           <- wiped (the 8.7 GiB XNU root image lives there)

  boot, init_boot, dtbo, vbmeta and super were never written by this project.

  Usage:
    powershell -NoProfile -ExecutionPolicy Bypass -File restore-android.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File restore-android.ps1 -PowerOff
    powershell -NoProfile -ExecutionPolicy Bypass -File restore-android.ps1 -KeepUserdata
#>
param(
  [switch]$PowerOff,
  [switch]$KeepUserdata
)

$ErrorActionPreference = 'Continue'
$kit = 'C:\cf\restore'
$fb  = 'C:\cf\platform-tools\fastboot.exe'
$adb = 'C:\Users\25092\AppData\Local\Android\platform-tools\adb.exe'
if (-not (Test-Path $fb))  { $fb  = 'C:\Users\25092\AppData\Local\Android\platform-tools\fastboot.exe' }
if (-not (Test-Path $kit)) { New-Item -ItemType Directory -Force -Path $kit | Out-Null }

function Log($m) { Write-Host ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) }
function Devices($tool) { (& $tool devices 2>&1) -join ' ' }

Log 'restore: waiting for the device (adb or fastboot)'
$mode = 'none'
for ($i = 0; $i -lt 60; $i++) {
  if ((Devices $fb) -match 'fastboot') { $mode = 'fastboot'; break }
  if ((Devices $adb) -match "`tdevice") { $mode = 'android'; break }
  Start-Sleep -Seconds 2
}
if ($mode -eq 'android') {
  Log 'restore: device is in Android, rebooting to bootloader'
  & $adb reboot bootloader | Out-Null
  for ($i = 0; $i -lt 30; $i++) { Start-Sleep -Seconds 2; if ((Devices $fb) -match 'fastboot') { $mode = 'fastboot'; break } }
}
if ($mode -ne 'fastboot') {
  Log 'restore: device not reachable - hold Power+VolumeDown for 10 s and run this again'
  exit 2
}

$stockVb = Join-Path $kit 'vendor_boot-stock.img'
$misc    = Join-Path $kit 'misc-fixed.img'
if (-not (Test-Path $stockVb)) { Log "restore: missing $stockVb"; exit 3 }
if (-not (Test-Path $misc))    { Log "restore: missing $misc"; exit 3 }

Log 'restore: stock vendor_boot -> vendor_boot_a'
& $fb flash vendor_boot_a $stockVb 2>&1 | Select-Object -Last 1
Log 'restore: stock vendor_boot -> vendor_boot_b'
& $fb flash vendor_boot_b $stockVb 2>&1 | Select-Object -Last 1
Log 'restore: misc (A/B slot metadata)'
& $fb flash misc $misc 2>&1 | Select-Object -Last 1

if (-not $KeepUserdata) {
  Log 'restore: erasing metadata and formatting userdata'
  & $fb erase metadata 2>&1 | Select-Object -Last 1
  & $fb -w 2>&1 | Select-Object -Last 2
}

Log 'restore: rebooting'
& $fb reboot 2>&1 | Select-Object -Last 1

Log 'restore: waiting for Android (first boot after a wipe can take minutes)'
$booted = $false
for ($i = 0; $i -lt 150; $i++) {
  Start-Sleep -Seconds 2
  if ((Devices $adb) -match "`tdevice") { $booted = $true; break }
}
if ($booted) {
  Log 'restore: Android is up'
  if ($PowerOff) {
    Log 'restore: powering off'
    & $adb shell reboot -p | Out-Null
  }
} else {
  Log 'restore: Android did not come up in 5 minutes; check the screen (it may be in recovery)'
}
Log 'restore: done'
