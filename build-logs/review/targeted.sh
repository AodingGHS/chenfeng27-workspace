#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/review"
S=/home/sx/chenfeng-local/p06a1.work
exec >"$O/targeted-checks.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== 1) DiagRender: revision check present? ==="
grep -n 'Revision\|CopyMem\|LocateProtocol' "$S/package/UniXNUPkg/Library/UniXNULib/DiagRender.c" | head -10
echo
echo "=== 2) page: NULL check ordering (Ui used before NULL check) ==="
sed -n '/^UniXNUUiShowDiagPage/,/^  if ((gST->ConOut/p' "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c" | head -40
echo
echo "=== 3) Main.c: diagnostic hardwiring ==="
grep -n 'UniXNUDiagRender\|Countdown = \|UniXNUUiInit\|UniXNUConfigLoad' "$S/package/UniXNUPkg/Library/UniXNULib/Main.c"
echo
echo "=== 4) Config.c: first-error recording ==="
grep -n 'DiagConfigFail\|ReadStatus\|ReadState' "$S/package/UniXNUPkg/Library/UniXNULib/Config.c" | head -15
echo
echo "=== 5) driver: MediaId check in RamBlockRead ==="
grep -n -A 12 'RamBlockRead (' "$S/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c" | head -20
echo
echo "=== 6) driver: diag protocol install failure handling ==="
grep -n -B2 -A 8 'InstallMultipleProtocolInterfaces' "$S/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c" | head -30
echo
echo "=== 7) INFs: libraries vs sources sanity ==="
cat "$S/package/UniXNUPkg/Library/UniXNULib/UniXNULib.inf" | head -40
echo "TARGETED_DONE"
