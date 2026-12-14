#!/usr/bin/env bash
# P0-1: hunt for persisted device-operation evidence (fastboot output from the A/B/C rounds).
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-1"
exec >"$O/device-evidence.log" 2>&1
echo "search time: $(date -Iseconds)"
echo
echo "=== 1) text files containing fastboot flash/boot output markers ==="
grep -rln --include='*.log' --include='*.txt' --include='*.md' --include='*.json' \
  "Sending 'vendor_boot_a'\|Sending 'boot.img'\|Writing 'vendor_boot_a'\|fastboot flash vendor_boot" \
  "$W" 2>/dev/null | grep -v 'p0-1/' | head -20
echo
echo "=== 2) files modified 2026-12-14 07:05..07:30 (the three rounds) ==="
find "$W" -maxdepth 3 -newermt '2026-12-14 07:05' ! -newermt '2026-12-14 07:30' -type f 2>/dev/null \
  | grep -v '^/mnt/e/新建文件夹 (2)/build-logs/p0-1' | sort | head -40
echo
echo "=== 3) does the harness keep a transcript? ==="
ls -d /mnt/c/Users/25092/AppData/Local/Programs/DeepSeek\ Harness 2>/dev/null && echo harness-present
find /mnt/c/Users/25092/AppData/Local/Programs/DeepSeek\ Harness -maxdepth 3 -name '*.log' 2>/dev/null | head -5
echo
echo "=== 4) C:\\cf files at the exact sha values in the task table ==="
python3 - <<'PY'
import hashlib
from pathlib import Path
for p in ('/mnt/c/cf/uefi.img', '/mnt/c/cf/vb-firstboot.img'):
    f = Path(p)
    if f.is_file():
        print(p, f.stat().st_size, hashlib.sha256(f.read_bytes()).hexdigest()[:16])
PY
echo "DEVICE_EVIDENCE_DONE"
