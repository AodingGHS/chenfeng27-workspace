#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
exec >"$O/app-ui.log" 2>&1
echo "app ui at $(date -Iseconds)"
echo
echo "=== Main.c lines 110-200 (menu loop) ==="
sed -n '110,200p' "$B/package/UniXNUPkg/Library/UniXNULib/Main.c"
echo
echo "=== Internal.h: the Ui struct + the Ui API ==="
grep -n -A 40 'typedef struct.*UNIXNU_UI\|} UNIXNU_UI' "$B/package/UniXNUPkg/Library/UniXNULib/Internal.h" 2>/dev/null | head -60
echo
echo "=== Ui.c: exported functions ==="
grep -n '^[A-Za-z].*(\|^VOID\|^EFI_STATUS\|^UINTN\|^BOOLEAN' "$B/package/UniXNUPkg/Library/UniXNULib/Ui.c" 2>/dev/null | head -40
echo
echo "=== UiOcLike.c: exported functions (the actual renderer?) ==="
grep -n '^[A-Za-z].*(\|^VOID\|^EFI_STATUS\|^UINTN\|^BOOLEAN' "$B/package/UniXNUPkg/Library/UniXNULib/UiOcLike.c" 2>/dev/null | head -50
echo "APP_UI_DONE"
