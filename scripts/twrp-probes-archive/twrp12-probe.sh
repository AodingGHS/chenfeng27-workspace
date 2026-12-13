#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  du -sh "$HOME/twrp12" 2>/dev/null
  echo "git procs: $(pgrep -c git 2>/dev/null || echo 0)"
  pgrep -a git 2>/dev/null | grep -o 'https://[^ ]*' | sort | uniq -c | sort -rn | head -8
  echo "--- twrp12 log tail ---"
  tail -4 "/mnt/e/新建文件夹 (2)/build-logs/twrp12-sync.log" 2>/dev/null
} > "$OUT" 2>&1
