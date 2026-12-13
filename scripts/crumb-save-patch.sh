#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-save-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$HOME/UniXNU" || exit 1
python3 scripts/save-xnu-patch.py zzzz-chenfeng-kcrumb.patch osfmk/arm64/start.s
echo "--- patch ---"
cat patches/xnu/zzzz-chenfeng-kcrumb.patch
echo "--- reverse-check on the working tree (must pass: patch is already applied) ---"
git -C out/chenfeng/tree/.cache/xnu-work apply --reverse --check patches/xnu/zzzz-chenfeng-kcrumb.patch && echo "reverse-check OK"
echo "CRUMB_SAVE_PATCH_DONE"
