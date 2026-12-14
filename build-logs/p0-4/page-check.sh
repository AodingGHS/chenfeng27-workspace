#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/page-check.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== page function in the source ==="
grep -n 'UniXNUUiShowDiagPage\|FillRect\|DrawText (' "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c" | head -10
echo
echo "=== the page's footer string in the app EFI ==="
APP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' 2>/dev/null | head -1)
python3 - "$APP" <<'PY'
import sys
d = open(sys.argv[1], 'rb').read()
for s in (b'CONTINUE TO MENU IN', b'PRESS ANY KEY', b'CHENFENG P0-4 DIAG', b'TRACE       NO TRACE'):
    print(f'  {"found" if s in d else "MISSING"}: {s.decode(errors="replace")}')
print('app bytes:', len(d))
PY
echo
echo "=== the Ui.c fill helper name ==="
sed -n '30,52p' "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c"
echo
echo "=== Ui mode log strings (the app logs its mode) ==="
APP2=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' 2>/dev/null | head -1)
python3 - "$APP2" <<'PY'
import sys
d = open(sys.argv[1], 'rb').read()
for s in (b'ui: graphics', b'ui: text console', b'ui: headless', b'ui: graphics %ux%u'):
    print(f'  {"found" if s in d else "MISSING"}: {s.decode(errors="replace")}')
PY
echo "PAGE_CHECK_DONE"
