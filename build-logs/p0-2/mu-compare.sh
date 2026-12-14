#!/usr/bin/env bash
# P0-2: compare the historical Mu sources vs the clean Mu sources.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/mu-compare.log" 2>&1
echo "compare time: $(date -Iseconds)"
echo
echo "=== 1) historical diag build script (uefi-diag-build.sh) ==="
cat "$W/scripts/uefi-diag-build.sh" 2>/dev/null
echo
echo "=== 2) historical DarwinBoot source location vs the workspace copy ==="
H="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg"
C="$W/chenfeng-handoff/DarwinBootPkg"
echo "historical: $H"; ls -d "$H" 2>/dev/null || echo "  MISSING"
echo "workspace : $C"; ls -d "$C" 2>/dev/null || echo "  MISSING"
if [ -d "$H" ] && [ -d "$C" ]; then
  echo "--- diff (driver dir)"
  diff -rq "$H/Driver" "$C/Driver" 2>/dev/null | head -20 || true
  echo "--- DarwinBoot.c sha"
  sha256sum "$H/Driver/DarwinBoot.c" "$C/Driver/DarwinBoot.c" 2>/dev/null
fi
echo
echo "=== 3) the SEC EntryArg fix present in the Mu checkout? ==="
M="$HOME/mu-silicium"
grep -rln 'gSiliciumEntryArgHobGuid\|SecCleanInvalidateDataCacheAll' "$M/Silicon/Silicium" "$M/Common/Mu" 2>/dev/null | head -8
echo
echo "=== 4) modules in the Mu FV (build logs) ==="
echo "--- historical diag build: module list"
grep -c 'Building .*DarwinBootPkg\|Building .*UniXNURamDiskDxe\|Building .*UniXNU.inf\|Building .*Fat\.inf\|Building .*DiskIo' "$W/build-logs/uefi-diag-build.log" 2>/dev/null
echo "--- clean firstboot build: module list"
grep -o 'Building .*\/\(DarwinBoot\|UniXNURamDiskDxe\|UniXNU\|Fat\|DiskIo\|PartitionDxe\)[^ ]*' "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null | sed 's/.*Building .*\///' | sort -u | head -15
echo
echo "=== 5) diagnostic code in the historical Mu ==="
grep -rn 'DARWINBOOT:\|initrd first 16\|DiagStep\|failure reason' "$W/build-logs/uefi-diag-build.log" 2>/dev/null | head -5
grep -rln 'initrd first 16' "$W/scripts" "$W/chenfeng-handoff" 2>/dev/null | head -5
echo "MU_COMPARE_DONE"
