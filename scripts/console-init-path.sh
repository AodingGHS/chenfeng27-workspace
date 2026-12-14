#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/console-init-path.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"
X="$F/out/feeds/xnu-3199e8bc"

echo "=== PE_initialize_console across the whole XNU tree ==="
grep -rn 'PE_initialize_console' "$X" 2>/dev/null | head -10
echo
echo "=== gc_ops / graphics console registration ==="
grep -rn 'gc_ops\|graphics_console\|vc_initialize\|PE_initialize' "$X/pexpert" "$X/osfmk/console" 2>/dev/null | head -15
echo
echo "=== the console init in pexpert (pexpert/pexpert.c or bsd_init) ==="
grep -rn -i 'initialize_console\|console_init\|vcons\|VCAttach\|vc_' "$X/pexpert" 2>/dev/null | head -15
echo
echo "=== native-dt-panic-region.patch (device-tree panic region) ==="
head -40 "$F/patches/xnu-12377/native-dt-panic-region.patch" 2>/dev/null
echo "CONSOLE_INIT_PATH_DONE"
