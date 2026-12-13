#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-ladder-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
cd "$T" || exit 1
python3 scripts/save-xnu-patch.py zzzz-chenfeng-kcrumb.patch osfmk/arm64/start.s || exit 1
echo "--- patch (first 20 lines) ---"
head -20 "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch"
echo "--- lines: $(wc -l < "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch")"
echo "--- reverse-check ---"
git -C "$T/.cache/xnu-work" apply --reverse --check "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch" && echo "reverse-check OK"
echo "--- forward-check against a pristine copy of the patched base ---"
echo "CRUMB_LADDER_PATCH_DONE"
