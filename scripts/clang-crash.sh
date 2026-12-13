#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/clang-crash.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

L="$HOME/UniXNU/out/chenfeng/logs/archive-06-build-arm-driver.log"
echo "== first lines =="
sed -n '1,15p' "$L"
echo
echo "== assertion-ish lines =="
grep -n -i -m10 "assert\|please submit\|stack dump\|segmentation\|abort" "$L" | head -10
echo
echo "== source size =="
wc -l "$HOME/UniXNU/drivers/GopFramebuffer/NativeLegacyDisplay.cpp" 2>/dev/null
echo
echo "== retry the same compile with the system clang 21 (if the snapshot crashes) =="
S="$HOME/UniXNU/drivers/GopFramebuffer/NativeLegacyDisplay.cpp"
clang --version | head -2
clang -target arm64-apple-ios17.0.0 -std=c++17 -fsyntax-only -I"$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk" "$S" 2>&1 | head -20
echo "CLANG_CRASH_DONE"
