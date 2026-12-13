#requires -Version 5
<#
  Wait for the phone, then flash and boot one prepared image.

  Usage:
    powershell -NoProfile -ExecutionPolicy Bypass -File run-image.ps1 -Image C:\cf\vb-utrlrsr.img
    powershell -NoProfile -ExecutionPolicy Bypass -File run-image.ps1 -Image C:\cf\vb-utrlrsr.img -WaitMinutes 0
#>
param(
  [string]$Image = 'C:\cf\vb-utrlrsr.img',
  [int]$WaitMinutes = 15,
  [switch]$NoBoot
)

$ErrorActionPreference = 'Continue'
$fb = 'C:\cf\platform-tools\fastboot.exe'
$adb = 'C:\Users\25092\AppData\Local\Android\platform-tools\adb.exe'
$uefi = 'C:\cf\uefi.img'

function Log($m) { Write-Host ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) }
function FbDevices { (& $fb devices 2>&1) -join ' ' }
function AdbDevices { (& $adb devices 2>&1) -join ' ' }

if (-not (Test-Path $Image)) { Log "missing image $Image"; exit 3 }
if (-not (Test-Path $uefi))  { Log "missing $uefi"; exit 3 }

Log "waiting up to $WaitMinutes minute(s) for the device"
$deadline = (Get-Date).AddMinutes($WaitMinutes)
while ((Get-Date) -lt $deadline) {
  if ((FbDevices) -match 'fastboot') { break }
  if ((AdbDevices) -match "`tdevice") {
    Log 'device is in Android: rebooting to bootloader'
    & $adb reboot bootloader | Out-Null
    Start-Sleep -Seconds 6
    continue
  }
  Start-Sleep -Seconds 3
}
if (-not ((FbDevices) -match 'fastboot')) {
  Log 'device never reached fastboot'
  exit 2
}

Log "flash vendor_boot_a <- $Image"
& $fb flash vendor_boot_a $Image 2>&1 | Select-Object -Last 1
if ($NoBoot) { Log 'NoBoot: stopping after the flash'; exit 0 }

Log "boot $uefi"
& $fb boot $uefi 2>&1 | Select-Object -Last 1
Log 'booted: watch the phone screen (panic text is the only telemetry)'
