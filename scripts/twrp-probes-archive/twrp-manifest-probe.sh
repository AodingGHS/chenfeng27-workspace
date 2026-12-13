#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp/.repo/manifests" || exit 0
  echo "time: $(date -Is)"
  echo "--- projects per file ---"
  for f in *.xml; do echo "$f: $(grep -c '<project' "$f" 2>/dev/null)"; done
  echo "--- cts references ---"
  grep -n 'cts' *.xml 2>/dev/null | head -12
  echo "--- TeamWin projects ---"
  grep -o 'name="[^"]*"[^>]*remote="TeamWin"' default.xml twrp-default.xml 2>/dev/null | head -25
  echo "--- all remotes with counts ---"
  grep -ho 'remote="[^"]*"' *.xml 2>/dev/null | sort | uniq -c | sort -rn
} > "$OUT" 2>&1
