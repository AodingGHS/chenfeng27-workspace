#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ramdisk-prep.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== image tools ==="
for t in mkfs.hfsplus mkfs.hfs mkfs.vfat mkfs.fat genisoimage newfs_hfs; do
  p=$(command -v "$t" 2>/dev/null)
  echo "  $t -> ${p:-missing}"
done
echo
echo "=== hfs packages ==="
dpkg -l 2>/dev/null | awk '/hfs/{print "  " $2 " " $3}' | head -5
echo
echo "=== ADT generator: /chosen handling ==="
grep -n "chosen" "$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py" | head -12
echo
echo "=== does the ADT have a memory-map node? ==="
python3 - "$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py" <<'PY'
import pathlib, sys
t = pathlib.Path(sys.argv[1]).read_text()
print('  memory-map mentioned:', 'memory-map' in t)
print('  RAMDisk mentioned     :', 'RAMDisk' in t)
PY
echo
echo "=== DarwinBoot: what it loads and where ==="
grep -n "ramdisk\|Ramdisk\|0x2000000\|Payloads" "$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c" 2>/dev/null | head -12
echo "RAMDISK_PREP_DONE"
