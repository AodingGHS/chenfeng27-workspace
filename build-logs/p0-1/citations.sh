#!/usr/bin/env bash
# P0-1: extract exact line-number citations from the packaging/build records.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-1"
exec >"$O/citations.log" 2>&1
echo "citations at $(date -Iseconds)"
echo
echo "=== A record: build-logs/firstboot-package.log ==="
grep -n 'FAT size\|wrote\|READBACK\|unixnu.toml\|4 files' "$W/build-logs/firstboot-package.log" 2>/dev/null
echo "--- A sha from build-logs/firstboot-final.log"
grep -n 'vendor_boot-chenfeng27-firstboot.img' "$W/build-logs/firstboot-final.log" 2>/dev/null
echo
echo "=== B record: build-logs/firstboot-package2.log ==="
grep -n 'FAT size\|wrote\|sha256\|unixnu.toml\|4 files\|6 files' "$W/build-logs/firstboot-package2.log" 2>/dev/null
echo
echo "=== C record: build-logs/firstboot-package3.log ==="
grep -n 'packed ramdisk\|wrote\|ramdisk_size\|logical size\|sha256' "$W/build-logs/firstboot-package3.log" 2>/dev/null
echo
echo "=== UEFI build record: build-logs/chenfeng-firstboot/build.log ==="
grep -n 'PROGRESS - Success\|PROGRESS - End time\|Mu-chenfeng-firstboot.img\|DarwinBoot.efi' "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null | tail -6
echo
echo "=== source of the C:\\cf copies (workspace originals) ==="
grep -n '' /dev/null 2>/dev/null
python3 - <<'PY'
import hashlib, json
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
print('workspace originals matching the C:\\cf copies:')
print('  out/Mu-chenfeng-crumb2.img -> C:\\cf\\uefi.img   size', (W/'out/Mu-chenfeng-crumb2.img').stat().st_size)
print('  out/vendor_boot-chenfeng-ipad-firstboot.img -> C:\\cf\\vb-firstboot.img size',
      (W/'out/vendor_boot-chenfeng-ipad-firstboot.img').stat().st_size)
PY
echo
echo "=== STATUS.md sections 10-12 (historical background the task points at) ==="
grep -n '^## 1[0-2]\.' "$W/STATUS.md" 2>/dev/null | head -5
echo "CITATIONS_DONE"
