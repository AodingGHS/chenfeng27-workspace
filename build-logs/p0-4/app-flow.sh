#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
exec >"$O/app-flow.log" 2>&1
echo "app flow at $(date -Iseconds)"
echo
echo "=== Main.c (full) ==="
cat "$B/package/UniXNUPkg/Library/UniXNULib/Main.c"
echo
echo "=== UniXNU.c (app entry) ==="
cat "$B/package/UniXNUPkg/Application/UniXNU/UniXNU.c"
echo
echo "=== Ui.c: the run/menu entry + drawing API ==="
grep -n 'UniXNUUi\|UniXNUUiRun\|Draw\|Text\|ClearScreen\|Gop\|Print' "$B/package/UniXNUPkg/Library/UniXNULib/Ui.c" 2>/dev/null | head -30
echo
echo "=== Menu.c: the menu loop + countdown ==="
grep -n 'UniXNUUi\|Countdown\|Timer\|Stall\|Run' "$B/package/UniXNUPkg/Library/UniXNULib/Menu.c" 2>/dev/null | head -20
echo
echo "=== Internal.h: the Ui API ==="
grep -n 'UniXNUUi\|UniXNU.*Run\|Draw\|Render' "$B/package/UniXNUPkg/Library/UniXNULib/Internal.h" 2>/dev/null | head -20
echo "APP_FLOW_DONE"
