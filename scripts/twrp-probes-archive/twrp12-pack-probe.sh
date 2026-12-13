#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- tmp packs (growing?) ---"
  find "$HOME/twrp12/.repo" -name 'tmp_pack_*' 2>/dev/null | while read -r f; do echo "$(du -h "$f" | cut -f1) $f"; done | sort -h | tail -6
  sleep 30
  echo "--- after 30s ---"
  find "$HOME/twrp12/.repo" -name 'tmp_pack_*' 2>/dev/null | while read -r f; do echo "$(du -h "$f" | cut -f1) $f"; done | sort -h | tail -6
  echo "--- projects present ---"
  ls "$HOME/twrp12/.repo/projects" 2>/dev/null | wc -l
} > "$OUT" 2>&1
