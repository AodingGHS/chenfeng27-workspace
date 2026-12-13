#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- objects dirs (TeamWin) ---"
  find "$HOME/twrp/.repo" -maxdepth 4 -type d -name '*android_system_extras*' 2>/dev/null
  du -sk "$HOME/twrp/.repo" 2>/dev/null | awk '{print ".repo KB: "$1}'
  sleep 45
  echo "after 45s:"
  du -sk "$HOME/twrp/.repo" 2>/dev/null | awk '{print ".repo KB: "$1}'
  find "$HOME/twrp/.repo" -maxdepth 4 -type d -name '*android_system_extras*' 2>/dev/null | while read -r d; do du -sh "$d"; done
} > "$OUT" 2>&1
