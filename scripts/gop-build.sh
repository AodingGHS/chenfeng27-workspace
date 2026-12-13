#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/gop-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

T="$HOME/UniXNU/out/chenfeng/tree"
echo "== GopFramebuffer driver dir =="
ls "$T/drivers/GopFramebuffer" | head -20
echo
echo "== who knows GopFramebuffer in the build scripts =="
grep -rn "GopFramebuffer" "$T/scripts"/*.py 2>/dev/null | head -10
echo
echo "== build-arm-driver.py accepted args =="
sed -n '1,40p' "$T/scripts/build-arm-driver.py"
echo
echo "== embedded_components doc/usage =="
grep -rn "embedded_components" "$HOME/UniXNU/scripts/unixnu"/*.py | head -5
echo "GOP_BUILD_DONE"
