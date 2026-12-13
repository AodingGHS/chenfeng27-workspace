#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fastboot-inspect2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
M="$HOME/mu-silicium"
echo "=== chenfeng platform dir ==="
ls -d "$M"/Platforms/*/*chenfeng* 2>/dev/null
find "$M/Platforms" -maxdepth 2 -iname '*chenfeng*' 2>/dev/null | head
echo
echo "=== DarwinBoot reference in the platform build ==="
grep -rn "DarwinBootPkg" "$M"/Platforms 2>/dev/null | head -8
echo
echo "=== PartitionDxe in chenfeng's DXE list? ==="
for f in $(find "$M/Platforms" -maxdepth 3 -iname '*.dsc' -o -maxdepth 3 -iname 'DXE.inc' | grep -i chenfeng); do
  echo "--- $f"
  grep -n "Partition\|Ufs\|UniXNU\|DarwinBoot" "$f" | head -20
done
echo
echo "=== which UFS/storage driver does chenfeng use ==="
grep -rn "UfsDxe\|QualcommUfs\|Ufs" "$M"/Platforms/*/*chenfeng*/*.dsc "$M"/Platforms/*/*chenfeng*/*.fdf 2>/dev/null | head -10
echo "FASTBOOT_INSPECT2_DONE"
