#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/board-diff.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
echo "== git diff of board.toml =="
git -C "$DEV" diff -- board.toml 2>&1 | head -40
echo
echo "== committed [ipsw] block =="
git -C "$DEV" show HEAD:board.toml 2>/dev/null | sed -n '/^\[ipsw\]/,/^fetch/p' | head -12
echo "BOARD_DIFF_DONE"
