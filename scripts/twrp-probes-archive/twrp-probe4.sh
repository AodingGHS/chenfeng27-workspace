#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  du -sh "$HOME/twrp" 2>/dev/null
  echo "git procs: $(pgrep -c git 2>/dev/null || echo 0)"
  pgrep -a git 2>/dev/null | grep -E 'fetch|clone|index-pack' | cut -c1-180 | sed -n '1,6p'
  echo "--- TeamWin project-objects ---"
  ls -1 "$HOME/twrp/.repo/project-objects" 2>/dev/null | sed -n '1,15p'
  echo "--- TeamWin projects (worktree git dirs) ---"
  find "$HOME/twrp/.repo/projects" -maxdepth 2 -name '*.git' 2>/dev/null | sed -n '1,8p'
  echo "--- packs newer than 10 min ---"
  find "$HOME/twrp/.repo" -name '*.pack' -newermt '-10 minutes' -size +1M 2>/dev/null | while read -r f; do echo "$(du -h "$f" | cut -f1) $f"; done | tail -5
} > "$OUT" 2>&1
