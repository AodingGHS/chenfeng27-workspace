#requires -Version 5
$ErrorActionPreference = 'Continue'
$pt = "C:\Users\25092\AppData\Local\Android\platform-tools"
$fb = "$pt\fastboot.exe"
$adb = "$pt\adb.exe"
$W = "E:\新建文件夹 (2)"
$log = "$W\build-logs\auto-test-$(Get-Date -Format 'HHmmss').log"
function Log($m) { $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m; Add-Content -Path $log -Value $line; Write-Host $line }

Log "=== start: flash the fastboot-reboot vendor_boot ==="
$out = & $fb flash vendor_boot_a "$W\out\vendor_boot-chenfeng-ipad-fbreboot.img" 2>&1
Log ($out -join ' | ')

Log "=== boot the new UEFI ==="
$t0 = Get-Date
$out = & $fb boot "$W\out\Mu-chenfeng-fbreboot.img" 2>&1
Log ($out -join ' | ')

Log "=== watch for the device coming back (fastboot or android) for 90 s ==="
$mode = 'none'
for ($i = 0; $i -lt 90; $i++) {
  Start-Sleep -Seconds 1
  $d = (& $fb devices 2>&1) -join ' '
  if ($d -match 'fastboot') { $mode = 'fastboot'; break }
  $a = (& $adb devices 2>&1) -join ' '
  if ($a -match '\sdevice') { $mode = 'android'; break }
}
$elapsed = [int]((Get-Date) - $t0).TotalSeconds
Log ("=== device mode after reset: {0} (elapsed {1}s) ===" -f $mode, $elapsed)
Log "AUTO_TEST_DONE"
