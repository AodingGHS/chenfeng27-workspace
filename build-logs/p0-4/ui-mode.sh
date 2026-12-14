#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/ui-mode.log" 2>&1
echo "ui mode at $(date -Iseconds)"
echo
echo "=== UniXNUUiInit: mode selection + GOP locate ==="
grep -n -A 40 'UniXNUUiInit (' "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c" 2>/dev/null | head -60
echo
echo "=== the mode enum ==="
grep -n -B 2 -A 10 'UNIXNU_UI_MODE' "$S/package/UniXNUPkg/Library/UniXNULib/Internal.h" 2>/dev/null | head -20
echo
echo "=== does the firmware DSC/FDF include a GOP driver? ==="
grep -n -iE 'Gop|GraphicsOutput|ConSplitter|Console' "$S/mu/Platforms/Xiaomi/chenfengPkg/chenfeng.fdf" "$S/mu/Platforms/Xiaomi/chenfengPkg/chenfeng.dsc" 2>/dev/null | head -10
echo
echo "=== the Mu GOP driver in the FV build log ==="
grep -o 'Building \.\.\. [^ ]*\.inf' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | sed 's/.*\///' | grep -iE 'Gop|Graphics|ConSplitter|Console|TextOut' | sort -u | head -10
echo "UI_MODE_DONE"
