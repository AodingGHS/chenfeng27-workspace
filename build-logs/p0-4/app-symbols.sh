#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/app-symbols.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== app .map: diag symbols ==="
MAP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.map' 2>/dev/null | head -1)
echo "map: $MAP"
grep -n 'UniXNUDiagRender\|UniXNUUiShowDiagPage\|UniXNUDiagFormat' "$MAP" 2>/dev/null | head -10
echo
echo "=== driver .map: diag protocol ==="
DMAP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNURamDiskDxe.map' 2>/dev/null | head -1)
echo "map: $DMAP"
grep -n 'UniXNUDiag\|gUniXNUDiagProtocolGuid' "$DMAP" 2>/dev/null | head -10
echo
echo "=== the compiled Main.c object references the render? ==="
OBJ=$(find "$S/mu/Build/chenfengPkg" -name 'Main.obj' 2>/dev/null | head -1)
echo "obj: $OBJ"
if [ -n "$OBJ" ]; then
  strings "$OBJ" 2>/dev/null | grep -i 'diag' | head -5
fi
echo
echo "=== the built app efi: diag strings ==="
APP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' 2>/dev/null | head -1)
echo "app: $APP"
if [ -n "$APP" ]; then
  python3 - "$APP" <<'PY'
import sys
d = open(sys.argv[1], 'rb').read()
for s in (b'CHENFENG P0-4 DIAG', b'NO TRACE', b'BUILD ', b'FIRST ERROR'):
    print(f'  {"found" if s in d else "MISSING"}: {s.decode(errors="replace")}')
PY
fi
echo "APP_SYMBOLS_DONE"
