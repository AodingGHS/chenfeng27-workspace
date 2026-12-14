#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a"
S=/home/sx/chenfeng-local/p06a.work
exec >"$O/deps.log" 2>&1
echo "at $(date -Iseconds)"
echo "=== PIXEL macro ==="
grep -n 'define PIXEL' "$S/package/UniXNUPkg/Library/UniXNULib/Internal.h"
sed -n "$(grep -n 'define PIXEL' "$S/package/UniXNUPkg/Library/UniXNULib/Internal.h" | cut -d: -f1),+6p" "$S/package/UniXNUPkg/Library/UniXNULib/Internal.h"
echo
echo "=== UI mode enum + glyph macros ==="
grep -n -B2 -A8 'UNIXNU_UI_MODE;' "$S/package/UniXNUPkg/Library/UniXNULib/Internal.h"
grep -n 'define UNIXNU_GLYPH_\|define UNIXNU_DIAG_LINE' "$S/package/UniXNUPkg/Library/UniXNULib/Internal.h" "$S/package/UniXNUPkg/Include/Protocol/UniXNUDiag.h"
echo
echo "=== the page function region in Ui.c (line numbers) ==="
grep -n 'UNIXNU_DIAG_FORCED_MS\|^UniXNUUiShowDiagPage\|^DiagDrainKeys' "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c"
wc -l "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c"
echo "DEPS_DONE"
