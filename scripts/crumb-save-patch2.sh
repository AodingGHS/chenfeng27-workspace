#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-save-patch2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
cd "$T" || exit 1
mkdir -p .cache
python3 scripts/save-xnu-patch.py zzzz-chenfeng-kcrumb.patch osfmk/arm64/start.s || { echo "save failed"; exit 1; }
cp -f "$T/patches/xnu/zzzz-chenfeng-kcrumb.patch" "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch"
echo "--- patch ---"
cat "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch"
echo "--- reverse-check on the working tree (must pass: patch is already applied) ---"
git -C "$T/.cache/xnu-work" apply --reverse --check "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch" && echo "reverse-check OK"
echo "CRUMB_SAVE_PATCH2_DONE"
