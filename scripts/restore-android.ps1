#requires -Version 5
<#
  Restore the Xiaomi Civi 4 Pro (chenfeng) to a bootable Android state.

  What this restores:
    * vendor_boot_a / vendor_boot_b  <- stock image
    * misc                          <- reconstructed bootloader_control (A/B slot metadata)
  User data is NOT touched unless -WipeData is given explicitly:
    * -WipeData                     <- erase metadata and format userdata (destroys the XNU root image)

  The script is a preview by default. Nothing is written until -Commit is passed.

  Usage:
    powershell -NoProfile -ExecutionPolicy Bypass -File restore-android.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File restore-android.ps1 -Commit
    powershell -NoProfile -ExecutionPolicy Bypass -File restore-android.ps1 -Commit -PowerOff
    powershell -NoProfile -ExecutionPolicy Bypass -File restore-android.ps1 -Commit -WipeData
#>
param(
  [switch]$PowerOff,
  [switch]$KeepUserdata,
  [switch]$WipeData,
  [switch]$Commit,
  [ValidateSet('', 'a', 'b')]
  [string]$Slot = ''
)

$ErrorActionPreference = 'Continue'
$kit = 'C:\cf\restore'
$fb  = 'C:\cf\platform-tools\fastboot.exe'
$adb = 'C:\Users\25092\AppData\Local\Android\platform-tools\adb.exe'
if (-not (Test-Path $fb))  { $fb  = 'C:\Users\25092\AppData\Local\Android\platform-tools\fastboot.exe' }
if (-not (Test-Path $adb)) { $adb = 'C:\Users\25092\AppData\Local\Android\platform-tools\adb.exe' }

function Log($m) { Write-Host ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) }

function Invoke-Tool {
  param(
    [Parameter(Mandatory = $true)][string]$Tool,
    [Parameter(Mandatory = $true)][string[]]$Arguments
  )
  $output = & $Tool @Arguments 2>&1
  $code = $LASTEXITCODE
  $output | ForEach-Object { Write-Host "  $_" }
  return $code
}

function Get-DeviceLines {
  param([string]$Tool, [string]$Pattern)
  $lines = @(& $Tool devices 2>&1 | Where-Object { $_ -match $Pattern })
  return ,$lines
}

$stockVb = Join-Path $kit 'vendor_boot-stock.img'
$misc    = Join-Path $kit 'misc-fixed.img'
if (-not (Test-Path $stockVb)) { Log "restore: missing $stockVb"; exit 3 }
if (-not (Test-Path $misc))    { Log "restore: missing $misc"; exit 3 }
if ($KeepUserdata -and $WipeData) { Log 'restore: -KeepUserdata and -WipeData are mutually exclusive'; exit 3 }

$plan = @(
  "flash vendor_boot_a <- $stockVb",
  "flash vendor_boot_b <- $stockVb",
  "flash misc <- $misc"
)
if ($WipeData) { $plan += 'erase metadata'; $plan += 'format userdata (fastboot -w)' } else { $plan += 'keep metadata and userdata' }
if ($Slot) { $plan += "note: -Slot $Slot is ignored for the restore; both vendor_boot slots are restored" }

if (-not $Commit) {
  Log 'restore: PREVIEW only - nothing will be written. Plan:'
  $plan | ForEach-Object { Write-Host "  - $_" }
  Log 'restore: re-run with -Commit to execute'
  exit 0
}

Log 'restore: waiting for the device (adb or fastboot)'
$mode = 'none'
for ($i = 0; $i -lt 60; $i++) {
  $fbLines = Get-DeviceLines $fb 'fastboot'
  if ($fbLines.Count -gt 1) { Log 'restore: more than one fastboot device connected; disconnect the others'; exit 4 }
  if ($fbLines.Count -eq 1) { $mode = 'fastboot'; break }
  $adbLines = Get-DeviceLines $adb "`tdevice$"
  if ($adbLines.Count -gt 1) { Log 'restore: more than one adb device connected; disconnect the others'; exit 4 }
  if ($adbLines.Count -eq 1) { $mode = 'android'; break }
  Start-Sleep -Seconds 2
}
if ($mode -eq 'android') {
  Log 'restore: device is in Android, rebooting to bootloader'
  if ((Invoke-Tool $adb @('reboot', 'bootloader')) -ne 0) { Log 'restore: adb reboot bootloader failed'; exit 4 }
  for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 2
    $fbLines = Get-DeviceLines $fb 'fastboot'
    if ($fbLines.Count -gt 1) { Log 'restore: more than one fastboot device connected'; exit 4 }
    if ($fbLines.Count -eq 1) { $mode = 'fastboot'; break }
  }
}
if ($mode -ne 'fastboot') {
  Log 'restore: device not reachable - hold Power+VolumeDown for 10 s and run this again'
  exit 2
}

if ($Slot) { Log "restore: -Slot $Slot ignored; restoring both vendor_boot slots" }
foreach ($step in @(
  @('flash', 'vendor_boot_a', $stockVb),
  @('flash', 'vendor_boot_b', $stockVb),
  @('flash', 'misc', $misc)
)) {
  Log ("restore: fastboot {0}" -f ($step -join ' '))
  if ((Invoke-Tool $fb $step) -ne 0) {
    Log ("restore: FAILED at fastboot {0}; stopping" -f ($step -join ' '))
    exit 4
  }
}

if ($WipeData) {
  Log 'restore: erasing metadata and formatting userdata'
  if ((Invoke-Tool $fb @('erase', 'metadata')) -ne 0) { Log 'restore: erase metadata failed; stopping'; exit 4 }
  if ((Invoke-Tool $fb @('-w')) -ne 0) { Log 'restore: format userdata failed; stopping'; exit 4 }
} else {
  Log 'restore: keeping metadata and userdata (pass -WipeData to erase them)'
}

Log 'restore: rebooting'
if ((Invoke-Tool $fb @('reboot')) -ne 0) { Log 'restore: fastboot reboot failed; stopping'; exit 4 }

Log 'restore: waiting for Android (first boot after a wipe can take minutes)'
$booted = $false
for ($i = 0; $i -lt 150; $i++) {
  Start-Sleep -Seconds 2
  if ((Get-DeviceLines $adb "`tdevice$").Count -ge 1) { $booted = $true; break }
}
if ($booted) {
  Log 'restore: Android is up'
  if ($PowerOff) {
    Log 'restore: powering off'
    if ((Invoke-Tool $adb @('shell', 'reboot', '-p')) -ne 0) { Log 'restore: adb power off failed'; exit 4 }
  }
  Log 'restore: done'
  exit 0
}
Log 'restore: Android did not come up in 5 minutes; check the screen (it may be in recovery)'
exit 5
