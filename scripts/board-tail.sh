#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/board-tail.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
echo "== all table headers =="
grep -n "^\[" "$DEV/board.toml"
echo
echo "== from [payload] to end =="
sed -n '/^\[payload\]/,$p' "$DEV/board.toml"
echo "BOARD_TAIL_DONE"
