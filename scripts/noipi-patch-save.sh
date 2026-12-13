#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/noipi-patch-save.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
cd "$T" || exit 1
echo "=== save machine_routines.c change ==="
python3 scripts/save-xnu-patch.py zzzz-chenfeng-noipi.patch osfmk/arm64/machine_routines.c || exit 1
cp -f "$T/patches/xnu/zzzz-chenfeng-noipi.patch" "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-noipi.patch" 2>/dev/null || true
echo "lines: $(wc -l < "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-noipi.patch")"
grep -n "^diff --git\|^@@" "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-noipi.patch"
echo
echo "=== reverse-check against the tree ==="
git -C "$T/.cache/xnu-work" apply --reverse --check "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-noipi.patch" && echo "reverse-check OK"
echo
echo "=== our patches now ==="
ls -l "$HOME/UniXNU/patches/xnu/" | grep 'zzzz-chenfeng'
echo "NOIPI_PATCH_SAVE_DONE"
