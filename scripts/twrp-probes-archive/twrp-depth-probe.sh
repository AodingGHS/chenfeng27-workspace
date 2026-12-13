#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- repo depth config ---"
  grep -rn "depth" "$HOME/twrp/.repo/manifest.xml" "$HOME/twrp/.repo/manifests.git/config" 2>/dev/null | head -5
  git -C "$HOME/twrp/.repo/manifests.git" config --get repo.depth 2>/dev/null || echo "(repo.depth unset)"
  echo "--- fetch command lines of running git (no depth?) ---"
  pgrep -a git 2>/dev/null | grep -o 'fetch.*' | sed -n '1,3p' | cut -c1-200
  echo "--- repo sync args ---"
  pgrep -a -f 'repo sync' 2>/dev/null | cut -c1-200
} > "$OUT" 2>&1
