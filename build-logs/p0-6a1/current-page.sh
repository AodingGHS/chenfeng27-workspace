#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a1"
S=/home/sx/chenfeng-local/p06a.work
mkdir -p "$O"
exec >"$O/current-page.log" 2>&1
echo "at $(date -Iseconds)"
echo "=== current page function region (p06a, BUILD 60601) ==="
python3 - "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c" <<'PY'
import sys
t = open(sys.argv[1]).read()
start = t.find('#define UNIXNU_DIAG_FORCED_MS')
print(t[start:])
PY
echo "CURRENT_PAGE_DONE"
