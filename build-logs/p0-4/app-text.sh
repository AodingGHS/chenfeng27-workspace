#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
exec >"$O/app-text.log" 2>&1
echo "text api at $(date -Iseconds)"
echo
echo "=== Font.c exported functions ==="
grep -n '^[A-Za-z].*(\|^VOID\|^EFI_STATUS\|^UINTN\|^BOOLEAN\|^CONST' "$B/package/UniXNUPkg/Library/UniXNULib/Font.c" 2>/dev/null | head -30
echo
echo "=== Font.h / Internal.h font API ==="
grep -n 'Font\|Glyph\|DrawText\|DrawString' "$B/package/UniXNUPkg/Library/UniXNULib/Internal.h" 2>/dev/null | head -25
echo
echo "=== UiOcLike.c: text drawing helpers (STATIC functions) ==="
grep -n 'STATIC' "$B/package/UniXNUPkg/Library/UniXNULib/UiOcLike.c" 2>/dev/null | head -40
echo
echo "=== Ui.c: the DrawText-ish helpers ==="
grep -n 'Draw\|Glyph\|Text\|Blt\|Font' "$B/package/UniXNUPkg/Library/UniXNULib/Ui.c" 2>/dev/null | head -30
echo "APP_TEXT_DONE"
