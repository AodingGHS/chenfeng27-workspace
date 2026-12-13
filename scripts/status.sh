#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/status.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "===== $(date) ====="
echo "-- load / cpu --"
uptime
echo "-- toolchain processes --"
pgrep -c clang 2>/dev/null || echo "no clang"
pgrep -af "setup-toolchain" | head -3
echo "-- toolchain dir --"
du -sh /opt/unixnu-linux 2>/dev/null
ls /opt/unixnu-linux/bin 2>/dev/null | head -20
echo "-- toolchain log tail --"
tail -c 1200 "/mnt/e/新建文件夹 (2)/build-logs/toolchain.log" | tr -d '\000'
echo
echo "-- disk --"
df -h / | tail -1
echo "STATUS_DONE"
