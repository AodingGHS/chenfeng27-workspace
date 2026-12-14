#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/xnu-boot-flow.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
P="$HOME/UniXNU/package/UniXNUPkg/Library/UniXNULib"
echo "=== files ==="
ls "$P" 2>/dev/null
echo
echo "=== UniXNUEntryXnu dispatch ==="
grep -rn 'UniXNUEntryXnu' "$P" 2>/dev/null | head -10
echo
echo "=== the boot dispatch (entry type switch) ==="
grep -rn -B 4 -A 14 'UniXNUEntryXnu' "$P"/*.c 2>/dev/null | grep -A 18 'case\|if (Entry->Type' | head -40
echo
echo "=== loader protocol / DarwinBoot invocation ==="
grep -rn 'UniXNULoader\|Loader\|gUniXNULoader\|DarwinBoot' "$P"/*.c 2>/dev/null | head -15
echo "XNU_BOOT_FLOW_DONE"
