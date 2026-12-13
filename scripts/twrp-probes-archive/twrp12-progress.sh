#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  cd "$HOME/twrp12" || exit 0
  echo "size: $(du -sh . 2>/dev/null | cut -f1)"
  echo "effective projects: $(repo list 2>/dev/null | wc -l)"
  echo "fetched objects: $(ls .repo/project-objects 2>/dev/null | wc -l)"
  echo "checked-out dirs: $(find . -maxdepth 2 -name .git -prune -o -type d -print 2>/dev/null | wc -l)"
  echo "git procs: $(pgrep -c git 2>/dev/null || echo 0)"
  pgrep -a git 2>/dev/null | grep -oE 'https://[^ ]*' | sed 's#/[^/]*$##' | sort | uniq -c | sort -rn | head -5
  echo "--- log tail ---"; tail -3 "/mnt/e/新建文件夹 (2)/build-logs/twrp12-sync.log"
} > "$OUT" 2>&1
