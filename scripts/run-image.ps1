#requires -Version 5
<#
  Wait for the phone, then flash and boot one prepared image.

  Every fastboot call is checked: a failed flash stops before boot, and the script only returns
  0 when every requested step succeeded.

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
if (-not (Test-Path $fb)) { $fb = 'C:\Users\25092\AppData\Local\Android\platform-tools\fastboot.exe' }

function Log($m) { Write-Host ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) }
function FbDevices { (& $fb devices 2>&1) -join ' ' }
function AdbDevices { (& $adb devices 2>&1) -join ' ' }
function Invoke-Fastboot {
  param([Parameter(Mandatory = $true)][string[]]$Arguments)
  $output = & $fb @Arguments 2>&1
  $code = $LASTEXITCODE
  $output | ForEach-Object { Write-Host "  $_" }
  if ($code -ne 0) {
    Log ("fastboot {0} failed with exit code {1}" -f ($Arguments -join ' '), $code)
    exit 4
  }
}

if (-not (Test-Path $Image)) { Log "missing image $Image"; exit 3 }
if (-not (Test-Path $uefi))  { Log "missing $uefi"; exit 3 }

Log "waiting up to $WaitMinutes minute(s) for the device"
$deadline = (Get-Date).AddMinutes($WaitMinutes)
while ((Get-Date) -lt $deadline) {
  if ((FbDevices) -match 'fastboot') { break }
  if ((AdbDevices) -match "`tdevice") {
    Log 'device is in Android: rebooting to bootloader'
    & $adb reboot bootloader | Out-Null
    if ($LASTEXITCODE -ne 0) { Log "adb reboot bootloader failed ($LASTEXITCODE)"; exit 4 }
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
Invoke-Fastboot @('flash', 'vendor_boot_a', $Image)
if ($NoBoot) { Log 'NoBoot: stopping after the flash'; exit 0 }

Log "boot $uefi"
Invoke-Fastboot @('boot', $uefi)
Log 'booted: watch the phone screen (panic text is the only telemetry)'
