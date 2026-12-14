#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/page-code.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== UniXNUUiShowDiagPage (current) ==="
awk '/^UniXNUUiShowDiagPage/,/^}/' "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c" | head -140
echo
echo "=== DiagRender.c (current) ==="
cat "$S/package/UniXNUPkg/Library/UniXNULib/DiagRender.c"
echo
echo "=== DrawText implementation ==="
sed -n '/^DrawText/,/^}/p' "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c" | head -90
echo "PAGE_CODE_DONE"
