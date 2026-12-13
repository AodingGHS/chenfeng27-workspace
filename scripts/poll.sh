#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/poll.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "===== $(date) ====="
echo "clang procs: $(pgrep -c clang 2>/dev/null || echo 0)"
echo "toolchain tree:"
ls /opt/unixnu-linux 2>/dev/null | head -10 || echo "  (absent)"
echo "lzfse: $(command -v lzfse || echo missing)"
echo "disk: $(df -h / | tail -1)"
echo "watcher:"
tail -5 "/mnt/e/新建文件夹 (2)/build-logs/watcher.log" 2>/dev/null || echo "  (no log)"
echo "defconfig:"
ls "$HOME/UniXNU-chenfeng/configs" 2>/dev/null || echo "  (absent)"
echo "POLL_DONE"
