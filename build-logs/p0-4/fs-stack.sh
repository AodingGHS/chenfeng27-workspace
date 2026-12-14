#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/fs-stack.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== FDF: DiskIo / Fat / Partition in the firmware volume ==="
grep -n -iE 'DiskIo|Fat\.inf|Partition|SimpleFileSystem' "$S/mu/Platforms/Xiaomi/chenfengPkg/chenfeng.fdf" 2>/dev/null | head -10
echo
echo "=== DSC [Components] tail (after the earlier truncation) ==="
python3 - <<'PY'
import re
from pathlib import Path
t = Path('/home/sx/chenfeng-local/p04diag/mu/Platforms/Xiaomi/chenfengPkg/chenfeng.dsc').read_text(errors='replace')
m = re.search(r'\[Components[^\]]*\](.*)', t, re.S)
if m:
    for line in m.group(1).splitlines():
        print(line)
PY
echo
echo "=== build log: DiskIo/Fat/Partition modules built ==="
grep -o 'Building \.\.\. [^ ]*\.inf' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | sed 's/.*\///' | sort -u | grep -iE 'DiskIo|Fat|Partition' | head -10
echo
echo "=== FFS in the FV: DiskIo/Fat GUIDs (from the FDF/build) ==="
grep -oE 'GenFfs -t [A-Z_]+ -g [0-9A-F-]+ -o [^ ]*(DiskIo|Fat|Partition)[^ ]*' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | sed 's#.*/##' | head -10
echo
echo "=== the app's ConnectAll ==="
grep -n -A 12 'UniXNUConnectAll (' "$S/package/UniXNUPkg/Library/UniXNULib/"*.c 2>/dev/null | head -25
echo "FS_STACK_DONE"
