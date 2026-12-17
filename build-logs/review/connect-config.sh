#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/review"
S=/home/sx/chenfeng-local/p06a1.work
exec >"$O/connect-config.log" 2>&1
echo "at $(date -Iseconds)"
echo "=== Inject.c: UniXNUConnectAll ==="
sed -n '/^UniXNUConnectAll/,/^}/p' "$S/package/UniXNUPkg/Library/UniXNULib/Inject.c"
echo
echo "=== Config.c: volume scan loop ==="
sed -n '/^UniXNUConfigLoad (/,/^  if (Loaded)/p' "$S/package/UniXNUPkg/Library/UniXNULib/Config.c" | head -60
echo
echo "=== Menu.c: countdown semantics ==="
sed -n '85,135p' "$S/package/UniXNUPkg/Library/UniXNULib/Menu.c"
echo "CONNECT_CONFIG_DONE"
