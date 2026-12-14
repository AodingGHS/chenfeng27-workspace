#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/modules-diag.log" 2>&1
echo "check at $(date -Iseconds)"
echo
echo "=== clean build: target driver modules in the build log ==="
grep -o 'Building \.\.\. [^ ]*\.inf' "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null \
  | sed 's/.*\///' | sort -u \
  | grep -iE 'DarwinBoot|UniXNU|RamDisk|DiskIo|^Fat\.|Partition|Silicium|^Sec' | head -25
echo
echo "=== diag code (CpuDeadLoop) in the two DarwinBoot.c ==="
for f in "$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c" \
         "$W/chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c"; do
  if [ -f "$f" ]; then
    echo "--- $f"
    grep -n 'CpuDeadLoop\|boot refused' "$f" 2>/dev/null | head -5
  fi
done
echo
echo "=== diag build full log ==="
ls -la "$W/build-logs/run/" 2>/dev/null | head -10
echo
echo "=== historical diag build module list (from the run log if found) ==="
for f in "$W/build-logs/run/uefi-diag.log" "$W/build-logs/run/uefi.log"; do
  [ -f "$f" ] || continue
  echo "--- $f"
  grep -o 'Building \.\.\. [^ ]*\.inf' "$f" 2>/dev/null | sed 's/.*\///' | sort -u \
    | grep -iE 'DarwinBoot|UniXNU|RamDisk|DiskIo|^Fat\.|Partition' | head -10
done
echo "MODULES_DIAG_DONE"
