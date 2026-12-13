#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- tmp packs ---"
  find "$HOME/twrp/.repo" -name 'tmp_pack_*' -o -name '*.pack' -newermt '-40 minutes' 2>/dev/null | while read -r f; do echo "$(du -h "$f" | cut -f1) $f"; done | sort -h | tail -5
  echo "--- 30s later ---"
  sleep 30
  find "$HOME/twrp/.repo" -name 'tmp_pack_*' 2>/dev/null | while read -r f; do echo "$(du -h "$f" | cut -f1) $f"; done | sort -h | tail -5
  echo "--- icu project dir ---"
  du -sh "$HOME/twrp/.repo/project-objects/TeamWin/android_external_icu.git" 2>/dev/null || echo "(not created yet)"
} > "$OUT" 2>&1
