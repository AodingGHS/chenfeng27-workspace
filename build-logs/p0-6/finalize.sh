#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6"
S=/home/sx/chenfeng-local/p04diag
LOG="$O/finalize.log"
exec >"$LOG" 2>&1
cd "$W"
echo "finalize at $(date -Iseconds)"
cp -f "$S/mu/Mu-chenfeng.img" "$W/out/Mu-chenfeng-p04-diag3.img"
ls -l "$W/out/Mu-chenfeng-p04-diag3.img"
sha256sum "$W/out/Mu-chenfeng-p04-diag3.img"
echo
echo "=== new FS strings in the app ==="
APP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' | head -1)
python3 - "$APP" <<'PY'
import sys
d = open(sys.argv[1], 'rb').read()
for s in (b'FS DETAIL', b'RAMDISK FS'):
    print(f'  {"found" if s in d else "MISSING"}: {s.decode()}')
PY
echo
echo "=== the trace struct grew (header check) ==="
grep -c 'SfsTotal\|RamSfs' "$S/package/UniXNUPkg/Include/Protocol/UniXNUDiag.h"
echo
echo "=== P0-1 originals unchanged ==="
sha256sum out/Mu-chenfeng-firstboot.img out/vendor_boot-chenfeng27-firstboot.img 2>/dev/null
echo "P0_6_FINALIZE_DONE"
