#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/xnu-entry.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
P="$HOME/UniXNU/package/UniXNUPkg"
echo "=== Config.c: xnu entry fields (1100-1220) ==="
sed -n '1120,1230p' "$P/Library/UniXNULib/Config.c" 2>/dev/null
echo
echo "=== UniXNUEntryXnu usage ==="
grep -rn 'UniXNUEntryXnu' "$P" 2>/dev/null | head -10
echo "XNU_ENTRY_DONE"
