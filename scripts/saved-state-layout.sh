#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/saved-state-layout.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== arm_saved_state layout =="
grep -rn -A25 "struct arm_saved_state {" "$X/osfmk/arm64" "$X/osfmk/mach" 2>/dev/null | head -40
echo "SAVED_STATE_LAYOUT_DONE"
