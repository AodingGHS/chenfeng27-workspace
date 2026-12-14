#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
exec >"$O/input-api.log" 2>&1
echo "input api at $(date -Iseconds)"
echo
echo "=== Internal.h input/key API ==="
grep -n 'Input\|Key\|ConIn\|WaitForKey\|ReadKeyStroke' "$B/package/UniXNUPkg/Library/UniXNULib/Internal.h" 2>/dev/null | head -25
echo
echo "=== the input implementation ==="
grep -rn 'ReadKeyStroke\|ConIn\|WaitForEvent\|UniXNUUiWait\|UniXNUInput' "$B/package/UniXNUPkg/Library/UniXNULib/"*.c 2>/dev/null | head -20
echo
echo "=== Menu.c: the countdown implementation ==="
grep -n 'Countdown\|Stall\|Timer\|CountdownSeconds\|Ui->' "$B/package/UniXNUPkg/Library/UniXNULib/Menu.c" 2>/dev/null | head -25
echo
echo "=== the Ui API list (Internal.h 553-660) ==="
sed -n '553,680p' "$B/package/UniXNUPkg/Library/UniXNULib/Internal.h"
echo "INPUT_API_DONE"
