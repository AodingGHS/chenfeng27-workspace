#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/config-load.log" 2>&1
echo "config load at $(date -Iseconds)"
echo
echo "=== TryVolume + UniXNUConfigLoad ==="
grep -n 'TryVolume\|UniXNUConfigLoad' "$S/package/UniXNUPkg/Library/UniXNULib/Config.c" | head -10
echo
echo "=== the config load region (around TryVolume) ==="
sed -n '1500,1660p' "$S/package/UniXNUPkg/Library/UniXNULib/Config.c"
echo
echo "=== the font constants + DrawText in Internal.h/Ui.c ==="
grep -n 'UNIXNU_GLYPH_WIDTH\|UNIXNU_GLYPH_HEIGHT\|UNIXNU_OC' "$S/package/UniXNUPkg/Library/UniXNULib/Internal.h" | head -10
sed -n '40,150p' "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c"
echo "CONFIG_LOAD_DONE"
