#!/usr/bin/env bash
# P0-2: compare the ramdisk load address / stock basis of the historical vs current vendor_boot.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/stock-compare.log" 2>&1
echo "compare time: $(date -Iseconds)"
echo
echo "=== true stock out/vendor_boot.img ? ==="
ls -l "$W/out/vendor_boot.img" 2>/dev/null || echo "MISSING out/vendor_boot.img"
for f in "$W/out/vendor_boot.img" "$W/out/vendor_boot-chenfeng.img" "$W/out/vendor_boot-chenfeng-handoff-check.img" "$W/out/vendor_boot-chenfeng27-firstboot.img" "$W/out/vendor_boot-chenfeng-ipad-firstboot.img"; do
  [ -f "$f" ] || continue
  python3 - "$f" <<'PY'
import hashlib, struct, sys
from pathlib import Path
f = Path(sys.argv[1])
d = f.read_bytes()
ver, page = struct.unpack_from('<2I', d, 8)
addr, size = struct.unpack_from('<2I', d, 20)
dtb, = struct.unpack_from('<I', d, 2100)
print(f'{f.name:44s} sha={hashlib.sha256(d).hexdigest()[:16]} v{ver} page={page} ram={size:>9} addr={hex(addr)} end={hex(addr+size)} dtb={dtb}')
PY
done
echo
echo "=== which RAMDISK ADDRESS did each test image use? ==="
echo "historical success (11.5/12): 0x1000000, 16 MiB FAT16"
echo "current C-round:              see above"
echo
echo "=== build source of the historical Mu vs the clean Mu ==="
echo "--- uefi-diag-build.log (historical Mu-chenfeng-diag.img)"
head -12 "$W/build-logs/uefi-diag-build.log" 2>/dev/null
echo
echo "--- scripts that built the diag image"
grep -rln 'Mu-chenfeng-diag\|diag-build' "$W/scripts" 2>/dev/null | head -5
echo
echo "--- build-firstboot-uefi.sh (clean Mu) input paths"
grep -n 'chenfeng-handoff/DarwinBootPkg\|mu-silicium\|build_uefi' "$W/scripts/build-firstboot-uefi.sh" 2>/dev/null
echo
echo "--- the historical diag build's DarwinBoot source"
grep -rn 'DarwinBootPkg\|chenfeng-handoff\|stage_' "$W/scripts"/*diag*.sh 2>/dev/null | head -10
echo "STOCK_COMPARE_DONE"
