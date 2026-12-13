#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-final-state.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
echo "=== tree diff stat (only start.s should carry the crumb) ==="
git -C "$T/.cache/xnu-work" diff --stat -- osfmk/arm64/start.s
echo
echo "=== our patch file ==="
ls -l "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch"
git -C "$T/.cache/xnu-work" apply --reverse --check "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch" && echo "reverse-check OK (already applied, the build will skip it)"
echo
echo "=== artifacts ==="
for f in "$W/out/Mu-chenfeng-crumb.img" "$W/out/vendor_boot-chenfeng-ipad-kcrumb.img" "$W/out/vendor_boot-chenfeng-ipad-crumb.img"; do
  ls -l "$f"
  sha256sum "$f"
done
echo
echo "=== board.toml identity (still the iPad line) ==="
grep -E '^product = |^version = |^build = |^device_class = ' "$HOME/UniXNU-chenfeng/board.toml"
echo
echo "=== STATUS.md tail ==="
tail -6 "$W/STATUS.md"
echo "CRUMB_FINAL_STATE_DONE"
