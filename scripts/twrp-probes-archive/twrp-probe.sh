#!/usr/bin/env bash
# Diagnostic snapshot: is repo sync still making progress, and on what?
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  du -sh "$HOME/twrp" 2>/dev/null
  echo "git procs: $(pgrep -c git 2>/dev/null || echo 0)"
  pgrep -a git 2>/dev/null | sed -n '1,5p' | cut -c1-220
  echo "--- repo sync child (pid/cmd) ---"
  ps -eo pid,etime,cmd | grep -E 'repo sync|git (fetch|clone)' | grep -v grep | sed -n '1,6p' | cut -c1-220
  echo "--- recent project objects ---"
  find "$HOME/twrp/.repo/project-objects" -maxdepth 2 -mindepth 2 -name '*.git' -newermt '-15 minutes' 2>/dev/null | sed -n '1,8p'
  echo "--- manifests ---"
  ls "$HOME/twrp/.repo/manifests" 2>/dev/null
  echo "--- log tail ---"
  tail -4 "/mnt/e/新建文件夹 (2)/build-logs/twrp-sync.log" 2>/dev/null
} > "$OUT" 2>&1
