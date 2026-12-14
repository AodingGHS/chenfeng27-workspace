#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/page-utf16.log" 2>&1
echo "at $(date -Iseconds)"
APP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' 2>/dev/null | head -1)
echo "app: $APP"
python3 - "$APP" <<'PY'
import sys
d = open(sys.argv[1], 'rb').read()
print('=== UTF-16LE strings (EDK II L"...") ===')
for s in ('CONTINUE TO MENU IN', 'PRESS ANY KEY', 'ui: graphics', 'ui: text console', 'ui: headless'):
    u = s.encode('utf-16-le')
    print(f'  {"found" if u in d else "MISSING"}: {s}')
print()
print('=== ASCII strings (CHAR8 literals) ===')
for s in (b'CHENFENG P0-4 DIAG', b'NO TRACE', b'FIRST ERROR', b'P0-4 END'):
    print(f'  {"found" if s in d else "MISSING"}: {s.decode()}')
PY
echo
echo "=== the page function symbol in the app map ==="
MAP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.map' 2>/dev/null | head -1)
grep -c 'UniXNUUiShowDiagPage' "$MAP" 2>/dev/null
grep -n 'UniXNUUiShowDiagPage\|UniXNUDiagRender\|UniXNUDiagFormat' "$MAP" 2>/dev/null | head -6
echo "PAGE_UTF16_DONE"
