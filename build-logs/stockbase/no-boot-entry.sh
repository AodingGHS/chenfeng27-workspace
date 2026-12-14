#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/stockbase"
exec >"$O/no-boot-entry.log" 2>&1
echo "search at $(date -Iseconds)"
echo
echo "=== UniXNU package: 'no boot entry' ==="
grep -rn -i 'no boot entry\|boot entry found\|no bootable' "$HOME/UniXNU/package/UniXNUPkg" 2>/dev/null | head -10
echo
echo "=== Mu checkout: 'no boot entry' ==="
grep -rln -i 'no boot entry\|boot entry found\|no bootable' "$HOME/mu-silicium" 2>/dev/null | grep -v '/Build/' | head -10
echo
echo "=== Mu: the exact string (case-insensitive) ==="
grep -rn -i 'no boot entry\|boot entry found\|no bootable option' "$HOME/mu-silicium/Common" "$HOME/mu-silicium/Mu_Basecore" "$HOME/mu-silicium/Silicon" 2>/dev/null | head -10
echo
echo "=== UniXNU app: what prints when the menu has no entries ==="
grep -rn -i 'entry\|Entry' "$HOME/UniXNU/package/UniXNUPkg/Library/UniXNULib/Menu.c" 2>/dev/null | grep -i 'no \|empty\|print' | head -10
echo
echo "=== UniXNU app: RunXnu failure path messages ==="
grep -rn 'UniXNULog' "$HOME/UniXNU/package/UniXNUPkg/Library/UniXNULib/Boot.c" 2>/dev/null | head -12
echo
echo "=== the built-in menu path: when is mBuiltinConfig used? ==="
grep -n 'mBuiltinConfig' "$HOME/UniXNU/package/UniXNUPkg/Library/UniXNULib/Config.c" 2>/dev/null
echo "NO_BOOT_ENTRY_SEARCH_DONE"
